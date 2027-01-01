#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"
layout(set = 2, binding = 0) uniform sampler2D voxelMap;
layout(set = 2, binding = 1) uniform sampler2D contactMap;
layout(set = 2, binding = 2) uniform sampler2D heightMap;
#define LAMP_DEPTH_PASS
#include "ambientUniforms.glsl"
#include "objectHull.glsl"
layout(location = 0) out vec4 depths;

// Mirror the one-texel border across the octahedron seam for lampVisibility.
vec3 lampDirection(vec2 p) {
    if (abs(p.x) > 1.0) p = vec2(2.0 * sign(p.x) - p.x, -p.y);
    if (abs(p.y) > 1.0) p = vec2(-p.x, 2.0 * sign(p.y) - p.y);
    vec3 n = vec3(p, abs(p.x) + abs(p.y) - 1.0);
    n.xy -= clamp(n.z, 0.0, 1.0) * (2.0 * step(vec2(0.0), n.xy) - 1.0);
    return normalize(n);
}

void main() {
    depths = vec4(1000.0);
    float size = ambient.lampAtlas.x;
    ivec2 cell = ivec2(gl_FragCoord.xy / size);
    int index = cell.y * 8 + cell.x;
    vec4 lamp = ambient.lamps[index];
    if (lamp.w == 0.0) return;
    vec3 origin = lotPoint(lamp.xy, lamp.z, false, ambient.frame.xy);
    bool fire = lamp.w < 0.0;
    vec2 p = (gl_FragCoord.xy - vec2(cell) * size - 1.0) / (size - 2.0);
    vec3 dir = lampDirection(p * 2.0 - 1.0);
    // The projected distance used by the lamp falloff grows by at least 44 pixels per tile.
    float span = ambient.lamp.y * (fire ? 1.50 : 1.35) / 44.0 + 0.3;
    vec2 grid = vec2(textureSize(heightMap, 0));
    ivec2 vs = textureSize(voxelMap, 0);
    int rows = voxelAoRows(vs);
    int halfH = vs.x / 2 + 128 + 256 * rows;
    float margin = float(64 + 256 * rows);
    ivec2 sliceMax = ivec2(vs.x - 1, halfH - 1);
    vec2 invVS = 1.0 / vec2(vs);
    vec2 lot = max(ambient.drift.zw, vec2(1.0));
    int columns = textureSize(contactMap, 0).x;
    ivec2 cachedCell = ivec2(-1);
    ivec4 bounds = ivec4(0);
    float rate = max(max(abs(dir.x), abs(dir.y)), 1e-4);
    float horizontal = length(dir.xy);
    vec2 radial = horizontal > 1e-4 ? dir.xy * (0.42 / horizontal) : vec2(0.42, 0.0);
    float start = fire ? 0.52 : 0.46;
    float r = start;
    const int steps = 96;
    const float growth = 0.00096;
    float baseStep = max(max(span / 125.0, 0.060), (span - start) / float(steps) - 0.5 * growth * float(steps - 1));
    for (int i = 0; i < steps && r < span; i++) {
        float dr = baseStep + float(i) * growth;
        float mid = r + 0.5 * dr;
        vec3 q = origin + mid * dir;
        r += dr;
        vec2 texel = (q.xy + ambient.frame.w) * ambient.frame.z;
        if (any(lessThan(texel, vec2(1.0))) || any(greaterThan(texel, grid - 1.0))) continue;
        float xy = mid * horizontal;
        bool under = xy < (fire ? 0.45 : 0.42);
        if (under && (fire || q.z > origin.z - 0.50)) continue;
        float fade = smoothstep(0.0, 0.18, mid - start);
        if (!fire) fade *= under ? (1.0 - smoothstep(0.26, 0.42, xy)) * smoothstep(0.50, 0.68, origin.z - q.z)
                                : smoothstep(0.42, 0.72, xy);
        if (fade < 0.125) continue;
        vec3 halfQ = 0.5 * dr * dir;
        float dz = abs(halfQ.z);
        vec3 a = under ? vec3(origin.xy + radial, q.z) : q;
        if (columns > 1 && !voxelColumnOverlap(a.xy, q.z - dz, q.z + dz, columns, lot, cachedCell, bounds)) {
            if (!under && bounds.r == 0 && cachedCell == voxelCell(q.xy, columns) && bounds.g > 1)
                r = max(r, mid + float(bounds.g - 1) * 0.125 / rate);
            continue;
        }
        float occ = evalHullInterval3D(a, halfQ, 0.27, 0.079, vs, halfH, margin, sliceMax, lot, invVS);
        if (occ < 0.125) continue;
        if (under) {
            vec3 b = vec3(origin.xy - radial, q.z);
            if (columns > 1 && !voxelColumnOverlap(b.xy, q.z - dz, q.z + dz, columns, lot, cachedCell, bounds)) continue;
            occ = min(occ, evalHullInterval3D(b, halfQ, 0.27, 0.079, vs, halfH, margin, sliceMax, lot, invVS));
        }
        // Each channel records the first distance at which a quarter of the beam is lost.
        vec4 thresholds = vec4(0.125, 0.375, 0.625, 0.875);
        depths = min(depths, mix(vec4(1000.0), vec4(mid), step(thresholds, vec4(fade * occ))));
        if (depths.w < 1000.0) break;
    }
}
