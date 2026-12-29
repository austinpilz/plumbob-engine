#version 450
#extension GL_GOOGLE_include_directive : require
#include "vehicle.glsl"

layout(location = 0) out vec4 color;

void main() {
    vec2 side = vec2(-car.direction.y, car.direction.x);
    vec2 road = (gl_FragCoord.xy / car.footprint.zw - vec2(0.5, 0.0)) * vec2(8.0, 7.0);
    vec3 point = vec3(car.source.xy + car.direction.xy * road.y + side * road.x, car.body.z);
    color = vec4(headlights(point, side, road.x, road.y, true, vec3(0.0)), 0.0, 0.0, 1.0);
}
