const float DEPTH_UNIT = 27.712813;

struct SurfaceSample {
    vec3 lot;
    vec2 wallNormal;
    float z;
    float soft;
    int cls;
    bool floorMesh;
};

SurfaceSample surfaceSampleAt(ivec2 pixel, bool hasLift, bool hasSimMask) {
    SurfaceSample s;
    s.lot = vec3(0.0);
    s.wallNormal = vec2(0.0);
    s.z = -1.0e5;
    s.soft = 0.0;
    s.cls = -1;
    s.floorMesh = false;

    float depth = texelFetch(depthMap, pixel, 0).r;
    bool terrain = depth >= 1.0;
    float scale = max(ambient.view.z, 0.25);
    vec4 lift = hasLift ? texelFetch(liftMap, pixel, 0) : vec4(0.0);
    if (terrain && lift.z <= 0.5) {
        ivec2 lim = max(ivec2(ambient.extent.xy) - 1, ivec2(0));
        int s1 = max(1, int(round(scale * 0.55)));
        int s2 = max(2, int(round(scale * 1.15)));
        float dL = min(
            texelFetch(depthMap, clamp(pixel - ivec2(s1, 0), ivec2(0), lim), 0).r,
            texelFetch(depthMap, clamp(pixel - ivec2(s2, 0), ivec2(0), lim), 0).r);
        if (dL < 1.0) {
            float dR = min(
                texelFetch(depthMap, clamp(pixel + ivec2(s1, 0), ivec2(0), lim), 0).r,
                texelFetch(depthMap, clamp(pixel + ivec2(s2, 0), ivec2(0), lim), 0).r);
            float dU = min(
                texelFetch(depthMap, clamp(pixel - ivec2(0, s1), ivec2(0), lim), 0).r,
                texelFetch(depthMap, clamp(pixel - ivec2(0, s2), ivec2(0), lim), 0).r);
            float dD = min(
                texelFetch(depthMap, clamp(pixel + ivec2(0, s1), ivec2(0), lim), 0).r,
                texelFetch(depthMap, clamp(pixel + ivec2(0, s2), ivec2(0), lim), 0).r);
            if (max(dR, max(dU, dD)) < 1.0 && abs(dL - dR) < 0.0018 && abs(dU - dD) < 0.0018) {
                depth = 0.25 * (dL + dR + dU + dD);
                terrain = false;
            }
        }
    }
    if (terrain) depth = texelFetch(groundMap, pixel, 0).r;
    if (depth >= 1.0) return s;

    vec2 scene = (vec2(pixel) + 0.5 - ambient.view.xy) / scale;
    float key = (0.62 - depth) / 0.003 + (terrain ? ambient.view.w : 0.0);
    vec3 surface = lotPoint(scene, key, terrain, ambient.frame.xy);
    int cls = terrain ? 1 : 0;

    if (hasLift) {
        if (lift.z > 0.5) {
            surface += vec3(1.25, 1.25, 1.0) * lift.y;
            key = surface.x + surface.y + 0.8 * surface.z;
            cls = 2;
        } else if (!terrain && lift.z < -0.002) {
            s.soft = clamp(-lift.z, 0.0, 1.0);
        }
    } else if (terrain) {
        key = surface.x + surface.y + 0.8 * surface.z;
    }

    if (cls == 0) {
        vec4 built = texelFetch(builtSurfaceMap, pixel, 0);
        int kind = int(built.a * 4.0 + 0.5);
        s.floorMesh = kind == 1;
        if (kind == 2) s.wallNormal = built.xy * 2.0 - 1.0;
        if (hasSimMask) s.soft = max(s.soft, texelFetch(simMaskMap, pixel, 0).r * 0.65);
    }

    s.lot = surface;
    s.z = key * DEPTH_UNIT;
    s.cls = cls;
    return s;
}

const int GUIDE_FLOOR = 3;
const int GUIDE_WALL = 4;
const int GUIDE_SMOOTH = 8;
const int GUIDE_FLAT = 16;
