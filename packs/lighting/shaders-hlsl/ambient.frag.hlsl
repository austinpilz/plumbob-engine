static const float _13458[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _13551[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _13888[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _13985[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
    uint4 ambient_casterRows[64] : packoffset(c84);
    uint4 ambient_lampAxes[32] : packoffset(c148);
};

Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> indoorMap : register(t3, space2);
SamplerState _indoorMap_sampler : register(s3, space2);
Texture2D<float4> overheadMap : register(t6, space2);
SamplerState _overheadMap_sampler : register(s6, space2);
Texture2D<float4> worldDepthMap : register(t7, space2);
SamplerState _worldDepthMap_sampler : register(s7, space2);
Texture2D<float4> worldBackDepthMap : register(t8, space2);
SamplerState _worldBackDepthMap_sampler : register(s8, space2);
Texture2D<float4> sunShadowMap : register(t13, space2);
SamplerState _sunShadowMap_sampler : register(s13, space2);
Texture2D<float4> voxelMap : register(t9, space2);
SamplerState _voxelMap_sampler : register(s9, space2);
Texture2D<float4> contactMap : register(t4, space2);
SamplerState _contactMap_sampler : register(s4, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> seasonalSurface : register(t5, space2);
SamplerState _seasonalSurface_sampler : register(s5, space2);
Texture2D<float4> bounceMap : register(t12, space2);
SamplerState _bounceMap_sampler : register(s12, space2);
Texture2D<float4> builtSurfaceMap : register(t15, space2);
SamplerState _builtSurfaceMap_sampler : register(s15, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);
Texture2D<float4> objectAoMap : register(t14, space2);
SamplerState _objectAoMap_sampler : register(s14, space2);
Texture2D<float4> sceneColorMap : register(t11, space2);
SamplerState _sceneColorMap_sampler : register(s11, space2);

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

float4 positionAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float2 scene = ((float2(ip) + 0.5f.xx) - ambient_view.xy) / ambient_view.z.xx;
    float depth = depthMap.Load(int3(ip, 0)).x;
    if (depth < 1.0f)
    {
        return float4(scene, ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f, 0.0f);
    }
    float ground = groundMap.Load(int3(ip, 0)).x;
    if (ground < 1.0f)
    {
        return float4(scene, (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f, 0.5f);
    }
    return float4(scene, -100000.0f, 1.0f);
}

float closeSpritePinholesDepth(int2 fullPx, float rawDepth, float scale, int2 limitPx)
{
    int s1 = max(1, int(round(scale * 0.550000011920928955078125f)));
    int s2 = max(2, int(round(scale * 1.14999997615814208984375f)));
    float dL2 = min(depthMap.Load(int3(clamp(fullPx - int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    if ((rawDepth >= 1.0f) && (dL2 >= 1.0f))
    {
        return rawDepth;
    }
    float dR2 = min(depthMap.Load(int3(clamp(fullPx + int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    bool _950 = rawDepth >= 1.0f;
    bool _965;
    if (_950)
    {
        bool _954 = dR2 >= 1.0f;
        bool _964;
        if (!_954)
        {
            _964 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _964 = _954;
        }
        _965 = _964;
    }
    else
    {
        _965 = _950;
    }
    if (_965)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _1021 = max(dU2, dD2) < 1.0f;
        bool _1029;
        if (_1021)
        {
            _1029 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _1029 = _1021;
        }
        if (_1029)
        {
            return 0.25f * (((dL2 + dR2) + dU2) + dD2);
        }
        return rawDepth;
    }
    float dNW = depthMap.Load(int3(clamp(fullPx + int2(-s1, -s1), int2(0, 0), limitPx), 0)).x;
    float dSE = depthMap.Load(int3(clamp(fullPx + s1.xx, int2(0, 0), limitPx), 0)).x;
    float dNE = depthMap.Load(int3(clamp(fullPx + int2(s1, -s1), int2(0, 0), limitPx), 0)).x;
    float dSW = depthMap.Load(int3(clamp(fullPx + int2(-s1, s1), int2(0, 0), limitPx), 0)).x;
    float bridge = min(min(max(dL2, dR2), max(dU2, dD2)), min(max(dNW, dSE), max(dNE, dSW)));
    bool _1112 = bridge < 1.0f;
    bool _1120;
    if (_1112)
    {
        _1120 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _1120 = _1112;
    }
    return _1120 ? bridge : rawDepth;
}

float receiverDepth(int2 pixel, int2 limit, int kind, bool onSnow, inout float4 centre)
{
    float depth = depthMap.Load(int3(pixel, 0)).x;
    if ((centre.w > 0.25f) && (kind == 2))
    {
        depth = groundMap.Load(int3(pixel, 0)).x - (0.0030000000260770320892333984375f * ambient_view.w);
    }
    else
    {
        if ((!onSnow) && (kind != 1))
        {
            int2 param = pixel;
            float param_1 = depth;
            float param_2 = ambient_view.z;
            int2 param_3 = limit;
            depth = closeSpritePinholesDepth(param, param_1, param_2, param_3);
        }
    }
    if (depth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    return depth;
}

float3 wrappedNormal(float3 n)
{
    return normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _618;
    if (terrain)
    {
        _618 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _618 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _618;
    float _641;
    if (terrain)
    {
        _641 = key;
    }
    else
    {
        _641 = key - (0.800000011920928955078125f * h);
    }
    float s = _641;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _1509;
    if ((orient & 1) == 0)
    {
        _1509 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1509 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1509;
    int margin = int(ambient_frame.w + 0.5f);
    int _1530;
    if (hTiles > 0)
    {
        _1530 = hTiles + (2 * margin);
    }
    else
    {
        _1530 = size.x;
    }
    return _1530;
}

int indoorStories(int2 size, int bandH)
{
    int _1546;
    if (size.x <= 1)
    {
        _1546 = 2;
    }
    else
    {
        _1546 = max(1, (size.y / (2 * bandH)));
    }
    return _1546;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1596 = width <= 1;
    bool _1603;
    if (!_1596)
    {
        _1603 = at.x < 0;
    }
    else
    {
        _1603 = _1596;
    }
    bool _1610;
    if (!_1603)
    {
        _1610 = at.y < 0;
    }
    else
    {
        _1610 = _1603;
    }
    bool _1618;
    if (!_1610)
    {
        _1618 = at.x >= width;
    }
    else
    {
        _1618 = _1610;
    }
    bool _1626;
    if (!_1618)
    {
        _1626 = at.y >= bandH;
    }
    else
    {
        _1626 = _1618;
    }
    if (_1626)
    {
        return int4(0, 0, 0, 0);
    }
    return int4((indoorMap.Load(int3(int2(at.x, at.y + (row * bandH)), 0)) * 255.0f) + 0.5f.xxxx);
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    if ((row < 0) || (row >= stories))
    {
        return 0;
    }
    if (cat >= 3)
    {
        int2 param = at;
        int param_1 = stories + row;
        int param_2 = size.x;
        int param_3 = bandH;
        return indoorData(param, param_1, param_2, param_3)[cat - 3];
    }
    int2 param_4 = at;
    int param_5 = row;
    int param_6 = size.x;
    int param_7 = bandH;
    return indoorData(param_4, param_5, param_6, param_7)[cat];
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _1957_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1957_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    int2 param_1 = size;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    int2 param_3 = at;
    int param_4 = cat;
    int param_5 = row;
    int2 param_6 = size;
    int param_7 = bandH;
    int param_8 = stories;
    return maskCatFast(param_3, param_4, param_5, param_6, param_7, param_8);
}

float floorHeight(int code, int row, float fallback)
{
    float _1985;
    if (code == 0)
    {
        _1985 = fallback;
    }
    else
    {
        _1985 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1985;
}

float floorAt(int2 at, int row, float fallback)
{
    int2 param = at;
    int param_1 = 1;
    int param_2 = row;
    int param_3 = maskCatAt(param, param_1, param_2);
    int param_4 = row;
    float param_5 = fallback;
    return floorHeight(param_3, param_4, param_5);
}

float3 roomPoint(float3 lot, float4 built)
{
    bool _2636 = built.w > 0.100000001490116119384765625f;
    bool _2643;
    if (!_2636)
    {
        _2643 = built.x < 0.5f;
    }
    else
    {
        _2643 = _2636;
    }
    if (_2643)
    {
        return lot;
    }
    int row = int((built.y * 255.0f) + 0.5f);
    int2 param = int2(floor(lot.xy + ambient_frame.w.xx));
    int param_1 = 0;
    float param_2 = ambient_contact.w;
    float base = floorAt(param, param_1, param_2);
    return float3(lot.xy, min(lot.z, (base + (float(row + 1) * 2.9500000476837158203125f)) - 0.1500000059604644775390625f));
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _1356;
    if (ground < 1.0f)
    {
        _1356 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1356 = -100000.0f;
    }
    return _1356;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _3099 = size.x <= 0.0f;
    bool _3106;
    if (!_3099)
    {
        _3106 = size.y <= 0.0f;
    }
    else
    {
        _3106 = _3099;
    }
    if (_3106)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _3119;
    if (orientation == 1)
    {
        _3119 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _3133;
        if (orientation == 2)
        {
            _3133 = size - _point;
        }
        else
        {
            float2 _3142;
            if (orientation == 3)
            {
                _3142 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _3142 = _point;
            }
            _3133 = _3142;
        }
        _3119 = _3133;
    }
    float2 source = _3119;
    uint _3161_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _3161_dummy_parameter));
    bool _3168 = mapSize.y >= (mapSize.x * 2);
    bool _3174;
    if (_3168)
    {
        _3174 = mapSize.x > 1;
    }
    else
    {
        _3174 = _3168;
    }
    int2 _3175;
    if (_3174)
    {
        _3175 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _3175 = mapSize;
    }
    int2 baseSize = _3175;
    if (baseSize.x <= 1)
    {
        return fallback;
    }
    float2 clamped = clamp(source, 0.0f.xx, max(size - 0.001000000047497451305389404296875f.xx, 0.0f.xx));
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = clamp(int2(floor(clamped * texelsPerTile)), int2(0, 0), baseSize - int2(1, 1));
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return fallback;
    }
    return float(((data.y * 256) + data.z) - 32768) / 256.0f;
}

float terrainBaseAt(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2964;
    if (orientation == 1)
    {
        _2964 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2978;
        if (orientation == 2)
        {
            _2978 = size - _point;
        }
        else
        {
            float2 _2987;
            if (orientation == 3)
            {
                _2987 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2987 = _point;
            }
            _2978 = _2987;
        }
        _2964 = _2978;
    }
    float2 source = _2964;
    bool _3005 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _3013;
    if (!_3005)
    {
        _3013 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _3013 = _3005;
    }
    if (_3013)
    {
        return fallback;
    }
    uint _3021_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _3021_dummy_parameter));
    bool _3028 = mapSize.y >= (mapSize.x * 2);
    bool _3034;
    if (_3028)
    {
        _3034 = mapSize.x > 1;
    }
    else
    {
        _3034 = _3028;
    }
    int2 _3035;
    if (_3034)
    {
        _3035 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _3035 = mapSize;
    }
    int2 baseSize = _3035;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        return fallback;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return fallback;
    }
    return float(((data.y * 256) + data.z) - 32768) / 256.0f;
}

float riseAt(float2 pixel, float z)
{
    float2 param = pixel;
    float ground = groundAt(param);
    float2 param_1 = pixel + float2(0.0f, 4.0f);
    float below = groundAt(param_1);
    if ((ground < (-10000.0f)) || (below < (-10000.0f)))
    {
        return 0.0f;
    }
    float slope = ((below - ground) * ambient_view.z) / 4.0f;
    float _4276;
    if (slope > 0.100000001490116119384765625f)
    {
        _4276 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _4276 = 0.0f;
    }
    return _4276;
}

float spriteFlatness(float2 pixel, float hereZ, float scale)
{
    float sxz = 0.0f;
    float sxx = 0.0f;
    float hxz = 0.0f;
    float hxx = 0.0f;
    for (int i = -3; i <= 3; i++)
    {
        if (i == 0)
        {
            continue;
        }
        float off = 2.0f * float(i);
        float2 param = pixel + float2(0.0f, off * scale);
        float4 v = positionAt(param);
        if (v.w < 0.25f)
        {
            float2 param_1 = v.xy;
            float param_2 = v.z / 27.7128124237060546875f;
            bool param_3 = false;
            float2 param_4 = ambient_frame.xy;
            float dz = lotPoint(param_1, param_2, param_3, param_4).z - hereZ;
            float w = 1.0f - smoothstep(0.100000001490116119384765625f, 0.180000007152557373046875f, abs(dz));
            sxz += ((w * off) * dz);
            sxx += ((w * off) * off);
        }
        float2 param_5 = pixel + float2(off * scale, 0.0f);
        float4 h = positionAt(param_5);
        if (h.w < 0.25f)
        {
            float2 param_6 = h.xy;
            float param_7 = h.z / 27.7128124237060546875f;
            bool param_8 = false;
            float2 param_9 = ambient_frame.xy;
            float dz_1 = lotPoint(param_6, param_7, param_8, param_9).z - hereZ;
            float w_1 = 1.0f - smoothstep(0.100000001490116119384765625f, 0.180000007152557373046875f, abs(dz_1));
            hxz += ((w_1 * off) * dz_1);
            hxx += ((w_1 * off) * off);
        }
    }
    float slope = 40.0f * max(abs(sxz) / max(sxx, 8.0f), abs(hxz) / max(hxx, 8.0f));
    return 1.0f - smoothstep(0.3499999940395355224609375f, 0.699999988079071044921875f, slope);
}

float3 snowSurfaceOffset(float4 lift)
{
    float3 _1373;
    if (lift.z > 0.5f)
    {
        _1373 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1373 = 0.0f.xxx;
    }
    return _1373;
}

int indoorStories()
{
    uint _1563_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1563_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _3247_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _3247_dummy_parameter));
    if (mSize.x <= 1)
    {
        return 0.0f;
    }
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 param_3 = sceneXY;
    float param_4 = rawKey + 0.14000000059604644775390625f;
    bool param_5 = false;
    float2 param_6 = ambient_frame.xy;
    float3 shifted = lotPoint(param_3, param_4, param_5, param_6);
    float2 atS = shifted.xy + ambient_frame.w.xx;
    float2 atR = rawHere.xy + ambient_frame.w.xx;
    int2 baseCell = int2(floor(atS - 0.5f.xx));
    float bestW = 0.0f;
    float bestScore = -100000.0f;
    float2 bestN = 0.707106769084930419921875f.xx;
    float2 snappedAt = atS;
    bool bestOverhangs = false;
    bool hasDiagonal = false;
    float2 diagonalAt = atS;
    float hasNx = step(0.1500000059604644775390625f, abs(nSurfX));
    float clampedNx = clamp(nSurfX, -0.75f, 0.75f);
    float _3391;
    int _3439;
    int _3446;
    int _3468;
    float _3489;
    float _3608;
    float _3629;
    float2 _3649;
    float2 _3656;
    float2 _3667;
    float2 _3683;
    float2 _3694;
    float2 _3701;
    bool _3858;
    float _4019;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _3340 = cell.x < 0;
            bool _3347;
            if (!_3340)
            {
                _3347 = cell.y < 0;
            }
            else
            {
                _3347 = _3340;
            }
            bool _3356;
            if (!_3347)
            {
                _3356 = cell.x >= mSize.x;
            }
            else
            {
                _3356 = _3347;
            }
            bool _3364;
            if (!_3356)
            {
                _3364 = cell.y >= bandH;
            }
            else
            {
                _3364 = _3356;
            }
            if (_3364)
            {
                continue;
            }
            int2 param_7 = cell;
            int param_8 = 0;
            int param_9 = mSize.x;
            int param_10 = bandH;
            int4 baseCellData = indoorData(param_7, param_8, param_9, param_10);
            if ((baseCellData.w & 8) == 0)
            {
                continue;
            }
            int baseCode = baseCellData.y;
            if (baseCode == 0)
            {
                float2 param_11 = (float2(cell) + 0.5f.xx) - ambient_frame.w.xx;
                float param_12 = ambient_contact.w;
                _3391 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _3391 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _3391;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _3439 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _3446 = rBase - 1;
                    }
                    else
                    {
                        _3446 = rBase + 1;
                    }
                    _3439 = _3446;
                }
                int r = _3439;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _3468 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _3468 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _3468;
                if (rowCode == 0)
                {
                    _3489 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _3489 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _3489;
                bool _3514 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _3525;
                if (!_3514)
                {
                    _3525 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _3525 = _3514;
                }
                if (_3525)
                {
                    continue;
                }
                int2 param_19 = cell;
                int param_20 = 3;
                int param_21 = r;
                int2 param_22 = mSize;
                int param_23 = bandH;
                int param_24 = stories;
                int cellW = maskCatFast(param_19, param_20, param_21, param_22, param_23, param_24);
                if (shifted.z > (floorZ + 0.319999992847442626953125f))
                {
                    int upMask = (((cellW & 64) != 0) ? 3 : 0) | (((cellW & 128) != 0) ? 60 : 0);
                    cellW &= upMask;
                }
                wBits |= (cellW & 63);
            }
            if (wBits == 0)
            {
                continue;
            }
            float2 cMin = float2(cell);
            float2 cMax = cMin + 1.0f.xx;
            for (int d = 0; d < 4; d++)
            {
                if ((wBits & (1 << d)) == 0)
                {
                    continue;
                }
                bool2 _3603 = (d <= 1).xx;
                float2 wn = float2(_3603.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _3603.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _3608 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _3608 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _3608;
                if (d <= 1)
                {
                    _3629 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _3629 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _3629;
                if (d == 0)
                {
                    _3649 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _3656 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _3667 = cMin;
                        }
                        else
                        {
                            _3667 = float2(cMin.x, cMax.y);
                        }
                        _3656 = _3667;
                    }
                    _3649 = _3656;
                }
                float2 segA = _3649;
                if (d == 0)
                {
                    _3683 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _3694 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _3701 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _3701 = cMax;
                        }
                        _3694 = _3701;
                    }
                    _3683 = _3694;
                }
                float2 segB = _3683;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _3765 = useR.xx;
                    float2 closest = float2(_3765.x ? clR.x : clS.x, _3765.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    float nearLowEnd = 1.0f - smoothstep(-0.189999997615814208984375f, -0.100000001490116119384765625f, pSeg);
                    float nearHighEnd = smoothstep(0.800000011920928955078125f, 0.959999978542327880859375f, pSeg);
                    float endPen = (nearLowEnd * 0.14000000059604644775390625f) + (nearHighEnd * ((camDelta < (-0.100000001490116119384765625f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f));
                    float expNx = (wn.x - wn.y) * 0.4799999892711639404296875f;
                    float nxBonus = (hasNx * 0.119999997317790985107421875f) * (1.0f - abs(clampedNx - expNx));
                    float score = ((1.0f - (dist / 0.1599999964237213134765625f)) - endPen) + nxBonus;
                    bestW = max(bestW, w);
                    if (score > bestScore)
                    {
                        bestScore = score;
                        bestN = wn;
                        float column = (atS.x - atS.y) - (segA.x - segA.y);
                        if (d <= 1)
                        {
                            _3858 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _3858 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _3858;
                        snappedAt = closest + (wn * 0.0350000001490116119384765625f);
                    }
                }
            }
            if ((wBits & 32) != 0)
            {
                float2 wn_1 = 0.707106769084930419921875f.xx;
                float2 segA_1 = float2(cMin.x, cMax.y);
                float2 segB_1 = float2(cMax.x, cMin.y);
                float pS_1 = clamp(0.5f * ((atS.x - cMin.x) - (atS.y - cMax.y)), 0.0f, 1.0f);
                float pR_1 = clamp(0.5f * ((atR.x - cMin.x) - (atR.y - cMax.y)), 0.0f, 1.0f);
                float2 clS_1 = lerp(segA_1, segB_1, pS_1.xx);
                float2 clR_1 = lerp(segA_1, segB_1, pR_1.xx);
                float dS_1 = length(atS - clS_1);
                float dR_1 = length(atR - clR_1);
                bool useR_1 = (dot(atR - clR_1, wn_1) >= (-0.0199999995529651641845703125f)) && (dR_1 < dS_1);
                float dist_1 = useR_1 ? dR_1 : dS_1;
                float w_1 = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist_1);
                if (w_1 > 0.0f)
                {
                    bool2 _3976 = useR_1.xx;
                    float2 closest_1 = float2(_3976.x ? clR_1.x : clS_1.x, _3976.y ? clR_1.y : clS_1.y);
                    if ((pS_1 > 0.0f) && (pS_1 < 1.0f))
                    {
                        hasDiagonal = true;
                        diagonalAt = closest_1 + (wn_1 * 0.0350000001490116119384765625f);
                    }
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _4019 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _4019 = 0.0f;
                    }
                    float endPen_1 = _4019;
                    float nxBonus_1 = (hasNx * 0.119999997317790985107421875f) * (1.0f - abs(clampedNx));
                    float score_1 = ((1.0f - (dist_1 / 0.1599999964237213134765625f)) - endPen_1) + nxBonus_1;
                    bestW = max(bestW, w_1);
                    if (score_1 > bestScore)
                    {
                        bestScore = score_1;
                        bestN = wn_1;
                        bestOverhangs = false;
                        snappedAt = closest_1 + (wn_1 * 0.0350000001490116119384765625f);
                    }
                }
            }
            if ((wBits & 16) != 0)
            {
                float pS_2 = clamp(0.5f * ((atS.x - cMin.x) + (atS.y - cMin.y)), 0.0f, 1.0f);
                float pR_2 = clamp(0.5f * ((atR.x - cMin.x) + (atR.y - cMin.y)), 0.0f, 1.0f);
                float2 clS_2 = cMin + pS_2.xx;
                float2 clR_2 = cMin + pR_2.xx;
                float side = ((atS.x - cMin.x) >= (atS.y - cMin.y)) ? 1.0f : (-1.0f);
                float2 wn_2 = float2(0.707106769084930419921875f * side, (-0.707106769084930419921875f) * side);
                float dS_2 = length(atS - clS_2);
                float dR_2 = length(atR - clR_2);
                bool useR_2 = (dot(atR - clR_2, wn_2) >= (-0.0199999995529651641845703125f)) && (dR_2 < dS_2);
                float dist_2 = useR_2 ? dR_2 : dS_2;
                float w_2 = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist_2);
                if (w_2 > 0.0f)
                {
                    bool2 _4157 = useR_2.xx;
                    float2 closest_2 = float2(_4157.x ? clR_2.x : clS_2.x, _4157.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    float nearLowEnd_1 = 1.0f - smoothstep(0.0f, 0.07999999821186065673828125f, pSeg_2);
                    float nearHighEnd_1 = smoothstep(0.839999973773956298828125f, 0.9700000286102294921875f, pSeg_2);
                    float endPen_2 = (nearLowEnd_1 * 0.14000000059604644775390625f) + (nearHighEnd_1 * ((camDelta_2 < (-0.100000001490116119384765625f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f));
                    float score_2 = (1.0f - (dist_2 / 0.1599999964237213134765625f)) - endPen_2;
                    bestW = max(bestW, w_2);
                    if (score_2 > bestScore)
                    {
                        bestScore = score_2;
                        bestN = wn_2;
                        bestOverhangs = false;
                        snappedAt = closest_2 + (wn_2 * 0.0350000001490116119384765625f);
                    }
                }
            }
        }
    }
    if (bestW <= 0.001000000047497451305389404296875f)
    {
        return 0.0f;
    }
    if (bestOverhangs && hasDiagonal)
    {
        bestN = 0.707106769084930419921875f.xx;
        snappedAt = diagonalAt;
    }
    outWallN = bestN;
    outWallPos = float3(snappedAt - ambient_frame.w.xx, shifted.z);
    return bestW;
}

float wallBase(int a, int b)
{
    int param = max(a, b);
    int param_1 = 0;
    float param_2 = ambient_contact.w;
    return floorHeight(param, param_1, param_2);
}

float3 builtWallPoint(float2 sceneXY, float key, float2 n)
{
    float2 param = sceneXY;
    float param_1 = key + 0.14000000059604644775390625f;
    bool param_2 = false;
    float2 param_3 = ambient_frame.xy;
    float3 shifted = lotPoint(param, param_1, param_2, param_3);
    float2 at = shifted.xy + ambient_frame.w.xx;
    float2 snapped = at;
    if (abs(n.x) > 0.89999997615814208984375f)
    {
        snapped.x = floor(at.x + 0.5f);
    }
    else
    {
        if (abs(n.y) > 0.89999997615814208984375f)
        {
            snapped.y = floor(at.y + 0.5f);
        }
        else
        {
            snapped += (0.5f * (floor((at.x + at.y) + 0.5f) - (at.x + at.y))).xx;
        }
    }
    if (length(snapped - at) > 0.25f)
    {
        snapped = at;
    }
    float2 joint = floor(snapped + 0.5f.xx);
    float2 delta = snapped - joint;
    bool _2149 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _2160;
    if (_2149)
    {
        _2160 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _2160 = _2149;
    }
    if (_2160)
    {
        int2 cell = int2(joint);
        int2 face = int2(round(n));
        int2 param_4 = cell;
        int param_5 = 1;
        int param_6 = 0;
        int2 param_7 = cell - face;
        int param_8 = 1;
        int param_9 = 0;
        int param_10 = maskCatAt(param_4, param_5, param_6);
        int param_11 = maskCatAt(param_7, param_8, param_9);
        float base0 = wallBase(param_10, param_11);
        int row = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, indoorStories() - 1);
        int2 param_12 = cell;
        int param_13 = 3;
        int param_14 = row;
        if ((maskCatAt(param_12, param_13, param_14) & 5) == 5)
        {
            snapped += ((0.100000001490116119384765625f.xx - delta) * float2(face.yx));
        }
    }
    return float3((snapped + (n * 0.0350000001490116119384765625f)) - ambient_frame.w.xx, shifted.z);
}

float sampleHullDilated(float2 op, float key, int yOffset, int2 sliceMax, float pad)
{
    int2 center = int2(floor(op));
    float best = 0.0f;
    for (int dy = -1; dy <= 1; dy++)
    {
        for (int dx = -1; dx <= 1; dx++)
        {
            int2 c = clamp(center + int2(dx, dy), int2(0, 0), sliceMax);
            int4 r = int4((voxelMap.Load(int3(int2(c.x, c.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
            int f = (r.x * 256) + r.y;
            if (f == 0)
            {
                continue;
            }
            float frontKey = (float(f) / 256.0f) - 16.0f;
            float backKey = (float((r.z * 256) + r.w) / 256.0f) - 16.0f;
            float v = smoothstep(-pad, 0.0599999986588954925537109375f, frontKey - key) * smoothstep(-pad, 0.0599999986588954925537109375f, key - backKey);
            best = max(best, v);
        }
    }
    return best;
}

float dualViewHullSolid(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float pad)
{
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _6552 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _6562;
    if (!_6552)
    {
        _6562 = op0.x >= float(oSize.x);
    }
    else
    {
        _6562 = _6552;
    }
    bool _6571;
    if (!_6562)
    {
        _6571 = op0.y >= float(halfH);
    }
    else
    {
        _6571 = _6562;
    }
    if (_6571)
    {
        return 0.0f;
    }
    float2 param = op0;
    float param_1 = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    int param_2 = 0;
    int2 param_3 = sliceMax;
    float param_4 = pad;
    float in0 = sampleHullDilated(param, param_1, param_2, param_3, param_4);
    if (in0 <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - q.y, q.x, q.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _6635 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6645;
    if (!_6635)
    {
        _6645 = op1.x >= float(oSize.x);
    }
    else
    {
        _6645 = _6635;
    }
    bool _6654;
    if (!_6645)
    {
        _6654 = op1.y >= float(halfH);
    }
    else
    {
        _6654 = _6645;
    }
    if (_6654)
    {
        return 0.0f;
    }
    float2 param_5 = op1;
    float param_6 = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    int param_7 = halfH;
    int2 param_8 = sliceMax;
    float param_9 = pad;
    float in1 = sampleHullDilated(param_5, param_6, param_7, param_8, param_9);
    return min(in0, in1);
}

int structureDistance(int4 ground)
{
    return ground.w >> 4;
}

float indoors(float3 lot)
{
    uint _2397_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2397_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _2447;
    float _2460;
    float2 _2594;
    float2 _2600;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _2447 = f.x;
        }
        else
        {
            _2447 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _2460 = f.y;
        }
        else
        {
            _2460 = 1.0f - f.y;
        }
        float weight = _2447 * _2460;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _2490 = i == 0;
        bool _2497;
        if (_2490)
        {
            int4 param_7 = data;
            _2497 = structureDistance(param_7) >= 2;
        }
        else
        {
            _2497 = _2490;
        }
        if (_2497)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _2505 = baseCode == 0;
        bool _2513;
        if (!_2505)
        {
            _2513 = (data.w & 2) == 0;
        }
        else
        {
            _2513 = _2505;
        }
        if (_2513)
        {
            continue;
        }
        float ground = ambient_contact.w + (float(baseCode - 1) / 8.0f);
        if (lot.z > ((ground + (float(stories) * 2.9500000476837158203125f)) - 0.100000001490116119384765625f))
        {
            continue;
        }
        if (lot.z < (ground - 0.119999997317790985107421875f))
        {
            continue;
        }
        int row = clamp(int(floor(((lot.z - ground) + 0.099899999797344207763671875f) / 2.9500000476837158203125f)), 0, stories - 1);
        if (row > 0)
        {
            int2 param_8 = at;
            int param_9 = row;
            int param_10 = mSize.x;
            int param_11 = bandH;
            data = indoorData(param_8, param_9, param_10, param_11);
        }
        if (data.x < 2)
        {
            continue;
        }
        int part = data.z & 7;
        if (part == 0)
        {
            sum += weight;
            continue;
        }
        if (part == 1)
        {
            _2594 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _2600 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _2606 = (part == 3).xx;
                _2600 = float2(_2606.x ? (-1.0f).xx.x : 1.0f.xx.x, _2606.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _2594 = _2600;
        }
        float2 toward = _2594;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

int cellRoom(int4 data, float2 localU)
{
    int room = data.x >> 1;
    int part = data.z & 7;
    if ((room == 0) || (part == 0))
    {
        return room;
    }
    float2 _1750;
    if (part == 1)
    {
        _1750 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1758;
        if (part == 2)
        {
            _1758 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1768 = (part == 3).xx;
            _1758 = float2(_1768.x ? (-1.0f).xx.x : 1.0f.xx.x, _1768.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1750 = _1758;
    }
    float2 toward = _1750;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int4 indoorCell(int2 at, int row)
{
    uint _1653_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1653_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1659 = row < 0;
    bool _1670;
    if (!_1659)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1670 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1670 = _1659;
    }
    if (_1670)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

int effectiveRoomAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = row;
    int4 param_2 = indoorCell(param, param_1);
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
}

float floorWallAO(float3 here)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    uint _11743_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _11743_dummy_parameter));
    int2 param = size;
    int band = indoorBandH(param);
    int2 param_1 = size;
    int param_2 = band;
    int stories = indoorStories(param_1, param_2);
    int2 param_3 = cell;
    int param_4 = 0;
    int param_5 = size.x;
    int param_6 = band;
    int4 data = indoorData(param_3, param_4, param_5, param_6);
    int4 param_7 = data;
    if (structureDistance(param_7) >= 2)
    {
        return 0.0f;
    }
    int param_8 = data.y;
    int param_9 = 0;
    float param_10 = here.z;
    float base = floorHeight(param_8, param_9, param_10);
    int row = clamp(int(floor(((here.z - base) + 0.1500000059604644775390625f) / 2.9500000476837158203125f)), 0, stories - 1);
    if (row > 0)
    {
        int2 param_11 = cell;
        int param_12 = row;
        int param_13 = size.x;
        int param_14 = band;
        data = indoorData(param_11, param_12, param_13, param_14);
    }
    int2 param_15 = cell;
    int param_16 = stories + row;
    int param_17 = size.x;
    int param_18 = band;
    int4 edges = indoorData(param_15, param_16, param_17, param_18);
    int wallEdges = edges.x;
    int fenceEdges = edges.y;
    int4 param_19 = data;
    float2 param_20 = u;
    int rHere = cellRoom(param_19, param_20);
    uint _11834_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _11834_dummy_parameter)));
    float occ = 0.0f;
    float _11848;
    float _11856;
    float _11865;
    int2 _11962;
    int2 _11969;
    float2 _11983;
    float2 _11992;
    float2 _12001;
    float2 _12042;
    float2 _12051;
    float2 _12060;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _11848 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _11856 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _11865 = u.y;
                }
                else
                {
                    _11865 = 1.0f - u.y;
                }
                _11856 = _11865;
            }
            _11848 = _11856;
        }
        float dist = _11848;
        if (dist >= 0.560000002384185791015625f)
        {
            continue;
        }
        int bit = 1 << d;
        if ((wallEdges & bit) != 0)
        {
            float crease = exp((-dist) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist));
            float soft = 1.0f - (dist / 0.560000002384185791015625f);
            soft *= soft;
            occ += ((0.579999983310699462890625f * crease) + (0.519999980926513671875f * soft));
            continue;
        }
        if ((fenceEdges & bit) != 0)
        {
            if (dist < 0.300000011920928955078125f)
            {
                float crease_1 = exp((-dist) / 0.07500000298023223876953125f) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.300000011920928955078125f, dist));
                float soft_1 = 1.0f - (dist / 0.300000011920928955078125f);
                soft_1 *= soft_1;
                occ += (0.680000007152557373046875f * ((0.60000002384185791015625f * crease_1) + (0.4799999892711639404296875f * soft_1)));
            }
            continue;
        }
        if ((wallEdges == 0) && (fenceEdges == 0))
        {
            if (d == 0)
            {
                _11962 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _11969 = int2(1, 0);
                }
                else
                {
                    bool2 _11976 = (d == 2).xx;
                    _11969 = int2(_11976.x ? int2(0, -1).x : int2(0, 1).x, _11976.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _11962 = _11969;
            }
            int2 _step = _11962;
            if (d == 0)
            {
                _11983 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11992 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _12001 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _12001 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _11992 = _12001;
                }
                _11983 = _11992;
            }
            float2 nbrU = _11983;
            int2 param_21 = cell + _step;
            int param_22 = row;
            float2 param_23 = nbrU;
            int rNbr = effectiveRoomAt(param_21, param_22, param_23);
            bool _12026 = rHere == rNbr;
            bool _12035;
            if (!_12026)
            {
                _12035 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _12035 = _12026;
            }
            if (_12035)
            {
                continue;
            }
            if (d == 0)
            {
                _12042 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _12051 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _12060 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _12060 = float2(u.x, 1.0f);
                    }
                    _12051 = _12060;
                }
                _12042 = _12051;
            }
            float2 edgeLocal = _12042;
            float2 edgePos = float2(cell) + edgeLocal;
            float2 dirF = float2(_step);
            float hA = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, ((edgePos + (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize, 0.0f).x) * 128.0f) - here.z;
            float hB = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, ((edgePos - (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize, 0.0f).x) * 128.0f) - here.z;
            float wallPresent = smoothstep(0.07999999821186065673828125f, 0.2800000011920928955078125f, max(hA, hB));
            float crease_2 = exp((-dist) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist));
            float soft_2 = 1.0f - (dist / 0.560000002384185791015625f);
            soft_2 *= soft_2;
            occ += (((0.579999983310699462890625f * crease_2) + (0.519999980926513671875f * soft_2)) * wallPresent);
        }
    }
    if ((wallEdges & 48) != 0)
    {
        if ((wallEdges & 16) != 0)
        {
            float dist_1 = abs(u.x - u.y) * 0.707106769084930419921875f;
            if (dist_1 < 0.560000002384185791015625f)
            {
                float crease_3 = exp((-dist_1) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist_1));
                float soft_3 = 1.0f - (dist_1 / 0.560000002384185791015625f);
                occ += ((0.579999983310699462890625f * crease_3) + ((0.519999980926513671875f * soft_3) * soft_3));
            }
        }
        if ((wallEdges & 32) != 0)
        {
            float dist_2 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
            if (dist_2 < 0.560000002384185791015625f)
            {
                float crease_4 = exp((-dist_2) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist_2));
                float soft_4 = 1.0f - (dist_2 / 0.560000002384185791015625f);
                occ += ((0.579999983310699462890625f * crease_4) + ((0.519999980926513671875f * soft_4) * soft_4));
            }
        }
    }
    else
    {
        if ((fenceEdges & 48) != 0)
        {
            if ((fenceEdges & 16) != 0)
            {
                float dist_3 = abs(u.x - u.y) * 0.707106769084930419921875f;
                if (dist_3 < 0.300000011920928955078125f)
                {
                    float crease_5 = exp((-dist_3) / 0.07500000298023223876953125f) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.300000011920928955078125f, dist_3));
                    float soft_5 = 1.0f - (dist_3 / 0.300000011920928955078125f);
                    occ += (0.680000007152557373046875f * ((0.60000002384185791015625f * crease_5) + ((0.4799999892711639404296875f * soft_5) * soft_5)));
                }
            }
            if ((fenceEdges & 32) != 0)
            {
                float dist_4 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                if (dist_4 < 0.300000011920928955078125f)
                {
                    float crease_6 = exp((-dist_4) / 0.07500000298023223876953125f) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.300000011920928955078125f, dist_4));
                    float soft_6 = 1.0f - (dist_4 / 0.300000011920928955078125f);
                    occ += (0.680000007152557373046875f * ((0.60000002384185791015625f * crease_6) + ((0.4799999892711639404296875f * soft_6) * soft_6)));
                }
            }
        }
        else
        {
            int part = data.z & 7;
            if (part != 0)
            {
                float _12333;
                if (part <= 2)
                {
                    _12333 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _12333 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _12333;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _12360;
                    if (part <= 2)
                    {
                        _12360 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _12360 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _12360;
                    float2 edgePos_1 = float2(cell) + edgeLocal_1;
                    float hD = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, (edgePos_1 * ambient_frame.z) / gridSize, 0.0f).x) * 128.0f) - here.z;
                    float wallPresent_1 = smoothstep(0.07999999821186065673828125f, 0.2800000011920928955078125f, hD);
                    float crease_7 = exp((-dist_5) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist_5));
                    float soft_7 = 1.0f - (dist_5 / 0.560000002384185791015625f);
                    occ += (((0.579999983310699462890625f * crease_7) + ((0.519999980926513671875f * soft_7) * soft_7)) * wallPresent_1);
                }
            }
        }
    }
    return clamp(occ, 0.0f, 1.4500000476837158203125f);
}

int2 casterCell(float2 pixel, float2 size)
{
    return clamp(int2(pixel * (float2(128.0f, 64.0f) / size)), int2(0, 0), int2(127, 63));
}

bool coversCaster(float2 pixel, float2 size)
{
    float2 param = pixel;
    float2 param_1 = size;
    int2 cell = casterCell(param, param_1);
    return (ambient_casterRows[cell.y][cell.x >> 5] & (1u << uint(cell.x & 31))) != 0u;
}

float dynamicSimOccAt(float3 q, float pad)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
    uint _6303_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6303_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _6316 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6326;
    if (!_6316)
    {
        float2 _6323 = wSize - 0.5f.xx;
        _6326 = any(bool2(wp.x >= _6323.x, wp.y >= _6323.y));
    }
    else
    {
        _6326 = _6316;
    }
    if (_6326)
    {
        return 0.0f;
    }
    float2 uv = wp / wSize;
    float4 wFront = worldDepthMap.GatherRed(_worldDepthMap_sampler, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float4 wBack = worldBackDepthMap.GatherRed(_worldBackDepthMap_sampler, uv);
    float key = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    float4 valid = step(wFront, 0.99989998340606689453125f.xxxx) * step(9.9999997473787516355514526367188e-05f.xxxx, wBack);
    float4 fKey = (0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx;
    float4 bKey = (0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx;
    float4 inSim = (valid * smoothstep((-pad).xxxx, 0.039999999105930328369140625f.xxxx, fKey - key.xxxx)) * smoothstep((-pad).xxxx, 0.039999999105930328369140625f.xxxx, key.xxxx - bKey);
    float2 f = frac(wp - 0.5f.xx);
    return lerp(lerp(inSim.w, inSim.z, f.x), lerp(inSim.x, inSim.y, f.x), f.y);
}

float simFootAO(float3 here)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float3 qC = float3(here.xy, here.z + 0.054999999701976776123046875f);
    float2 sceneC = float2(32.0f * (qC.x - qC.y), (16.0f * (qC.x + qC.y)) - (40.0f * qC.z)) + ambient_frame.xy;
    float2 wpC = ambient_shadowView.xy + (sceneC * ambient_shadowView.z);
    bool _13325 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13335;
    if (!_13325)
    {
        _13335 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13335 = _13325;
    }
    bool _13345;
    if (!_13335)
    {
        _13345 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13345 = _13335;
    }
    bool _13355;
    if (!_13345)
    {
        _13355 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13355 = _13345;
    }
    if (_13355)
    {
        return 0.0f;
    }
    uint _13362_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13362_dummy_parameter)));
    bool _13367 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _13377;
    if (!_13367)
    {
        float2 _13374 = wSize - 8.0f.xx;
        _13377 = any(bool2(wpC.x >= _13374.x, wpC.y >= _13374.y));
    }
    else
    {
        _13377 = _13367;
    }
    if (_13377)
    {
        return 0.0f;
    }
    float2 param = wpC;
    float2 param_1 = wSize;
    if (!coversCaster(param, param_1))
    {
        return 0.0f;
    }
    int2 ic = int2(floor(wpC));
    float dMin = worldDepthMap.Load(int3(ic, 0)).x;
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(-6, -4), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(6, -4), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(-6, 4), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(6, 4), 0)).x);
    if (dMin >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float acc = 0.0f;
    for (int iy = -2; iy <= 2; iy++)
    {
        float wy = _13458[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.0500000007450580596923828125f), here.z + 0.054999999701976776123046875f);
            float3 param_2 = q;
            float param_3 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param_2, param_3) * (_13458[ix + 2] * wy));
        }
    }
    return clamp(1.0f - exp((-acc) * 2.599999904632568359375f), 0.0f, 1.0f);
}

float3 sampleBakedGroundAO(float2 lotXY, int levelRow, int2 oSize)
{
    int aoSize = oSize.x / 4;
    if ((aoSize <= 0) || (levelRow < 0))
    {
        return 0.0f.xxx;
    }
    int2 param = oSize;
    int aoRows = voxelAoRows(param);
    if ((levelRow >> 2) >= aoRows)
    {
        return 0.0f.xxx;
    }
    int halfH = ((oSize.x / 2) + 128) + (256 * aoRows);
    int yBase = (halfH * 2) + ((levelRow >> 2) * aoSize);
    if (oSize.y < (yBase + aoSize))
    {
        return 0.0f.xxx;
    }
    float2 p = (lotXY * 8.0f) - 0.5f.xx;
    bool _13131 = p.x < (-0.5f);
    bool _13138;
    if (!_13131)
    {
        _13138 = p.y < (-0.5f);
    }
    else
    {
        _13138 = _13131;
    }
    bool _13147;
    if (!_13138)
    {
        _13147 = p.x >= float(aoSize);
    }
    else
    {
        _13147 = _13138;
    }
    bool _13156;
    if (!_13147)
    {
        _13156 = p.y >= float(aoSize);
    }
    else
    {
        _13156 = _13147;
    }
    if (_13156)
    {
        return 0.0f.xxx;
    }
    int2 i0 = int2(floor(p));
    float2 f = clamp(p - float2(i0), 0.0f.xx, 1.0f.xx);
    int2 maxC = (aoSize - 1).xx;
    int2 c00 = clamp(i0, int2(0, 0), maxC);
    int2 c10 = clamp(i0 + int2(1, 0), int2(0, 0), maxC);
    int2 c01 = clamp(i0 + int2(0, 1), int2(0, 0), maxC);
    int2 c11 = clamp(i0 + int2(1, 1), int2(0, 0), maxC);
    int xOff = (levelRow & 3) * aoSize;
    float3 v00 = voxelMap.Load(int3(int2(xOff + c00.x, yBase + c00.y), 0)).xyz;
    float3 v10 = voxelMap.Load(int3(int2(xOff + c10.x, yBase + c10.y), 0)).xyz;
    float3 v01 = voxelMap.Load(int3(int2(xOff + c01.x, yBase + c01.y), 0)).xyz;
    float3 v11 = voxelMap.Load(int3(int2(xOff + c11.x, yBase + c11.y), 0)).xyz;
    return lerp(lerp(v00, v10, f.x.xxx), lerp(v01, v11, f.x.xxx), f.y.xxx);
}

float voxelGroundAO(float3 here, float simContact, int levelRow, int2 vSize, out float outContact)
{
    float2 param = here.xy;
    int param_1 = levelRow;
    int2 param_2 = vSize;
    float3 baked = sampleBakedGroundAO(param, param_1, param_2);
    float staticContact = clamp(baked.x * 0.7799999713897705078125f, 0.0f, 1.0f);
    float combinedContact = max(staticContact, simContact);
    outContact = staticContact + ((combinedContact - staticContact) * lerp(1.0f, 0.519999980926513671875f, staticContact));
    float staticHemi = clamp(baked.z, 0.0f, 1.0f);
    float combinedHemi = max(staticHemi, clamp(staticHemi + (simContact * 0.2800000011920928955078125f), 0.0f, 1.0f));
    return staticHemi + ((combinedHemi - staticHemi) * 0.519999980926513671875f);
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float offLotGroundAO(float3 here, float scale, inout float outContact)
{
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    float3 param = here;
    float2 snapScene = (floor(sceneOf(param) * 0.5f) * 2.0f) + 1.0f.xx;
    float bestC = 0.0f;
    float sumC = 0.0f;
    float bestH = 0.0f;
    float sumH = 0.0f;
    for (int r = 0; r < 3; r++)
    {
        float sy = ambient_view.y + ((snapScene.y + _13551[r]) * scale);
        bool _13562 = sy < 0.0f;
        bool _13571;
        if (!_13562)
        {
            _13571 = sy > float(limit.y);
        }
        else
        {
            _13571 = _13562;
        }
        if (_13571)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _13600 = sx < 0.0f;
            bool _13609;
            if (!_13600)
            {
                _13609 = sx > float(limit.x);
            }
            else
            {
                _13609 = _13600;
            }
            if (_13609)
            {
                continue;
            }
            int2 sp = int2(int(floor(sx)), iy);
            float qDepth = depthMap.Load(int3(sp, 0)).x;
            if (qDepth >= 1.0f)
            {
                continue;
            }
            float2 qScene = ((float2(sp) + 0.5f.xx) - ambient_view.xy) / scale.xx;
            float2 param_1 = qScene;
            float param_2 = (0.62000000476837158203125f - qDepth) / 0.0030000000260770320892333984375f;
            bool param_3 = false;
            float2 param_4 = ambient_frame.xy;
            float3 qLot = lotPoint(param_1, param_2, param_3, param_4);
            float dz = qLot.z - here.z;
            if ((dz < (-0.100000001490116119384765625f)) || (dz > 0.7200000286102294921875f))
            {
                continue;
            }
            float dxy = length(qLot.xy - here.xy);
            if (dxy > 0.4799999892711639404296875f)
            {
                continue;
            }
            float zW = smoothstep(-0.100000001490116119384765625f, 0.00999999977648258209228515625f, dz) * (1.0f - smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, dz));
            float cHit = (1.0f - smoothstep(0.039999999105930328369140625f, 0.3400000035762786865234375f, dxy)) * zW;
            float hHit = (1.0f - smoothstep(0.0599999986588954925537109375f, 0.4799999892711639404296875f, dxy)) * zW;
            bestC = max(bestC, cHit);
            sumC += cHit;
            bestH = max(bestH, hHit);
            sumH += hHit;
        }
    }
    outContact = clamp((bestC * 0.62000000476837158203125f) + min(sumC * 0.02500000037252902984619140625f, 0.1599999964237213134765625f), 0.0f, 0.7599999904632568359375f);
    return clamp((bestH * 0.37999999523162841796875f) + min(sumH * 0.02199999988079071044921875f, 0.180000007152557373046875f), 0.0f, 0.560000002384185791015625f);
}

int storyRowAt(int2 cell, float z, float fallbackBase, float margin)
{
    int stories = indoorStories();
    int2 param = cell;
    int param_1 = 0;
    float param_2 = fallbackBase;
    float base0 = floorAt(param, param_1, param_2);
    return clamp(int(floor(((z - base0) + margin) / 2.9500000476837158203125f)), 0, stories - 1);
}

float wallCornerAO(float3 here, float2 horizN)
{
    float2 planePos = here.xy + ambient_frame.w.xx;
    float2 at = planePos + (horizN * 0.100000001490116119384765625f);
    int2 baseCell = int2(floor(at - 0.5f.xx));
    float occ = 0.0f;
    int2 _12698;
    int2 _12704;
    float2 _12731;
    float2 _12738;
    float2 _12749;
    float2 _12765;
    float2 _12776;
    float2 _12783;
    float2 _12817;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            int2 param = cell;
            float param_1 = here.z;
            float param_2 = here.z;
            float param_3 = 0.1500000059604644775390625f;
            int row = storyRowAt(param, param_1, param_2, param_3);
            int2 param_4 = cell;
            int param_5 = 3;
            int param_6 = row;
            int wallEdges = maskCatAt(param_4, param_5, param_6);
            if (wallEdges == 0)
            {
                continue;
            }
            float2 cMin = float2(cell);
            float2 cMax = cMin + 1.0f.xx;
            for (int d = 0; d < 4; d++)
            {
                if ((wallEdges & (1 << d)) == 0)
                {
                    continue;
                }
                if (d == 0)
                {
                    _12698 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _12704 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _12710 = (d == 2).xx;
                        _12704 = int2(_12710.x ? int2(0, -1).x : int2(0, 1).x, _12710.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _12698 = _12704;
                }
                int2 _step = _12698;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _12731 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _12738 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12749 = cMin;
                        }
                        else
                        {
                            _12749 = float2(cMin.x, cMax.y);
                        }
                        _12738 = _12749;
                    }
                    _12731 = _12738;
                }
                float2 segA = _12731;
                if (d == 0)
                {
                    _12765 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _12776 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12783 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _12783 = cMax;
                        }
                        _12776 = _12783;
                    }
                    _12765 = _12776;
                }
                float2 segB = _12765;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _12817 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _12817 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _12817;
                float dist = length(at - closest);
                if (dist >= 0.4600000083446502685546875f)
                {
                    continue;
                }
                float t = 1.0f - (dist / 0.4600000083446502685546875f);
                float term = ((0.550000011920928955078125f * exp((-dist) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.23999999463558197021484375f, 0.4600000083446502685546875f, dist))) + ((0.449999988079071044921875f * t) * t);
                occ = max(occ, (perpWeight * frontHemi) * term);
            }
            if ((wallEdges & 16) != 0)
            {
                float2 diagN = float2(-0.707106769084930419921875f, 0.707106769084930419921875f);
                float perpWeight_1 = 1.0f - smoothstep(0.800000011920928955078125f, 0.9700000286102294921875f, abs(dot(diagN, horizN)));
                float frontHemi_1 = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(cMin - planePos, horizN), dot(cMax - planePos, horizN)));
                if ((perpWeight_1 * frontHemi_1) > 0.001000000047497451305389404296875f)
                {
                    float proj = clamp(0.5f * ((at.x - cMin.x) + (at.y - cMin.y)), 0.0f, 1.0f);
                    float dist_1 = length(at - (cMin + proj.xx));
                    if (dist_1 < 0.4600000083446502685546875f)
                    {
                        float t_1 = 1.0f - (dist_1 / 0.4600000083446502685546875f);
                        float term_1 = ((0.5f * exp((-dist_1) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.23999999463558197021484375f, 0.4600000083446502685546875f, dist_1))) + ((0.4000000059604644775390625f * t_1) * t_1);
                        occ = max(occ, (perpWeight_1 * frontHemi_1) * term_1);
                    }
                }
            }
            if ((wallEdges & 32) != 0)
            {
                float2 diagN_1 = 0.707106769084930419921875f.xx;
                float perpWeight_2 = 1.0f - smoothstep(0.800000011920928955078125f, 0.9700000286102294921875f, abs(dot(diagN_1, horizN)));
                float2 segA_1 = float2(cMin.x, cMax.y);
                float2 segB_1 = float2(cMax.x, cMin.y);
                float frontHemi_2 = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA_1 - planePos, horizN), dot(segB_1 - planePos, horizN)));
                if ((perpWeight_2 * frontHemi_2) > 0.001000000047497451305389404296875f)
                {
                    float proj_1 = clamp(0.5f * ((at.x - cMin.x) - (at.y - cMax.y)), 0.0f, 1.0f);
                    float dist_2 = length(at - float2(cMin.x + proj_1, cMax.y - proj_1));
                    if (dist_2 < 0.4600000083446502685546875f)
                    {
                        float t_2 = 1.0f - (dist_2 / 0.4600000083446502685546875f);
                        float term_2 = ((0.5f * exp((-dist_2) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.23999999463558197021484375f, 0.4600000083446502685546875f, dist_2))) + ((0.4000000059604644775390625f * t_2) * t_2);
                        occ = max(occ, (perpWeight_2 * frontHemi_2) * term_2);
                    }
                }
            }
        }
    }
    return clamp(occ, 0.0f, 1.0f);
}

float foundationFenceAO(float3 here, float2 normal, float groundZ)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 post = int2(floor(at + 0.5f.xx));
    float2 delta = at - float2(post);
    float depthShift = dot(delta, normal) / (normal.x + normal.y);
    float2 offset = delta - depthShift.xx;
    float dist = length(offset);
    if (dist >= 0.2599999904632568359375f)
    {
        return 0.0f;
    }
    bool diagonal = min(normal.x, normal.y) > 0.5f;
    int _2283;
    if (diagonal)
    {
        _2283 = 5;
    }
    else
    {
        _2283 = (normal.x > 0.5f) ? 4 : 1;
    }
    int outward = _2283;
    int2 param = post;
    int param_1 = 4;
    int param_2 = 0;
    int fences = maskCatAt(param, param_1, param_2);
    if ((fences & (outward | 16)) == 0)
    {
        return 0.0f;
    }
    int2 slab = int2(floor((float2(post) + offset) - (normal * 0.039999999105930328369140625f)));
    int2 param_3 = slab;
    int param_4 = 2;
    int param_5 = 0;
    if ((maskCatAt(param_3, param_4, param_5) & 8) == 0)
    {
        return 0.0f;
    }
    float z = here.z - (0.800000011920928955078125f * depthShift);
    int2 param_6 = slab;
    int param_7 = 0;
    float param_8 = groundZ;
    if (z > (floorAt(param_6, param_7, param_8) + 0.0199999995529651641845703125f))
    {
        return 0.0f;
    }
    int2 param_9 = post;
    int param_10 = 0;
    float param_11 = groundZ;
    float base = floorAt(param_9, param_10, param_11);
    float height = z - base;
    float coverage = smoothstep(-0.0599999986588954925537109375f, 0.0199999995529651641845703125f, height) * (1.0f - smoothstep(1.019999980926513671875f, 1.17999994754791259765625f, height));
    float soft = 1.0f - (dist / 0.2599999904632568359375f);
    return (coverage * ((0.36000001430511474609375f * exp((-dist) / 0.054999999701976776123046875f)) + ((0.23999999463558197021484375f * soft) * soft))) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.2599999904632568359375f, dist));
}

float sampleHullSlice(float2 op, float key, int yOffset, int2 sliceMax, float pad)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    float2 f = clamp(p - float2(i0), 0.0f.xx, 1.0f.xx);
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
    float _5282;
    if (f00 == 0)
    {
        _5282 = 0.0f;
    }
    else
    {
        _5282 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _5282;
    float _5314;
    if (f10 == 0)
    {
        _5314 = 0.0f;
    }
    else
    {
        _5314 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _5314;
    float _5346;
    if (f01 == 0)
    {
        _5346 = 0.0f;
    }
    else
    {
        _5346 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _5346;
    float _5378;
    if (f11 == 0)
    {
        _5378 = 0.0f;
    }
    else
    {
        _5378 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _5378;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _6136 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _6146;
    if (!_6136)
    {
        _6146 = op0.x >= float(oSize.x);
    }
    else
    {
        _6146 = _6136;
    }
    bool _6155;
    if (!_6146)
    {
        _6155 = op0.y >= float(halfH);
    }
    else
    {
        _6155 = _6146;
    }
    if (_6155)
    {
        return 0.0f;
    }
    float key0 = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    float2 param = op0;
    float param_1 = key0;
    int param_2 = 0;
    int2 param_3 = sliceMax;
    float param_4 = pad;
    float in0 = sampleHullSlice(param, param_1, param_2, param_3, param_4);
    if (in0 <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - q.y, q.x, q.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _6222 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6232;
    if (!_6222)
    {
        _6232 = op1.x >= float(oSize.x);
    }
    else
    {
        _6232 = _6222;
    }
    bool _6241;
    if (!_6232)
    {
        _6241 = op1.y >= float(halfH);
    }
    else
    {
        _6241 = _6232;
    }
    if (_6241)
    {
        return 0.0f;
    }
    float key1 = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    float2 param_5 = op1;
    float param_6 = key1;
    int param_7 = halfH;
    int2 param_8 = sliceMax;
    float param_9 = pad;
    float in1 = sampleHullSlice(param_5, param_6, param_7, param_8, param_9);
    return min(in0, in1);
}

float voxelWallAO(float3 here, float2 horizN, float floorZ, int2 vSize, int vHalfH, float vTopMarginHalf, int2 vSliceMax, float2 lotSz)
{
    float2 tang = float2(-horizN.y, horizN.x);
    float2 faceAt = (here.xy + ambient_frame.w.xx) + (horizN * 0.2199999988079071044921875f);
    int2 faceCell = int2(floor(faceAt));
    int2 param = faceCell;
    float param_1 = here.z;
    float param_2 = here.z;
    float param_3 = 0.1500000059604644775390625f;
    int wallRow = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = faceCell;
    int param_5 = wallRow;
    float2 param_6 = frac(faceAt);
    int faceRoom = effectiveRoomAt(param_4, param_5, param_6);
    float ceilLim = (floorZ + 2.9500000476837158203125f) - 0.14000000059604644775390625f;
    float floorLim = floorZ + 0.119999997317790985107421875f;
    float sum = 0.0f;
    float wSum = 0.0f;
    float _13964;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _13888[i];
        float qz = here.z + o.z;
        if (((i >= 4) && (i <= 5)) && (qz > ceilLim))
        {
            continue;
        }
        if ((i >= 6) && (qz < floorLim))
        {
            continue;
        }
        float3 q = float3((here.xy + (horizN * o.x)) + (tang * o.y), qz);
        float2 qAt = q.xy + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        int2 param_7 = qCell;
        int param_8 = wallRow;
        float2 param_9 = frac(qAt);
        float sameRoom = float(effectiveRoomAt(param_7, param_8, param_9) == faceRoom);
        if (sameRoom > 0.5f)
        {
            float3 param_10 = q;
            int2 param_11 = vSize;
            int param_12 = vHalfH;
            float param_13 = vTopMarginHalf;
            int2 param_14 = vSliceMax;
            float2 param_15 = lotSz;
            float param_16 = 0.75f;
            _13964 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _13964 = 0.0f;
        }
        float occ = _13964;
        sum += (occ * _13985[i]);
        wSum += _13985[i];
    }
    float raw = sum / max(wSum, 9.9999997473787516355514526367188e-05f);
    return clamp((raw - 0.0350000001490116119384765625f) * 1.32000005245208740234375f, 0.0f, 1.0f);
}

float simWallProximityAO(float3 here, float2 horizN)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float3 probe = float3(here.xy + (horizN * 0.2199999988079071044921875f), here.z);
    float3 param = probe;
    float2 sc = sceneOf(param);
    float2 wp = ambient_shadowView.xy + (sc * ambient_shadowView.z);
    bool _14049 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _14059;
    if (!_14049)
    {
        _14059 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _14059 = _14049;
    }
    bool _14069;
    if (!_14059)
    {
        _14069 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _14069 = _14059;
    }
    bool _14079;
    if (!_14069)
    {
        _14079 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _14079 = _14069;
    }
    if (_14079)
    {
        return 0.0f;
    }
    uint _14086_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _14086_dummy_parameter)));
    bool _14091 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _14101;
    if (!_14091)
    {
        float2 _14098 = wSize - 6.0f.xx;
        _14101 = any(bool2(wp.x >= _14098.x, wp.y >= _14098.y));
    }
    else
    {
        _14101 = _14091;
    }
    if (_14101)
    {
        return 0.0f;
    }
    float2 param_1 = wp;
    float2 param_2 = wSize;
    if (!coversCaster(param_1, param_2))
    {
        return 0.0f;
    }
    int2 ic = int2(floor(wp));
    float dMin = worldDepthMap.Load(int3(ic, 0)).x;
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(-5, 0), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(5, 0), 0)).x);
    if (dMin >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float2 tang = float2(-horizN.y, horizN.x);
    float3 param_3 = float3(here.xy + (horizN * 0.14000000059604644775390625f), here.z);
    float param_4 = 0.14000000059604644775390625f;
    float o0 = dynamicSimOccAt(param_3, param_4);
    float3 param_5 = float3((here.xy + (horizN * 0.25f)) + (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_6 = 0.1500000059604644775390625f;
    float o1 = dynamicSimOccAt(param_5, param_6);
    float3 param_7 = float3((here.xy + (horizN * 0.25f)) - (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_8 = 0.1500000059604644775390625f;
    float o2 = dynamicSimOccAt(param_7, param_8);
    float3 param_9 = float3(here.xy + (horizN * 0.37999999523162841796875f), here.z - 0.0599999986588954925537109375f);
    float param_10 = 0.1599999964237213134765625f;
    float o3 = dynamicSimOccAt(param_9, param_10);
    return clamp((((0.37999999523162841796875f * o0) + (0.23999999463558197021484375f * o1)) + (0.23999999463558197021484375f * o2)) + (0.14000000059604644775390625f * o3), 0.0f, 1.0f);
}

float spriteWallProximityAO(float3 here, int row, float storySpriteZ)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    int2 param = cell;
    int param_1 = 3;
    int param_2 = row;
    int wEdges = maskCatAt(param, param_1, param_2);
    if (storySpriteZ > 0.319999992847442626953125f)
    {
        int upMask = (((wEdges & 64) != 0) ? 3 : 0) | (((wEdges & 128) != 0) ? 60 : 0);
        wEdges &= upMask;
    }
    wEdges &= 63;
    if (wEdges == 0)
    {
        return 0.0f;
    }
    float occ = 0.0f;
    float _12503;
    float _12511;
    float _12520;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _12503 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _12511 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _12520 = u.y;
                }
                else
                {
                    _12520 = 1.0f - u.y;
                }
                _12511 = _12520;
            }
            _12503 = _12511;
        }
        float dist = _12503;
        if (dist >= 0.439999997615814208984375f)
        {
            continue;
        }
        float t = 1.0f - (dist / 0.439999997615814208984375f);
        occ += ((0.519999980926513671875f * t) * t);
    }
    if ((wEdges & 16) != 0)
    {
        float dist_1 = abs(u.x - u.y) * 0.707106769084930419921875f;
        if (dist_1 < 0.439999997615814208984375f)
        {
            float t_1 = 1.0f - (dist_1 / 0.439999997615814208984375f);
            occ += ((0.4600000083446502685546875f * t_1) * t_1);
        }
    }
    if ((wEdges & 32) != 0)
    {
        float dist_2 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
        if (dist_2 < 0.439999997615814208984375f)
        {
            float t_2 = 1.0f - (dist_2 / 0.439999997615814208984375f);
            occ += ((0.4600000083446502685546875f * t_2) * t_2);
        }
    }
    return clamp(occ, 0.0f, 1.0499999523162841796875f);
}

float3 groundLampNormal(float2 pixel, float3 fallback)
{
    float scale = max(ambient_view.z, 0.25f);
    float radius = max(2.0f, round(12.0f * scale));
    float2 h = float2(radius, 0.0f);
    float2 param = pixel - h;
    float l = groundAt(param);
    float2 param_1 = pixel + h;
    float r = groundAt(param_1);
    float2 param_2 = pixel - h.yx;
    float u = groundAt(param_2);
    float2 param_3 = pixel + h.yx;
    float d = groundAt(param_3);
    if (min(min(l, r), min(u, d)) < (-10000.0f))
    {
        return fallback;
    }
    return normalize(float3(l - r, u - d, (2.0f * radius) / scale));
}

uint2 lampsAt(float2 pixel)
{
    int2 tile = clamp(int2(pixel * (32.0f.xx / ambient_extent.xy)), int2(0, 0), int2(31, 31));
    return ambient_lampAxes[tile.x].xy & ambient_lampAxes[tile.y].zw;
}

int nextLamp(inout uint2 lamps)
{
    int word = (lamps.x != 0u) ? 0 : 1;
    int index = int(firstbitlow(lamps[word])) + (word * 32);
    if (word == 0)
    {
        lamps.x &= (lamps.x - 1u);
    }
    else
    {
        lamps.y &= (lamps.y - 1u);
    }
    return index;
}

bool inCellPart(int part, float2 localU)
{
    if (part == 0)
    {
        return true;
    }
    float2 _7360;
    if (part == 1)
    {
        _7360 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _7366;
        if (part == 2)
        {
            _7366 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _7372 = (part == 3).xx;
            _7366 = float2(_7372.x ? (-1.0f).xx.x : 1.0f.xx.x, _7372.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _7360 = _7366;
    }
    float2 toward = _7360;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _7393 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_7393.x ? here.x : lampLot.x, _7393.y ? here.y : lampLot.y, _7393.z ? here.z : lampLot.z);
    bool3 _7403 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_7403.x ? lampLot.x : here.x, _7403.y ? lampLot.y : here.y, _7403.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _7417 = depth < 0.0599999986588954925537109375f;
    bool _7426;
    if (!_7417)
    {
        _7426 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _7426 = _7417;
    }
    if (_7426)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _7456;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _7456 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _7456 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _7456) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _7483 = (slab.z & 8) == 0;
    bool _7499;
    if (!_7483)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _7499 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _7499 = _7483;
    }
    bool _7514;
    if (!_7499)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _7514 = !inCellPart(param_5, param_6);
    }
    else
    {
        _7514 = _7499;
    }
    if (_7514)
    {
        return 1.0f;
    }
    return 1.0f - smoothstep(0.0599999986588954925537109375f, 0.14000000059604644775390625f, depth);
}

float lampFloorVis(float3 here, float3 lampLot, float onFlatFloor)
{
    int2 param = int2(floor(here.xy + ambient_frame.w.xx));
    int param_1 = 0;
    float param_2 = -10000.0f;
    float hereFloor = floorAt(param, param_1, param_2);
    int2 param_3 = int2(floor(lampLot.xy + ambient_frame.w.xx));
    int param_4 = 0;
    float param_5 = -10000.0f;
    float lampFloor = floorAt(param_3, param_4, param_5);
    float3 param_6 = here;
    float3 param_7 = lampLot;
    float param_8 = (here.z < lampLot.z) ? lampFloor : hereFloor;
    float foundationVis = lampFoundationVis(param_6, param_7, param_8);
    if (foundationVis <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    int stories = indoorStories();
    if (stories <= 1)
    {
        return foundationVis;
    }
    float zMin = min(here.z, lampLot.z);
    float base0 = max(hereFloor, lampFloor);
    if (base0 < (-1000.0f))
    {
        base0 = zMin;
    }
    float zMax = max(here.z, lampLot.z);
    float dz = here.z - lampLot.z;
    int sMin = max(1, int(floor(((zMin - base0) - 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    int sMax = min((stories - 1), int(ceil(((zMax - base0) + 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    float _7685;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _7644 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _7651;
        if (_7644)
        {
            _7651 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7651 = _7644;
        }
        bool between = _7651;
        bool _7654 = onFlatFloor > 0.5f;
        bool _7663;
        if (_7654)
        {
            _7663 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _7663 = _7654;
        }
        bool _7672;
        if (_7663)
        {
            _7672 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7672 = _7663;
        }
        bool underReceiverFloor = _7672;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _7685 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _7685 = 1.0f;
        }
        float t = _7685;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _7732 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _7739;
        if (_7732)
        {
            _7739 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7739 = _7732;
        }
        bool slabBetween = _7739;
        bool _7742 = onFlatFloor > 0.5f;
        bool _7750;
        if (_7742)
        {
            _7750 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _7750 = _7742;
        }
        bool _7759;
        if (_7750)
        {
            _7759 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7759 = _7750;
        }
        bool slabUnderFloor = _7759;
        bool _7762 = slabBetween || slabUnderFloor;
        bool _7768;
        if (_7762)
        {
            _7768 = slab.y != 0;
        }
        else
        {
            _7768 = _7762;
        }
        bool _7781;
        if (_7768)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _7781 = inCellPart(param_14, param_15);
        }
        else
        {
            _7781 = _7768;
        }
        if (_7781)
        {
            return 0.0f;
        }
    }
    return foundationVis;
}

bool clearSegment(int4 ground, float2 delta)
{
    int4 param = ground;
    return (max(abs(delta.x), abs(delta.y)) + 1.0099999904632568359375f) < float(structureDistance(param));
}

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _1784 = ground.y == 0;
    bool _1792;
    if (!_1784)
    {
        _1792 = (ground.w & 2) == 0;
    }
    else
    {
        _1792 = _1784;
    }
    if (_1792)
    {
        return 0;
    }
    int4 _1798;
    if (row == 0)
    {
        _1798 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _1798 = indoorCell(param, param_1);
    }
    int4 param_2 = _1798;
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
}

float wallFloorAt(int2 cell, int2 to, int row, float base0)
{
    if (row == 0)
    {
        return base0;
    }
    int2 param = cell;
    int param_1 = 1;
    int param_2 = row;
    int2 param_3 = to;
    int param_4 = 1;
    int param_5 = row;
    int code = max(maskCatAt(param, param_1, param_2), maskCatAt(param_3, param_4, param_5));
    int param_6 = code;
    int param_7 = row;
    float param_8 = base0 + (float(row) * 2.9500000476837158203125f);
    return floorHeight(param_6, param_7, param_8);
}

float lampWallVis(float3 here, float3 lampLot, float onFlatFloor, float2 horizN)
{
    float2 start = (here.xy + ambient_frame.w.xx) + (horizN * (0.14000000059604644775390625f * (1.0f - onFlatFloor)));
    float2 end = lampLot.xy + ambient_frame.w.xx;
    float2 deltaXY = end - start;
    float distXY = length(deltaXY);
    if (distXY < 0.07999999821186065673828125f)
    {
        return 1.0f;
    }
    uint _7825_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _7825_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int2 param_1 = maskTexSize;
    int param_2 = maskBandH;
    int stories = indoorStories(param_1, param_2);
    float2 direction = deltaXY / distXY.xx;
    float rise = (lampLot.z - here.z) / distXY;
    float topGuard = lerp(0.0f, 0.119999997317790985107421875f, onFlatFloor);
    int2 cell = int2(floor(start));
    int2 stepDir = int2(sign(direction));
    float2 safeDir = direction + (float2(bool2(direction.x == 0.0f.xx.x, direction.y == 0.0f.xx.y)) * 9.9999997473787516355514526367188e-06f);
    float2 stepDelta = abs(1.0f.xx / safeDir);
    float2 next = ((float2(cell) + max(float2(stepDir), 0.0f.xx)) - start) / safeDir;
    float maxT = distXY - 0.0500000007450580596923828125f;
    float vis = 1.0f;
    float tPrev = 0.0f;
    int2 param_3 = cell;
    int param_4 = 0;
    int param_5 = maskTexSize.x;
    int param_6 = maskBandH;
    int4 cellData = indoorData(param_3, param_4, param_5, param_6);
    int4 param_7 = cellData;
    float2 param_8 = deltaXY;
    if (clearSegment(param_7, param_8))
    {
        return 1.0f;
    }
    float _7979;
    int _8035;
    float _8056;
    float _8079;
    float _8155;
    int2 _8227;
    float2 _8305;
    for (int i = 0; i < 28; i++)
    {
        bool _7919 = cell.x < 0;
        bool _7925;
        if (_7919)
        {
            _7925 = stepDir.x <= 0;
        }
        else
        {
            _7925 = _7919;
        }
        bool _7940;
        if (!_7925)
        {
            bool _7933 = cell.x >= maskTexSize.x;
            bool _7939;
            if (_7933)
            {
                _7939 = stepDir.x >= 0;
            }
            else
            {
                _7939 = _7933;
            }
            _7940 = _7939;
        }
        else
        {
            _7940 = _7925;
        }
        bool _7953;
        if (!_7940)
        {
            bool _7946 = cell.y < 0;
            bool _7952;
            if (_7946)
            {
                _7952 = stepDir.y <= 0;
            }
            else
            {
                _7952 = _7946;
            }
            _7953 = _7952;
        }
        else
        {
            _7953 = _7940;
        }
        bool _7967;
        if (!_7953)
        {
            bool _7960 = cell.y >= maskBandH;
            bool _7966;
            if (_7960)
            {
                _7966 = stepDir.y >= 0;
            }
            else
            {
                _7966 = _7960;
            }
            _7967 = _7966;
        }
        else
        {
            _7967 = _7953;
        }
        if (_7967)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _7979 = next.x;
        }
        else
        {
            _7979 = next.y;
        }
        float t = _7979;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _8035 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _8035 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _8035 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _8056 = direction.x - direction.y;
                }
                else
                {
                    _8056 = direction.x + direction.y;
                }
                float denom = _8056;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _8079 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _8079 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _8079;
                    bool _8119 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _8126;
                    if (_8119)
                    {
                        _8126 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _8126 = _8119;
                    }
                    if (_8126)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _8142 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _8149;
                        if (_8142)
                        {
                            _8149 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _8149 = _8142;
                        }
                        if (_8149)
                        {
                            if (rowCell == 0)
                            {
                                _8155 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _8155 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _8155;
                            if (min(here.z, lampLot.z) < ((floorH + 2.9500000476837158203125f) - topGuard))
                            {
                                float relH = (here.z + (tDiag * rise)) - floorH;
                                float pen = 0.0500000007450580596923828125f + (0.02999999932944774627685546875f * tDiag);
                                float wallV = smoothstep(-0.039999999105930328369140625f, 0.039999999105930328369140625f, relH) * (1.0f - smoothstep(2.9500000476837158203125f - pen, 2.9500000476837158203125f + pen, relH));
                                vis = min(vis, 1.0f - wallV);
                                if (vis <= 0.00999999977648258209228515625f)
                                {
                                    return 0.0f;
                                }
                            }
                        }
                    }
                }
            }
        }
        if (t > maxT)
        {
            break;
        }
        if (alongX)
        {
            _8227 = int2(stepDir.x, 0);
        }
        else
        {
            _8227 = int2(0, stepDir.y);
        }
        int2 to = cell + _8227;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _8253 = t > 0.02999999932944774627685546875f;
        bool _8263;
        if (_8253)
        {
            _8263 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _8263 = _8253;
        }
        bool _8270;
        if (_8263)
        {
            _8270 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _8270 = _8263;
        }
        if (_8270)
        {
            float zCross = here.z + (t * rise);
            int param_19 = cellCode0;
            int param_20 = toCode0;
            float base0 = wallBase(param_19, param_20);
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _8305 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _8305 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _8305;
            int2 param_21 = cell;
            int4 param_22 = cellData;
            int param_23 = row;
            float2 param_24 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            int roomA = rayRoom(param_21, param_22, param_23, param_24);
            int2 param_25 = to;
            int4 param_26 = toData;
            int param_27 = row;
            float2 param_28 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int roomB = rayRoom(param_25, param_26, param_27, param_28);
            bool _8352 = roomA != roomB;
            bool _8360;
            if (_8352)
            {
                _8360 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _8360 = _8352;
            }
            if (_8360)
            {
                int2 param_29 = cell;
                int2 param_30 = to;
                int param_31 = row;
                float param_32 = base0;
                float floorH_1 = wallFloorAt(param_29, param_30, param_31, param_32);
                if (min(here.z, lampLot.z) < ((floorH_1 + 2.9500000476837158203125f) - topGuard))
                {
                    float relH_1 = zCross - floorH_1;
                    float pen_1 = 0.0500000007450580596923828125f + (0.02999999932944774627685546875f * t);
                    float wallV_1 = smoothstep(-0.039999999105930328369140625f, 0.039999999105930328369140625f, relH_1) * (1.0f - smoothstep(2.9500000476837158203125f - pen_1, 2.9500000476837158203125f + pen_1, relH_1));
                    vis = min(vis, 1.0f - wallV_1);
                    if (vis <= 0.00999999977648258209228515625f)
                    {
                        return 0.0f;
                    }
                }
            }
        }
        cell = to;
        cellData = toData;
        tPrev = t;
        if (alongX)
        {
            next.x += stepDelta.x;
        }
        else
        {
            next.y += stepDelta.y;
        }
    }
    return vis;
}

int lampSampleMode(float3 q, float3 lampLot, bool isFire)
{
    float xy = length(q.xy - lampLot.xy);
    if (isFire)
    {
        return int(xy >= 0.449999988079071044921875f);
    }
    if (xy >= 0.4199999868869781494140625f)
    {
        return 1;
    }
    return (q.z > (lampLot.z - 0.5f)) ? 0 : 2;
}

int2 voxelCell(float2 xy, int size)
{
    return clamp(int2(floor(xy * 8.0f)), int2(0, 0), (size - 1).xx);
}

int4 voxelColumn(int2 cell, inout int2 cachedCell, inout int4 cachedBounds)
{
    if (any(bool2(cell.x != cachedCell.x, cell.y != cachedCell.y)))
    {
        cachedBounds = int4((contactMap.Load(int3(cell, 0)) * 255.0f) + 0.5f.xxxx);
        cachedCell = cell;
    }
    return cachedBounds;
}

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int size, float2 lotSz, inout int2 cachedCell, inout int4 cachedBounds)
{
    bool _5472 = xy.x < (-0.449999988079071044921875f);
    bool _5479;
    if (!_5472)
    {
        _5479 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _5479 = _5472;
    }
    bool _5489;
    if (!_5479)
    {
        _5489 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _5489 = _5479;
    }
    bool _5499;
    if (!_5489)
    {
        _5499 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _5499 = _5489;
    }
    if (_5499)
    {
        return false;
    }
    float2 param = xy;
    int param_1 = size;
    int2 cell = voxelCell(param, param_1);
    int2 delta = abs(cell - cachedCell);
    bool _5516 = cachedBounds.x == 0;
    bool _5527;
    if (_5516)
    {
        _5527 = max(delta.x, delta.y) < cachedBounds.y;
    }
    else
    {
        _5527 = _5516;
    }
    if (_5527)
    {
        return false;
    }
    int2 param_2 = cell;
    int2 param_3 = cachedCell;
    int4 param_4 = cachedBounds;
    int4 _5538 = voxelColumn(param_2, param_3, param_4);
    cachedCell = param_3;
    cachedBounds = param_4;
    int4 bounds = _5538;
    bool _5543 = bounds.x == 0;
    bool _5557;
    if (!_5543)
    {
        _5557 = qMinZ > ((float(bounds.x - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5557 = _5543;
    }
    if (_5557)
    {
        return false;
    }
    bool _5563 = bounds.y > 0;
    bool _5575;
    if (_5563)
    {
        _5575 = qMaxZ < ((float(bounds.y - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _5575 = _5563;
    }
    if (_5575)
    {
        return false;
    }
    bool _5581 = bounds.z == 0;
    bool _5593;
    if (!_5581)
    {
        _5593 = qMinZ > ((float(bounds.z - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5593 = _5581;
    }
    if (_5593)
    {
        bool _5598 = bounds.w == 0;
        bool _5610;
        if (!_5598)
        {
            _5610 = qMaxZ < ((float(bounds.w - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5610 = _5598;
        }
        if (_5610)
        {
            return false;
        }
    }
    return true;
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
    bool _5679 = maxR < 0.5f;
    bool _5690;
    if (!_5679)
    {
        _5690 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _5690 = _5679;
    }
    if (_5690)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _5700 = (kMin - pad) < (-15.0f);
    bool _5720;
    if (!_5700)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _5720 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _5720 = _5700;
    }
    if (_5720)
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
    bool _5928 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _5938;
    if (!_5928)
    {
        _5938 = op0.x >= float(oSize.x);
    }
    else
    {
        _5938 = _5928;
    }
    bool _5947;
    if (!_5938)
    {
        _5947 = op0.y >= float(halfH);
    }
    else
    {
        _5947 = _5938;
    }
    if (_5947)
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
    bool _6035 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6045;
    if (!_6035)
    {
        _6045 = op1.x >= float(oSize.x);
    }
    else
    {
        _6045 = _6035;
    }
    bool _6054;
    if (!_6045)
    {
        _6054 = op1.y >= float(halfH);
    }
    else
    {
        _6054 = _6045;
    }
    if (_6054)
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

void stepHullCone4(float3 qMid, float3 dQ, float3 coneU, float3 coneV, float rTiles, float pad, float kTop, float distFade, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize, inout float4 laneLit)
{
    float marginPx = (rTiles * 24.0f) + 3.0f;
    float2 op0Mid = float2(((qMid.x - qMid.y) + lotSz.x) * 16.0f, (((qMid.x + qMid.y) * 8.0f) - (qMid.z * 20.0f)) + topMarginHalf);
    float2 _7116 = (-marginPx).xx;
    bool _7118 = any(bool2(op0Mid.x < _7116.x, op0Mid.y < _7116.y));
    bool _7130;
    if (!_7118)
    {
        _7130 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _7130 = _7118;
    }
    bool _7141;
    if (!_7130)
    {
        _7141 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _7141 = _7130;
    }
    if (_7141)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _7182 = (-marginPx).xx;
    bool _7184 = any(bool2(op1Mid.x < _7182.x, op1Mid.y < _7182.y));
    bool _7196;
    if (!_7184)
    {
        _7196 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _7196 = _7184;
    }
    bool _7207;
    if (!_7196)
    {
        _7207 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _7207 = _7196;
    }
    if (_7207)
    {
        return;
    }
    float3 halfStepQ = dQ * 0.5f;
    if (rTiles <= 0.048000000417232513427734375f)
    {
        if (max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w)) > 0.006000000052154064178466796875f)
        {
            float3 param = qMid;
            float3 param_1 = halfStepQ;
            float param_2 = pad;
            float param_3 = kTop;
            int2 param_4 = oSize;
            int param_5 = halfH;
            float param_6 = topMarginHalf;
            int2 param_7 = sliceMax;
            float2 param_8 = lotSz;
            float2 param_9 = invVSize;
            float occC = evalHullInterval3D(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7, param_8, param_9) * distFade;
            laneLit = min(laneLit, (1.0f - occC).xxxx);
        }
        return;
    }
    float3 uScaled = coneU * rTiles;
    float3 vScaled = coneV * rTiles;
    float3 offA = (uScaled * 0.560000002384185791015625f) + (vScaled * 0.23999999463558197021484375f);
    float3 offB = ((-uScaled) * 0.23999999463558197021484375f) + (vScaled * 0.560000002384185791015625f);
    float3 _7295[4] = { -offA, -offB, offB, offA };
    float3 offsets[4] = _7295;
    for (int i = 0; i < 4; i++)
    {
        if (laneLit[i] <= 0.006000000052154064178466796875f)
        {
            continue;
        }
        float3 param_10 = qMid + offsets[i];
        float3 param_11 = halfStepQ;
        float param_12 = pad;
        float param_13 = kTop;
        int2 param_14 = oSize;
        int param_15 = halfH;
        float param_16 = topMarginHalf;
        int2 param_17 = sliceMax;
        float2 param_18 = lotSz;
        float2 param_19 = invVSize;
        float occ = evalHullInterval3D(param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19) * distFade;
        float4 _7344 = min(laneLit, (1.0f - occ).xxxx);
        int4 _7347 = i.xxxx;
        bool4 _7348 = bool4(int4(0, 1, 2, 3).x == _7347.x, int4(0, 1, 2, 3).y == _7347.y, int4(0, 1, 2, 3).z == _7347.z, int4(0, 1, 2, 3).w == _7347.w);
        laneLit = float4(_7348.x ? _7344.x : laneLit.x, _7348.y ? _7344.y : laneLit.y, _7348.z ? _7344.z : laneLit.z, _7348.w ? _7344.w : laneLit.w);
    }
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _6747 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6757;
    if (!_6747)
    {
        float2 _6754 = wSize - 0.5f.xx;
        _6757 = any(bool2(wp.x >= _6754.x, wp.y >= _6754.y));
    }
    else
    {
        _6757 = _6747;
    }
    if (_6757)
    {
        return 0.0f;
    }
    float2 uv = wp / wSize;
    float4 wFront = worldDepthMap.GatherRed(_worldDepthMap_sampler, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float4 wBack = worldBackDepthMap.GatherRed(_worldBackDepthMap_sampler, uv);
    float4 valid = step(wFront, 0.99989998340606689453125f.xxxx) * step(9.9999997473787516355514526367188e-05f.xxxx, wBack);
    float4 fKey = (0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx;
    float4 bKey = (0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx;
    float4 inSim = (valid * smoothstep((-pad).xxxx, 0.0500000007450580596923828125f.xxxx, fKey - kMin.xxxx)) * smoothstep((-pad).xxxx, 0.0500000007450580596923828125f.xxxx, kMax.xxxx - bKey);
    float2 f = frac(wp - 0.5f.xx);
    return lerp(lerp(inSim.w, inSim.z, f.x), lerp(inSim.x, inSim.y, f.x), f.y);
}

void stepSimCone2(float3 qMid, float3 dQ, float pad, float rPx, float2 sunPerp, float distFade, float2 wSize, inout float2 simLaneLit)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return;
    }
    float2 sceneMid = float2(32.0f * (qMid.x - qMid.y), (16.0f * (qMid.x + qMid.y)) - (40.0f * qMid.z)) + ambient_frame.xy;
    float2 wpMid = ambient_shadowView.xy + (sceneMid * ambient_shadowView.z);
    float rBound = (0.5f * rPx) + 2.0f;
    bool _6899 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _6910;
    if (!_6899)
    {
        _6910 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _6910 = _6899;
    }
    bool _6921;
    if (!_6910)
    {
        _6921 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _6921 = _6910;
    }
    bool _6932;
    if (!_6921)
    {
        _6932 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _6932 = _6921;
    }
    if (_6932)
    {
        return;
    }
    bool _6940 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _6950;
    if (!_6940)
    {
        float2 _6947 = wSize + 3.0f.xx;
        _6950 = any(bool2(wpMid.x >= _6947.x, wpMid.y >= _6947.y));
    }
    else
    {
        _6950 = _6940;
    }
    if (_6950)
    {
        return;
    }
    float2 param = wpMid;
    float2 param_1 = wSize;
    if (!coversCaster(param, param_1))
    {
        return;
    }
    float kMid = (qMid.x + qMid.y) + (0.800000011920928955078125f * qMid.z);
    float dkHalf = 0.5f * abs((dQ.x + dQ.y) + (0.800000011920928955078125f * dQ.z));
    float kMin = kMid - dkHalf;
    float kMax = kMid + dkHalf;
    if (rPx <= 1.25f)
    {
        if (max(simLaneLit.x, simLaneLit.y) > 0.006000000052154064178466796875f)
        {
            float2 param_2 = wpMid;
            float2 param_3 = wSize;
            float param_4 = kMin;
            float param_5 = kMax;
            float param_6 = pad;
            float occ = dynamicSimOccInterval(param_2, param_3, param_4, param_5, param_6) * distFade;
            simLaneLit = min(simLaneLit, (1.0f - occ).xx);
        }
        return;
    }
    float2 off = sunPerp * (0.449999988079071044921875f * rPx);
    if (simLaneLit.x > 0.006000000052154064178466796875f)
    {
        float2 param_7 = wpMid - off;
        float2 param_8 = wSize;
        float param_9 = kMin;
        float param_10 = kMax;
        float param_11 = pad;
        float occ0 = dynamicSimOccInterval(param_7, param_8, param_9, param_10, param_11) * distFade;
        simLaneLit.x = min(simLaneLit.x, 1.0f - occ0);
    }
    if (simLaneLit.y > 0.006000000052154064178466796875f)
    {
        float2 param_12 = wpMid + off;
        float2 param_13 = wSize;
        float param_14 = kMin;
        float param_15 = kMax;
        float param_16 = pad;
        float occ1 = dynamicSimOccInterval(param_12, param_13, param_14, param_15, param_16) * distFade;
        simLaneLit.y = min(simLaneLit.y, 1.0f - occ1);
    }
}

float2 hiddenAtWorld(float2 wp, float key, float2 wSize, float shellDepth, float frontSoft)
{
    bool _4343 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _4353;
    if (!_4343)
    {
        float2 _4350 = wSize - 1.0f.xx;
        _4353 = any(bool2(wp.x >= _4350.x, wp.y >= _4350.y));
    }
    else
    {
        _4353 = _4343;
    }
    if (_4353)
    {
        return 0.0f.xx;
    }
    float2 uv = wp / wSize;
    float4 wFront = worldDepthMap.GatherRed(_worldDepthMap_sampler, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f.xx;
    }
    float2 f = frac(wp - 0.5f.xx);
    float backSoft = max(0.12999999523162841796875f, 0.4799999892711639404296875f * shellDepth);
    float4 vFront = step(wFront, 0.99989998340606689453125f.xxxx);
    float4 bFront = ((0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx;
    float4 vis = (vFront * smoothstep((0.37999999523162841796875f * shellDepth).xxxx, (0.819999992847442626953125f * shellDepth).xxxx, bFront)) * (1.0f.xxxx - smoothstep(1.85000002384185791015625f.xxxx, 2.75f.xxxx, bFront));
    float4 shlF = (vFront * clamp((bFront + (0.550000011920928955078125f * frontSoft).xxxx) / frontSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx)) * clamp((shellDepth.xxxx - bFront) / backSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx);
    float4 shl = shlF;
    if (min(min(shlF.x, shlF.y), min(shlF.z, shlF.w)) < 0.9900000095367431640625f)
    {
        float4 wBack = worldBackDepthMap.GatherRed(_worldBackDepthMap_sampler, uv);
        float4 vBack = step(9.9999997473787516355514526367188e-05f.xxxx, wBack) * step(wBack, 0.99989998340606689453125f.xxxx);
        float4 bBack = ((0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx;
        float4 shlB = (vBack * clamp((bBack + (0.550000011920928955078125f * frontSoft).xxxx) / frontSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx)) * clamp((shellDepth.xxxx - bBack) / backSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx);
        shl = max(shlF, shlB);
    }
    return float2(lerp(lerp(vis.w, vis.z, f.x), lerp(vis.x, vis.y, f.x), f.y), lerp(lerp(shl.w, shl.z, f.x), lerp(shl.x, shl.y, f.x), f.y));
}

float2 hiddenAtSoft(float3 q, float spreadPx, float2 rayPerp, float2 rayDirPx, float keyPerPx, float shellDepth, float frontSoft, float2 diskJitter)
{
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
    float key = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    if (ambient_shadowView.w > 0.5f)
    {
        uint _4597_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _4597_dummy_parameter)));
        float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
        float w1 = smoothstep(0.25f, 1.0f, spreadPx);
        float r = spreadPx * w1;
        float2 off = (rayPerp * (diskJitter.x * r)) + (rayDirPx * ((diskJitter.y * 0.7799999713897705078125f) * r));
        float kOff = keyPerPx * ((diskJitter.y * 0.7799999713897705078125f) * r);
        float2 param = wp + off;
        float param_1 = key + kOff;
        float2 param_2 = wSize;
        float param_3 = shellDepth;
        float param_4 = frontSoft;
        return hiddenAtWorld(param, param_1, param_2, param_3, param_4);
    }
    float2 pixel = floor(ambient_view.xy + (scene * ambient_view.z)) + 0.5f.xx;
    bool _4668 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _4677;
    if (!_4668)
    {
        _4677 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _4677 = _4668;
    }
    bool _4686;
    if (!_4677)
    {
        _4686 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _4686 = _4677;
    }
    if (_4686)
    {
        return float2(1.0f, 0.0f);
    }
    float depth = depthMap.Load(int3(int2(pixel), 0)).x;
    if (depth < 1.0f)
    {
        float behind = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) - key;
        float backSoft = max(0.14000000059604644775390625f, 0.4799999892711639404296875f * shellDepth);
        return float2(clamp((behind + 0.0599999986588954925537109375f) / 0.180000007152557373046875f, 0.0f, 1.0f), clamp((behind + (0.550000011920928955078125f * frontSoft)) / frontSoft, 0.0f, 1.0f) * clamp((shellDepth - behind) / backSoft, 0.0f, 1.0f));
    }
    float ground = groundMap.Load(int3(int2(pixel), 0)).x;
    if (ground >= 1.0f)
    {
        return 0.0f.xx;
    }
    float2 param_5 = scene;
    float param_6 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
    bool param_7 = true;
    float2 param_8 = ambient_frame.xy;
    float3 lot = lotPoint(param_5, param_6, param_7, param_8);
    return float2(clamp(((((lot.x + lot.y) + (0.800000011920928955078125f * lot.z)) - key) + 0.4000000059604644775390625f) / 0.300000011920928955078125f, 0.0f, 1.0f), 0.0f);
}

float lampMarch(float3 here, float3 snowOffset, float3 lampLot, float onFlatFloor, float isVertical, float nUp, float2 horizN, bool isFire, float onSim)
{
    float3 origin = here + float3(horizN * (0.1599999964237213134765625f * isVertical), 0.0f);
    float3 toReceiver = origin - lampLot;
    float dist3D = length(toReceiver);
    float horizTop = smoothstep(0.75f, 0.920000016689300537109375f, nUp) * step(origin.z + 0.20000000298023223876953125f, lampLot.z);
    float receiverClear = lerp(lerp(0.4799999892711639404296875f, 0.14000000059604644775390625f, max(isVertical, horizTop)), 0.07999999821186065673828125f, onFlatFloor);
    receiverClear = lerp(receiverClear, 0.579999983310699462890625f, onSim);
    float rStart = isFire ? 0.519999980926513671875f : 0.4600000083446502685546875f;
    float rEnd = dist3D - receiverClear;
    if (rEnd <= (rStart + 0.02999999932944774627685546875f))
    {
        return 1.0f;
    }
    float3 outDir = toReceiver / dist3D.xxx;
    float3 simRay = (toReceiver - snowOffset) / dist3D.xxx;
    uint _8537_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8537_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _8547_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8547_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _8561_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8561_dummy_parameter)));
    int _8565;
    if (hasVoxels)
    {
        int2 param = vSize;
        _8565 = voxelAoRows(param);
    }
    else
    {
        _8565 = 1;
    }
    int vAoRows = _8565;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    uint _8584_dummy_parameter;
    int columnSize = int2(spvTextureSize(contactMap, uint(0), _8584_dummy_parameter)).x;
    bool hasColBounds = hasVoxels && (columnSize > 1);
    int2 cachedColumn = int2(-1, -1);
    int4 cachedBounds = int4(0, 0, 0, 0);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _8635;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8635 = rayProj / projLen.xx;
    }
    else
    {
        _8635 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _8635;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _8701;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8701 = outDir.xy / horizLen.xx;
    }
    else
    {
        _8701 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _8701;
    float2 _8714;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8714 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _8714 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _8714;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _8742 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_8742.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _8742.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _8742.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _8759 = ambient_shadowView.w > 0.5f;
    bool _8767;
    if (_8759)
    {
        _8767 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _8767 = _8759;
    }
    if (_8767)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _8815 = segMax.x >= ambient_dynShadowBounds.x;
        bool _8823;
        if (_8815)
        {
            _8823 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _8823 = _8815;
        }
        bool _8831;
        if (_8823)
        {
            _8831 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _8831 = _8823;
        }
        bool _8839;
        if (_8831)
        {
            _8839 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _8839 = _8831;
        }
        hasSimInLampRay = _8839;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _8964;
    float _9068;
    float _9366;
    float _9568;
    for (int i = 0; i < 32; i++)
    {
        if (r >= rEnd)
        {
            break;
        }
        float dr = drBase + (farAccel * float(i));
        float rNext = min(r + dr, rEnd);
        float stepLen = rNext - r;
        if (stepLen <= 9.9999997473787516355514526367188e-05f)
        {
            break;
        }
        if (hasColBounds && (!hasSimInLampRay))
        {
            float3 qStart = lampLot + (outDir * r);
            float3 param_3 = qStart;
            float3 param_4 = lampLot;
            bool param_5 = isFire;
            bool _8908 = lampSampleMode(param_3, param_4, param_5) == 1;
            bool _8914;
            if (_8908)
            {
                _8914 = qStart.x >= 0.0f;
            }
            else
            {
                _8914 = _8908;
            }
            bool _8920;
            if (_8914)
            {
                _8920 = qStart.y >= 0.0f;
            }
            else
            {
                _8920 = _8914;
            }
            bool _8928;
            if (_8920)
            {
                _8928 = qStart.x < lotSz.x;
            }
            else
            {
                _8928 = _8920;
            }
            bool _8936;
            if (_8928)
            {
                _8936 = qStart.y < lotSz.y;
            }
            else
            {
                _8936 = _8928;
            }
            if (_8936)
            {
                float2 param_6 = qStart.xy;
                int param_7 = columnSize;
                int2 param_8 = voxelCell(param_6, param_7);
                int2 param_9 = cachedColumn;
                int4 param_10 = cachedBounds;
                int4 _8951 = voxelColumn(param_8, param_9, param_10);
                cachedColumn = param_9;
                cachedBounds = param_10;
                int4 column = _8951;
                if (column.x == 0)
                {
                    int dCheb = column.y;
                    if (dCheb >= 2)
                    {
                        _8964 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _8964 = rNext;
                    }
                    r = _8964;
                    continue;
                }
            }
        }
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float3 param_11 = q;
        float3 param_12 = lampLot;
        bool param_13 = isFire;
        int sampleMode = lampSampleMode(param_11, param_12, param_13);
        if (sampleMode != 0)
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _9018 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _9027;
            if (_9018)
            {
                float2 _9024 = gridSize - 1.0f.xx;
                _9027 = all(bool2(texel.x <= _9024.x, texel.y <= _9024.y));
            }
            else
            {
                _9027 = _9018;
            }
            if (_9027)
            {
                float dToReceiver = max(rEnd - rMid, 0.0f);
                float coneFrac = clamp(dToReceiver / max(dist3D, 0.3499999940395355224609375f), 0.0f, 1.0f);
                float spreadPx = clamp(0.319999992847442626953125f + (lightRadiusScenePx * coneFrac), 0.319999992847442626953125f, 4.400000095367431640625f) * wScale;
                float sourceFade = smoothstep(0.0f, 0.180000007152557373046875f, rMid - rStart);
                if (!isFire)
                {
                    float radial = length(q.xy - lampLot.xy);
                    if (sampleMode == 1)
                    {
                        _9068 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _9068 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _9068;
                }
                float receiverFade = smoothstep(0.0f, max(0.1599999964237213134765625f, stepLen * 1.5f), rEnd - rMid);
                float fade = sourceFade * receiverFade;
                if (hasVoxels)
                {
                    float3 dQ = outDir * stepLen;
                    float halfDz = 0.5f * abs(dQ.z);
                    float rTiles = clamp(0.0170000009238719940185546875f + ((isFire ? 0.17499999701976776123046875f : 0.125f) * coneFrac), 0.0170000009238719940185546875f, 0.194999992847442626953125f);
                    float pad = 0.2199999988079071044921875f + (1.0499999523162841796875f * rTiles);
                    float kTop = 0.0599999986588954925537109375f + (0.37999999523162841796875f * rTiles);
                    if (sampleMode == 1)
                    {
                        bool _9135 = !hasColBounds;
                        bool _9163;
                        if (!_9135)
                        {
                            float2 param_14 = q.xy;
                            float param_15 = q.z - halfDz;
                            float param_16 = q.z + halfDz;
                            int param_17 = columnSize;
                            float2 param_18 = lotSz;
                            int2 param_19 = cachedColumn;
                            int4 param_20 = cachedBounds;
                            bool _9160 = voxelColumnOverlap(param_14, param_15, param_16, param_17, param_18, param_19, param_20);
                            cachedColumn = param_19;
                            cachedBounds = param_20;
                            _9163 = _9160;
                        }
                        else
                        {
                            _9163 = _9135;
                        }
                        if (_9163)
                        {
                            float3 param_21 = q;
                            float3 param_22 = dQ;
                            float3 param_23 = coneU;
                            float3 param_24 = coneV;
                            float param_25 = rTiles;
                            float param_26 = pad;
                            float param_27 = kTop;
                            float param_28 = fade;
                            int2 param_29 = vSize;
                            int param_30 = vHalfH;
                            float param_31 = vTopMarginHalf;
                            int2 param_32 = vSliceMax;
                            float2 param_33 = lotSz;
                            float2 param_34 = invVSize;
                            float4 param_35 = laneLit;
                            stepHullCone4(param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31, param_32, param_33, param_34, param_35);
                            laneLit = param_35;
                        }
                    }
                    else
                    {
                        float3 qA = float3(lampLot.xy + (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        float3 qB = float3(lampLot.xy - (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        bool _9222 = !hasColBounds;
                        bool _9277;
                        if (!_9222)
                        {
                            float2 param_36 = qA.xy;
                            float param_37 = q.z - halfDz;
                            float param_38 = q.z + halfDz;
                            int param_39 = columnSize;
                            float2 param_40 = lotSz;
                            int2 param_41 = cachedColumn;
                            int4 param_42 = cachedBounds;
                            bool _9247 = voxelColumnOverlap(param_36, param_37, param_38, param_39, param_40, param_41, param_42);
                            cachedColumn = param_41;
                            cachedBounds = param_42;
                            bool _9276;
                            if (_9247)
                            {
                                float2 param_43 = qB.xy;
                                float param_44 = q.z - halfDz;
                                float param_45 = q.z + halfDz;
                                int param_46 = columnSize;
                                float2 param_47 = lotSz;
                                int2 param_48 = cachedColumn;
                                int4 param_49 = cachedBounds;
                                bool _9273 = voxelColumnOverlap(param_43, param_44, param_45, param_46, param_47, param_48, param_49);
                                cachedColumn = param_48;
                                cachedBounds = param_49;
                                _9276 = _9273;
                            }
                            else
                            {
                                _9276 = _9247;
                            }
                            _9277 = _9276;
                        }
                        else
                        {
                            _9277 = _9222;
                        }
                        if (_9277)
                        {
                            float4 litA = laneLit;
                            float4 litB = laneLit;
                            float3 param_50 = qA;
                            float3 param_51 = dQ;
                            float3 param_52 = coneU;
                            float3 param_53 = coneV;
                            float param_54 = rTiles;
                            float param_55 = pad;
                            float param_56 = kTop;
                            float param_57 = fade;
                            int2 param_58 = vSize;
                            int param_59 = vHalfH;
                            float param_60 = vTopMarginHalf;
                            int2 param_61 = vSliceMax;
                            float2 param_62 = lotSz;
                            float2 param_63 = invVSize;
                            float4 param_64 = litA;
                            stepHullCone4(param_50, param_51, param_52, param_53, param_54, param_55, param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63, param_64);
                            litA = param_64;
                            if (any(bool4(litA.x < laneLit.x, litA.y < laneLit.y, litA.z < laneLit.z, litA.w < laneLit.w)))
                            {
                                float3 param_65 = qB;
                                float3 param_66 = dQ;
                                float3 param_67 = coneU;
                                float3 param_68 = coneV;
                                float param_69 = rTiles;
                                float param_70 = pad;
                                float param_71 = kTop;
                                float param_72 = fade;
                                int2 param_73 = vSize;
                                int param_74 = vHalfH;
                                float param_75 = vTopMarginHalf;
                                int2 param_76 = vSliceMax;
                                float2 param_77 = lotSz;
                                float2 param_78 = invVSize;
                                float4 param_79 = litB;
                                stepHullCone4(param_65, param_66, param_67, param_68, param_69, param_70, param_71, param_72, param_73, param_74, param_75, param_76, param_77, param_78, param_79);
                                litB = param_79;
                                laneLit = max(litA, litB);
                            }
                        }
                    }
                    if (hasSimInLampRay && (sampleMode == 1))
                    {
                        if (onSim > 0.5f)
                        {
                            _9366 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _9366 = 1.0f;
                        }
                        float simLampGuard = _9366;
                        if (simLampGuard > 0.00999999977648258209228515625f)
                        {
                            float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                            float3 param_80 = lampLot + (simRay * rMid);
                            float3 param_81 = simRay * stepLen;
                            float param_82 = 0.180000007152557373046875f;
                            float param_83 = rSimPx;
                            float2 param_84 = rayPerp;
                            float param_85 = (((onFlatFloor > 0.5f) && (onSim < 0.5f)) ? sourceFade : fade) * simLampGuard;
                            float2 param_86 = wSize;
                            float2 param_87 = simLaneLit;
                            stepSimCone2(param_80, param_81, param_82, param_83, param_84, param_85, param_86, param_87);
                            simLaneLit = param_87;
                        }
                    }
                    float maxLane = max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w));
                    float maxSim = max(simLaneLit.x, simLaneLit.y);
                    if (min(maxLane, maxSim) <= 0.008000000379979610443115234375f)
                    {
                        return 0.0f;
                    }
                }
                else
                {
                    bool _9449 = sampleMode == 1;
                    bool _9457;
                    if (_9449)
                    {
                        _9457 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _9457 = _9449;
                    }
                    if (_9457)
                    {
                        float penZ = 0.07999999821186065673828125f + (0.10999999940395355224609375f * dToReceiver);
                        float4 tops = (0.5f.xxxx - heightMap.GatherRed(_heightMap_sampler, texel / gridSize)) * 128.0f;
                        float4 blocked = clamp(((tops - q.z.xxxx) - 0.0500000007450580596923828125f.xxxx) / penZ.xxxx, 0.0f.xxxx, 1.0f.xxxx);
                        float2 f = frac(texel - 0.5f.xx);
                        float rawColumn = lerp(lerp(blocked.w, blocked.z, f.x), lerp(blocked.x, blocked.y, f.x), f.y);
                        float coreColumn = 0.0f;
                        if (rawColumn > 0.550000011920928955078125f)
                        {
                            float topL = (0.5f - heightMap.Load(int3(clamp(int2(floor(texel + perpTexel)), int2(0, 0), hMax), 0)).x) * 128.0f;
                            float topR = (0.5f - heightMap.Load(int3(clamp(int2(floor(texel - perpTexel)), int2(0, 0), hMax), 0)).x) * 128.0f;
                            float sideBlocked = min(clamp(((topL - q.z) - 0.0500000007450580596923828125f) / penZ, 0.0f, 1.0f), clamp(((topR - q.z) - 0.0500000007450580596923828125f) / penZ, 0.0f, 1.0f));
                            float eroded = min(rawColumn, sideBlocked);
                            if (eroded > 0.64999997615814208984375f)
                            {
                                _9568 = solidRun + stepLen;
                            }
                            else
                            {
                                _9568 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _9568;
                            coreColumn = smoothstep(0.579999983310699462890625f, 0.920000016689300537109375f, eroded) * smoothstep(0.14000000059604644775390625f, 0.2800000011920928955078125f, solidRun);
                        }
                        else
                        {
                            solidRun = max(0.0f, solidRun - (2.0f * stepLen));
                        }
                        float stepKey = keyRate * stepLen;
                        float canopyLift = smoothstep(1.5f, 3.0f, max(0.0f, q.z - origin.z));
                        float frontSoft = 0.14000000059604644775390625f + (0.054999999701976776123046875f * dToReceiver);
                        float shellDepth = (max(0.180000007152557373046875f, (stepKey * 1.60000002384185791015625f) + 0.119999997317790985107421875f) + (0.1599999964237213134765625f * coreColumn)) + (0.20000000298023223876953125f * canopyLift);
                        float3 param_88 = q;
                        float param_89 = spreadPx;
                        float2 param_90 = rayPerp;
                        float2 param_91 = rayDirPx;
                        float param_92 = keyPerPx;
                        float param_93 = shellDepth;
                        float param_94 = frontSoft;
                        float2 param_95 = diskJitter;
                        float2 seen = hiddenAtSoft(param_88, param_89, param_90, param_91, param_92, param_93, param_94, param_95);
                        float shell = seen.y * (0.939999997615814208984375f / (1.0f + (0.039999999105930328369140625f * dToReceiver)));
                        float occ = max(coreColumn * seen.x, shell);
                        lit = min(lit, 1.0f - (occ * fade));
                        if (lit <= 0.00999999977648258209228515625f)
                        {
                            return 0.0f;
                        }
                    }
                }
            }
        }
        r = rNext;
    }
    if (hasVoxels)
    {
        float hullVis = dot(laneLit, 0.25f.xxxx);
        float simVis = 0.5f * (simLaneLit.x + simLaneLit.y);
        return min(hullVis, simVis);
    }
    return lit;
}

void dayPalette(float p, inout float3 sunCol, inout float3 shadeCol, inout float3 winCol)
{
    float t1 = smoothstep(0.07999999821186065673828125f, 0.2599999904632568359375f, p);
    float t2 = smoothstep(0.2800000011920928955078125f, 0.4799999892711639404296875f, p);
    float t3 = smoothstep(0.540000021457672119140625f, 0.7599999904632568359375f, p);
    float t4 = smoothstep(0.7599999904632568359375f, 0.930000007152557373046875f, p);
    sunCol = lerp(float3(1.2599999904632568359375f, 0.930000007152557373046875f, 0.7400000095367431640625f), float3(0.939999997615814208984375f, 1.0099999904632568359375f, 1.08000004291534423828125f), t1.xxx);
    sunCol = lerp(sunCol, float3(1.019999980926513671875f, 1.0099999904632568359375f, 0.959999978542327880859375f), t2.xxx);
    sunCol = lerp(sunCol, float3(1.13999998569488525390625f, 1.0f, 0.810000002384185791015625f), t3.xxx);
    sunCol = lerp(sunCol, float3(1.2999999523162841796875f, 0.88999998569488525390625f, 0.560000002384185791015625f), t4.xxx);
    shadeCol = lerp(float3(0.75f, 0.85000002384185791015625f, 1.25f), float3(0.800000011920928955078125f, 0.939999997615814208984375f, 1.2200000286102294921875f), t1.xxx);
    shadeCol = lerp(shadeCol, float3(0.839999973773956298828125f, 0.939999997615814208984375f, 1.17999994754791259765625f), t2.xxx);
    shadeCol = lerp(shadeCol, float3(0.790000021457672119140625f, 0.88999998569488525390625f, 1.21000003814697265625f), t3.xxx);
    shadeCol = lerp(shadeCol, float3(0.7200000286102294921875f, 0.800000011920928955078125f, 1.2599999904632568359375f), t4.xxx);
    winCol = lerp(float3(1.17999994754791259765625f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(0.959999978542327880859375f, 0.9900000095367431640625f, 1.03999996185302734375f), t1.xxx);
    winCol = lerp(winCol, float3(1.019999980926513671875f, 0.9700000286102294921875f, 0.87999999523162841796875f), t2.xxx);
    winCol = lerp(winCol, float3(1.10000002384185791015625f, 0.87999999523162841796875f, 0.60000002384185791015625f), t3.xxx);
    winCol = lerp(winCol, float3(1.2000000476837158203125f, 0.699999988079071044921875f, 0.36000001430511474609375f), t4.xxx);
}

float3 snowLampLight(float3 light, float coverage)
{
    float peak = max(light.x, max(light.y, light.z));
    if ((peak <= 0.2199999988079071044921875f) || (coverage <= 0.001000000047497451305389404296875f))
    {
        return light;
    }
    float excess = peak - 0.2199999988079071044921875f;
    float compressed = 0.2199999988079071044921875f + (excess / (1.0f + (2.7999999523162841796875f * excess)));
    return light * lerp(1.0f, compressed / peak, smoothstep(0.001000000047497451305389404296875f, 0.3499999940395355224609375f, coverage));
}

float3 multiBounceAO(float ao, float3 alb)
{
    float3 a = (alb * 2.040400028228759765625f) - 0.3323999941349029541015625f.xxx;
    float3 b = (alb * (-4.79510021209716796875f)) + 0.6417000293731689453125f.xxx;
    float3 c = (alb * 2.755199909210205078125f) + 0.69029998779296875f.xxx;
    return max(ao.xxx, ((((a * ao) + b) * ao) + c) * ao);
}

float3 sampleStoryBounce(float2 lotXY, int levelRow, int stories, float2 camLotSz, int2 bSize)
{
    if (((bSize.x <= 1) || (levelRow < 0)) || (levelRow >= stories))
    {
        return 0.0f.xxx;
    }
    int cols = min(stories, 4);
    int rows = max(1, ((stories + 3) / 4));
    float sliceW = float(bSize.x) / float(cols);
    float sliceH = float(bSize.y) / float(rows);
    int colIdx = levelRow & 3;
    int rowIdx = levelRow >> 2;
    float2 localPx = clamp((lotXY / camLotSz) * float2(sliceW, sliceH), 0.5f.xx, float2(sliceW - 0.5f, sliceH - 0.5f));
    float2 uv = (float2(float(colIdx) * sliceW, float(rowIdx) * sliceH) + localPx) / float2(bSize);
    float4 tap = bounceMap.SampleLevel(_bounceMap_sampler, uv, 0.0f);
    float3 _14312;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _14312 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _14312 = 0.0f.xxx;
    }
    return _14312;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _14329_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _14329_dummy_parameter));
    bool _14332 = bSize.x <= 1;
    bool _14340;
    if (!_14332)
    {
        _14340 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _14340 = _14332;
    }
    if (_14340)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _14353;
    if ((orient & 1) == 0)
    {
        _14353 = ambient_drift.zw;
    }
    else
    {
        _14353 = ambient_drift.wz;
    }
    float2 camLotSz = max(_14353, 1.0f.xx);
    bool2 _14370 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_14370.x ? horizN.x : 0.707106769084930419921875f.xx.x, _14370.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
    float frontPush = lerp(0.300000011920928955078125f, 0.0f, max(onFlatFloor, onDynamicSim));
    float2 probeXY = here.xy + (surfFwd * frontPush);
    float2 atHere = probeXY + ambient_frame.w.xx;
    int2 cellHere = int2(floor(atHere));
    int2 param = cellHere;
    int param_1 = 0;
    int4 data = indoorCell(param, param_1);
    int param_2 = data.y;
    int param_3 = 0;
    float param_4 = here.z;
    float base = floorHeight(param_2, param_3, param_4);
    int levelRow = clamp(int(floor(((here.z - base) + 0.180000007152557373046875f) / 2.9500000476837158203125f)), 0, storiesCount - 1);
    int4 param_5 = data;
    bool clearFloor = structureDistance(param_5) >= 3;
    if (levelRow > 0)
    {
        int2 param_6 = cellHere;
        int param_7 = levelRow;
        data = indoorCell(param_6, param_7);
    }
    int4 param_8 = data;
    float2 param_9 = atHere - float2(cellHere);
    int roomHere = cellRoom(param_8, param_9);
    float2 tang = float2(-surfFwd.y, surfFwd.x);
    float2 off0;
    float2 off1;
    float2 off2;
    float2 off3;
    float2 off4;
    float w0;
    float4 w14;
    if (((onFlatFloor < 0.5f) && (onDynamicSim < 0.5f)) && (isVertical > 0.3499999940395355224609375f))
    {
        off0 = surfFwd * 0.3499999940395355224609375f;
        off1 = (surfFwd * 0.920000016689300537109375f) + (tang * 0.519999980926513671875f);
        off2 = (surfFwd * 0.920000016689300537109375f) - (tang * 0.519999980926513671875f);
        off3 = (surfFwd * 1.62000000476837158203125f) + (tang * 0.819999992847442626953125f);
        off4 = (surfFwd * 1.62000000476837158203125f) - (tang * 0.819999992847442626953125f);
        w0 = 0.2800000011920928955078125f;
        w14 = float4(0.2199999988079071044921875f, 0.2199999988079071044921875f, 0.14000000059604644775390625f, 0.14000000059604644775390625f);
    }
    else
    {
        if (onFlatFloor > 0.5f)
        {
            off0 = 0.0f.xx;
            off1 = float2(0.85000002384185791015625f, 0.3499999940395355224609375f);
            off2 = float2(-0.85000002384185791015625f, -0.3499999940395355224609375f);
            off3 = float2(-0.3499999940395355224609375f, 0.85000002384185791015625f);
            off4 = float2(0.3499999940395355224609375f, -0.85000002384185791015625f);
            w0 = 0.23999999463558197021484375f;
            w14 = 0.189999997615814208984375f.xxxx;
        }
        else
        {
            off0 = surfFwd * 0.2800000011920928955078125f;
            off1 = (surfFwd * 0.87999999523162841796875f) + (tang * 0.4799999892711639404296875f);
            off2 = (surfFwd * 0.87999999523162841796875f) - (tang * 0.4799999892711639404296875f);
            off3 = ((-surfFwd) * 0.550000011920928955078125f) + (tang * 0.550000011920928955078125f);
            off4 = ((-surfFwd) * 0.550000011920928955078125f) - (tang * 0.550000011920928955078125f);
            w0 = 0.300000011920928955078125f;
            w14 = float4(0.2199999988079071044921875f, 0.2199999988079071044921875f, 0.12999999523162841796875f, 0.12999999523162841796875f);
        }
    }
    float3 acc = 0.0f.xxx;
    float wSum = 0.0f;
    float2 _14547;
    float2 _14554;
    float2 _14561;
    float _14578;
    float _14585;
    float _14593;
    float _14601;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _14547 = off0;
        }
        else
        {
            if (k == 1)
            {
                _14554 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _14561 = off2;
                }
                else
                {
                    bool2 _14570 = (k == 3).xx;
                    _14561 = float2(_14570.x ? off3.x : off4.x, _14570.y ? off3.y : off4.y);
                }
                _14554 = _14561;
            }
            _14547 = _14554;
        }
        float2 offK = _14547;
        if (k == 0)
        {
            _14578 = w0;
        }
        else
        {
            if (k == 1)
            {
                _14585 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _14593 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _14601 = w14.z;
                    }
                    else
                    {
                        _14601 = w14.w;
                    }
                    _14593 = _14601;
                }
                _14585 = _14593;
            }
            _14578 = _14585;
        }
        float wK = _14578;
        float2 qXY = probeXY + offK;
        bool _14619 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _14627;
        if (!_14619)
        {
            _14627 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _14627 = _14619;
        }
        if (_14627)
        {
            continue;
        }
        float2 qAt = qXY + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        bool _14642 = !clearFloor;
        bool _14657;
        if (_14642)
        {
            int2 param_10 = qCell;
            int param_11 = levelRow;
            float2 param_12 = qAt - float2(qCell);
            _14657 = effectiveRoomAt(param_10, param_11, param_12) != roomHere;
        }
        else
        {
            _14657 = _14642;
        }
        if (_14657)
        {
            continue;
        }
        float2 param_13 = qXY;
        int param_14 = levelRow;
        int param_15 = storiesCount;
        float2 param_16 = camLotSz;
        int2 param_17 = bSize;
        float3 b = sampleStoryBounce(param_13, param_14, param_15, param_16, param_17);
        acc += (b * wK);
        wSum += wK;
    }
    float3 _14685;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _14685 = acc / wSum.xxx;
    }
    else
    {
        _14685 = 0.0f.xxx;
    }
    return _14685;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2698;
    if (orientation == 1)
    {
        _2698 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _2712;
        if (orientation == 2)
        {
            _2712 = size - camera;
        }
        else
        {
            float2 _2721;
            if (orientation == 3)
            {
                _2721 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _2721 = camera;
            }
            _2712 = _2721;
        }
        _2698 = _2712;
    }
    return _2698;
}

bool pavedGround(float2 here)
{
    float2 param = here;
    float2 lot = lotSource(param);
    bool _10193 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _10205;
    if (!_10193)
    {
        float2 _10202 = ambient_drift.zw - 1.0f.xx;
        _10205 = any(bool2(lot.x >= _10202.x, lot.y >= _10202.y));
    }
    else
    {
        _10205 = _10193;
    }
    if (_10205)
    {
        float margin = ambient_drift.y;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _10225 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _10236;
        if (!_10225)
        {
            uint _10233_dummy_parameter;
            int2 _10233 = int2(spvTextureSize(seasonalSurface, uint(0), _10233_dummy_parameter));
            _10236 = any(bool2(at.x >= _10233.x, at.y >= _10233.y));
        }
        else
        {
            _10236 = _10225;
        }
        if (_10236)
        {
            return false;
        }
        int bits = int((seasonalSurface.Load(int3(at, 0)).x * 255.0f) + 0.5f);
        bool paved = (bits & 80) != 0;
        bool waterOrSidewalk = (bits & 160) != 0;
        return paved && (!waterOrSidewalk);
    }
    float2 at_1 = here + ambient_frame.w.xx;
    int2 param_1 = int2(floor(at_1));
    int param_2 = 2;
    int param_3 = 0;
    int floorBits = maskCatAt(param_1, param_2, param_3);
    bool _10281 = (floorBits & 176) == 16;
    bool _10291;
    if (_10281)
    {
        int param_4 = floorBits & 7;
        float2 param_5 = frac(at_1);
        _10291 = inCellPart(param_4, param_5);
    }
    else
    {
        _10291 = _10281;
    }
    return _10291;
}

float2 windowSource(float3 glass, int room, int row)
{
    float2 power = 0.0f.xx;
    float2 _9793;
    for (int i = 0; i < 64; i++)
    {
        if (i >= int(ambient_lamp.x))
        {
            break;
        }
        float4 lamp = ambient_lamps[i];
        float2 param = lamp.xy;
        float param_1 = lamp.z;
        bool param_2 = false;
        float2 param_3 = ambient_frame.xy;
        float3 pos = lotPoint(param, param_1, param_2, param_3);
        float2 at = pos.xy + ambient_frame.w.xx;
        int2 cell = int2(floor(at));
        float _distance = length(pos.xy - glass.xy);
        bool _9742 = _distance >= 7.0f;
        bool _9756;
        if (!_9742)
        {
            int2 param_4 = cell;
            int param_5 = row;
            float2 param_6 = frac(at);
            _9756 = effectiveRoomAt(param_4, param_5, param_6) != room;
        }
        else
        {
            _9756 = _9742;
        }
        if (_9756)
        {
            continue;
        }
        int2 param_7 = cell;
        int param_8 = row;
        float param_9 = glass.z - 1.5f;
        float z = pos.z - floorAt(param_7, param_8, param_9);
        if ((z < (-0.0500000007450580596923828125f)) || (z >= 2.9500000476837158203125f))
        {
            continue;
        }
        float hit = abs(lamp.w) * (1.0f - smoothstep(0.5f, 7.0f, _distance));
        if (lamp.w < 0.0f)
        {
            _9793 = float2(0.0f, hit);
        }
        else
        {
            _9793 = float2(hit, 0.0f);
        }
        power += _9793;
    }
    float total = power.x + power.y;
    return float2(1.0f - exp((-2.599999904632568359375f) * total), power.y / max(total, 9.9999997473787516355514526367188e-05f));
}

float windowVisibility(float3 here, float3 glass)
{
    float3 ray = glass - here;
    float span = length(ray.xy);
    if (span <= 0.3499999940395355224609375f)
    {
        return 1.0f;
    }
    float limit = 1.0f - (0.3499999940395355224609375f / span);
    float2 start = (here.xy + ambient_frame.w.xx) * ambient_frame.z;
    float2 delta = ray.xy * ambient_frame.z;
    uint _10075_dummy_parameter;
    float2 invSize = 1.0f.xx / float2(int2(spvTextureSize(heightMap, uint(0), _10075_dummy_parameter)));
    int steps = int(ceil(limit * max(abs(delta.x), abs(delta.y))));
    float blocked = 0.0f;
    for (int i = 0; i < steps; i++)
    {
        float t = (limit * (float(i) + 0.5f)) / float(steps);
        float2 texel = start + (delta * t);
        float4 tops = (0.5f.xxxx - heightMap.GatherRed(_heightMap_sampler, texel * invSize)) * 128.0f;
        float z = (here.z + (ray.z * t)) + 0.07999999821186065673828125f;
        float penumbra = 0.0599999986588954925537109375f + (0.7200000286102294921875f * t);
        float4 cover = smoothstep((z - penumbra).xxxx, (z + penumbra).xxxx, tops);
        float2 f = frac(texel - 0.5f.xx);
        float sampleCover = lerp(lerp(cover.w, cover.z, f.x), lerp(cover.x, cover.y, f.x), f.y);
        blocked = max(blocked, sampleCover);
        if (blocked > 0.99500000476837158203125f)
        {
            break;
        }
    }
    return 1.0f - blocked;
}

float2 windowGroundLight(float3 here, bool reflectGround, inout float reflection)
{
    reflection = 0.0f;
    float3 reflectedGlass = 0.0f.xxx;
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float2 param_2 = frac(at);
    if (effectiveRoomAt(param, param_1, param_2) != 0)
    {
        return 0.0f.xx;
    }
    float2 best = 0.0f.xx;
    float3 glass = 0.0f.xxx;
    float2 halfPane = 0.0f.xx;
    uint _10323_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _10323_dummy_parameter));
    int2 param_3 = size;
    int bandH = indoorBandH(param_3);
    int2 param_4 = size;
    int param_5 = bandH;
    int stories = indoorStories(param_4, param_5);
    int2 scan = clamp(cell, int2(0, 0), int2(size.x, bandH) - int2(1, 1));
    int2 param_6 = scan;
    int param_7 = stories;
    int param_8 = size.x;
    int param_9 = bandH;
    int rows = indoorData(param_6, param_7, param_8, param_9).w;
    float2 normal;
    float2 _10488;
    float2 _10494;
    int room;
    float2 _10560;
    while (rows != 0)
    {
        int y = (scan.y + firstbitlow(rows)) - 3;
        rows &= (rows - 1);
        if (abs(y - cell.y) > 3)
        {
            continue;
        }
        int2 param_10 = int2(scan.x, y);
        int param_11 = stories;
        int param_12 = size.x;
        int param_13 = bandH;
        int columns = indoorData(param_10, param_11, param_12, param_13).z;
        while (columns != 0)
        {
            int x = (scan.x + firstbitlow(columns)) - 3;
            columns &= (columns - 1);
            if (abs(x - cell.x) > 3)
            {
                continue;
            }
            int2 tile = int2(x, y);
            int2 param_14 = tile;
            int param_15 = 4;
            int param_16 = 0;
            int edges = maskCatAt(param_14, param_15, param_16) & 192;
            int2 param_17 = tile;
            int param_18 = 0;
            int param_19 = size.x;
            int param_20 = bandH;
            int4 data = indoorData(param_17, param_18, param_19, param_20);
            int code = data.x;
            for (int axis = 0; axis < 3; axis++)
            {
                float2 center = float2(tile) + 0.5f.xx;
                if (axis == 2)
                {
                    if (((code & 1) == 0) || (code < 2))
                    {
                        continue;
                    }
                    int part = data.z & 7;
                    if (part == 0)
                    {
                        continue;
                    }
                    if (part == 1)
                    {
                        _10488 = float2(-1.0f, 1.0f);
                    }
                    else
                    {
                        if (part == 2)
                        {
                            _10494 = float2(1.0f, -1.0f);
                        }
                        else
                        {
                            bool2 _10500 = (part == 3).xx;
                            _10494 = float2(_10500.x ? 1.0f.xx.x : (-1.0f).xx.x, _10500.y ? 1.0f.xx.y : (-1.0f).xx.y);
                        }
                        _10488 = _10494;
                    }
                    normal = _10488 * 0.707107007503509521484375f;
                    room = code >> 1;
                }
                else
                {
                    if ((edges & ((axis == 0) ? 64 : 128)) == 0)
                    {
                        continue;
                    }
                    bool2 _10521 = (axis == 0).xx;
                    float2 stepDir = float2(_10521.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _10521.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                    center -= (stepDir * 0.5f);
                    int4 param_21 = data;
                    float2 param_22 = 0.5f.xx - (stepDir * 0.4900000095367431640625f);
                    int a = cellRoom(param_21, param_22);
                    int2 param_23 = tile - int2(stepDir);
                    int param_24 = 0;
                    float2 param_25 = 0.5f.xx + (stepDir * 0.4900000095367431640625f);
                    int b = effectiveRoomAt(param_23, param_24, param_25);
                    if ((a == 0) == (b == 0))
                    {
                        continue;
                    }
                    if (a == 0)
                    {
                        _10560 = stepDir;
                    }
                    else
                    {
                        _10560 = -stepDir;
                    }
                    normal = _10560;
                    room = max(a, b);
                }
                float depth = dot(at - center, normal);
                float side = abs(dot(at - center, float2(-normal.y, normal.x)));
                float width = (axis == 2) ? 0.540000021457672119140625f : 0.4000000059604644775390625f;
                int2 inner = int2(floor(center - (normal * 0.25f)));
                int2 param_26 = inner;
                int param_27 = 0;
                float param_28 = ambient_contact.w + 0.0f;
                float base = floorAt(param_26, param_27, param_28);
                float mirror = 0.0f;
                float travel = 0.0f;
                if ((depth <= 0.0f) || (depth >= 3.0f))
                {
                    continue;
                }
                float weight = smoothstep(0.07999999821186065673828125f, 0.85000002384185791015625f, depth) * (1.0f - smoothstep(0.60000002384185791015625f, 3.0f, depth));
                weight *= (1.0f - smoothstep(width - 0.1599999964237213134765625f, (width + 0.119999997317790985107421875f) + (depth * 0.37999999523162841796875f), side));
                float facing = normal.x + normal.y;
                if (reflectGround && (facing > 0.5f))
                {
                    travel = depth / facing;
                    float h = (here.z + (0.800000011920928955078125f * travel)) - base;
                    float u = abs(dot((at - travel.xx) - center, float2(-normal.y, normal.x)));
                    float blur = 0.180000007152557373046875f + (0.100000001490116119384765625f * travel);
                    mirror = (((1.0f - smoothstep(width - blur, width + blur, u)) * smoothstep(0.430000007152557373046875f, 0.9700000286102294921875f, h)) * (1.0f - smoothstep(1.87000000476837158203125f, 2.4300000667572021484375f, h))) * (1.0f - smoothstep(2.400000095367431640625f, 3.0f, depth));
                }
                bool _10708 = weight <= best.x;
                bool _10714;
                if (_10708)
                {
                    _10714 = mirror <= reflection;
                }
                else
                {
                    _10714 = _10708;
                }
                if (_10714)
                {
                    continue;
                }
                float3 candidate = float3(center - ambient_frame.w.xx, base + 1.5f);
                float3 param_29 = candidate;
                int param_30 = room;
                int param_31 = 0;
                float2 source = windowSource(param_29, param_30, param_31);
                if ((mirror * source.x) > reflection)
                {
                    reflection = mirror * source.x;
                    reflectedGlass = here + float3(-travel, -travel, 0.800000011920928955078125f * travel);
                }
                if ((weight * source.x) > best.x)
                {
                    best = float2(weight * source.x, source.y);
                    glass = candidate;
                    halfPane = float2(-normal.y, normal.x) * (0.699999988079071044921875f * width);
                }
            }
        }
    }
    if (reflection > 0.0f)
    {
        float3 param_32 = here;
        float3 param_33 = reflectedGlass;
        reflection *= windowVisibility(param_32, param_33);
    }
    if (best.x <= 0.0f)
    {
        return best;
    }
    float3 offset = float3(halfPane, 0.0f);
    float3 param_34 = here;
    float3 param_35 = glass;
    float3 param_36 = here;
    float3 param_37 = glass - offset;
    float3 param_38 = here;
    float3 param_39 = glass + offset;
    best.x *= ((0.5f * windowVisibility(param_34, param_35)) + (0.25f * (windowVisibility(param_36, param_37) + windowVisibility(param_38, param_39))));
    return best;
}

bool nearWindow(int2 at, float2 u, int row, int2 size, int bandH, int stories)
{
    int2 param = at;
    int param_1 = 4;
    int param_2 = row;
    int2 param_3 = size;
    int param_4 = bandH;
    int param_5 = stories;
    int here = maskCatFast(param, param_1, param_2, param_3, param_4, param_5);
    bool _1841 = u.x < 0.2199999988079071044921875f;
    bool _1848;
    if (_1841)
    {
        _1848 = (here & 64) != 0;
    }
    else
    {
        _1848 = _1841;
    }
    if (_1848)
    {
        return true;
    }
    bool _1855 = u.y < 0.2199999988079071044921875f;
    bool _1862;
    if (_1855)
    {
        _1862 = (here & 128) != 0;
    }
    else
    {
        _1862 = _1855;
    }
    if (_1862)
    {
        return true;
    }
    bool _1869 = u.x > 0.7799999713897705078125f;
    bool _1888;
    if (_1869)
    {
        int2 param_6 = at + int2(1, 0);
        int param_7 = 4;
        int param_8 = row;
        int2 param_9 = size;
        int param_10 = bandH;
        int param_11 = stories;
        _1888 = (maskCatFast(param_6, param_7, param_8, param_9, param_10, param_11) & 64) != 0;
    }
    else
    {
        _1888 = _1869;
    }
    if (_1888)
    {
        return true;
    }
    bool _1894 = u.y > 0.7799999713897705078125f;
    bool _1913;
    if (_1894)
    {
        int2 param_12 = at + int2(0, 1);
        int param_13 = 4;
        int param_14 = row;
        int2 param_15 = size;
        int param_16 = bandH;
        int param_17 = stories;
        _1913 = (maskCatFast(param_12, param_13, param_14, param_15, param_16, param_17) & 128) != 0;
    }
    else
    {
        _1913 = _1894;
    }
    if (_1913)
    {
        return true;
    }
    bool _1923 = abs(u.x - u.y) >= 0.2199999988079071044921875f;
    bool _1934;
    if (_1923)
    {
        _1934 = abs((u.x + u.y) - 1.0f) >= 0.2199999988079071044921875f;
    }
    else
    {
        _1934 = _1923;
    }
    if (_1934)
    {
        return false;
    }
    int2 param_18 = at;
    int param_19 = 0;
    int param_20 = row;
    int2 param_21 = size;
    int param_22 = bandH;
    int param_23 = stories;
    return (maskCatFast(param_18, param_19, param_20, param_21, param_22, param_23) & 1) != 0;
}

float paneEdge(int2 pixel, int2 limit, float depth, float reach)
{
    int2 dx = int2(max(1, int(round(reach))), 0);
    int2 dy = int2(0, max(1, int(round(1.35000002384185791015625f * reach))));
    float left = depthMap.Load(int3(max((pixel - dx), int2(0, 0)), 0)).x;
    float right = depthMap.Load(int3(min((pixel + dx), limit), 0)).x;
    float above = depthMap.Load(int3(max((pixel - dy), int2(0, 0)), 0)).x;
    float below = depthMap.Load(int3(min((pixel + dy), limit), 0)).x;
    float3 gap = smoothstep(0.000600000028498470783233642578125f.xxx, 0.00150000001303851604461669921875f.xxx, float3(max(left, right), above, below) - depth.xxx);
    return max(0.7200000286102294921875f * gap.x, max(gap.y, 0.439999997615814208984375f * gap.z));
}

float windowRim(float3 here, int2 pixel, int2 limit)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    uint _9919_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _9919_dummy_parameter));
    int2 param = cell;
    float param_1 = here.z;
    float param_2 = ambient_contact.w;
    float param_3 = 0.0f;
    int row = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = size;
    int2 param_5 = cell;
    float2 param_6 = frac(at);
    int param_7 = row;
    int2 param_8 = size;
    int param_9 = indoorBandH(param_4);
    int param_10 = indoorStories();
    if (!nearWindow(param_5, param_6, param_7, param_8, param_9, param_10))
    {
        return 0.0f;
    }
    float2 inner = at - 0.20000000298023223876953125f.xx;
    float2 outer = at + 0.20000000298023223876953125f.xx;
    int2 param_11 = int2(floor(inner));
    int param_12 = row;
    float2 param_13 = frac(inner);
    int room = effectiveRoomAt(param_11, param_12, param_13);
    bool _9971 = room == 0;
    bool _9986;
    if (!_9971)
    {
        int2 param_14 = int2(floor(outer));
        int param_15 = row;
        float2 param_16 = frac(outer);
        _9986 = effectiveRoomAt(param_14, param_15, param_16) != 0;
    }
    else
    {
        _9986 = _9971;
    }
    if (_9986)
    {
        return 0.0f;
    }
    float depth = depthMap.Load(int3(pixel, 0)).x;
    int2 param_17 = pixel;
    int2 param_18 = limit;
    float param_19 = depth;
    float param_20 = 0.699999988079071044921875f * ambient_view.z;
    int2 param_21 = pixel;
    int2 param_22 = limit;
    float param_23 = depth;
    float param_24 = 1.5f * ambient_view.z;
    float edge = (0.64999997615814208984375f * paneEdge(param_17, param_18, param_19, param_20)) + (0.3499999940395355224609375f * paneEdge(param_21, param_22, param_23, param_24));
    if (edge <= 0.0f)
    {
        return 0.0f;
    }
    float3 param_25 = here;
    int param_26 = room;
    int param_27 = row;
    return edge * windowSource(param_25, param_26, param_27).x;
}

float architecturalExposure(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2751;
    if (orientation == 1)
    {
        _2751 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2765;
        if (orientation == 2)
        {
            _2765 = size - _point.xy;
        }
        else
        {
            float2 _2775;
            if (orientation == 3)
            {
                _2775 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2775 = _point.xy;
            }
            _2765 = _2775;
        }
        _2751 = _2765;
    }
    float2 source = _2751;
    bool _2795 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2803;
    if (!_2795)
    {
        _2803 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2803 = _2795;
    }
    if (_2803)
    {
        return 1.0f;
    }
    uint _2811_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2811_dummy_parameter));
    bool _2818 = mapSize.y >= (mapSize.x * 2);
    bool _2824;
    if (_2818)
    {
        _2824 = mapSize.x > 1;
    }
    else
    {
        _2824 = _2818;
    }
    bool hasBand1 = _2824;
    int2 _2827;
    if (hasBand1)
    {
        _2827 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2827 = mapSize;
    }
    int2 baseSize = _2827;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        return 1.0f;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return 1.0f;
    }
    float base = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    int story = int(floor(((_point.z - base) + 0.100000001490116119384765625f) / 2.9500000476837158203125f));
    if (story < 0)
    {
        return 1.0f;
    }
    if (hasBand1)
    {
        if (story > 15)
        {
            return 1.0f;
        }
        int4 b1 = int4((overheadMap.Load(int3(int2(at.x, at.y + baseSize.y), 0)) * 255.0f) + 0.5f.xxxx);
        int covered16 = b1.x | (b1.y << 8);
        return ((covered16 & (1 << story)) != 0) ? 0.0f : 1.0f;
    }
    if (story > 4)
    {
        return 1.0f;
    }
    return ((data.x & (1 << story)) != 0) ? 0.0f : 1.0f;
}

bool isRainRoofPixel(float2 pixel, float3 p0, float3 here, float3 nSurf)
{
    float2 param = here.xy;
    float param_1 = here.z;
    float roofBase = terrainBaseAt(param, param_1);
    if ((here.z - roofBase) <= 3.0f)
    {
        return false;
    }
    float surfFacing = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    if (surfFacing <= 0.23999999463558197021484375f)
    {
        return false;
    }
    float3 param_2 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
    if (architecturalExposure(param_2) <= 0.5f)
    {
        return false;
    }
    float2 maxPx = ambient_extent.xy - 0.5f.xx;
    float rP = max(2.0f, 6.5f * ambient_view.z);
    float wP = max(0.800000011920928955078125f, 1.5f * ambient_view.z);
    float2 dir;
    for (int i = 0; i < 12; i++)
    {
        if (i < 8)
        {
            float a = float(i) * 0.785398185253143310546875f;
            dir = float2(cos(a), sin(a));
        }
        else
        {
            float sx = ((i == 8) || (i == 9)) ? 0.89442718029022216796875f : (-0.89442718029022216796875f);
            float sy = ((i == 8) || (i == 10)) ? 0.447213590145111083984375f : (-0.447213590145111083984375f);
            dir = float2(sx, sy);
        }
        float2 perp = float2(-dir.y, dir.x);
        float2 pML = clamp((pixel + (dir * (0.5f * rP))) + (perp * (0.5f * wP)), 0.5f.xx, maxPx);
        float2 pMR = clamp((pixel + (dir * (0.5f * rP))) - (perp * (0.5f * wP)), 0.5f.xx, maxPx);
        float2 pT = clamp(pixel + (dir * rP), 0.5f.xx, maxPx);
        float2 pL = clamp((pixel + (dir * rP)) + (perp * wP), 0.5f.xx, maxPx);
        float2 pR = clamp((pixel + (dir * rP)) - (perp * wP), 0.5f.xx, maxPx);
        bool _11050 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _11061;
        if (!_11050)
        {
            _11061 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _11061 = _11050;
        }
        if (_11061)
        {
            continue;
        }
        float2 param_3 = pML;
        float4 qML = positionAt(param_3);
        float2 param_4 = pMR;
        float4 qMR = positionAt(param_4);
        float2 param_5 = pT;
        float4 qT = positionAt(param_5);
        float2 param_6 = pL;
        float4 qL = positionAt(param_6);
        float2 param_7 = pR;
        float4 qR = positionAt(param_7);
        bool _11087 = qML.w < 0.25f;
        bool _11098;
        if (_11087)
        {
            _11098 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _11098 = _11087;
        }
        bool _11104;
        if (_11098)
        {
            _11104 = qMR.w < 0.25f;
        }
        else
        {
            _11104 = _11098;
        }
        bool _11114;
        if (_11104)
        {
            _11114 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _11114 = _11104;
        }
        bool _11120;
        if (_11114)
        {
            _11120 = qT.w < 0.25f;
        }
        else
        {
            _11120 = _11114;
        }
        bool _11131;
        if (_11120)
        {
            _11131 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _11131 = _11120;
        }
        bool _11137;
        if (_11131)
        {
            _11137 = qL.w < 0.25f;
        }
        else
        {
            _11137 = _11131;
        }
        bool _11147;
        if (_11137)
        {
            _11147 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _11147 = _11137;
        }
        bool _11153;
        if (_11147)
        {
            _11153 = qR.w < 0.25f;
        }
        else
        {
            _11153 = _11147;
        }
        bool _11163;
        if (_11153)
        {
            _11163 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _11163 = _11153;
        }
        bool _11174;
        if (_11163)
        {
            _11174 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _11174 = _11163;
        }
        if (_11174)
        {
            float3 cr = cross(qL.xyz - p0, qR.xyz - p0);
            float crLen = length(cr);
            if (crLen > 1.0f)
            {
                float3 nW = cr / crLen.xxx;
                if (nW.z < 0.0f)
                {
                    nW = -nW;
                }
                float wFacing = dot(nW, float3(0.0f, -0.866025388240814208984375f, 0.5f));
                bool _11213 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _11219;
                if (_11213)
                {
                    _11219 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _11219 = _11213;
                }
                bool _11226;
                if (_11219)
                {
                    _11226 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _11226 = _11219;
                }
                if (_11226)
                {
                    float errML = abs(dot(qML.xyz - p0, nW)) / nW.z;
                    float errMR = abs(dot(qMR.xyz - p0, nW)) / nW.z;
                    float errT = abs(dot(qT.xyz - p0, nW)) / nW.z;
                    if (((errML < 0.550000011920928955078125f) && (errMR < 0.550000011920928955078125f)) && (errT < 0.550000011920928955078125f))
                    {
                        return true;
                    }
                }
            }
        }
    }
    if (surfFacing >= 0.910000026226043701171875f)
    {
        float rF = max(6.0f, 22.0f * ambient_view.z);
        float wF = max(3.0f, 10.0f * ambient_view.z);
        for (int i_1 = 0; i_1 < 8; i_1++)
        {
            float a_1 = float(i_1) * 0.785398185253143310546875f;
            float2 dir_1 = float2(cos(a_1), sin(a_1));
            float2 perp_1 = float2(-dir_1.y, dir_1.x);
            float2 pML_1 = (pixel + (dir_1 * (0.5f * rF))) + (perp_1 * (0.5f * wF));
            float2 pMR_1 = (pixel + (dir_1 * (0.5f * rF))) - (perp_1 * (0.5f * wF));
            float2 pT_1 = pixel + (dir_1 * rF);
            float2 pL_1 = (pixel + (dir_1 * rF)) + (perp_1 * wF);
            float2 pR_1 = (pixel + (dir_1 * rF)) - (perp_1 * wF);
            bool _11367 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _11375;
            if (!_11367)
            {
                _11375 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _11375 = _11367;
            }
            bool _11382;
            if (!_11375)
            {
                _11382 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11382 = _11375;
            }
            bool _11390;
            if (!_11382)
            {
                _11390 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _11390 = _11382;
            }
            bool _11397;
            if (!_11390)
            {
                _11397 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _11397 = _11390;
            }
            bool _11405;
            if (!_11397)
            {
                _11405 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _11405 = _11397;
            }
            bool _11412;
            if (!_11405)
            {
                _11412 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _11412 = _11405;
            }
            bool _11420;
            if (!_11412)
            {
                _11420 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _11420 = _11412;
            }
            bool _11427;
            if (!_11420)
            {
                _11427 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11427 = _11420;
            }
            bool _11435;
            if (!_11427)
            {
                _11435 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _11435 = _11427;
            }
            if (_11435)
            {
                continue;
            }
            float2 param_8 = pML_1;
            float4 qML_1 = positionAt(param_8);
            float2 param_9 = pMR_1;
            float4 qMR_1 = positionAt(param_9);
            float2 param_10 = pT_1;
            float4 qT_1 = positionAt(param_10);
            float2 param_11 = pL_1;
            float4 qL_1 = positionAt(param_11);
            float2 param_12 = pR_1;
            float4 qR_1 = positionAt(param_12);
            bool _11461 = qML_1.w < 0.25f;
            bool _11472;
            if (_11461)
            {
                _11472 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11472 = _11461;
            }
            bool _11478;
            if (_11472)
            {
                _11478 = qMR_1.w < 0.25f;
            }
            else
            {
                _11478 = _11472;
            }
            bool _11488;
            if (_11478)
            {
                _11488 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11488 = _11478;
            }
            bool _11494;
            if (_11488)
            {
                _11494 = qT_1.w < 0.25f;
            }
            else
            {
                _11494 = _11488;
            }
            bool _11505;
            if (_11494)
            {
                _11505 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11505 = _11494;
            }
            bool _11511;
            if (_11505)
            {
                _11511 = qL_1.w < 0.25f;
            }
            else
            {
                _11511 = _11505;
            }
            bool _11521;
            if (_11511)
            {
                _11521 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11521 = _11511;
            }
            bool _11527;
            if (_11521)
            {
                _11527 = qR_1.w < 0.25f;
            }
            else
            {
                _11527 = _11521;
            }
            bool _11537;
            if (_11527)
            {
                _11537 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11537 = _11527;
            }
            bool _11547;
            if (_11537)
            {
                _11547 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _11547 = _11537;
            }
            if (_11547)
            {
                float3 cr_1 = cross(qL_1.xyz - p0, qR_1.xyz - p0);
                float crLen_1 = length(cr_1);
                if (crLen_1 > 1.0f)
                {
                    float3 nW_1 = cr_1 / crLen_1.xxx;
                    if (nW_1.z < 0.0f)
                    {
                        nW_1 = -nW_1;
                    }
                    float wFacing_1 = dot(nW_1, float3(0.0f, -0.866025388240814208984375f, 0.5f));
                    bool _11583 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _11589;
                    if (_11583)
                    {
                        _11589 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _11589 = _11583;
                    }
                    if (_11589)
                    {
                        float errML_1 = abs(dot(qML_1.xyz - p0, nW_1)) / nW_1.z;
                        float errMR_1 = abs(dot(qMR_1.xyz - p0, nW_1)) / nW_1.z;
                        float errT_1 = abs(dot(qT_1.xyz - p0, nW_1)) / nW_1.z;
                        if (((errML_1 < 0.800000011920928955078125f) && (errMR_1 < 0.800000011920928955078125f)) && (errT_1 < 0.800000011920928955078125f))
                        {
                            return true;
                        }
                    }
                }
            }
        }
    }
    return false;
}

float hash12(float2 q)
{
    float3 r = frac(q.xyx * 0.103100001811981201171875f);
    r += dot(r, r.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((r.x + r.y) * r.z);
}

float smoothNoise(float2 q)
{
    float2 i = floor(q);
    float2 f = frac(q);
    f = ((f * f) * f) * ((f * ((f * 6.0f) - 15.0f.xx)) + 10.0f.xx);
    float2 param = i;
    float2 param_1 = i + float2(1.0f, 0.0f);
    float2 param_2 = i + float2(0.0f, 1.0f);
    float2 param_3 = i + 1.0f.xx;
    return lerp(lerp(hash12(param), hash12(param_1), f.x), lerp(hash12(param_2), hash12(param_3), f.x), f.y);
}

float3 wetWindowLight(float2 here, float3 albedo, float reflection)
{
    float2 wave = float2(here.x - here.y, here.x + here.y);
    float2 param = wave * float2(2.400000095367431640625f, 6.0f);
    float2 param_1 = wave * float2(1.10000002384185791015625f, 2.7000000476837158203125f);
    float sheen = (0.36000001430511474609375f + (0.839999973773956298828125f * smoothNoise(param))) + (0.319999992847442626953125f * smoothNoise(param_1));
    return (float3(0.185000002384185791015625f, 0.100000001490116119384765625f, 0.04500000178813934326171875f) * (reflection * sheen)) / max(albedo, 0.07999999821186065673828125f.xxx);
}

float3 outdoorAir(float3 light, float3 albedo, float3 here, float height, float sun, float amount)
{
    float season = ambient_drift.x;
    float day = 1.0f - ambient_weather.w;
    float3 grade = 1.0f.xxx;
    float3 mist = float3(0.589999973773956298828125f, 0.680000007152557373046875f, 0.7799999713897705078125f);
    if (season >= 0.0f)
    {
        if (season < 0.5f)
        {
            grade = float3(1.0099999904632568359375f, 1.059999942779541015625f, 1.0299999713897705078125f);
            mist = float3(0.660000026226043701171875f, 0.769999980926513671875f, 0.7200000286102294921875f);
        }
        else
        {
            if (season < 1.5f)
            {
                grade = lerp(float3(0.980000019073486328125f, 1.0f, 1.059999942779541015625f), float3(1.07000005245208740234375f, 1.019999980926513671875f, 0.959999978542327880859375f), sun.xxx);
            }
            else
            {
                if (season < 2.5f)
                {
                    grade = float3(1.12000000476837158203125f, 1.0099999904632568359375f, 0.89999997615814208984375f);
                    mist = float3(0.85000002384185791015625f, 0.689999997615814208984375f, 0.5299999713897705078125f);
                }
                else
                {
                    grade = float3(0.939999997615814208984375f, 1.0f, 1.09000003337860107421875f);
                    mist = float3(0.62000000476837158203125f, 0.7400000095367431640625f, 0.89999997615814208984375f);
                }
            }
        }
    }
    float dawn = 1.0f - smoothstep(0.039999999105930328369140625f, 0.300000011920928955078125f, ambient_tone.w);
    float damp = max(ambient_weather.x, ambient_weather.y);
    float density = (((0.02500000037252902984619140625f * dawn) * day) + (0.01899999938905239105224609375f * damp)) + (0.0040000001899898052215576171875f * ambient_clouds.x);
    float3 graded = light * lerp(1.0f.xxx, grade, day.xxx);
    if (density > 9.9999997473787516355514526367188e-05f)
    {
        float2 param = here.xy;
        float2 source = lotSource(param);
        float2 param_1 = source * 0.14000000059604644775390625f;
        float veil = (density * (0.319999992847442626953125f + (0.680000007152557373046875f * smoothNoise(param_1)))) * (1.0f - smoothstep(0.0f, 3.2000000476837158203125f, height));
        mist = lerp(float3(0.064999997615814208984375f, 0.085000000894069671630859375f, 0.12999999523162841796875f), mist, day.xxx);
        graded = lerp(graded, mist / max(albedo, 0.02199999988079071044921875f.xxx), veil.xxx);
    }
    return lerp(light, graded, amount.xxx);
}

float shaftStrength()
{
    return (((((1.12000000476837158203125f * ambient_clouds.y) * smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, ambient_contact.z)) * (1.0f - smoothstep(0.25f, 0.85000002384185791015625f, ambient_clouds.x))) * (1.0f - smoothstep(0.0500000007450580596923828125f, 0.5f, ambient_weather.x))) * (1.0f - smoothstep(0.25f, 0.819999992847442626953125f, ambient_weather.w))) * smoothstep(0.3499999940395355224609375f, 0.85000002384185791015625f, ambient_view.z);
}

float2 shadowProjection()
{
    float2 slope = ambient_sunLot.xy / max(ambient_sunLot.z, 0.180000007152557373046875f).xx;
    return float2(32.0f * (slope.x - slope.y), (16.0f * (slope.x + slope.y)) - 40.0f) * (ambient_view.z / ambient_extent.w);
}

float windowShaft(float3 here, float floorZ, int row)
{
    float z = max(here.z - floorZ, 0.0f);
    float span = 2.25f - z;
    if (span < 0.07999999821186065673828125f)
    {
        return 0.0f;
    }
    float2 projection = shadowProjection();
    float2 start = gl_FragCoord.xy - (projection * z);
    uint _4893_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(sunShadowMap, uint(0), _4893_dummy_parameter)));
    float2 at = here.xy + ambient_frame.w.xx;
    int2 param = int2(floor(at));
    int param_1 = row;
    float2 param_2 = frac(at);
    int room = effectiveRoomAt(param, param_1, param_2);
    if (room == 0)
    {
        return 0.0f;
    }
    float sum = 0.0f;
    for (int i = 0; i < 12; i++)
    {
        float rise = (float(i) + 0.5f) * (span / 12.0f);
        float2 _point = at + (1.25f * rise).xx;
        int2 param_3 = int2(floor(_point));
        int param_4 = row;
        float2 param_5 = frac(_point);
        if (effectiveRoomAt(param_3, param_4, param_5) != room)
        {
            break;
        }
        float2 tap = start - (projection * rise);
        bool _4964 = any(bool2(tap.x < 0.5f.xx.x, tap.y < 0.5f.xx.y));
        bool _4974;
        if (!_4964)
        {
            float2 _4971 = size - 0.5f.xx;
            _4974 = any(bool2(tap.x > _4971.x, tap.y > _4971.y));
        }
        else
        {
            _4974 = _4964;
        }
        if (_4974)
        {
            break;
        }
        float window = sunShadowMap.SampleLevel(_sunShadowMap_sampler, tap / size, 0.0f).y;
        sum += (window * (1.0f - smoothstep(1.4500000476837158203125f, 2.25f, rise + z)));
    }
    return min(1.0f, sum * (span / 9.0f));
}

void frag_main()
{
    float _14700;
    if (ambient_extent.w > 0.5f)
    {
        _14700 = ambient_extent.w;
    }
    else
    {
        _14700 = 1.0f;
    }
    float ambScale = _14700;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _14721 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _14732;
    if (!_14721)
    {
        _14732 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _14732 = _14721;
    }
    if (_14732)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    bool _14774 = ambient_drift.y <= 0.0f;
    bool _14782;
    if (_14774)
    {
        uint _14779_dummy_parameter;
        _14782 = int2(spvTextureSize(seasonalSurface, uint(0), _14779_dummy_parameter)).x > 1;
    }
    else
    {
        _14782 = _14774;
    }
    float4 _14783;
    if (_14782)
    {
        _14783 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _14783 = 0.0f.xxxx;
    }
    float4 lift = _14783;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_3 = fullPx;
    int2 param_4 = limitPx;
    int param_5 = kind;
    bool param_6 = onSnow;
    float4 param_7 = centre;
    float _14819 = receiverDepth(param_3, param_4, param_5, param_6, param_7);
    centre = param_7;
    float closedCentreDepth = _14819;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _14839 = centre.w < 0.25f;
    bool _14848;
    if (_14839)
    {
        uint _14845_dummy_parameter;
        _14848 = int2(spvTextureSize(simMaskMap, uint(0), _14845_dummy_parameter)).x > 1;
    }
    else
    {
        _14848 = _14839;
    }
    float4 _14849;
    if (_14848)
    {
        _14849 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _14849 = 0.0f.xxxx;
    }
    float4 sim = _14849;
    float onAvatarMask = sim.x;
    float3 nSurf;
    float3 normal;
    float gradJump;
    if (onAvatarMask > 0.5f)
    {
        float3 n = (sim.yzw * 2.0f) - 1.0f.xxx;
        nSurf = normalize(((float3(0.0f, -0.866025388240814208984375f, 0.5f) * n.z) + (float3(0.0f, 0.5f, 0.866025388240814208984375f) * ((n.x + n.y) * 0.707106769084930419921875f))) + float3((n.x - n.y) * 0.707106769084930419921875f, 0.0f, 0.0f));
        normal = nSurf;
        gradJump = 0.0f;
    }
    else
    {
        if (builtKind == 1)
        {
            nSurf = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            float3 param_8 = nSurf;
            normal = wrappedNormal(param_8);
            gradJump = 0.0f;
        }
        else
        {
            bool isSprite = centre.w < 0.25f;
            float _14912;
            if (isSprite)
            {
                _14912 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _14912 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _14912;
            float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
            float2 param_9 = pixel - float2(_step, 0.0f);
            float4 leftP = positionAt(param_9);
            float2 param_10 = pixel + float2(_step, 0.0f);
            float4 rightP = positionAt(param_10);
            float2 param_11 = pixel - float2(0.0f, _step);
            float4 upP = positionAt(param_11);
            float2 param_12 = pixel + float2(0.0f, _step);
            float4 downP = positionAt(param_12);
            float3 left = leftP.xyz;
            float3 right = rightP.xyz;
            float3 up = upP.xyz;
            float3 down = downP.xyz;
            bool _14986 = leftP.w < 0.75f;
            bool _14994;
            if (_14986)
            {
                _14994 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _14994 = _14986;
            }
            bool _15005;
            if (_14994)
            {
                _15005 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _15005 = _14994;
            }
            bool lOk = _15005;
            bool _15009 = rightP.w < 0.75f;
            bool _15017;
            if (_15009)
            {
                _15017 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _15017 = _15009;
            }
            bool _15028;
            if (_15017)
            {
                _15028 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _15028 = _15017;
            }
            bool rOk = _15028;
            bool _15032 = upP.w < 0.75f;
            bool _15040;
            if (_15032)
            {
                _15040 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _15040 = _15032;
            }
            bool _15051;
            if (_15040)
            {
                _15051 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _15051 = _15040;
            }
            bool uOk = _15051;
            bool _15055 = downP.w < 0.75f;
            bool _15063;
            if (_15055)
            {
                _15063 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _15063 = _15055;
            }
            bool _15074;
            if (_15063)
            {
                _15074 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _15074 = _15063;
            }
            bool dOk = _15074;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _15110 = lOk && rOk;
            bool _15119;
            if (_15110)
            {
                _15119 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _15119 = _15110;
            }
            bool _15126;
            if (_15119)
            {
                _15126 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _15126 = _15119;
            }
            bool xSmooth = _15126;
            bool _15130 = uOk && dOk;
            bool _15139;
            if (_15130)
            {
                _15139 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _15139 = _15130;
            }
            bool _15146;
            if (_15139)
            {
                _15146 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _15146 = _15139;
            }
            bool ySmooth = _15146;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _15153;
            if (xSmooth)
            {
                _15153 = (right - left) * 0.5f;
            }
            else
            {
                float3 _15162;
                if (lOk)
                {
                    _15162 = p - left;
                }
                else
                {
                    float3 _15170;
                    if (rOk)
                    {
                        _15170 = right - p;
                    }
                    else
                    {
                        _15170 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _15162 = _15170;
                }
                _15153 = _15162;
            }
            float3 dx = _15153;
            float3 _15187;
            if (ySmooth)
            {
                _15187 = (down - up) * 0.5f;
            }
            else
            {
                float3 _15196;
                if (uOk)
                {
                    _15196 = p - up;
                }
                else
                {
                    float3 _15204;
                    if (dOk)
                    {
                        _15204 = down - p;
                    }
                    else
                    {
                        _15204 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _15196 = _15204;
                }
                _15187 = _15196;
            }
            float3 dy = _15187;
            float fineStep = max(1.0f, ambScale);
            bool _15226 = (!lOk) && (!rOk);
            bool _15233;
            if (_15226)
            {
                _15233 = _step > (fineStep + 0.5f);
            }
            else
            {
                _15233 = _15226;
            }
            if (_15233)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_13 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_13);
                float2 param_14 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_14);
                bool _15261 = lfP.w < 0.75f;
                bool _15269;
                if (_15261)
                {
                    _15269 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15269 = _15261;
                }
                bool _15280;
                if (_15269)
                {
                    _15280 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _15280 = _15269;
                }
                bool lfOk = _15280;
                bool _15284 = rfP.w < 0.75f;
                bool _15292;
                if (_15284)
                {
                    _15292 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15292 = _15284;
                }
                bool _15303;
                if (_15292)
                {
                    _15303 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _15303 = _15292;
                }
                bool rfOk = _15303;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _15313;
                    if (lfOk && rfOk)
                    {
                        _15313 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _15324;
                        if (lfOk)
                        {
                            _15324 = p - lfP.xyz;
                        }
                        else
                        {
                            _15324 = rfP.xyz - p;
                        }
                        _15313 = _15324;
                    }
                    dx = _15313;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _15345 = (!uOk) && (!dOk);
            bool _15352;
            if (_15345)
            {
                _15352 = _step > (fineStep + 0.5f);
            }
            else
            {
                _15352 = _15345;
            }
            if (_15352)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_15);
                float2 param_16 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_16);
                bool _15379 = ufP.w < 0.75f;
                bool _15387;
                if (_15379)
                {
                    _15387 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15387 = _15379;
                }
                bool _15398;
                if (_15387)
                {
                    _15398 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _15398 = _15387;
                }
                bool ufOk = _15398;
                bool _15402 = dfP.w < 0.75f;
                bool _15410;
                if (_15402)
                {
                    _15410 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15410 = _15402;
                }
                bool _15421;
                if (_15410)
                {
                    _15421 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _15421 = _15410;
                }
                bool dfOk = _15421;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _15432;
                    if (ufOk && dfOk)
                    {
                        _15432 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _15443;
                        if (ufOk)
                        {
                            _15443 = p - ufP.xyz;
                        }
                        else
                        {
                            _15443 = dfP.xyz - p;
                        }
                        _15432 = _15443;
                    }
                    dy = _15432;
                }
            }
            if (isSprite)
            {
                float step2 = _step * 2.0f;
                float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
                float2 param_17 = pixel - float2(step2, 0.0f);
                float4 l2P = positionAt(param_17);
                float2 param_18 = pixel + float2(step2, 0.0f);
                float4 r2P = positionAt(param_18);
                float2 param_19 = pixel - float2(0.0f, step2);
                float4 u2P = positionAt(param_19);
                float2 param_20 = pixel + float2(0.0f, step2);
                float4 d2P = positionAt(param_20);
                float3 l2 = l2P.xyz;
                float3 r2 = r2P.xyz;
                float3 u2 = u2P.xyz;
                float3 d2 = d2P.xyz;
                bool _15518;
                if (lOk)
                {
                    _15518 = l2P.w < 0.25f;
                }
                else
                {
                    _15518 = lOk;
                }
                bool _15529;
                if (_15518)
                {
                    _15529 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _15529 = _15518;
                }
                bool _15540;
                if (_15529)
                {
                    _15540 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _15540 = _15529;
                }
                bool _15557;
                if (_15540)
                {
                    _15557 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _15557 = _15540;
                }
                bool l2Ok = _15557;
                bool _15565;
                if (rOk)
                {
                    _15565 = r2P.w < 0.25f;
                }
                else
                {
                    _15565 = rOk;
                }
                bool _15576;
                if (_15565)
                {
                    _15576 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _15576 = _15565;
                }
                bool _15587;
                if (_15576)
                {
                    _15587 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _15587 = _15576;
                }
                bool _15604;
                if (_15587)
                {
                    _15604 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _15604 = _15587;
                }
                bool r2Ok = _15604;
                bool _15612;
                if (uOk)
                {
                    _15612 = u2P.w < 0.25f;
                }
                else
                {
                    _15612 = uOk;
                }
                bool _15623;
                if (_15612)
                {
                    _15623 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _15623 = _15612;
                }
                bool _15634;
                if (_15623)
                {
                    _15634 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _15634 = _15623;
                }
                bool _15651;
                if (_15634)
                {
                    _15651 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _15651 = _15634;
                }
                bool u2Ok = _15651;
                bool _15659;
                if (dOk)
                {
                    _15659 = d2P.w < 0.25f;
                }
                else
                {
                    _15659 = dOk;
                }
                bool _15670;
                if (_15659)
                {
                    _15670 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _15670 = _15659;
                }
                bool _15681;
                if (_15670)
                {
                    _15681 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _15681 = _15670;
                }
                bool _15698;
                if (_15681)
                {
                    _15698 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _15698 = _15681;
                }
                bool d2Ok = _15698;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _15721;
                        if (l2Ok)
                        {
                            _15721 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _15721 = 10000.0f;
                        }
                        float errL = _15721;
                        float _15741;
                        if (r2Ok)
                        {
                            _15741 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _15741 = 10000.0f;
                        }
                        float errR = _15741;
                        float3 _15761;
                        if (errR < errL)
                        {
                            float3 _15765;
                            if (r2Ok)
                            {
                                _15765 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _15765 = right - p;
                            }
                            _15761 = _15765;
                        }
                        else
                        {
                            float3 _15779;
                            if (l2Ok)
                            {
                                _15779 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _15779 = p - left;
                            }
                            _15761 = _15779;
                        }
                        dx = _15761;
                    }
                }
                if ((ySmooth && u2Ok) && d2Ok)
                {
                    dy = (d2 - u2) * 0.25f;
                }
                else
                {
                    if (((!ySmooth) && uOk) && dOk)
                    {
                        float _15814;
                        if (u2Ok)
                        {
                            _15814 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _15814 = 10000.0f;
                        }
                        float errU = _15814;
                        float _15833;
                        if (d2Ok)
                        {
                            _15833 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _15833 = 10000.0f;
                        }
                        float errD = _15833;
                        float3 _15853;
                        if (errD < errU)
                        {
                            float3 _15857;
                            if (d2Ok)
                            {
                                _15857 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _15857 = down - p;
                            }
                            _15853 = _15857;
                        }
                        else
                        {
                            float3 _15871;
                            if (u2Ok)
                            {
                                _15871 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _15871 = p - up;
                            }
                            _15853 = _15871;
                        }
                        dy = _15853;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _15896;
                if (lOk)
                {
                    _15896 = xSmooth || (!rOk);
                }
                else
                {
                    _15896 = lOk;
                }
                bool _15906;
                if (_15896)
                {
                    _15906 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15906 = _15896;
                }
                if (_15906)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _15922;
                if (rOk)
                {
                    _15922 = xSmooth || (!lOk);
                }
                else
                {
                    _15922 = rOk;
                }
                bool _15932;
                if (_15922)
                {
                    _15932 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15932 = _15922;
                }
                if (_15932)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _15948;
                if (uOk)
                {
                    _15948 = ySmooth || (!dOk);
                }
                else
                {
                    _15948 = uOk;
                }
                bool _15958;
                if (_15948)
                {
                    _15958 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15958 = _15948;
                }
                if (_15958)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _15974;
                if (dOk)
                {
                    _15974 = ySmooth || (!uOk);
                }
                else
                {
                    _15974 = dOk;
                }
                bool _15984;
                if (_15974)
                {
                    _15984 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15984 = _15974;
                }
                if (_15984)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _15995 = xSmooth && l2Ok;
                bool _16006;
                if (_15995)
                {
                    _16006 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _16006 = _15995;
                }
                if (_16006)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _16018 = xSmooth && r2Ok;
                bool _16028;
                if (_16018)
                {
                    _16028 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _16028 = _16018;
                }
                if (_16028)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _16040 = ySmooth && u2Ok;
                bool _16050;
                if (_16040)
                {
                    _16050 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _16050 = _16040;
                }
                if (_16050)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _16062 = ySmooth && d2Ok;
                bool _16072;
                if (_16062)
                {
                    _16072 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _16072 = _16062;
                }
                if (_16072)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _16096;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _16096 = rawCross / rawLen.xxx;
            }
            else
            {
                _16096 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _16096;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _16133;
            if (centre.w > 0.25f)
            {
                _16133 = n_1;
            }
            else
            {
                float3 param_21 = n_1;
                _16133 = wrappedNormal(param_21);
            }
            normal = _16133;
        }
    }
    uint _16145_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _16145_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _16152;
    if (hasVoxels)
    {
        int2 param_22 = vSize;
        _16152 = voxelAoRows(param_22);
    }
    else
    {
        _16152 = 1;
    }
    int vAoRows = _16152;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _16194;
    if (centre.w < 0.25f)
    {
        _16194 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _16194 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _16194;
    float2 param_23 = p.xy;
    float param_24 = key;
    bool param_25 = centre.w > 0.25f;
    float2 param_26 = ambient_frame.xy;
    float3 here = lotPoint(param_23, param_24, param_25, param_26);
    if (centre.w < 0.25f)
    {
        float3 param_27 = here;
        float4 param_28 = built;
        here = roomPoint(param_27, param_28);
    }
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _16246 = ambient_sunLot.w > 0.0f;
        bool _16254;
        if (_16246)
        {
            uint _16251_dummy_parameter;
            _16254 = int2(spvTextureSize(overheadMap, uint(0), _16251_dummy_parameter)).x > 1;
        }
        else
        {
            _16254 = _16246;
        }
        if (_16254)
        {
            float2 param_29 = pixel;
            float gAtHere = groundAt(param_29);
            float _16264;
            if (gAtHere > (-10000.0f))
            {
                float2 param_30 = p.xy;
                float param_31 = gAtHere / 27.7128124237060546875f;
                bool param_32 = true;
                float2 param_33 = ambient_frame.xy;
                _16264 = lotPoint(param_30, param_31, param_32, param_33).z;
            }
            else
            {
                float2 param_34 = here.xy;
                float param_35 = ambient_contact.w;
                _16264 = terrainBaseClamped(param_34, param_35);
            }
            float fallbackBaseZ = _16264;
            float2 param_36 = here.xy;
            float param_37 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_36, param_37);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_38 = pixel;
            bool _16306 = groundAt(param_38) < (-10000.0f);
            bool _16315;
            if (!_16306)
            {
                float2 param_39 = pixel + float2(0.0f, 4.0f);
                _16315 = groundAt(param_39) < (-10000.0f);
            }
            else
            {
                _16315 = _16306;
            }
            float _16316;
            if (_16315)
            {
                _16316 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_40 = pixel;
                float param_41 = p.z;
                _16316 = riseAt(param_40, param_41);
            }
            riseHere = _16316;
        }
    }
    float _16344;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _16344 = 1.0f;
    }
    else
    {
        float2 param_42 = pixel;
        float param_43 = here.z;
        float param_44 = scale;
        _16344 = spriteFlatness(param_42, param_43, param_44);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _16344;
    float4 param_45 = lift;
    float3 snowOffset = snowSurfaceOffset(param_45);
    if (onSnow)
    {
        here += snowOffset;
        onGround = 1.0f;
        occlusion = 1.0f;
        if (centre.w < 0.25f)
        {
            bentNormal = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            normal = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            nSurf = float3(0.0f, -0.866025388240814208984375f, 0.5f);
        }
    }
    int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
    int storiesCount = indoorStories();
    int2 param_46 = hereCell;
    int param_47 = 0;
    float param_48 = here.z;
    float hereBase0 = floorAt(param_46, param_47, param_48);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _16409;
    if (candUpperRow < storiesCount)
    {
        int2 param_49 = hereCell;
        int param_50 = candUpperRow;
        float param_51 = -100.0f;
        _16409 = floorAt(param_49, param_50, param_51);
    }
    else
    {
        _16409 = -100.0f;
    }
    float floor2Z = _16409;
    float _16425;
    if (floor2Z > (-50.0f))
    {
        _16425 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16425 = 0.0f;
    }
    float onLevel2Floor = _16425;
    float _16444;
    if (floor2Z > (-50.0f))
    {
        _16444 = floor2Z;
    }
    else
    {
        float _16452;
        if (candUpperRow < storiesCount)
        {
            _16452 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _16452 = -100.0f;
        }
        _16444 = _16452;
    }
    float seamZ = _16444;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _16470 = builtKind == 1;
    bool _16479;
    if (_16470)
    {
        int2 param_52 = hereCell;
        int param_53 = 1;
        int param_54 = 0;
        _16479 = maskCatAt(param_52, param_53, param_54) != 0;
    }
    else
    {
        _16479 = _16470;
    }
    bool _16488;
    if (_16479)
    {
        _16488 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _16488 = _16479;
    }
    float _16489;
    if (_16488)
    {
        _16489 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16489 = 0.0f;
    }
    float onRaisedFloor = _16489;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _16509 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _16515;
    if (_16509)
    {
        _16515 = centre.w < 0.25f;
    }
    else
    {
        _16515 = _16509;
    }
    bool _16518 = _16515 && (seamZ > (-50.0f));
    bool _16526;
    if (_16518)
    {
        _16526 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _16526 = _16518;
    }
    bool _16534;
    if (_16526)
    {
        _16534 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _16534 = _16526;
    }
    if (_16534)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_55 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_55);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_56 = belowP.xy;
            float param_57 = belowP.z / 27.7128124237060546875f;
            bool param_58 = false;
            float2 param_59 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_56, param_57, param_58, param_59);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_60 = here + float3(0.0f, 0.0f, testDz);
            float2 param_61 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_62 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_63 = 0.0f;
            float3 param_64;
            float2 param_65;
            float _16621 = matchArchWall(param_60, param_61, param_62, param_63, param_64, param_65);
            float3 tmpPos = param_64;
            float2 tmpN = param_65;
            float rimWall = _16621;
            if (rimWall > 0.5f)
            {
                slabRim = 1.0f;
                slabDz = testDz;
            }
        }
    }
    onLevel2Floor *= (1.0f - slabRim);
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    uint _16641_dummy_parameter;
    bool _16648 = ((int2(spvTextureSize(simMaskMap, uint(0), _16641_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _16654;
    if (_16648)
    {
        _16654 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _16654 = _16648;
    }
    bool _16660;
    if (_16654)
    {
        _16660 = centre.w < 0.25f;
    }
    else
    {
        _16660 = _16654;
    }
    if (_16660)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _16677 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _16685;
        if (_16677)
        {
            _16685 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _16685 = _16677;
        }
        bool _16693;
        if (_16685)
        {
            _16693 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _16693 = _16685;
        }
        bool _16701;
        if (_16693)
        {
            _16701 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _16701 = _16693;
        }
        if (_16701)
        {
            uint _16707_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _16707_dummy_parameter)));
            bool _16711 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _16718;
            if (_16711)
            {
                _16718 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _16718 = _16711;
            }
            if (_16718)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _16735 = wSelf < 0.99989998340606689453125f;
                bool _16745;
                if (_16735)
                {
                    _16745 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _16745 = _16735;
                }
                if (_16745)
                {
                    onDynamicSim = 1.0f;
                }
            }
        }
    }
    float roofSnow = lift.w;
    float3 matchedWallPos = here;
    float2 matchedWallN = 0.0f.xx;
    float archWallMatch = 0.0f;
    if (((onDynamicSim < 0.5f) && worldSpaceAO) && (builtKind == 2))
    {
        onLevel2Floor = 0.0f;
        onFlatFloor = 0.0f;
        matchedWallN = normalize((built.xy * 2.0f) - 1.0f.xx);
        float2 param_66 = p.xy;
        float param_67 = key;
        float2 param_68 = matchedWallN;
        matchedWallPos = builtWallPoint(param_66, param_67, param_68);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _16780 = builtKind == 0;
        bool _16789;
        if (!_16780)
        {
            _16789 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _16789 = _16780;
        }
        bool _16794 = (_16789 && worldSpaceAO) && (!onSnow);
        bool _16800;
        if (_16794)
        {
            _16800 = centre.w < 0.25f;
        }
        else
        {
            _16800 = _16794;
        }
        if (((_16800 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _16817;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _16817 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _16817 = 0.0f;
            }
            float upCheck = _16817;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _16882;
                if (slabRim > 0.5f)
                {
                    _16882 = 0.0f;
                }
                else
                {
                    _16882 = nSurf.x;
                }
                float3 param_69 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_70 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_71 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_72 = _16882;
                float3 param_73;
                float2 param_74;
                float _16895 = matchArchWall(param_69, param_70, param_71, param_72, param_73, param_74);
                matchedWallPos = param_73;
                matchedWallN = param_74;
                archWallMatch = _16895;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _16919;
                    if (slabRim > 0.5f)
                    {
                        _16919 = 0.0f;
                    }
                    else
                    {
                        _16919 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _16919;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_75 = here;
                        int2 param_76 = vSize;
                        int param_77 = vHalfH;
                        float param_78 = vTopMarginHalf;
                        int2 param_79 = vSliceMax;
                        float2 param_80 = lotSz;
                        float param_81 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_75, param_76, param_77, param_78, param_79, param_80, param_81);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _16967 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _16973;
    if (_16967)
    {
        _16973 = centre.w < 0.25f;
    }
    else
    {
        _16973 = _16967;
    }
    bool _16976 = _16973 && (onLevel2Floor < 0.25f);
    bool _16982;
    if (_16976)
    {
        _16982 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16982 = _16976;
    }
    bool _16986 = _16982 && (riseHere > 108.0f);
    bool _16993;
    if (_16986)
    {
        float3 param_82 = here;
        _16993 = indoors(param_82) < 0.20000000298023223876953125f;
    }
    else
    {
        _16993 = _16986;
    }
    float _16994;
    if (_16993)
    {
        _16994 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _16994 = 0.0f;
    }
    float highRoof = _16994;
    float roofCalm = clamp(max(roofSnow, highRoof), 0.0f, 1.0f);
    if (roofCalm > 0.00999999977648258209228515625f)
    {
        occlusion = lerp(occlusion, 1.0f - ((1.0f - occlusion) * 0.14000000059604644775390625f), roofCalm);
    }
    if (worldSpaceAO && (onLevel2Floor > 0.00999999977648258209228515625f))
    {
        occlusion = lerp(occlusion, 1.0f, onLevel2Floor);
    }
    float wallFloor = 0.0f;
    bool _17038 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _17055;
    if (_17038)
    {
        bool _17043 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _17054;
        if (!_17043)
        {
            bool _17053;
            if (onSnow)
            {
                _17053 = ambient_contact.y > 0.0f;
            }
            else
            {
                _17053 = onSnow;
            }
            _17054 = _17053;
        }
        else
        {
            _17054 = _17043;
        }
        _17055 = _17054;
    }
    else
    {
        _17055 = _17038;
    }
    if (_17055)
    {
        float3 param_83 = here;
        wallFloor = floorWallAO(param_83);
        bool _17062 = !onSnow;
        bool _17068;
        if (_17062)
        {
            _17068 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _17068 = _17062;
        }
        if (_17068)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float simContact = 0.0f;
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _17096 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _17116;
        if (_17096)
        {
            bool _17101 = ambient_contact.y > 0.0f;
            bool _17115;
            if (!_17101)
            {
                bool _17108 = (!onSnow) && hasVoxels;
                bool _17114;
                if (_17108)
                {
                    _17114 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _17114 = _17108;
                }
                _17115 = _17114;
            }
            else
            {
                _17115 = _17101;
            }
            _17116 = _17115;
        }
        else
        {
            _17116 = _17096;
        }
        if (_17116)
        {
            float3 param_84 = here - snowOffset;
            simContact = simFootAO(param_84);
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_85 = here;
                float param_86 = simContact;
                int param_87 = levelRow;
                int2 param_88 = vSize;
                float param_89;
                float _17143 = voxelGroundAO(param_85, param_86, param_87, param_88, param_89);
                voxelContact = param_89;
                float voxelHemi = _17143;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_90 = here;
                    float param_91 = scale;
                    float param_92;
                    float _17181 = offLotGroundAO(param_90, param_91, param_92);
                    offContact = param_92;
                    float offHemi = _17181;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _17194 = !onSnow;
                bool _17200;
                if (_17194)
                {
                    _17200 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _17200 = _17194;
                }
                if (_17200)
                {
                    float voxelVis = 1.0f - ((0.89999997615814208984375f * clamp(ambient_params.y, 0.0f, 1.0f)) * voxelHemi);
                    occlusion = max(occlusion * voxelVis, 0.300000011920928955078125f);
                }
                if (ambient_contact.y > 0.0f)
                {
                    float combinedContact = voxelContact;
                    if (onSnow)
                    {
                        combinedContact = max(combinedContact, 0.550000011920928955078125f * clamp(wallFloor, 0.0f, 1.0f));
                    }
                    contact = 1.0f - (ambient_contact.y * clamp(combinedContact, 0.0f, 1.0f));
                }
            }
            else
            {
                if (ambient_contact.y > 0.0f)
                {
                    float detail = ambient_frame.z;
                    uint _17248_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(contactMap, uint(0), _17248_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _17361;
                    float _17369;
                    float _17377;
                    int2 _17396;
                    int2 _17402;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _17296 = (qb.x + 1) < 0;
                            bool _17304;
                            if (!_17296)
                            {
                                _17304 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _17304 = _17296;
                            }
                            bool _17313;
                            if (!_17304)
                            {
                                _17313 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _17313 = _17304;
                            }
                            bool _17322;
                            if (!_17313)
                            {
                                _17322 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _17322 = _17313;
                            }
                            if (_17322)
                            {
                                continue;
                            }
                            float4 g = contactMap.GatherRed(_contactMap_sampler, (float2(qb) + 1.0f.xx) * invFootSize);
                            if (min(min(g.x, g.y), min(g.z, g.w)) >= 1.0f)
                            {
                                continue;
                            }
                            for (int k = 0; k < 4; k++)
                            {
                                if (k == 0)
                                {
                                    _17361 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17369 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _17377 = g.z;
                                        }
                                        else
                                        {
                                            _17377 = g.w;
                                        }
                                        _17369 = _17377;
                                    }
                                    _17361 = _17369;
                                }
                                float stored = _17361;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _17396 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17402 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _17408 = (k == 2).xx;
                                        _17402 = int2(_17408.x ? int2(1, 0).x : int2(0, 0).x, _17408.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _17396 = _17402;
                                }
                                int2 qo = _17396;
                                int2 texel = qb + qo;
                                bool _17418 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _17426;
                                if (!_17418)
                                {
                                    _17426 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _17426 = _17418;
                                }
                                if (_17426)
                                {
                                    continue;
                                }
                                float footZ = (0.5f - stored) * 128.0f;
                                if (abs(footZ - here.z) > 0.25f)
                                {
                                    continue;
                                }
                                float near = max(0.0f, 1.0f - (length(((float2(texel) + 0.5f.xx) - at) / detail.xx) / 0.2199999988079071044921875f));
                                float w = pow(near, 1.35000002384185791015625f);
                                best = max(best, w);
                                sum += w;
                            }
                        }
                    }
                    float feet = max(clamp((0.819999992847442626953125f * best) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simContact);
                    uint _17484_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _17484_dummy_parameter)));
                    float2 hCenter = (here.xy + ambient_frame.w.xx) * ambient_frame.z;
                    float over = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, hCenter / gridSize, 0.0f).x) * 128.0f) - here.z;
                    float under = smoothstep(0.20000000298023223876953125f, 0.4000000059604644775390625f, over) * (1.0f - smoothstep(2.0f, 2.599999904632568359375f, over));
                    contact = 1.0f - (ambient_contact.y * clamp(feet + (0.3499999940395355224609375f * under), 0.0f, 1.0f));
                }
            }
        }
    }
    else
    {
        bool _17526 = onGround > 0.0f;
        bool _17532;
        if (_17526)
        {
            _17532 = ambient_contact.y > 0.0f;
        }
        else
        {
            _17532 = _17526;
        }
        if (_17532)
        {
            float contactRadius = ambient_contact.x;
            float2 footHere = p.xy + float2(0.0f, riseHere);
            float covered = 0.0f;
            for (int d = 0; d < 8; d++)
            {
                float phi = (((float(d) + 0.5f) * 2.0f) * 3.1415927410125732421875f) / 8.0f;
                float2 direction = float2(cos(phi), sin(phi));
                float dirShift = 0.20000000298023223876953125f + (0.25f * float(d & 1));
                float best_1 = 0.0f;
                for (int i = 1; i <= 3; i++)
                {
                    float t = (float(i) - dirShift) / 3.0f;
                    float2 samplePixel = pixel + (((direction * contactRadius) * t) * scale);
                    bool _17600 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _17609;
                    if (!_17600)
                    {
                        _17609 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _17609 = _17600;
                    }
                    bool _17618;
                    if (!_17609)
                    {
                        _17618 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _17618 = _17609;
                    }
                    if (_17618)
                    {
                        break;
                    }
                    float2 param_93 = samplePixel;
                    float4 q = positionAt(param_93);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_94 = samplePixel;
                    float param_95 = q.z;
                    float rise = riseAt(param_94, param_95);
                    float height = (rise - riseHere) / 0.866025388240814208984375f;
                    float along = length(((q.xy + float2(0.0f, rise)) - footHere) * float2(1.0f, 2.0f));
                    if ((height < 1.0f) || (along > contactRadius))
                    {
                        continue;
                    }
                    float near_1 = 1.0f - (along / contactRadius);
                    best_1 = max(best_1, (height / ((height + (0.5f * along)) + 2.0f)) * near_1);
                }
                covered += best_1;
            }
            contact = 1.0f - ((ambient_contact.y * onGround) * clamp((covered / 8.0f) * 4.0f, 0.0f, 1.0f));
        }
    }
    float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
    float nRight = nSurf.x;
    float3 nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
    float2 _17722;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _17722 = normalize(nLot.xy);
    }
    else
    {
        _17722 = 0.0f.xx;
    }
    float2 horizN = _17722;
    float gableWall = 0.0f;
    bool _17739 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _17745;
    if (_17739)
    {
        _17745 = centre.w < 0.25f;
    }
    else
    {
        _17745 = _17739;
    }
    bool _17754 = ((_17745 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _17760;
    if (_17754)
    {
        _17760 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17760 = _17754;
    }
    bool _17764 = _17760 && (riseHere > 102.0f);
    bool _17771;
    if (_17764)
    {
        float3 param_96 = here;
        _17771 = indoors(param_96) < 0.20000000298023223876953125f;
    }
    else
    {
        _17771 = _17764;
    }
    if (_17771)
    {
        float upAbs = abs(nUp);
        bool _17778 = upAbs < 0.319999992847442626953125f;
        bool _17785;
        if (_17778)
        {
            _17785 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _17785 = _17778;
        }
        if (_17785)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_97 = here;
                int2 param_98 = vSize;
                int param_99 = vHalfH;
                float param_100 = vTopMarginHalf;
                int2 param_101 = vSliceMax;
                float2 param_102 = lotSz;
                float param_103 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_97, param_98, param_99, param_100, param_101, param_102, param_103);
                gableWall *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, gHull));
            }
        }
    }
    float isVertical = 0.0f;
    float3 hereSurf = here;
    if (worldSpaceAO)
    {
        if (archWallMatch > 0.001000000047497451305389404296875f)
        {
            isVertical = ((archWallMatch * (1.0f - onFlatFloor)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
            hereSurf = lerp(here, matchedWallPos, archWallMatch.xxx);
            horizN = matchedWallN;
            float3 wallViewN = normalize((float3(0.0f, 0.5f, 0.866025388240814208984375f) * ((matchedWallN.x + matchedWallN.y) * 0.707106769084930419921875f)) + float3((matchedWallN.x - matchedWallN.y) * 0.707106769084930419921875f, 0.0f, 0.0f));
            nSurf = normalize(lerp(nSurf, wallViewN, archWallMatch.xxx));
            float3 param_104 = wallViewN;
            normal = normalize(lerp(normal, wrappedNormal(param_104), archWallMatch.xxx));
            nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            nLot = float3(matchedWallN, 0.0f);
        }
        if (gableWall > 0.001000000047497451305389404296875f)
        {
            isVertical = max(isVertical, gableWall * (1.0f - roofCalm));
            nLot = normalize(lerp(nLot, float3(horizN, 0.0f), gableWall.xxx));
        }
    }
    else
    {
        isVertical = ((((1.0f - onFlatFloor) * (1.0f - smoothstep(0.2199999988079071044921875f, 0.4199999868869781494140625f, abs(nUp)))) * (1.0f - roofCalm)) * (1.0f - smoothstep(2.5f, 4.5f, gradJump))) * (1.0f - onDynamicSim);
    }
    if (onDynamicSim > 0.00999999977648258209228515625f)
    {
        occlusion = lerp(occlusion, 1.0f - ((1.0f - occlusion) * 0.20000000298023223876953125f), onDynamicSim);
    }
    float inside = 0.0f;
    if (ambient_sunLot.w > 0.0f)
    {
        float2 insideOffset = horizN * (0.25f * isVertical);
        float3 param_105 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_105);
    }
    float2 param_106 = hereSurf.xy;
    float param_107 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_106, param_107);
    float vertSkyLift = 1.0f;
    bool _17974 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _17980;
    if (_17974)
    {
        _17980 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17980 = _17974;
    }
    if (_17980)
    {
        float3 _17990;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_108 = p.xy;
            float param_109 = pSmooth.z / 27.7128124237060546875f;
            bool param_110 = false;
            float2 param_111 = ambient_frame.xy;
            _17990 = lotPoint(param_108, param_109, param_110, param_111);
        }
        else
        {
            _17990 = hereSurf;
        }
        float3 hereWall = _17990;
        float2 param_112 = hereWall.xy;
        float param_113 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_112, param_113);
        float aoStr = clamp(ambient_params.y, 0.0f, 1.0f) * isVertical;
        float zWall = max(0.0f, wallRelZ);
        float storyIdx = floor(max(0.0f, wallRelZ + 0.0500000007450580596923828125f) / 2.9500000476837158203125f);
        float storyRelZ = max(0.0f, wallRelZ - (storyIdx * 2.9500000476837158203125f));
        float zNorm = zWall / 2.9500000476837158203125f;
        float ramp = zNorm / (0.699999988079071044921875f + zNorm);
        float rawVertGrad = lerp(0.540000021457672119140625f, 1.2000000476837158203125f, ramp);
        vertSkyLift = lerp(1.0f, rawVertGrad, aoStr);
        float groundCrease = exp((-zWall) / 0.10999999940395355224609375f) * (1.0f - smoothstep(0.2599999904632568359375f, 0.519999980926513671875f, zWall));
        float upperFloorCrease = ((step(0.5f, storyIdx) * inside) * exp((-storyRelZ) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.4199999868869781494140625f, storyRelZ));
        float baseAO = 1.0f - (aoStr * clamp((0.2199999988079071044921875f * groundCrease) + (0.14000000059604644775390625f * upperFloorCrease), 0.0f, 0.319999992847442626953125f));
        float _18090;
        if (worldSpaceAO)
        {
            float3 param_114 = hereWall;
            float2 param_115 = horizN;
            _18090 = wallCornerAO(param_114, param_115);
        }
        else
        {
            _18090 = 0.0f;
        }
        float cornerOcc = _18090;
        if (worldSpaceAO && (builtKind == 2))
        {
            float3 param_116 = here;
            float2 param_117 = horizN;
            float param_118 = hereWall.z - wallRelZ;
            cornerOcc = max(cornerOcc, foundationFenceAO(param_116, param_117, param_118));
        }
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _18136;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_119 = hereWall;
            float2 param_120 = horizN;
            float param_121 = wallFloorZ;
            int2 param_122 = vSize;
            int param_123 = vHalfH;
            float param_124 = vTopMarginHalf;
            int2 param_125 = vSliceMax;
            float2 param_126 = lotSz;
            _18136 = voxelWallAO(param_119, param_120, param_121, param_122, param_123, param_124, param_125, param_126) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _18136 = 0.0f;
        }
        float staticWallOcc = _18136;
        float _18164;
        if (worldSpaceAO)
        {
            float3 param_127 = hereWall;
            float2 param_128 = horizN;
            _18164 = simWallProximityAO(param_127, param_128) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _18164 = 0.0f;
        }
        float simWallOcc = _18164;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _18232 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _18238;
    if (_18232)
    {
        _18238 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18238 = _18232;
    }
    if (_18238)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _18249_dummy_parameter;
        float _18252;
        if (int2(spvTextureSize(objectAoMap, uint(0), _18249_dummy_parameter)).x > 1)
        {
            _18252 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _18252 = 0.0f;
        }
        float creviceOcc = _18252;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_129 = fineScene;
        float param_130 = pSmooth.z / 27.7128124237060546875f;
        bool param_131 = false;
        float2 param_132 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_129, param_130, param_131, param_132);
        float2 param_133 = hereObj.xy;
        float param_134 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_133, param_134);
        float zProp = max(0.0f, hereObjRelZ);
        float propNorm = zProp / 2.9500000476837158203125f;
        float propGrad = lerp(0.939999997615814208984375f, 1.019999980926513671875f, propNorm / (0.550000011920928955078125f + propNorm));
        vertSkyLift *= lerp(1.0f, propGrad, aoParam * isObjectSprite);
        float storySpriteZ = max(0.0f, hereObjRelZ - (floor(max(0.0f, hereObjRelZ + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
        int spriteRow = clamp(int(floor((hereObjRelZ + 0.1500000059604644775390625f) / 2.9500000476837158203125f)), 0, storiesCount - 1);
        float worldSpriteOcc = 0.0f;
        if (storySpriteZ < 0.2800000011920928955078125f)
        {
            float selfBase = 0.60000002384185791015625f;
            bool _18352;
            if (hasVoxels)
            {
                _18352 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _18352 = hasVoxels;
            }
            bool _18360;
            if (_18352)
            {
                _18360 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _18360 = _18352;
            }
            if (_18360)
            {
                float2 param_135 = hereObj.xy;
                int param_136 = spriteRow;
                int2 param_137 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_135, param_136, param_137);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_138 = hereObj;
        int param_139 = spriteRow;
        float param_140 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_138, param_139, param_140) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _18435 = ambient_sunLot.w > 0.0f;
    bool _18441;
    if (_18435)
    {
        _18441 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18441 = _18435;
    }
    bool _18449;
    if (_18441)
    {
        uint _18446_dummy_parameter;
        _18449 = int2(spvTextureSize(sunShadowMap, uint(0), _18446_dummy_parameter)).x > 1;
    }
    else
    {
        _18449 = _18441;
    }
    if (_18449)
    {
        float4 sunTap = sunShadowMap.Load(int3(int2(gl_FragCoord.xy), 0));
        lit = sunTap.x;
        window = sunTap.y;
        litColumn = sunTap.z;
        litShell = sunTap.w;
    }
    float boltLit = lit;
    if (ambient_tone.z > 0.5f)
    {
        litColumn = 1.0f;
        lit = 1.0f;
    }
    float shadowStr = clamp(((ambient_params.z * lerp(1.0f, 0.680000007152557373046875f, inside)) * (1.0f + ((0.2800000011920928955078125f * isVertical) * (1.0f - (0.550000011920928955078125f * inside))))) * lerp(1.0f, 0.7200000286102294921875f, roofCalm), 0.0f, 0.85000002384185791015625f);
    float shadow = lerp(1.0f, lit, shadowStr);
    float3 lampLight = 0.0f.xxx;
    float3 fireLight = 0.0f.xxx;
    float3 roomGlow = 0.0f.xxx;
    float maxNearBulb = 0.0f;
    int lampCount = int(ambient_lamp.x);
    float reach = ambient_lamp.y;
    bool sides = ambient_sunLot.w > 0.0f;
    float tFire = ambient_weather.z;
    float3 pLamp = float3(p.xy, ((here.x + here.y) + (0.800000011920928955078125f * here.z)) * 27.7128124237060546875f);
    float lampWrap = lerp(max(0.36000001430511474609375f, 0.7799999713897705078125f * isObjectSprite), 0.37999999523162841796875f, onAvatarMask);
    float3 spriteLampNormal = normalize(lerp(nSurf, float3(0.0f, 0.0f, 1.0f), lampWrap.xxx));
    float3 _18546;
    if (centre.w > 0.25f)
    {
        _18546 = nSurf;
    }
    else
    {
        _18546 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _18546;
    bool _18559 = lampCount > 0;
    bool _18565;
    if (_18559)
    {
        _18565 = centre.w > 0.25f;
    }
    else
    {
        _18565 = _18559;
    }
    if ((_18565 && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_141 = pixel;
        float3 param_142 = lampNormal;
        lampNormal = groundLampNormal(param_141, param_142);
    }
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _18589 = lampCount > 0;
    bool _18602;
    if (_18589)
    {
        bool _18594 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _18601;
        if (!_18594)
        {
            _18601 = ambient_extent.z > 5.5f;
        }
        else
        {
            _18601 = _18594;
        }
        _18602 = _18601;
    }
    else
    {
        _18602 = _18589;
    }
    if (_18602)
    {
        float2 param_143 = pixel;
        uint2 candidates = lampsAt(param_143);
        float _18702;
        float _18757;
        float _18798;
        while ((candidates.x | candidates.y) != 0u)
        {
            uint2 param_144 = candidates;
            int _18623 = nextLamp(param_144);
            candidates = param_144;
            int index = _18623;
            float4 lamp = ambient_lamps[index];
            bool isFire = lamp.w < 0.0f;
            float strength = abs(lamp.w);
            float3 toLamp = float3(lamp.xy, lamp.z * 27.7128124237060546875f) - pLamp;
            float _distance = length(toLamp);
            float flicker01 = 0.5f;
            float flicker = 1.0f;
            if (isFire)
            {
                float phase = dot(lamp.xy, float2(0.037000000476837158203125f, 0.0529999993741512298583984375f));
                float wave = ((0.5f * sin((tFire * 5.69999980926513671875f) + phase)) + (0.319999992847442626953125f * sin(((tFire * 11.30000019073486328125f) + (phase * 1.7000000476837158203125f)) + 1.10000002384185791015625f))) + (0.180000007152557373046875f * sin(((tFire * 19.1000003814697265625f) + (phase * 2.2999999523162841796875f)) + 2.400000095367431640625f));
                flicker01 = clamp(0.5f + (0.5f * wave), 0.0f, 1.0f);
                flicker = 0.839999973773956298828125f + (0.300000011920928955078125f * flicker01);
            }
            if (isFire)
            {
                _18702 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _18702 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _18702;
            if (_distance >= lampReach)
            {
                continue;
            }
            float3 direction_1 = toLamp / max(_distance, 9.9999997473787516355514526367188e-05f).xxx;
            float normD = clamp(_distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
            float win = clamp(1.0f - (normD * normD), 0.0f, 1.0f);
            float falloff = (1.12000000476837158203125f * (win * win)) / (1.0f + ((11.0f * normD) * normD));
            float nearBulb = 1.0f - smoothstep(14.0f, 34.0f, _distance);
            if (isFire)
            {
                _18757 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _18757 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _18757;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _18793 = ambient_extent.z < 0.5f;
            bool _18809;
            if (_18793)
            {
                if (isFire)
                {
                    _18798 = fireGainEst;
                }
                else
                {
                    _18798 = ambient_lamp.z;
                }
                _18809 = (rawContrib * _18798) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _18809 = _18793;
            }
            if (_18809)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_145 = lamp.xy;
                float param_146 = lamp.z;
                bool param_147 = false;
                float2 param_148 = ambient_frame.xy;
                lampLot = lotPoint(param_145, param_146, param_147, param_148);
                bool _18831 = roofCalm > 0.20000000298023223876953125f;
                bool _18846;
                if (!_18831)
                {
                    bool _18836 = inside < 0.25f;
                    bool _18845;
                    if (_18836)
                    {
                        _18845 = hereSurf.z > (lampLot.z + 1.0f);
                    }
                    else
                    {
                        _18845 = _18836;
                    }
                    _18846 = _18845;
                }
                else
                {
                    _18846 = _18831;
                }
                bool _18853;
                if (_18846)
                {
                    float3 param_149 = lampLot;
                    _18853 = indoors(param_149) > 0.25f;
                }
                else
                {
                    _18853 = _18846;
                }
                if (_18853)
                {
                    continue;
                }
                float3 param_150 = hereSurf;
                float3 param_151 = lampLot;
                float param_152 = onFlatFloor;
                sameSide = lampFloorVis(param_150, param_151, param_152);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_153 = hereSurf;
                float3 param_154 = lampLot;
                float param_155 = onFlatFloor;
                float2 param_156 = horizN;
                sameSide *= lampWallVis(param_153, param_154, param_155, param_156);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
            }
            bool3 _18888 = isFire.xxx;
            roomGlow += (float3(_18888.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _18888.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _18888.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((strength * win) * win) * sameSide) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, rawContrib * sameSide)));
            float contrib = rawContrib * sameSide;
            if (contrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            falloff *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff) * sameSide, 0.0f, 1.0f));
            float3 param_157 = hereSurf;
            float3 param_158 = snowOffset;
            float3 param_159 = lampLot;
            float param_160 = onFlatFloor;
            float param_161 = isVertical;
            float param_162 = nUp;
            float2 param_163 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
            bool param_164 = isFire;
            float param_165 = onDynamicSim;
            float open = lampMarch(param_157, param_158, param_159, param_160, param_161, param_162, param_163, param_164, param_165);
            if (isFire)
            {
                float3 fireTint = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), flicker01.xxx);
                fireLight += (fireTint * (((((strength * flicker) * falloff) * facing) * open) * sameSide));
            }
            else
            {
                float3 coreLampCol = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, normD).xxx);
                lampLight += (coreLampCol * ((((strength * falloff) * facing) * open) * sameSide));
            }
        }
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _19009;
    if (ambient_tone.w >= 0.0f)
    {
        _19009 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _19009 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _19009;
    float param_166 = dayProgress;
    float3 param_167;
    float3 param_168;
    float3 param_169;
    dayPalette(param_166, param_167, param_168, param_169);
    float3 warmSun = param_167;
    float3 coolShade = param_168;
    float3 dayWindowColor = param_169;
    float3 moonWindowColor = float3(0.680000007152557373046875f, 0.819999992847442626953125f, 1.17999994754791259765625f);
    float3 windowColor = lerp(dayWindowColor, moonWindowColor, smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, nightFactor).xxx);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_170 = lampLight * ambient_lamp.z;
    float param_171 = -lift.z;
    float3 lamps = snowLampLight(param_170, param_171);
    float3 fires = fireLight * (ambient_lamp.z * fireBoost);
    float firePeak = max(fires.x, max(fires.y, fires.z));
    if (firePeak > 1.35000002384185791015625f)
    {
        float compressed = 1.35000002384185791015625f + ((firePeak - 1.35000002384185791015625f) / (1.0f + ((firePeak - 1.35000002384185791015625f) * 1.60000002384185791015625f)));
        fires *= (compressed / firePeak);
    }
    roomGlow *= (((ambient_lamp.z * 0.20000000298023223876953125f) * inside) / (1.0f + (0.60000002384185791015625f * max(0.0f, roomGlow.x - 1.0f))));
    float3 lamplight = lamps + roomGlow;
    lamplight *= lerp(1.0f.xxx, float3(1.190000057220458984375f, 1.03999996185302734375f, 0.86000001430511474609375f), (inside * nightFactor).xxx);
    float3 totalLamps = lamplight + fires;
    float outdoor = 1.0f - inside;
    float sunWeight = lerp(1.0f, 0.699999988079071044921875f, inside);
    float3 sunViewDir = normalize(ambient_light.xyz + float3(0.0f, 0.0f, 9.9999997473787516355514526367188e-05f));
    float keyWrap = dot(normal, sunViewDir);
    float _19142;
    if (hasObjectGTAO)
    {
        _19142 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _19142 = 1.0f;
    }
    float bentSunOcc = _19142;
    float shadowActive = clamp(ambient_params.z * 1.7999999523162841796875f, 0.0f, 1.0f) * (1.0f - (0.800000011920928955078125f * nightFactor));
    float dirShade = 1.0f + ((((((((keyWrap * 0.20000000298023223876953125f) - 0.039999999105930328369140625f) * lerp(1.0f, 0.550000011920928955078125f, inside)) * lit) * shadowActive) * (1.0f - (0.449999988079071044921875f * onFlatFloor))) * (1.0f - onDynamicSim)) * (1.0f - (0.87999999523162841796875f * isObjectSprite)));
    dirShade *= lerp(1.0f, bentSunOcc, shadowActive * lit);
    float deBakeWeight = smoothstep(0.0199999995529651641845703125f, 0.100000001490116119384765625f, ambient_params.z) * (1.0f - (0.85000002384185791015625f * nightFactor));
    float wallDeBake = exp((((-0.4199999868869781494140625f) * clamp(nSurf.x, -0.699999988079071044921875f, 0.699999988079071044921875f)) * isVertical) * deBakeWeight);
    dirShade *= wallDeBake;
    float sunBloom = 1.0f + ((((0.119999997317790985107421875f * (1.0f - nightFactor)) * lit) * sunWeight) * shadowActive);
    float bentUp = clamp((dot(lerp(bentNormal, float3(0.0f, -0.866025388240814208984375f, 0.5f), (0.5f * isObjectSprite).xxx), float3(0.0f, -0.866025388240814208984375f, 0.5f)) * 0.5f) + 0.5f, 0.0f, 1.0f);
    float3 skyFill = float3(0.839999973773956298828125f, 0.930000007152557373046875f, 1.13999998569488525390625f);
    float3 groundBounce = float3(1.12000000476837158203125f, 1.0299999713897705078125f, 0.86000001430511474609375f);
    float3 hemiGI = lerp(groundBounce, skyFill, bentUp.xxx);
    hemiGI /= dot(hemiGI, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)).xxx;
    float skyVisibility = lerp(1.0f, lit, smoothstep(0.001000000047497451305389404296875f, 0.07500000298023223876953125f, ambient_params.z));
    float giStrength = (((((1.0f - nightFactor) * (1.0f - (skyVisibility * 0.550000011920928955078125f))) * lerp(0.319999992847442626953125f, 0.1599999964237213134765625f, inside)) * (1.0f - (0.64999997615814208984375f * onFlatFloor))) * (1.0f - (0.75f * isVertical))) * (1.0f - (0.699999988079071044921875f * isObjectSprite));
    float3 bounceAlbedo = 0.2800000011920928955078125f.xxx;
    float3 surfaceColor = 0.3499999940395355224609375f.xxx;
    bool hasSceneAlbedo = false;
    bool _19290 = !onSnow;
    bool _19299;
    if (_19290)
    {
        uint _19296_dummy_parameter;
        _19299 = int2(spvTextureSize(sceneColorMap, uint(0), _19296_dummy_parameter)).x > 1;
    }
    else
    {
        _19299 = _19290;
    }
    if (_19299)
    {
        float4 baseCol = sceneColorMap.Load(int3(fullPx, 0));
        if (baseCol.w > 0.0199999995529651641845703125f)
        {
            surfaceColor = baseCol.xyz;
            float3 rawAlb = clamp(baseCol.xyz, 0.02999999932944774627685546875f.xxx, 0.87999999523162841796875f.xxx);
            float rawLum = max(dot(rawAlb, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 9.9999997473787516355514526367188e-05f);
            bounceAlbedo = clamp(rawAlb * (lerp(0.3400000035762786865234375f, rawLum, 0.4600000083446502685546875f) / rawLum), 0.0500000007450580596923828125f.xxx, 0.7599999904632568359375f.xxx);
            hasSceneAlbedo = true;
        }
    }
    float3 _19342;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_172 = occlusion;
        float3 param_173 = bounceAlbedo;
        _19342 = lerp(occlusion.xxx, multiBounceAO(param_172, param_173), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _19342 = occlusion.xxx;
    }
    float3 mbOcc = _19342;
    bool _19368 = ((builtKind != 3) && (!onSnow)) && worldSpaceAO;
    bool _19374;
    if (_19368)
    {
        _19374 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _19374 = _19368;
    }
    float3 _19375;
    if (_19374)
    {
        float3 param_174 = hereSurf;
        float2 param_175 = horizN;
        float2 param_176 = nLot.xy;
        float param_177 = isVertical;
        float param_178 = onFlatFloor;
        float param_179 = onDynamicSim;
        int param_180 = storiesCount;
        _19375 = gatherRoomBounceGI(param_174, param_175, param_176, param_177, param_178, param_179, param_180);
    }
    else
    {
        _19375 = 0.0f.xxx;
    }
    float3 roomBounceGI = _19375;
    float bounceShadeMask = (1.0f - ((0.680000007152557373046875f * lit) * clamp(shadowStr * 1.60000002384185791015625f, 0.0f, 1.0f))) * lerp(0.2199999988079071044921875f, 1.0f, inside);
    float3 giTerm = (roomBounceGI * ((0.300000011920928955078125f * clamp(ambient_params.y, 0.0f, 1.2000000476837158203125f)) * bounceShadeMask)) * lerp(1.0f.xxx, mbOcc, 0.449999988079071044921875f.xxx);
    float effVertGrad = lerp(lerp(vertSkyLift, lerp(vertSkyLift, 1.0299999713897705078125f, 0.2199999988079071044921875f), lit * shadowActive), 1.0f, 0.64999997615814208984375f * maxNearBulb);
    float3 envBase = lerp(1.0f.xxx, hemiGI, giStrength.xxx) * (((dirShade * effVertGrad) * sunBloom) * ambient_lamp.w);
    float3 skyTerm = envBase * (1.0f - shadowStr);
    float3 sunTerm = envBase * (shadowStr * lit);
    float3 sunPatch = lerp(float3(1.41999995708465576171875f, 1.230000019073486328125f, 0.949999988079071044921875f), 1.0f.xxx, nightFactor.xxx);
    float3 windowTerm = (windowColor * ((0.2199999988079071044921875f * ambient_contact.z) * window)) * sunPatch;
    float3 ambOcc = lerp(mbOcc * contact, 1.0f.xxx, maxNearBulb.xxx);
    float roomFill = 0.85000002384185791015625f * inside;
    float sunOccCouple = max(max(lerp(0.07999999821186065673828125f, 0.37999999523162841796875f, isVertical), 0.680000007152557373046875f * isObjectSprite), roomFill);
    float3 sunMicroOcc = lerp(lerp(1.0f.xxx, mbOcc, sunOccCouple.xxx) * lerp(1.0f, contact, max(0.2599999904632568359375f, roomFill)), 1.0f.xxx, maxNearBulb.xxx);
    float3 lampOcc = lerp(lerp(1.0f.xxx, mbOcc, 0.519999980926513671875f.xxx) * lerp(1.0f, contact, 0.579999983310699462890625f), 1.0f.xxx, maxNearBulb.xxx);
    float3 light = ((((ambOcc * skyTerm) + (sunMicroOcc * sunTerm)) + windowTerm) + (lampOcc * totalLamps)) + giTerm;
    light *= (1.0f - (min(1.4500000476837158203125f * ambient_contact.y, 0.5f) * simContact));
    float daylight = 1.0f - nightFactor;
    float3 sunTint = lerp(coolShade, warmSun, skyVisibility.xxx);
    sunTint /= dot(sunTint, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)).xxx;
    float fireShare = dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    float3 tint = lerp(1.0f.xxx, sunTint, (((clamp(ambient_tone.x, 0.0f, 1.35000002384185791015625f) * daylight) * lerp(1.0f, 0.64999997615814208984375f, inside)) * (1.0f - (0.85000002384185791015625f * fireShare))).xxx);
    float _19581;
    if (dayProgress < 0.5f)
    {
        _19581 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _19581 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _19581;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.62999999523162841796875f, 0.910000026226043701171875f, 1.7200000286102294921875f);
    float3 moonShade = float3(0.5099999904632568359375f, 0.810000002384185791015625f, 1.7799999713897705078125f);
    float3 moon = lerp(moonShade, moonLit, skyVisibility.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    float _19661;
    if (ambient_skyExtra.x > 0.5f)
    {
        _19661 = 0.0f;
    }
    else
    {
        _19661 = ambient_weather.y * outdoor;
    }
    float rawWet = _19661;
    bool _19672 = rawWet > 0.0f;
    bool _19678;
    if (_19672)
    {
        _19678 = ambient_clouds.y > 0.5f;
    }
    else
    {
        _19678 = _19672;
    }
    bool _19684;
    if (_19678)
    {
        _19684 = centre.w > 0.25f;
    }
    else
    {
        _19684 = _19678;
    }
    bool _19687 = _19684 && (onGround > 0.5f);
    bool _19694;
    if (_19687)
    {
        float2 param_181 = here.xy;
        _19694 = pavedGround(param_181);
    }
    else
    {
        _19694 = _19687;
    }
    bool wetPaving = _19694;
    float reflectedWindow = 0.0f;
    float2 spill = 0.0f.xx;
    bool _19707 = (((builtKind < 2) && (onDynamicSim < 0.5f)) && (roofCalm < 0.5f)) && (nightFactor > 0.0500000007450580596923828125f);
    bool _19713;
    if (_19707)
    {
        _19713 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _19713 = _19707;
    }
    if (_19713 && (lampCount > 0))
    {
        if (onGround > 0.5f)
        {
            float3 param_182 = hereSurf;
            bool param_183 = wetPaving;
            float param_184;
            float2 _19728 = windowGroundLight(param_182, param_183, param_184);
            reflectedWindow = param_184;
            spill = _19728;
            float3 spillColor = lerp(float3(1.0f, 0.64999997615814208984375f, 0.300000011920928955078125f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
            light += (spillColor * (((lerp(0.449999988079071044921875f, 1.0f, occlusion) * 0.86000001430511474609375f) * nightFactor) * spill.x));
        }
        else
        {
            if ((((ambient_clouds.y > 0.5f) && (builtKind == 0)) && (onFlatFloor < 0.5f)) && (riseHere > 8.0f))
            {
                float3 param_185 = hereSurf;
                int2 param_186 = fullPx;
                int2 param_187 = limitPx;
                float rim = windowRim(param_185, param_186, param_187);
                light += (float3(0.13500000536441802978515625f, 0.064000003039836883544921875f, 0.0199999995529651641845703125f) * (nightFactor * rim));
            }
        }
    }
    float flashLight = 0.75f * lerp(0.550000011920928955078125f, 1.0f, outdoor);
    if (ambient_tone.z > 0.5f)
    {
        float boltFacing = 0.449999988079071044921875f + (0.75f * clamp(dot(lerp(nLot, float3(0.0f, 0.0f, 1.0f), onFlatFloor.xxx), ambient_sunLot.xyz), 0.0f, 1.0f));
        flashLight = (0.2599999904632568359375f * lerp(0.449999988079071044921875f, 1.0f, outdoor)) + ((1.2000000476837158203125f * boltLit) * lerp(boltFacing, 0.85000002384185791015625f, max(0.60000002384185791015625f * isObjectSprite, onDynamicSim)));
    }
    light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * (ambient_tone.y * flashLight));
    float3 param_188 = here;
    float wet = rawWet * architecturalExposure(param_188);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _19838 = centre.w < 0.25f;
        bool _19844;
        if (_19838)
        {
            _19844 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _19844 = _19838;
        }
        bool _19856;
        if (_19844)
        {
            float2 param_189 = pixel;
            float3 param_190 = p;
            float3 param_191 = here;
            float3 param_192 = nSurf;
            _19856 = isRainRoofPixel(param_189, param_190, param_191, param_192);
        }
        else
        {
            _19856 = _19844;
        }
        bool onRoof = _19856;
        if (onRoof)
        {
            float3 param_193 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_193);
            float2 param_194 = here.xy;
            float2 source = lotSource(param_194);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_195 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_196 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_197 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_195)) + (0.300000011920928955078125f * smoothNoise(param_196))) + (0.1500000059604644775390625f * smoothNoise(param_197));
            float spread = smoothstep(0.07999999821186065673828125f, 0.819999992847442626953125f, roofWet);
            float roofPatch = smoothstep(lerp(0.62000000476837158203125f, 0.07999999821186065673828125f, spread), lerp(0.800000011920928955078125f, 0.3400000035762786865234375f, spread), roofField) * smoothstep(0.0500000007450580596923828125f, 0.2599999904632568359375f, roofWet);
            float roofFull = smoothstep(0.449999988079071044921875f, 0.87999999523162841796875f, roofWet);
            float roofSoak = max(roofPatch, roofFull * (0.800000011920928955078125f + (0.20000000298023223876953125f * smoothstep(0.20000000298023223876953125f, 0.800000011920928955078125f, roofField))));
            float3 roofTint = lerp(float3(0.62000000476837158203125f, 0.64999997615814208984375f, 0.699999988079071044921875f), float3(0.5f, 0.540000021457672119140625f, 0.60000002384185791015625f), ((roofFull * 0.64999997615814208984375f) + (smoothstep(0.449999988079071044921875f, 0.85000002384185791015625f, roofField) * 0.3499999940395355224609375f)).xxx);
            light *= lerp(1.0f.xxx, roofTint, roofSoak.xxx);
            standing = clamp(roofSoak * lerp(0.3499999940395355224609375f, 0.7200000286102294921875f, smoothstep(0.3499999940395355224609375f, 0.800000011920928955078125f, roofField)), 0.0f, 0.7799999713897705078125f);
            if ((ambient_weather.x <= 0.0f) || (roofSoak <= 0.20000000298023223876953125f))
            {
                light *= (1.0f + (((0.0599999986588954925537109375f * roofSoak) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.60000002384185791015625f, ambient_weather.w))) * (1.0f - clamp(ambient_clouds.x, 0.0f, 1.0f))));
            }
        }
        else
        {
            if (wet > 0.0f)
            {
                light *= lerp(1.0f.xxx, float3(0.819999992847442626953125f, 0.839999973773956298828125f, 0.87000000476837158203125f), (wet * lerp(0.449999988079071044921875f, 0.64999997615814208984375f, onGround)).xxx);
                if ((centre.w > 0.25f) && (onGround > 0.5f))
                {
                    float2 param_198 = here.xy;
                    float2 source_1 = lotSource(param_198);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_199 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_200 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_201 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_199)) + (0.3300000131130218505859375f * smoothNoise(param_200))) + (0.1500000059604644775390625f * smoothNoise(param_201));
                    float spread_1 = smoothstep(0.119999997317790985107421875f, 0.920000016689300537109375f, wet);
                    float level = lerp(0.680000007152557373046875f, 0.100000001490116119384765625f, spread_1);
                    float edge = lerp(0.1599999964237213134765625f, 0.23999999463558197021484375f, spread_1);
                    float patchWet = smoothstep(level, level + edge, field) * smoothstep(0.07999999821186065673828125f, 0.300000011920928955078125f, wet);
                    float fullSheet = smoothstep(0.680000007152557373046875f, 0.949999988079071044921875f, wet);
                    float soaked = max(patchWet, fullSheet * (0.7200000286102294921875f + (0.2800000011920928955078125f * smoothstep(0.25f, 0.7799999713897705078125f, field))));
                    float poolLevel = lerp(0.7200000286102294921875f, 0.4199999868869781494140625f, spread_1);
                    float pool = smoothstep(poolLevel, poolLevel + 0.1599999964237213134765625f, field) * smoothstep(0.2199999988079071044921875f, 0.550000011920928955078125f, wet);
                    float3 soakTint = lerp(float3(0.7200000286102294921875f, 0.7400000095367431640625f, 0.7799999713897705078125f), float3(0.62000000476837158203125f, 0.660000026226043701171875f, 0.730000019073486328125f), (pool * 0.75f).xxx);
                    light *= lerp(1.0f.xxx, soakTint, soaked.xxx);
                    standing = clamp((pool * 0.7200000286102294921875f) + (soaked * 0.4799999892711639404296875f), 0.0f, 0.920000016689300537109375f);
                    if ((ambient_clouds.y > 0.5f) && (!wetPaving))
                    {
                        standing *= (0.100000001490116119384765625f + (0.310000002384185791015625f * pool));
                    }
                    if (reflectedWindow > 0.0f)
                    {
                        float2 param_202 = here.xy;
                        float3 param_203 = surfaceColor;
                        float param_204 = (reflectedWindow * nightFactor) * standing;
                        light += wetWindowLight(param_202, param_203, param_204);
                    }
                    if (ambient_weather.x <= 0.0f)
                    {
                        light *= (1.0f + (((0.039999999105930328369140625f * soaked) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.60000002384185791015625f, ambient_weather.w))) * (1.0f - clamp(ambient_clouds.x, 0.0f, 1.0f))));
                    }
                }
            }
        }
    }
    if (ambient_clouds.y > 0.5f)
    {
        if (outdoor > 0.00999999977648258209228515625f)
        {
            float3 param_205 = light;
            float3 param_206 = surfaceColor;
            float3 param_207 = here;
            float param_208 = max(0.0f, riseHere / 40.0f);
            float param_209 = skyVisibility;
            float param_210 = outdoor * (1.0f - lampShare);
            light = outdoorAir(param_205, param_206, param_207, param_208, param_209, param_210);
        }
        float strength_1 = shaftStrength();
        if (((((strength_1 > 0.00999999977648258209228515625f) && (inside > 0.800000011920928955078125f)) && (roofCalm < 0.100000001490116119384765625f)) && (onDynamicSim < 0.100000001490116119384765625f)) && (isVertical < 0.5f))
        {
            int2 param_211 = hereCell;
            float param_212 = here.z;
            float param_213 = ambient_contact.w;
            float param_214 = 0.100000001490116119384765625f;
            int row = storyRowAt(param_211, param_212, param_213, param_214);
            int2 param_215 = hereCell;
            int param_216 = row;
            float param_217 = hereBase0 + (float(row) * 2.9500000476837158203125f);
            float base_1 = floorAt(param_215, param_216, param_217);
            float3 param_218 = here;
            float param_219 = base_1;
            int param_220 = row;
            float beam = windowShaft(param_218, param_219, param_220) * strength_1;
            light += ((float3(0.0900000035762786865234375f, 0.06800000369548797607421875f, 0.0419999994337558746337890625f) * beam) / max(surfaceColor, 0.054999999701976776123046875f.xxx));
        }
    }
    float3 outHalf = clamp(light * 0.5f, 0.0f.xxx, 1.0f.xxx);
    color = float4(outHalf, 1.0f - standing);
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
