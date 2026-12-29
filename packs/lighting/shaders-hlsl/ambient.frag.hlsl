static const float _13296[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _13389[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _13726[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _13823[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
    uint _11581_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _11581_dummy_parameter));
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
    uint _11672_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _11672_dummy_parameter)));
    float occ = 0.0f;
    float _11686;
    float _11694;
    float _11703;
    int2 _11800;
    int2 _11807;
    float2 _11821;
    float2 _11830;
    float2 _11839;
    float2 _11880;
    float2 _11889;
    float2 _11898;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _11686 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _11694 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _11703 = u.y;
                }
                else
                {
                    _11703 = 1.0f - u.y;
                }
                _11694 = _11703;
            }
            _11686 = _11694;
        }
        float dist = _11686;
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
                _11800 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _11807 = int2(1, 0);
                }
                else
                {
                    bool2 _11814 = (d == 2).xx;
                    _11807 = int2(_11814.x ? int2(0, -1).x : int2(0, 1).x, _11814.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _11800 = _11807;
            }
            int2 _step = _11800;
            if (d == 0)
            {
                _11821 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11830 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _11839 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _11839 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _11830 = _11839;
                }
                _11821 = _11830;
            }
            float2 nbrU = _11821;
            int2 param_21 = cell + _step;
            int param_22 = row;
            float2 param_23 = nbrU;
            int rNbr = effectiveRoomAt(param_21, param_22, param_23);
            bool _11864 = rHere == rNbr;
            bool _11873;
            if (!_11864)
            {
                _11873 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _11873 = _11864;
            }
            if (_11873)
            {
                continue;
            }
            if (d == 0)
            {
                _11880 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11889 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _11898 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _11898 = float2(u.x, 1.0f);
                    }
                    _11889 = _11898;
                }
                _11880 = _11889;
            }
            float2 edgeLocal = _11880;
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
                float _12171;
                if (part <= 2)
                {
                    _12171 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _12171 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _12171;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _12198;
                    if (part <= 2)
                    {
                        _12198 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _12198 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _12198;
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
    bool _13163 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13173;
    if (!_13163)
    {
        _13173 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13173 = _13163;
    }
    bool _13183;
    if (!_13173)
    {
        _13183 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13183 = _13173;
    }
    bool _13193;
    if (!_13183)
    {
        _13193 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13193 = _13183;
    }
    if (_13193)
    {
        return 0.0f;
    }
    uint _13200_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13200_dummy_parameter)));
    bool _13205 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _13215;
    if (!_13205)
    {
        float2 _13212 = wSize - 8.0f.xx;
        _13215 = any(bool2(wpC.x >= _13212.x, wpC.y >= _13212.y));
    }
    else
    {
        _13215 = _13205;
    }
    if (_13215)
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
        float wy = _13296[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.0500000007450580596923828125f), here.z + 0.054999999701976776123046875f);
            float3 param_2 = q;
            float param_3 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param_2, param_3) * (_13296[ix + 2] * wy));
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
    bool _12969 = p.x < (-0.5f);
    bool _12976;
    if (!_12969)
    {
        _12976 = p.y < (-0.5f);
    }
    else
    {
        _12976 = _12969;
    }
    bool _12985;
    if (!_12976)
    {
        _12985 = p.x >= float(aoSize);
    }
    else
    {
        _12985 = _12976;
    }
    bool _12994;
    if (!_12985)
    {
        _12994 = p.y >= float(aoSize);
    }
    else
    {
        _12994 = _12985;
    }
    if (_12994)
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
        float sy = ambient_view.y + ((snapScene.y + _13389[r]) * scale);
        bool _13400 = sy < 0.0f;
        bool _13409;
        if (!_13400)
        {
            _13409 = sy > float(limit.y);
        }
        else
        {
            _13409 = _13400;
        }
        if (_13409)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _13438 = sx < 0.0f;
            bool _13447;
            if (!_13438)
            {
                _13447 = sx > float(limit.x);
            }
            else
            {
                _13447 = _13438;
            }
            if (_13447)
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
    int2 _12536;
    int2 _12542;
    float2 _12569;
    float2 _12576;
    float2 _12587;
    float2 _12603;
    float2 _12614;
    float2 _12621;
    float2 _12655;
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
                    _12536 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _12542 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _12548 = (d == 2).xx;
                        _12542 = int2(_12548.x ? int2(0, -1).x : int2(0, 1).x, _12548.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _12536 = _12542;
                }
                int2 _step = _12536;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _12569 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _12576 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12587 = cMin;
                        }
                        else
                        {
                            _12587 = float2(cMin.x, cMax.y);
                        }
                        _12576 = _12587;
                    }
                    _12569 = _12576;
                }
                float2 segA = _12569;
                if (d == 0)
                {
                    _12603 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _12614 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12621 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _12621 = cMax;
                        }
                        _12614 = _12621;
                    }
                    _12603 = _12614;
                }
                float2 segB = _12603;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _12655 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _12655 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _12655;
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
    float _13802;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _13726[i];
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
            _13802 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _13802 = 0.0f;
        }
        float occ = _13802;
        sum += (occ * _13823[i]);
        wSum += _13823[i];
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
    bool _13887 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13897;
    if (!_13887)
    {
        _13897 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13897 = _13887;
    }
    bool _13907;
    if (!_13897)
    {
        _13907 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13907 = _13897;
    }
    bool _13917;
    if (!_13907)
    {
        _13917 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13917 = _13907;
    }
    if (_13917)
    {
        return 0.0f;
    }
    uint _13924_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13924_dummy_parameter)));
    bool _13929 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _13939;
    if (!_13929)
    {
        float2 _13936 = wSize - 6.0f.xx;
        _13939 = any(bool2(wp.x >= _13936.x, wp.y >= _13936.y));
    }
    else
    {
        _13939 = _13929;
    }
    if (_13939)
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
    float _12341;
    float _12349;
    float _12358;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _12341 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _12349 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _12358 = u.y;
                }
                else
                {
                    _12358 = 1.0f - u.y;
                }
                _12349 = _12358;
            }
            _12341 = _12349;
        }
        float dist = _12341;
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
    float2 _7166;
    if (part == 1)
    {
        _7166 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _7172;
        if (part == 2)
        {
            _7172 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _7178 = (part == 3).xx;
            _7172 = float2(_7178.x ? (-1.0f).xx.x : 1.0f.xx.x, _7178.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _7166 = _7172;
    }
    float2 toward = _7166;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _7199 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_7199.x ? here.x : lampLot.x, _7199.y ? here.y : lampLot.y, _7199.z ? here.z : lampLot.z);
    bool3 _7209 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_7209.x ? lampLot.x : here.x, _7209.y ? lampLot.y : here.y, _7209.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _7223 = depth < 0.0599999986588954925537109375f;
    bool _7232;
    if (!_7223)
    {
        _7232 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _7232 = _7223;
    }
    if (_7232)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _7262;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _7262 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _7262 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _7262) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _7289 = (slab.z & 8) == 0;
    bool _7305;
    if (!_7289)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _7305 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _7305 = _7289;
    }
    bool _7320;
    if (!_7305)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _7320 = !inCellPart(param_5, param_6);
    }
    else
    {
        _7320 = _7305;
    }
    if (_7320)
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
    float _7491;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _7450 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _7457;
        if (_7450)
        {
            _7457 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7457 = _7450;
        }
        bool between = _7457;
        bool _7460 = onFlatFloor > 0.5f;
        bool _7469;
        if (_7460)
        {
            _7469 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _7469 = _7460;
        }
        bool _7478;
        if (_7469)
        {
            _7478 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7478 = _7469;
        }
        bool underReceiverFloor = _7478;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _7491 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _7491 = 1.0f;
        }
        float t = _7491;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _7538 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _7545;
        if (_7538)
        {
            _7545 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7545 = _7538;
        }
        bool slabBetween = _7545;
        bool _7548 = onFlatFloor > 0.5f;
        bool _7556;
        if (_7548)
        {
            _7556 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _7556 = _7548;
        }
        bool _7565;
        if (_7556)
        {
            _7565 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7565 = _7556;
        }
        bool slabUnderFloor = _7565;
        bool _7568 = slabBetween || slabUnderFloor;
        bool _7574;
        if (_7568)
        {
            _7574 = slab.y != 0;
        }
        else
        {
            _7574 = _7568;
        }
        bool _7587;
        if (_7574)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _7587 = inCellPart(param_14, param_15);
        }
        else
        {
            _7587 = _7574;
        }
        if (_7587)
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
    uint _7631_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _7631_dummy_parameter));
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
    float _7785;
    int _7841;
    float _7862;
    float _7885;
    float _7961;
    int2 _8033;
    float _8089;
    float2 _8127;
    float _8188;
    for (int i = 0; i < 28; i++)
    {
        bool _7725 = cell.x < 0;
        bool _7731;
        if (_7725)
        {
            _7731 = stepDir.x <= 0;
        }
        else
        {
            _7731 = _7725;
        }
        bool _7746;
        if (!_7731)
        {
            bool _7739 = cell.x >= maskTexSize.x;
            bool _7745;
            if (_7739)
            {
                _7745 = stepDir.x >= 0;
            }
            else
            {
                _7745 = _7739;
            }
            _7746 = _7745;
        }
        else
        {
            _7746 = _7731;
        }
        bool _7759;
        if (!_7746)
        {
            bool _7752 = cell.y < 0;
            bool _7758;
            if (_7752)
            {
                _7758 = stepDir.y <= 0;
            }
            else
            {
                _7758 = _7752;
            }
            _7759 = _7758;
        }
        else
        {
            _7759 = _7746;
        }
        bool _7773;
        if (!_7759)
        {
            bool _7766 = cell.y >= maskBandH;
            bool _7772;
            if (_7766)
            {
                _7772 = stepDir.y >= 0;
            }
            else
            {
                _7772 = _7766;
            }
            _7773 = _7772;
        }
        else
        {
            _7773 = _7759;
        }
        if (_7773)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _7785 = next.x;
        }
        else
        {
            _7785 = next.y;
        }
        float t = _7785;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _7841 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _7841 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _7841 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _7862 = direction.x - direction.y;
                }
                else
                {
                    _7862 = direction.x + direction.y;
                }
                float denom = _7862;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _7885 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _7885 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _7885;
                    bool _7925 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _7932;
                    if (_7925)
                    {
                        _7932 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _7932 = _7925;
                    }
                    if (_7932)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _7948 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _7955;
                        if (_7948)
                        {
                            _7955 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _7955 = _7948;
                        }
                        if (_7955)
                        {
                            if (rowCell == 0)
                            {
                                _7961 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _7961 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _7961;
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
            _8033 = int2(stepDir.x, 0);
        }
        else
        {
            _8033 = int2(0, stepDir.y);
        }
        int2 to = cell + _8033;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _8059 = t > 0.02999999932944774627685546875f;
        bool _8069;
        if (_8059)
        {
            _8069 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _8069 = _8059;
        }
        bool _8076;
        if (_8069)
        {
            _8076 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _8076 = _8069;
        }
        if (_8076)
        {
            float zCross = here.z + (t * rise);
            if (cellCode0 != 0)
            {
                _8089 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            }
            else
            {
                _8089 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
            }
            float base0 = _8089;
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _8127 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _8127 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _8127;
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
            bool _8174 = roomA != roomB;
            bool _8182;
            if (_8174)
            {
                _8182 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _8182 = _8174;
            }
            if (_8182)
            {
                if (row == 0)
                {
                    _8188 = base0;
                }
                else
                {
                    int2 param_27 = to;
                    int param_28 = row;
                    float param_29 = base0 + (float(row) * 2.9500000476837158203125f);
                    int2 param_30 = cell;
                    int param_31 = row;
                    float param_32 = floorAt(param_27, param_28, param_29);
                    _8188 = floorAt(param_30, param_31, param_32);
                }
                float floorH_1 = _8188;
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
    float2 _6922 = (-marginPx).xx;
    bool _6924 = any(bool2(op0Mid.x < _6922.x, op0Mid.y < _6922.y));
    bool _6936;
    if (!_6924)
    {
        _6936 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _6936 = _6924;
    }
    bool _6947;
    if (!_6936)
    {
        _6947 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _6947 = _6936;
    }
    if (_6947)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _6988 = (-marginPx).xx;
    bool _6990 = any(bool2(op1Mid.x < _6988.x, op1Mid.y < _6988.y));
    bool _7002;
    if (!_6990)
    {
        _7002 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _7002 = _6990;
    }
    bool _7013;
    if (!_7002)
    {
        _7013 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _7013 = _7002;
    }
    if (_7013)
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
    float3 _7101[4] = { -offA, -offB, offB, offA };
    float3 offsets[4] = _7101;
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
        float4 _7150 = min(laneLit, (1.0f - occ).xxxx);
        int4 _7153 = i.xxxx;
        bool4 _7154 = bool4(int4(0, 1, 2, 3).x == _7153.x, int4(0, 1, 2, 3).y == _7153.y, int4(0, 1, 2, 3).z == _7153.z, int4(0, 1, 2, 3).w == _7153.w);
        laneLit = float4(_7154.x ? _7150.x : laneLit.x, _7154.y ? _7150.y : laneLit.y, _7154.z ? _7150.z : laneLit.z, _7154.w ? _7150.w : laneLit.w);
    }
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _6553 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6563;
    if (!_6553)
    {
        float2 _6560 = wSize - 0.5f.xx;
        _6563 = any(bool2(wp.x >= _6560.x, wp.y >= _6560.y));
    }
    else
    {
        _6563 = _6553;
    }
    if (_6563)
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
    bool _6705 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _6716;
    if (!_6705)
    {
        _6716 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _6716 = _6705;
    }
    bool _6727;
    if (!_6716)
    {
        _6727 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _6727 = _6716;
    }
    bool _6738;
    if (!_6727)
    {
        _6738 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _6738 = _6727;
    }
    if (_6738)
    {
        return;
    }
    bool _6746 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _6756;
    if (!_6746)
    {
        float2 _6753 = wSize + 3.0f.xx;
        _6756 = any(bool2(wpMid.x >= _6753.x, wpMid.y >= _6753.y));
    }
    else
    {
        _6756 = _6746;
    }
    if (_6756)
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
    uint _8375_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8375_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _8385_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8385_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _8399_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8399_dummy_parameter)));
    int _8403;
    if (hasVoxels)
    {
        int2 param = vSize;
        _8403 = voxelAoRows(param);
    }
    else
    {
        _8403 = 1;
    }
    int vAoRows = _8403;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    uint _8422_dummy_parameter;
    int columnSize = int2(spvTextureSize(contactMap, uint(0), _8422_dummy_parameter)).x;
    bool hasColBounds = hasVoxels && (columnSize > 1);
    int2 cachedColumn = int2(-1, -1);
    int4 cachedBounds = int4(0, 0, 0, 0);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _8473;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8473 = rayProj / projLen.xx;
    }
    else
    {
        _8473 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _8473;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _8539;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8539 = outDir.xy / horizLen.xx;
    }
    else
    {
        _8539 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _8539;
    float2 _8552;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8552 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _8552 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _8552;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _8580 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_8580.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _8580.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _8580.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _8597 = ambient_shadowView.w > 0.5f;
    bool _8605;
    if (_8597)
    {
        _8605 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _8605 = _8597;
    }
    if (_8605)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _8653 = segMax.x >= ambient_dynShadowBounds.x;
        bool _8661;
        if (_8653)
        {
            _8661 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _8661 = _8653;
        }
        bool _8669;
        if (_8661)
        {
            _8669 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _8669 = _8661;
        }
        bool _8677;
        if (_8669)
        {
            _8677 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _8677 = _8669;
        }
        hasSimInLampRay = _8677;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _8802;
    float _8906;
    float _9204;
    float _9406;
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
            bool _8746 = lampSampleMode(param_3, param_4, param_5) == 1;
            bool _8752;
            if (_8746)
            {
                _8752 = qStart.x >= 0.0f;
            }
            else
            {
                _8752 = _8746;
            }
            bool _8758;
            if (_8752)
            {
                _8758 = qStart.y >= 0.0f;
            }
            else
            {
                _8758 = _8752;
            }
            bool _8766;
            if (_8758)
            {
                _8766 = qStart.x < lotSz.x;
            }
            else
            {
                _8766 = _8758;
            }
            bool _8774;
            if (_8766)
            {
                _8774 = qStart.y < lotSz.y;
            }
            else
            {
                _8774 = _8766;
            }
            if (_8774)
            {
                float2 param_6 = qStart.xy;
                int param_7 = columnSize;
                int2 param_8 = voxelCell(param_6, param_7);
                int2 param_9 = cachedColumn;
                int4 param_10 = cachedBounds;
                int4 _8789 = voxelColumn(param_8, param_9, param_10);
                cachedColumn = param_9;
                cachedBounds = param_10;
                int4 column = _8789;
                if (column.x == 0)
                {
                    int dCheb = column.y;
                    if (dCheb >= 2)
                    {
                        _8802 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _8802 = rNext;
                    }
                    r = _8802;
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
            bool _8856 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _8865;
            if (_8856)
            {
                float2 _8862 = gridSize - 1.0f.xx;
                _8865 = all(bool2(texel.x <= _8862.x, texel.y <= _8862.y));
            }
            else
            {
                _8865 = _8856;
            }
            if (_8865)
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
                        _8906 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _8906 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _8906;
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
                        bool _8973 = !hasColBounds;
                        bool _9001;
                        if (!_8973)
                        {
                            float2 param_14 = q.xy;
                            float param_15 = q.z - halfDz;
                            float param_16 = q.z + halfDz;
                            int param_17 = columnSize;
                            float2 param_18 = lotSz;
                            int2 param_19 = cachedColumn;
                            int4 param_20 = cachedBounds;
                            bool _8998 = voxelColumnOverlap(param_14, param_15, param_16, param_17, param_18, param_19, param_20);
                            cachedColumn = param_19;
                            cachedBounds = param_20;
                            _9001 = _8998;
                        }
                        else
                        {
                            _9001 = _8973;
                        }
                        if (_9001)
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
                        bool _9060 = !hasColBounds;
                        bool _9115;
                        if (!_9060)
                        {
                            float2 param_36 = qA.xy;
                            float param_37 = q.z - halfDz;
                            float param_38 = q.z + halfDz;
                            int param_39 = columnSize;
                            float2 param_40 = lotSz;
                            int2 param_41 = cachedColumn;
                            int4 param_42 = cachedBounds;
                            bool _9085 = voxelColumnOverlap(param_36, param_37, param_38, param_39, param_40, param_41, param_42);
                            cachedColumn = param_41;
                            cachedBounds = param_42;
                            bool _9114;
                            if (_9085)
                            {
                                float2 param_43 = qB.xy;
                                float param_44 = q.z - halfDz;
                                float param_45 = q.z + halfDz;
                                int param_46 = columnSize;
                                float2 param_47 = lotSz;
                                int2 param_48 = cachedColumn;
                                int4 param_49 = cachedBounds;
                                bool _9111 = voxelColumnOverlap(param_43, param_44, param_45, param_46, param_47, param_48, param_49);
                                cachedColumn = param_48;
                                cachedBounds = param_49;
                                _9114 = _9111;
                            }
                            else
                            {
                                _9114 = _9085;
                            }
                            _9115 = _9114;
                        }
                        else
                        {
                            _9115 = _9060;
                        }
                        if (_9115)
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
                            _9204 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _9204 = 1.0f;
                        }
                        float simLampGuard = _9204;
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
                    bool _9287 = sampleMode == 1;
                    bool _9295;
                    if (_9287)
                    {
                        _9295 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _9295 = _9287;
                    }
                    if (_9295)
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
                                _9406 = solidRun + stepLen;
                            }
                            else
                            {
                                _9406 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _9406;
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
    float3 _14150;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _14150 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _14150 = 0.0f.xxx;
    }
    return _14150;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _14167_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _14167_dummy_parameter));
    bool _14170 = bSize.x <= 1;
    bool _14178;
    if (!_14170)
    {
        _14178 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _14178 = _14170;
    }
    if (_14178)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _14191;
    if ((orient & 1) == 0)
    {
        _14191 = ambient_drift.zw;
    }
    else
    {
        _14191 = ambient_drift.wz;
    }
    float2 camLotSz = max(_14191, 1.0f.xx);
    bool2 _14208 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_14208.x ? horizN.x : 0.707106769084930419921875f.xx.x, _14208.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _14385;
    float2 _14392;
    float2 _14399;
    float _14416;
    float _14423;
    float _14431;
    float _14439;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _14385 = off0;
        }
        else
        {
            if (k == 1)
            {
                _14392 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _14399 = off2;
                }
                else
                {
                    bool2 _14408 = (k == 3).xx;
                    _14399 = float2(_14408.x ? off3.x : off4.x, _14408.y ? off3.y : off4.y);
                }
                _14392 = _14399;
            }
            _14385 = _14392;
        }
        float2 offK = _14385;
        if (k == 0)
        {
            _14416 = w0;
        }
        else
        {
            if (k == 1)
            {
                _14423 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _14431 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _14439 = w14.z;
                    }
                    else
                    {
                        _14439 = w14.w;
                    }
                    _14431 = _14439;
                }
                _14423 = _14431;
            }
            _14416 = _14423;
        }
        float wK = _14416;
        float2 qXY = probeXY + offK;
        bool _14457 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _14465;
        if (!_14457)
        {
            _14465 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _14465 = _14457;
        }
        if (_14465)
        {
            continue;
        }
        float2 qAt = qXY + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        bool _14480 = !clearFloor;
        bool _14495;
        if (_14480)
        {
            int2 param_10 = qCell;
            int param_11 = levelRow;
            float2 param_12 = qAt - float2(qCell);
            _14495 = effectiveRoomAt(param_10, param_11, param_12) != roomHere;
        }
        else
        {
            _14495 = _14480;
        }
        if (_14495)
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
    float3 _14523;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _14523 = acc / wSum.xxx;
    }
    else
    {
        _14523 = 0.0f.xxx;
    }
    return _14523;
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
    bool _10031 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _10043;
    if (!_10031)
    {
        float2 _10040 = ambient_drift.zw - 1.0f.xx;
        _10043 = any(bool2(lot.x >= _10040.x, lot.y >= _10040.y));
    }
    else
    {
        _10043 = _10031;
    }
    if (_10043)
    {
        float margin = ambient_drift.y;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _10063 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _10074;
        if (!_10063)
        {
            uint _10071_dummy_parameter;
            int2 _10071 = int2(spvTextureSize(seasonalSurface, uint(0), _10071_dummy_parameter));
            _10074 = any(bool2(at.x >= _10071.x, at.y >= _10071.y));
        }
        else
        {
            _10074 = _10063;
        }
        if (_10074)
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
    bool _10119 = (floorBits & 176) == 16;
    bool _10129;
    if (_10119)
    {
        int param_4 = floorBits & 7;
        float2 param_5 = frac(at_1);
        _10129 = inCellPart(param_4, param_5);
    }
    else
    {
        _10129 = _10119;
    }
    return _10129;
}

float2 windowSource(float3 glass, int room, int row)
{
    float2 power = 0.0f.xx;
    float2 _9631;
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
        bool _9580 = _distance >= 7.0f;
        bool _9594;
        if (!_9580)
        {
            int2 param_4 = cell;
            int param_5 = row;
            float2 param_6 = frac(at);
            _9594 = effectiveRoomAt(param_4, param_5, param_6) != room;
        }
        else
        {
            _9594 = _9580;
        }
        if (_9594)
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
            _9631 = float2(0.0f, hit);
        }
        else
        {
            _9631 = float2(hit, 0.0f);
        }
        power += _9631;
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
    uint _9913_dummy_parameter;
    float2 invSize = 1.0f.xx / float2(int2(spvTextureSize(heightMap, uint(0), _9913_dummy_parameter)));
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
    uint _10161_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _10161_dummy_parameter));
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
    float2 _10326;
    float2 _10332;
    int room;
    float2 _10398;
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
                        _10326 = float2(-1.0f, 1.0f);
                    }
                    else
                    {
                        if (part == 2)
                        {
                            _10332 = float2(1.0f, -1.0f);
                        }
                        else
                        {
                            bool2 _10338 = (part == 3).xx;
                            _10332 = float2(_10338.x ? 1.0f.xx.x : (-1.0f).xx.x, _10338.y ? 1.0f.xx.y : (-1.0f).xx.y);
                        }
                        _10326 = _10332;
                    }
                    normal = _10326 * 0.707107007503509521484375f;
                    room = code >> 1;
                }
                else
                {
                    if ((edges & ((axis == 0) ? 64 : 128)) == 0)
                    {
                        continue;
                    }
                    bool2 _10359 = (axis == 0).xx;
                    float2 stepDir = float2(_10359.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _10359.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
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
                        _10398 = stepDir;
                    }
                    else
                    {
                        _10398 = -stepDir;
                    }
                    normal = _10398;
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
                bool _10546 = weight <= best.x;
                bool _10552;
                if (_10546)
                {
                    _10552 = mirror <= reflection;
                }
                else
                {
                    _10552 = _10546;
                }
                if (_10552)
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
    uint _9757_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _9757_dummy_parameter));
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
    bool _9809 = room == 0;
    bool _9824;
    if (!_9809)
    {
        int2 param_14 = int2(floor(outer));
        int param_15 = row;
        float2 param_16 = frac(outer);
        _9824 = effectiveRoomAt(param_14, param_15, param_16) != 0;
    }
    else
    {
        _9824 = _9809;
    }
    if (_9824)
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
        bool _10888 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _10899;
        if (!_10888)
        {
            _10899 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _10899 = _10888;
        }
        if (_10899)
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
        bool _10925 = qML.w < 0.25f;
        bool _10936;
        if (_10925)
        {
            _10936 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _10936 = _10925;
        }
        bool _10942;
        if (_10936)
        {
            _10942 = qMR.w < 0.25f;
        }
        else
        {
            _10942 = _10936;
        }
        bool _10952;
        if (_10942)
        {
            _10952 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _10952 = _10942;
        }
        bool _10958;
        if (_10952)
        {
            _10958 = qT.w < 0.25f;
        }
        else
        {
            _10958 = _10952;
        }
        bool _10969;
        if (_10958)
        {
            _10969 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _10969 = _10958;
        }
        bool _10975;
        if (_10969)
        {
            _10975 = qL.w < 0.25f;
        }
        else
        {
            _10975 = _10969;
        }
        bool _10985;
        if (_10975)
        {
            _10985 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _10985 = _10975;
        }
        bool _10991;
        if (_10985)
        {
            _10991 = qR.w < 0.25f;
        }
        else
        {
            _10991 = _10985;
        }
        bool _11001;
        if (_10991)
        {
            _11001 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _11001 = _10991;
        }
        bool _11012;
        if (_11001)
        {
            _11012 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _11012 = _11001;
        }
        if (_11012)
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
                bool _11051 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _11057;
                if (_11051)
                {
                    _11057 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _11057 = _11051;
                }
                bool _11064;
                if (_11057)
                {
                    _11064 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _11064 = _11057;
                }
                if (_11064)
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
            bool _11205 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _11213;
            if (!_11205)
            {
                _11213 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _11213 = _11205;
            }
            bool _11220;
            if (!_11213)
            {
                _11220 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11220 = _11213;
            }
            bool _11228;
            if (!_11220)
            {
                _11228 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _11228 = _11220;
            }
            bool _11235;
            if (!_11228)
            {
                _11235 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _11235 = _11228;
            }
            bool _11243;
            if (!_11235)
            {
                _11243 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _11243 = _11235;
            }
            bool _11250;
            if (!_11243)
            {
                _11250 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _11250 = _11243;
            }
            bool _11258;
            if (!_11250)
            {
                _11258 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _11258 = _11250;
            }
            bool _11265;
            if (!_11258)
            {
                _11265 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11265 = _11258;
            }
            bool _11273;
            if (!_11265)
            {
                _11273 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _11273 = _11265;
            }
            if (_11273)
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
            bool _11299 = qML_1.w < 0.25f;
            bool _11310;
            if (_11299)
            {
                _11310 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11310 = _11299;
            }
            bool _11316;
            if (_11310)
            {
                _11316 = qMR_1.w < 0.25f;
            }
            else
            {
                _11316 = _11310;
            }
            bool _11326;
            if (_11316)
            {
                _11326 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11326 = _11316;
            }
            bool _11332;
            if (_11326)
            {
                _11332 = qT_1.w < 0.25f;
            }
            else
            {
                _11332 = _11326;
            }
            bool _11343;
            if (_11332)
            {
                _11343 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11343 = _11332;
            }
            bool _11349;
            if (_11343)
            {
                _11349 = qL_1.w < 0.25f;
            }
            else
            {
                _11349 = _11343;
            }
            bool _11359;
            if (_11349)
            {
                _11359 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11359 = _11349;
            }
            bool _11365;
            if (_11359)
            {
                _11365 = qR_1.w < 0.25f;
            }
            else
            {
                _11365 = _11359;
            }
            bool _11375;
            if (_11365)
            {
                _11375 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11375 = _11365;
            }
            bool _11385;
            if (_11375)
            {
                _11385 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _11385 = _11375;
            }
            if (_11385)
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
                    bool _11421 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _11427;
                    if (_11421)
                    {
                        _11427 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _11427 = _11421;
                    }
                    if (_11427)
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
    float _14538;
    if (ambient_extent.w > 0.5f)
    {
        _14538 = ambient_extent.w;
    }
    else
    {
        _14538 = 1.0f;
    }
    float ambScale = _14538;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _14559 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _14570;
    if (!_14559)
    {
        _14570 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _14570 = _14559;
    }
    if (_14570)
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
    bool _14612 = ambient_drift.y <= 0.0f;
    bool _14620;
    if (_14612)
    {
        uint _14617_dummy_parameter;
        _14620 = int2(spvTextureSize(seasonalSurface, uint(0), _14617_dummy_parameter)).x > 1;
    }
    else
    {
        _14620 = _14612;
    }
    float4 _14621;
    if (_14620)
    {
        _14621 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _14621 = 0.0f.xxxx;
    }
    float4 lift = _14621;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_3 = fullPx;
    int2 param_4 = limitPx;
    int param_5 = kind;
    bool param_6 = onSnow;
    float4 param_7 = centre;
    float _14657 = receiverDepth(param_3, param_4, param_5, param_6, param_7);
    centre = param_7;
    float closedCentreDepth = _14657;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _14677 = centre.w < 0.25f;
    bool _14686;
    if (_14677)
    {
        uint _14683_dummy_parameter;
        _14686 = int2(spvTextureSize(simMaskMap, uint(0), _14683_dummy_parameter)).x > 1;
    }
    else
    {
        _14686 = _14677;
    }
    float4 _14687;
    if (_14686)
    {
        _14687 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _14687 = 0.0f.xxxx;
    }
    float4 sim = _14687;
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
            float _14750;
            if (isSprite)
            {
                _14750 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _14750 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _14750;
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
            bool _14824 = leftP.w < 0.75f;
            bool _14832;
            if (_14824)
            {
                _14832 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _14832 = _14824;
            }
            bool _14843;
            if (_14832)
            {
                _14843 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _14843 = _14832;
            }
            bool lOk = _14843;
            bool _14847 = rightP.w < 0.75f;
            bool _14855;
            if (_14847)
            {
                _14855 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _14855 = _14847;
            }
            bool _14866;
            if (_14855)
            {
                _14866 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _14866 = _14855;
            }
            bool rOk = _14866;
            bool _14870 = upP.w < 0.75f;
            bool _14878;
            if (_14870)
            {
                _14878 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _14878 = _14870;
            }
            bool _14889;
            if (_14878)
            {
                _14889 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _14889 = _14878;
            }
            bool uOk = _14889;
            bool _14893 = downP.w < 0.75f;
            bool _14901;
            if (_14893)
            {
                _14901 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _14901 = _14893;
            }
            bool _14912;
            if (_14901)
            {
                _14912 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _14912 = _14901;
            }
            bool dOk = _14912;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _14948 = lOk && rOk;
            bool _14957;
            if (_14948)
            {
                _14957 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _14957 = _14948;
            }
            bool _14964;
            if (_14957)
            {
                _14964 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _14964 = _14957;
            }
            bool xSmooth = _14964;
            bool _14968 = uOk && dOk;
            bool _14977;
            if (_14968)
            {
                _14977 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _14977 = _14968;
            }
            bool _14984;
            if (_14977)
            {
                _14984 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _14984 = _14977;
            }
            bool ySmooth = _14984;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _14991;
            if (xSmooth)
            {
                _14991 = (right - left) * 0.5f;
            }
            else
            {
                float3 _15000;
                if (lOk)
                {
                    _15000 = p - left;
                }
                else
                {
                    float3 _15008;
                    if (rOk)
                    {
                        _15008 = right - p;
                    }
                    else
                    {
                        _15008 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _15000 = _15008;
                }
                _14991 = _15000;
            }
            float3 dx = _14991;
            float3 _15025;
            if (ySmooth)
            {
                _15025 = (down - up) * 0.5f;
            }
            else
            {
                float3 _15034;
                if (uOk)
                {
                    _15034 = p - up;
                }
                else
                {
                    float3 _15042;
                    if (dOk)
                    {
                        _15042 = down - p;
                    }
                    else
                    {
                        _15042 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _15034 = _15042;
                }
                _15025 = _15034;
            }
            float3 dy = _15025;
            float fineStep = max(1.0f, ambScale);
            bool _15064 = (!lOk) && (!rOk);
            bool _15071;
            if (_15064)
            {
                _15071 = _step > (fineStep + 0.5f);
            }
            else
            {
                _15071 = _15064;
            }
            if (_15071)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_13 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_13);
                float2 param_14 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_14);
                bool _15099 = lfP.w < 0.75f;
                bool _15107;
                if (_15099)
                {
                    _15107 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15107 = _15099;
                }
                bool _15118;
                if (_15107)
                {
                    _15118 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _15118 = _15107;
                }
                bool lfOk = _15118;
                bool _15122 = rfP.w < 0.75f;
                bool _15130;
                if (_15122)
                {
                    _15130 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15130 = _15122;
                }
                bool _15141;
                if (_15130)
                {
                    _15141 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _15141 = _15130;
                }
                bool rfOk = _15141;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _15151;
                    if (lfOk && rfOk)
                    {
                        _15151 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _15162;
                        if (lfOk)
                        {
                            _15162 = p - lfP.xyz;
                        }
                        else
                        {
                            _15162 = rfP.xyz - p;
                        }
                        _15151 = _15162;
                    }
                    dx = _15151;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _15183 = (!uOk) && (!dOk);
            bool _15190;
            if (_15183)
            {
                _15190 = _step > (fineStep + 0.5f);
            }
            else
            {
                _15190 = _15183;
            }
            if (_15190)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_15);
                float2 param_16 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_16);
                bool _15217 = ufP.w < 0.75f;
                bool _15225;
                if (_15217)
                {
                    _15225 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15225 = _15217;
                }
                bool _15236;
                if (_15225)
                {
                    _15236 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _15236 = _15225;
                }
                bool ufOk = _15236;
                bool _15240 = dfP.w < 0.75f;
                bool _15248;
                if (_15240)
                {
                    _15248 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _15248 = _15240;
                }
                bool _15259;
                if (_15248)
                {
                    _15259 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _15259 = _15248;
                }
                bool dfOk = _15259;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _15270;
                    if (ufOk && dfOk)
                    {
                        _15270 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _15281;
                        if (ufOk)
                        {
                            _15281 = p - ufP.xyz;
                        }
                        else
                        {
                            _15281 = dfP.xyz - p;
                        }
                        _15270 = _15281;
                    }
                    dy = _15270;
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
                bool _15356;
                if (lOk)
                {
                    _15356 = l2P.w < 0.25f;
                }
                else
                {
                    _15356 = lOk;
                }
                bool _15367;
                if (_15356)
                {
                    _15367 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _15367 = _15356;
                }
                bool _15378;
                if (_15367)
                {
                    _15378 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _15378 = _15367;
                }
                bool _15395;
                if (_15378)
                {
                    _15395 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _15395 = _15378;
                }
                bool l2Ok = _15395;
                bool _15403;
                if (rOk)
                {
                    _15403 = r2P.w < 0.25f;
                }
                else
                {
                    _15403 = rOk;
                }
                bool _15414;
                if (_15403)
                {
                    _15414 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _15414 = _15403;
                }
                bool _15425;
                if (_15414)
                {
                    _15425 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _15425 = _15414;
                }
                bool _15442;
                if (_15425)
                {
                    _15442 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _15442 = _15425;
                }
                bool r2Ok = _15442;
                bool _15450;
                if (uOk)
                {
                    _15450 = u2P.w < 0.25f;
                }
                else
                {
                    _15450 = uOk;
                }
                bool _15461;
                if (_15450)
                {
                    _15461 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _15461 = _15450;
                }
                bool _15472;
                if (_15461)
                {
                    _15472 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _15472 = _15461;
                }
                bool _15489;
                if (_15472)
                {
                    _15489 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _15489 = _15472;
                }
                bool u2Ok = _15489;
                bool _15497;
                if (dOk)
                {
                    _15497 = d2P.w < 0.25f;
                }
                else
                {
                    _15497 = dOk;
                }
                bool _15508;
                if (_15497)
                {
                    _15508 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _15508 = _15497;
                }
                bool _15519;
                if (_15508)
                {
                    _15519 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _15519 = _15508;
                }
                bool _15536;
                if (_15519)
                {
                    _15536 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _15536 = _15519;
                }
                bool d2Ok = _15536;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _15559;
                        if (l2Ok)
                        {
                            _15559 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _15559 = 10000.0f;
                        }
                        float errL = _15559;
                        float _15579;
                        if (r2Ok)
                        {
                            _15579 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _15579 = 10000.0f;
                        }
                        float errR = _15579;
                        float3 _15599;
                        if (errR < errL)
                        {
                            float3 _15603;
                            if (r2Ok)
                            {
                                _15603 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _15603 = right - p;
                            }
                            _15599 = _15603;
                        }
                        else
                        {
                            float3 _15617;
                            if (l2Ok)
                            {
                                _15617 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _15617 = p - left;
                            }
                            _15599 = _15617;
                        }
                        dx = _15599;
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
                        float _15652;
                        if (u2Ok)
                        {
                            _15652 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _15652 = 10000.0f;
                        }
                        float errU = _15652;
                        float _15671;
                        if (d2Ok)
                        {
                            _15671 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _15671 = 10000.0f;
                        }
                        float errD = _15671;
                        float3 _15691;
                        if (errD < errU)
                        {
                            float3 _15695;
                            if (d2Ok)
                            {
                                _15695 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _15695 = down - p;
                            }
                            _15691 = _15695;
                        }
                        else
                        {
                            float3 _15709;
                            if (u2Ok)
                            {
                                _15709 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _15709 = p - up;
                            }
                            _15691 = _15709;
                        }
                        dy = _15691;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _15734;
                if (lOk)
                {
                    _15734 = xSmooth || (!rOk);
                }
                else
                {
                    _15734 = lOk;
                }
                bool _15744;
                if (_15734)
                {
                    _15744 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15744 = _15734;
                }
                if (_15744)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _15760;
                if (rOk)
                {
                    _15760 = xSmooth || (!lOk);
                }
                else
                {
                    _15760 = rOk;
                }
                bool _15770;
                if (_15760)
                {
                    _15770 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15770 = _15760;
                }
                if (_15770)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _15786;
                if (uOk)
                {
                    _15786 = ySmooth || (!dOk);
                }
                else
                {
                    _15786 = uOk;
                }
                bool _15796;
                if (_15786)
                {
                    _15796 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15796 = _15786;
                }
                if (_15796)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _15812;
                if (dOk)
                {
                    _15812 = ySmooth || (!uOk);
                }
                else
                {
                    _15812 = dOk;
                }
                bool _15822;
                if (_15812)
                {
                    _15822 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _15822 = _15812;
                }
                if (_15822)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _15833 = xSmooth && l2Ok;
                bool _15844;
                if (_15833)
                {
                    _15844 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15844 = _15833;
                }
                if (_15844)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _15856 = xSmooth && r2Ok;
                bool _15866;
                if (_15856)
                {
                    _15866 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15866 = _15856;
                }
                if (_15866)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _15878 = ySmooth && u2Ok;
                bool _15888;
                if (_15878)
                {
                    _15888 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15888 = _15878;
                }
                if (_15888)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _15900 = ySmooth && d2Ok;
                bool _15910;
                if (_15900)
                {
                    _15910 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _15910 = _15900;
                }
                if (_15910)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _15934;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _15934 = rawCross / rawLen.xxx;
            }
            else
            {
                _15934 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _15934;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _15971;
            if (centre.w > 0.25f)
            {
                _15971 = n_1;
            }
            else
            {
                float3 param_21 = n_1;
                _15971 = wrappedNormal(param_21);
            }
            normal = _15971;
        }
    }
    uint _15983_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _15983_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _15990;
    if (hasVoxels)
    {
        int2 param_22 = vSize;
        _15990 = voxelAoRows(param_22);
    }
    else
    {
        _15990 = 1;
    }
    int vAoRows = _15990;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _16032;
    if (centre.w < 0.25f)
    {
        _16032 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _16032 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _16032;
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
        bool _16074 = ambient_sunLot.w > 0.0f;
        bool _16082;
        if (_16074)
        {
            uint _16079_dummy_parameter;
            _16082 = int2(spvTextureSize(overheadMap, uint(0), _16079_dummy_parameter)).x > 1;
        }
        else
        {
            _16082 = _16074;
        }
        if (_16082)
        {
            float2 param_27 = pixel;
            float gAtHere = groundAt(param_27);
            float _16092;
            if (gAtHere > (-10000.0f))
            {
                float2 param_28 = p.xy;
                float param_29 = gAtHere / 27.7128124237060546875f;
                bool param_30 = true;
                float2 param_31 = ambient_frame.xy;
                _16092 = lotPoint(param_28, param_29, param_30, param_31).z;
            }
            else
            {
                float2 param_32 = here.xy;
                float param_33 = ambient_contact.w;
                _16092 = terrainBaseClamped(param_32, param_33);
            }
            float fallbackBaseZ = _16092;
            float2 param_34 = here.xy;
            float param_35 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_34, param_35);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_36 = pixel;
            bool _16134 = groundAt(param_36) < (-10000.0f);
            bool _16143;
            if (!_16134)
            {
                float2 param_37 = pixel + float2(0.0f, 4.0f);
                _16143 = groundAt(param_37) < (-10000.0f);
            }
            else
            {
                _16143 = _16134;
            }
            float _16144;
            if (_16143)
            {
                _16144 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_38 = pixel;
                float param_39 = p.z;
                _16144 = riseAt(param_38, param_39);
            }
            riseHere = _16144;
        }
    }
    float _16172;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _16172 = 1.0f;
    }
    else
    {
        float2 param_40 = pixel;
        float param_41 = here.z;
        float param_42 = scale;
        _16172 = spriteFlatness(param_40, param_41, param_42);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _16172;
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
    float _16237;
    if (candUpperRow < storiesCount)
    {
        int2 param_47 = hereCell;
        int param_48 = candUpperRow;
        float param_49 = -100.0f;
        _16237 = floorAt(param_47, param_48, param_49);
    }
    else
    {
        _16237 = -100.0f;
    }
    float floor2Z = _16237;
    float _16253;
    if (floor2Z > (-50.0f))
    {
        _16253 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16253 = 0.0f;
    }
    float onLevel2Floor = _16253;
    float _16272;
    if (floor2Z > (-50.0f))
    {
        _16272 = floor2Z;
    }
    else
    {
        float _16280;
        if (candUpperRow < storiesCount)
        {
            _16280 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _16280 = -100.0f;
        }
        _16272 = _16280;
    }
    float seamZ = _16272;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _16298 = builtKind == 1;
    bool _16307;
    if (_16298)
    {
        int2 param_50 = hereCell;
        int param_51 = 1;
        int param_52 = 0;
        _16307 = maskCatAt(param_50, param_51, param_52) != 0;
    }
    else
    {
        _16307 = _16298;
    }
    bool _16316;
    if (_16307)
    {
        _16316 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _16316 = _16307;
    }
    float _16317;
    if (_16316)
    {
        _16317 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16317 = 0.0f;
    }
    float onRaisedFloor = _16317;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _16337 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _16343;
    if (_16337)
    {
        _16343 = centre.w < 0.25f;
    }
    else
    {
        _16343 = _16337;
    }
    bool _16346 = _16343 && (seamZ > (-50.0f));
    bool _16354;
    if (_16346)
    {
        _16354 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _16354 = _16346;
    }
    bool _16362;
    if (_16354)
    {
        _16362 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _16362 = _16354;
    }
    if (_16362)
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
            float _16449 = matchArchWall(param_58, param_59, param_60, param_61, param_62, param_63);
            float3 tmpPos = param_62;
            float2 tmpN = param_63;
            float rimWall = _16449;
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
    uint _16469_dummy_parameter;
    bool _16476 = ((int2(spvTextureSize(simMaskMap, uint(0), _16469_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _16482;
    if (_16476)
    {
        _16482 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _16482 = _16476;
    }
    bool _16488;
    if (_16482)
    {
        _16488 = centre.w < 0.25f;
    }
    else
    {
        _16488 = _16482;
    }
    if (_16488)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _16505 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _16513;
        if (_16505)
        {
            _16513 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _16513 = _16505;
        }
        bool _16521;
        if (_16513)
        {
            _16521 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _16521 = _16513;
        }
        bool _16529;
        if (_16521)
        {
            _16529 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _16529 = _16521;
        }
        if (_16529)
        {
            uint _16535_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _16535_dummy_parameter)));
            bool _16539 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _16546;
            if (_16539)
            {
                _16546 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _16546 = _16539;
            }
            if (_16546)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _16563 = wSelf < 0.99989998340606689453125f;
                bool _16573;
                if (_16563)
                {
                    _16573 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _16573 = _16563;
                }
                if (_16573)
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
        bool _16608 = builtKind == 0;
        bool _16617;
        if (!_16608)
        {
            _16617 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _16617 = _16608;
        }
        bool _16622 = (_16617 && worldSpaceAO) && (!onSnow);
        bool _16628;
        if (_16622)
        {
            _16628 = centre.w < 0.25f;
        }
        else
        {
            _16628 = _16622;
        }
        if (((_16628 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _16645;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _16645 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _16645 = 0.0f;
            }
            float upCheck = _16645;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _16710;
                if (slabRim > 0.5f)
                {
                    _16710 = 0.0f;
                }
                else
                {
                    _16710 = nSurf.x;
                }
                float3 param_67 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_68 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_69 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_70 = _16710;
                float3 param_71;
                float2 param_72;
                float _16723 = matchArchWall(param_67, param_68, param_69, param_70, param_71, param_72);
                matchedWallPos = param_71;
                matchedWallN = param_72;
                archWallMatch = _16723;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _16747;
                    if (slabRim > 0.5f)
                    {
                        _16747 = 0.0f;
                    }
                    else
                    {
                        _16747 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _16747;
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
    bool _16795 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _16801;
    if (_16795)
    {
        _16801 = centre.w < 0.25f;
    }
    else
    {
        _16801 = _16795;
    }
    bool _16804 = _16801 && (onLevel2Floor < 0.25f);
    bool _16810;
    if (_16804)
    {
        _16810 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16810 = _16804;
    }
    bool _16814 = _16810 && (riseHere > 108.0f);
    bool _16821;
    if (_16814)
    {
        float3 param_80 = here;
        _16821 = indoors(param_80) < 0.20000000298023223876953125f;
    }
    else
    {
        _16821 = _16814;
    }
    float _16822;
    if (_16821)
    {
        _16822 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _16822 = 0.0f;
    }
    float highRoof = _16822;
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
    bool _16866 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _16883;
    if (_16866)
    {
        bool _16871 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _16882;
        if (!_16871)
        {
            bool _16881;
            if (onSnow)
            {
                _16881 = ambient_contact.y > 0.0f;
            }
            else
            {
                _16881 = onSnow;
            }
            _16882 = _16881;
        }
        else
        {
            _16882 = _16871;
        }
        _16883 = _16882;
    }
    else
    {
        _16883 = _16866;
    }
    if (_16883)
    {
        float3 param_81 = here;
        wallFloor = floorWallAO(param_81);
        bool _16890 = !onSnow;
        bool _16896;
        if (_16890)
        {
            _16896 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _16896 = _16890;
        }
        if (_16896)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float simContact = 0.0f;
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _16924 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _16944;
        if (_16924)
        {
            bool _16929 = ambient_contact.y > 0.0f;
            bool _16943;
            if (!_16929)
            {
                bool _16936 = (!onSnow) && hasVoxels;
                bool _16942;
                if (_16936)
                {
                    _16942 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _16942 = _16936;
                }
                _16943 = _16942;
            }
            else
            {
                _16943 = _16929;
            }
            _16944 = _16943;
        }
        else
        {
            _16944 = _16924;
        }
        if (_16944)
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
                float _16971 = voxelGroundAO(param_83, param_84, param_85, param_86, param_87);
                voxelContact = param_87;
                float voxelHemi = _16971;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_88 = here;
                    float param_89 = scale;
                    float param_90;
                    float _17009 = offLotGroundAO(param_88, param_89, param_90);
                    offContact = param_90;
                    float offHemi = _17009;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _17022 = !onSnow;
                bool _17028;
                if (_17022)
                {
                    _17028 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _17028 = _17022;
                }
                if (_17028)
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
                    uint _17076_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(contactMap, uint(0), _17076_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _17189;
                    float _17197;
                    float _17205;
                    int2 _17224;
                    int2 _17230;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _17124 = (qb.x + 1) < 0;
                            bool _17132;
                            if (!_17124)
                            {
                                _17132 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _17132 = _17124;
                            }
                            bool _17141;
                            if (!_17132)
                            {
                                _17141 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _17141 = _17132;
                            }
                            bool _17150;
                            if (!_17141)
                            {
                                _17150 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _17150 = _17141;
                            }
                            if (_17150)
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
                                    _17189 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17197 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _17205 = g.z;
                                        }
                                        else
                                        {
                                            _17205 = g.w;
                                        }
                                        _17197 = _17205;
                                    }
                                    _17189 = _17197;
                                }
                                float stored = _17189;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _17224 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17230 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _17236 = (k == 2).xx;
                                        _17230 = int2(_17236.x ? int2(1, 0).x : int2(0, 0).x, _17236.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _17224 = _17230;
                                }
                                int2 qo = _17224;
                                int2 texel = qb + qo;
                                bool _17246 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _17254;
                                if (!_17246)
                                {
                                    _17254 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _17254 = _17246;
                                }
                                if (_17254)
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
                    uint _17312_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _17312_dummy_parameter)));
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
        bool _17354 = onGround > 0.0f;
        bool _17360;
        if (_17354)
        {
            _17360 = ambient_contact.y > 0.0f;
        }
        else
        {
            _17360 = _17354;
        }
        if (_17360)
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
                    bool _17428 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _17437;
                    if (!_17428)
                    {
                        _17437 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _17437 = _17428;
                    }
                    bool _17446;
                    if (!_17437)
                    {
                        _17446 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _17446 = _17437;
                    }
                    if (_17446)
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
    float2 _17550;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _17550 = normalize(nLot.xy);
    }
    else
    {
        _17550 = 0.0f.xx;
    }
    float2 horizN = _17550;
    float gableWall = 0.0f;
    bool _17567 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _17573;
    if (_17567)
    {
        _17573 = centre.w < 0.25f;
    }
    else
    {
        _17573 = _17567;
    }
    bool _17582 = ((_17573 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _17588;
    if (_17582)
    {
        _17588 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17588 = _17582;
    }
    bool _17592 = _17588 && (riseHere > 102.0f);
    bool _17599;
    if (_17592)
    {
        float3 param_94 = here;
        _17599 = indoors(param_94) < 0.20000000298023223876953125f;
    }
    else
    {
        _17599 = _17592;
    }
    if (_17599)
    {
        float upAbs = abs(nUp);
        bool _17606 = upAbs < 0.319999992847442626953125f;
        bool _17613;
        if (_17606)
        {
            _17613 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _17613 = _17606;
        }
        if (_17613)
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
    bool _17802 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _17808;
    if (_17802)
    {
        _17808 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17808 = _17802;
    }
    if (_17808)
    {
        float3 _17818;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_106 = p.xy;
            float param_107 = pSmooth.z / 27.7128124237060546875f;
            bool param_108 = false;
            float2 param_109 = ambient_frame.xy;
            _17818 = lotPoint(param_106, param_107, param_108, param_109);
        }
        else
        {
            _17818 = hereSurf;
        }
        float3 hereWall = _17818;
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
        float _17918;
        if (worldSpaceAO)
        {
            float3 param_112 = hereWall;
            float2 param_113 = horizN;
            _17918 = wallCornerAO(param_112, param_113);
        }
        else
        {
            _17918 = 0.0f;
        }
        float cornerOcc = _17918;
        if (worldSpaceAO && (builtKind == 2))
        {
            float3 param_114 = here;
            float2 param_115 = horizN;
            float param_116 = hereWall.z - wallRelZ;
            cornerOcc = max(cornerOcc, foundationFenceAO(param_114, param_115, param_116));
        }
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _17964;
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
            _17964 = voxelWallAO(param_117, param_118, param_119, param_120, param_121, param_122, param_123, param_124) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _17964 = 0.0f;
        }
        float staticWallOcc = _17964;
        float _17992;
        if (worldSpaceAO)
        {
            float3 param_125 = hereWall;
            float2 param_126 = horizN;
            _17992 = simWallProximityAO(param_125, param_126) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _17992 = 0.0f;
        }
        float simWallOcc = _17992;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _18060 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _18066;
    if (_18060)
    {
        _18066 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18066 = _18060;
    }
    if (_18066)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _18077_dummy_parameter;
        float _18080;
        if (int2(spvTextureSize(objectAoMap, uint(0), _18077_dummy_parameter)).x > 1)
        {
            _18080 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _18080 = 0.0f;
        }
        float creviceOcc = _18080;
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
            bool _18180;
            if (hasVoxels)
            {
                _18180 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _18180 = hasVoxels;
            }
            bool _18188;
            if (_18180)
            {
                _18188 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _18188 = _18180;
            }
            if (_18188)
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
    bool _18263 = ambient_sunLot.w > 0.0f;
    bool _18269;
    if (_18263)
    {
        _18269 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18269 = _18263;
    }
    bool _18277;
    if (_18269)
    {
        uint _18274_dummy_parameter;
        _18277 = int2(spvTextureSize(sunShadowMap, uint(0), _18274_dummy_parameter)).x > 1;
    }
    else
    {
        _18277 = _18269;
    }
    if (_18277)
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
    float3 _18374;
    if (centre.w > 0.25f)
    {
        _18374 = nSurf;
    }
    else
    {
        _18374 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _18374;
    bool _18387 = lampCount > 0;
    bool _18393;
    if (_18387)
    {
        _18393 = centre.w > 0.25f;
    }
    else
    {
        _18393 = _18387;
    }
    if ((_18393 && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_139 = pixel;
        float3 param_140 = lampNormal;
        lampNormal = groundLampNormal(param_139, param_140);
    }
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _18417 = lampCount > 0;
    bool _18430;
    if (_18417)
    {
        bool _18422 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _18429;
        if (!_18422)
        {
            _18429 = ambient_extent.z > 5.5f;
        }
        else
        {
            _18429 = _18422;
        }
        _18430 = _18429;
    }
    else
    {
        _18430 = _18417;
    }
    if (_18430)
    {
        float2 param_141 = pixel;
        uint2 candidates = lampsAt(param_141);
        float _18530;
        float _18585;
        float _18626;
        while ((candidates.x | candidates.y) != 0u)
        {
            uint2 param_142 = candidates;
            int _18451 = nextLamp(param_142);
            candidates = param_142;
            int index = _18451;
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
                _18530 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _18530 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _18530;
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
                _18585 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _18585 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _18585;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _18621 = ambient_extent.z < 0.5f;
            bool _18637;
            if (_18621)
            {
                if (isFire)
                {
                    _18626 = fireGainEst;
                }
                else
                {
                    _18626 = ambient_lamp.z;
                }
                _18637 = (rawContrib * _18626) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _18637 = _18621;
            }
            if (_18637)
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
                bool _18659 = roofCalm > 0.20000000298023223876953125f;
                bool _18674;
                if (!_18659)
                {
                    bool _18664 = inside < 0.25f;
                    bool _18673;
                    if (_18664)
                    {
                        _18673 = hereSurf.z > (lampLot.z + 1.0f);
                    }
                    else
                    {
                        _18673 = _18664;
                    }
                    _18674 = _18673;
                }
                else
                {
                    _18674 = _18659;
                }
                bool _18681;
                if (_18674)
                {
                    float3 param_147 = lampLot;
                    _18681 = indoors(param_147) > 0.25f;
                }
                else
                {
                    _18681 = _18674;
                }
                if (_18681)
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
            bool3 _18716 = isFire.xxx;
            roomGlow += (float3(_18716.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _18716.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _18716.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((strength * win) * win) * sameSide) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, rawContrib * sameSide)));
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
    float _18837;
    if (ambient_tone.w >= 0.0f)
    {
        _18837 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _18837 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _18837;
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
    float _18970;
    if (hasObjectGTAO)
    {
        _18970 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _18970 = 1.0f;
    }
    float bentSunOcc = _18970;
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
    bool _19118 = !onSnow;
    bool _19127;
    if (_19118)
    {
        uint _19124_dummy_parameter;
        _19127 = int2(spvTextureSize(sceneColorMap, uint(0), _19124_dummy_parameter)).x > 1;
    }
    else
    {
        _19127 = _19118;
    }
    if (_19127)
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
    float3 _19170;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_170 = occlusion;
        float3 param_171 = bounceAlbedo;
        _19170 = lerp(occlusion.xxx, multiBounceAO(param_170, param_171), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _19170 = occlusion.xxx;
    }
    float3 mbOcc = _19170;
    bool _19196 = ((builtKind != 3) && (!onSnow)) && worldSpaceAO;
    bool _19202;
    if (_19196)
    {
        _19202 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _19202 = _19196;
    }
    float3 _19203;
    if (_19202)
    {
        float3 param_172 = hereSurf;
        float2 param_173 = horizN;
        float2 param_174 = nLot.xy;
        float param_175 = isVertical;
        float param_176 = onFlatFloor;
        float param_177 = onDynamicSim;
        int param_178 = storiesCount;
        _19203 = gatherRoomBounceGI(param_172, param_173, param_174, param_175, param_176, param_177, param_178);
    }
    else
    {
        _19203 = 0.0f.xxx;
    }
    float3 roomBounceGI = _19203;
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
    float _19409;
    if (dayProgress < 0.5f)
    {
        _19409 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _19409 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _19409;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.62999999523162841796875f, 0.910000026226043701171875f, 1.7200000286102294921875f);
    float3 moonShade = float3(0.5099999904632568359375f, 0.810000002384185791015625f, 1.7799999713897705078125f);
    float3 moon = lerp(moonShade, moonLit, skyVisibility.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    float _19489;
    if (ambient_skyExtra.x > 0.5f)
    {
        _19489 = 0.0f;
    }
    else
    {
        _19489 = ambient_weather.y * outdoor;
    }
    float rawWet = _19489;
    bool _19500 = rawWet > 0.0f;
    bool _19506;
    if (_19500)
    {
        _19506 = ambient_clouds.y > 0.5f;
    }
    else
    {
        _19506 = _19500;
    }
    bool _19512;
    if (_19506)
    {
        _19512 = centre.w > 0.25f;
    }
    else
    {
        _19512 = _19506;
    }
    bool _19515 = _19512 && (onGround > 0.5f);
    bool _19522;
    if (_19515)
    {
        float2 param_179 = here.xy;
        _19522 = pavedGround(param_179);
    }
    else
    {
        _19522 = _19515;
    }
    bool wetPaving = _19522;
    float reflectedWindow = 0.0f;
    float2 spill = 0.0f.xx;
    bool _19535 = (((builtKind < 2) && (onDynamicSim < 0.5f)) && (roofCalm < 0.5f)) && (nightFactor > 0.0500000007450580596923828125f);
    bool _19541;
    if (_19535)
    {
        _19541 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _19541 = _19535;
    }
    if (_19541 && (lampCount > 0))
    {
        if (onGround > 0.5f)
        {
            float3 param_180 = hereSurf;
            bool param_181 = wetPaving;
            float param_182;
            float2 _19556 = windowGroundLight(param_180, param_181, param_182);
            reflectedWindow = param_182;
            spill = _19556;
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
        bool _19666 = centre.w < 0.25f;
        bool _19672;
        if (_19666)
        {
            _19672 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _19672 = _19666;
        }
        bool _19684;
        if (_19672)
        {
            float2 param_187 = pixel;
            float3 param_188 = p;
            float3 param_189 = here;
            float3 param_190 = nSurf;
            _19684 = isRainRoofPixel(param_187, param_188, param_189, param_190);
        }
        else
        {
            _19684 = _19672;
        }
        bool onRoof = _19684;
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
