struct SurfaceSample
{
    float3 lot;
    float2 wallNormal;
    float z;
    float soft;
    int cls;
    bool floorMesh;
};

cbuffer Ambient : register(b0, space3)
{
    float4 ambient_view : packoffset(c0);
    float4 ambient_params : packoffset(c1);
    float4 ambient_light : packoffset(c2);
    float4 ambient_extent : packoffset(c3);
    float4 ambient_lamp : packoffset(c4);
    float4 ambient_contact : packoffset(c5);
    float4 ambient_frame : packoffset(c6);
    float4 ambient_sunLot : packoffset(c7);
    float4 ambient_clouds : packoffset(c8);
    float4 ambient_drift : packoffset(c9);
    float4 ambient_weather : packoffset(c10);
    float4 ambient_tone : packoffset(c11);
    float4 ambient_lamps[64] : packoffset(c12);
    float4 ambient_skyExtra : packoffset(c76);
    float4 ambient_shadowView : packoffset(c77);
    float4 ambient_dynShadowBounds : packoffset(c78);
    float4 ambient_voxShadowBounds : packoffset(c79);
    float4 ambient_roofShadowBounds : packoffset(c80);
    float4 ambient_casterZBounds : packoffset(c81);
    float4 ambient_sceneryShadowView : packoffset(c82);
    float4 ambient_previousView : packoffset(c83);
};

Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);
Texture2D<float4> liftMap : register(t3, space2);
SamplerState _liftMap_sampler : register(s3, space2);
Texture2D<float4> groundMap : register(t2, space2);
SamplerState _groundMap_sampler : register(s2, space2);
Texture2D<float4> builtSurfaceMap : register(t5, space2);
SamplerState _builtSurfaceMap_sampler : register(s5, space2);
Texture2D<float4> simMaskMap : register(t4, space2);
SamplerState _simMaskMap_sampler : register(s4, space2);
Texture2D<float4> ambientMap : register(t0, space2);
SamplerState _ambientMap_sampler : register(s0, space2);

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

float mod(float x, float y)
{
    return x - y * floor(x / y);
}

float2 mod(float2 x, float2 y)
{
    return x - y * floor(x / y);
}

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x / y);
}

float4 mod(float4 x, float4 y)
{
    return x - y * floor(x / y);
}

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float2 termShift(float s)
{
    return mod(floor(ambient_view.xy + 0.5f.xx), s.xx);
}

float2 termPixel(float2 texel, float s)
{
    float param = s;
    return (texel * s) + termShift(param);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _49;
    if (terrain)
    {
        _49 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _49 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _49;
    float _73;
    if (terrain)
    {
        _73 = key;
    }
    else
    {
        _73 = key - (0.800000011920928955078125f * h);
    }
    float s = _73;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

SurfaceSample surfaceSampleAt(int2 pixel, bool hasLift, bool hasSimMask)
{
    SurfaceSample s;
    s.lot = 0.0f.xxx;
    s.wallNormal = 0.0f.xx;
    s.z = -100000.0f;
    s.soft = 0.0f;
    s.cls = -1;
    s.floorMesh = false;
    float depth = depthMap.Load(int3(pixel, 0)).x;
    bool terrain = depth >= 1.0f;
    float scale = max(ambient_view.z, 0.25f);
    float4 _176;
    if (hasLift)
    {
        _176 = liftMap.Load(int3(pixel, 0));
    }
    else
    {
        _176 = 0.0f.xxxx;
    }
    float4 lift = _176;
    bool _193;
    if (terrain)
    {
        _193 = lift.z <= 0.5f;
    }
    else
    {
        _193 = terrain;
    }
    if (_193)
    {
        int2 lim = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
        int s1 = max(1, int(round(scale * 0.550000011920928955078125f)));
        int s2 = max(2, int(round(scale * 1.14999997615814208984375f)));
        float dL = min(depthMap.Load(int3(clamp(pixel - int2(s1, 0), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel - int2(s2, 0), int2(0, 0), lim), 0)).x);
        if (dL < 1.0f)
        {
            float dR = min(depthMap.Load(int3(clamp(pixel + int2(s1, 0), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel + int2(s2, 0), int2(0, 0), lim), 0)).x);
            float dU = min(depthMap.Load(int3(clamp(pixel - int2(0, s1), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel - int2(0, s2), int2(0, 0), lim), 0)).x);
            float dD = min(depthMap.Load(int3(clamp(pixel + int2(0, s1), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel + int2(0, s2), int2(0, 0), lim), 0)).x);
            bool _316 = max(dR, max(dU, dD)) < 1.0f;
            bool _325;
            if (_316)
            {
                _325 = abs(dL - dR) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _325 = _316;
            }
            bool _333;
            if (_325)
            {
                _333 = abs(dU - dD) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _333 = _325;
            }
            if (_333)
            {
                depth = 0.25f * (((dL + dR) + dU) + dD);
                terrain = false;
            }
        }
    }
    if (terrain)
    {
        depth = groundMap.Load(int3(pixel, 0)).x;
    }
    if (depth >= 1.0f)
    {
        return s;
    }
    float2 scene = ((float2(pixel) + 0.5f.xx) - ambient_view.xy) / scale.xx;
    float _378;
    if (terrain)
    {
        _378 = ambient_view.w;
    }
    else
    {
        _378 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _378;
    float2 param = scene;
    float param_1 = key;
    bool param_2 = terrain;
    float2 param_3 = ambient_frame.xy;
    float3 surface = lotPoint(param, param_1, param_2, param_3);
    int cls = int(terrain);
    if (hasLift)
    {
        if (lift.z > 0.5f)
        {
            surface += (float3(1.25f, 1.25f, 1.0f) * lift.y);
            key = (surface.x + surface.y) + (0.800000011920928955078125f * surface.z);
            cls = 2;
        }
        else
        {
            bool _429 = !terrain;
            bool _436;
            if (_429)
            {
                _436 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _436 = _429;
            }
            if (_436)
            {
                s.soft = clamp(-lift.z, 0.0f, 1.0f);
            }
        }
    }
    else
    {
        if (terrain)
        {
            key = (surface.x + surface.y) + (0.800000011920928955078125f * surface.z);
        }
    }
    if (cls == 0)
    {
        float4 built = builtSurfaceMap.Load(int3(pixel, 0));
        int kind = int((built.w * 4.0f) + 0.5f);
        s.floorMesh = kind == 1;
        if (kind == 2)
        {
            s.wallNormal = (built.xy * 2.0f) - 1.0f.xx;
        }
        if (hasSimMask)
        {
            s.soft = max(s.soft, simMaskMap.Load(int3(pixel, 0)).x * 0.64999997615814208984375f);
        }
    }
    s.lot = surface;
    s.z = key * 27.7128124237060546875f;
    s.cls = cls;
    return s;
}

int lightContrast(int2 cell)
{
    float3 lo = 2.0f.xxx;
    float3 hi = (-1.0f).xxx;
    uint _523_dummy_parameter;
    int2 limit = int2(spvTextureSize(ambientMap, uint(0), _523_dummy_parameter)) - int2(1, 1);
    for (int y = -1; y <= 2; y++)
    {
        for (int x = -1; x <= 2; x++)
        {
            float3 c = ambientMap.Load(int3(clamp(cell + int2(x, y), int2(0, 0), limit), 0)).xyz;
            lo = min(lo, c);
            hi = max(hi, c);
        }
    }
    float3 span = hi - lo;
    float contrast = max(span.x, max(span.y, span.z));
    int _580;
    if (contrast <= 0.008000000379979610443115234375f)
    {
        _580 = 16;
    }
    else
    {
        _580 = (contrast <= 0.039999999105930328369140625f) ? 8 : 0;
    }
    return _580;
}

void frag_main()
{
    int2 cell = int2(gl_FragCoord.xy);
    float2 param = float2(cell);
    float param_1 = ambient_extent.w;
    int2 pixel = clamp(int2(termPixel(param, param_1)), int2(0, 0), int2(ambient_extent.xy) - int2(1, 1));
    uint _618_dummy_parameter;
    uint _623_dummy_parameter;
    int2 param_2 = pixel;
    bool param_3 = int2(spvTextureSize(liftMap, uint(0), _618_dummy_parameter)).x > 1;
    bool param_4 = int2(spvTextureSize(simMaskMap, uint(0), _623_dummy_parameter)).x > 1;
    SurfaceSample s = surfaceSampleAt(param_2, param_3, param_4);
    int _634;
    if (s.floorMesh)
    {
        _634 = 3;
    }
    else
    {
        int _645;
        if (dot(s.wallNormal, s.wallNormal) > 0.00999999977648258209228515625f)
        {
            _645 = 4;
        }
        else
        {
            _645 = s.cls;
        }
        _634 = _645;
    }
    int kind = _634;
    float _657;
    if (s.cls < 0)
    {
        _657 = 0.0f;
    }
    else
    {
        _657 = s.z / 27.7128124237060546875f;
    }
    float key = _657;
    int2 param_5 = cell;
    color = float4(round(key), key - round(key), float(lightContrast(param_5) | (kind + 1)), s.soft);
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
