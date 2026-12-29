bool opaqueFootprint(vec4 c00, vec4 c10, vec4 c01, vec4 c11) {
    return min(min(c00.a, c10.a), min(c01.a, c11.a)) >= 0.99;
}

vec4 nearestSpriteColor(vec2 f, vec4 c00, vec4 c10, vec4 c01, vec4 c11) {
    return f.y < 0.5 ? (f.x < 0.5 ? c00 : c10) : (f.x < 0.5 ? c01 : c11);
}
