const vec2 corners[6] = vec2[6](vec2(0, 0), vec2(1, 0), vec2(0, 1), vec2(0, 1), vec2(1, 0), vec2(1, 1));

vec2 spritePosition(vec4 rect, float alpha, vec4 depthInterval, inout vec2 uv) {
    vec2 pixel = rect.xy + uv * rect.zw;
    if (alpha < 0.0) pixel.x += (1.0 + alpha) * rect.w * (1.0 - uv.y);
    else if (depthInterval.x < depthInterval.y && depthInterval.z != 0.0 && rect.z > 0.0) {
        // Match spriteAtlas.vert coverage without moving the texture samples.
        float edge = ceil(pixel.x - 0.5);
        uv.x += (edge - pixel.x) / rect.z;
        pixel.x = edge;
    }
    return pixel;
}
