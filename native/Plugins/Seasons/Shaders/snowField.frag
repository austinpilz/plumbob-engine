#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D heightMap;
layout(set = 2, binding = 1) uniform sampler2D indoorMap;
layout(set = 2, binding = 2) uniform sampler2D overheadMap;
layout(set = 2, binding = 3) uniform sampler2D surMask;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 field0;
layout(location = 1) out vec4 field1;
#include "lotSurface.glsl"
#include "architecture.glsl"
#include "seasonCommon.glsl"
#include "groundCover.glsl"

float topAt(vec2 at) {
    vec2 gridSize = vec2(textureSize(heightMap, 0));
    return (0.5 - texture(heightMap, (at + ambient.frame.w) * ambient.frame.z / gridSize).r) * HEIGHT_RANGE;
}

float wallBank(vec2 q, float base) {
    float nearCheck = max(
        max(max(topAt(q + vec2(0.68, 0.0)), topAt(q - vec2(0.68, 0.0))),
            max(topAt(q + vec2(0.0, 0.68)), topAt(q - vec2(0.0, 0.68)))),
        max(max(topAt(q + vec2(0.48, 0.48)), topAt(q - vec2(0.48, 0.48))),
            max(topAt(q + vec2(0.48, -0.48)), topAt(q - vec2(0.48, -0.48)))));
    if (nearCheck <= base + 0.25) return 0.0;
    const vec2 DIRS8[8] = vec2[8](
        vec2(1.0, 0.0), vec2(0.70710678, 0.70710678),
        vec2(0.0, 1.0), vec2(-0.70710678, 0.70710678),
        vec2(-1.0, 0.0), vec2(-0.70710678, -0.70710678),
        vec2(0.0, -1.0), vec2(0.70710678, -0.70710678));
    float r1 = 0.0, r2 = 0.0, r3 = 0.0;
    for (int i = 0; i < 8; i++) {
        vec2 d = DIRS8[i];
        r1 += smoothstep(0.35, 1.35, topAt(q + d * 0.18) - base);
        r2 += smoothstep(0.35, 1.35, topAt(q + d * 0.36) - base);
        r3 += smoothstep(0.35, 1.35, topAt(q + d * 0.54) - base);
    }
    return clamp((r1 * 0.50 + r2 * 0.35 + r3 * 0.15) / 8.0, 0.0, 1.0);
}

void main() {
    vec2 q = gl_FragCoord.xy / SNOW_FIELD_TEXELS - SNOW_FIELD_MARGIN;
    float base = terrainBaseClamped(q, ambient.contact.w);
    vec3 p3 = vec3(q, base + 0.1);
    float inRoom = indoors(p3);
    float roomOut = 1.0 - smoothstep(0.32, 0.48, inRoom);

    float bank = wallBank(q, base);
    float overhead = smoothstep(1.1, 2.5, max(0.0, topAt(q) - base));
    overhead += smoothstep(1.1, 2.5, max(0.0, topAt(q + vec2(0.28, 0.0)) - base));
    overhead += smoothstep(1.1, 2.5, max(0.0, topAt(q - vec2(0.28, 0.0)) - base));
    overhead += smoothstep(1.1, 2.5, max(0.0, topAt(q + vec2(0.0, 0.28)) - base));
    overhead += smoothstep(1.1, 2.5, max(0.0, topAt(q - vec2(0.0, 0.28)) - base));
    overhead *= 0.2;

    vec2 l = lotSource(q);
    GroundCover cover = groundCoverAt(q, false);
    field0 = vec4(roomOut, bank, overhead, cover.paved);
    field1 = vec4(cover.water, cover.cement, windSwellAt(l), dirtField(l));
}
