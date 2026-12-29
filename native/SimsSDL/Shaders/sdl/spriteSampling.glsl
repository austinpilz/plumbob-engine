bool opaqueFootprint(vec4 c00, vec4 c10, vec4 c01, vec4 c11) {
    return min(min(c00.a, c10.a), min(c01.a, c11.a)) >= 0.99;
}

vec4 magnifiedSpriteColor(vec2 f, vec2 fw, vec4 c00, vec4 c10, vec4 c01, vec4 c11) {
    vec2 w = smoothstep(0.5 - 0.5 * fw, 0.5 + 0.5 * fw, f);
    return mix(mix(c00, c10, w.x), mix(c01, c11, w.x), w.y);
}
