int voxelAoRows(ivec2 oSize) {
    int aoSize = max(1, oSize.x / 4);
    return max(1, (oSize.y - oSize.x - 256) / (512 + aoSize));
}


float sampleHullIntervalSlice(vec2 op, float kMin, float kMax, float pad, float kTop, int yOffset, ivec2 sliceMax, vec2 invVSize) {
    vec2 p = op - 0.5;
    ivec2 i0 = ivec2(floor(p));
    ivec2 gi = clamp(i0, ivec2(0), max(sliceMax - 1, ivec2(0)));
    vec2 gUv = (vec2(gi) + vec2(1.0, float(yOffset) + 1.0)) * invVSize;
    vec4 gR = textureGather(voxelMap, gUv, 0) * 255.0;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    if (maxR < 0.5 || (maxR - 14.9) < kMin - pad) return 0.0;
    vec4 gB = textureGather(voxelMap, gUv, 2) * 255.0;
    bvec4 cand = bvec4(
        gR.x > 0.5 && (gR.x - 14.9) >= kMin - pad && (gB.x - 16.1) <= kMax + pad,
        gR.y > 0.5 && (gR.y - 14.9) >= kMin - pad && (gB.y - 16.1) <= kMax + pad,
        gR.z > 0.5 && (gR.z - 14.9) >= kMin - pad && (gB.z - 16.1) <= kMax + pad,
        gR.w > 0.5 && (gR.w - 14.9) >= kMin - pad && (gB.w - 16.1) <= kMax + pad);
    if (!any(cand)) return 0.0;

    vec2 f = clamp(p - vec2(i0), 0.0, 1.0);
    if (all(equal(gi, i0))) {
        vec4 gG = textureGather(voxelMap, gUv, 1) * 255.0;
        vec4 gA = textureGather(voxelMap, gUv, 3) * 255.0;
        vec4 fCode = floor(gR + 0.5) * 256.0 + floor(gG + 0.5);
        vec4 bCode = floor(gB + 0.5) * 256.0 + floor(gA + 0.5);
        vec4 fk = fCode * (1.0 / 256.0) - 16.0;
        vec4 bk = bCode * (1.0 / 256.0) - 16.0;
        vec4 nz = step(vec4(0.5), fCode);
        vec4 vv = nz * smoothstep(vec4(-pad), vec4(kTop), fk - kMin) * smoothstep(vec4(-pad), vec4(kTop), kMax - bk);
        return mix(mix(vv.w, vv.z, f.x), mix(vv.x, vv.y, f.x), f.y);
    }

    ivec2 c00 = clamp(i0, ivec2(0), sliceMax);
    ivec2 c10 = clamp(i0 + ivec2(1, 0), ivec2(0), sliceMax);
    ivec2 c01 = clamp(i0 + ivec2(0, 1), ivec2(0), sliceMax);
    ivec2 c11 = clamp(i0 + ivec2(1, 1), ivec2(0), sliceMax);

    ivec4 r00 = ivec4(texelFetch(voxelMap, ivec2(c00.x, c00.y + yOffset), 0) * 255.0 + 0.5);
    ivec4 r10 = ivec4(texelFetch(voxelMap, ivec2(c10.x, c10.y + yOffset), 0) * 255.0 + 0.5);
    ivec4 r01 = ivec4(texelFetch(voxelMap, ivec2(c01.x, c01.y + yOffset), 0) * 255.0 + 0.5);
    ivec4 r11 = ivec4(texelFetch(voxelMap, ivec2(c11.x, c11.y + yOffset), 0) * 255.0 + 0.5);

    int f00 = r00.r * 256 + r00.g;
    int f10 = r10.r * 256 + r10.g;
    int f01 = r01.r * 256 + r01.g;
    int f11 = r11.r * 256 + r11.g;
    if ((f00 | f10 | f01 | f11) == 0) return 0.0;

    float v00 = f00 == 0 ? 0.0 : smoothstep(-pad, kTop, (float(f00) / 256.0 - 16.0) - kMin) * smoothstep(-pad, kTop, kMax - (float(r00.b * 256 + r00.a) / 256.0 - 16.0));
    float v10 = f10 == 0 ? 0.0 : smoothstep(-pad, kTop, (float(f10) / 256.0 - 16.0) - kMin) * smoothstep(-pad, kTop, kMax - (float(r10.b * 256 + r10.a) / 256.0 - 16.0));
    float v01 = f01 == 0 ? 0.0 : smoothstep(-pad, kTop, (float(f01) / 256.0 - 16.0) - kMin) * smoothstep(-pad, kTop, kMax - (float(r01.b * 256 + r01.a) / 256.0 - 16.0));
    float v11 = f11 == 0 ? 0.0 : smoothstep(-pad, kTop, (float(f11) / 256.0 - 16.0) - kMin) * smoothstep(-pad, kTop, kMax - (float(r11.b * 256 + r11.a) / 256.0 - 16.0));
    return mix(mix(v00, v10, f.x), mix(v01, v11, f.x), f.y);
}

float evalHullInterval3D(vec3 qSub, vec3 halfStepQ, float pad, float kTop, ivec2 oSize, int halfH, float topMarginHalf, ivec2 sliceMax, vec2 lotSz, vec2 invVSize) {
    vec2 op0 = vec2((qSub.x - qSub.y + lotSz.x) * 16.0, (qSub.x + qSub.y) * 8.0 - qSub.z * 20.0 + topMarginHalf);
    if (any(lessThan(op0, vec2(0.0))) || op0.x >= float(oSize.x) || op0.y >= float(halfH)) return 0.0;
    float k0Mid = qSub.x + qSub.y + 0.8 * qSub.z;
    float dk0 = abs(halfStepQ.x + halfStepQ.y + 0.8 * halfStepQ.z);
    float in0 = sampleHullIntervalSlice(op0, k0Mid - dk0, k0Mid + dk0, pad, kTop, 0, sliceMax, invVSize);
    if (in0 <= 0.005) return 0.0;

    vec3 qB = vec3(lotSz.y - qSub.y, qSub.x, qSub.z);
    vec2 op1 = vec2((qB.x - qB.y + lotSz.x) * 16.0, (qB.x + qB.y) * 8.0 - qB.z * 20.0 + topMarginHalf);
    if (any(lessThan(op1, vec2(0.0))) || op1.x >= float(oSize.x) || op1.y >= float(halfH)) return 0.0;
    float k1Mid = qB.x + qB.y + 0.8 * qB.z;
    float dk1 = abs(-halfStepQ.y + halfStepQ.x + 0.8 * halfStepQ.z);
    float in1 = sampleHullIntervalSlice(op1, k1Mid - dk1, k1Mid + dk1, pad, kTop, halfH, sliceMax, invVSize);
    return min(in0, in1);
}
