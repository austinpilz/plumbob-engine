static const float _13283[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _13376[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _13713[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _13810[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
    bool _933 = rawDepth >= 1.0f;
    bool _948;
    if (_933)
    {
        bool _937 = dR2 >= 1.0f;
        bool _947;
        if (!_937)
        {
            _947 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _947 = _937;
        }
        _948 = _947;
    }
    else
    {
        _948 = _933;
    }
    if (_948)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _1004 = max(dU2, dD2) < 1.0f;
        bool _1012;
        if (_1004)
        {
            _1012 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _1012 = _1004;
        }
        if (_1012)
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
    bool _1095 = bridge < 1.0f;
    bool _1103;
    if (_1095)
    {
        _1103 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _1103 = _1095;
    }
    return _1103 ? bridge : rawDepth;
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
    float _601;
    if (terrain)
    {
        _601 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _601 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _601;
    float _624;
    if (terrain)
    {
        _624 = key;
    }
    else
    {
        _624 = key - (0.800000011920928955078125f * h);
    }
    float s = _624;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _1427;
    if (ground < 1.0f)
    {
        _1427 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1427 = -100000.0f;
    }
    return _1427;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2904 = size.x <= 0.0f;
    bool _2911;
    if (!_2904)
    {
        _2911 = size.y <= 0.0f;
    }
    else
    {
        _2911 = _2904;
    }
    if (_2911)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2924;
    if (orientation == 1)
    {
        _2924 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2938;
        if (orientation == 2)
        {
            _2938 = size - _point;
        }
        else
        {
            float2 _2947;
            if (orientation == 3)
            {
                _2947 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2947 = _point;
            }
            _2938 = _2947;
        }
        _2924 = _2938;
    }
    float2 source = _2924;
    uint _2966_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2966_dummy_parameter));
    bool _2973 = mapSize.y >= (mapSize.x * 2);
    bool _2979;
    if (_2973)
    {
        _2979 = mapSize.x > 1;
    }
    else
    {
        _2979 = _2973;
    }
    int2 _2980;
    if (_2979)
    {
        _2980 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2980 = mapSize;
    }
    int2 baseSize = _2980;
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
    float2 _2769;
    if (orientation == 1)
    {
        _2769 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2783;
        if (orientation == 2)
        {
            _2783 = size - _point;
        }
        else
        {
            float2 _2792;
            if (orientation == 3)
            {
                _2792 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2792 = _point;
            }
            _2783 = _2792;
        }
        _2769 = _2783;
    }
    float2 source = _2769;
    bool _2810 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2818;
    if (!_2810)
    {
        _2818 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2818 = _2810;
    }
    if (_2818)
    {
        return fallback;
    }
    uint _2826_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2826_dummy_parameter));
    bool _2833 = mapSize.y >= (mapSize.x * 2);
    bool _2839;
    if (_2833)
    {
        _2839 = mapSize.x > 1;
    }
    else
    {
        _2839 = _2833;
    }
    int2 _2840;
    if (_2839)
    {
        _2840 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2840 = mapSize;
    }
    int2 baseSize = _2840;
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
    float _4082;
    if (slope > 0.100000001490116119384765625f)
    {
        _4082 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _4082 = 0.0f;
    }
    return _4082;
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
    float3 _1444;
    if (lift.z > 0.5f)
    {
        _1444 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1444 = 0.0f.xxx;
    }
    return _1444;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _1580;
    if ((orient & 1) == 0)
    {
        _1580 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1580 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1580;
    int margin = int(ambient_frame.w + 0.5f);
    int _1601;
    if (hTiles > 0)
    {
        _1601 = hTiles + (2 * margin);
    }
    else
    {
        _1601 = size.x;
    }
    return _1601;
}

int indoorStories(int2 size, int bandH)
{
    int _1617;
    if (size.x <= 1)
    {
        _1617 = 2;
    }
    else
    {
        _1617 = max(1, (size.y / (2 * bandH)));
    }
    return _1617;
}

int indoorStories()
{
    uint _1634_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1634_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1667 = width <= 1;
    bool _1674;
    if (!_1667)
    {
        _1674 = at.x < 0;
    }
    else
    {
        _1674 = _1667;
    }
    bool _1681;
    if (!_1674)
    {
        _1681 = at.y < 0;
    }
    else
    {
        _1681 = _1674;
    }
    bool _1689;
    if (!_1681)
    {
        _1689 = at.x >= width;
    }
    else
    {
        _1689 = _1681;
    }
    bool _1697;
    if (!_1689)
    {
        _1697 = at.y >= bandH;
    }
    else
    {
        _1697 = _1689;
    }
    if (_1697)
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
    uint _2028_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _2028_dummy_parameter));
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
    float _2056;
    if (code == 0)
    {
        _2056 = fallback;
    }
    else
    {
        _2056 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _2056;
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

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _3052_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _3052_dummy_parameter));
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
    float _3197;
    int _3245;
    int _3252;
    int _3274;
    float _3295;
    float _3414;
    float _3435;
    float2 _3455;
    float2 _3462;
    float2 _3473;
    float2 _3489;
    float2 _3500;
    float2 _3507;
    bool _3664;
    float _3825;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _3146 = cell.x < 0;
            bool _3153;
            if (!_3146)
            {
                _3153 = cell.y < 0;
            }
            else
            {
                _3153 = _3146;
            }
            bool _3162;
            if (!_3153)
            {
                _3162 = cell.x >= mSize.x;
            }
            else
            {
                _3162 = _3153;
            }
            bool _3170;
            if (!_3162)
            {
                _3170 = cell.y >= bandH;
            }
            else
            {
                _3170 = _3162;
            }
            if (_3170)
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
                _3197 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _3197 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _3197;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _3245 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _3252 = rBase - 1;
                    }
                    else
                    {
                        _3252 = rBase + 1;
                    }
                    _3245 = _3252;
                }
                int r = _3245;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _3274 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _3274 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _3274;
                if (rowCode == 0)
                {
                    _3295 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _3295 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _3295;
                bool _3320 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _3331;
                if (!_3320)
                {
                    _3331 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _3331 = _3320;
                }
                if (_3331)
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
                bool2 _3409 = (d <= 1).xx;
                float2 wn = float2(_3409.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _3409.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _3414 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _3414 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _3414;
                if (d <= 1)
                {
                    _3435 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _3435 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _3435;
                if (d == 0)
                {
                    _3455 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _3462 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _3473 = cMin;
                        }
                        else
                        {
                            _3473 = float2(cMin.x, cMax.y);
                        }
                        _3462 = _3473;
                    }
                    _3455 = _3462;
                }
                float2 segA = _3455;
                if (d == 0)
                {
                    _3489 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _3500 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _3507 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _3507 = cMax;
                        }
                        _3500 = _3507;
                    }
                    _3489 = _3500;
                }
                float2 segB = _3489;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _3571 = useR.xx;
                    float2 closest = float2(_3571.x ? clR.x : clS.x, _3571.y ? clR.y : clS.y);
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
                            _3664 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _3664 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _3664;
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
                    bool2 _3782 = useR_1.xx;
                    float2 closest_1 = float2(_3782.x ? clR_1.x : clS_1.x, _3782.y ? clR_1.y : clS_1.y);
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
                        _3825 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _3825 = 0.0f;
                    }
                    float endPen_1 = _3825;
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
                    bool2 _3963 = useR_2.xx;
                    float2 closest_2 = float2(_3963.x ? clR_2.x : clS_2.x, _3963.y ? clR_2.y : clS_2.y);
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
    bool _6358 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _6368;
    if (!_6358)
    {
        _6368 = op0.x >= float(oSize.x);
    }
    else
    {
        _6368 = _6358;
    }
    bool _6377;
    if (!_6368)
    {
        _6377 = op0.y >= float(halfH);
    }
    else
    {
        _6377 = _6368;
    }
    if (_6377)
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
    bool _6441 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6451;
    if (!_6441)
    {
        _6451 = op1.x >= float(oSize.x);
    }
    else
    {
        _6451 = _6441;
    }
    bool _6460;
    if (!_6451)
    {
        _6460 = op1.y >= float(halfH);
    }
    else
    {
        _6460 = _6451;
    }
    if (_6460)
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
    uint _2255_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2255_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _2305;
    float _2318;
    float2 _2452;
    float2 _2458;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _2305 = f.x;
        }
        else
        {
            _2305 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _2318 = f.y;
        }
        else
        {
            _2318 = 1.0f - f.y;
        }
        float weight = _2305 * _2318;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _2348 = i == 0;
        bool _2355;
        if (_2348)
        {
            int4 param_7 = data;
            _2355 = structureDistance(param_7) >= 2;
        }
        else
        {
            _2355 = _2348;
        }
        if (_2355)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _2363 = baseCode == 0;
        bool _2371;
        if (!_2363)
        {
            _2371 = (data.w & 2) == 0;
        }
        else
        {
            _2371 = _2363;
        }
        if (_2371)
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
            _2452 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _2458 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _2464 = (part == 3).xx;
                _2458 = float2(_2464.x ? (-1.0f).xx.x : 1.0f.xx.x, _2464.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _2452 = _2458;
        }
        float2 toward = _2452;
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
    float2 _1821;
    if (part == 1)
    {
        _1821 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1829;
        if (part == 2)
        {
            _1829 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1839 = (part == 3).xx;
            _1829 = float2(_1839.x ? (-1.0f).xx.x : 1.0f.xx.x, _1839.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1821 = _1829;
    }
    float2 toward = _1821;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int4 indoorCell(int2 at, int row)
{
    uint _1724_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1724_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1730 = row < 0;
    bool _1741;
    if (!_1730)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1741 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1741 = _1730;
    }
    if (_1741)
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
    uint _11568_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _11568_dummy_parameter));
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
    uint _11659_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _11659_dummy_parameter)));
    float occ = 0.0f;
    float _11673;
    float _11681;
    float _11690;
    int2 _11787;
    int2 _11794;
    float2 _11808;
    float2 _11817;
    float2 _11826;
    float2 _11867;
    float2 _11876;
    float2 _11885;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _11673 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _11681 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _11690 = u.y;
                }
                else
                {
                    _11690 = 1.0f - u.y;
                }
                _11681 = _11690;
            }
            _11673 = _11681;
        }
        float dist = _11673;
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
                _11787 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _11794 = int2(1, 0);
                }
                else
                {
                    bool2 _11801 = (d == 2).xx;
                    _11794 = int2(_11801.x ? int2(0, -1).x : int2(0, 1).x, _11801.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _11787 = _11794;
            }
            int2 _step = _11787;
            if (d == 0)
            {
                _11808 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11817 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _11826 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _11826 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _11817 = _11826;
                }
                _11808 = _11817;
            }
            float2 nbrU = _11808;
            int2 param_21 = cell + _step;
            int param_22 = row;
            float2 param_23 = nbrU;
            int rNbr = effectiveRoomAt(param_21, param_22, param_23);
            bool _11851 = rHere == rNbr;
            bool _11860;
            if (!_11851)
            {
                _11860 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _11860 = _11851;
            }
            if (_11860)
            {
                continue;
            }
            if (d == 0)
            {
                _11867 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11876 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _11885 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _11885 = float2(u.x, 1.0f);
                    }
                    _11876 = _11885;
                }
                _11867 = _11876;
            }
            float2 edgeLocal = _11867;
            float2 edgePos = float2(cell) + edgeLocal;
            float2 dirF = float2(_step);
            float hA = ((0.5f - heightMap.Sample(_heightMap_sampler, ((edgePos + (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize).x) * 128.0f) - here.z;
            float hB = ((0.5f - heightMap.Sample(_heightMap_sampler, ((edgePos - (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize).x) * 128.0f) - here.z;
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
                float _12158;
                if (part <= 2)
                {
                    _12158 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _12158 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _12158;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _12185;
                    if (part <= 2)
                    {
                        _12185 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _12185 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _12185;
                    float2 edgePos_1 = float2(cell) + edgeLocal_1;
                    float hD = ((0.5f - heightMap.Sample(_heightMap_sampler, (edgePos_1 * ambient_frame.z) / gridSize).x) * 128.0f) - here.z;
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
    uint _6109_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6109_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _6122 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6132;
    if (!_6122)
    {
        float2 _6129 = wSize - 0.5f.xx;
        _6132 = any(bool2(wp.x >= _6129.x, wp.y >= _6129.y));
    }
    else
    {
        _6132 = _6122;
    }
    if (_6132)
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
    bool _13150 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13160;
    if (!_13150)
    {
        _13160 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13160 = _13150;
    }
    bool _13170;
    if (!_13160)
    {
        _13170 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13170 = _13160;
    }
    bool _13180;
    if (!_13170)
    {
        _13180 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13180 = _13170;
    }
    if (_13180)
    {
        return 0.0f;
    }
    uint _13187_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13187_dummy_parameter)));
    bool _13192 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _13202;
    if (!_13192)
    {
        float2 _13199 = wSize - 8.0f.xx;
        _13202 = any(bool2(wpC.x >= _13199.x, wpC.y >= _13199.y));
    }
    else
    {
        _13202 = _13192;
    }
    if (_13202)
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
        float wy = _13283[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.0500000007450580596923828125f), here.z + 0.054999999701976776123046875f);
            float3 param_2 = q;
            float param_3 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param_2, param_3) * (_13283[ix + 2] * wy));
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
    bool _12956 = p.x < (-0.5f);
    bool _12963;
    if (!_12956)
    {
        _12963 = p.y < (-0.5f);
    }
    else
    {
        _12963 = _12956;
    }
    bool _12972;
    if (!_12963)
    {
        _12972 = p.x >= float(aoSize);
    }
    else
    {
        _12972 = _12963;
    }
    bool _12981;
    if (!_12972)
    {
        _12981 = p.y >= float(aoSize);
    }
    else
    {
        _12981 = _12972;
    }
    if (_12981)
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
        float sy = ambient_view.y + ((snapScene.y + _13376[r]) * scale);
        bool _13387 = sy < 0.0f;
        bool _13396;
        if (!_13387)
        {
            _13396 = sy > float(limit.y);
        }
        else
        {
            _13396 = _13387;
        }
        if (_13396)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _13425 = sx < 0.0f;
            bool _13434;
            if (!_13425)
            {
                _13434 = sx > float(limit.x);
            }
            else
            {
                _13434 = _13425;
            }
            if (_13434)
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
    int2 _12523;
    int2 _12529;
    float2 _12556;
    float2 _12563;
    float2 _12574;
    float2 _12590;
    float2 _12601;
    float2 _12608;
    float2 _12642;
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
                    _12523 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _12529 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _12535 = (d == 2).xx;
                        _12529 = int2(_12535.x ? int2(0, -1).x : int2(0, 1).x, _12535.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _12523 = _12529;
                }
                int2 _step = _12523;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _12556 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _12563 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12574 = cMin;
                        }
                        else
                        {
                            _12574 = float2(cMin.x, cMax.y);
                        }
                        _12563 = _12574;
                    }
                    _12556 = _12563;
                }
                float2 segA = _12556;
                if (d == 0)
                {
                    _12590 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _12601 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12608 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _12608 = cMax;
                        }
                        _12601 = _12608;
                    }
                    _12590 = _12601;
                }
                float2 segB = _12590;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _12642 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _12642 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _12642;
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
    int _2141;
    if (diagonal)
    {
        _2141 = 5;
    }
    else
    {
        _2141 = (normal.x > 0.5f) ? 4 : 1;
    }
    int outward = _2141;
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
    float _5088;
    if (f00 == 0)
    {
        _5088 = 0.0f;
    }
    else
    {
        _5088 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _5088;
    float _5120;
    if (f10 == 0)
    {
        _5120 = 0.0f;
    }
    else
    {
        _5120 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _5120;
    float _5152;
    if (f01 == 0)
    {
        _5152 = 0.0f;
    }
    else
    {
        _5152 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _5152;
    float _5184;
    if (f11 == 0)
    {
        _5184 = 0.0f;
    }
    else
    {
        _5184 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _5184;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _5942 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _5952;
    if (!_5942)
    {
        _5952 = op0.x >= float(oSize.x);
    }
    else
    {
        _5952 = _5942;
    }
    bool _5961;
    if (!_5952)
    {
        _5961 = op0.y >= float(halfH);
    }
    else
    {
        _5961 = _5952;
    }
    if (_5961)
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
    bool _6028 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6038;
    if (!_6028)
    {
        _6038 = op1.x >= float(oSize.x);
    }
    else
    {
        _6038 = _6028;
    }
    bool _6047;
    if (!_6038)
    {
        _6047 = op1.y >= float(halfH);
    }
    else
    {
        _6047 = _6038;
    }
    if (_6047)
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
    float _13789;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _13713[i];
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
            _13789 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _13789 = 0.0f;
        }
        float occ = _13789;
        sum += (occ * _13810[i]);
        wSum += _13810[i];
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
    bool _13874 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13884;
    if (!_13874)
    {
        _13884 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13884 = _13874;
    }
    bool _13894;
    if (!_13884)
    {
        _13894 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13894 = _13884;
    }
    bool _13904;
    if (!_13894)
    {
        _13904 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13904 = _13894;
    }
    if (_13904)
    {
        return 0.0f;
    }
    uint _13911_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13911_dummy_parameter)));
    bool _13916 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _13926;
    if (!_13916)
    {
        float2 _13923 = wSize - 6.0f.xx;
        _13926 = any(bool2(wp.x >= _13923.x, wp.y >= _13923.y));
    }
    else
    {
        _13926 = _13916;
    }
    if (_13926)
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
    float _12328;
    float _12336;
    float _12345;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _12328 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _12336 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _12345 = u.y;
                }
                else
                {
                    _12345 = 1.0f - u.y;
                }
                _12336 = _12345;
            }
            _12328 = _12336;
        }
        float dist = _12328;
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
    lamps[word] &= (lamps[word] - 1u);
    return index;
}

bool inCellPart(int part, float2 localU)
{
    if (part == 0)
    {
        return true;
    }
    float2 _7153;
    if (part == 1)
    {
        _7153 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _7159;
        if (part == 2)
        {
            _7159 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _7165 = (part == 3).xx;
            _7159 = float2(_7165.x ? (-1.0f).xx.x : 1.0f.xx.x, _7165.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _7153 = _7159;
    }
    float2 toward = _7153;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _7186 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_7186.x ? here.x : lampLot.x, _7186.y ? here.y : lampLot.y, _7186.z ? here.z : lampLot.z);
    bool3 _7196 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_7196.x ? lampLot.x : here.x, _7196.y ? lampLot.y : here.y, _7196.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _7210 = depth < 0.0599999986588954925537109375f;
    bool _7219;
    if (!_7210)
    {
        _7219 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _7219 = _7210;
    }
    if (_7219)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _7249;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _7249 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _7249 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _7249) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _7276 = (slab.z & 8) == 0;
    bool _7292;
    if (!_7276)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _7292 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _7292 = _7276;
    }
    bool _7307;
    if (!_7292)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _7307 = !inCellPart(param_5, param_6);
    }
    else
    {
        _7307 = _7292;
    }
    if (_7307)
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
    float _7478;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _7437 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _7444;
        if (_7437)
        {
            _7444 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7444 = _7437;
        }
        bool between = _7444;
        bool _7447 = onFlatFloor > 0.5f;
        bool _7456;
        if (_7447)
        {
            _7456 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _7456 = _7447;
        }
        bool _7465;
        if (_7456)
        {
            _7465 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7465 = _7456;
        }
        bool underReceiverFloor = _7465;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _7478 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _7478 = 1.0f;
        }
        float t = _7478;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _7525 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _7532;
        if (_7525)
        {
            _7532 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7532 = _7525;
        }
        bool slabBetween = _7532;
        bool _7535 = onFlatFloor > 0.5f;
        bool _7543;
        if (_7535)
        {
            _7543 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _7543 = _7535;
        }
        bool _7552;
        if (_7543)
        {
            _7552 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7552 = _7543;
        }
        bool slabUnderFloor = _7552;
        bool _7555 = slabBetween || slabUnderFloor;
        bool _7561;
        if (_7555)
        {
            _7561 = slab.y != 0;
        }
        else
        {
            _7561 = _7555;
        }
        bool _7574;
        if (_7561)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _7574 = inCellPart(param_14, param_15);
        }
        else
        {
            _7574 = _7561;
        }
        if (_7574)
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
    bool _1855 = ground.y == 0;
    bool _1863;
    if (!_1855)
    {
        _1863 = (ground.w & 2) == 0;
    }
    else
    {
        _1863 = _1855;
    }
    if (_1863)
    {
        return 0;
    }
    int4 _1869;
    if (row == 0)
    {
        _1869 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _1869 = indoorCell(param, param_1);
    }
    int4 param_2 = _1869;
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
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
    uint _7618_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _7618_dummy_parameter));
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
    float _7772;
    int _7828;
    float _7849;
    float _7872;
    float _7948;
    int2 _8020;
    float _8076;
    float2 _8114;
    float _8175;
    for (int i = 0; i < 28; i++)
    {
        bool _7712 = cell.x < 0;
        bool _7718;
        if (_7712)
        {
            _7718 = stepDir.x <= 0;
        }
        else
        {
            _7718 = _7712;
        }
        bool _7733;
        if (!_7718)
        {
            bool _7726 = cell.x >= maskTexSize.x;
            bool _7732;
            if (_7726)
            {
                _7732 = stepDir.x >= 0;
            }
            else
            {
                _7732 = _7726;
            }
            _7733 = _7732;
        }
        else
        {
            _7733 = _7718;
        }
        bool _7746;
        if (!_7733)
        {
            bool _7739 = cell.y < 0;
            bool _7745;
            if (_7739)
            {
                _7745 = stepDir.y <= 0;
            }
            else
            {
                _7745 = _7739;
            }
            _7746 = _7745;
        }
        else
        {
            _7746 = _7733;
        }
        bool _7760;
        if (!_7746)
        {
            bool _7753 = cell.y >= maskBandH;
            bool _7759;
            if (_7753)
            {
                _7759 = stepDir.y >= 0;
            }
            else
            {
                _7759 = _7753;
            }
            _7760 = _7759;
        }
        else
        {
            _7760 = _7746;
        }
        if (_7760)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _7772 = next.x;
        }
        else
        {
            _7772 = next.y;
        }
        float t = _7772;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _7828 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _7828 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _7828 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _7849 = direction.x - direction.y;
                }
                else
                {
                    _7849 = direction.x + direction.y;
                }
                float denom = _7849;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _7872 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _7872 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _7872;
                    bool _7912 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _7919;
                    if (_7912)
                    {
                        _7919 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _7919 = _7912;
                    }
                    if (_7919)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _7935 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _7942;
                        if (_7935)
                        {
                            _7942 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _7942 = _7935;
                        }
                        if (_7942)
                        {
                            if (rowCell == 0)
                            {
                                _7948 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _7948 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _7948;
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
            _8020 = int2(stepDir.x, 0);
        }
        else
        {
            _8020 = int2(0, stepDir.y);
        }
        int2 to = cell + _8020;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _8046 = t > 0.02999999932944774627685546875f;
        bool _8056;
        if (_8046)
        {
            _8056 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _8056 = _8046;
        }
        bool _8063;
        if (_8056)
        {
            _8063 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _8063 = _8056;
        }
        if (_8063)
        {
            float zCross = here.z + (t * rise);
            if (cellCode0 != 0)
            {
                _8076 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            }
            else
            {
                _8076 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
            }
            float base0 = _8076;
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _8114 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _8114 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _8114;
            int2 param_19 = cell;
            int4 param_20 = cellData;
            int param_21 = row;
            float2 param_22 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            int roomA = rayRoom(param_19, param_20, param_21, param_22);
            int2 param_23 = to;
            int4 param_24 = toData;
            int param_25 = row;
            float2 param_26 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int roomB = rayRoom(param_23, param_24, param_25, param_26);
            bool _8161 = roomA != roomB;
            bool _8169;
            if (_8161)
            {
                _8169 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _8169 = _8161;
            }
            if (_8169)
            {
                if (row == 0)
                {
                    _8175 = base0;
                }
                else
                {
                    int2 param_27 = to;
                    int param_28 = row;
                    float param_29 = base0 + (float(row) * 2.9500000476837158203125f);
                    int2 param_30 = cell;
                    int param_31 = row;
                    float param_32 = floorAt(param_27, param_28, param_29);
                    _8175 = floorAt(param_30, param_31, param_32);
                }
                float floorH_1 = _8175;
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
    bool _5278 = xy.x < (-0.449999988079071044921875f);
    bool _5285;
    if (!_5278)
    {
        _5285 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _5285 = _5278;
    }
    bool _5295;
    if (!_5285)
    {
        _5295 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _5295 = _5285;
    }
    bool _5305;
    if (!_5295)
    {
        _5305 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _5305 = _5295;
    }
    if (_5305)
    {
        return false;
    }
    float2 param = xy;
    int param_1 = size;
    int2 cell = voxelCell(param, param_1);
    int2 delta = abs(cell - cachedCell);
    bool _5322 = cachedBounds.x == 0;
    bool _5333;
    if (_5322)
    {
        _5333 = max(delta.x, delta.y) < cachedBounds.y;
    }
    else
    {
        _5333 = _5322;
    }
    if (_5333)
    {
        return false;
    }
    int2 param_2 = cell;
    int2 param_3 = cachedCell;
    int4 param_4 = cachedBounds;
    int4 _5344 = voxelColumn(param_2, param_3, param_4);
    cachedCell = param_3;
    cachedBounds = param_4;
    int4 bounds = _5344;
    bool _5349 = bounds.x == 0;
    bool _5363;
    if (!_5349)
    {
        _5363 = qMinZ > ((float(bounds.x - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5363 = _5349;
    }
    if (_5363)
    {
        return false;
    }
    bool _5369 = bounds.y > 0;
    bool _5381;
    if (_5369)
    {
        _5381 = qMaxZ < ((float(bounds.y - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _5381 = _5369;
    }
    if (_5381)
    {
        return false;
    }
    bool _5387 = bounds.z == 0;
    bool _5399;
    if (!_5387)
    {
        _5399 = qMinZ > ((float(bounds.z - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5399 = _5387;
    }
    if (_5399)
    {
        bool _5404 = bounds.w == 0;
        bool _5416;
        if (!_5404)
        {
            _5416 = qMaxZ < ((float(bounds.w - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5416 = _5404;
        }
        if (_5416)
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
    bool _5485 = maxR < 0.5f;
    bool _5496;
    if (!_5485)
    {
        _5496 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _5496 = _5485;
    }
    if (_5496)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _5506 = (kMin - pad) < (-15.0f);
    bool _5526;
    if (!_5506)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _5526 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _5526 = _5506;
    }
    if (_5526)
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
    bool _5734 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _5744;
    if (!_5734)
    {
        _5744 = op0.x >= float(oSize.x);
    }
    else
    {
        _5744 = _5734;
    }
    bool _5753;
    if (!_5744)
    {
        _5753 = op0.y >= float(halfH);
    }
    else
    {
        _5753 = _5744;
    }
    if (_5753)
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
    bool _5841 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _5851;
    if (!_5841)
    {
        _5851 = op1.x >= float(oSize.x);
    }
    else
    {
        _5851 = _5841;
    }
    bool _5860;
    if (!_5851)
    {
        _5860 = op1.y >= float(halfH);
    }
    else
    {
        _5860 = _5851;
    }
    if (_5860)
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
    float2 _6912 = (-marginPx).xx;
    bool _6914 = any(bool2(op0Mid.x < _6912.x, op0Mid.y < _6912.y));
    bool _6926;
    if (!_6914)
    {
        _6926 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _6926 = _6914;
    }
    bool _6937;
    if (!_6926)
    {
        _6937 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _6937 = _6926;
    }
    if (_6937)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _6978 = (-marginPx).xx;
    bool _6980 = any(bool2(op1Mid.x < _6978.x, op1Mid.y < _6978.y));
    bool _6992;
    if (!_6980)
    {
        _6992 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _6992 = _6980;
    }
    bool _7003;
    if (!_6992)
    {
        _7003 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _7003 = _6992;
    }
    if (_7003)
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
    float3 _7091[4] = { -offA, -offB, offB, offA };
    float3 offsets[4] = _7091;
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
        laneLit[i] = min(laneLit[i], 1.0f - occ);
    }
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _6543 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6553;
    if (!_6543)
    {
        float2 _6550 = wSize - 0.5f.xx;
        _6553 = any(bool2(wp.x >= _6550.x, wp.y >= _6550.y));
    }
    else
    {
        _6553 = _6543;
    }
    if (_6553)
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
    bool _6695 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _6706;
    if (!_6695)
    {
        _6706 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _6706 = _6695;
    }
    bool _6717;
    if (!_6706)
    {
        _6717 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _6717 = _6706;
    }
    bool _6728;
    if (!_6717)
    {
        _6728 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _6728 = _6717;
    }
    if (_6728)
    {
        return;
    }
    bool _6736 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _6746;
    if (!_6736)
    {
        float2 _6743 = wSize + 3.0f.xx;
        _6746 = any(bool2(wpMid.x >= _6743.x, wpMid.y >= _6743.y));
    }
    else
    {
        _6746 = _6736;
    }
    if (_6746)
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
    bool _4149 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _4159;
    if (!_4149)
    {
        float2 _4156 = wSize - 1.0f.xx;
        _4159 = any(bool2(wp.x >= _4156.x, wp.y >= _4156.y));
    }
    else
    {
        _4159 = _4149;
    }
    if (_4159)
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
        uint _4403_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _4403_dummy_parameter)));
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
    bool _4474 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _4483;
    if (!_4474)
    {
        _4483 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _4483 = _4474;
    }
    bool _4492;
    if (!_4483)
    {
        _4492 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _4492 = _4483;
    }
    if (_4492)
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
    uint _8362_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8362_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _8372_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8372_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _8386_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8386_dummy_parameter)));
    int _8390;
    if (hasVoxels)
    {
        int2 param = vSize;
        _8390 = voxelAoRows(param);
    }
    else
    {
        _8390 = 1;
    }
    int vAoRows = _8390;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    uint _8409_dummy_parameter;
    int columnSize = int2(spvTextureSize(contactMap, uint(0), _8409_dummy_parameter)).x;
    bool hasColBounds = hasVoxels && (columnSize > 1);
    int2 cachedColumn = int2(-1, -1);
    int4 cachedBounds = int4(0, 0, 0, 0);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _8460;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8460 = rayProj / projLen.xx;
    }
    else
    {
        _8460 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _8460;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _8526;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8526 = outDir.xy / horizLen.xx;
    }
    else
    {
        _8526 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _8526;
    float2 _8539;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8539 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _8539 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _8539;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _8567 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_8567.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _8567.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _8567.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _8584 = ambient_shadowView.w > 0.5f;
    bool _8592;
    if (_8584)
    {
        _8592 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _8592 = _8584;
    }
    if (_8592)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _8640 = segMax.x >= ambient_dynShadowBounds.x;
        bool _8648;
        if (_8640)
        {
            _8648 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _8648 = _8640;
        }
        bool _8656;
        if (_8648)
        {
            _8656 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _8656 = _8648;
        }
        bool _8664;
        if (_8656)
        {
            _8664 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _8664 = _8656;
        }
        hasSimInLampRay = _8664;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _8789;
    float _8893;
    float _9191;
    float _9393;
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
            bool _8733 = lampSampleMode(param_3, param_4, param_5) == 1;
            bool _8739;
            if (_8733)
            {
                _8739 = qStart.x >= 0.0f;
            }
            else
            {
                _8739 = _8733;
            }
            bool _8745;
            if (_8739)
            {
                _8745 = qStart.y >= 0.0f;
            }
            else
            {
                _8745 = _8739;
            }
            bool _8753;
            if (_8745)
            {
                _8753 = qStart.x < lotSz.x;
            }
            else
            {
                _8753 = _8745;
            }
            bool _8761;
            if (_8753)
            {
                _8761 = qStart.y < lotSz.y;
            }
            else
            {
                _8761 = _8753;
            }
            if (_8761)
            {
                float2 param_6 = qStart.xy;
                int param_7 = columnSize;
                int2 param_8 = voxelCell(param_6, param_7);
                int2 param_9 = cachedColumn;
                int4 param_10 = cachedBounds;
                int4 _8776 = voxelColumn(param_8, param_9, param_10);
                cachedColumn = param_9;
                cachedBounds = param_10;
                int4 column = _8776;
                if (column.x == 0)
                {
                    int dCheb = column.y;
                    if (dCheb >= 2)
                    {
                        _8789 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _8789 = rNext;
                    }
                    r = _8789;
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
            bool _8843 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _8852;
            if (_8843)
            {
                float2 _8849 = gridSize - 1.0f.xx;
                _8852 = all(bool2(texel.x <= _8849.x, texel.y <= _8849.y));
            }
            else
            {
                _8852 = _8843;
            }
            if (_8852)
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
                        _8893 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _8893 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _8893;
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
                        bool _8960 = !hasColBounds;
                        bool _8988;
                        if (!_8960)
                        {
                            float2 param_14 = q.xy;
                            float param_15 = q.z - halfDz;
                            float param_16 = q.z + halfDz;
                            int param_17 = columnSize;
                            float2 param_18 = lotSz;
                            int2 param_19 = cachedColumn;
                            int4 param_20 = cachedBounds;
                            bool _8985 = voxelColumnOverlap(param_14, param_15, param_16, param_17, param_18, param_19, param_20);
                            cachedColumn = param_19;
                            cachedBounds = param_20;
                            _8988 = _8985;
                        }
                        else
                        {
                            _8988 = _8960;
                        }
                        if (_8988)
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
                        bool _9047 = !hasColBounds;
                        bool _9102;
                        if (!_9047)
                        {
                            float2 param_36 = qA.xy;
                            float param_37 = q.z - halfDz;
                            float param_38 = q.z + halfDz;
                            int param_39 = columnSize;
                            float2 param_40 = lotSz;
                            int2 param_41 = cachedColumn;
                            int4 param_42 = cachedBounds;
                            bool _9072 = voxelColumnOverlap(param_36, param_37, param_38, param_39, param_40, param_41, param_42);
                            cachedColumn = param_41;
                            cachedBounds = param_42;
                            bool _9101;
                            if (_9072)
                            {
                                float2 param_43 = qB.xy;
                                float param_44 = q.z - halfDz;
                                float param_45 = q.z + halfDz;
                                int param_46 = columnSize;
                                float2 param_47 = lotSz;
                                int2 param_48 = cachedColumn;
                                int4 param_49 = cachedBounds;
                                bool _9098 = voxelColumnOverlap(param_43, param_44, param_45, param_46, param_47, param_48, param_49);
                                cachedColumn = param_48;
                                cachedBounds = param_49;
                                _9101 = _9098;
                            }
                            else
                            {
                                _9101 = _9072;
                            }
                            _9102 = _9101;
                        }
                        else
                        {
                            _9102 = _9047;
                        }
                        if (_9102)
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
                            _9191 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _9191 = 1.0f;
                        }
                        float simLampGuard = _9191;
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
                    bool _9274 = sampleMode == 1;
                    bool _9282;
                    if (_9274)
                    {
                        _9282 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _9282 = _9274;
                    }
                    if (_9282)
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
                                _9393 = solidRun + stepLen;
                            }
                            else
                            {
                                _9393 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _9393;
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
    float4 tap = bounceMap.Sample(_bounceMap_sampler, uv);
    float3 _14137;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _14137 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _14137 = 0.0f.xxx;
    }
    return _14137;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _14154_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _14154_dummy_parameter));
    bool _14157 = bSize.x <= 1;
    bool _14165;
    if (!_14157)
    {
        _14165 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _14165 = _14157;
    }
    if (_14165)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _14178;
    if ((orient & 1) == 0)
    {
        _14178 = ambient_drift.zw;
    }
    else
    {
        _14178 = ambient_drift.wz;
    }
    float2 camLotSz = max(_14178, 1.0f.xx);
    bool2 _14195 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_14195.x ? horizN.x : 0.707106769084930419921875f.xx.x, _14195.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _14372;
    float2 _14379;
    float2 _14386;
    float _14403;
    float _14410;
    float _14418;
    float _14426;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _14372 = off0;
        }
        else
        {
            if (k == 1)
            {
                _14379 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _14386 = off2;
                }
                else
                {
                    bool2 _14395 = (k == 3).xx;
                    _14386 = float2(_14395.x ? off3.x : off4.x, _14395.y ? off3.y : off4.y);
                }
                _14379 = _14386;
            }
            _14372 = _14379;
        }
        float2 offK = _14372;
        if (k == 0)
        {
            _14403 = w0;
        }
        else
        {
            if (k == 1)
            {
                _14410 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _14418 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _14426 = w14.z;
                    }
                    else
                    {
                        _14426 = w14.w;
                    }
                    _14418 = _14426;
                }
                _14410 = _14418;
            }
            _14403 = _14410;
        }
        float wK = _14403;
        float2 qXY = probeXY + offK;
        bool _14444 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _14452;
        if (!_14444)
        {
            _14452 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _14452 = _14444;
        }
        if (_14452)
        {
            continue;
        }
        float2 qAt = qXY + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        bool _14467 = !clearFloor;
        bool _14482;
        if (_14467)
        {
            int2 param_10 = qCell;
            int param_11 = levelRow;
            float2 param_12 = qAt - float2(qCell);
            _14482 = effectiveRoomAt(param_10, param_11, param_12) != roomHere;
        }
        else
        {
            _14482 = _14467;
        }
        if (_14482)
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
    float3 _14510;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _14510 = acc / wSum.xxx;
    }
    else
    {
        _14510 = 0.0f.xxx;
    }
    return _14510;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2503;
    if (orientation == 1)
    {
        _2503 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _2517;
        if (orientation == 2)
        {
            _2517 = size - camera;
        }
        else
        {
            float2 _2526;
            if (orientation == 3)
            {
                _2526 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _2526 = camera;
            }
            _2517 = _2526;
        }
        _2503 = _2517;
    }
    return _2503;
}

bool pavedGround(float2 here)
{
    float2 param = here;
    float2 lot = lotSource(param);
    bool _10018 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _10030;
    if (!_10018)
    {
        float2 _10027 = ambient_drift.zw - 1.0f.xx;
        _10030 = any(bool2(lot.x >= _10027.x, lot.y >= _10027.y));
    }
    else
    {
        _10030 = _10018;
    }
    if (_10030)
    {
        float margin = ambient_drift.y;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _10050 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _10061;
        if (!_10050)
        {
            uint _10058_dummy_parameter;
            int2 _10058 = int2(spvTextureSize(seasonalSurface, uint(0), _10058_dummy_parameter));
            _10061 = any(bool2(at.x >= _10058.x, at.y >= _10058.y));
        }
        else
        {
            _10061 = _10050;
        }
        if (_10061)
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
    bool _10106 = (floorBits & 176) == 16;
    bool _10116;
    if (_10106)
    {
        int param_4 = floorBits & 7;
        float2 param_5 = frac(at_1);
        _10116 = inCellPart(param_4, param_5);
    }
    else
    {
        _10116 = _10106;
    }
    return _10116;
}

float2 windowSource(float3 glass, int room, int row)
{
    float2 power = 0.0f.xx;
    float2 _9618;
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
        bool _9567 = _distance >= 7.0f;
        bool _9581;
        if (!_9567)
        {
            int2 param_4 = cell;
            int param_5 = row;
            float2 param_6 = frac(at);
            _9581 = effectiveRoomAt(param_4, param_5, param_6) != room;
        }
        else
        {
            _9581 = _9567;
        }
        if (_9581)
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
            _9618 = float2(0.0f, hit);
        }
        else
        {
            _9618 = float2(hit, 0.0f);
        }
        power += _9618;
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
    uint _9900_dummy_parameter;
    float2 invSize = 1.0f.xx / float2(int2(spvTextureSize(heightMap, uint(0), _9900_dummy_parameter)));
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
    uint _10148_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _10148_dummy_parameter));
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
    float2 _10313;
    float2 _10319;
    int room;
    float2 _10385;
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
                        _10313 = float2(-1.0f, 1.0f);
                    }
                    else
                    {
                        if (part == 2)
                        {
                            _10319 = float2(1.0f, -1.0f);
                        }
                        else
                        {
                            bool2 _10325 = (part == 3).xx;
                            _10319 = float2(_10325.x ? 1.0f.xx.x : (-1.0f).xx.x, _10325.y ? 1.0f.xx.y : (-1.0f).xx.y);
                        }
                        _10313 = _10319;
                    }
                    normal = _10313 * 0.707107007503509521484375f;
                    room = code >> 1;
                }
                else
                {
                    if ((edges & ((axis == 0) ? 64 : 128)) == 0)
                    {
                        continue;
                    }
                    bool2 _10346 = (axis == 0).xx;
                    float2 stepDir = float2(_10346.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _10346.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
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
                        _10385 = stepDir;
                    }
                    else
                    {
                        _10385 = -stepDir;
                    }
                    normal = _10385;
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
                bool _10533 = weight <= best.x;
                bool _10539;
                if (_10533)
                {
                    _10539 = mirror <= reflection;
                }
                else
                {
                    _10539 = _10533;
                }
                if (_10539)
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
    bool _1912 = u.x < 0.2199999988079071044921875f;
    bool _1919;
    if (_1912)
    {
        _1919 = (here & 64) != 0;
    }
    else
    {
        _1919 = _1912;
    }
    if (_1919)
    {
        return true;
    }
    bool _1926 = u.y < 0.2199999988079071044921875f;
    bool _1933;
    if (_1926)
    {
        _1933 = (here & 128) != 0;
    }
    else
    {
        _1933 = _1926;
    }
    if (_1933)
    {
        return true;
    }
    bool _1940 = u.x > 0.7799999713897705078125f;
    bool _1959;
    if (_1940)
    {
        int2 param_6 = at + int2(1, 0);
        int param_7 = 4;
        int param_8 = row;
        int2 param_9 = size;
        int param_10 = bandH;
        int param_11 = stories;
        _1959 = (maskCatFast(param_6, param_7, param_8, param_9, param_10, param_11) & 64) != 0;
    }
    else
    {
        _1959 = _1940;
    }
    if (_1959)
    {
        return true;
    }
    bool _1965 = u.y > 0.7799999713897705078125f;
    bool _1984;
    if (_1965)
    {
        int2 param_12 = at + int2(0, 1);
        int param_13 = 4;
        int param_14 = row;
        int2 param_15 = size;
        int param_16 = bandH;
        int param_17 = stories;
        _1984 = (maskCatFast(param_12, param_13, param_14, param_15, param_16, param_17) & 128) != 0;
    }
    else
    {
        _1984 = _1965;
    }
    if (_1984)
    {
        return true;
    }
    bool _1994 = abs(u.x - u.y) >= 0.2199999988079071044921875f;
    bool _2005;
    if (_1994)
    {
        _2005 = abs((u.x + u.y) - 1.0f) >= 0.2199999988079071044921875f;
    }
    else
    {
        _2005 = _1994;
    }
    if (_2005)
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
    uint _9744_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _9744_dummy_parameter));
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
    bool _9796 = room == 0;
    bool _9811;
    if (!_9796)
    {
        int2 param_14 = int2(floor(outer));
        int param_15 = row;
        float2 param_16 = frac(outer);
        _9811 = effectiveRoomAt(param_14, param_15, param_16) != 0;
    }
    else
    {
        _9811 = _9796;
    }
    if (_9811)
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
    float2 _2556;
    if (orientation == 1)
    {
        _2556 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2570;
        if (orientation == 2)
        {
            _2570 = size - _point.xy;
        }
        else
        {
            float2 _2580;
            if (orientation == 3)
            {
                _2580 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2580 = _point.xy;
            }
            _2570 = _2580;
        }
        _2556 = _2570;
    }
    float2 source = _2556;
    bool _2600 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2608;
    if (!_2600)
    {
        _2608 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2608 = _2600;
    }
    if (_2608)
    {
        return 1.0f;
    }
    uint _2616_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2616_dummy_parameter));
    bool _2623 = mapSize.y >= (mapSize.x * 2);
    bool _2629;
    if (_2623)
    {
        _2629 = mapSize.x > 1;
    }
    else
    {
        _2629 = _2623;
    }
    bool hasBand1 = _2629;
    int2 _2632;
    if (hasBand1)
    {
        _2632 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2632 = mapSize;
    }
    int2 baseSize = _2632;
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
        bool _10875 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _10886;
        if (!_10875)
        {
            _10886 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _10886 = _10875;
        }
        if (_10886)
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
        bool _10912 = qML.w < 0.25f;
        bool _10923;
        if (_10912)
        {
            _10923 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _10923 = _10912;
        }
        bool _10929;
        if (_10923)
        {
            _10929 = qMR.w < 0.25f;
        }
        else
        {
            _10929 = _10923;
        }
        bool _10939;
        if (_10929)
        {
            _10939 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _10939 = _10929;
        }
        bool _10945;
        if (_10939)
        {
            _10945 = qT.w < 0.25f;
        }
        else
        {
            _10945 = _10939;
        }
        bool _10956;
        if (_10945)
        {
            _10956 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _10956 = _10945;
        }
        bool _10962;
        if (_10956)
        {
            _10962 = qL.w < 0.25f;
        }
        else
        {
            _10962 = _10956;
        }
        bool _10972;
        if (_10962)
        {
            _10972 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _10972 = _10962;
        }
        bool _10978;
        if (_10972)
        {
            _10978 = qR.w < 0.25f;
        }
        else
        {
            _10978 = _10972;
        }
        bool _10988;
        if (_10978)
        {
            _10988 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _10988 = _10978;
        }
        bool _10999;
        if (_10988)
        {
            _10999 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _10999 = _10988;
        }
        if (_10999)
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
                bool _11038 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _11044;
                if (_11038)
                {
                    _11044 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _11044 = _11038;
                }
                bool _11051;
                if (_11044)
                {
                    _11051 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _11051 = _11044;
                }
                if (_11051)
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
            bool _11192 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _11200;
            if (!_11192)
            {
                _11200 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _11200 = _11192;
            }
            bool _11207;
            if (!_11200)
            {
                _11207 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11207 = _11200;
            }
            bool _11215;
            if (!_11207)
            {
                _11215 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _11215 = _11207;
            }
            bool _11222;
            if (!_11215)
            {
                _11222 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _11222 = _11215;
            }
            bool _11230;
            if (!_11222)
            {
                _11230 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _11230 = _11222;
            }
            bool _11237;
            if (!_11230)
            {
                _11237 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _11237 = _11230;
            }
            bool _11245;
            if (!_11237)
            {
                _11245 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _11245 = _11237;
            }
            bool _11252;
            if (!_11245)
            {
                _11252 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11252 = _11245;
            }
            bool _11260;
            if (!_11252)
            {
                _11260 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _11260 = _11252;
            }
            if (_11260)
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
            bool _11286 = qML_1.w < 0.25f;
            bool _11297;
            if (_11286)
            {
                _11297 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11297 = _11286;
            }
            bool _11303;
            if (_11297)
            {
                _11303 = qMR_1.w < 0.25f;
            }
            else
            {
                _11303 = _11297;
            }
            bool _11313;
            if (_11303)
            {
                _11313 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11313 = _11303;
            }
            bool _11319;
            if (_11313)
            {
                _11319 = qT_1.w < 0.25f;
            }
            else
            {
                _11319 = _11313;
            }
            bool _11330;
            if (_11319)
            {
                _11330 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11330 = _11319;
            }
            bool _11336;
            if (_11330)
            {
                _11336 = qL_1.w < 0.25f;
            }
            else
            {
                _11336 = _11330;
            }
            bool _11346;
            if (_11336)
            {
                _11346 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11346 = _11336;
            }
            bool _11352;
            if (_11346)
            {
                _11352 = qR_1.w < 0.25f;
            }
            else
            {
                _11352 = _11346;
            }
            bool _11362;
            if (_11352)
            {
                _11362 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11362 = _11352;
            }
            bool _11372;
            if (_11362)
            {
                _11372 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _11372 = _11362;
            }
            if (_11372)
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
                    bool _11408 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _11414;
                    if (_11408)
                    {
                        _11414 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _11414 = _11408;
                    }
                    if (_11414)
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
    uint _4699_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(sunShadowMap, uint(0), _4699_dummy_parameter)));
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
        bool _4770 = any(bool2(tap.x < 0.5f.xx.x, tap.y < 0.5f.xx.y));
        bool _4780;
        if (!_4770)
        {
            float2 _4777 = size - 0.5f.xx;
            _4780 = any(bool2(tap.x > _4777.x, tap.y > _4777.y));
        }
        else
        {
            _4780 = _4770;
        }
        if (_4780)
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
    float _14525;
    if (ambient_extent.w > 0.5f)
    {
        _14525 = ambient_extent.w;
    }
    else
    {
        _14525 = 1.0f;
    }
    float ambScale = _14525;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _14546 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _14557;
    if (!_14546)
    {
        _14557 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _14557 = _14546;
    }
    if (_14557)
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
    bool _14599 = ambient_drift.y <= 0.0f;
    bool _14607;
    if (_14599)
    {
        uint _14604_dummy_parameter;
        _14607 = int2(spvTextureSize(seasonalSurface, uint(0), _14604_dummy_parameter)).x > 1;
    }
    else
    {
        _14607 = _14599;
    }
    float4 _14608;
    if (_14607)
    {
        _14608 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _14608 = 0.0f.xxxx;
    }
    float4 lift = _14608;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_3 = fullPx;
    int2 param_4 = limitPx;
    int param_5 = kind;
    bool param_6 = onSnow;
    float4 param_7 = centre;
    float _14644 = receiverDepth(param_3, param_4, param_5, param_6, param_7);
    centre = param_7;
    float closedCentreDepth = _14644;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _14664 = centre.w < 0.25f;
    bool _14673;
    if (_14664)
    {
        uint _14670_dummy_parameter;
        _14673 = int2(spvTextureSize(simMaskMap, uint(0), _14670_dummy_parameter)).x > 1;
    }
    else
    {
        _14673 = _14664;
    }
    float4 _14674;
    if (_14673)
    {
        _14674 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _14674 = 0.0f.xxxx;
    }
    float4 sim = _14674;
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
            float _14737;
            if (isSprite)
            {
                _14737 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _14737 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _14737;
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
            bool _14811 = leftP.w < 0.75f;
            bool _14819;
            if (_14811)
            {
                _14819 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _14819 = _14811;
            }
            bool _14830;
            if (_14819)
            {
                _14830 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _14830 = _14819;
            }
            bool lOk = _14830;
            bool _14834 = rightP.w < 0.75f;
            bool _14842;
            if (_14834)
            {
                _14842 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _14842 = _14834;
            }
            bool _14853;
            if (_14842)
            {
                _14853 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _14853 = _14842;
            }
            bool rOk = _14853;
            bool _14857 = upP.w < 0.75f;
            bool _14865;
            if (_14857)
            {
                _14865 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _14865 = _14857;
            }
            bool _14876;
            if (_14865)
            {
                _14876 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _14876 = _14865;
            }
            bool uOk = _14876;
            bool _14880 = downP.w < 0.75f;
            bool _14888;
            if (_14880)
            {
                _14888 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _14888 = _14880;
            }
            bool _14899;
            if (_14888)
            {
                _14899 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _14899 = _14888;
            }
            bool dOk = _14899;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _14935 = lOk && rOk;
            bool _14944;
            if (_14935)
            {
                _14944 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _14944 = _14935;
            }
            bool _14951;
            if (_14944)
            {
                _14951 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _14951 = _14944;
            }
            bool xSmooth = _14951;
            bool _14955 = uOk && dOk;
            bool _14964;
            if (_14955)
            {
                _14964 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _14964 = _14955;
            }
            bool _14971;
            if (_14964)
            {
                _14971 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _14971 = _14964;
            }
            bool ySmooth = _14971;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _14978;
            if (xSmooth)
            {
                _14978 = (right - left) * 0.5f;
            }
            else
            {
                float3 _14987;
                if (lOk)
                {
                    _14987 = p - left;
                }
                else
                {
                    float3 _14995;
                    if (rOk)
                    {
                        _14995 = right - p;
                    }
                    else
                    {
                        _14995 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _14987 = _14995;
                }
                _14978 = _14987;
            }
            float3 dx = _14978;
            float3 _15012;
            if (ySmooth)
            {
                _15012 = (down - up) * 0.5f;
            }
            else
            {
                float3 _15021;
                if (uOk)
                {
                    _15021 = p - up;
                }
                else
                {
                    float3 _15029;
                    if (dOk)
                    {
                        _15029 = down - p;
                    }
                    else
                    {
                        _15029 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _15021 = _15029;
                }
                _15012 = _15021;
            }
            float3 dy = _15012;
            float fineStep = max(1.0f, ambScale);
            bool _15051 = (!lOk) && (!rOk);
            bool _15058;
            if (_15051)
            {
                _15058 = _step > (fineStep + 0.5f);
            }
            else
            {
                _15058 = _15051;
            }
            if (_15058)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_13 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_13);
                float2 param_14 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_14);
                bool _15086 = lfP.w < 0.75f;
                bool _15094;
                if (_15086)
                {
                    _15094 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15094 = _15086;
                }
                bool _15105;
                if (_15094)
                {
                    _15105 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _15105 = _15094;
                }
                bool lfOk = _15105;
                bool _15109 = rfP.w < 0.75f;
                bool _15117;
                if (_15109)
                {
                    _15117 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15117 = _15109;
                }
                bool _15128;
                if (_15117)
                {
                    _15128 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _15128 = _15117;
                }
                bool rfOk = _15128;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _15138;
                    if (lfOk && rfOk)
                    {
                        _15138 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _15149;
                        if (lfOk)
                        {
                            _15149 = p - lfP.xyz;
                        }
                        else
                        {
                            _15149 = rfP.xyz - p;
                        }
                        _15138 = _15149;
                    }
                    dx = _15138;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _15170 = (!uOk) && (!dOk);
            bool _15177;
            if (_15170)
            {
                _15177 = _step > (fineStep + 0.5f);
            }
            else
            {
                _15177 = _15170;
            }
            if (_15177)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_15);
                float2 param_16 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_16);
                bool _15204 = ufP.w < 0.75f;
                bool _15212;
                if (_15204)
                {
                    _15212 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15212 = _15204;
                }
                bool _15223;
                if (_15212)
                {
                    _15223 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _15223 = _15212;
                }
                bool ufOk = _15223;
                bool _15227 = dfP.w < 0.75f;
                bool _15235;
                if (_15227)
                {
                    _15235 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15235 = _15227;
                }
                bool _15246;
                if (_15235)
                {
                    _15246 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _15246 = _15235;
                }
                bool dfOk = _15246;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _15257;
                    if (ufOk && dfOk)
                    {
                        _15257 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _15268;
                        if (ufOk)
                        {
                            _15268 = p - ufP.xyz;
                        }
                        else
                        {
                            _15268 = dfP.xyz - p;
                        }
                        _15257 = _15268;
                    }
                    dy = _15257;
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
                bool _15343;
                if (lOk)
                {
                    _15343 = l2P.w < 0.25f;
                }
                else
                {
                    _15343 = lOk;
                }
                bool _15354;
                if (_15343)
                {
                    _15354 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _15354 = _15343;
                }
                bool _15365;
                if (_15354)
                {
                    _15365 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _15365 = _15354;
                }
                bool _15382;
                if (_15365)
                {
                    _15382 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _15382 = _15365;
                }
                bool l2Ok = _15382;
                bool _15390;
                if (rOk)
                {
                    _15390 = r2P.w < 0.25f;
                }
                else
                {
                    _15390 = rOk;
                }
                bool _15401;
                if (_15390)
                {
                    _15401 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _15401 = _15390;
                }
                bool _15412;
                if (_15401)
                {
                    _15412 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _15412 = _15401;
                }
                bool _15429;
                if (_15412)
                {
                    _15429 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _15429 = _15412;
                }
                bool r2Ok = _15429;
                bool _15437;
                if (uOk)
                {
                    _15437 = u2P.w < 0.25f;
                }
                else
                {
                    _15437 = uOk;
                }
                bool _15448;
                if (_15437)
                {
                    _15448 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _15448 = _15437;
                }
                bool _15459;
                if (_15448)
                {
                    _15459 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _15459 = _15448;
                }
                bool _15476;
                if (_15459)
                {
                    _15476 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _15476 = _15459;
                }
                bool u2Ok = _15476;
                bool _15484;
                if (dOk)
                {
                    _15484 = d2P.w < 0.25f;
                }
                else
                {
                    _15484 = dOk;
                }
                bool _15495;
                if (_15484)
                {
                    _15495 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _15495 = _15484;
                }
                bool _15506;
                if (_15495)
                {
                    _15506 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _15506 = _15495;
                }
                bool _15523;
                if (_15506)
                {
                    _15523 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _15523 = _15506;
                }
                bool d2Ok = _15523;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _15546;
                        if (l2Ok)
                        {
                            _15546 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _15546 = 10000.0f;
                        }
                        float errL = _15546;
                        float _15566;
                        if (r2Ok)
                        {
                            _15566 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _15566 = 10000.0f;
                        }
                        float errR = _15566;
                        float3 _15586;
                        if (errR < errL)
                        {
                            float3 _15590;
                            if (r2Ok)
                            {
                                _15590 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _15590 = right - p;
                            }
                            _15586 = _15590;
                        }
                        else
                        {
                            float3 _15604;
                            if (l2Ok)
                            {
                                _15604 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _15604 = p - left;
                            }
                            _15586 = _15604;
                        }
                        dx = _15586;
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
                        float _15639;
                        if (u2Ok)
                        {
                            _15639 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _15639 = 10000.0f;
                        }
                        float errU = _15639;
                        float _15658;
                        if (d2Ok)
                        {
                            _15658 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _15658 = 10000.0f;
                        }
                        float errD = _15658;
                        float3 _15678;
                        if (errD < errU)
                        {
                            float3 _15682;
                            if (d2Ok)
                            {
                                _15682 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _15682 = down - p;
                            }
                            _15678 = _15682;
                        }
                        else
                        {
                            float3 _15696;
                            if (u2Ok)
                            {
                                _15696 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _15696 = p - up;
                            }
                            _15678 = _15696;
                        }
                        dy = _15678;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _15721;
                if (lOk)
                {
                    _15721 = xSmooth || (!rOk);
                }
                else
                {
                    _15721 = lOk;
                }
                bool _15731;
                if (_15721)
                {
                    _15731 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15731 = _15721;
                }
                if (_15731)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _15747;
                if (rOk)
                {
                    _15747 = xSmooth || (!lOk);
                }
                else
                {
                    _15747 = rOk;
                }
                bool _15757;
                if (_15747)
                {
                    _15757 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15757 = _15747;
                }
                if (_15757)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _15773;
                if (uOk)
                {
                    _15773 = ySmooth || (!dOk);
                }
                else
                {
                    _15773 = uOk;
                }
                bool _15783;
                if (_15773)
                {
                    _15783 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15783 = _15773;
                }
                if (_15783)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _15799;
                if (dOk)
                {
                    _15799 = ySmooth || (!uOk);
                }
                else
                {
                    _15799 = dOk;
                }
                bool _15809;
                if (_15799)
                {
                    _15809 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15809 = _15799;
                }
                if (_15809)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _15820 = xSmooth && l2Ok;
                bool _15831;
                if (_15820)
                {
                    _15831 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15831 = _15820;
                }
                if (_15831)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _15843 = xSmooth && r2Ok;
                bool _15853;
                if (_15843)
                {
                    _15853 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15853 = _15843;
                }
                if (_15853)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _15865 = ySmooth && u2Ok;
                bool _15875;
                if (_15865)
                {
                    _15875 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15875 = _15865;
                }
                if (_15875)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _15887 = ySmooth && d2Ok;
                bool _15897;
                if (_15887)
                {
                    _15897 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15897 = _15887;
                }
                if (_15897)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _15921;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _15921 = rawCross / rawLen.xxx;
            }
            else
            {
                _15921 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _15921;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _15958;
            if (centre.w > 0.25f)
            {
                _15958 = n_1;
            }
            else
            {
                float3 param_21 = n_1;
                _15958 = wrappedNormal(param_21);
            }
            normal = _15958;
        }
    }
    uint _15970_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _15970_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _15977;
    if (hasVoxels)
    {
        int2 param_22 = vSize;
        _15977 = voxelAoRows(param_22);
    }
    else
    {
        _15977 = 1;
    }
    int vAoRows = _15977;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _16019;
    if (centre.w < 0.25f)
    {
        _16019 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _16019 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _16019;
    float2 param_23 = p.xy;
    float param_24 = key;
    bool param_25 = centre.w > 0.25f;
    float2 param_26 = ambient_frame.xy;
    float3 here = lotPoint(param_23, param_24, param_25, param_26);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _16061 = ambient_sunLot.w > 0.0f;
        bool _16069;
        if (_16061)
        {
            uint _16066_dummy_parameter;
            _16069 = int2(spvTextureSize(overheadMap, uint(0), _16066_dummy_parameter)).x > 1;
        }
        else
        {
            _16069 = _16061;
        }
        if (_16069)
        {
            float2 param_27 = pixel;
            float gAtHere = groundAt(param_27);
            float _16079;
            if (gAtHere > (-10000.0f))
            {
                float2 param_28 = p.xy;
                float param_29 = gAtHere / 27.7128124237060546875f;
                bool param_30 = true;
                float2 param_31 = ambient_frame.xy;
                _16079 = lotPoint(param_28, param_29, param_30, param_31).z;
            }
            else
            {
                float2 param_32 = here.xy;
                float param_33 = ambient_contact.w;
                _16079 = terrainBaseClamped(param_32, param_33);
            }
            float fallbackBaseZ = _16079;
            float2 param_34 = here.xy;
            float param_35 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_34, param_35);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_36 = pixel;
            bool _16121 = groundAt(param_36) < (-10000.0f);
            bool _16130;
            if (!_16121)
            {
                float2 param_37 = pixel + float2(0.0f, 4.0f);
                _16130 = groundAt(param_37) < (-10000.0f);
            }
            else
            {
                _16130 = _16121;
            }
            float _16131;
            if (_16130)
            {
                _16131 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_38 = pixel;
                float param_39 = p.z;
                _16131 = riseAt(param_38, param_39);
            }
            riseHere = _16131;
        }
    }
    float _16159;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _16159 = 1.0f;
    }
    else
    {
        float2 param_40 = pixel;
        float param_41 = here.z;
        float param_42 = scale;
        _16159 = spriteFlatness(param_40, param_41, param_42);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _16159;
    float4 param_43 = lift;
    float3 snowOffset = snowSurfaceOffset(param_43);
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
    int2 param_44 = hereCell;
    int param_45 = 0;
    float param_46 = here.z;
    float hereBase0 = floorAt(param_44, param_45, param_46);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _16224;
    if (candUpperRow < storiesCount)
    {
        int2 param_47 = hereCell;
        int param_48 = candUpperRow;
        float param_49 = -100.0f;
        _16224 = floorAt(param_47, param_48, param_49);
    }
    else
    {
        _16224 = -100.0f;
    }
    float floor2Z = _16224;
    float _16240;
    if (floor2Z > (-50.0f))
    {
        _16240 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16240 = 0.0f;
    }
    float onLevel2Floor = _16240;
    float _16259;
    if (floor2Z > (-50.0f))
    {
        _16259 = floor2Z;
    }
    else
    {
        float _16267;
        if (candUpperRow < storiesCount)
        {
            _16267 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _16267 = -100.0f;
        }
        _16259 = _16267;
    }
    float seamZ = _16259;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _16285 = builtKind == 1;
    bool _16294;
    if (_16285)
    {
        int2 param_50 = hereCell;
        int param_51 = 1;
        int param_52 = 0;
        _16294 = maskCatAt(param_50, param_51, param_52) != 0;
    }
    else
    {
        _16294 = _16285;
    }
    bool _16303;
    if (_16294)
    {
        _16303 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _16303 = _16294;
    }
    float _16304;
    if (_16303)
    {
        _16304 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16304 = 0.0f;
    }
    float onRaisedFloor = _16304;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _16324 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _16330;
    if (_16324)
    {
        _16330 = centre.w < 0.25f;
    }
    else
    {
        _16330 = _16324;
    }
    bool _16333 = _16330 && (seamZ > (-50.0f));
    bool _16341;
    if (_16333)
    {
        _16341 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _16341 = _16333;
    }
    bool _16349;
    if (_16341)
    {
        _16349 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _16349 = _16341;
    }
    if (_16349)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_53 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_53);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_54 = belowP.xy;
            float param_55 = belowP.z / 27.7128124237060546875f;
            bool param_56 = false;
            float2 param_57 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_54, param_55, param_56, param_57);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_58 = here + float3(0.0f, 0.0f, testDz);
            float2 param_59 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_60 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_61 = 0.0f;
            float3 param_62;
            float2 param_63;
            float _16436 = matchArchWall(param_58, param_59, param_60, param_61, param_62, param_63);
            float3 tmpPos = param_62;
            float2 tmpN = param_63;
            float rimWall = _16436;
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
    uint _16456_dummy_parameter;
    bool _16463 = ((int2(spvTextureSize(simMaskMap, uint(0), _16456_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _16469;
    if (_16463)
    {
        _16469 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _16469 = _16463;
    }
    bool _16475;
    if (_16469)
    {
        _16475 = centre.w < 0.25f;
    }
    else
    {
        _16475 = _16469;
    }
    if (_16475)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _16492 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _16500;
        if (_16492)
        {
            _16500 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _16500 = _16492;
        }
        bool _16508;
        if (_16500)
        {
            _16508 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _16508 = _16500;
        }
        bool _16516;
        if (_16508)
        {
            _16516 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _16516 = _16508;
        }
        if (_16516)
        {
            uint _16522_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _16522_dummy_parameter)));
            bool _16526 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _16533;
            if (_16526)
            {
                _16533 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _16533 = _16526;
            }
            if (_16533)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _16550 = wSelf < 0.99989998340606689453125f;
                bool _16560;
                if (_16550)
                {
                    _16560 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _16560 = _16550;
                }
                if (_16560)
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
        float2 param_64 = p.xy;
        float param_65 = key;
        float2 param_66 = matchedWallN;
        matchedWallPos = builtWallPoint(param_64, param_65, param_66);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _16595 = builtKind == 0;
        bool _16604;
        if (!_16595)
        {
            _16604 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _16604 = _16595;
        }
        bool _16609 = (_16604 && worldSpaceAO) && (!onSnow);
        bool _16615;
        if (_16609)
        {
            _16615 = centre.w < 0.25f;
        }
        else
        {
            _16615 = _16609;
        }
        if (((_16615 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _16632;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _16632 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _16632 = 0.0f;
            }
            float upCheck = _16632;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _16697;
                if (slabRim > 0.5f)
                {
                    _16697 = 0.0f;
                }
                else
                {
                    _16697 = nSurf.x;
                }
                float3 param_67 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_68 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_69 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_70 = _16697;
                float3 param_71;
                float2 param_72;
                float _16710 = matchArchWall(param_67, param_68, param_69, param_70, param_71, param_72);
                matchedWallPos = param_71;
                matchedWallN = param_72;
                archWallMatch = _16710;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _16734;
                    if (slabRim > 0.5f)
                    {
                        _16734 = 0.0f;
                    }
                    else
                    {
                        _16734 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _16734;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_73 = here;
                        int2 param_74 = vSize;
                        int param_75 = vHalfH;
                        float param_76 = vTopMarginHalf;
                        int2 param_77 = vSliceMax;
                        float2 param_78 = lotSz;
                        float param_79 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_73, param_74, param_75, param_76, param_77, param_78, param_79);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _16782 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _16788;
    if (_16782)
    {
        _16788 = centre.w < 0.25f;
    }
    else
    {
        _16788 = _16782;
    }
    bool _16791 = _16788 && (onLevel2Floor < 0.25f);
    bool _16797;
    if (_16791)
    {
        _16797 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16797 = _16791;
    }
    bool _16801 = _16797 && (riseHere > 108.0f);
    bool _16808;
    if (_16801)
    {
        float3 param_80 = here;
        _16808 = indoors(param_80) < 0.20000000298023223876953125f;
    }
    else
    {
        _16808 = _16801;
    }
    float _16809;
    if (_16808)
    {
        _16809 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _16809 = 0.0f;
    }
    float highRoof = _16809;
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
    bool _16853 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _16870;
    if (_16853)
    {
        bool _16858 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _16869;
        if (!_16858)
        {
            bool _16868;
            if (onSnow)
            {
                _16868 = ambient_contact.y > 0.0f;
            }
            else
            {
                _16868 = onSnow;
            }
            _16869 = _16868;
        }
        else
        {
            _16869 = _16858;
        }
        _16870 = _16869;
    }
    else
    {
        _16870 = _16853;
    }
    if (_16870)
    {
        float3 param_81 = here;
        wallFloor = floorWallAO(param_81);
        bool _16877 = !onSnow;
        bool _16883;
        if (_16877)
        {
            _16883 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _16883 = _16877;
        }
        if (_16883)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float simContact = 0.0f;
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _16911 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _16931;
        if (_16911)
        {
            bool _16916 = ambient_contact.y > 0.0f;
            bool _16930;
            if (!_16916)
            {
                bool _16923 = (!onSnow) && hasVoxels;
                bool _16929;
                if (_16923)
                {
                    _16929 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _16929 = _16923;
                }
                _16930 = _16929;
            }
            else
            {
                _16930 = _16916;
            }
            _16931 = _16930;
        }
        else
        {
            _16931 = _16911;
        }
        if (_16931)
        {
            float3 param_82 = here - snowOffset;
            simContact = simFootAO(param_82);
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_83 = here;
                float param_84 = simContact;
                int param_85 = levelRow;
                int2 param_86 = vSize;
                float param_87;
                float _16958 = voxelGroundAO(param_83, param_84, param_85, param_86, param_87);
                voxelContact = param_87;
                float voxelHemi = _16958;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_88 = here;
                    float param_89 = scale;
                    float param_90;
                    float _16996 = offLotGroundAO(param_88, param_89, param_90);
                    offContact = param_90;
                    float offHemi = _16996;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _17009 = !onSnow;
                bool _17015;
                if (_17009)
                {
                    _17015 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _17015 = _17009;
                }
                if (_17015)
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
                    uint _17063_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(contactMap, uint(0), _17063_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _17176;
                    float _17184;
                    float _17192;
                    int2 _17211;
                    int2 _17217;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _17111 = (qb.x + 1) < 0;
                            bool _17119;
                            if (!_17111)
                            {
                                _17119 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _17119 = _17111;
                            }
                            bool _17128;
                            if (!_17119)
                            {
                                _17128 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _17128 = _17119;
                            }
                            bool _17137;
                            if (!_17128)
                            {
                                _17137 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _17137 = _17128;
                            }
                            if (_17137)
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
                                    _17176 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17184 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _17192 = g.z;
                                        }
                                        else
                                        {
                                            _17192 = g.w;
                                        }
                                        _17184 = _17192;
                                    }
                                    _17176 = _17184;
                                }
                                float stored = _17176;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _17211 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17217 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _17223 = (k == 2).xx;
                                        _17217 = int2(_17223.x ? int2(1, 0).x : int2(0, 0).x, _17223.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _17211 = _17217;
                                }
                                int2 qo = _17211;
                                int2 texel = qb + qo;
                                bool _17233 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _17241;
                                if (!_17233)
                                {
                                    _17241 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _17241 = _17233;
                                }
                                if (_17241)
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
                    uint _17299_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _17299_dummy_parameter)));
                    float2 hCenter = (here.xy + ambient_frame.w.xx) * ambient_frame.z;
                    float over = ((0.5f - heightMap.Sample(_heightMap_sampler, hCenter / gridSize).x) * 128.0f) - here.z;
                    float under = smoothstep(0.20000000298023223876953125f, 0.4000000059604644775390625f, over) * (1.0f - smoothstep(2.0f, 2.599999904632568359375f, over));
                    contact = 1.0f - (ambient_contact.y * clamp(feet + (0.3499999940395355224609375f * under), 0.0f, 1.0f));
                }
            }
        }
    }
    else
    {
        bool _17341 = onGround > 0.0f;
        bool _17347;
        if (_17341)
        {
            _17347 = ambient_contact.y > 0.0f;
        }
        else
        {
            _17347 = _17341;
        }
        if (_17347)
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
                    bool _17415 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _17424;
                    if (!_17415)
                    {
                        _17424 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _17424 = _17415;
                    }
                    bool _17433;
                    if (!_17424)
                    {
                        _17433 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _17433 = _17424;
                    }
                    if (_17433)
                    {
                        break;
                    }
                    float2 param_91 = samplePixel;
                    float4 q = positionAt(param_91);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_92 = samplePixel;
                    float param_93 = q.z;
                    float rise = riseAt(param_92, param_93);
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
    float2 _17537;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _17537 = normalize(nLot.xy);
    }
    else
    {
        _17537 = 0.0f.xx;
    }
    float2 horizN = _17537;
    float gableWall = 0.0f;
    bool _17554 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _17560;
    if (_17554)
    {
        _17560 = centre.w < 0.25f;
    }
    else
    {
        _17560 = _17554;
    }
    bool _17569 = ((_17560 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _17575;
    if (_17569)
    {
        _17575 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17575 = _17569;
    }
    bool _17579 = _17575 && (riseHere > 102.0f);
    bool _17586;
    if (_17579)
    {
        float3 param_94 = here;
        _17586 = indoors(param_94) < 0.20000000298023223876953125f;
    }
    else
    {
        _17586 = _17579;
    }
    if (_17586)
    {
        float upAbs = abs(nUp);
        bool _17593 = upAbs < 0.319999992847442626953125f;
        bool _17600;
        if (_17593)
        {
            _17600 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _17600 = _17593;
        }
        if (_17600)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_95 = here;
                int2 param_96 = vSize;
                int param_97 = vHalfH;
                float param_98 = vTopMarginHalf;
                int2 param_99 = vSliceMax;
                float2 param_100 = lotSz;
                float param_101 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_95, param_96, param_97, param_98, param_99, param_100, param_101);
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
            float3 param_102 = wallViewN;
            normal = normalize(lerp(normal, wrappedNormal(param_102), archWallMatch.xxx));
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
        float3 param_103 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_103);
    }
    float2 param_104 = hereSurf.xy;
    float param_105 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_104, param_105);
    float vertSkyLift = 1.0f;
    bool _17789 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _17795;
    if (_17789)
    {
        _17795 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17795 = _17789;
    }
    if (_17795)
    {
        float3 _17805;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_106 = p.xy;
            float param_107 = pSmooth.z / 27.7128124237060546875f;
            bool param_108 = false;
            float2 param_109 = ambient_frame.xy;
            _17805 = lotPoint(param_106, param_107, param_108, param_109);
        }
        else
        {
            _17805 = hereSurf;
        }
        float3 hereWall = _17805;
        float2 param_110 = hereWall.xy;
        float param_111 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_110, param_111);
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
        float _17905;
        if (worldSpaceAO)
        {
            float3 param_112 = hereWall;
            float2 param_113 = horizN;
            _17905 = wallCornerAO(param_112, param_113);
        }
        else
        {
            _17905 = 0.0f;
        }
        float cornerOcc = _17905;
        if (worldSpaceAO && (builtKind == 2))
        {
            float3 param_114 = here;
            float2 param_115 = horizN;
            float param_116 = hereWall.z - wallRelZ;
            cornerOcc = max(cornerOcc, foundationFenceAO(param_114, param_115, param_116));
        }
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _17951;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_117 = hereWall;
            float2 param_118 = horizN;
            float param_119 = wallFloorZ;
            int2 param_120 = vSize;
            int param_121 = vHalfH;
            float param_122 = vTopMarginHalf;
            int2 param_123 = vSliceMax;
            float2 param_124 = lotSz;
            _17951 = voxelWallAO(param_117, param_118, param_119, param_120, param_121, param_122, param_123, param_124) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _17951 = 0.0f;
        }
        float staticWallOcc = _17951;
        float _17979;
        if (worldSpaceAO)
        {
            float3 param_125 = hereWall;
            float2 param_126 = horizN;
            _17979 = simWallProximityAO(param_125, param_126) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _17979 = 0.0f;
        }
        float simWallOcc = _17979;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _18047 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _18053;
    if (_18047)
    {
        _18053 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18053 = _18047;
    }
    if (_18053)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _18064_dummy_parameter;
        float _18067;
        if (int2(spvTextureSize(objectAoMap, uint(0), _18064_dummy_parameter)).x > 1)
        {
            _18067 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _18067 = 0.0f;
        }
        float creviceOcc = _18067;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_127 = fineScene;
        float param_128 = pSmooth.z / 27.7128124237060546875f;
        bool param_129 = false;
        float2 param_130 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_127, param_128, param_129, param_130);
        float2 param_131 = hereObj.xy;
        float param_132 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_131, param_132);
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
            bool _18167;
            if (hasVoxels)
            {
                _18167 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _18167 = hasVoxels;
            }
            bool _18175;
            if (_18167)
            {
                _18175 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _18175 = _18167;
            }
            if (_18175)
            {
                float2 param_133 = hereObj.xy;
                int param_134 = spriteRow;
                int2 param_135 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_133, param_134, param_135);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_136 = hereObj;
        int param_137 = spriteRow;
        float param_138 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_136, param_137, param_138) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _18250 = ambient_sunLot.w > 0.0f;
    bool _18256;
    if (_18250)
    {
        _18256 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18256 = _18250;
    }
    bool _18264;
    if (_18256)
    {
        uint _18261_dummy_parameter;
        _18264 = int2(spvTextureSize(sunShadowMap, uint(0), _18261_dummy_parameter)).x > 1;
    }
    else
    {
        _18264 = _18256;
    }
    if (_18264)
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
    float3 _18361;
    if (centre.w > 0.25f)
    {
        _18361 = nSurf;
    }
    else
    {
        _18361 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _18361;
    bool _18374 = lampCount > 0;
    bool _18380;
    if (_18374)
    {
        _18380 = centre.w > 0.25f;
    }
    else
    {
        _18380 = _18374;
    }
    if ((_18380 && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_139 = pixel;
        float3 param_140 = lampNormal;
        lampNormal = groundLampNormal(param_139, param_140);
    }
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _18404 = lampCount > 0;
    bool _18417;
    if (_18404)
    {
        bool _18409 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _18416;
        if (!_18409)
        {
            _18416 = ambient_extent.z > 5.5f;
        }
        else
        {
            _18416 = _18409;
        }
        _18417 = _18416;
    }
    else
    {
        _18417 = _18404;
    }
    if (_18417)
    {
        float2 param_141 = pixel;
        uint2 candidates = lampsAt(param_141);
        float _18517;
        float _18572;
        float _18613;
        while ((candidates.x | candidates.y) != 0u)
        {
            uint2 param_142 = candidates;
            int _18438 = nextLamp(param_142);
            candidates = param_142;
            int index = _18438;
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
                _18517 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _18517 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _18517;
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
                _18572 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _18572 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _18572;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _18608 = ambient_extent.z < 0.5f;
            bool _18624;
            if (_18608)
            {
                if (isFire)
                {
                    _18613 = fireGainEst;
                }
                else
                {
                    _18613 = ambient_lamp.z;
                }
                _18624 = (rawContrib * _18613) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _18624 = _18608;
            }
            if (_18624)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_143 = lamp.xy;
                float param_144 = lamp.z;
                bool param_145 = false;
                float2 param_146 = ambient_frame.xy;
                lampLot = lotPoint(param_143, param_144, param_145, param_146);
                bool _18646 = roofCalm > 0.20000000298023223876953125f;
                bool _18661;
                if (!_18646)
                {
                    bool _18651 = inside < 0.25f;
                    bool _18660;
                    if (_18651)
                    {
                        _18660 = hereSurf.z > (lampLot.z + 1.0f);
                    }
                    else
                    {
                        _18660 = _18651;
                    }
                    _18661 = _18660;
                }
                else
                {
                    _18661 = _18646;
                }
                bool _18668;
                if (_18661)
                {
                    float3 param_147 = lampLot;
                    _18668 = indoors(param_147) > 0.25f;
                }
                else
                {
                    _18668 = _18661;
                }
                if (_18668)
                {
                    continue;
                }
                float3 param_148 = hereSurf;
                float3 param_149 = lampLot;
                float param_150 = onFlatFloor;
                sameSide = lampFloorVis(param_148, param_149, param_150);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_151 = hereSurf;
                float3 param_152 = lampLot;
                float param_153 = onFlatFloor;
                float2 param_154 = horizN;
                sameSide *= lampWallVis(param_151, param_152, param_153, param_154);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
            }
            bool3 _18703 = isFire.xxx;
            roomGlow += (float3(_18703.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _18703.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _18703.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((strength * win) * win) * sameSide) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, rawContrib * sameSide)));
            float contrib = rawContrib * sameSide;
            if (contrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            falloff *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff) * sameSide, 0.0f, 1.0f));
            float3 param_155 = hereSurf;
            float3 param_156 = snowOffset;
            float3 param_157 = lampLot;
            float param_158 = onFlatFloor;
            float param_159 = isVertical;
            float param_160 = nUp;
            float2 param_161 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
            bool param_162 = isFire;
            float param_163 = onDynamicSim;
            float open = lampMarch(param_155, param_156, param_157, param_158, param_159, param_160, param_161, param_162, param_163);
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
    float _18824;
    if (ambient_tone.w >= 0.0f)
    {
        _18824 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _18824 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _18824;
    float param_164 = dayProgress;
    float3 param_165;
    float3 param_166;
    float3 param_167;
    dayPalette(param_164, param_165, param_166, param_167);
    float3 warmSun = param_165;
    float3 coolShade = param_166;
    float3 dayWindowColor = param_167;
    float3 moonWindowColor = float3(0.680000007152557373046875f, 0.819999992847442626953125f, 1.17999994754791259765625f);
    float3 windowColor = lerp(dayWindowColor, moonWindowColor, smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, nightFactor).xxx);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_168 = lampLight * ambient_lamp.z;
    float param_169 = -lift.z;
    float3 lamps = snowLampLight(param_168, param_169);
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
    float _18957;
    if (hasObjectGTAO)
    {
        _18957 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _18957 = 1.0f;
    }
    float bentSunOcc = _18957;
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
    bool _19105 = !onSnow;
    bool _19114;
    if (_19105)
    {
        uint _19111_dummy_parameter;
        _19114 = int2(spvTextureSize(sceneColorMap, uint(0), _19111_dummy_parameter)).x > 1;
    }
    else
    {
        _19114 = _19105;
    }
    if (_19114)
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
    float3 _19157;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_170 = occlusion;
        float3 param_171 = bounceAlbedo;
        _19157 = lerp(occlusion.xxx, multiBounceAO(param_170, param_171), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _19157 = occlusion.xxx;
    }
    float3 mbOcc = _19157;
    bool _19183 = ((builtKind != 3) && (!onSnow)) && worldSpaceAO;
    bool _19189;
    if (_19183)
    {
        _19189 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _19189 = _19183;
    }
    float3 _19190;
    if (_19189)
    {
        float3 param_172 = hereSurf;
        float2 param_173 = horizN;
        float2 param_174 = nLot.xy;
        float param_175 = isVertical;
        float param_176 = onFlatFloor;
        float param_177 = onDynamicSim;
        int param_178 = storiesCount;
        _19190 = gatherRoomBounceGI(param_172, param_173, param_174, param_175, param_176, param_177, param_178);
    }
    else
    {
        _19190 = 0.0f.xxx;
    }
    float3 roomBounceGI = _19190;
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
    float _19396;
    if (dayProgress < 0.5f)
    {
        _19396 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _19396 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _19396;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.62999999523162841796875f, 0.910000026226043701171875f, 1.7200000286102294921875f);
    float3 moonShade = float3(0.5099999904632568359375f, 0.810000002384185791015625f, 1.7799999713897705078125f);
    float3 moon = lerp(moonShade, moonLit, skyVisibility.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    float _19476;
    if (ambient_skyExtra.x > 0.5f)
    {
        _19476 = 0.0f;
    }
    else
    {
        _19476 = ambient_weather.y * outdoor;
    }
    float rawWet = _19476;
    bool _19487 = rawWet > 0.0f;
    bool _19493;
    if (_19487)
    {
        _19493 = ambient_clouds.y > 0.5f;
    }
    else
    {
        _19493 = _19487;
    }
    bool _19499;
    if (_19493)
    {
        _19499 = centre.w > 0.25f;
    }
    else
    {
        _19499 = _19493;
    }
    bool _19502 = _19499 && (onGround > 0.5f);
    bool _19509;
    if (_19502)
    {
        float2 param_179 = here.xy;
        _19509 = pavedGround(param_179);
    }
    else
    {
        _19509 = _19502;
    }
    bool wetPaving = _19509;
    float reflectedWindow = 0.0f;
    float2 spill = 0.0f.xx;
    bool _19522 = (((builtKind < 2) && (onDynamicSim < 0.5f)) && (roofCalm < 0.5f)) && (nightFactor > 0.0500000007450580596923828125f);
    bool _19528;
    if (_19522)
    {
        _19528 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _19528 = _19522;
    }
    if (_19528 && (lampCount > 0))
    {
        if (onGround > 0.5f)
        {
            float3 param_180 = hereSurf;
            bool param_181 = wetPaving;
            float param_182;
            float2 _19543 = windowGroundLight(param_180, param_181, param_182);
            reflectedWindow = param_182;
            spill = _19543;
            float3 spillColor = lerp(float3(1.0f, 0.64999997615814208984375f, 0.300000011920928955078125f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
            light += (spillColor * (((lerp(0.449999988079071044921875f, 1.0f, occlusion) * 0.86000001430511474609375f) * nightFactor) * spill.x));
        }
        else
        {
            if ((((ambient_clouds.y > 0.5f) && (builtKind == 0)) && (onFlatFloor < 0.5f)) && (riseHere > 8.0f))
            {
                float3 param_183 = hereSurf;
                int2 param_184 = fullPx;
                int2 param_185 = limitPx;
                float rim = windowRim(param_183, param_184, param_185);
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
    float3 param_186 = here;
    float wet = rawWet * architecturalExposure(param_186);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _19653 = centre.w < 0.25f;
        bool _19659;
        if (_19653)
        {
            _19659 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _19659 = _19653;
        }
        bool _19671;
        if (_19659)
        {
            float2 param_187 = pixel;
            float3 param_188 = p;
            float3 param_189 = here;
            float3 param_190 = nSurf;
            _19671 = isRainRoofPixel(param_187, param_188, param_189, param_190);
        }
        else
        {
            _19671 = _19659;
        }
        bool onRoof = _19671;
        if (onRoof)
        {
            float3 param_191 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_191);
            float2 param_192 = here.xy;
            float2 source = lotSource(param_192);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_193 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_194 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_195 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_193)) + (0.300000011920928955078125f * smoothNoise(param_194))) + (0.1500000059604644775390625f * smoothNoise(param_195));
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
                    float2 param_196 = here.xy;
                    float2 source_1 = lotSource(param_196);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_197 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_198 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_199 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_197)) + (0.3300000131130218505859375f * smoothNoise(param_198))) + (0.1500000059604644775390625f * smoothNoise(param_199));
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
                        float2 param_200 = here.xy;
                        float3 param_201 = surfaceColor;
                        float param_202 = (reflectedWindow * nightFactor) * standing;
                        light += wetWindowLight(param_200, param_201, param_202);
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
            float3 param_203 = light;
            float3 param_204 = surfaceColor;
            float3 param_205 = here;
            float param_206 = max(0.0f, riseHere / 40.0f);
            float param_207 = skyVisibility;
            float param_208 = outdoor * (1.0f - lampShare);
            light = outdoorAir(param_203, param_204, param_205, param_206, param_207, param_208);
        }
        float strength_1 = shaftStrength();
        if (((((strength_1 > 0.00999999977648258209228515625f) && (inside > 0.800000011920928955078125f)) && (roofCalm < 0.100000001490116119384765625f)) && (onDynamicSim < 0.100000001490116119384765625f)) && (isVertical < 0.5f))
        {
            int2 param_209 = hereCell;
            float param_210 = here.z;
            float param_211 = ambient_contact.w;
            float param_212 = 0.100000001490116119384765625f;
            int row = storyRowAt(param_209, param_210, param_211, param_212);
            int2 param_213 = hereCell;
            int param_214 = row;
            float param_215 = hereBase0 + (float(row) * 2.9500000476837158203125f);
            float base_1 = floorAt(param_213, param_214, param_215);
            float3 param_216 = here;
            float param_217 = base_1;
            int param_218 = row;
            float beam = windowShaft(param_216, param_217, param_218) * strength_1;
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
