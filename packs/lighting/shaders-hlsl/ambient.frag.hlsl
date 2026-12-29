static const float _12725[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _12818[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _13155[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _13252[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
Texture2D<float4> footMap : register(t4, space2);
SamplerState _footMap_sampler : register(s4, space2);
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
    float dR2 = min(depthMap.Load(int3(clamp(fullPx + int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        float hMax = max(dL2, dR2);
        float vMax = max(dU2, dD2);
        bool _14041 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _14050;
        if (_14041)
        {
            _14050 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _14050 = _14041;
        }
        bool _14058;
        if (_14050)
        {
            _14058 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _14058 = _14050;
        }
        if (_14058)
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
    bool _14140 = bridge < 1.0f;
    bool _14148;
    if (_14140)
    {
        _14148 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _14148 = _14140;
    }
    return _14148 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _509;
    if (terrain)
    {
        _509 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _509 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _509;
    float _533;
    if (terrain)
    {
        _533 = key;
    }
    else
    {
        _533 = key - (0.800000011920928955078125f * h);
    }
    float s = _533;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _840;
    if (ground < 1.0f)
    {
        _840 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _840 = -100000.0f;
    }
    return _840;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2136 = size.x <= 0.0f;
    bool _2143;
    if (!_2136)
    {
        _2143 = size.y <= 0.0f;
    }
    else
    {
        _2143 = _2136;
    }
    if (_2143)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2156;
    if (orientation == 1)
    {
        _2156 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2170;
        if (orientation == 2)
        {
            _2170 = size - _point;
        }
        else
        {
            float2 _2179;
            if (orientation == 3)
            {
                _2179 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2179 = _point;
            }
            _2170 = _2179;
        }
        _2156 = _2170;
    }
    float2 source = _2156;
    uint _2198_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2198_dummy_parameter));
    bool _2205 = mapSize.y >= (mapSize.x * 2);
    bool _2211;
    if (_2205)
    {
        _2211 = mapSize.x > 1;
    }
    else
    {
        _2211 = _2205;
    }
    int2 _2212;
    if (_2211)
    {
        _2212 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2212 = mapSize;
    }
    int2 baseSize = _2212;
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
    float2 _2001;
    if (orientation == 1)
    {
        _2001 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2015;
        if (orientation == 2)
        {
            _2015 = size - _point;
        }
        else
        {
            float2 _2024;
            if (orientation == 3)
            {
                _2024 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2024 = _point;
            }
            _2015 = _2024;
        }
        _2001 = _2015;
    }
    float2 source = _2001;
    bool _2042 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2050;
    if (!_2042)
    {
        _2050 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2050 = _2042;
    }
    if (_2050)
    {
        return fallback;
    }
    uint _2058_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2058_dummy_parameter));
    bool _2065 = mapSize.y >= (mapSize.x * 2);
    bool _2071;
    if (_2065)
    {
        _2071 = mapSize.x > 1;
    }
    else
    {
        _2071 = _2065;
    }
    int2 _2072;
    if (_2071)
    {
        _2072 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2072 = mapSize;
    }
    int2 baseSize = _2072;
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
    float _2309;
    if (slope > 0.100000001490116119384765625f)
    {
        _2309 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _2309 = 0.0f;
    }
    return _2309;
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
    float3 _857;
    if (lift.z > 0.5f)
    {
        _857 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _857 = 0.0f.xxx;
    }
    return _857;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _1000;
    if ((orient & 1) == 0)
    {
        _1000 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1000 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1000;
    int margin = int(ambient_frame.w + 0.5f);
    int _1021;
    if (hTiles > 0)
    {
        _1021 = hTiles + (2 * margin);
    }
    else
    {
        _1021 = size.x;
    }
    return _1021;
}

int indoorStories()
{
    uint _1039_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1039_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _1059 = (row < 0) || (row >= stories);
    bool _1066;
    if (!_1059)
    {
        _1066 = at.x < 0;
    }
    else
    {
        _1066 = _1059;
    }
    bool _1073;
    if (!_1066)
    {
        _1073 = at.y < 0;
    }
    else
    {
        _1073 = _1066;
    }
    bool _1082;
    if (!_1073)
    {
        _1082 = at.x >= size.x;
    }
    else
    {
        _1082 = _1073;
    }
    bool _1090;
    if (!_1082)
    {
        _1090 = at.y >= bandH;
    }
    else
    {
        _1090 = _1082;
    }
    if (_1090)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _1101 = band < 0;
    bool _1112;
    if (!_1101)
    {
        _1112 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _1112 = _1101;
    }
    if (_1112)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _1267_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1267_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    int stories = max(1, (size.y / max(1, (5 * bandH))));
    int2 param_1 = at;
    int param_2 = cat;
    int param_3 = row;
    int2 param_4 = size;
    int param_5 = bandH;
    int param_6 = stories;
    return maskCatFast(param_1, param_2, param_3, param_4, param_5, param_6);
}

float floorAt(int2 at, int row, float fallback)
{
    int2 param = at;
    int param_1 = 1;
    int param_2 = row;
    int code = maskCatAt(param, param_1, param_2);
    float _1304;
    if (code == 0)
    {
        _1304 = fallback;
    }
    else
    {
        _1304 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1304;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _10732_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _10732_dummy_parameter));
    if (mSize.x <= 1)
    {
        return 0.0f;
    }
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 param_1 = sceneXY;
    float param_2 = rawKey + 0.14000000059604644775390625f;
    bool param_3 = false;
    float2 param_4 = ambient_frame.xy;
    float3 shifted = lotPoint(param_1, param_2, param_3, param_4);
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
    float _10868;
    int _10916;
    int _10923;
    int _10945;
    float _10966;
    float _11082;
    float _11103;
    float2 _11123;
    float2 _11130;
    float2 _11141;
    float2 _11157;
    float2 _11168;
    float2 _11175;
    bool _11329;
    float _11489;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _10825 = cell.x < 0;
            bool _10832;
            if (!_10825)
            {
                _10832 = cell.y < 0;
            }
            else
            {
                _10832 = _10825;
            }
            bool _10841;
            if (!_10832)
            {
                _10841 = cell.x >= mSize.x;
            }
            else
            {
                _10841 = _10832;
            }
            bool _10849;
            if (!_10841)
            {
                _10849 = cell.y >= bandH;
            }
            else
            {
                _10849 = _10841;
            }
            if (_10849)
            {
                continue;
            }
            int2 param_5 = cell;
            int param_6 = 1;
            int param_7 = 0;
            int2 param_8 = mSize;
            int param_9 = bandH;
            int param_10 = stories;
            int baseCode = maskCatFast(param_5, param_6, param_7, param_8, param_9, param_10);
            if (baseCode == 0)
            {
                float2 param_11 = (float2(cell) + 0.5f.xx) - ambient_frame.w.xx;
                float param_12 = ambient_contact.w;
                _10868 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _10868 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _10868;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _10916 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _10923 = rBase - 1;
                    }
                    else
                    {
                        _10923 = rBase + 1;
                    }
                    _10916 = _10923;
                }
                int r = _10916;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _10945 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _10945 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _10945;
                if (rowCode == 0)
                {
                    _10966 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _10966 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _10966;
                bool _10991 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _11001;
                if (!_10991)
                {
                    _11001 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _11001 = _10991;
                }
                if (_11001)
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
                bool2 _11077 = (d <= 1).xx;
                float2 wn = float2(_11077.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _11077.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _11082 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _11082 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _11082;
                if (d <= 1)
                {
                    _11103 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _11103 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _11103;
                if (d == 0)
                {
                    _11123 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _11130 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _11141 = cMin;
                        }
                        else
                        {
                            _11141 = float2(cMin.x, cMax.y);
                        }
                        _11130 = _11141;
                    }
                    _11123 = _11130;
                }
                float2 segA = _11123;
                if (d == 0)
                {
                    _11157 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _11168 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _11175 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _11175 = cMax;
                        }
                        _11168 = _11175;
                    }
                    _11157 = _11168;
                }
                float2 segB = _11157;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _11239 = useR.xx;
                    float2 closest = float2(_11239.x ? clR.x : clS.x, _11239.y ? clR.y : clS.y);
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
                            _11329 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _11329 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _11329;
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
                    bool2 _11446 = useR_1.xx;
                    float2 closest_1 = float2(_11446.x ? clR_1.x : clS_1.x, _11446.y ? clR_1.y : clS_1.y);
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
                        _11489 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _11489 = 0.0f;
                    }
                    float endPen_1 = _11489;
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
                    bool2 _11627 = useR_2.xx;
                    float2 closest_2 = float2(_11627.x ? clR_2.x : clS_2.x, _11627.y ? clR_2.y : clS_2.y);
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
    bool _4729 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4739;
    if (!_4729)
    {
        _4739 = op0.x >= float(oSize.x);
    }
    else
    {
        _4739 = _4729;
    }
    bool _4748;
    if (!_4739)
    {
        _4748 = op0.y >= float(halfH);
    }
    else
    {
        _4748 = _4739;
    }
    if (_4748)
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
    bool _4812 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4822;
    if (!_4812)
    {
        _4822 = op1.x >= float(oSize.x);
    }
    else
    {
        _4822 = _4812;
    }
    bool _4831;
    if (!_4822)
    {
        _4831 = op1.y >= float(halfH);
    }
    else
    {
        _4831 = _4822;
    }
    if (_4831)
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

float indoors(float3 lot)
{
    uint _1490_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1490_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1542;
    float _1555;
    float2 _1676;
    float2 _1684;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1542 = f.x;
        }
        else
        {
            _1542 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1555 = f.y;
        }
        else
        {
            _1555 = 1.0f - f.y;
        }
        float weight = _1542 * _1555;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_1 = at;
        int param_2 = 1;
        int param_3 = 0;
        int2 param_4 = mSize;
        int param_5 = bandH;
        int param_6 = stories;
        int baseCode = maskCatFast(param_1, param_2, param_3, param_4, param_5, param_6);
        if (baseCode == 0)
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
        int2 param_7 = at;
        int param_8 = 0;
        int param_9 = row;
        int2 param_10 = mSize;
        int param_11 = bandH;
        int param_12 = stories;
        if (maskCatFast(param_7, param_8, param_9, param_10, param_11, param_12) < 2)
        {
            continue;
        }
        int2 param_13 = at;
        int param_14 = 2;
        int param_15 = row;
        int2 param_16 = mSize;
        int param_17 = bandH;
        int param_18 = stories;
        int part = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18) & 7;
        if (part == 0)
        {
            sum += weight;
            continue;
        }
        if (part == 1)
        {
            _1676 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1684 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1694 = (part == 3).xx;
                _1684 = float2(_1694.x ? (-1.0f).xx.x : 1.0f.xx.x, _1694.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1676 = _1684;
        }
        float2 toward = _1676;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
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

int effectiveRoomAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = 0;
    int param_2 = row;
    int code = maskCatAt(param, param_1, param_2);
    int room = code >> 1;
    if (room == 0)
    {
        return 0;
    }
    int2 param_3 = cell;
    int param_4 = 2;
    int param_5 = row;
    int part = maskCatAt(param_3, param_4, param_5) & 7;
    if (part == 0)
    {
        return room;
    }
    float2 _2848;
    if (part == 1)
    {
        _2848 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2854;
        if (part == 2)
        {
            _2854 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2860 = (part == 3).xx;
            _2854 = float2(_2860.x ? (-1.0f).xx.x : 1.0f.xx.x, _2860.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2848 = _2854;
    }
    float2 toward = _2848;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

float floorWallAO(float3 here)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    int2 param = cell;
    float param_1 = here.z;
    float param_2 = here.z;
    float param_3 = 0.1500000059604644775390625f;
    int row = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = cell;
    int param_5 = 3;
    int param_6 = row;
    int wallEdges = maskCatAt(param_4, param_5, param_6);
    int2 param_7 = cell;
    int param_8 = 4;
    int param_9 = row;
    int fenceEdges = maskCatAt(param_7, param_8, param_9);
    int2 param_10 = cell;
    int param_11 = row;
    float2 param_12 = u;
    int rHere = effectiveRoomAt(param_10, param_11, param_12);
    uint _10119_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _10119_dummy_parameter)));
    float occ = 0.0f;
    float _10133;
    float _10141;
    float _10150;
    int2 _10247;
    int2 _10254;
    float2 _10268;
    float2 _10277;
    float2 _10286;
    float2 _10327;
    float2 _10336;
    float2 _10345;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _10133 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _10141 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _10150 = u.y;
                }
                else
                {
                    _10150 = 1.0f - u.y;
                }
                _10141 = _10150;
            }
            _10133 = _10141;
        }
        float dist = _10133;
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
                _10247 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _10254 = int2(1, 0);
                }
                else
                {
                    bool2 _10261 = (d == 2).xx;
                    _10254 = int2(_10261.x ? int2(0, -1).x : int2(0, 1).x, _10261.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _10247 = _10254;
            }
            int2 _step = _10247;
            if (d == 0)
            {
                _10268 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _10277 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _10286 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _10286 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _10277 = _10286;
                }
                _10268 = _10277;
            }
            float2 nbrU = _10268;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _10311 = rHere == rNbr;
            bool _10320;
            if (!_10311)
            {
                _10320 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _10320 = _10311;
            }
            if (_10320)
            {
                continue;
            }
            if (d == 0)
            {
                _10327 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _10336 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _10345 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _10345 = float2(u.x, 1.0f);
                    }
                    _10336 = _10345;
                }
                _10327 = _10336;
            }
            float2 edgeLocal = _10327;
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
            int2 param_16 = cell;
            int param_17 = 2;
            int param_18 = row;
            int part = maskCatAt(param_16, param_17, param_18) & 7;
            if (part != 0)
            {
                float _10623;
                if (part <= 2)
                {
                    _10623 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _10623 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _10623;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _10650;
                    if (part <= 2)
                    {
                        _10650 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _10650 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _10650;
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

float dynamicSimOccAt(float3 q, float pad)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
    uint _4480_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _4480_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _4493 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _4503;
    if (!_4493)
    {
        float2 _4500 = wSize - 0.5f.xx;
        _4503 = any(bool2(wp.x >= _4500.x, wp.y >= _4500.y));
    }
    else
    {
        _4503 = _4493;
    }
    if (_4503)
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
    bool _12601 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _12611;
    if (!_12601)
    {
        _12611 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _12611 = _12601;
    }
    bool _12621;
    if (!_12611)
    {
        _12621 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _12621 = _12611;
    }
    bool _12631;
    if (!_12621)
    {
        _12631 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _12631 = _12621;
    }
    if (_12631)
    {
        return 0.0f;
    }
    uint _12638_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _12638_dummy_parameter)));
    bool _12643 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _12653;
    if (!_12643)
    {
        float2 _12650 = wSize - 8.0f.xx;
        _12653 = any(bool2(wpC.x >= _12650.x, wpC.y >= _12650.y));
    }
    else
    {
        _12653 = _12643;
    }
    if (_12653)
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
        float wy = _12725[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.0500000007450580596923828125f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_12725[ix + 2] * wy));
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
    bool _12407 = p.x < (-0.5f);
    bool _12414;
    if (!_12407)
    {
        _12414 = p.y < (-0.5f);
    }
    else
    {
        _12414 = _12407;
    }
    bool _12423;
    if (!_12414)
    {
        _12423 = p.x >= float(aoSize);
    }
    else
    {
        _12423 = _12414;
    }
    bool _12432;
    if (!_12423)
    {
        _12432 = p.y >= float(aoSize);
    }
    else
    {
        _12432 = _12423;
    }
    if (_12432)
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
        float sy = ambient_view.y + ((snapScene.y + _12818[r]) * scale);
        bool _12829 = sy < 0.0f;
        bool _12838;
        if (!_12829)
        {
            _12838 = sy > float(limit.y);
        }
        else
        {
            _12838 = _12829;
        }
        if (_12838)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _12867 = sx < 0.0f;
            bool _12876;
            if (!_12867)
            {
                _12876 = sx > float(limit.x);
            }
            else
            {
                _12876 = _12867;
            }
            if (_12876)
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

float wallCornerAO(float3 here, float2 horizN)
{
    float2 planePos = here.xy + ambient_frame.w.xx;
    float2 at = planePos + (horizN * 0.100000001490116119384765625f);
    int2 baseCell = int2(floor(at - 0.5f.xx));
    float occ = 0.0f;
    int2 _11974;
    int2 _11980;
    float2 _12007;
    float2 _12014;
    float2 _12025;
    float2 _12041;
    float2 _12052;
    float2 _12059;
    float2 _12093;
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
                    _11974 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _11980 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _11986 = (d == 2).xx;
                        _11980 = int2(_11986.x ? int2(0, -1).x : int2(0, 1).x, _11986.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _11974 = _11980;
                }
                int2 _step = _11974;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _12007 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _12014 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12025 = cMin;
                        }
                        else
                        {
                            _12025 = float2(cMin.x, cMax.y);
                        }
                        _12014 = _12025;
                    }
                    _12007 = _12014;
                }
                float2 segA = _12007;
                if (d == 0)
                {
                    _12041 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _12052 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12059 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _12059 = cMax;
                        }
                        _12052 = _12059;
                    }
                    _12041 = _12052;
                }
                float2 segB = _12041;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _12093 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _12093 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _12093;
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
    int _1376;
    if (diagonal)
    {
        _1376 = 5;
    }
    else
    {
        _1376 = (normal.x > 0.5f) ? 4 : 1;
    }
    int outward = _1376;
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
    float _3383;
    if (f00 == 0)
    {
        _3383 = 0.0f;
    }
    else
    {
        _3383 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _3383;
    float _3415;
    if (f10 == 0)
    {
        _3415 = 0.0f;
    }
    else
    {
        _3415 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _3415;
    float _3447;
    if (f01 == 0)
    {
        _3447 = 0.0f;
    }
    else
    {
        _3447 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _3447;
    float _3479;
    if (f11 == 0)
    {
        _3479 = 0.0f;
    }
    else
    {
        _3479 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3479;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _4313 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4323;
    if (!_4313)
    {
        _4323 = op0.x >= float(oSize.x);
    }
    else
    {
        _4323 = _4313;
    }
    bool _4332;
    if (!_4323)
    {
        _4332 = op0.y >= float(halfH);
    }
    else
    {
        _4332 = _4323;
    }
    if (_4332)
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
    bool _4399 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4409;
    if (!_4399)
    {
        _4409 = op1.x >= float(oSize.x);
    }
    else
    {
        _4409 = _4399;
    }
    bool _4418;
    if (!_4409)
    {
        _4418 = op1.y >= float(halfH);
    }
    else
    {
        _4418 = _4409;
    }
    if (_4418)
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
    float _13231;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _13155[i];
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
            _13231 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _13231 = 0.0f;
        }
        float occ = _13231;
        sum += (occ * _13252[i]);
        wSum += _13252[i];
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
    bool _13316 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13326;
    if (!_13316)
    {
        _13326 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13326 = _13316;
    }
    bool _13336;
    if (!_13326)
    {
        _13336 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13336 = _13326;
    }
    bool _13346;
    if (!_13336)
    {
        _13346 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13346 = _13336;
    }
    if (_13346)
    {
        return 0.0f;
    }
    uint _13353_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13353_dummy_parameter)));
    bool _13358 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _13368;
    if (!_13358)
    {
        float2 _13365 = wSize - 6.0f.xx;
        _13368 = any(bool2(wp.x >= _13365.x, wp.y >= _13365.y));
    }
    else
    {
        _13368 = _13358;
    }
    if (_13368)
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
    float3 param_1 = float3(here.xy + (horizN * 0.14000000059604644775390625f), here.z);
    float param_2 = 0.14000000059604644775390625f;
    float o0 = dynamicSimOccAt(param_1, param_2);
    float3 param_3 = float3((here.xy + (horizN * 0.25f)) + (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_4 = 0.1500000059604644775390625f;
    float o1 = dynamicSimOccAt(param_3, param_4);
    float3 param_5 = float3((here.xy + (horizN * 0.25f)) - (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_6 = 0.1500000059604644775390625f;
    float o2 = dynamicSimOccAt(param_5, param_6);
    float3 param_7 = float3(here.xy + (horizN * 0.37999999523162841796875f), here.z - 0.0599999986588954925537109375f);
    float param_8 = 0.1599999964237213134765625f;
    float o3 = dynamicSimOccAt(param_7, param_8);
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
    float _11779;
    float _11787;
    float _11796;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _11779 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _11787 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _11796 = u.y;
                }
                else
                {
                    _11796 = 1.0f - u.y;
                }
                _11787 = _11796;
            }
            _11779 = _11787;
        }
        float dist = _11779;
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

bool inCellPart(int part, float2 localU)
{
    if (part == 0)
    {
        return true;
    }
    float2 _5718;
    if (part == 1)
    {
        _5718 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5724;
        if (part == 2)
        {
            _5724 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5730 = (part == 3).xx;
            _5724 = float2(_5730.x ? (-1.0f).xx.x : 1.0f.xx.x, _5730.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5718 = _5724;
    }
    float2 toward = _5718;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot)
{
    bool3 _6900 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_6900.x ? here.x : lampLot.x, _6900.y ? here.y : lampLot.y, _6900.z ? here.z : lampLot.z);
    bool3 _6910 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_6910.x ? lampLot.x : here.x, _6910.y ? lampLot.y : here.y, _6910.z ? lampLot.z : here.z);
    int2 hiCell = int2(floor(hi.xy + ambient_frame.w.xx));
    int2 param = hiCell;
    int param_1 = 1;
    int param_2 = 0;
    if (maskCatAt(param, param_1, param_2) == 0)
    {
        return 1.0f;
    }
    int2 param_3 = hiCell;
    int param_4 = 0;
    float param_5 = lo.z;
    float topZ = floorAt(param_3, param_4, param_5);
    float depth = topZ - lo.z;
    bool _6944 = depth < 0.0599999986588954925537109375f;
    bool _6953;
    if (!_6944)
    {
        _6953 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _6953 = _6944;
    }
    if (_6953)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _6983;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _6983 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _6983 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _6983) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param_6 = c;
    int param_7 = 2;
    int param_8 = 0;
    int bits = maskCatAt(param_6, param_7, param_8);
    bool _7010 = (bits & 8) == 0;
    bool _7025;
    if (!_7010)
    {
        int2 param_9 = c;
        int param_10 = 0;
        float param_11 = topZ - 1.0f;
        _7025 = abs(floorAt(param_9, param_10, param_11) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _7025 = _7010;
    }
    bool _7039;
    if (!_7025)
    {
        int param_12 = bits & 7;
        float2 param_13 = p - float2(c);
        _7039 = !inCellPart(param_12, param_13);
    }
    else
    {
        _7039 = _7025;
    }
    if (_7039)
    {
        return 1.0f;
    }
    return 1.0f - smoothstep(0.0599999986588954925537109375f, 0.14000000059604644775390625f, depth);
}

bool hasFloorSlabAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = 1;
    int param_2 = row;
    if (maskCatAt(param, param_1, param_2) == 0)
    {
        return false;
    }
    int2 param_3 = cell;
    int param_4 = 2;
    int param_5 = row;
    int param_6 = maskCatAt(param_3, param_4, param_5) & 7;
    float2 param_7 = localU;
    return inCellPart(param_6, param_7);
}

float lampFloorVis(float3 here, float3 lampLot, float onFlatFloor)
{
    float3 param = here;
    float3 param_1 = lampLot;
    float foundationVis = lampFoundationVis(param, param_1);
    if (foundationVis <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    int stories = indoorStories();
    if (stories <= 1)
    {
        return foundationVis;
    }
    int2 hCell = int2(floor(here.xy + ambient_frame.w.xx));
    int2 lCell = int2(floor(lampLot.xy + ambient_frame.w.xx));
    float zMin = min(here.z, lampLot.z);
    int2 param_2 = hCell;
    int param_3 = 0;
    float param_4 = -10000.0f;
    int2 param_5 = lCell;
    int param_6 = 0;
    float param_7 = -10000.0f;
    float base0 = max(floorAt(param_2, param_3, param_4), floorAt(param_5, param_6, param_7));
    if (base0 < (-1000.0f))
    {
        base0 = zMin;
    }
    float zMax = max(here.z, lampLot.z);
    float dz = here.z - lampLot.z;
    int sMin = max(1, int(floor(((zMin - base0) - 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    int sMax = min((stories - 1), int(ceil(((zMax - base0) + 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    float _7202;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _7161 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _7168;
        if (_7161)
        {
            _7168 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7168 = _7161;
        }
        bool between = _7168;
        bool _7171 = onFlatFloor > 0.5f;
        bool _7180;
        if (_7171)
        {
            _7180 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _7180 = _7171;
        }
        bool _7189;
        if (_7180)
        {
            _7189 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7189 = _7180;
        }
        bool underReceiverFloor = _7189;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _7202 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _7202 = 1.0f;
        }
        float t = _7202;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_8 = c;
        int param_9 = s;
        float param_10 = nomZ;
        float slabZ = floorAt(param_8, param_9, param_10);
        bool _7242 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _7249;
        if (_7242)
        {
            _7249 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7249 = _7242;
        }
        bool slabBetween = _7249;
        bool _7252 = onFlatFloor > 0.5f;
        bool _7260;
        if (_7252)
        {
            _7260 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _7260 = _7252;
        }
        bool _7269;
        if (_7260)
        {
            _7269 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7269 = _7260;
        }
        bool slabUnderFloor = _7269;
        bool _7272 = slabBetween || slabUnderFloor;
        bool _7285;
        if (_7272)
        {
            int2 param_11 = c;
            int param_12 = s;
            float2 param_13 = p - float2(c);
            _7285 = hasFloorSlabAt(param_11, param_12, param_13);
        }
        else
        {
            _7285 = _7272;
        }
        if (_7285)
        {
            return 0.0f;
        }
    }
    return foundationVis;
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
    uint _7329_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _7329_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int stories = max(1, (maskTexSize.y / max(1, (5 * maskBandH))));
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
    float _7467;
    float _7538;
    float _7561;
    float _7637;
    int2 _7713;
    float _7747;
    float2 _7785;
    int _7801;
    int _7822;
    float _7856;
    int2 _7922;
    for (int i = 0; i < 28; i++)
    {
        bool _7407 = cell.x < 0;
        bool _7413;
        if (_7407)
        {
            _7413 = stepDir.x <= 0;
        }
        else
        {
            _7413 = _7407;
        }
        bool _7428;
        if (!_7413)
        {
            bool _7421 = cell.x >= maskTexSize.x;
            bool _7427;
            if (_7421)
            {
                _7427 = stepDir.x >= 0;
            }
            else
            {
                _7427 = _7421;
            }
            _7428 = _7427;
        }
        else
        {
            _7428 = _7413;
        }
        bool _7441;
        if (!_7428)
        {
            bool _7434 = cell.y < 0;
            bool _7440;
            if (_7434)
            {
                _7440 = stepDir.y <= 0;
            }
            else
            {
                _7440 = _7434;
            }
            _7441 = _7440;
        }
        else
        {
            _7441 = _7428;
        }
        bool _7455;
        if (!_7441)
        {
            bool _7448 = cell.y >= maskBandH;
            bool _7454;
            if (_7448)
            {
                _7454 = stepDir.y >= 0;
            }
            else
            {
                _7454 = _7448;
            }
            _7455 = _7454;
        }
        else
        {
            _7455 = _7441;
        }
        if (_7455)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _7467 = next.x;
        }
        else
        {
            _7467 = next.y;
        }
        float t = _7467;
        float segEnd = min(t, maxT);
        int2 param_1 = cell;
        int param_2 = 1;
        int param_3 = 0;
        int cellCode0 = maskCatAt(param_1, param_2, param_3);
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            int2 param_4 = cell;
            int param_5 = 2;
            int param_6 = rowCell;
            int part = maskCatAt(param_4, param_5, param_6) & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _7538 = direction.x - direction.y;
                }
                else
                {
                    _7538 = direction.x + direction.y;
                }
                float denom = _7538;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _7561 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _7561 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _7561;
                    bool _7601 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _7608;
                    if (_7601)
                    {
                        _7608 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _7608 = _7601;
                    }
                    if (_7608)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _7624 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _7631;
                        if (_7624)
                        {
                            _7631 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _7631 = _7624;
                        }
                        if (_7631)
                        {
                            if (rowCell == 0)
                            {
                                _7637 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _7637 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _7637;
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
        if (t > 0.02999999932944774627685546875f)
        {
            if (alongX)
            {
                _7713 = int2(stepDir.x, 0);
            }
            else
            {
                _7713 = int2(0, stepDir.y);
            }
            int2 to = cell + _7713;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _7747 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _7747 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _7747;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _7785 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _7785 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _7785;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _7801 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _7801 = 0;
                }
                int roomA = _7801;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _7822 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _7822 = 0;
                }
                int roomB = _7822;
                bool _7842 = roomA != roomB;
                bool _7850;
                if (_7842)
                {
                    _7850 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _7850 = _7842;
                }
                if (_7850)
                {
                    if (row == 0)
                    {
                        _7856 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _7856 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _7856;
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
        }
        else
        {
            if (alongX)
            {
                _7922 = int2(stepDir.x, 0);
            }
            else
            {
                _7922 = int2(0, stepDir.y);
            }
            cell += _7922;
        }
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

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int vAoSize, int vAoYBase, float2 lotSz)
{
    bool _5194 = xy.x < (-0.449999988079071044921875f);
    bool _5201;
    if (!_5194)
    {
        _5201 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _5201 = _5194;
    }
    bool _5211;
    if (!_5201)
    {
        _5211 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _5211 = _5201;
    }
    bool _5221;
    if (!_5211)
    {
        _5221 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _5221 = _5211;
    }
    if (_5221)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _5252 = allMaxB == 0;
    bool _5265;
    if (!_5252)
    {
        _5265 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5265 = _5252;
    }
    if (_5265)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _5284 = allMinB > 0;
    bool _5295;
    if (_5284)
    {
        _5295 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _5295 = _5284;
    }
    if (_5295)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _5315 = s1MaxB == 0;
    bool _5326;
    if (!_5315)
    {
        _5326 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5326 = _5315;
    }
    if (_5326)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _5345 = upMinB == 0;
        bool _5356;
        if (!_5345)
        {
            _5356 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5356 = _5345;
        }
        if (_5356)
        {
            return false;
        }
    }
    return true;
}

float sampleHullIntervalSlice(float2 op, float kMin, float kMax, float pad, float kTop, int yOffset, int2 sliceMax, float2 invVSize)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    int2 gi = clamp(i0, int2(0, 0), max((sliceMax - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + float2(1.0f, float(yOffset) + 1.0f)) * invVSize;
    float4 gR = voxelMap.GatherRed(_voxelMap_sampler, gUv) * 255.0f;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    bool _3584 = maxR < 0.5f;
    bool _3595;
    if (!_3584)
    {
        _3595 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _3595 = _3584;
    }
    if (_3595)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _3609 = gR.x > 0.5f;
    bool _3619;
    if (_3609)
    {
        _3619 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _3619 = _3609;
    }
    bool _3630;
    if (_3619)
    {
        _3630 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _3630 = _3619;
    }
    bool _3633 = gR.y > 0.5f;
    bool _3643;
    if (_3633)
    {
        _3643 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _3643 = _3633;
    }
    bool _3653;
    if (_3643)
    {
        _3653 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _3653 = _3643;
    }
    bool _3656 = gR.z > 0.5f;
    bool _3666;
    if (_3656)
    {
        _3666 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _3666 = _3656;
    }
    bool _3676;
    if (_3666)
    {
        _3676 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _3676 = _3666;
    }
    bool _3679 = gR.w > 0.5f;
    bool _3689;
    if (_3679)
    {
        _3689 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _3689 = _3679;
    }
    bool _3699;
    if (_3689)
    {
        _3699 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _3699 = _3689;
    }
    bool4 cand = bool4(_3630, _3653, _3676, _3699);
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
    float _3931;
    if (f00 == 0)
    {
        _3931 = 0.0f;
    }
    else
    {
        _3931 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _3931;
    float _3965;
    if (f10 == 0)
    {
        _3965 = 0.0f;
    }
    else
    {
        _3965 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _3965;
    float _3999;
    if (f01 == 0)
    {
        _3999 = 0.0f;
    }
    else
    {
        _3999 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _3999;
    float _4033;
    if (f11 == 0)
    {
        _4033 = 0.0f;
    }
    else
    {
        _4033 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4033;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4105 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4115;
    if (!_4105)
    {
        _4115 = op0.x >= float(oSize.x);
    }
    else
    {
        _4115 = _4105;
    }
    bool _4124;
    if (!_4115)
    {
        _4124 = op0.y >= float(halfH);
    }
    else
    {
        _4124 = _4115;
    }
    if (_4124)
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
    bool _4212 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4222;
    if (!_4212)
    {
        _4222 = op1.x >= float(oSize.x);
    }
    else
    {
        _4222 = _4212;
    }
    bool _4231;
    if (!_4222)
    {
        _4231 = op1.y >= float(halfH);
    }
    else
    {
        _4231 = _4222;
    }
    if (_4231)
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
    float2 _5393 = (-marginPx).xx;
    bool _5395 = any(bool2(op0Mid.x < _5393.x, op0Mid.y < _5393.y));
    bool _5407;
    if (!_5395)
    {
        _5407 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5407 = _5395;
    }
    bool _5418;
    if (!_5407)
    {
        _5418 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5418 = _5407;
    }
    if (_5418)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5459 = (-marginPx).xx;
    bool _5461 = any(bool2(op1Mid.x < _5459.x, op1Mid.y < _5459.y));
    bool _5473;
    if (!_5461)
    {
        _5473 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5473 = _5461;
    }
    bool _5484;
    if (!_5473)
    {
        _5484 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5484 = _5473;
    }
    if (_5484)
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
    if (laneLit.x > 0.006000000052154064178466796875f)
    {
        float3 param_10 = qMid - offA;
        float3 param_11 = halfStepQ;
        float param_12 = pad;
        float param_13 = kTop;
        int2 param_14 = oSize;
        int param_15 = halfH;
        float param_16 = topMarginHalf;
        int2 param_17 = sliceMax;
        float2 param_18 = lotSz;
        float2 param_19 = invVSize;
        float occ0 = evalHullInterval3D(param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19) * distFade;
        laneLit.x = min(laneLit.x, 1.0f - occ0);
    }
    if (laneLit.y > 0.006000000052154064178466796875f)
    {
        float3 param_20 = qMid - offB;
        float3 param_21 = halfStepQ;
        float param_22 = pad;
        float param_23 = kTop;
        int2 param_24 = oSize;
        int param_25 = halfH;
        float param_26 = topMarginHalf;
        int2 param_27 = sliceMax;
        float2 param_28 = lotSz;
        float2 param_29 = invVSize;
        float occ1 = evalHullInterval3D(param_20, param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29) * distFade;
        laneLit.y = min(laneLit.y, 1.0f - occ1);
    }
    if (laneLit.z > 0.006000000052154064178466796875f)
    {
        float3 param_30 = qMid + offB;
        float3 param_31 = halfStepQ;
        float param_32 = pad;
        float param_33 = kTop;
        int2 param_34 = oSize;
        int param_35 = halfH;
        float param_36 = topMarginHalf;
        int2 param_37 = sliceMax;
        float2 param_38 = lotSz;
        float2 param_39 = invVSize;
        float occ2 = evalHullInterval3D(param_30, param_31, param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39) * distFade;
        laneLit.z = min(laneLit.z, 1.0f - occ2);
    }
    if (laneLit.w > 0.006000000052154064178466796875f)
    {
        float3 param_40 = qMid + offA;
        float3 param_41 = halfStepQ;
        float param_42 = pad;
        float param_43 = kTop;
        int2 param_44 = oSize;
        int param_45 = halfH;
        float param_46 = topMarginHalf;
        int2 param_47 = sliceMax;
        float2 param_48 = lotSz;
        float2 param_49 = invVSize;
        float occ3 = evalHullInterval3D(param_40, param_41, param_42, param_43, param_44, param_45, param_46, param_47, param_48, param_49) * distFade;
        laneLit.w = min(laneLit.w, 1.0f - occ3);
    }
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _4862 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _4872;
    if (!_4862)
    {
        float2 _4869 = wSize - 0.5f.xx;
        _4872 = any(bool2(wp.x >= _4869.x, wp.y >= _4869.y));
    }
    else
    {
        _4872 = _4862;
    }
    if (_4872)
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
    bool _5014 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _5025;
    if (!_5014)
    {
        _5025 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _5025 = _5014;
    }
    bool _5036;
    if (!_5025)
    {
        _5036 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _5036 = _5025;
    }
    bool _5047;
    if (!_5036)
    {
        _5047 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _5047 = _5036;
    }
    if (_5047)
    {
        return;
    }
    bool _5055 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _5065;
    if (!_5055)
    {
        float2 _5062 = wSize + 3.0f.xx;
        _5065 = any(bool2(wpMid.x >= _5062.x, wpMid.y >= _5062.y));
    }
    else
    {
        _5065 = _5055;
    }
    if (_5065)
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
            float2 param = wpMid;
            float2 param_1 = wSize;
            float param_2 = kMin;
            float param_3 = kMax;
            float param_4 = pad;
            float occ = dynamicSimOccInterval(param, param_1, param_2, param_3, param_4) * distFade;
            simLaneLit = min(simLaneLit, (1.0f - occ).xx);
        }
        return;
    }
    float2 off = sunPerp * (0.449999988079071044921875f * rPx);
    if (simLaneLit.x > 0.006000000052154064178466796875f)
    {
        float2 param_5 = wpMid - off;
        float2 param_6 = wSize;
        float param_7 = kMin;
        float param_8 = kMax;
        float param_9 = pad;
        float occ0 = dynamicSimOccInterval(param_5, param_6, param_7, param_8, param_9) * distFade;
        simLaneLit.x = min(simLaneLit.x, 1.0f - occ0);
    }
    if (simLaneLit.y > 0.006000000052154064178466796875f)
    {
        float2 param_10 = wpMid + off;
        float2 param_11 = wSize;
        float param_12 = kMin;
        float param_13 = kMax;
        float param_14 = pad;
        float occ1 = dynamicSimOccInterval(param_10, param_11, param_12, param_13, param_14) * distFade;
        simLaneLit.y = min(simLaneLit.y, 1.0f - occ1);
    }
}

float2 hiddenAtWorld(float2 wp, float key, float2 wSize, float shellDepth, float frontSoft)
{
    bool _2378 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _2388;
    if (!_2378)
    {
        float2 _2385 = wSize - 1.0f.xx;
        _2388 = any(bool2(wp.x >= _2385.x, wp.y >= _2385.y));
    }
    else
    {
        _2388 = _2378;
    }
    if (_2388)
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
        uint _2634_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2634_dummy_parameter)));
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
    bool _2705 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2714;
    if (!_2705)
    {
        _2714 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2714 = _2705;
    }
    bool _2723;
    if (!_2714)
    {
        _2723 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2723 = _2714;
    }
    if (_2723)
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
    uint _8057_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8057_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _8067_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8067_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _8081_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8081_dummy_parameter)));
    int _8085;
    if (hasVoxels)
    {
        int2 param = vSize;
        _8085 = voxelAoRows(param);
    }
    else
    {
        _8085 = 1;
    }
    int vAoRows = _8085;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _8112 = hasVoxels && (vAoSize > 0);
    bool _8121;
    if (_8112)
    {
        _8121 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _8121 = _8112;
    }
    bool hasColBounds = _8121;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _8163;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8163 = rayProj / projLen.xx;
    }
    else
    {
        _8163 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _8163;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _8229;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8229 = outDir.xy / horizLen.xx;
    }
    else
    {
        _8229 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _8229;
    float2 _8242;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8242 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _8242 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _8242;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _8270 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_8270.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _8270.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _8270.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _8287 = ambient_shadowView.w > 0.5f;
    bool _8295;
    if (_8287)
    {
        _8295 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _8295 = _8287;
    }
    if (_8295)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _8343 = segMax.x >= ambient_dynShadowBounds.x;
        bool _8351;
        if (_8343)
        {
            _8351 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _8351 = _8343;
        }
        bool _8359;
        if (_8351)
        {
            _8359 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _8359 = _8351;
        }
        bool _8367;
        if (_8359)
        {
            _8367 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _8367 = _8359;
        }
        hasSimInLampRay = _8367;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _8517;
    float _8621;
    float _8901;
    float _9101;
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
        if ((hasVoxels && hasColBounds) && (!hasSimInLampRay))
        {
            float3 qStart = lampLot + (outDir * r);
            float3 param_3 = qStart;
            float3 param_4 = lampLot;
            bool param_5 = isFire;
            bool _8439 = lampSampleMode(param_3, param_4, param_5) == 1;
            bool _8445;
            if (_8439)
            {
                _8445 = qStart.x >= 0.0f;
            }
            else
            {
                _8445 = _8439;
            }
            bool _8451;
            if (_8445)
            {
                _8451 = qStart.y >= 0.0f;
            }
            else
            {
                _8451 = _8445;
            }
            bool _8459;
            if (_8451)
            {
                _8459 = qStart.x < lotSz.x;
            }
            else
            {
                _8459 = _8451;
            }
            bool _8467;
            if (_8459)
            {
                _8467 = qStart.y < lotSz.y;
            }
            else
            {
                _8467 = _8459;
            }
            if (_8467)
            {
                int2 cg0 = clamp(int2(floor(qStart.xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
                int y0 = vAoYBase + cg0.y;
                int m0 = int((voxelMap.Load(int3(int2(cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                if (m0 == 0)
                {
                    int dCheb = int((voxelMap.Load(int3(int2(vAoSize + cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                    if (dCheb >= 2)
                    {
                        _8517 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _8517 = rNext;
                    }
                    r = _8517;
                    continue;
                }
            }
        }
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float3 param_6 = q;
        float3 param_7 = lampLot;
        bool param_8 = isFire;
        int sampleMode = lampSampleMode(param_6, param_7, param_8);
        if (sampleMode != 0)
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _8571 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _8580;
            if (_8571)
            {
                float2 _8577 = gridSize - 1.0f.xx;
                _8580 = all(bool2(texel.x <= _8577.x, texel.y <= _8577.y));
            }
            else
            {
                _8580 = _8571;
            }
            if (_8580)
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
                        _8621 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _8621 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _8621;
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
                        bool _8688 = !hasColBounds;
                        bool _8712;
                        if (!_8688)
                        {
                            float2 param_9 = q.xy;
                            float param_10 = q.z - halfDz;
                            float param_11 = q.z + halfDz;
                            int param_12 = vAoSize;
                            int param_13 = vAoYBase;
                            float2 param_14 = lotSz;
                            _8712 = voxelColumnOverlap(param_9, param_10, param_11, param_12, param_13, param_14);
                        }
                        else
                        {
                            _8712 = _8688;
                        }
                        if (_8712)
                        {
                            float3 param_15 = q;
                            float3 param_16 = dQ;
                            float3 param_17 = coneU;
                            float3 param_18 = coneV;
                            float param_19 = rTiles;
                            float param_20 = pad;
                            float param_21 = kTop;
                            float param_22 = fade;
                            int2 param_23 = vSize;
                            int param_24 = vHalfH;
                            float param_25 = vTopMarginHalf;
                            int2 param_26 = vSliceMax;
                            float2 param_27 = lotSz;
                            float2 param_28 = invVSize;
                            float4 param_29 = laneLit;
                            stepHullCone4(param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29);
                            laneLit = param_29;
                        }
                    }
                    else
                    {
                        float3 qA = float3(lampLot.xy + (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        float3 qB = float3(lampLot.xy - (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        bool _8771 = !hasColBounds;
                        bool _8818;
                        if (!_8771)
                        {
                            float2 param_30 = qA.xy;
                            float param_31 = q.z - halfDz;
                            float param_32 = q.z + halfDz;
                            int param_33 = vAoSize;
                            int param_34 = vAoYBase;
                            float2 param_35 = lotSz;
                            bool _8794 = voxelColumnOverlap(param_30, param_31, param_32, param_33, param_34, param_35);
                            bool _8817;
                            if (_8794)
                            {
                                float2 param_36 = qB.xy;
                                float param_37 = q.z - halfDz;
                                float param_38 = q.z + halfDz;
                                int param_39 = vAoSize;
                                int param_40 = vAoYBase;
                                float2 param_41 = lotSz;
                                _8817 = voxelColumnOverlap(param_36, param_37, param_38, param_39, param_40, param_41);
                            }
                            else
                            {
                                _8817 = _8794;
                            }
                            _8818 = _8817;
                        }
                        else
                        {
                            _8818 = _8771;
                        }
                        if (_8818)
                        {
                            float4 litA = laneLit;
                            float4 litB = laneLit;
                            float3 param_42 = qA;
                            float3 param_43 = dQ;
                            float3 param_44 = coneU;
                            float3 param_45 = coneV;
                            float param_46 = rTiles;
                            float param_47 = pad;
                            float param_48 = kTop;
                            float param_49 = fade;
                            int2 param_50 = vSize;
                            int param_51 = vHalfH;
                            float param_52 = vTopMarginHalf;
                            int2 param_53 = vSliceMax;
                            float2 param_54 = lotSz;
                            float2 param_55 = invVSize;
                            float4 param_56 = litA;
                            stepHullCone4(param_42, param_43, param_44, param_45, param_46, param_47, param_48, param_49, param_50, param_51, param_52, param_53, param_54, param_55, param_56);
                            litA = param_56;
                            float3 param_57 = qB;
                            float3 param_58 = dQ;
                            float3 param_59 = coneU;
                            float3 param_60 = coneV;
                            float param_61 = rTiles;
                            float param_62 = pad;
                            float param_63 = kTop;
                            float param_64 = fade;
                            int2 param_65 = vSize;
                            int param_66 = vHalfH;
                            float param_67 = vTopMarginHalf;
                            int2 param_68 = vSliceMax;
                            float2 param_69 = lotSz;
                            float2 param_70 = invVSize;
                            float4 param_71 = litB;
                            stepHullCone4(param_57, param_58, param_59, param_60, param_61, param_62, param_63, param_64, param_65, param_66, param_67, param_68, param_69, param_70, param_71);
                            litB = param_71;
                            laneLit = max(litA, litB);
                        }
                    }
                    if (hasSimInLampRay && (sampleMode == 1))
                    {
                        if (onSim > 0.5f)
                        {
                            _8901 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _8901 = 1.0f;
                        }
                        float simLampGuard = _8901;
                        if (simLampGuard > 0.00999999977648258209228515625f)
                        {
                            float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                            float3 param_72 = lampLot + (simRay * rMid);
                            float3 param_73 = simRay * stepLen;
                            float param_74 = 0.180000007152557373046875f;
                            float param_75 = rSimPx;
                            float2 param_76 = rayPerp;
                            float param_77 = (((onFlatFloor > 0.5f) && (onSim < 0.5f)) ? sourceFade : fade) * simLampGuard;
                            float2 param_78 = wSize;
                            float2 param_79 = simLaneLit;
                            stepSimCone2(param_72, param_73, param_74, param_75, param_76, param_77, param_78, param_79);
                            simLaneLit = param_79;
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
                    bool _8982 = sampleMode == 1;
                    bool _8990;
                    if (_8982)
                    {
                        _8990 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _8990 = _8982;
                    }
                    if (_8990)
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
                                _9101 = solidRun + stepLen;
                            }
                            else
                            {
                                _9101 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _9101;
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
                        float3 param_80 = q;
                        float param_81 = spreadPx;
                        float2 param_82 = rayPerp;
                        float2 param_83 = rayDirPx;
                        float param_84 = keyPerPx;
                        float param_85 = shellDepth;
                        float param_86 = frontSoft;
                        float2 param_87 = diskJitter;
                        float2 seen = hiddenAtSoft(param_80, param_81, param_82, param_83, param_84, param_85, param_86, param_87);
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
    float3 _13570;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _13570 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _13570 = 0.0f.xxx;
    }
    return _13570;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _13587_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _13587_dummy_parameter));
    bool _13590 = bSize.x <= 1;
    bool _13598;
    if (!_13590)
    {
        _13598 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _13598 = _13590;
    }
    if (_13598)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _13611;
    if ((orient & 1) == 0)
    {
        _13611 = ambient_drift.zw;
    }
    else
    {
        _13611 = ambient_drift.wz;
    }
    float2 camLotSz = max(_13611, 1.0f.xx);
    bool2 _13628 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_13628.x ? horizN.x : 0.707106769084930419921875f.xx.x, _13628.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
    float frontPush = lerp(0.300000011920928955078125f, 0.0f, max(onFlatFloor, onDynamicSim));
    float2 probeXY = here.xy + (surfFwd * frontPush);
    float2 atHere = probeXY + ambient_frame.w.xx;
    int2 cellHere = int2(floor(atHere));
    int2 param = cellHere;
    float param_1 = here.z;
    float param_2 = here.z;
    float param_3 = 0.180000007152557373046875f;
    int levelRow = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = cellHere;
    int param_5 = levelRow;
    float2 param_6 = atHere - float2(cellHere);
    int roomHere = effectiveRoomAt(param_4, param_5, param_6);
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
    float2 _13778;
    float2 _13785;
    float2 _13792;
    float _13809;
    float _13816;
    float _13824;
    float _13832;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _13778 = off0;
        }
        else
        {
            if (k == 1)
            {
                _13785 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _13792 = off2;
                }
                else
                {
                    bool2 _13801 = (k == 3).xx;
                    _13792 = float2(_13801.x ? off3.x : off4.x, _13801.y ? off3.y : off4.y);
                }
                _13785 = _13792;
            }
            _13778 = _13785;
        }
        float2 offK = _13778;
        if (k == 0)
        {
            _13809 = w0;
        }
        else
        {
            if (k == 1)
            {
                _13816 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _13824 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _13832 = w14.z;
                    }
                    else
                    {
                        _13832 = w14.w;
                    }
                    _13824 = _13832;
                }
                _13816 = _13824;
            }
            _13809 = _13816;
        }
        float wK = _13809;
        float2 qXY = probeXY + offK;
        bool _13850 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _13858;
        if (!_13850)
        {
            _13858 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _13858 = _13850;
        }
        if (_13858)
        {
            continue;
        }
        float2 qAt = qXY + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        int2 param_7 = qCell;
        int param_8 = levelRow;
        float2 param_9 = qAt - float2(qCell);
        int qRoom = effectiveRoomAt(param_7, param_8, param_9);
        if (qRoom != roomHere)
        {
            continue;
        }
        float2 param_10 = qXY;
        int param_11 = levelRow;
        int param_12 = storiesCount;
        float2 param_13 = camLotSz;
        int2 param_14 = bSize;
        float3 b = sampleStoryBounce(param_10, param_11, param_12, param_13, param_14);
        acc += (b * wK);
        wSum += wK;
    }
    float3 _13913;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _13913 = acc / wSum.xxx;
    }
    else
    {
        _13913 = 0.0f.xxx;
    }
    return _13913;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1733;
    if (orientation == 1)
    {
        _1733 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1747;
        if (orientation == 2)
        {
            _1747 = size - camera;
        }
        else
        {
            float2 _1756;
            if (orientation == 3)
            {
                _1756 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1756 = camera;
            }
            _1747 = _1756;
        }
        _1733 = _1747;
    }
    return _1733;
}

bool pavedGround(float2 here)
{
    float2 param = here;
    float2 lot = lotSource(param);
    bool _6251 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _6263;
    if (!_6251)
    {
        float2 _6260 = ambient_drift.zw - 1.0f.xx;
        _6263 = any(bool2(lot.x >= _6260.x, lot.y >= _6260.y));
    }
    else
    {
        _6263 = _6251;
    }
    if (_6263)
    {
        float margin = ambient_drift.y;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _6283 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _6294;
        if (!_6283)
        {
            uint _6291_dummy_parameter;
            int2 _6291 = int2(spvTextureSize(seasonalSurface, uint(0), _6291_dummy_parameter));
            _6294 = any(bool2(at.x >= _6291.x, at.y >= _6291.y));
        }
        else
        {
            _6294 = _6283;
        }
        if (_6294)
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
    bool _6339 = (floorBits & 176) == 16;
    bool _6349;
    if (_6339)
    {
        int param_4 = floorBits & 7;
        float2 param_5 = frac(at_1);
        _6349 = inCellPart(param_4, param_5);
    }
    else
    {
        _6349 = _6339;
    }
    return _6349;
}

float2 windowSource(float3 glass, int room, int row)
{
    float2 power = 0.0f.xx;
    float2 _5847;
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
        bool _5796 = _distance >= 7.0f;
        bool _5810;
        if (!_5796)
        {
            int2 param_4 = cell;
            int param_5 = row;
            float2 param_6 = frac(at);
            _5810 = effectiveRoomAt(param_4, param_5, param_6) != room;
        }
        else
        {
            _5810 = _5796;
        }
        if (_5810)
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
            _5847 = float2(0.0f, hit);
        }
        else
        {
            _5847 = float2(hit, 0.0f);
        }
        power += _5847;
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
    uint _6132_dummy_parameter;
    float2 invSize = 1.0f.xx / float2(int2(spvTextureSize(heightMap, uint(0), _6132_dummy_parameter)));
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
    float2 normal;
    float2 _6468;
    float2 _6474;
    int room;
    float2 _6541;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 tile = cell + int2(x, y);
            int2 param_3 = tile;
            int param_4 = 4;
            int param_5 = 0;
            int edges = maskCatAt(param_3, param_4, param_5) & 192;
            int2 param_6 = tile;
            int param_7 = 0;
            int param_8 = 0;
            int code = maskCatAt(param_6, param_7, param_8);
            bool _6416 = edges == 0;
            bool _6422;
            if (_6416)
            {
                _6422 = (code & 1) == 0;
            }
            else
            {
                _6422 = _6416;
            }
            if (_6422)
            {
                continue;
            }
            for (int axis = 0; axis < 3; axis++)
            {
                float2 center = float2(tile) + 0.5f.xx;
                if (axis == 2)
                {
                    if (((code & 1) == 0) || (code < 2))
                    {
                        continue;
                    }
                    int2 param_9 = tile;
                    int param_10 = 2;
                    int param_11 = 0;
                    int part = maskCatAt(param_9, param_10, param_11) & 7;
                    if (part == 0)
                    {
                        continue;
                    }
                    if (part == 1)
                    {
                        _6468 = float2(-1.0f, 1.0f);
                    }
                    else
                    {
                        if (part == 2)
                        {
                            _6474 = float2(1.0f, -1.0f);
                        }
                        else
                        {
                            bool2 _6480 = (part == 3).xx;
                            _6474 = float2(_6480.x ? 1.0f.xx.x : (-1.0f).xx.x, _6480.y ? 1.0f.xx.y : (-1.0f).xx.y);
                        }
                        _6468 = _6474;
                    }
                    normal = _6468 * 0.707107007503509521484375f;
                    room = code >> 1;
                }
                else
                {
                    if ((edges & ((axis == 0) ? 64 : 128)) == 0)
                    {
                        continue;
                    }
                    bool2 _6501 = (axis == 0).xx;
                    float2 stepDir = float2(_6501.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _6501.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                    center -= (stepDir * 0.5f);
                    int2 param_12 = tile;
                    int param_13 = 0;
                    float2 param_14 = 0.5f.xx - (stepDir * 0.4900000095367431640625f);
                    int a = effectiveRoomAt(param_12, param_13, param_14);
                    int2 param_15 = tile - int2(stepDir);
                    int param_16 = 0;
                    float2 param_17 = 0.5f.xx + (stepDir * 0.4900000095367431640625f);
                    int b = effectiveRoomAt(param_15, param_16, param_17);
                    if ((a == 0) == (b == 0))
                    {
                        continue;
                    }
                    if (a == 0)
                    {
                        _6541 = stepDir;
                    }
                    else
                    {
                        _6541 = -stepDir;
                    }
                    normal = _6541;
                    room = max(a, b);
                }
                float depth = dot(at - center, normal);
                float side = abs(dot(at - center, float2(-normal.y, normal.x)));
                float width = (axis == 2) ? 0.540000021457672119140625f : 0.4000000059604644775390625f;
                int2 inner = int2(floor(center - (normal * 0.25f)));
                int2 param_18 = inner;
                int param_19 = 0;
                float param_20 = ambient_contact.w + 0.0f;
                float base = floorAt(param_18, param_19, param_20);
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
                bool _6691 = weight <= best.x;
                bool _6697;
                if (_6691)
                {
                    _6697 = mirror <= reflection;
                }
                else
                {
                    _6697 = _6691;
                }
                if (_6697)
                {
                    continue;
                }
                float3 candidate = float3(center - ambient_frame.w.xx, base + 1.5f);
                float3 param_21 = candidate;
                int param_22 = room;
                int param_23 = 0;
                float2 source = windowSource(param_21, param_22, param_23);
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
        float3 param_24 = here;
        float3 param_25 = reflectedGlass;
        reflection *= windowVisibility(param_24, param_25);
    }
    if (best.x <= 0.0f)
    {
        return best;
    }
    float3 offset = float3(halfPane, 0.0f);
    float3 param_26 = here;
    float3 param_27 = glass;
    float3 param_28 = here;
    float3 param_29 = glass - offset;
    float3 param_30 = here;
    float3 param_31 = glass + offset;
    best.x *= ((0.5f * windowVisibility(param_26, param_27)) + (0.25f * (windowVisibility(param_28, param_29) + windowVisibility(param_30, param_31))));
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
    bool _1151 = u.x < 0.2199999988079071044921875f;
    bool _1158;
    if (_1151)
    {
        _1158 = (here & 64) != 0;
    }
    else
    {
        _1158 = _1151;
    }
    if (_1158)
    {
        return true;
    }
    bool _1165 = u.y < 0.2199999988079071044921875f;
    bool _1172;
    if (_1165)
    {
        _1172 = (here & 128) != 0;
    }
    else
    {
        _1172 = _1165;
    }
    if (_1172)
    {
        return true;
    }
    bool _1179 = u.x > 0.7799999713897705078125f;
    bool _1198;
    if (_1179)
    {
        int2 param_6 = at + int2(1, 0);
        int param_7 = 4;
        int param_8 = row;
        int2 param_9 = size;
        int param_10 = bandH;
        int param_11 = stories;
        _1198 = (maskCatFast(param_6, param_7, param_8, param_9, param_10, param_11) & 64) != 0;
    }
    else
    {
        _1198 = _1179;
    }
    if (_1198)
    {
        return true;
    }
    bool _1204 = u.y > 0.7799999713897705078125f;
    bool _1223;
    if (_1204)
    {
        int2 param_12 = at + int2(0, 1);
        int param_13 = 4;
        int param_14 = row;
        int2 param_15 = size;
        int param_16 = bandH;
        int param_17 = stories;
        _1223 = (maskCatFast(param_12, param_13, param_14, param_15, param_16, param_17) & 128) != 0;
    }
    else
    {
        _1223 = _1204;
    }
    if (_1223)
    {
        return true;
    }
    bool _1233 = abs(u.x - u.y) >= 0.2199999988079071044921875f;
    bool _1244;
    if (_1233)
    {
        _1244 = abs((u.x + u.y) - 1.0f) >= 0.2199999988079071044921875f;
    }
    else
    {
        _1244 = _1233;
    }
    if (_1244)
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
    uint _5973_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _5973_dummy_parameter));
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
    bool _6025 = room == 0;
    bool _6040;
    if (!_6025)
    {
        int2 param_14 = int2(floor(outer));
        int param_15 = row;
        float2 param_16 = frac(outer);
        _6040 = effectiveRoomAt(param_14, param_15, param_16) != 0;
    }
    else
    {
        _6040 = _6025;
    }
    if (_6040)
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
    float2 _1786;
    if (orientation == 1)
    {
        _1786 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1800;
        if (orientation == 2)
        {
            _1800 = size - _point.xy;
        }
        else
        {
            float2 _1810;
            if (orientation == 3)
            {
                _1810 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1810 = _point.xy;
            }
            _1800 = _1810;
        }
        _1786 = _1800;
    }
    float2 source = _1786;
    bool _1830 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1838;
    if (!_1830)
    {
        _1838 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1838 = _1830;
    }
    if (_1838)
    {
        return 1.0f;
    }
    uint _1846_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1846_dummy_parameter));
    bool _1853 = mapSize.y >= (mapSize.x * 2);
    bool _1859;
    if (_1853)
    {
        _1859 = mapSize.x > 1;
    }
    else
    {
        _1859 = _1853;
    }
    bool hasBand1 = _1859;
    int2 _1862;
    if (hasBand1)
    {
        _1862 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1862 = mapSize;
    }
    int2 baseSize = _1862;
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
        bool _9392 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _9403;
        if (!_9392)
        {
            _9403 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _9403 = _9392;
        }
        if (_9403)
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
        bool _9429 = qML.w < 0.25f;
        bool _9440;
        if (_9429)
        {
            _9440 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _9440 = _9429;
        }
        bool _9446;
        if (_9440)
        {
            _9446 = qMR.w < 0.25f;
        }
        else
        {
            _9446 = _9440;
        }
        bool _9456;
        if (_9446)
        {
            _9456 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _9456 = _9446;
        }
        bool _9462;
        if (_9456)
        {
            _9462 = qT.w < 0.25f;
        }
        else
        {
            _9462 = _9456;
        }
        bool _9473;
        if (_9462)
        {
            _9473 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _9473 = _9462;
        }
        bool _9479;
        if (_9473)
        {
            _9479 = qL.w < 0.25f;
        }
        else
        {
            _9479 = _9473;
        }
        bool _9489;
        if (_9479)
        {
            _9489 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _9489 = _9479;
        }
        bool _9495;
        if (_9489)
        {
            _9495 = qR.w < 0.25f;
        }
        else
        {
            _9495 = _9489;
        }
        bool _9505;
        if (_9495)
        {
            _9505 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _9505 = _9495;
        }
        bool _9516;
        if (_9505)
        {
            _9516 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _9516 = _9505;
        }
        if (_9516)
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
                bool _9555 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _9561;
                if (_9555)
                {
                    _9561 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _9561 = _9555;
                }
                bool _9569;
                if (_9561)
                {
                    _9569 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _9569 = _9561;
                }
                if (_9569)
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
            bool _9710 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _9718;
            if (!_9710)
            {
                _9718 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _9718 = _9710;
            }
            bool _9725;
            if (!_9718)
            {
                _9725 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _9725 = _9718;
            }
            bool _9733;
            if (!_9725)
            {
                _9733 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _9733 = _9725;
            }
            bool _9740;
            if (!_9733)
            {
                _9740 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _9740 = _9733;
            }
            bool _9748;
            if (!_9740)
            {
                _9748 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _9748 = _9740;
            }
            bool _9755;
            if (!_9748)
            {
                _9755 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _9755 = _9748;
            }
            bool _9763;
            if (!_9755)
            {
                _9763 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _9763 = _9755;
            }
            bool _9770;
            if (!_9763)
            {
                _9770 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _9770 = _9763;
            }
            bool _9778;
            if (!_9770)
            {
                _9778 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _9778 = _9770;
            }
            if (_9778)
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
            bool _9804 = qML_1.w < 0.25f;
            bool _9815;
            if (_9804)
            {
                _9815 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _9815 = _9804;
            }
            bool _9821;
            if (_9815)
            {
                _9821 = qMR_1.w < 0.25f;
            }
            else
            {
                _9821 = _9815;
            }
            bool _9831;
            if (_9821)
            {
                _9831 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _9831 = _9821;
            }
            bool _9837;
            if (_9831)
            {
                _9837 = qT_1.w < 0.25f;
            }
            else
            {
                _9837 = _9831;
            }
            bool _9848;
            if (_9837)
            {
                _9848 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _9848 = _9837;
            }
            bool _9854;
            if (_9848)
            {
                _9854 = qL_1.w < 0.25f;
            }
            else
            {
                _9854 = _9848;
            }
            bool _9864;
            if (_9854)
            {
                _9864 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _9864 = _9854;
            }
            bool _9870;
            if (_9864)
            {
                _9870 = qR_1.w < 0.25f;
            }
            else
            {
                _9870 = _9864;
            }
            bool _9880;
            if (_9870)
            {
                _9880 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _9880 = _9870;
            }
            bool _9890;
            if (_9880)
            {
                _9890 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _9890 = _9880;
            }
            if (_9890)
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
                    bool _9926 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _9932;
                    if (_9926)
                    {
                        _9932 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _9932 = _9926;
                    }
                    if (_9932)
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
    uint _2990_dummy_parameter;
    float2 size = float2(int2(spvTextureSize(sunShadowMap, uint(0), _2990_dummy_parameter)));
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
        bool _3062 = any(bool2(tap.x < 0.5f.xx.x, tap.y < 0.5f.xx.y));
        bool _3072;
        if (!_3062)
        {
            float2 _3069 = size - 0.5f.xx;
            _3072 = any(bool2(tap.x > _3069.x, tap.y > _3069.y));
        }
        else
        {
            _3072 = _3062;
        }
        if (_3072)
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
    float _14299;
    if (ambient_extent.w > 0.5f)
    {
        _14299 = ambient_extent.w;
    }
    else
    {
        _14299 = 1.0f;
    }
    float ambScale = _14299;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _14320 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _14331;
    if (!_14320)
    {
        _14331 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _14331 = _14320;
    }
    if (_14331)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    bool _14364 = centre.w > 0.25f;
    bool _14370;
    if (_14364)
    {
        _14370 = centre.w < 0.75f;
    }
    else
    {
        _14370 = _14364;
    }
    bool _14384;
    if (_14370)
    {
        _14384 = int((builtSurfaceMap.Load(int3(int2(pixel), 0)).w * 4.0f) + 0.5f) == 2;
    }
    else
    {
        _14384 = _14370;
    }
    bool builtMeshFace = _14384;
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    bool _14397 = ambient_drift.y <= 0.0f;
    bool _14405;
    if (_14397)
    {
        uint _14402_dummy_parameter;
        _14405 = int2(spvTextureSize(seasonalSurface, uint(0), _14402_dummy_parameter)).x > 1;
    }
    else
    {
        _14405 = _14397;
    }
    float4 _14406;
    if (_14405)
    {
        _14406 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _14406 = 0.0f.xxxx;
    }
    float4 lift = _14406;
    bool onSnow = lift.z > 0.5f;
    float _14422;
    if (builtMeshFace)
    {
        _14422 = groundMap.Load(int3(fullPx, 0)).x - (0.0030000000260770320892333984375f * ambient_view.w);
    }
    else
    {
        float _14436;
        if (onSnow)
        {
            _14436 = depthMap.Load(int3(fullPx, 0)).x;
        }
        else
        {
            int2 param_3 = fullPx;
            float param_4 = depthMap.Load(int3(fullPx, 0)).x;
            float param_5 = scale;
            int2 param_6 = limitPx;
            _14436 = closeSpritePinholesDepth(param_3, param_4, param_5, param_6);
        }
        _14422 = _14436;
    }
    float closedCentreDepth = _14422;
    if (closedCentreDepth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _14479 = centre.w < 0.25f;
    bool _14488;
    if (_14479)
    {
        uint _14485_dummy_parameter;
        _14488 = int2(spvTextureSize(simMaskMap, uint(0), _14485_dummy_parameter)).x > 1;
    }
    else
    {
        _14488 = _14479;
    }
    float4 _14489;
    if (_14488)
    {
        _14489 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _14489 = 0.0f.xxxx;
    }
    float4 sim = _14489;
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
        bool isSprite = centre.w < 0.25f;
        float _14544;
        if (isSprite)
        {
            _14544 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
        }
        else
        {
            _14544 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
        }
        float _step = _14544;
        float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
        float2 param_7 = pixel - float2(_step, 0.0f);
        float4 leftP = positionAt(param_7);
        float2 param_8 = pixel + float2(_step, 0.0f);
        float4 rightP = positionAt(param_8);
        float2 param_9 = pixel - float2(0.0f, _step);
        float4 upP = positionAt(param_9);
        float2 param_10 = pixel + float2(0.0f, _step);
        float4 downP = positionAt(param_10);
        float3 left = leftP.xyz;
        float3 right = rightP.xyz;
        float3 up = upP.xyz;
        float3 down = downP.xyz;
        bool _14618 = leftP.w < 0.75f;
        bool _14626;
        if (_14618)
        {
            _14626 = (leftP.w < 0.25f) == isSprite;
        }
        else
        {
            _14626 = _14618;
        }
        bool _14637;
        if (_14626)
        {
            _14637 = abs(p.z - left.z) < maxCont;
        }
        else
        {
            _14637 = _14626;
        }
        bool lOk = _14637;
        bool _14641 = rightP.w < 0.75f;
        bool _14649;
        if (_14641)
        {
            _14649 = (rightP.w < 0.25f) == isSprite;
        }
        else
        {
            _14649 = _14641;
        }
        bool _14660;
        if (_14649)
        {
            _14660 = abs(right.z - p.z) < maxCont;
        }
        else
        {
            _14660 = _14649;
        }
        bool rOk = _14660;
        bool _14664 = upP.w < 0.75f;
        bool _14672;
        if (_14664)
        {
            _14672 = (upP.w < 0.25f) == isSprite;
        }
        else
        {
            _14672 = _14664;
        }
        bool _14683;
        if (_14672)
        {
            _14683 = abs(p.z - up.z) < maxCont;
        }
        else
        {
            _14683 = _14672;
        }
        bool uOk = _14683;
        bool _14687 = downP.w < 0.75f;
        bool _14695;
        if (_14687)
        {
            _14695 = (downP.w < 0.25f) == isSprite;
        }
        else
        {
            _14695 = _14687;
        }
        bool _14706;
        if (_14695)
        {
            _14706 = abs(down.z - p.z) < maxCont;
        }
        else
        {
            _14706 = _14695;
        }
        bool dOk = _14706;
        float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
        float dLx = p.z - left.z;
        float dRx = right.z - p.z;
        float dUy = p.z - up.z;
        float dDy = down.z - p.z;
        bool _14742 = lOk && rOk;
        bool _14751;
        if (_14742)
        {
            _14751 = abs(dRx - dLx) < creaseTol;
        }
        else
        {
            _14751 = _14742;
        }
        bool _14758;
        if (_14751)
        {
            _14758 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
        }
        else
        {
            _14758 = _14751;
        }
        bool xSmooth = _14758;
        bool _14762 = uOk && dOk;
        bool _14771;
        if (_14762)
        {
            _14771 = abs(dDy - dUy) < creaseTol;
        }
        else
        {
            _14771 = _14762;
        }
        bool _14778;
        if (_14771)
        {
            _14778 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
        }
        else
        {
            _14778 = _14771;
        }
        bool ySmooth = _14778;
        float dxSpan = _step;
        float dySpan = _step;
        float3 _14785;
        if (xSmooth)
        {
            _14785 = (right - left) * 0.5f;
        }
        else
        {
            float3 _14794;
            if (lOk)
            {
                _14794 = p - left;
            }
            else
            {
                float3 _14802;
                if (rOk)
                {
                    _14802 = right - p;
                }
                else
                {
                    _14802 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                }
                _14794 = _14802;
            }
            _14785 = _14794;
        }
        float3 dx = _14785;
        float3 _14819;
        if (ySmooth)
        {
            _14819 = (down - up) * 0.5f;
        }
        else
        {
            float3 _14828;
            if (uOk)
            {
                _14828 = p - up;
            }
            else
            {
                float3 _14836;
                if (dOk)
                {
                    _14836 = down - p;
                }
                else
                {
                    _14836 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                }
                _14828 = _14836;
            }
            _14819 = _14828;
        }
        float3 dy = _14819;
        float fineStep = max(1.0f, ambScale);
        bool _14858 = (!lOk) && (!rOk);
        bool _14865;
        if (_14858)
        {
            _14865 = _step > (fineStep + 0.5f);
        }
        else
        {
            _14865 = _14858;
        }
        if (_14865)
        {
            float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
            float2 param_11 = pixel - float2(fineStep, 0.0f);
            float4 lfP = positionAt(param_11);
            float2 param_12 = pixel + float2(fineStep, 0.0f);
            float4 rfP = positionAt(param_12);
            bool _14893 = lfP.w < 0.75f;
            bool _14901;
            if (_14893)
            {
                _14901 = (lfP.w < 0.25f) == isSprite;
            }
            else
            {
                _14901 = _14893;
            }
            bool _14912;
            if (_14901)
            {
                _14912 = abs(p.z - lfP.z) < fineMaxCont;
            }
            else
            {
                _14912 = _14901;
            }
            bool lfOk = _14912;
            bool _14916 = rfP.w < 0.75f;
            bool _14924;
            if (_14916)
            {
                _14924 = (rfP.w < 0.25f) == isSprite;
            }
            else
            {
                _14924 = _14916;
            }
            bool _14935;
            if (_14924)
            {
                _14935 = abs(rfP.z - p.z) < fineMaxCont;
            }
            else
            {
                _14935 = _14924;
            }
            bool rfOk = _14935;
            if (lfOk || rfOk)
            {
                dxSpan = fineStep;
                float3 _14945;
                if (lfOk && rfOk)
                {
                    _14945 = (rfP.xyz - lfP.xyz) * 0.5f;
                }
                else
                {
                    float3 _14956;
                    if (lfOk)
                    {
                        _14956 = p - lfP.xyz;
                    }
                    else
                    {
                        _14956 = rfP.xyz - p;
                    }
                    _14945 = _14956;
                }
                dx = _14945;
            }
        }
        hasVertGrad = uOk || dOk;
        bool _14977 = (!uOk) && (!dOk);
        bool _14984;
        if (_14977)
        {
            _14984 = _step > (fineStep + 0.5f);
        }
        else
        {
            _14984 = _14977;
        }
        if (_14984)
        {
            float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
            float2 param_13 = pixel - float2(0.0f, fineStep);
            float4 ufP = positionAt(param_13);
            float2 param_14 = pixel + float2(0.0f, fineStep);
            float4 dfP = positionAt(param_14);
            bool _15011 = ufP.w < 0.75f;
            bool _15019;
            if (_15011)
            {
                _15019 = (ufP.w < 0.25f) == isSprite;
            }
            else
            {
                _15019 = _15011;
            }
            bool _15030;
            if (_15019)
            {
                _15030 = abs(p.z - ufP.z) < fineMaxCont_1;
            }
            else
            {
                _15030 = _15019;
            }
            bool ufOk = _15030;
            bool _15034 = dfP.w < 0.75f;
            bool _15042;
            if (_15034)
            {
                _15042 = (dfP.w < 0.25f) == isSprite;
            }
            else
            {
                _15042 = _15034;
            }
            bool _15053;
            if (_15042)
            {
                _15053 = abs(dfP.z - p.z) < fineMaxCont_1;
            }
            else
            {
                _15053 = _15042;
            }
            bool dfOk = _15053;
            hasVertGrad = ufOk || dfOk;
            if (hasVertGrad)
            {
                dySpan = fineStep;
                float3 _15064;
                if (ufOk && dfOk)
                {
                    _15064 = (dfP.xyz - ufP.xyz) * 0.5f;
                }
                else
                {
                    float3 _15075;
                    if (ufOk)
                    {
                        _15075 = p - ufP.xyz;
                    }
                    else
                    {
                        _15075 = dfP.xyz - p;
                    }
                    _15064 = _15075;
                }
                dy = _15064;
            }
        }
        if (isSprite)
        {
            float step2 = _step * 2.0f;
            float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
            float2 param_15 = pixel - float2(step2, 0.0f);
            float4 l2P = positionAt(param_15);
            float2 param_16 = pixel + float2(step2, 0.0f);
            float4 r2P = positionAt(param_16);
            float2 param_17 = pixel - float2(0.0f, step2);
            float4 u2P = positionAt(param_17);
            float2 param_18 = pixel + float2(0.0f, step2);
            float4 d2P = positionAt(param_18);
            float3 l2 = l2P.xyz;
            float3 r2 = r2P.xyz;
            float3 u2 = u2P.xyz;
            float3 d2 = d2P.xyz;
            bool _15150;
            if (lOk)
            {
                _15150 = l2P.w < 0.25f;
            }
            else
            {
                _15150 = lOk;
            }
            bool _15161;
            if (_15150)
            {
                _15161 = abs(left.z - l2.z) < maxCont;
            }
            else
            {
                _15161 = _15150;
            }
            bool _15172;
            if (_15161)
            {
                _15172 = abs(p.z - l2.z) < maxCont2;
            }
            else
            {
                _15172 = _15161;
            }
            bool _15189;
            if (_15172)
            {
                _15189 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
            }
            else
            {
                _15189 = _15172;
            }
            bool l2Ok = _15189;
            bool _15197;
            if (rOk)
            {
                _15197 = r2P.w < 0.25f;
            }
            else
            {
                _15197 = rOk;
            }
            bool _15208;
            if (_15197)
            {
                _15208 = abs(r2.z - right.z) < maxCont;
            }
            else
            {
                _15208 = _15197;
            }
            bool _15219;
            if (_15208)
            {
                _15219 = abs(r2.z - p.z) < maxCont2;
            }
            else
            {
                _15219 = _15208;
            }
            bool _15236;
            if (_15219)
            {
                _15236 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
            }
            else
            {
                _15236 = _15219;
            }
            bool r2Ok = _15236;
            bool _15244;
            if (uOk)
            {
                _15244 = u2P.w < 0.25f;
            }
            else
            {
                _15244 = uOk;
            }
            bool _15255;
            if (_15244)
            {
                _15255 = abs(up.z - u2.z) < maxCont;
            }
            else
            {
                _15255 = _15244;
            }
            bool _15266;
            if (_15255)
            {
                _15266 = abs(p.z - u2.z) < maxCont2;
            }
            else
            {
                _15266 = _15255;
            }
            bool _15283;
            if (_15266)
            {
                _15283 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
            }
            else
            {
                _15283 = _15266;
            }
            bool u2Ok = _15283;
            bool _15291;
            if (dOk)
            {
                _15291 = d2P.w < 0.25f;
            }
            else
            {
                _15291 = dOk;
            }
            bool _15302;
            if (_15291)
            {
                _15302 = abs(d2.z - down.z) < maxCont;
            }
            else
            {
                _15302 = _15291;
            }
            bool _15313;
            if (_15302)
            {
                _15313 = abs(d2.z - p.z) < maxCont2;
            }
            else
            {
                _15313 = _15302;
            }
            bool _15330;
            if (_15313)
            {
                _15330 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
            }
            else
            {
                _15330 = _15313;
            }
            bool d2Ok = _15330;
            if ((xSmooth && l2Ok) && r2Ok)
            {
                dx = (r2 - l2) * 0.25f;
            }
            else
            {
                if (((!xSmooth) && lOk) && rOk)
                {
                    float _15353;
                    if (l2Ok)
                    {
                        _15353 = abs((p.z - left.z) - (left.z - l2.z));
                    }
                    else
                    {
                        _15353 = 10000.0f;
                    }
                    float errL = _15353;
                    float _15373;
                    if (r2Ok)
                    {
                        _15373 = abs((r2.z - right.z) - (right.z - p.z));
                    }
                    else
                    {
                        _15373 = 10000.0f;
                    }
                    float errR = _15373;
                    float3 _15393;
                    if (errR < errL)
                    {
                        float3 _15397;
                        if (r2Ok)
                        {
                            _15397 = (r2 - p) * 0.5f;
                        }
                        else
                        {
                            _15397 = right - p;
                        }
                        _15393 = _15397;
                    }
                    else
                    {
                        float3 _15411;
                        if (l2Ok)
                        {
                            _15411 = (p - l2) * 0.5f;
                        }
                        else
                        {
                            _15411 = p - left;
                        }
                        _15393 = _15411;
                    }
                    dx = _15393;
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
                    float _15446;
                    if (u2Ok)
                    {
                        _15446 = abs((p.z - up.z) - (up.z - u2.z));
                    }
                    else
                    {
                        _15446 = 10000.0f;
                    }
                    float errU = _15446;
                    float _15465;
                    if (d2Ok)
                    {
                        _15465 = abs((d2.z - down.z) - (down.z - p.z));
                    }
                    else
                    {
                        _15465 = 10000.0f;
                    }
                    float errD = _15465;
                    float3 _15485;
                    if (errD < errU)
                    {
                        float3 _15489;
                        if (d2Ok)
                        {
                            _15489 = (d2 - p) * 0.5f;
                        }
                        else
                        {
                            _15489 = down - p;
                        }
                        _15485 = _15489;
                    }
                    else
                    {
                        float3 _15503;
                        if (u2Ok)
                        {
                            _15503 = (p - u2) * 0.5f;
                        }
                        else
                        {
                            _15503 = p - up;
                        }
                        _15485 = _15503;
                    }
                    dy = _15485;
                }
            }
            float zSum = p.z * 2.0f;
            float zW = 2.0f;
            bool _15528;
            if (lOk)
            {
                _15528 = xSmooth || (!rOk);
            }
            else
            {
                _15528 = lOk;
            }
            bool _15538;
            if (_15528)
            {
                _15538 = abs(left.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15538 = _15528;
            }
            if (_15538)
            {
                zSum += left.z;
                zW += 1.0f;
            }
            bool _15554;
            if (rOk)
            {
                _15554 = xSmooth || (!lOk);
            }
            else
            {
                _15554 = rOk;
            }
            bool _15564;
            if (_15554)
            {
                _15564 = abs(right.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15564 = _15554;
            }
            if (_15564)
            {
                zSum += right.z;
                zW += 1.0f;
            }
            bool _15580;
            if (uOk)
            {
                _15580 = ySmooth || (!dOk);
            }
            else
            {
                _15580 = uOk;
            }
            bool _15590;
            if (_15580)
            {
                _15590 = abs(up.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15590 = _15580;
            }
            if (_15590)
            {
                zSum += up.z;
                zW += 1.0f;
            }
            bool _15606;
            if (dOk)
            {
                _15606 = ySmooth || (!uOk);
            }
            else
            {
                _15606 = dOk;
            }
            bool _15616;
            if (_15606)
            {
                _15616 = abs(down.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15616 = _15606;
            }
            if (_15616)
            {
                zSum += down.z;
                zW += 1.0f;
            }
            bool _15627 = xSmooth && l2Ok;
            bool _15638;
            if (_15627)
            {
                _15638 = abs(l2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15638 = _15627;
            }
            if (_15638)
            {
                zSum += (l2.z * 0.5f);
                zW += 0.5f;
            }
            bool _15650 = xSmooth && r2Ok;
            bool _15660;
            if (_15650)
            {
                _15660 = abs(r2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15660 = _15650;
            }
            if (_15660)
            {
                zSum += (r2.z * 0.5f);
                zW += 0.5f;
            }
            bool _15672 = ySmooth && u2Ok;
            bool _15682;
            if (_15672)
            {
                _15682 = abs(u2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15682 = _15672;
            }
            if (_15682)
            {
                zSum += (u2.z * 0.5f);
                zW += 0.5f;
            }
            bool _15694 = ySmooth && d2Ok;
            bool _15704;
            if (_15694)
            {
                _15704 = abs(d2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15704 = _15694;
            }
            if (_15704)
            {
                zSum += (d2.z * 0.5f);
                zW += 0.5f;
            }
            pSmooth.z = zSum / zW;
        }
        float3 rawCross = cross(dy, dx);
        float rawLen = length(rawCross);
        float3 _15728;
        if (rawLen > 9.9999997473787516355514526367188e-06f)
        {
            _15728 = rawCross / rawLen.xxx;
        }
        else
        {
            _15728 = float3(0.0f, 0.0f, 1.0f);
        }
        float3 n_1 = _15728;
        if (n_1.z < 0.0f)
        {
            n_1 = -n_1;
        }
        nSurf = n_1;
        gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
        float3 _15765;
        if (centre.w > 0.25f)
        {
            _15765 = n_1;
        }
        else
        {
            _15765 = normalize(lerp(n_1, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
        }
        normal = _15765;
    }
    uint _15778_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _15778_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _15785;
    if (hasVoxels)
    {
        int2 param_19 = vSize;
        _15785 = voxelAoRows(param_19);
    }
    else
    {
        _15785 = 1;
    }
    int vAoRows = _15785;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _15812 = hasVoxels && (vAoSize > 0);
    bool _15821;
    if (_15812)
    {
        _15821 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _15821 = _15812;
    }
    bool hasColBounds = _15821;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _15848;
    if (centre.w < 0.25f)
    {
        _15848 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _15848 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _15848;
    float2 param_20 = p.xy;
    float param_21 = key;
    bool param_22 = centre.w > 0.25f;
    float2 param_23 = ambient_frame.xy;
    float3 here = lotPoint(param_20, param_21, param_22, param_23);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _15890 = ambient_sunLot.w > 0.0f;
        bool _15898;
        if (_15890)
        {
            uint _15895_dummy_parameter;
            _15898 = int2(spvTextureSize(overheadMap, uint(0), _15895_dummy_parameter)).x > 1;
        }
        else
        {
            _15898 = _15890;
        }
        if (_15898)
        {
            float2 param_24 = pixel;
            float gAtHere = groundAt(param_24);
            float _15908;
            if (gAtHere > (-10000.0f))
            {
                float2 param_25 = p.xy;
                float param_26 = gAtHere / 27.7128124237060546875f;
                bool param_27 = true;
                float2 param_28 = ambient_frame.xy;
                _15908 = lotPoint(param_25, param_26, param_27, param_28).z;
            }
            else
            {
                float2 param_29 = here.xy;
                float param_30 = ambient_contact.w;
                _15908 = terrainBaseClamped(param_29, param_30);
            }
            float fallbackBaseZ = _15908;
            float2 param_31 = here.xy;
            float param_32 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_31, param_32);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_33 = pixel;
            bool _15950 = groundAt(param_33) < (-10000.0f);
            bool _15959;
            if (!_15950)
            {
                float2 param_34 = pixel + float2(0.0f, 4.0f);
                _15959 = groundAt(param_34) < (-10000.0f);
            }
            else
            {
                _15959 = _15950;
            }
            float _15960;
            if (_15959)
            {
                _15960 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_35 = pixel;
                float param_36 = p.z;
                _15960 = riseAt(param_35, param_36);
            }
            riseHere = _15960;
        }
    }
    float _15988;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _15988 = 1.0f;
    }
    else
    {
        float2 param_37 = pixel;
        float param_38 = here.z;
        float param_39 = scale;
        _15988 = spriteFlatness(param_37, param_38, param_39);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _15988;
    float4 param_40 = lift;
    float3 snowOffset = snowSurfaceOffset(param_40);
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
    int2 param_41 = hereCell;
    int param_42 = 0;
    float param_43 = here.z;
    float hereBase0 = floorAt(param_41, param_42, param_43);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _16053;
    if (candUpperRow < storiesCount)
    {
        int2 param_44 = hereCell;
        int param_45 = candUpperRow;
        float param_46 = -100.0f;
        _16053 = floorAt(param_44, param_45, param_46);
    }
    else
    {
        _16053 = -100.0f;
    }
    float floor2Z = _16053;
    float _16069;
    if (floor2Z > (-50.0f))
    {
        _16069 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16069 = 0.0f;
    }
    float onLevel2Floor = _16069;
    float _16088;
    if (floor2Z > (-50.0f))
    {
        _16088 = floor2Z;
    }
    else
    {
        float _16096;
        if (candUpperRow < storiesCount)
        {
            _16096 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _16096 = -100.0f;
        }
        _16088 = _16096;
    }
    float seamZ = _16088;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    float4 built = builtSurfaceMap.Load(int3(int2(pixel), 0));
    int _16125;
    if ((centre.w < 0.25f) && (!onSnow))
    {
        _16125 = int((built.w * 4.0f) + 0.5f);
    }
    else
    {
        _16125 = 0;
    }
    int builtKind = _16125;
    bool _16137 = builtKind == 1;
    bool _16146;
    if (_16137)
    {
        int2 param_47 = hereCell;
        int param_48 = 1;
        int param_49 = 0;
        _16146 = maskCatAt(param_47, param_48, param_49) != 0;
    }
    else
    {
        _16146 = _16137;
    }
    bool _16155;
    if (_16146)
    {
        _16155 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _16155 = _16146;
    }
    float _16156;
    if (_16155)
    {
        _16156 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16156 = 0.0f;
    }
    float onRaisedFloor = _16156;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _16176 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _16182;
    if (_16176)
    {
        _16182 = centre.w < 0.25f;
    }
    else
    {
        _16182 = _16176;
    }
    bool _16185 = _16182 && (seamZ > (-50.0f));
    bool _16193;
    if (_16185)
    {
        _16193 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _16193 = _16185;
    }
    bool _16201;
    if (_16193)
    {
        _16201 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _16201 = _16193;
    }
    if (_16201)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_50 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_50);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_51 = belowP.xy;
            float param_52 = belowP.z / 27.7128124237060546875f;
            bool param_53 = false;
            float2 param_54 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_51, param_52, param_53, param_54);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_55 = here + float3(0.0f, 0.0f, testDz);
            float2 param_56 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_57 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_58 = 0.0f;
            float3 param_59;
            float2 param_60;
            float _16288 = matchArchWall(param_55, param_56, param_57, param_58, param_59, param_60);
            float3 tmpPos = param_59;
            float2 tmpN = param_60;
            float rimWall = _16288;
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
    uint _16308_dummy_parameter;
    bool _16315 = ((int2(spvTextureSize(simMaskMap, uint(0), _16308_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _16321;
    if (_16315)
    {
        _16321 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _16321 = _16315;
    }
    bool _16327;
    if (_16321)
    {
        _16327 = centre.w < 0.25f;
    }
    else
    {
        _16327 = _16321;
    }
    if (_16327)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _16344 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _16352;
        if (_16344)
        {
            _16352 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _16352 = _16344;
        }
        bool _16360;
        if (_16352)
        {
            _16360 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _16360 = _16352;
        }
        bool _16368;
        if (_16360)
        {
            _16368 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _16368 = _16360;
        }
        if (_16368)
        {
            uint _16374_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _16374_dummy_parameter)));
            bool _16378 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _16385;
            if (_16378)
            {
                _16385 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _16385 = _16378;
            }
            if (_16385)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _16402 = wSelf < 0.99989998340606689453125f;
                bool _16412;
                if (_16402)
                {
                    _16412 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _16412 = _16402;
                }
                if (_16412)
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
        float2 param_61 = p.xy;
        float param_62 = key;
        float2 param_63 = matchedWallN;
        matchedWallPos = builtWallPoint(param_61, param_62, param_63);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _16447 = builtKind == 0;
        bool _16456;
        if (!_16447)
        {
            _16456 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _16456 = _16447;
        }
        bool _16461 = (_16456 && worldSpaceAO) && (!onSnow);
        bool _16467;
        if (_16461)
        {
            _16467 = centre.w < 0.25f;
        }
        else
        {
            _16467 = _16461;
        }
        if (((_16467 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _16484;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _16484 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _16484 = 0.0f;
            }
            float upCheck = _16484;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _16549;
                if (slabRim > 0.5f)
                {
                    _16549 = 0.0f;
                }
                else
                {
                    _16549 = nSurf.x;
                }
                float3 param_64 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_65 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_66 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_67 = _16549;
                float3 param_68;
                float2 param_69;
                float _16562 = matchArchWall(param_64, param_65, param_66, param_67, param_68, param_69);
                matchedWallPos = param_68;
                matchedWallN = param_69;
                archWallMatch = _16562;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _16586;
                    if (slabRim > 0.5f)
                    {
                        _16586 = 0.0f;
                    }
                    else
                    {
                        _16586 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _16586;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_70 = here;
                        int2 param_71 = vSize;
                        int param_72 = vHalfH;
                        float param_73 = vTopMarginHalf;
                        int2 param_74 = vSliceMax;
                        float2 param_75 = lotSz;
                        float param_76 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_70, param_71, param_72, param_73, param_74, param_75, param_76);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _16634 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _16640;
    if (_16634)
    {
        _16640 = centre.w < 0.25f;
    }
    else
    {
        _16640 = _16634;
    }
    bool _16643 = _16640 && (onLevel2Floor < 0.25f);
    bool _16649;
    if (_16643)
    {
        _16649 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16649 = _16643;
    }
    bool _16653 = _16649 && (riseHere > 108.0f);
    bool _16660;
    if (_16653)
    {
        float3 param_77 = here;
        _16660 = indoors(param_77) < 0.20000000298023223876953125f;
    }
    else
    {
        _16660 = _16653;
    }
    float _16661;
    if (_16660)
    {
        _16661 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _16661 = 0.0f;
    }
    float highRoof = _16661;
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
    bool _16705 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _16722;
    if (_16705)
    {
        bool _16710 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _16721;
        if (!_16710)
        {
            bool _16720;
            if (onSnow)
            {
                _16720 = ambient_contact.y > 0.0f;
            }
            else
            {
                _16720 = onSnow;
            }
            _16721 = _16720;
        }
        else
        {
            _16721 = _16710;
        }
        _16722 = _16721;
    }
    else
    {
        _16722 = _16705;
    }
    if (_16722)
    {
        float3 param_78 = here;
        wallFloor = floorWallAO(param_78);
        bool _16729 = !onSnow;
        bool _16735;
        if (_16729)
        {
            _16735 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _16735 = _16729;
        }
        if (_16735)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float simContact = 0.0f;
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _16763 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _16783;
        if (_16763)
        {
            bool _16768 = ambient_contact.y > 0.0f;
            bool _16782;
            if (!_16768)
            {
                bool _16775 = (!onSnow) && hasVoxels;
                bool _16781;
                if (_16775)
                {
                    _16781 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _16781 = _16775;
                }
                _16782 = _16781;
            }
            else
            {
                _16782 = _16768;
            }
            _16783 = _16782;
        }
        else
        {
            _16783 = _16763;
        }
        if (_16783)
        {
            float3 param_79 = here - snowOffset;
            simContact = simFootAO(param_79);
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_80 = here;
                float param_81 = simContact;
                int param_82 = levelRow;
                int2 param_83 = vSize;
                float param_84;
                float _16810 = voxelGroundAO(param_80, param_81, param_82, param_83, param_84);
                voxelContact = param_84;
                float voxelHemi = _16810;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_85 = here;
                    float param_86 = scale;
                    float param_87;
                    float _16848 = offLotGroundAO(param_85, param_86, param_87);
                    offContact = param_87;
                    float offHemi = _16848;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _16861 = !onSnow;
                bool _16867;
                if (_16861)
                {
                    _16867 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _16867 = _16861;
                }
                if (_16867)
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
                    uint _16916_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _16916_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _17029;
                    float _17037;
                    float _17045;
                    int2 _17064;
                    int2 _17070;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _16964 = (qb.x + 1) < 0;
                            bool _16972;
                            if (!_16964)
                            {
                                _16972 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _16972 = _16964;
                            }
                            bool _16981;
                            if (!_16972)
                            {
                                _16981 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _16981 = _16972;
                            }
                            bool _16990;
                            if (!_16981)
                            {
                                _16990 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _16990 = _16981;
                            }
                            if (_16990)
                            {
                                continue;
                            }
                            float4 g = footMap.GatherRed(_footMap_sampler, (float2(qb) + 1.0f.xx) * invFootSize);
                            if (min(min(g.x, g.y), min(g.z, g.w)) >= 1.0f)
                            {
                                continue;
                            }
                            for (int k = 0; k < 4; k++)
                            {
                                if (k == 0)
                                {
                                    _17029 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17037 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _17045 = g.z;
                                        }
                                        else
                                        {
                                            _17045 = g.w;
                                        }
                                        _17037 = _17045;
                                    }
                                    _17029 = _17037;
                                }
                                float stored = _17029;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _17064 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17070 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _17076 = (k == 2).xx;
                                        _17070 = int2(_17076.x ? int2(1, 0).x : int2(0, 0).x, _17076.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _17064 = _17070;
                                }
                                int2 qo = _17064;
                                int2 texel = qb + qo;
                                bool _17086 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _17094;
                                if (!_17086)
                                {
                                    _17094 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _17094 = _17086;
                                }
                                if (_17094)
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
                    uint _17152_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _17152_dummy_parameter)));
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
        bool _17194 = onGround > 0.0f;
        bool _17200;
        if (_17194)
        {
            _17200 = ambient_contact.y > 0.0f;
        }
        else
        {
            _17200 = _17194;
        }
        if (_17200)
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
                    bool _17268 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _17277;
                    if (!_17268)
                    {
                        _17277 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _17277 = _17268;
                    }
                    bool _17286;
                    if (!_17277)
                    {
                        _17286 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _17286 = _17277;
                    }
                    if (_17286)
                    {
                        break;
                    }
                    float2 param_88 = samplePixel;
                    float4 q = positionAt(param_88);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_89 = samplePixel;
                    float param_90 = q.z;
                    float rise = riseAt(param_89, param_90);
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
    float2 _17390;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _17390 = normalize(nLot.xy);
    }
    else
    {
        _17390 = 0.0f.xx;
    }
    float2 horizN = _17390;
    float gableWall = 0.0f;
    bool _17407 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _17413;
    if (_17407)
    {
        _17413 = centre.w < 0.25f;
    }
    else
    {
        _17413 = _17407;
    }
    bool _17422 = ((_17413 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _17428;
    if (_17422)
    {
        _17428 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17428 = _17422;
    }
    bool _17432 = _17428 && (riseHere > 102.0f);
    bool _17439;
    if (_17432)
    {
        float3 param_91 = here;
        _17439 = indoors(param_91) < 0.20000000298023223876953125f;
    }
    else
    {
        _17439 = _17432;
    }
    if (_17439)
    {
        float upAbs = abs(nUp);
        bool _17446 = upAbs < 0.319999992847442626953125f;
        bool _17453;
        if (_17446)
        {
            _17453 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _17453 = _17446;
        }
        if (_17453)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_92 = here;
                int2 param_93 = vSize;
                int param_94 = vHalfH;
                float param_95 = vTopMarginHalf;
                int2 param_96 = vSliceMax;
                float2 param_97 = lotSz;
                float param_98 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_92, param_93, param_94, param_95, param_96, param_97, param_98);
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
            normal = normalize(lerp(normal, normalize(lerp(wallViewN, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx)), archWallMatch.xxx));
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
        float3 param_99 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_99);
    }
    float2 param_100 = hereSurf.xy;
    float param_101 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_100, param_101);
    float vertSkyLift = 1.0f;
    bool _17643 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _17649;
    if (_17643)
    {
        _17649 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17649 = _17643;
    }
    if (_17649)
    {
        float3 _17659;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_102 = p.xy;
            float param_103 = pSmooth.z / 27.7128124237060546875f;
            bool param_104 = false;
            float2 param_105 = ambient_frame.xy;
            _17659 = lotPoint(param_102, param_103, param_104, param_105);
        }
        else
        {
            _17659 = hereSurf;
        }
        float3 hereWall = _17659;
        float2 param_106 = hereWall.xy;
        float param_107 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_106, param_107);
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
        float _17759;
        if (worldSpaceAO)
        {
            float3 param_108 = hereWall;
            float2 param_109 = horizN;
            _17759 = wallCornerAO(param_108, param_109);
        }
        else
        {
            _17759 = 0.0f;
        }
        float cornerOcc = _17759;
        if (worldSpaceAO && (builtKind == 2))
        {
            float3 param_110 = here;
            float2 param_111 = horizN;
            float param_112 = hereWall.z - wallRelZ;
            cornerOcc = max(cornerOcc, foundationFenceAO(param_110, param_111, param_112));
        }
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _17805;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_113 = hereWall;
            float2 param_114 = horizN;
            float param_115 = wallFloorZ;
            int2 param_116 = vSize;
            int param_117 = vHalfH;
            float param_118 = vTopMarginHalf;
            int2 param_119 = vSliceMax;
            float2 param_120 = lotSz;
            _17805 = voxelWallAO(param_113, param_114, param_115, param_116, param_117, param_118, param_119, param_120) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _17805 = 0.0f;
        }
        float staticWallOcc = _17805;
        float _17833;
        if (worldSpaceAO)
        {
            float3 param_121 = hereWall;
            float2 param_122 = horizN;
            _17833 = simWallProximityAO(param_121, param_122) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _17833 = 0.0f;
        }
        float simWallOcc = _17833;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _17901 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _17907;
    if (_17901)
    {
        _17907 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17907 = _17901;
    }
    if (_17907)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _17918_dummy_parameter;
        float _17921;
        if (int2(spvTextureSize(objectAoMap, uint(0), _17918_dummy_parameter)).x > 1)
        {
            _17921 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _17921 = 0.0f;
        }
        float creviceOcc = _17921;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_123 = fineScene;
        float param_124 = pSmooth.z / 27.7128124237060546875f;
        bool param_125 = false;
        float2 param_126 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_123, param_124, param_125, param_126);
        float2 param_127 = hereObj.xy;
        float param_128 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_127, param_128);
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
            bool _18021;
            if (hasVoxels)
            {
                _18021 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _18021 = hasVoxels;
            }
            bool _18029;
            if (_18021)
            {
                _18029 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _18029 = _18021;
            }
            if (_18029)
            {
                float2 param_129 = hereObj.xy;
                int param_130 = spriteRow;
                int2 param_131 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_129, param_130, param_131);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_132 = hereObj;
        int param_133 = spriteRow;
        float param_134 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_132, param_133, param_134) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _18104 = ambient_sunLot.w > 0.0f;
    bool _18110;
    if (_18104)
    {
        _18110 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18110 = _18104;
    }
    bool _18118;
    if (_18110)
    {
        uint _18115_dummy_parameter;
        _18118 = int2(spvTextureSize(sunShadowMap, uint(0), _18115_dummy_parameter)).x > 1;
    }
    else
    {
        _18118 = _18110;
    }
    if (_18118)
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
    float3 _18215;
    if (centre.w > 0.25f)
    {
        _18215 = nSurf;
    }
    else
    {
        _18215 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _18215;
    bool _18228 = lampCount > 0;
    bool _18234;
    if (_18228)
    {
        _18234 = centre.w > 0.25f;
    }
    else
    {
        _18234 = _18228;
    }
    if ((_18234 && (!builtMeshFace)) && (onGround > 0.5f))
    {
        float2 param_135 = pixel;
        float3 param_136 = lampNormal;
        lampNormal = groundLampNormal(param_135, param_136);
    }
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _18258 = lampCount > 0;
    bool _18271;
    if (_18258)
    {
        bool _18263 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _18270;
        if (!_18263)
        {
            _18270 = ambient_extent.z > 5.5f;
        }
        else
        {
            _18270 = _18263;
        }
        _18271 = _18270;
    }
    else
    {
        _18271 = _18258;
    }
    if (_18271)
    {
        float _18365;
        float _18420;
        float _18461;
        for (int index = 0; index < 64; index++)
        {
            if (index >= lampCount)
            {
                break;
            }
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
                _18365 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _18365 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _18365;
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
                _18420 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _18420 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _18420;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _18456 = ambient_extent.z < 0.5f;
            bool _18472;
            if (_18456)
            {
                if (isFire)
                {
                    _18461 = fireGainEst;
                }
                else
                {
                    _18461 = ambient_lamp.z;
                }
                _18472 = (rawContrib * _18461) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _18472 = _18456;
            }
            if (_18472)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_137 = lamp.xy;
                float param_138 = lamp.z;
                bool param_139 = false;
                float2 param_140 = ambient_frame.xy;
                lampLot = lotPoint(param_137, param_138, param_139, param_140);
                float3 param_141 = lampLot;
                bool _18496 = indoors(param_141) > 0.25f;
                bool _18516;
                if (_18496)
                {
                    bool _18500 = roofCalm > 0.20000000298023223876953125f;
                    bool _18515;
                    if (!_18500)
                    {
                        bool _18505 = inside < 0.25f;
                        bool _18514;
                        if (_18505)
                        {
                            _18514 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _18514 = _18505;
                        }
                        _18515 = _18514;
                    }
                    else
                    {
                        _18515 = _18500;
                    }
                    _18516 = _18515;
                }
                else
                {
                    _18516 = _18496;
                }
                if (_18516)
                {
                    continue;
                }
                float3 param_142 = hereSurf;
                float3 param_143 = lampLot;
                float param_144 = onFlatFloor;
                sameSide = lampFloorVis(param_142, param_143, param_144);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_145 = hereSurf;
                float3 param_146 = lampLot;
                float param_147 = onFlatFloor;
                float2 param_148 = horizN;
                sameSide *= lampWallVis(param_145, param_146, param_147, param_148);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
            }
            bool3 _18551 = isFire.xxx;
            roomGlow += (float3(_18551.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _18551.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _18551.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((strength * win) * win) * sameSide) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, rawContrib * sameSide)));
            float contrib = rawContrib * sameSide;
            if (contrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            falloff *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff) * sameSide, 0.0f, 1.0f));
            float3 param_149 = hereSurf;
            float3 param_150 = snowOffset;
            float3 param_151 = lampLot;
            float param_152 = onFlatFloor;
            float param_153 = isVertical;
            float param_154 = nUp;
            float2 param_155 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
            bool param_156 = isFire;
            float param_157 = onDynamicSim;
            float open = lampMarch(param_149, param_150, param_151, param_152, param_153, param_154, param_155, param_156, param_157);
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
    float _18674;
    if (ambient_tone.w >= 0.0f)
    {
        _18674 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _18674 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _18674;
    float param_158 = dayProgress;
    float3 param_159;
    float3 param_160;
    float3 param_161;
    dayPalette(param_158, param_159, param_160, param_161);
    float3 warmSun = param_159;
    float3 coolShade = param_160;
    float3 dayWindowColor = param_161;
    float3 moonWindowColor = float3(0.680000007152557373046875f, 0.819999992847442626953125f, 1.17999994754791259765625f);
    float3 windowColor = lerp(dayWindowColor, moonWindowColor, smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, nightFactor).xxx);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_162 = lampLight * ambient_lamp.z;
    float param_163 = -lift.z;
    float3 lamps = snowLampLight(param_162, param_163);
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
    float _18807;
    if (hasObjectGTAO)
    {
        _18807 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _18807 = 1.0f;
    }
    float bentSunOcc = _18807;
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
    float giStrength = (((((1.0f - nightFactor) * (1.0f - (lit * 0.550000011920928955078125f))) * lerp(0.319999992847442626953125f, 0.1599999964237213134765625f, inside)) * (1.0f - (0.64999997615814208984375f * onFlatFloor))) * (1.0f - (0.75f * isVertical))) * (1.0f - (0.699999988079071044921875f * isObjectSprite));
    float3 bounceAlbedo = 0.2800000011920928955078125f.xxx;
    float3 surfaceColor = 0.3499999940395355224609375f.xxx;
    bool hasSceneAlbedo = false;
    bool _18949 = !onSnow;
    bool _18958;
    if (_18949)
    {
        uint _18955_dummy_parameter;
        _18958 = int2(spvTextureSize(sceneColorMap, uint(0), _18955_dummy_parameter)).x > 1;
    }
    else
    {
        _18958 = _18949;
    }
    if (_18958)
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
    float3 _19001;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_164 = occlusion;
        float3 param_165 = bounceAlbedo;
        _19001 = lerp(occlusion.xxx, multiBounceAO(param_164, param_165), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _19001 = occlusion.xxx;
    }
    float3 mbOcc = _19001;
    bool _19027 = ((builtKind != 3) && (!onSnow)) && worldSpaceAO;
    bool _19033;
    if (_19027)
    {
        _19033 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _19033 = _19027;
    }
    float3 _19034;
    if (_19033)
    {
        float3 param_166 = hereSurf;
        float2 param_167 = horizN;
        float2 param_168 = nLot.xy;
        float param_169 = isVertical;
        float param_170 = onFlatFloor;
        float param_171 = onDynamicSim;
        int param_172 = storiesCount;
        _19034 = gatherRoomBounceGI(param_166, param_167, param_168, param_169, param_170, param_171, param_172);
    }
    else
    {
        _19034 = 0.0f.xxx;
    }
    float3 roomBounceGI = _19034;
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
    float3 sunTint = lerp(coolShade, warmSun, lit.xxx);
    sunTint /= dot(sunTint, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)).xxx;
    float fireShare = dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    float3 tint = lerp(1.0f.xxx, sunTint, (((clamp(ambient_tone.x, 0.0f, 1.35000002384185791015625f) * daylight) * lerp(1.0f, 0.64999997615814208984375f, inside)) * (1.0f - (0.85000002384185791015625f * fireShare))).xxx);
    float _19240;
    if (dayProgress < 0.5f)
    {
        _19240 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _19240 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _19240;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.62999999523162841796875f, 0.910000026226043701171875f, 1.7200000286102294921875f);
    float3 moonShade = float3(0.5099999904632568359375f, 0.810000002384185791015625f, 1.7799999713897705078125f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    float _19320;
    if (ambient_skyExtra.x > 0.5f)
    {
        _19320 = 0.0f;
    }
    else
    {
        _19320 = ambient_weather.y * outdoor;
    }
    float rawWet = _19320;
    bool _19331 = rawWet > 0.0f;
    bool _19337;
    if (_19331)
    {
        _19337 = ambient_clouds.y > 0.5f;
    }
    else
    {
        _19337 = _19331;
    }
    bool _19343;
    if (_19337)
    {
        _19343 = centre.w > 0.25f;
    }
    else
    {
        _19343 = _19337;
    }
    bool _19346 = _19343 && (onGround > 0.5f);
    bool _19353;
    if (_19346)
    {
        float2 param_173 = here.xy;
        _19353 = pavedGround(param_173);
    }
    else
    {
        _19353 = _19346;
    }
    bool wetPaving = _19353;
    float reflectedWindow = 0.0f;
    float2 spill = 0.0f.xx;
    bool _19366 = (((builtKind < 2) && (onDynamicSim < 0.5f)) && (roofCalm < 0.5f)) && (nightFactor > 0.0500000007450580596923828125f);
    bool _19372;
    if (_19366)
    {
        _19372 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _19372 = _19366;
    }
    if (_19372 && (lampCount > 0))
    {
        if (onGround > 0.5f)
        {
            float3 param_174 = hereSurf;
            bool param_175 = wetPaving;
            float param_176;
            float2 _19387 = windowGroundLight(param_174, param_175, param_176);
            reflectedWindow = param_176;
            spill = _19387;
            float3 spillColor = lerp(float3(1.0f, 0.64999997615814208984375f, 0.300000011920928955078125f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
            light += (spillColor * (((lerp(0.449999988079071044921875f, 1.0f, occlusion) * 0.86000001430511474609375f) * nightFactor) * spill.x));
        }
        else
        {
            if ((((ambient_clouds.y > 0.5f) && (builtKind == 0)) && (onFlatFloor < 0.5f)) && (riseHere > 8.0f))
            {
                float3 param_177 = hereSurf;
                int2 param_178 = fullPx;
                int2 param_179 = limitPx;
                float rim = windowRim(param_177, param_178, param_179);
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
    float3 param_180 = here;
    float wet = rawWet * architecturalExposure(param_180);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _19497 = centre.w < 0.25f;
        bool _19503;
        if (_19497)
        {
            _19503 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _19503 = _19497;
        }
        bool _19515;
        if (_19503)
        {
            float2 param_181 = pixel;
            float3 param_182 = p;
            float3 param_183 = here;
            float3 param_184 = nSurf;
            _19515 = isRainRoofPixel(param_181, param_182, param_183, param_184);
        }
        else
        {
            _19515 = _19503;
        }
        bool onRoof = _19515;
        if (onRoof)
        {
            float3 param_185 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_185);
            float2 param_186 = here.xy;
            float2 source = lotSource(param_186);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_187 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_188 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_189 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_187)) + (0.300000011920928955078125f * smoothNoise(param_188))) + (0.1500000059604644775390625f * smoothNoise(param_189));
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
                    float2 param_190 = here.xy;
                    float2 source_1 = lotSource(param_190);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_191 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_192 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_193 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_191)) + (0.3300000131130218505859375f * smoothNoise(param_192))) + (0.1500000059604644775390625f * smoothNoise(param_193));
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
                        float2 param_194 = here.xy;
                        float3 param_195 = surfaceColor;
                        float param_196 = (reflectedWindow * nightFactor) * standing;
                        light += wetWindowLight(param_194, param_195, param_196);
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
            float3 param_197 = light;
            float3 param_198 = surfaceColor;
            float3 param_199 = here;
            float param_200 = max(0.0f, riseHere / 40.0f);
            float param_201 = lit;
            float param_202 = outdoor * (1.0f - lampShare);
            light = outdoorAir(param_197, param_198, param_199, param_200, param_201, param_202);
        }
        float strength_1 = shaftStrength();
        if (((((strength_1 > 0.00999999977648258209228515625f) && (inside > 0.800000011920928955078125f)) && (roofCalm < 0.100000001490116119384765625f)) && (onDynamicSim < 0.100000001490116119384765625f)) && (isVertical < 0.5f))
        {
            int2 param_203 = hereCell;
            float param_204 = here.z;
            float param_205 = ambient_contact.w;
            float param_206 = 0.100000001490116119384765625f;
            int row = storyRowAt(param_203, param_204, param_205, param_206);
            int2 param_207 = hereCell;
            int param_208 = row;
            float param_209 = hereBase0 + (float(row) * 2.9500000476837158203125f);
            float base_1 = floorAt(param_207, param_208, param_209);
            float3 param_210 = here;
            float param_211 = base_1;
            int param_212 = row;
            float beam = windowShaft(param_210, param_211, param_212) * strength_1;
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
