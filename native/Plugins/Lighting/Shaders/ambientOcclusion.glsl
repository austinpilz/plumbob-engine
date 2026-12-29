float floorWallAO(vec3 here) {
    vec2 at = here.xy + ambient.frame.w;
    ivec2 cell = ivec2(floor(at));
    vec2 u = fract(at);
    ivec2 size = textureSize(indoorMap, 0);
    int band = indoorBandH(size);
    int stories = indoorStories(size, band);
    ivec4 data = indoorData(cell, 0, size.x, band);
    if (structureDistance(data) >= 2) return 0.0;
    float base = floorHeight(data.g, 0, here.z);
    int row = clamp(int(floor((here.z - base + 0.15) / STORY_HEIGHT)), 0, stories - 1);
    if (row > 0) data = indoorData(cell, row, size.x, band);
    ivec4 edges = indoorData(cell, stories + row, size.x, band);
    int wallEdges = edges.r;
    int fenceEdges = edges.g;
    int rHere = cellRoom(data, u);
    vec2 gridSize = vec2(textureSize(heightMap, 0));
    const float REACH_WALL = 0.56;
    const float REACH_FENCE = 0.30;
    float occ = 0.0;

    for (int d = 0; d < 4; d++) {
        float dist = d == 0 ? u.x : d == 1 ? (1.0 - u.x) : d == 2 ? u.y : (1.0 - u.y);
        if (dist >= REACH_WALL) continue;
        int bit = 1 << d;
        if ((wallEdges & bit) != 0) {
            float crease = exp(-dist / 0.095) * (1.0 - smoothstep(0.28, REACH_WALL, dist));
            float soft = 1.0 - dist / REACH_WALL;
            soft *= soft;
            occ += 0.58 * crease + 0.52 * soft;
            continue;
        }
        if ((fenceEdges & bit) != 0) {
            if (dist < REACH_FENCE) {
                float crease = exp(-dist / 0.075) * (1.0 - smoothstep(0.16, REACH_FENCE, dist));
                float soft = 1.0 - dist / REACH_FENCE;
                soft *= soft;
                occ += 0.68 * (0.60 * crease + 0.48 * soft);
            }
            continue;
        }
        if (wallEdges == 0 && fenceEdges == 0) {
            ivec2 step = d == 0 ? ivec2(-1, 0) : d == 1 ? ivec2(1, 0) : d == 2 ? ivec2(0, -1) : ivec2(0, 1);
            vec2 nbrU = d == 0 ? vec2(0.99, u.y) : d == 1 ? vec2(0.01, u.y) : d == 2 ? vec2(u.x, 0.99) : vec2(u.x, 0.01);
            int rNbr = effectiveRoomAt(cell + step, row, nbrU);
            if (rHere == rNbr || (rHere == 0 && rNbr == 0)) continue;
            vec2 edgeLocal = d == 0 ? vec2(0.0, u.y) : d == 1 ? vec2(1.0, u.y) : d == 2 ? vec2(u.x, 0.0) : vec2(u.x, 1.0);
            vec2 edgePos = vec2(cell) + edgeLocal;
            vec2 dirF = vec2(step);
            float hA = (0.5 - textureLod(heightMap, (edgePos + dirF * 0.05) * ambient.frame.z / gridSize, 0.0).r) * HEIGHT_RANGE - here.z;
            float hB = (0.5 - textureLod(heightMap, (edgePos - dirF * 0.05) * ambient.frame.z / gridSize, 0.0).r) * HEIGHT_RANGE - here.z;
            float wallPresent = smoothstep(0.08, 0.28, max(hA, hB));
            float crease = exp(-dist / 0.095) * (1.0 - smoothstep(0.28, REACH_WALL, dist));
            float soft = 1.0 - dist / REACH_WALL;
            soft *= soft;
            occ += (0.58 * crease + 0.52 * soft) * wallPresent;
        }
    }

    if ((wallEdges & 0x30) != 0) {
        if ((wallEdges & 0x10) != 0) {
            float dist = abs(u.x - u.y) * 0.70710678;
            if (dist < REACH_WALL) {
                float crease = exp(-dist / 0.095) * (1.0 - smoothstep(0.28, REACH_WALL, dist));
                float soft = 1.0 - dist / REACH_WALL;
                occ += 0.58 * crease + 0.52 * soft * soft;
            }
        }
        if ((wallEdges & 0x20) != 0) {
            float dist = abs(u.x + u.y - 1.0) * 0.70710678;
            if (dist < REACH_WALL) {
                float crease = exp(-dist / 0.095) * (1.0 - smoothstep(0.28, REACH_WALL, dist));
                float soft = 1.0 - dist / REACH_WALL;
                occ += 0.58 * crease + 0.52 * soft * soft;
            }
        }
    } else if ((fenceEdges & 0x30) != 0) {
        if ((fenceEdges & 0x10) != 0) {
            float dist = abs(u.x - u.y) * 0.70710678;
            if (dist < REACH_FENCE) {
                float crease = exp(-dist / 0.075) * (1.0 - smoothstep(0.16, REACH_FENCE, dist));
                float soft = 1.0 - dist / REACH_FENCE;
                occ += 0.68 * (0.60 * crease + 0.48 * soft * soft);
            }
        }
        if ((fenceEdges & 0x20) != 0) {
            float dist = abs(u.x + u.y - 1.0) * 0.70710678;
            if (dist < REACH_FENCE) {
                float crease = exp(-dist / 0.075) * (1.0 - smoothstep(0.16, REACH_FENCE, dist));
                float soft = 1.0 - dist / REACH_FENCE;
                occ += 0.68 * (0.60 * crease + 0.48 * soft * soft);
            }
        }
    } else {
        int part = data.b & 7;
        if (part != 0) {
            float dist = part <= 2 ? abs(u.x - u.y) * 0.70710678 : abs(u.x + u.y - 1.0) * 0.70710678;
            if (dist < REACH_WALL) {
                vec2 edgeLocal = part <= 2 ? vec2(0.5 * (u.x + u.y)) : vec2(0.5 * (u.x - u.y + 1.0), 0.5 * (u.y - u.x + 1.0));
                vec2 edgePos = vec2(cell) + edgeLocal;
                float hD = (0.5 - textureLod(heightMap, edgePos * ambient.frame.z / gridSize, 0.0).r) * HEIGHT_RANGE - here.z;
                float wallPresent = smoothstep(0.08, 0.28, hD);
                float crease = exp(-dist / 0.095) * (1.0 - smoothstep(0.28, REACH_WALL, dist));
                float soft = 1.0 - dist / REACH_WALL;
                occ += (0.58 * crease + 0.52 * soft * soft) * wallPresent;
            }
        }
    }
    return clamp(occ, 0.0, 1.45);
}

float spriteWallProximityAO(vec3 here, int row, float storySpriteZ) {
    vec2 at = here.xy + ambient.frame.w;
    ivec2 cell = ivec2(floor(at));
    vec2 u = fract(at);
    int wEdges = maskCatAt(cell, 3, row);
    if (storySpriteZ > 0.32) {
        int upMask = ((wEdges & 0x40) != 0 ? 0x03 : 0) | ((wEdges & 0x80) != 0 ? 0x3C : 0);
        wEdges &= upMask;
    }
    wEdges &= 0x3F;
    if (wEdges == 0) return 0.0;
    const float REACH = 0.44;
    float occ = 0.0;
    for (int d = 0; d < 4; d++) {
        if ((wEdges & (1 << d)) == 0) continue;
        float dist = d == 0 ? u.x : d == 1 ? (1.0 - u.x) : d == 2 ? u.y : (1.0 - u.y);
        if (dist >= REACH) continue;
        float t = 1.0 - dist / REACH;
        occ += 0.52 * t * t;
    }
    if ((wEdges & 0x10) != 0) {
        float dist = abs(u.x - u.y) * 0.70710678;
        if (dist < REACH) {
            float t = 1.0 - dist / REACH;
            occ += 0.46 * t * t;
        }
    }
    if ((wEdges & 0x20) != 0) {
        float dist = abs(u.x + u.y - 1.0) * 0.70710678;
        if (dist < REACH) {
            float t = 1.0 - dist / REACH;
            occ += 0.46 * t * t;
        }
    }
    return clamp(occ, 0.0, 1.05);
}

float wallCornerAO(vec3 here, vec2 horizN) {
    vec2 planePos = here.xy + ambient.frame.w;
    vec2 at = planePos + horizN * 0.10;
    ivec2 baseCell = ivec2(floor(at - 0.5));
    const float REACH = 0.46;
    float occ = 0.0;

    for (int cy = 0; cy <= 1; cy++) {
        for (int cx = 0; cx <= 1; cx++) {
            ivec2 cell = baseCell + ivec2(cx, cy);
            int row = storyRowAt(cell, here.z, here.z, 0.15);
            int wallEdges = maskCatAt(cell, 3, row);
            if (wallEdges == 0) continue;
            vec2 cMin = vec2(cell);
            vec2 cMax = cMin + 1.0;

            for (int d = 0; d < 4; d++) {
                if ((wallEdges & (1 << d)) == 0) continue;
                ivec2 step = d == 0 ? ivec2(-1, 0) : d == 1 ? ivec2(1, 0) : d == 2 ? ivec2(0, -1) : ivec2(0, 1);
                float perpWeight = 1.0 - smoothstep(0.76, 0.95, -dot(vec2(step), horizN));
                if (perpWeight <= 0.001) continue;
                vec2 segA = d == 0 ? cMin : d == 1 ? vec2(cMax.x, cMin.y) : d == 2 ? cMin : vec2(cMin.x, cMax.y);
                vec2 segB = d == 0 ? vec2(cMin.x, cMax.y) : d == 1 ? cMax : d == 2 ? vec2(cMax.x, cMin.y) : cMax;
                float frontHemi = smoothstep(0.14, 0.45, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001) continue;
                vec2 closest = d <= 1 ? vec2(segA.x, clamp(at.y, cMin.y, cMax.y))
                                      : vec2(clamp(at.x, cMin.x, cMax.x), segA.y);
                float dist = length(at - closest);
                if (dist >= REACH) continue;
                float t = 1.0 - dist / REACH;
                float term = 0.55 * exp(-dist / 0.09) * (1.0 - smoothstep(0.24, REACH, dist)) + 0.45 * t * t;
                occ = max(occ, perpWeight * frontHemi * term);
            }
            if ((wallEdges & 0x10) != 0) {
                vec2 diagN = vec2(-0.70710678, 0.70710678);
                float perpWeight = 1.0 - smoothstep(0.80, 0.97, abs(dot(diagN, horizN)));
                float frontHemi = smoothstep(0.14, 0.45, max(dot(cMin - planePos, horizN), dot(cMax - planePos, horizN)));
                if (perpWeight * frontHemi > 0.001) {
                    float proj = clamp(0.5 * ((at.x - cMin.x) + (at.y - cMin.y)), 0.0, 1.0);
                    float dist = length(at - (cMin + vec2(proj, proj)));
                    if (dist < REACH) {
                        float t = 1.0 - dist / REACH;
                        float term = 0.50 * exp(-dist / 0.09) * (1.0 - smoothstep(0.24, REACH, dist)) + 0.40 * t * t;
                        occ = max(occ, perpWeight * frontHemi * term);
                    }
                }
            }
            if ((wallEdges & 0x20) != 0) {
                vec2 diagN = vec2(0.70710678, 0.70710678);
                float perpWeight = 1.0 - smoothstep(0.80, 0.97, abs(dot(diagN, horizN)));
                vec2 segA = vec2(cMin.x, cMax.y);
                vec2 segB = vec2(cMax.x, cMin.y);
                float frontHemi = smoothstep(0.14, 0.45, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (perpWeight * frontHemi > 0.001) {
                    float proj = clamp(0.5 * ((at.x - cMin.x) - (at.y - cMax.y)), 0.0, 1.0);
                    float dist = length(at - vec2(cMin.x + proj, cMax.y - proj));
                    if (dist < REACH) {
                        float t = 1.0 - dist / REACH;
                        float term = 0.50 * exp(-dist / 0.09) * (1.0 - smoothstep(0.24, REACH, dist)) + 0.40 * t * t;
                        occ = max(occ, perpWeight * frontHemi * term);
                    }
                }
            }
        }
    }
    return clamp(occ, 0.0, 1.0);
}

vec3 sampleBakedGroundAO(vec2 lotXY, int levelRow, ivec2 oSize) {
    int aoSize = oSize.x / 4;
    if (aoSize <= 0 || levelRow < 0) return vec3(0.0);
    int aoRows = voxelAoRows(oSize);
    if ((levelRow >> 2) >= aoRows) return vec3(0.0);
    int halfH = oSize.x / 2 + 128 + 256 * aoRows;
    int yBase = halfH * 2 + (levelRow >> 2) * aoSize;
    if (oSize.y < yBase + aoSize) return vec3(0.0);
    vec2 p = lotXY * 8.0 - 0.5;
    if (p.x < -0.5 || p.y < -0.5 || p.x >= float(aoSize) || p.y >= float(aoSize)) return vec3(0.0);
    ivec2 i0 = ivec2(floor(p));
    vec2 f = clamp(p - vec2(i0), 0.0, 1.0);
    ivec2 maxC = ivec2(aoSize - 1);
    ivec2 c00 = clamp(i0, ivec2(0), maxC);
    ivec2 c10 = clamp(i0 + ivec2(1, 0), ivec2(0), maxC);
    ivec2 c01 = clamp(i0 + ivec2(0, 1), ivec2(0), maxC);
    ivec2 c11 = clamp(i0 + ivec2(1, 1), ivec2(0), maxC);
    int xOff = (levelRow & 3) * aoSize;
    vec3 v00 = texelFetch(voxelMap, ivec2(xOff + c00.x, yBase + c00.y), 0).rgb;
    vec3 v10 = texelFetch(voxelMap, ivec2(xOff + c10.x, yBase + c10.y), 0).rgb;
    vec3 v01 = texelFetch(voxelMap, ivec2(xOff + c01.x, yBase + c01.y), 0).rgb;
    vec3 v11 = texelFetch(voxelMap, ivec2(xOff + c11.x, yBase + c11.y), 0).rgb;
    return mix(mix(v00, v10, f.x), mix(v01, v11, f.x), f.y);
}

float simFootAO(vec3 here) {
    if (ambient.shadowView.w <= 0.5) return 0.0;
    vec3 qC = vec3(here.xy, here.z + 0.055);
    vec2 sceneC = vec2(32.0 * (qC.x - qC.y), 16.0 * (qC.x + qC.y) - 40.0 * qC.z) + ambient.frame.xy;
    vec2 wpC = ambient.shadowView.xy + sceneC * ambient.shadowView.z;
    if (wpC.x < ambient.dynShadowBounds.x - 8.0 || wpC.y < ambient.dynShadowBounds.y - 8.0 ||
        wpC.x > ambient.dynShadowBounds.z + 8.0 || wpC.y > ambient.dynShadowBounds.w + 8.0) return 0.0;
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    if (any(lessThan(wpC, vec2(8.0))) || any(greaterThanEqual(wpC, wSize - 8.0))) return 0.0;
    if (!coversCaster(wpC, wSize)) return 0.0;
    ivec2 ic = ivec2(floor(wpC));
    float dMin = texelFetch(worldDepthMap, ic, 0).r;
    dMin = min(dMin, texelFetch(worldDepthMap, ic + ivec2(-6, -4), 0).r);
    dMin = min(dMin, texelFetch(worldDepthMap, ic + ivec2( 6, -4), 0).r);
    dMin = min(dMin, texelFetch(worldDepthMap, ic + ivec2(-6,  4), 0).r);
    dMin = min(dMin, texelFetch(worldDepthMap, ic + ivec2( 6,  4), 0).r);
    if (dMin >= 0.9999) return 0.0;

    const float KW[5] = float[5](0.0625, 0.25, 0.375, 0.25, 0.0625);
    float acc = 0.0;
    for (int iy = -2; iy <= 2; iy++) {
        float wy = KW[iy + 2];
        for (int ix = -2; ix <= 2; ix++) {
            vec3 q = vec3(here.xy + vec2(float(ix), float(iy)) * 0.050, here.z + 0.055);
            acc += dynamicSimOccAt(q, 0.10) * (KW[ix + 2] * wy);
        }
    }
    return clamp(1.0 - exp(-acc * 2.6), 0.0, 1.0);
}

float offLotGroundAO(vec3 here, float scale, out float outContact) {
    ivec2 limit = ivec2(ambient.extent.xy) - 1;
    vec2 snapScene = floor(sceneOf(here) * 0.5) * 2.0 + 1.0;
    const float DY[3] = float[3](-8.5, -3.5, 2.0);
    float bestC = 0.0, sumC = 0.0;
    float bestH = 0.0, sumH = 0.0;
    for (int r = 0; r < 3; r++) {
        float sy = ambient.view.y + (snapScene.y + DY[r]) * scale;
        if (sy < 0.0 || sy > float(limit.y)) continue;
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++) {
            float sx = ambient.view.x + (snapScene.x + float(c) * 2.5) * scale;
            if (sx < 0.0 || sx > float(limit.x)) continue;
            ivec2 sp = ivec2(int(floor(sx)), iy);
            float qDepth = texelFetch(depthMap, sp, 0).r;
            if (qDepth >= 1.0) continue;
            vec2 qScene = (vec2(sp) + 0.5 - ambient.view.xy) / scale;
            vec3 qLot = lotPoint(qScene, (0.62 - qDepth) / 0.003, false, ambient.frame.xy);
            float dz = qLot.z - here.z;
            if (dz < -0.10 || dz > 0.72) continue;
            float dxy = length(qLot.xy - here.xy);
            if (dxy > 0.48) continue;
            float zW = smoothstep(-0.10, 0.01, dz) * (1.0 - smoothstep(0.42, 0.72, dz));
            float cHit = (1.0 - smoothstep(0.04, 0.34, dxy)) * zW;
            float hHit = (1.0 - smoothstep(0.06, 0.48, dxy)) * zW;
            bestC = max(bestC, cHit);
            sumC += cHit;
            bestH = max(bestH, hHit);
            sumH += hHit;
        }
    }
    outContact = clamp(bestC * 0.62 + min(sumC * 0.025, 0.16), 0.0, 0.76);
    return clamp(bestH * 0.38 + min(sumH * 0.022, 0.18), 0.0, 0.56);
}

vec3 multiBounceAO(float ao, vec3 alb) {
    vec3 a = 2.0404 * alb - 0.3324;
    vec3 b = -4.7951 * alb + 0.6417;
    vec3 c = 2.7552 * alb + 0.6903;
    return max(vec3(ao), ((ao * a + b) * ao + c) * ao);
}

float voxelGroundAO(vec3 here, float simContact, int levelRow, ivec2 vSize, out float outContact) {
    vec3 baked = sampleBakedGroundAO(here.xy, levelRow, vSize);
    const float MOVER_SCALE = 0.52;
    float staticContact = clamp(baked.r * 0.78, 0.0, 1.0);
    float combinedContact = max(staticContact, simContact);
    outContact = staticContact + (combinedContact - staticContact) * mix(1.0, MOVER_SCALE, staticContact);
    float staticHemi = clamp(baked.b, 0.0, 1.0);
    float combinedHemi = max(staticHemi, clamp(staticHemi + simContact * 0.28, 0.0, 1.0));
    return staticHemi + (combinedHemi - staticHemi) * MOVER_SCALE;
}

float voxelWallAO(vec3 here, vec2 horizN, float floorZ, ivec2 vSize, int vHalfH, float vTopMarginHalf, ivec2 vSliceMax, vec2 lotSz) {
    vec2 tang = vec2(-horizN.y, horizN.x);
    vec2 faceAt = here.xy + ambient.frame.w + horizN * 0.22;
    ivec2 faceCell = ivec2(floor(faceAt));
    int wallRow = storyRowAt(faceCell, here.z, here.z, 0.15);
    int faceRoom = effectiveRoomAt(faceCell, wallRow, fract(faceAt));
    const vec3 OFF[8] = vec3[8](
        vec3(0.22, -0.10,  0.04),
        vec3(0.23,  0.10,  0.04),
        vec3(0.25,  0.00,  0.14),
        vec3(0.32,  0.00,  0.08),
        vec3(0.28,  0.00,  0.34),
        vec3(0.45,  0.00,  0.50),
        vec3(0.30, -0.14, -0.22),
        vec3(0.30,  0.14, -0.22)
    );
    const float W[8] = float[8](1.0, 1.0, 0.85, 0.60, 0.72, 0.50, 0.62, 0.62);
    float ceilLim = floorZ + STORY_HEIGHT - 0.14;
    float floorLim = floorZ + 0.12;
    float sum = 0.0;
    float wSum = 0.0;
    for (int i = 0; i < 8; i++) {
        vec3 o = OFF[i];
        float qz = here.z + o.z;
        if (i >= 4 && i <= 5 && qz > ceilLim) continue;
        if (i >= 6 && qz < floorLim) continue;
        vec3 q = vec3(here.xy + horizN * o.x + tang * o.y, qz);
        vec2 qAt = q.xy + ambient.frame.w;
        ivec2 qCell = ivec2(floor(qAt));
        float sameRoom = effectiveRoomAt(qCell, wallRow, fract(qAt)) == faceRoom ? 1.0 : 0.0;
        float occ = sameRoom > 0.5 ? dualViewHullAtPrecomp(q, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz, 0.75) : 0.0;
        sum += occ * W[i];
        wSum += W[i];
    }
    float raw = sum / max(wSum, 1e-4);
    return clamp((raw - 0.035) * 1.32, 0.0, 1.0);
}

float simWallProximityAO(vec3 here, vec2 horizN) {
    if (ambient.shadowView.w <= 0.5) return 0.0;
    vec3 probe = vec3(here.xy + horizN * 0.22, here.z);
    vec2 sc = sceneOf(probe);
    vec2 wp = ambient.shadowView.xy + sc * ambient.shadowView.z;
    if (wp.x < ambient.dynShadowBounds.x - 8.0 || wp.y < ambient.dynShadowBounds.y - 8.0 ||
        wp.x > ambient.dynShadowBounds.z + 8.0 || wp.y > ambient.dynShadowBounds.w + 8.0) return 0.0;
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    if (any(lessThan(wp, vec2(6.0))) || any(greaterThanEqual(wp, wSize - 6.0))) return 0.0;
    if (!coversCaster(wp, wSize)) return 0.0;
    ivec2 ic = ivec2(floor(wp));
    float dMin = texelFetch(worldDepthMap, ic, 0).r;
    dMin = min(dMin, texelFetch(worldDepthMap, ic + ivec2(-5, 0), 0).r);
    dMin = min(dMin, texelFetch(worldDepthMap, ic + ivec2( 5, 0), 0).r);
    if (dMin >= 0.9999) return 0.0;

    vec2 tang = vec2(-horizN.y, horizN.x);
    float o0 = dynamicSimOccAt(vec3(here.xy + horizN * 0.14, here.z), 0.14);
    float o1 = dynamicSimOccAt(vec3(here.xy + horizN * 0.25 + tang * 0.10, here.z + 0.04), 0.15);
    float o2 = dynamicSimOccAt(vec3(here.xy + horizN * 0.25 - tang * 0.10, here.z + 0.04), 0.15);
    float o3 = dynamicSimOccAt(vec3(here.xy + horizN * 0.38, here.z - 0.06), 0.16);
    return clamp(0.38 * o0 + 0.24 * o1 + 0.24 * o2 + 0.14 * o3, 0.0, 1.0);
}

vec3 sampleStoryBounce(vec2 lotXY, int levelRow, int stories, vec2 camLotSz, ivec2 bSize) {
    if (bSize.x <= 1 || levelRow < 0 || levelRow >= stories) return vec3(0.0);
    int cols = min(stories, 4);
    int rows = max(1, (stories + 3) / 4);
    float sliceW = float(bSize.x) / float(cols);
    float sliceH = float(bSize.y) / float(rows);
    int colIdx = levelRow & 3;
    int rowIdx = levelRow >> 2;
    vec2 localPx = clamp((lotXY / camLotSz) * vec2(sliceW, sliceH), vec2(0.5), vec2(sliceW - 0.5, sliceH - 0.5));
    vec2 uv = (vec2(float(colIdx) * sliceW, float(rowIdx) * sliceH) + localPx) / vec2(bSize);
    vec4 tap = textureLod(bounceMap, uv, 0.0);
    return tap.a > 0.02 ? tap.rgb / max(tap.a, 0.05) : vec3(0.0);
}

vec3 gatherRoomBounceGI(vec3 here, vec2 horizN, vec2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount) {
    ivec2 bSize = textureSize(bounceMap, 0);
    if (bSize.x <= 1 || ambient.skyExtra.w <= 0.001) return vec3(0.0);
    int orient = int(ambient.clouds.z + 0.5);
    vec2 camLotSz = max((orient & 1) == 0 ? ambient.drift.zw : ambient.drift.wz, vec2(1.0));
    vec2 surfFwd = normalize(mix(vec2(0.70710678, 0.70710678), length(horizN) > 0.15 ? horizN : vec2(0.70710678, 0.70710678), isVertical));
    float frontPush = mix(0.30, 0.0, max(onFlatFloor, onDynamicSim));
    vec2 probeXY = here.xy + surfFwd * frontPush;
    vec2 atHere = probeXY + ambient.frame.w;
    ivec2 cellHere = ivec2(floor(atHere));
    ivec4 data = indoorCell(cellHere, 0);
    float base = floorHeight(data.g, 0, here.z);
    int levelRow = clamp(int(floor((here.z - base + 0.18) / STORY_HEIGHT)), 0, storiesCount - 1);
    bool clearFloor = structureDistance(data) >= 3;
    if (levelRow > 0) data = indoorCell(cellHere, levelRow);
    int roomHere = cellRoom(data, atHere - vec2(cellHere));

    vec2 tang = vec2(-surfFwd.y, surfFwd.x);
    vec2 off0, off1, off2, off3, off4;
    vec4 w14;
    float w0;
    if (onFlatFloor < 0.5 && onDynamicSim < 0.5 && isVertical > 0.35) {
        off0 = surfFwd * 0.35;
        off1 = surfFwd * 0.92 + tang * 0.52;
        off2 = surfFwd * 0.92 - tang * 0.52;
        off3 = surfFwd * 1.62 + tang * 0.82;
        off4 = surfFwd * 1.62 - tang * 0.82;
        w0 = 0.28; w14 = vec4(0.22, 0.22, 0.14, 0.14);
    } else if (onFlatFloor > 0.5) {
        off0 = vec2(0.0);
        off1 = vec2( 0.85,  0.35);
        off2 = vec2(-0.85, -0.35);
        off3 = vec2(-0.35,  0.85);
        off4 = vec2( 0.35, -0.85);
        w0 = 0.24; w14 = vec4(0.19);
    } else {
        off0 = surfFwd * 0.28;
        off1 = surfFwd * 0.88 + tang * 0.48;
        off2 = surfFwd * 0.88 - tang * 0.48;
        off3 = -surfFwd * 0.55 + tang * 0.55;
        off4 = -surfFwd * 0.55 - tang * 0.55;
        w0 = 0.30; w14 = vec4(0.22, 0.22, 0.13, 0.13);
    }

    vec3 acc = vec3(0.0);
    float wSum = 0.0;
    for (int k = 0; k < 5; k++) {
        vec2 offK = k == 0 ? off0 : (k == 1 ? off1 : (k == 2 ? off2 : (k == 3 ? off3 : off4)));
        float wK = k == 0 ? w0 : (k == 1 ? w14.x : (k == 2 ? w14.y : (k == 3 ? w14.z : w14.w)));
        vec2 qXY = probeXY + offK;
        if (any(lessThan(qXY, vec2(0.0))) || any(greaterThanEqual(qXY, camLotSz))) continue;
        vec2 qAt = qXY + ambient.frame.w;
        ivec2 qCell = ivec2(floor(qAt));
        if (!clearFloor && effectiveRoomAt(qCell, levelRow, qAt - vec2(qCell)) != roomHere) continue;
        vec3 b = sampleStoryBounce(qXY, levelRow, storiesCount, camLotSz, bSize);
        acc += b * wK;
        wSum += wK;
    }
    return wSum > 0.01 ? (acc / wSum) : vec3(0.0);
}
