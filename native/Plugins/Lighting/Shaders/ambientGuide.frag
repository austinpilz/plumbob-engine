#version 450

#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D ambientMap;
layout(set = 2, binding = 1) uniform sampler2D depthMap;
layout(set = 2, binding = 2) uniform sampler2D groundMap;
layout(set = 2, binding = 3) uniform sampler2D liftMap;
layout(set = 2, binding = 4) uniform sampler2D simMaskMap;
layout(set = 2, binding = 5) uniform sampler2D builtSurfaceMap;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;

#include "lightingSurface.glsl"

int lightContrast(ivec2 cell) {
    vec3 lo = vec3(2.0);
    vec3 hi = vec3(-1.0);
    ivec2 limit = textureSize(ambientMap, 0) - 1;
    for (int y = -1; y <= 2; y++) {
        for (int x = -1; x <= 2; x++) {
            vec3 c = texelFetch(ambientMap, clamp(cell + ivec2(x, y), ivec2(0), limit), 0).rgb;
            lo = min(lo, c);
            hi = max(hi, c);
        }
    }
    vec3 span = hi - lo;
    float contrast = max(span.r, max(span.g, span.b));
    return contrast <= 0.008 ? GUIDE_FLAT : contrast <= 0.04 ? GUIDE_SMOOTH : 0;
}

void main() {
    ivec2 cell = ivec2(gl_FragCoord.xy);
    ivec2 pixel = clamp(ivec2(termPixel(vec2(cell), ambient.extent.w)), ivec2(0), ivec2(ambient.extent.xy) - 1);
    SurfaceSample s = surfaceSampleAt(pixel, textureSize(liftMap, 0).x > 1, textureSize(simMaskMap, 0).x > 1);
    int kind = s.floorMesh ? GUIDE_FLOOR : dot(s.wallNormal, s.wallNormal) > 0.01 ? GUIDE_WALL : s.cls;
    // Keep subpixel depth in a separate half float. The low three flag bits hold kind + 1, with zero for empty.
    float key = s.cls < 0 ? 0.0 : s.z / DEPTH_UNIT;
    color = vec4(round(key), key - round(key), float(lightContrast(cell) | (kind + 1)), s.soft);
}
