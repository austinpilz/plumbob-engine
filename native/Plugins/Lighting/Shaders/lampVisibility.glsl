bool crossesCaster(vec2 from, vec2 to, vec2 size) {
    vec2 lo = min(from, to) - 0.01;
    vec2 hi = max(from, to) + 0.01;
    if (any(lessThan(hi, ambient.dynShadowBounds.xy - 4.0)) ||
        any(greaterThan(lo, ambient.dynShadowBounds.zw + 4.0))) return false;
    ivec2 first = casterCell(lo, size) >> 2;
    ivec2 last = casterCell(hi, size) >> 2;
    uint columns = (0xffffffffu << first.x) & (0xffffffffu >> (31 - last.x));
    for (int y = first.y; y <= last.y; y++) {
        if ((ambient.lampCasters[y >> 2][y & 3] & columns) != 0u) return true;
    }
    return false;
}

float lampVisibility(int index, vec3 dir, float rEnd, bool fire) {
    float size = float(textureSize(contactMap, 0).x >> 3);
    vec2 oct = dir.xy / dot(abs(dir), vec3(1.0));
    if (dir.z > 0.0) oct = (1.0 - abs(oct.yx)) * (2.0 * step(vec2(0.0), oct) - 1.0);
    vec2 origin = vec2(index & 7, index >> 3) * size;
    vec2 pos = origin + 1.0 + (oct * 0.5 + 0.5) * (size - 2.0);
    ivec2 q = ivec2(floor(pos - 0.5));
    vec2 f = fract(pos - 0.5);
    vec4 d0 = texelFetch(contactMap, q, 0);
    vec4 d1 = texelFetch(contactMap, q + ivec2(1, 0), 0);
    vec4 d2 = texelFetch(contactMap, q + ivec2(0, 1), 0);
    vec4 d3 = texelFetch(contactMap, q + ivec2(1, 1), 0);
    float nearDepth = min(min(d0.x, d1.x), min(d2.x, d3.x));
    if (rEnd <= nearDepth) return 1.0;
    vec4 lo = mix(smoothstep(0.0, 0.18, rEnd - d0), smoothstep(0.0, 0.18, rEnd - d1), f.x);
    vec4 hi = mix(smoothstep(0.0, 0.18, rEnd - d2), smoothstep(0.0, 0.18, rEnd - d3), f.x);
    float shadow = dot(mix(lo, hi, f.y), vec4(0.25));
    float spread = (fire ? 0.11 : 0.075) * max(0.0, 1.0 / nearDepth - 1.0 / rEnd) * size * 0.28;
    if (spread > 0.65) {
        vec2 u = vec2(0.92, 0.38) * min(3.0, spread);
        vec2 v = vec2(-u.y, u.x);
        vec2 end = origin + size - 1.0;
        vec4 a = texelFetch(contactMap, ivec2(clamp(pos + u, origin, end)), 0);
        vec4 b = texelFetch(contactMap, ivec2(clamp(pos - u, origin, end)), 0);
        vec4 c = texelFetch(contactMap, ivec2(clamp(pos + v, origin, end)), 0);
        vec4 d = texelFetch(contactMap, ivec2(clamp(pos - v, origin, end)), 0);
        vec4 occ = smoothstep(0.0, 0.18, rEnd - a) + smoothstep(0.0, 0.18, rEnd - b)
                 + smoothstep(0.0, 0.18, rEnd - c) + smoothstep(0.0, 0.18, rEnd - d);
        shadow = mix(shadow, dot(occ, vec4(0.0625)), 0.65 * smoothstep(0.65, 1.6, spread));
    }
    return 1.0 - shadow;
}

float peakFirePower(float distance, float strength, float gain) {
    float d = distance / max(ambient.lamp.y * 1.50, 1e-4);
    float win = max(0.0, 1.0 - d * d);
    return strength * gain * 1.14 * 1.12 * win * win / (1.0 + 11.0 * d * d);
}
