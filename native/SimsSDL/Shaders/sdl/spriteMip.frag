#version 450
#extension GL_GOOGLE_include_directive : require
#define SPRITE_MIP_BATCH
layout(set = 2, binding = 0) uniform sampler2D art0;
layout(set = 2, binding = 1) uniform sampler2D depth0;
layout(set = 2, binding = 2) uniform sampler2D art1;
layout(set = 2, binding = 3) uniform sampler2D depth1;
layout(set = 2, binding = 4) uniform sampler2D art2;
layout(set = 2, binding = 5) uniform sampler2D depth2;
layout(set = 2, binding = 6) uniform sampler2D art3;
layout(set = 2, binding = 7) uniform sampler2D depth3;
layout(location = 3) flat in uint inSlot;
layout(location = 4) flat in vec4 inDimensions;

vec4 fetchArt(ivec2 dims, ivec2 c) {
    ivec2 p = clamp(c, ivec2(0), dims - 1);
    switch (inSlot) {
        case 0u: return texelFetch(art0, p, 0);
        case 1u: return texelFetch(art1, p, 0);
        case 2u: return texelFetch(art2, p, 0);
        default: return texelFetch(art3, p, 0);
    }
}

float fetchDepth(ivec2 dims, ivec2 c) {
    ivec2 p = clamp(c, ivec2(0), dims - 1);
    switch (inSlot) {
        case 0u: return texelFetch(depth0, p, 0).r;
        case 1u: return texelFetch(depth1, p, 0).r;
        case 2u: return texelFetch(depth2, p, 0).r;
        default: return texelFetch(depth3, p, 0).r;
    }
}

vec4 sampleArt(vec2 uv, vec2 dx, vec2 dy) {
    switch (inSlot) {
        case 0u: return textureGrad(art0, uv, dx, dy);
        case 1u: return textureGrad(art1, uv, dx, dy);
        case 2u: return textureGrad(art2, uv, dx, dy);
        default: return textureGrad(art3, uv, dx, dy);
    }
}

#include "spriteDepth.glsl"
