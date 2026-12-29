struct GroundCover {
    float paved;
    float water;
    float cement;
};

float cornerWeight(vec2 f, int i) {
    return ((i & 1) == 1 ? f.x : 1.0 - f.x) * ((i >> 1) == 1 ? f.y : 1.0 - f.y);
}

GroundCover surroundingsCover(vec2 sourcePoint, bool autumn) {
    GroundCover result = GroundCover(0.0, 0.0, 0.0);
    ivec2 size = textureSize(surMask, 0);
    float margin = ambient.seasonExtra2.w;
    if (size.x <= 4 || margin <= 0.5) return result;
    vec2 cell = sourcePoint + margin - 0.5;
    ivec2 base = ivec2(floor(cell));
    vec2 f = fract(cell);
    vec2 hard = clamp((f - 0.5) / 0.4 + 0.5, 0.0, 1.0);
    for (int i = 0; i < 4; i++) {
        ivec2 at = clamp(base + ivec2(i & 1, i >> 1), ivec2(0), size - 1);
        int bits = int(texelFetch(surMask, at, 0).r * 255.0 + 0.5);
        if ((bits & 80) != 0) result.paved += cornerWeight(autumn ? hard : f, i);
        if ((bits & 128) != 0) result.cement += cornerWeight(hard, i);
        if (!autumn && (bits & 32) != 0) result.water += cornerWeight(f, i);
    }
    if (!autumn) result.paved = smoothstep(0.50, 0.95, result.paved);
    return result;
}

GroundCover groundCoverAt(vec2 q, bool autumn) {
    vec2 sourcePoint = lotSource(q);
    bool scenery = any(lessThan(sourcePoint, vec2(1.0))) || any(greaterThan(sourcePoint, ambient.drift.zw - 1.0));
    bool hasSur = scenery && textureSize(surMask, 0).x > 4 && ambient.seasonExtra2.w > 0.5;
    GroundCover result = GroundCover(0.0, 0.0, 0.0);
    if (hasSur) {
        result = surroundingsCover(sourcePoint, autumn);
        if (!autumn) return result;
    }

    vec2 size = ambient.drift.zw;
    int orientation = int(ambient.clouds.z + 0.5);
    if (orientation == 1 || orientation == 3) size = size.yx;
    vec2 edge = clamp(q, vec2(1.5), size - vec2(1.5));
    ivec2 inward = ivec2(sign(edge - q));
    vec2 beyond = abs(edge - q);
    int reach = min(12, int(ceil(max(beyond.x, beyond.y) - 0.5)));
    vec2 cell = edge + ambient.frame.w - 0.5;
    ivec2 base = ivec2(floor(cell));
    vec2 f = fract(cell);
    vec2 road = autumn ? clamp((f - 0.5) / 0.4 + 0.5, 0.0, 1.0) : f;
    vec2 cementCell = q + ambient.frame.w - 0.5;
    ivec2 cementBase = ivec2(floor(cementCell));
    vec2 cement = clamp((fract(cementCell) - 0.5) / 0.4 + 0.5, 0.0, 1.0);
    for (int i = 0; i < 4; i++) {
        ivec2 corner = ivec2(i & 1, i >> 1);
        ivec2 at = base + corner;
        ivec4 data = indoorCell(at, 0);
        if (!scenery) {
            ivec4 slab = cementBase == base ? data : indoorCell(cementBase + corner, 0);
            if (slab.g != 0 && slab.r < 2 && (slab.b & 128) != 0)
                result.cement += cornerWeight(cement, i);
        }
        if (data.r >= 2) continue;
        if (data.g != 0 && (data.b & 32) != 0) result.water += cornerWeight(f, i);
        if (hasSur || (data.b & 16) == 0 || (data.b & 160) != 0) continue;
        if (scenery) {
            bool street = reach <= 0 || (data.b & 64) != 0;
            for (int k = 1; k < reach && street; k++) street = (indoorCell(at + inward * k, 0).b & 64) != 0;
            if (!street) continue;
        }
        float weight = cornerWeight(road, i);
        int part = data.b & 7;
        if (part != 0) {
            vec2 toward = part == 1 ? vec2(1.0, -1.0) : part == 2 ? vec2(-1.0, 1.0) : part == 3 ? vec2(-1.0) : vec2(1.0);
            weight *= smoothstep(-0.06, 0.06, dot(edge + ambient.frame.w - vec2(at) - 0.5, toward));
        }
        result.paved += weight;
    }
    if (!autumn) result.paved = smoothstep(0.50, 0.95, result.paved);
    return result;
}

float dirtField(vec2 l) {
    vec2 w = vec2(valueNoise(l * 0.55 + 4.3), valueNoise(l * 0.55 + 19.7)) - 0.5;
    return valueNoise((l + w * 1.4) * 0.30 + 2.1) * 0.55
         + valueNoise(l * 0.95 + 13.7) * 0.30
         + valueNoise(l * 2.8 + 27.3) * 0.15;
}

float windSwellAt(vec2 l) {
    const vec2 wDir = vec2(0.9284767, 0.3713907);
    const vec2 wPerp = vec2(-0.3713907, 0.9284767);
    vec2 wCoord = vec2(dot(l, wDir) * 0.085, dot(l, wPerp) * 0.22);
    return valueNoise(wCoord + vec2(3.7, 7.1)) * 0.76 + valueNoise(l * 0.14 + 11.3) * 0.24;
}
