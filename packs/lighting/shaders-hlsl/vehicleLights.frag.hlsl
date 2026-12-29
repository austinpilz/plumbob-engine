static const int2 _1969[4] = { int2(1, 0), int2(-1, 0), int2(0, 1), int2(0, -1) };

cbuffer Vehicle : register(b0, space3)
{
    float4 car_view : packoffset(c0);
    float4 car_frame : packoffset(c1);
    float4 car_source : packoffset(c2);
    float4 car_direction : packoffset(c3);
    float4 car_lenses : packoffset(c4);
    float4 car_body : packoffset(c5);
    float4 car_shadowView : packoffset(c6);
    float4 car_footprint : packoffset(c7);
    float4 car_blocker : packoffset(c8);
    float4 car_lot : packoffset(c9);
};

Texture2D<float4> voxelMap : register(t3, space2);
SamplerState _voxelMap_sampler : register(s3, space2);
Texture2D<float4> dynamicFront : register(t1, space2);
SamplerState _dynamicFront_sampler : register(s1, space2);
Texture2D<float4> dynamicBack : register(t2, space2);
SamplerState _dynamicBack_sampler : register(s2, space2);
Texture2D<float4> heightMap : register(t0, space2);
SamplerState _heightMap_sampler : register(s0, space2);
Texture2D<float4> depthMap : register(t4, space2);
SamplerState _depthMap_sampler : register(s4, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);
Texture2D<float4> spriteMap : register(t9, space2);
SamplerState _spriteMap_sampler : register(s9, space2);
Texture2D<float4> groundMap : register(t5, space2);
SamplerState _groundMap_sampler : register(s5, space2);
Texture2D<float4> albedoMap : register(t6, space2);
SamplerState _albedoMap_sampler : register(s6, space2);
Texture2D<float4> roadMap : register(t8, space2);
SamplerState _roadMap_sampler : register(s8, space2);
Texture2D<float4> lightMap : register(t7, space2);
SamplerState _lightMap_sampler : register(s7, space2);

static float4 gl_FragCoord;
static float4 color;
static float4 grassLight;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
    float4 grassLight : SV_Target1;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _116;
    if (terrain)
    {
        _116 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _116 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _116;
    float _140;
    if (terrain)
    {
        _140 = key;
    }
    else
    {
        _140 = key - (0.800000011920928955078125f * h);
    }
    float s = _140;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float lensLight(float2 scene, float2 lens, float key, bool front, float3 surface)
{
    float2 delta = scene - lens;
    float2 _1589;
    if (front)
    {
        _1589 = float2(0.87999999523162841796875f, 1.32000005245208740234375f) * car_body.y;
    }
    else
    {
        _1589 = 3.2000000476837158203125f.xx;
    }
    float2 radius = _1589;
    float2 uv = delta / max(radius, (0.89999997615814208984375f / car_view.z).xx);
    float d = dot(uv, uv);
    if (d > (front ? 1.2000000476837158203125f : 36.0f))
    {
        return 0.0f;
    }
    float height = car_body.x;
    float lensKey = ((lens.y - car_frame.y) + (height * 52.799999237060546875f)) / 16.0f;
    int2 at = int2((lens * car_view.z) + car_view.xy);
    bool _1649 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
    bool _1660;
    if (!_1649)
    {
        uint _1657_dummy_parameter;
        int2 _1657 = int2(spvTextureSize(depthMap, uint(0), _1657_dummy_parameter));
        _1660 = any(bool2(at.x >= _1657.x, at.y >= _1657.y));
    }
    else
    {
        _1660 = _1649;
    }
    if (_1660)
    {
        return 0.0f;
    }
    float centre = depthMap.Load(int3(at, 0)).x;
    float foreground = max(key, (0.62000000476837158203125f - centre) / 0.0030000000260770320892333984375f) - lensKey;
    float visible = 1.0f - smoothstep(0.550000011920928955078125f, 1.0499999523162841796875f, foreground);
    if (front)
    {
        float glass = min(surface.x, min(surface.y, surface.z));
        return ((visible * (1.0f - smoothstep(0.7799999713897705078125f, 1.2000000476837158203125f, d))) * smoothstep(0.01400000043213367462158203125f, 0.104999996721744537353515625f, glass)) * (glass + 0.319999992847442626953125f);
    }
    return visible * ((0.949999988079071044921875f * exp((-1.35000002384185791015625f) * d)) + (0.1500000059604644775390625f * exp((-0.1500000059604644775390625f) * d)));
}

float3 surfaceNormal(int2 pixel, float depth)
{
    uint _1730_dummy_parameter;
    if (int2(spvTextureSize(simMaskMap, uint(0), _1730_dummy_parameter)).x > 1)
    {
        float4 sim = simMaskMap.Load(int3(pixel, 0));
        if (sim.x > 0.5f)
        {
            return normalize((sim.yzw * 2.0f) - 1.0f.xxx);
        }
    }
    uint _1756_dummy_parameter;
    int2 limit = int2(spvTextureSize(depthMap, uint(0), _1756_dummy_parameter)) - int2(1, 1);
    float stepPx = max(1.0f, 1.7999999523162841796875f * car_view.z);
    float3 moment = 0.0f.xxx;
    float2 gradient = 0.0f.xx;
    float4 mean = 0.0f.xxxx;
    for (int y = -2; y <= 2; y++)
    {
        for (int x = -2; x <= 2; x++)
        {
            int2 offset = int2(round(float2(float(x), float(y)) * stepPx));
            float tap = depthMap.Load(int3(clamp(pixel + offset, int2(0, 0), limit), 0)).x;
            float2 d = float2(offset) / car_view.z.xx;
            float key = (depth - tap) / 0.0030000000260770320892333984375f;
            float weight = (1.0f - smoothstep(0.2199999988079071044921875f, 0.430000007152557373046875f, abs(key))) / (1.0f + (dot(d, d) * 0.100000001490116119384765625f));
            mean += (float4(d, key, 1.0f) * weight);
            gradient += ((d * weight) * key);
            moment += ((d.xxy * weight) * d.xyy);
        }
    }
    gradient -= ((mean.xy * mean.z) / mean.w.xx);
    moment -= ((mean.xxy * mean.xyy) / mean.w.xxx);
    float3 _1884 = moment;
    float2 _1886 = _1884.xz + 0.00999999977648258209228515625f.xx;
    moment.x = _1886.x;
    moment.z = _1886.y;
    float2 slope = ((moment.zx * gradient) - (gradient.yx * moment.y)) / ((moment.x * moment.z) - (moment.y * moment.y)).xx;
    float2 param = float2(1.0f, 0.0f);
    float param_1 = slope.x;
    bool param_2 = false;
    float2 param_3 = 0.0f.xx;
    float3 dx = lotPoint(param, param_1, param_2, param_3);
    float2 param_4 = float2(0.0f, 1.0f);
    float param_5 = slope.y;
    bool param_6 = false;
    float2 param_7 = 0.0f.xx;
    float3 dy = lotPoint(param_4, param_5, param_6, param_7);
    return normalize(cross(dx, dy));
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float coverage(float4 samples, float2 pixel)
{
    float2 f = frac(pixel - 0.5f.xx);
    return lerp(lerp(samples.w, samples.z, f.x), lerp(samples.x, samples.y, f.x), f.y);
}

float dynamicBlocker(float3 q, float halfStep)
{
    if (car_shadowView.w < 0.5f)
    {
        return 0.0f;
    }
    float2 scene = car_frame.xy + float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z));
    float2 pixel = car_shadowView.xy + (scene * car_shadowView.z);
    uint _1027_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(dynamicFront, uint(0), _1027_dummy_parameter)));
    bool _1032 = any(bool2(pixel.x < 0.5f.xx.x, pixel.y < 0.5f.xx.y));
    bool _1042;
    if (!_1032)
    {
        float2 _1039 = size - 0.5f.xx;
        _1042 = any(bool2(pixel.x >= _1039.x, pixel.y >= _1039.y));
    }
    else
    {
        _1042 = _1032;
    }
    if (_1042)
    {
        return 0.0f;
    }
    float4 front = dynamicFront.GatherRed(_dynamicFront_sampler, pixel / size);
    if (all(bool4(front.x >= 1.0f.xxxx.x, front.y >= 1.0f.xxxx.y, front.z >= 1.0f.xxxx.z, front.w >= 1.0f.xxxx.w)))
    {
        return 0.0f;
    }
    float4 back = dynamicBack.GatherRed(_dynamicBack_sampler, pixel / size);
    float key = (q.x + q.y) + (0.816496551036834716796875f * q.z);
    float4 inside = smoothstep((-0.0900000035762786865234375f).xxxx, 0.039999999105930328369140625f.xxxx, (((0.62000000476837158203125f.xxxx - front) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx) + halfStep.xxxx) * smoothstep((-0.0900000035762786865234375f).xxxx, 0.039999999105930328369140625f.xxxx, (key + halfStep).xxxx - ((0.62000000476837158203125f.xxxx - back) / 0.0030000000260770320892333984375f.xxxx));
    float4 param = inside * step(9.9999997473787516355514526367188e-05f.xxxx, back);
    float2 param_1 = pixel;
    return coverage(param, param_1);
}

float sampleHullIntervalSlice(float2 op, float kMin, float kMax, float pad, float kTop, int yOffset, int2 sliceMax, float2 invVSize)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    int2 gi = clamp(i0, int2(0, 0), max((sliceMax - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + float2(1.0f, float(yOffset) + 1.0f)) * invVSize;
    float4 gR = voxelMap.GatherRed(_voxelMap_sampler, gUv) * 255.0f;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    bool _244 = maxR < 0.5f;
    bool _255;
    if (!_244)
    {
        _255 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _255 = _244;
    }
    if (_255)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _271 = gR.x > 0.5f;
    bool _281;
    if (_271)
    {
        _281 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _281 = _271;
    }
    bool _292;
    if (_281)
    {
        _292 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _292 = _281;
    }
    bool _295 = gR.y > 0.5f;
    bool _305;
    if (_295)
    {
        _305 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _305 = _295;
    }
    bool _315;
    if (_305)
    {
        _315 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _315 = _305;
    }
    bool _318 = gR.z > 0.5f;
    bool _328;
    if (_318)
    {
        _328 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _328 = _318;
    }
    bool _338;
    if (_328)
    {
        _338 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _338 = _328;
    }
    bool _341 = gR.w > 0.5f;
    bool _351;
    if (_341)
    {
        _351 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _351 = _341;
    }
    bool _361;
    if (_351)
    {
        _361 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _361 = _351;
    }
    bool4 cand = bool4(_292, _315, _338, _361);
    if (!any(cand))
    {
        return 0.0f;
    }
    float2 f = clamp(p - float2(i0), 0.0f.xx, 1.0f.xx);
    if (all(bool2(gi.x == i0.x, gi.y == i0.y)))
    {
        float4 gG = voxelMap.GatherGreen(_voxelMap_sampler, gUv) * 255.0f;
        float4 gA = voxelMap.GatherAlpha(_voxelMap_sampler, gUv) * 255.0f;
        float4 fCode = (floor(gR + 0.5f.xxxx) * 256.0f) + floor(gG + 0.5f.xxxx);
        float4 bCode = (floor(gB + 0.5f.xxxx) * 256.0f) + floor(gA + 0.5f.xxxx);
        float4 fk = (fCode * 0.00390625f) - 16.0f.xxxx;
        float4 bk = (bCode * 0.00390625f) - 16.0f.xxxx;
        float4 nz = step(0.5f.xxxx, fCode);
        float4 vv = (nz * smoothstep((-pad).xxxx, kTop.xxxx, fk - kMin.xxxx)) * smoothstep((-pad).xxxx, kTop.xxxx, kMax.xxxx - bk);
        return lerp(lerp(vv.w, vv.z, f.x), lerp(vv.x, vv.y, f.x), f.y);
    }
    int2 c00 = clamp(i0, int2(0, 0), sliceMax);
    int2 c10 = clamp(i0 + int2(1, 0), int2(0, 0), sliceMax);
    int2 c01 = clamp(i0 + int2(0, 1), int2(0, 0), sliceMax);
    int2 c11 = clamp(i0 + int2(1, 1), int2(0, 0), sliceMax);
    int4 r00 = int4((voxelMap.Load(int3(int2(c00.x, c00.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int4 r10 = int4((voxelMap.Load(int3(int2(c10.x, c10.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int4 r01 = int4((voxelMap.Load(int3(int2(c01.x, c01.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int4 r11 = int4((voxelMap.Load(int3(int2(c11.x, c11.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int f00 = (r00.x * 256) + r00.y;
    int f10 = (r10.x * 256) + r10.y;
    int f01 = (r01.x * 256) + r01.y;
    int f11 = (r11.x * 256) + r11.y;
    if ((((f00 | f10) | f01) | f11) == 0)
    {
        return 0.0f;
    }
    float _601;
    if (f00 == 0)
    {
        _601 = 0.0f;
    }
    else
    {
        _601 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _601;
    float _635;
    if (f10 == 0)
    {
        _635 = 0.0f;
    }
    else
    {
        _635 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _635;
    float _669;
    if (f01 == 0)
    {
        _669 = 0.0f;
    }
    else
    {
        _669 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _669;
    float _703;
    if (f11 == 0)
    {
        _703 = 0.0f;
    }
    else
    {
        _703 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _703;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _777 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _787;
    if (!_777)
    {
        _787 = op0.x >= float(oSize.x);
    }
    else
    {
        _787 = _777;
    }
    bool _796;
    if (!_787)
    {
        _796 = op0.y >= float(halfH);
    }
    else
    {
        _796 = _787;
    }
    if (_796)
    {
        return 0.0f;
    }
    float k0Mid = (qSub.x + qSub.y) + (0.800000011920928955078125f * qSub.z);
    float dk0 = abs((halfStepQ.x + halfStepQ.y) + (0.800000011920928955078125f * halfStepQ.z));
    float2 param = op0;
    float param_1 = k0Mid - dk0;
    float param_2 = k0Mid + dk0;
    float param_3 = pad;
    float param_4 = kTop;
    int param_5 = 0;
    int2 param_6 = sliceMax;
    float2 param_7 = invVSize;
    float in0 = sampleHullIntervalSlice(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
    if (in0 <= 0.004999999888241291046142578125f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - qSub.y, qSub.x, qSub.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _884 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _894;
    if (!_884)
    {
        _894 = op1.x >= float(oSize.x);
    }
    else
    {
        _894 = _884;
    }
    bool _903;
    if (!_894)
    {
        _903 = op1.y >= float(halfH);
    }
    else
    {
        _903 = _894;
    }
    if (_903)
    {
        return 0.0f;
    }
    float k1Mid = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    float dk1 = abs(((-halfStepQ.y) + halfStepQ.x) + (0.800000011920928955078125f * halfStepQ.z));
    float2 param_8 = op1;
    float param_9 = k1Mid - dk1;
    float param_10 = k1Mid + dk1;
    float param_11 = pad;
    float param_12 = kTop;
    int param_13 = halfH;
    int2 param_14 = sliceMax;
    float2 param_15 = invVSize;
    float in1 = sampleHullIntervalSlice(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    return min(in0, in1);
}

float visibility(float3 lamp, float3 _point, float distanceAhead, bool ground)
{
    if ((car_body.w < 0.5f) || (distanceAhead <= 0.4000000059604644775390625f))
    {
        return 1.0f;
    }
    uint _1137_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(heightMap, uint(0), _1137_dummy_parameter)));
    uint _1142_dummy_parameter;
    int2 voxels = int2(spvTextureSize(voxelMap, uint(0), _1142_dummy_parameter));
    int2 param = voxels;
    int top = 64 + (256 * voxelAoRows(param));
    int halfHeight = ((voxels.x / 2) + 64) + top;
    float3 ray = (lamp - _point) / distanceAhead.xxx;
    float _1167 = ground ? 0.039999999105930328369140625f : 0.0625f;
    float halfStep = (0.5f * _1167) * abs((ray.x + ray.y) + (0.816496551036834716796875f * ray.z));
    float start = ground ? 0.02500000037252902984619140625f : 0.14000000059604644775390625f;
    float light = 1.0f;
    for (float stride = _1167, d = start; d < (distanceAhead - 0.3499999940395355224609375f); d += stride)
    {
        float3 q = _point + (ray * d);
        float3 param_1 = q;
        float param_2 = halfStep;
        float blocked = dynamicBlocker(param_1, param_2);
        float2 pixel = (q.xy + car_frame.w.xx) * car_frame.z;
        bool _1224 = all(bool2(pixel.x >= 0.5f.xx.x, pixel.y >= 0.5f.xx.y));
        bool _1233;
        if (_1224)
        {
            float2 _1230 = size - 0.5f.xx;
            _1233 = all(bool2(pixel.x < _1230.x, pixel.y < _1230.y));
        }
        else
        {
            _1233 = _1224;
        }
        if (_1233)
        {
            float4 tops = (0.5f.xxxx - heightMap.GatherRed(_heightMap_sampler, pixel / size)) * 128.0f;
            float4 param_3 = smoothstep(0.039999999105930328369140625f.xxxx, 0.180000007152557373046875f.xxxx, tops - q.z.xxxx);
            float2 param_4 = pixel;
            float obstacle = coverage(param_3, param_4);
            bool _1262 = obstacle > blocked;
            bool _1268;
            if (_1262)
            {
                _1268 = voxels.x > 1;
            }
            else
            {
                _1268 = _1262;
            }
            if (_1268)
            {
                float3 param_5 = q;
                float3 param_6 = ray * (0.5f * stride);
                float param_7 = 0.100000001490116119384765625f;
                float param_8 = 0.0199999995529651641845703125f;
                int2 param_9 = voxels;
                int param_10 = halfHeight;
                float param_11 = float(top);
                int2 param_12 = int2(voxels.x, halfHeight) - int2(1, 1);
                float2 param_13 = car_lot.xy;
                float2 param_14 = 1.0f.xx / float2(voxels);
                float hull = evalHullInterval3D(param_5, param_6, param_7, param_8, param_9, param_10, param_11, param_12, param_13, param_14);
                obstacle = min(obstacle, hull);
            }
            blocked = max(blocked, obstacle);
        }
        light = min(light, 1.0f - blocked);
        if (light < 0.00999999977648258209228515625f)
        {
            break;
        }
    }
    return light;
}

float beam(inout float3 _point, float2 side, float across, float ahead, float offset, float falloff, bool ground, float3 normal)
{
    float spread = 0.37999999523162841796875f + (0.25f * ahead);
    float x = (across - offset) / spread;
    float profile = (0.829999983310699462890625f * exp(((-1.39999997615814208984375f) * x) * x)) + (0.17000000178813934326171875f * exp(((-0.4799999892711639404296875f) * x) * x));
    profile *= falloff;
    if (ahead > car_blocker.x)
    {
        float atRear = lerp(offset, across, car_blocker.x / ahead);
        float edge = abs(atRear - car_blocker.y) - car_blocker.z;
        float shadow = 1.0f - smoothstep(-0.100000001490116119384765625f, 0.100000001490116119384765625f, edge);
        profile *= (1.0f - (shadow * smoothstep(car_blocker.x, car_blocker.x + 0.550000011920928955078125f, ahead)));
    }
    if (profile < 0.0030000000260770320892333984375f)
    {
        return 0.0f;
    }
    float3 lamp = car_source.xyz + float3(side * offset, 0.0f);
    if (!ground)
    {
        float facing = dot(normal, normalize(lamp - _point));
        float wrap = 0.4000000059604644775390625f * (1.0f - smoothstep(0.1500000059604644775390625f, 0.800000011920928955078125f, abs(normal.z)));
        profile *= smoothstep(0.039999999105930328369140625f - wrap, 0.64999997615814208984375f, facing);
        if (profile < 0.0030000000260770320892333984375f)
        {
            return 0.0f;
        }
        _point += (normal * 0.04500000178813934326171875f);
    }
    float3 param = lamp;
    float3 param_1 = _point;
    float param_2 = ahead;
    bool param_3 = ground;
    float lit = visibility(param, param_1, param_2, param_3);
    bool _1473;
    if (ground)
    {
        _1473 = car_body.w > 0.5f;
    }
    else
    {
        _1473 = ground;
    }
    if (_1473)
    {
        float3 rim = float3(side * (car_body.y * 0.01600000075995922088623046875f), 0.0f);
        float3 param_4 = lamp - rim;
        float3 param_5 = _point;
        float param_6 = ahead;
        bool param_7 = ground;
        float3 param_8 = lamp + rim;
        float3 param_9 = _point;
        float param_10 = ahead;
        bool param_11 = ground;
        lit = (0.5f * lit) + (0.25f * (visibility(param_4, param_5, param_6, param_7) + visibility(param_8, param_9, param_10, param_11)));
    }
    return profile * lit;
}

float headlights(float3 _point, float2 side, float across, float ahead, bool ground, float3 normal)
{
    float dz = _point.z - car_source.z;
    float falloff = smoothstep(0.0f, 0.800000011920928955078125f, ahead) * (1.0f - smoothstep(1.2000000476837158203125f, 7.0f, ahead));
    falloff *= ((1.0f - smoothstep(-0.100000001490116119384765625f, 0.64999997615814208984375f, dz)) * smoothstep(-1.60000002384185791015625f, -0.85000002384185791015625f, dz));
    float3 param = _point;
    float2 param_1 = side;
    float param_2 = across;
    float param_3 = ahead;
    float param_4 = car_source.w;
    float param_5 = falloff;
    bool param_6 = ground;
    float3 param_7 = normal;
    float _1560 = beam(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
    float3 param_8 = _point;
    float2 param_9 = side;
    float param_10 = across;
    float param_11 = ahead;
    float param_12 = -car_source.w;
    float param_13 = falloff;
    bool param_14 = ground;
    float3 param_15 = normal;
    float _1579 = beam(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    return _1560 + _1579;
}

float spriteEdgeLight(int2 pixel, float2 side)
{
    uint _1943_dummy_parameter;
    int2 limit = int2(spvTextureSize(depthMap, uint(0), _1943_dummy_parameter)) - int2(1, 1);
    int reach = clamp(int(ceil(car_view.z * 0.75f)), 1, 4);
    for (int i = 0; i < 4; i++)
    {
        int2 at = clamp(pixel + (_1969[i] * reach.xx), int2(0, 0), limit);
        float depth = depthMap.Load(int3(at, 0)).x;
        bool _1988 = depth >= 1.0f;
        bool _1999;
        if (!_1988)
        {
            _1999 = spriteMap.Load(int3(at, 0)).w < 0.5f;
        }
        else
        {
            _1999 = _1988;
        }
        if (_1999)
        {
            continue;
        }
        float2 scene = ((float2(at) + 0.5f.xx) - car_view.xy) / car_view.z.xx;
        float2 param = scene;
        float param_1 = (0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f;
        bool param_2 = false;
        float2 param_3 = car_frame.xy;
        float3 _point = lotPoint(param, param_1, param_2, param_3);
        float3 delta = _point - car_source.xyz;
        float ahead = dot(delta.xy, car_direction.xy);
        if ((ahead <= 0.0f) || (ahead >= 7.0f))
        {
            return 0.0f;
        }
        int2 param_4 = at;
        float param_5 = depth;
        float3 param_6 = _point;
        float2 param_7 = side;
        float param_8 = dot(delta.xy, side);
        float param_9 = ahead;
        bool param_10 = false;
        float3 param_11 = surfaceNormal(param_4, param_5);
        return headlights(param_6, param_7, param_8, param_9, param_10, param_11);
    }
    return 0.0f;
}

void frag_main()
{
    int2 pixel = int2(gl_FragCoord.xy);
    float2 scene = (gl_FragCoord.xy - car_view.xy) / car_view.z.xx;
    float depth = depthMap.Load(int3(pixel, 0)).x;
    bool ground = depth >= 1.0f;
    if (ground)
    {
        depth = groundMap.Load(int3(pixel, 0)).x;
    }
    if (depth >= 1.0f)
    {
        discard;
    }
    float _2119;
    if (ground)
    {
        _2119 = car_view.w;
    }
    else
    {
        _2119 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _2119;
    float2 param = scene;
    float param_1 = key;
    bool param_2 = ground;
    float2 param_3 = car_frame.xy;
    float3 _point = lotPoint(param, param_1, param_2, param_3);
    bool front = car_direction.w > 0.0f;
    float3 warm = float3(1.0f, 0.819999992847442626953125f, 0.5099999904632568359375f);
    float3 _2149;
    if (front)
    {
        _2149 = warm;
    }
    else
    {
        _2149 = float3(1.0f, 0.026000000536441802978515625f, 0.0089999996125698089599609375f) * (0.2800000011920928955078125f + (0.589999973773956298828125f * ((-car_direction.w) - 1.0f)));
    }
    float3 tint = _2149;
    float3 surface = albedoMap.Load(int3(pixel, 0)).xyz;
    float2 param_4 = scene;
    float2 param_5 = car_lenses.xy;
    float param_6 = key;
    bool param_7 = front;
    float3 param_8 = surface;
    float2 param_9 = scene;
    float2 param_10 = car_lenses.zw;
    float param_11 = key;
    bool param_12 = front;
    float3 param_13 = surface;
    float3 light = tint * (lensLight(param_4, param_5, param_6, param_7, param_8) + lensLight(param_9, param_10, param_11, param_12, param_13));
    if (front && ground)
    {
        light = 0.0f.xxx;
    }
    float3 delta = _point - car_source.xyz;
    float ahead = dot(delta.xy, car_direction.xy);
    float2 side = float2(-car_direction.y, car_direction.x);
    float across = dot(delta.xy, side);
    float shade = 0.0f;
    bool _2241;
    if (ground)
    {
        _2241 = car_body.w > 0.5f;
    }
    else
    {
        _2241 = ground;
    }
    bool _2251;
    if (_2241)
    {
        _2251 = abs(_point.z - car_body.z) < 0.4000000059604644775390625f;
    }
    else
    {
        _2251 = _2241;
    }
    if (_2251)
    {
        float2 edge = float2(max(ahead, (-ahead) - car_footprint.x), abs(across) - car_footprint.y);
        float distanceToBody = length(max(edge + 0.3499999940395355224609375f.xx, 0.0f.xx)) - 0.3499999940395355224609375f;
        shade = 0.7200000286102294921875f * (1.0f - smoothstep(-0.319999992847442626953125f, 0.4799999892711639404296875f, distanceToBody));
    }
    float energy = 0.0f;
    bool _2289 = (ahead > 0.0f) && (ahead < 7.0f);
    bool _2295;
    if (_2289)
    {
        _2295 = delta.z < 0.64999997615814208984375f;
    }
    else
    {
        _2295 = _2289;
    }
    bool _2301;
    if (_2295)
    {
        _2301 = delta.z > (-1.60000002384185791015625f);
    }
    else
    {
        _2301 = _2295;
    }
    if (_2301)
    {
        bool _2314;
        if (ground)
        {
            _2314 = abs(_point.z - car_body.z) < 0.039999999105930328369140625f;
        }
        else
        {
            _2314 = ground;
        }
        if (_2314)
        {
            float2 uv = float2(0.5f + (across / 8.0f), ahead / 7.0f);
            if (abs(across) < 4.0f)
            {
                energy = roadMap.SampleLevel(_roadMap_sampler, uv, 0.0f).x;
            }
        }
        else
        {
            float3 _2338;
            if (ground)
            {
                _2338 = 0.0f.xxx;
            }
            else
            {
                int2 param_14 = pixel;
                float param_15 = depth;
                _2338 = surfaceNormal(param_14, param_15);
            }
            float3 normal = _2338;
            float3 param_16 = _point;
            float2 param_17 = side;
            float param_18 = across;
            float param_19 = ahead;
            bool param_20 = ground;
            float3 param_21 = normal;
            energy = headlights(param_16, param_17, param_18, param_19, param_20, param_21);
        }
        float3 reflected = (surface * 0.819999992847442626953125f) + 0.0390000008046627044677734375f.xxx;
        if (ground)
        {
            float4 sprite = spriteMap.Load(int3(pixel, 0));
            if (sprite.w > 0.0f)
            {
                float3 edge_1 = (min(sprite.xyz, surface) * 0.819999992847442626953125f) + (0.0390000008046627044677734375f * sprite.w).xxx;
                reflected -= edge_1;
                int2 param_22 = pixel;
                float2 param_23 = side;
                light += ((warm * edge_1) * spriteEdgeLight(param_22, param_23));
            }
        }
        light += ((warm * reflected) * energy);
    }
    bool _2413 = shade == 0.0f;
    bool _2420;
    if (_2413)
    {
        _2420 = all(bool3(light.x == 0.0f.xxx.x, light.y == 0.0f.xxx.y, light.z == 0.0f.xxx.z));
    }
    else
    {
        _2420 = _2413;
    }
    if (_2420)
    {
        discard;
    }
    color = float4(light, shade) * car_direction.z;
    grassLight = lightMap.Load(int3(pixel, 0));
    if (ground)
    {
        float4 _2452 = grassLight;
        float3 _2454 = _2452.xyz + (warm * ((0.5299999713897705078125f * energy) * car_direction.z));
        grassLight.x = _2454.x;
        grassLight.y = _2454.y;
        grassLight.z = _2454.z;
    }
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.color = color;
    stage_output.grassLight = grassLight;
    return stage_output;
}
