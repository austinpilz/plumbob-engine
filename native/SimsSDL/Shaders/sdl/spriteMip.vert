#version 450
#extension GL_GOOGLE_include_directive : require
#include "spritePosition.glsl"

struct MipSprite {
    vec4 rect;
    vec4 dimensions;
    vec4 depthInterval;
    vec4 tint;
};
layout(std140, set = 1, binding = 0) uniform SpriteMipBatch {
    vec4 canvas;
    MipSprite sprites[4];
} batch;

layout(location = 0) out vec4 outRect;
layout(location = 1) flat out vec4 outTint;
layout(location = 2) flat out vec4 outDepthInterval;
layout(location = 3) flat out uint outSlot;
layout(location = 4) flat out vec4 outDimensions;

void main() {
    uint index = uint(gl_VertexIndex);
    outSlot = index / 6u;
    MipSprite sprite = batch.sprites[outSlot];
    vec2 uv = corners[index % 6u];
    vec2 pixel = spritePosition(sprite.rect, sprite.tint.a, sprite.depthInterval, uv);
    gl_Position = vec4(pixel.x / batch.canvas.x * 2.0 - 1.0, 1.0 - pixel.y / batch.canvas.y * 2.0, 0.0, 1.0);
    outRect = vec4(spriteRowOrigin(sprite.rect, sprite.tint.a, uv.y), 1.0 / sprite.rect.zw);
    outTint = sprite.tint.a < 0.0 ? vec4(sprite.tint.rgb, 1.0) : sprite.tint;
    outDepthInterval = sprite.depthInterval;
    outDimensions = sprite.dimensions;
}
