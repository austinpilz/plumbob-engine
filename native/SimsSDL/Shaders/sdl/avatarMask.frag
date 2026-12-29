#version 450
layout(set = 2, binding = 0) uniform sampler2D art;
layout(location = 0) in vec2 inUV;
layout(location = 1) flat in vec4 inTint;
layout(location = 2) in vec3 inNormal;
layout(location = 0) out vec4 color;
void main() {
    if (texture(art, inUV).a < 0.01) discard;
    vec3 n = dot(inNormal, inNormal) > 1e-6 ? normalize(inNormal.xzy) : vec3(0.0, 0.0, 1.0);
    color = vec4(1.0, n * 0.5 + 0.5);
}
