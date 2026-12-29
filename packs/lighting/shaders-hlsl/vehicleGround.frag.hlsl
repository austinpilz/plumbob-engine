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

static float4 gl_FragCoord;
static float4 color;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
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
    uint _699_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(dynamicFront, uint(0), _699_dummy_parameter)));
    bool _704 = any(bool2(pixel.x < 0.5f.xx.x, pixel.y < 0.5f.xx.y));
    bool _714;
    if (!_704)
    {
        float2 _711 = size - 0.5f.xx;
        _714 = any(bool2(pixel.x >= _711.x, pixel.y >= _711.y));
    }
    else
    {
        _714 = _704;
    }
    if (_714)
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

bool hullNeedsFraction(float4 whole, float lower, float upper)
{
    float4 gap = max(lower.xxxx - (whole + 1.0f.xxxx), whole - upper.xxxx);
    return any(bool4(gap.x <= 0.00390625f.xxxx.x, gap.y <= 0.00390625f.xxxx.y, gap.z <= 0.00390625f.xxxx.z, gap.w <= 0.00390625f.xxxx.w));
}

float sampleHullIntervalSlice(float2 op, float kMin, float kMax, float pad, float kTop, int yOffset, int2 sliceMax, float2 invVSize)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    int2 gi = clamp(i0, int2(0, 0), max((sliceMax - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + float2(1.0f, float(yOffset) + 1.0f)) * invVSize;
    float4 gR = voxelMap.GatherRed(_voxelMap_sampler, gUv) * 255.0f;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    bool _189 = maxR < 0.5f;
    bool _200;
    if (!_189)
    {
        _200 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _200 = _189;
    }
    if (_200)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _211 = (kMin - pad) < (-15.0f);
    bool _232;
    if (!_211)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _232 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _232 = _211;
    }
    if (_232)
    {
        gG = voxelMap.GatherGreen(_voxelMap_sampler, gUv) * 255.0f;
    }
    float4 fCode = (floor(gR + 0.5f.xxxx) * 256.0f) + floor(gG + 0.5f.xxxx);
    float maxFrontCode = max(max(fCode.x, fCode.y), max(fCode.z, fCode.w));
    if (maxFrontCode < ((((kMin - pad) + 16.0f) * 256.0f) - 1.0f))
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    float4 gap = max(max(0.5f.xxxx - gR, (kMin - pad).xxxx - (gR - 14.8999996185302734375f.xxxx)), (gB - 16.1000003814697265625f.xxxx) - (kMax + pad).xxxx);
    if (min(min(gap.x, gap.y), min(gap.z, gap.w)) > 0.0f)
    {
        return 0.0f;
    }
    float2 f = clamp(p - float2(gi), 0.0f.xx, 1.0f.xx);
    float4 gA = 0.0f.xxxx;
    float4 param_3 = floor(gB + 0.5f.xxxx) - 16.0f.xxxx;
    float param_4 = kMax - kTop;
    float param_5 = kMax + pad;
    if (hullNeedsFraction(param_3, param_4, param_5))
    {
        gA = voxelMap.GatherAlpha(_voxelMap_sampler, gUv) * 255.0f;
    }
    float4 bCode = (floor(gB + 0.5f.xxxx) * 256.0f) + floor(gA + 0.5f.xxxx);
    float4 fk = (fCode * 0.00390625f) - 16.0f.xxxx;
    float4 bk = (bCode * 0.00390625f) - 16.0f.xxxx;
    float4 nz = step(0.5f.xxxx, fCode);
    float4 vv = (nz * smoothstep((-pad).xxxx, kTop.xxxx, fk - kMin.xxxx)) * smoothstep((-pad).xxxx, kTop.xxxx, kMax.xxxx - bk);
    return lerp(lerp(vv.w, vv.z, f.x), lerp(vv.x, vv.y, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _446 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _456;
    if (!_446)
    {
        _456 = op0.x >= float(oSize.x);
    }
    else
    {
        _456 = _446;
    }
    bool _465;
    if (!_456)
    {
        _465 = op0.y >= float(halfH);
    }
    else
    {
        _465 = _456;
    }
    if (_465)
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
    bool _554 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _564;
    if (!_554)
    {
        _564 = op1.x >= float(oSize.x);
    }
    else
    {
        _564 = _554;
    }
    bool _573;
    if (!_564)
    {
        _573 = op1.y >= float(halfH);
    }
    else
    {
        _573 = _564;
    }
    if (_573)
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
    uint _809_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(heightMap, uint(0), _809_dummy_parameter)));
    uint _814_dummy_parameter;
    int2 voxels = int2(spvTextureSize(voxelMap, uint(0), _814_dummy_parameter));
    int2 param = voxels;
    int top = 64 + (256 * voxelAoRows(param));
    int halfHeight = ((voxels.x / 2) + 64) + top;
    float3 ray = (lamp - _point) / distanceAhead.xxx;
    float _839 = ground ? 0.039999999105930328369140625f : 0.0625f;
    float halfStep = (0.5f * _839) * abs((ray.x + ray.y) + (0.816496551036834716796875f * ray.z));
    float start = ground ? 0.02500000037252902984619140625f : 0.14000000059604644775390625f;
    float light = 1.0f;
    for (float stride = _839, d = start; d < (distanceAhead - 0.3499999940395355224609375f); d += stride)
    {
        float3 q = _point + (ray * d);
        float3 param_1 = q;
        float param_2 = halfStep;
        float blocked = dynamicBlocker(param_1, param_2);
        float2 pixel = (q.xy + car_frame.w.xx) * car_frame.z;
        bool _896 = all(bool2(pixel.x >= 0.5f.xx.x, pixel.y >= 0.5f.xx.y));
        bool _905;
        if (_896)
        {
            float2 _902 = size - 0.5f.xx;
            _905 = all(bool2(pixel.x < _902.x, pixel.y < _902.y));
        }
        else
        {
            _905 = _896;
        }
        if (_905)
        {
            float4 tops = (0.5f.xxxx - heightMap.GatherRed(_heightMap_sampler, pixel / size)) * 128.0f;
            float4 param_3 = smoothstep(0.039999999105930328369140625f.xxxx, 0.180000007152557373046875f.xxxx, tops - q.z.xxxx);
            float2 param_4 = pixel;
            float obstacle = coverage(param_3, param_4);
            bool _934 = obstacle > blocked;
            bool _940;
            if (_934)
            {
                _940 = voxels.x > 1;
            }
            else
            {
                _940 = _934;
            }
            if (_940)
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
    bool _1145;
    if (ground)
    {
        _1145 = car_body.w > 0.5f;
    }
    else
    {
        _1145 = ground;
    }
    if (_1145)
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
    float _1232 = beam(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
    float3 param_8 = _point;
    float2 param_9 = side;
    float param_10 = across;
    float param_11 = ahead;
    float param_12 = -car_source.w;
    float param_13 = falloff;
    bool param_14 = ground;
    float3 param_15 = normal;
    float _1251 = beam(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    return _1232 + _1251;
}

void frag_main()
{
    float2 side = float2(-car_direction.y, car_direction.x);
    float2 road = ((gl_FragCoord.xy / car_footprint.zw) - float2(0.5f, 0.0f)) * float2(8.0f, 7.0f);
    float3 _point = float3((car_source.xy + (car_direction.xy * road.y)) + (side * road.x), car_body.z);
    float3 param = _point;
    float2 param_1 = side;
    float param_2 = road.x;
    float param_3 = road.y;
    bool param_4 = true;
    float3 param_5 = 0.0f.xxx;
    color = float4(headlights(param, param_1, param_2, param_3, param_4, param_5), 0.0f, 0.0f, 1.0f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.color = color;
    return stage_output;
}
