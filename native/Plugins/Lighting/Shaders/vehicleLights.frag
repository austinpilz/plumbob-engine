#version 450
#extension GL_GOOGLE_include_directive : require
#include "vehicle.glsl"

layout(set = 2, binding = 4) uniform sampler2D depthMap;
layout(set = 2, binding = 5) uniform sampler2D groundMap;
layout(set = 2, binding = 6) uniform sampler2D albedoMap;
layout(set = 2, binding = 7) uniform sampler2D lightMap;
layout(set = 2, binding = 8) uniform sampler2D roadMap;
layout(set = 2, binding = 9) uniform sampler2D spriteMap;
layout(set = 2, binding = 10) uniform sampler2D simMaskMap;
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 grassLight;

float lensLight(vec2 scene, vec2 lens, float key, bool front, vec3 surface) {
    vec2 delta = scene - lens;
    vec2 radius = front ? car.body.y * vec2(0.88, 1.32) : vec2(3.2);
    vec2 uv = delta / max(radius, vec2(0.9 / car.view.z));
    float d = dot(uv, uv);
    if (d > (front ? 1.2 : 36.0)) return 0.0;
    float height = car.body.x;
    float lensKey = (lens.y - car.frame.y + height * 52.8) / 16.0;
    ivec2 at = ivec2(lens * car.view.z + car.view.xy);
    if (any(lessThan(at, ivec2(0))) || any(greaterThanEqual(at, textureSize(depthMap, 0)))) return 0.0;
    float centre = texelFetch(depthMap, at, 0).r;
    float foreground = max(key, (0.62 - centre) / 0.003) - lensKey;
    float visible = 1.0 - smoothstep(0.55, 1.05, foreground);
    if (front) {
        float glass = min(surface.r, min(surface.g, surface.b));
        return visible * (1.0 - smoothstep(0.78, 1.2, d)) * smoothstep(0.014, 0.105, glass) * (glass + 0.32);
    }
    return visible * (0.95 * exp(-1.35 * d) + 0.15 * exp(-0.15 * d));
}

vec3 surfaceNormal(ivec2 pixel, float depth) {
    if (textureSize(simMaskMap, 0).x > 1) {
        vec4 sim = texelFetch(simMaskMap, pixel, 0);
        if (sim.r > 0.5) return normalize(sim.gba * 2.0 - 1.0);
    }
    // Fit a plane across the quantized sprite depth, excluding jumps at silhouettes.
    ivec2 limit = textureSize(depthMap, 0) - 1;
    float stepPx = max(1.0, 1.8 * car.view.z);
    vec3 moment = vec3(0.0);
    vec2 gradient = vec2(0.0);
    vec4 mean = vec4(0.0);
    for (int y = -2; y <= 2; ++y) {
        for (int x = -2; x <= 2; ++x) {
            ivec2 offset = ivec2(round(vec2(x, y) * stepPx));
            float tap = texelFetch(depthMap, clamp(pixel + offset, ivec2(0), limit), 0).r;
            vec2 d = vec2(offset) / car.view.z;
            float key = (depth - tap) / 0.003;
            float weight = (1.0 - smoothstep(0.22, 0.43, abs(key))) / (1.0 + dot(d, d) * 0.10);
            mean += weight * vec4(d, key, 1.0);
            gradient += weight * d * key;
            moment += weight * d.xxy * d.xyy;
        }
    }
    gradient -= mean.xy * mean.z / mean.w;
    moment -= mean.xxy * mean.xyy / mean.w;
    moment.xz += vec2(0.01);
    vec2 slope = (moment.zx * gradient - moment.y * gradient.yx) / (moment.x * moment.z - moment.y * moment.y);
    vec3 dx = lotPoint(vec2(1, 0), slope.x, false, vec2(0));
    vec3 dy = lotPoint(vec2(0, 1), slope.y, false, vec2(0));
    return normalize(cross(dx, dy));
}

float spriteEdgeLight(ivec2 pixel, vec2 side) {
    const ivec2 axes[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
    ivec2 limit = textureSize(depthMap, 0) - 1;
    int reach = clamp(int(ceil(car.view.z * 0.75)), 1, 4);
    for (int i = 0; i < 4; ++i) {
        ivec2 at = clamp(pixel + axes[i] * reach, ivec2(0), limit);
        float depth = texelFetch(depthMap, at, 0).r;
        if (depth >= 1.0 || texelFetch(spriteMap, at, 0).a < 0.5) continue;
        vec2 scene = (vec2(at) + 0.5 - car.view.xy) / car.view.z;
        vec3 point = lotPoint(scene, (0.62 - depth) / 0.003, false, car.frame.xy);
        vec3 delta = point - car.source.xyz;
        float ahead = dot(delta.xy, car.direction.xy);
        if (ahead <= 0.0 || ahead >= 7.0) return 0.0;
        return headlights(point, side, dot(delta.xy, side), ahead, false, surfaceNormal(at, depth));
    }
    return 0.0;
}

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec2 scene = (gl_FragCoord.xy - car.view.xy) / car.view.z;
    float depth = texelFetch(depthMap, pixel, 0).r;
    bool ground = depth >= 1.0;
    if (ground) depth = texelFetch(groundMap, pixel, 0).r;
    if (depth >= 1.0) discard;
    float key = (0.62 - depth) / 0.003 + (ground ? car.view.w : 0.0);
    vec3 point = lotPoint(scene, key, ground, car.frame.xy);
    bool front = car.direction.w > 0.0;
    vec3 warm = vec3(1.0, 0.82, 0.51);
    vec3 tint = front ? warm : vec3(1.0, 0.026, 0.009) * (0.28 + 0.59 * (-car.direction.w - 1.0));
    vec3 surface = texelFetch(albedoMap, pixel, 0).rgb;
    vec3 light = tint * (lensLight(scene, car.lenses.xy, key, front, surface)
                       + lensLight(scene, car.lenses.zw, key, front, surface));
    if (front && ground) light = vec3(0.0);
    vec3 delta = point - car.source.xyz;
    float ahead = dot(delta.xy, car.direction.xy);
    vec2 side = vec2(-car.direction.y, car.direction.x);
    float across = dot(delta.xy, side);
    float shade = 0.0;
    if (ground && car.body.w > 0.5 && abs(point.z - car.body.z) < 0.4) {
        vec2 edge = vec2(max(ahead, -ahead - car.footprint.x), abs(across) - car.footprint.y);
        float distanceToBody = length(max(edge + 0.35, 0.0)) - 0.35;
        shade = 0.72 * (1.0 - smoothstep(-0.32, 0.48, distanceToBody));
    }
    float energy = 0.0;
    if (ahead > 0.0 && ahead < 7.0 && delta.z < 0.65 && delta.z > -1.6) {
        if (ground && abs(point.z - car.body.z) < 0.04) {
            vec2 uv = vec2(0.5 + across / 8.0, ahead / 7.0);
            if (abs(across) < 4.0) energy = textureLod(roadMap, uv, 0.0).r;
        } else {
            vec3 normal = ground ? vec3(0.0) : surfaceNormal(pixel, depth);
            energy = headlights(point, side, across, ahead, ground, normal);
        }
        vec3 reflected = surface * 0.82 + 0.039;
        if (ground) {
            vec4 sprite = texelFetch(spriteMap, pixel, 0);
            if (sprite.a > 0.0) {
                vec3 edge = min(sprite.rgb, surface) * 0.82 + 0.039 * sprite.a;
                reflected -= edge;
                light += warm * edge * spriteEdgeLight(pixel, side);
            }
        }
        light += warm * reflected * energy;
    }
    if (shade == 0.0 && all(equal(light, vec3(0.0)))) discard;
    color = vec4(light, shade) * car.direction.z;
    grassLight = texelFetch(lightMap, pixel, 0);
    if (ground) grassLight.rgb += warm * (0.53 * energy * car.direction.z);
}
