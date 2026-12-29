#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D heightMap;
layout(set = 2, binding = 1) uniform sampler2D dynamicFront;
layout(set = 2, binding = 2) uniform sampler2D dynamicBack;
layout(set = 2, binding = 3) uniform sampler2D voxelMap;
#include "objectHull.glsl"

layout(std140, set = 3, binding = 0) uniform Vehicle {
    vec4 view;
    vec4 frame;
    vec4 source;
    vec4 direction;
    vec4 lenses;
    vec4 body;
    vec4 shadowView;
    vec4 footprint;
    vec4 blocker;
    vec4 lot;
} car;

float coverage(vec4 samples, vec2 pixel) {
    vec2 f = fract(pixel - 0.5);
    return mix(mix(samples.w, samples.z, f.x), mix(samples.x, samples.y, f.x), f.y);
}

float dynamicBlocker(vec3 q, float halfStep) {
    if (car.shadowView.w < 0.5) return 0.0;
    vec2 scene = car.frame.xy + vec2(32.0 * (q.x - q.y), 16.0 * (q.x + q.y) - 40.0 * q.z);
    vec2 pixel = car.shadowView.xy + car.shadowView.z * scene;
    vec2 size = vec2(textureSize(dynamicFront, 0));
    if (any(lessThan(pixel, vec2(0.5))) || any(greaterThanEqual(pixel, size - 0.5))) return 0.0;
    vec4 front = textureGather(dynamicFront, pixel / size);
    if (all(greaterThanEqual(front, vec4(1.0)))) return 0.0;
    vec4 back = textureGather(dynamicBack, pixel / size);
    float key = q.x + q.y + 0.81649658 * q.z;
    vec4 inside = smoothstep(-0.09, 0.04, (0.62 - front) / 0.003 - key + halfStep)
                * smoothstep(-0.09, 0.04, key + halfStep - (0.62 - back) / 0.003);
    return coverage(inside * step(vec4(0.0001), back), pixel);
}

float visibility(vec3 lamp, vec3 point, float distanceAhead, bool ground) {
    if (car.body.w < 0.5 || distanceAhead <= 0.4) return 1.0;
    vec2 size = vec2(textureSize(heightMap, 0));
    ivec2 voxels = textureSize(voxelMap, 0);
    int top = 64 + 256 * voxelAoRows(voxels);
    int halfHeight = voxels.x / 2 + 64 + top;
    vec3 ray = (lamp - point) / distanceAhead;
    float stride = ground ? 0.04 : 0.0625;
    float halfStep = 0.5 * stride * abs(ray.x + ray.y + 0.81649658 * ray.z);
    float start = ground ? 0.025 : 0.14;
    float light = 1.0;
    for (float d = start; d < distanceAhead - 0.35; d += stride) {
        vec3 q = point + d * ray;
        float blocked = dynamicBlocker(q, halfStep);
        vec2 pixel = (q.xy + car.frame.w) * car.frame.z;
        if (all(greaterThanEqual(pixel, vec2(0.5))) && all(lessThan(pixel, size - 0.5))) {
            vec4 tops = (0.5 - textureGather(heightMap, pixel / size)) * HEIGHT_RANGE;
            float obstacle = coverage(smoothstep(0.04, 0.18, tops - q.z), pixel);
            if (obstacle > blocked && voxels.x > 1) {
                float hull = evalHullInterval3D(q, 0.5 * stride * ray, 0.10, 0.02, voxels, halfHeight,
                    float(top), ivec2(voxels.x, halfHeight) - 1, car.lot.xy, 1.0 / vec2(voxels));
                obstacle = min(obstacle, hull);
            }
            blocked = max(blocked, obstacle);
        }
        light = min(light, 1.0 - blocked);
        if (light < 0.01) break;
    }
    return light;
}

float beam(vec3 point, vec2 side, float across, float ahead, float offset, float falloff, bool ground, vec3 normal) {
    float spread = 0.38 + 0.25 * ahead;
    float x = (across - offset) / spread;
    float profile = 0.83 * exp(-1.4 * x * x) + 0.17 * exp(-0.48 * x * x);
    profile *= falloff;
    if (ahead > car.blocker.x) {
        float atRear = mix(offset, across, car.blocker.x / ahead);
        float edge = abs(atRear - car.blocker.y) - car.blocker.z;
        float shadow = 1.0 - smoothstep(-0.1, 0.1, edge);
        profile *= 1.0 - shadow * smoothstep(car.blocker.x, car.blocker.x + 0.55, ahead);
    }
    if (profile < 0.003) return 0.0;
    vec3 lamp = car.source.xyz + vec3(side * offset, 0.0);
    if (!ground) {
        float facing = dot(normal, normalize(lamp - point));
        float wrap = 0.40 * (1.0 - smoothstep(0.15, 0.8, abs(normal.z)));
        profile *= smoothstep(0.04 - wrap, 0.65, facing);
        if (profile < 0.003) return 0.0;
        point += 0.045 * normal;
    }
    float lit = visibility(lamp, point, ahead, ground);
    if (ground && car.body.w > 0.5) {
        vec3 rim = vec3(side * (car.body.y * 0.016), 0.0);
        lit = 0.5 * lit + 0.25 * (visibility(lamp - rim, point, ahead, ground)
                              + visibility(lamp + rim, point, ahead, ground));
    }
    return profile * lit;
}

float headlights(vec3 point, vec2 side, float across, float ahead, bool ground, vec3 normal) {
    float dz = point.z - car.source.z;
    float falloff = smoothstep(0.0, 0.8, ahead) * (1.0 - smoothstep(1.2, 7.0, ahead));
    falloff *= (1.0 - smoothstep(-0.1, 0.65, dz)) * smoothstep(-1.6, -0.85, dz);
    return beam(point, side, across, ahead, car.source.w, falloff, ground, normal)
         + beam(point, side, across, ahead, -car.source.w, falloff, ground, normal);
}
