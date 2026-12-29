static const float _12210[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _12304[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _12644[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _12741[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
Texture2D<float4> sunShadowMap : register(t13, space2);
SamplerState _sunShadowMap_sampler : register(s13, space2);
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
        bool _13530 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _13539;
        if (_13530)
        {
            _13539 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _13539 = _13530;
        }
        bool _13547;
        if (_13539)
        {
            _13547 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _13547 = _13539;
        }
        if (_13547)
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
    bool _13629 = bridge < 1.0f;
    bool _13637;
    if (_13629)
    {
        _13637 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _13637 = _13629;
    }
    return _13637 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _496;
    if (terrain)
    {
        _496 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _496 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _496;
    float _520;
    if (terrain)
    {
        _520 = key;
    }
    else
    {
        _520 = key - (0.800000011920928955078125f * h);
    }
    float s = _520;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _827;
    if (ground < 1.0f)
    {
        _827 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _827 = -100000.0f;
    }
    return _827;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2123 = size.x <= 0.0f;
    bool _2130;
    if (!_2123)
    {
        _2130 = size.y <= 0.0f;
    }
    else
    {
        _2130 = _2123;
    }
    if (_2130)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2143;
    if (orientation == 1)
    {
        _2143 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2157;
        if (orientation == 2)
        {
            _2157 = size - _point;
        }
        else
        {
            float2 _2166;
            if (orientation == 3)
            {
                _2166 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2166 = _point;
            }
            _2157 = _2166;
        }
        _2143 = _2157;
    }
    float2 source = _2143;
    uint _2185_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2185_dummy_parameter));
    bool _2192 = mapSize.y >= (mapSize.x * 2);
    bool _2198;
    if (_2192)
    {
        _2198 = mapSize.x > 1;
    }
    else
    {
        _2198 = _2192;
    }
    int2 _2199;
    if (_2198)
    {
        _2199 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2199 = mapSize;
    }
    int2 baseSize = _2199;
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
    float2 _1988;
    if (orientation == 1)
    {
        _1988 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2002;
        if (orientation == 2)
        {
            _2002 = size - _point;
        }
        else
        {
            float2 _2011;
            if (orientation == 3)
            {
                _2011 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2011 = _point;
            }
            _2002 = _2011;
        }
        _1988 = _2002;
    }
    float2 source = _1988;
    bool _2029 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2037;
    if (!_2029)
    {
        _2037 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2037 = _2029;
    }
    if (_2037)
    {
        return fallback;
    }
    uint _2045_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2045_dummy_parameter));
    bool _2052 = mapSize.y >= (mapSize.x * 2);
    bool _2058;
    if (_2052)
    {
        _2058 = mapSize.x > 1;
    }
    else
    {
        _2058 = _2052;
    }
    int2 _2059;
    if (_2058)
    {
        _2059 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2059 = mapSize;
    }
    int2 baseSize = _2059;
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
    float _2296;
    if (slope > 0.100000001490116119384765625f)
    {
        _2296 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _2296 = 0.0f;
    }
    return _2296;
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
    float3 _844;
    if (lift.z > 0.5f)
    {
        _844 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _844 = 0.0f.xxx;
    }
    return _844;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _987;
    if ((orient & 1) == 0)
    {
        _987 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _987 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _987;
    int margin = int(ambient_frame.w + 0.5f);
    int _1008;
    if (hTiles > 0)
    {
        _1008 = hTiles + (2 * margin);
    }
    else
    {
        _1008 = size.x;
    }
    return _1008;
}

int indoorStories()
{
    uint _1026_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1026_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _1046 = (row < 0) || (row >= stories);
    bool _1053;
    if (!_1046)
    {
        _1053 = at.x < 0;
    }
    else
    {
        _1053 = _1046;
    }
    bool _1060;
    if (!_1053)
    {
        _1060 = at.y < 0;
    }
    else
    {
        _1060 = _1053;
    }
    bool _1069;
    if (!_1060)
    {
        _1069 = at.x >= size.x;
    }
    else
    {
        _1069 = _1060;
    }
    bool _1077;
    if (!_1069)
    {
        _1077 = at.y >= bandH;
    }
    else
    {
        _1077 = _1069;
    }
    if (_1077)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _1088 = band < 0;
    bool _1099;
    if (!_1088)
    {
        _1099 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _1099 = _1088;
    }
    if (_1099)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _1254_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1254_dummy_parameter));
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
    float _1291;
    if (code == 0)
    {
        _1291 = fallback;
    }
    else
    {
        _1291 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1291;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _10217_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _10217_dummy_parameter));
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
    float _10353;
    int _10401;
    int _10408;
    int _10430;
    float _10451;
    float _10567;
    float _10588;
    float2 _10608;
    float2 _10615;
    float2 _10626;
    float2 _10642;
    float2 _10653;
    float2 _10660;
    bool _10814;
    float _10974;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _10310 = cell.x < 0;
            bool _10317;
            if (!_10310)
            {
                _10317 = cell.y < 0;
            }
            else
            {
                _10317 = _10310;
            }
            bool _10326;
            if (!_10317)
            {
                _10326 = cell.x >= mSize.x;
            }
            else
            {
                _10326 = _10317;
            }
            bool _10334;
            if (!_10326)
            {
                _10334 = cell.y >= bandH;
            }
            else
            {
                _10334 = _10326;
            }
            if (_10334)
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
                _10353 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _10353 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _10353;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _10401 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _10408 = rBase - 1;
                    }
                    else
                    {
                        _10408 = rBase + 1;
                    }
                    _10401 = _10408;
                }
                int r = _10401;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _10430 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _10430 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _10430;
                if (rowCode == 0)
                {
                    _10451 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _10451 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _10451;
                bool _10476 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _10486;
                if (!_10476)
                {
                    _10486 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _10486 = _10476;
                }
                if (_10486)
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
                bool2 _10562 = (d <= 1).xx;
                float2 wn = float2(_10562.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _10562.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _10567 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _10567 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _10567;
                if (d <= 1)
                {
                    _10588 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _10588 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _10588;
                if (d == 0)
                {
                    _10608 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _10615 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10626 = cMin;
                        }
                        else
                        {
                            _10626 = float2(cMin.x, cMax.y);
                        }
                        _10615 = _10626;
                    }
                    _10608 = _10615;
                }
                float2 segA = _10608;
                if (d == 0)
                {
                    _10642 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _10653 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10660 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _10660 = cMax;
                        }
                        _10653 = _10660;
                    }
                    _10642 = _10653;
                }
                float2 segB = _10642;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _10724 = useR.xx;
                    float2 closest = float2(_10724.x ? clR.x : clS.x, _10724.y ? clR.y : clS.y);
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
                            _10814 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _10814 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _10814;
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
                    bool2 _10931 = useR_1.xx;
                    float2 closest_1 = float2(_10931.x ? clR_1.x : clS_1.x, _10931.y ? clR_1.y : clS_1.y);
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
                        _10974 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _10974 = 0.0f;
                    }
                    float endPen_1 = _10974;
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
                    bool2 _11112 = useR_2.xx;
                    float2 closest_2 = float2(_11112.x ? clR_2.x : clS_2.x, _11112.y ? clR_2.y : clS_2.y);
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
    bool _3668 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3678;
    if (!_3668)
    {
        _3678 = op0.x >= float(oSize.x);
    }
    else
    {
        _3678 = _3668;
    }
    bool _3687;
    if (!_3678)
    {
        _3687 = op0.y >= float(halfH);
    }
    else
    {
        _3687 = _3678;
    }
    if (_3687)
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
    bool _3751 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3761;
    if (!_3751)
    {
        _3761 = op1.x >= float(oSize.x);
    }
    else
    {
        _3761 = _3751;
    }
    bool _3770;
    if (!_3761)
    {
        _3770 = op1.y >= float(halfH);
    }
    else
    {
        _3770 = _3761;
    }
    if (_3770)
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
    uint _1477_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1477_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1529;
    float _1542;
    float2 _1663;
    float2 _1671;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1529 = f.x;
        }
        else
        {
            _1529 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1542 = f.y;
        }
        else
        {
            _1542 = 1.0f - f.y;
        }
        float weight = _1529 * _1542;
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
            _1663 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1671 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1681 = (part == 3).xx;
                _1671 = float2(_1681.x ? (-1.0f).xx.x : 1.0f.xx.x, _1681.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1663 = _1671;
        }
        float2 toward = _1663;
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
    float2 _2835;
    if (part == 1)
    {
        _2835 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2841;
        if (part == 2)
        {
            _2841 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2847 = (part == 3).xx;
            _2841 = float2(_2847.x ? (-1.0f).xx.x : 1.0f.xx.x, _2847.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2835 = _2841;
    }
    float2 toward = _2835;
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
    uint _9604_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _9604_dummy_parameter)));
    float occ = 0.0f;
    float _9618;
    float _9626;
    float _9635;
    int2 _9732;
    int2 _9739;
    float2 _9753;
    float2 _9762;
    float2 _9771;
    float2 _9812;
    float2 _9821;
    float2 _9830;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _9618 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9626 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9635 = u.y;
                }
                else
                {
                    _9635 = 1.0f - u.y;
                }
                _9626 = _9635;
            }
            _9618 = _9626;
        }
        float dist = _9618;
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
                _9732 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _9739 = int2(1, 0);
                }
                else
                {
                    bool2 _9746 = (d == 2).xx;
                    _9739 = int2(_9746.x ? int2(0, -1).x : int2(0, 1).x, _9746.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _9732 = _9739;
            }
            int2 _step = _9732;
            if (d == 0)
            {
                _9753 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _9762 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _9771 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _9771 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _9762 = _9771;
                }
                _9753 = _9762;
            }
            float2 nbrU = _9753;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _9796 = rHere == rNbr;
            bool _9805;
            if (!_9796)
            {
                _9805 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _9805 = _9796;
            }
            if (_9805)
            {
                continue;
            }
            if (d == 0)
            {
                _9812 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _9821 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _9830 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _9830 = float2(u.x, 1.0f);
                    }
                    _9821 = _9830;
                }
                _9812 = _9821;
            }
            float2 edgeLocal = _9812;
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
                float _10108;
                if (part <= 2)
                {
                    _10108 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _10108 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _10108;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _10135;
                    if (part <= 2)
                    {
                        _10135 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _10135 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _10135;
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
    uint _3418_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3418_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3432 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3442;
    if (!_3432)
    {
        float2 _3439 = wSize - 0.5f.xx;
        _3442 = any(bool2(wp.x >= _3439.x, wp.y >= _3439.y));
    }
    else
    {
        _3442 = _3432;
    }
    if (_3442)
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
    bool _12086 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _12096;
    if (!_12086)
    {
        _12096 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _12096 = _12086;
    }
    bool _12106;
    if (!_12096)
    {
        _12106 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _12106 = _12096;
    }
    bool _12116;
    if (!_12106)
    {
        _12116 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _12116 = _12106;
    }
    if (_12116)
    {
        return 0.0f;
    }
    uint _12123_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _12123_dummy_parameter)));
    bool _12128 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _12138;
    if (!_12128)
    {
        float2 _12135 = wSize - 8.0f.xx;
        _12138 = any(bool2(wpC.x >= _12135.x, wpC.y >= _12135.y));
    }
    else
    {
        _12138 = _12128;
    }
    if (_12138)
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
        float wy = _12210[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.0500000007450580596923828125f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_12210[ix + 2] * wy));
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
    bool _11892 = p.x < (-0.5f);
    bool _11899;
    if (!_11892)
    {
        _11899 = p.y < (-0.5f);
    }
    else
    {
        _11899 = _11892;
    }
    bool _11908;
    if (!_11899)
    {
        _11908 = p.x >= float(aoSize);
    }
    else
    {
        _11908 = _11899;
    }
    bool _11917;
    if (!_11908)
    {
        _11917 = p.y >= float(aoSize);
    }
    else
    {
        _11917 = _11908;
    }
    if (_11917)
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
        float sy = ambient_view.y + ((snapScene.y + _12304[r]) * scale);
        bool _12315 = sy < 0.0f;
        bool _12324;
        if (!_12315)
        {
            _12324 = sy > float(limit.y);
        }
        else
        {
            _12324 = _12315;
        }
        if (_12324)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _12354 = sx < 0.0f;
            bool _12363;
            if (!_12354)
            {
                _12363 = sx > float(limit.x);
            }
            else
            {
                _12363 = _12354;
            }
            if (_12363)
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
    int2 _11459;
    int2 _11465;
    float2 _11492;
    float2 _11499;
    float2 _11510;
    float2 _11526;
    float2 _11537;
    float2 _11544;
    float2 _11578;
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
                    _11459 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _11465 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _11471 = (d == 2).xx;
                        _11465 = int2(_11471.x ? int2(0, -1).x : int2(0, 1).x, _11471.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _11459 = _11465;
                }
                int2 _step = _11459;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _11492 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _11499 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _11510 = cMin;
                        }
                        else
                        {
                            _11510 = float2(cMin.x, cMax.y);
                        }
                        _11499 = _11510;
                    }
                    _11492 = _11499;
                }
                float2 segA = _11492;
                if (d == 0)
                {
                    _11526 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _11537 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _11544 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _11544 = cMax;
                        }
                        _11537 = _11544;
                    }
                    _11526 = _11537;
                }
                float2 segB = _11526;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _11578 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _11578 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _11578;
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
    int _1363;
    if (diagonal)
    {
        _1363 = 5;
    }
    else
    {
        _1363 = (normal.x > 0.5f) ? 4 : 1;
    }
    int outward = _1363;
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
    float _3022;
    if (f00 == 0)
    {
        _3022 = 0.0f;
    }
    else
    {
        _3022 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _3022;
    float _3054;
    if (f10 == 0)
    {
        _3054 = 0.0f;
    }
    else
    {
        _3054 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _3054;
    float _3086;
    if (f01 == 0)
    {
        _3086 = 0.0f;
    }
    else
    {
        _3086 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _3086;
    float _3118;
    if (f11 == 0)
    {
        _3118 = 0.0f;
    }
    else
    {
        _3118 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3118;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3210 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3220;
    if (!_3210)
    {
        _3220 = op0.x >= float(oSize.x);
    }
    else
    {
        _3220 = _3210;
    }
    bool _3229;
    if (!_3220)
    {
        _3229 = op0.y >= float(halfH);
    }
    else
    {
        _3229 = _3220;
    }
    if (_3229)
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
    bool _3296 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3306;
    if (!_3296)
    {
        _3306 = op1.x >= float(oSize.x);
    }
    else
    {
        _3306 = _3296;
    }
    bool _3315;
    if (!_3306)
    {
        _3315 = op1.y >= float(halfH);
    }
    else
    {
        _3315 = _3306;
    }
    if (_3315)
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
    float _12720;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _12644[i];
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
            _12720 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _12720 = 0.0f;
        }
        float occ = _12720;
        sum += (occ * _12741[i]);
        wSum += _12741[i];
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
    bool _12805 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _12815;
    if (!_12805)
    {
        _12815 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _12815 = _12805;
    }
    bool _12825;
    if (!_12815)
    {
        _12825 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _12825 = _12815;
    }
    bool _12835;
    if (!_12825)
    {
        _12835 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _12835 = _12825;
    }
    if (_12835)
    {
        return 0.0f;
    }
    uint _12842_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _12842_dummy_parameter)));
    bool _12847 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _12857;
    if (!_12847)
    {
        float2 _12854 = wSize - 6.0f.xx;
        _12857 = any(bool2(wp.x >= _12854.x, wp.y >= _12854.y));
    }
    else
    {
        _12857 = _12847;
    }
    if (_12857)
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
    float _11264;
    float _11272;
    float _11281;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _11264 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _11272 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _11281 = u.y;
                }
                else
                {
                    _11281 = 1.0f - u.y;
                }
                _11272 = _11281;
            }
            _11264 = _11272;
        }
        float dist = _11264;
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
    float2 _5401;
    if (part == 1)
    {
        _5401 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5407;
        if (part == 2)
        {
            _5407 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5413 = (part == 3).xx;
            _5407 = float2(_5413.x ? (-1.0f).xx.x : 1.0f.xx.x, _5413.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5401 = _5407;
    }
    float2 toward = _5401;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot)
{
    bool3 _6589 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_6589.x ? here.x : lampLot.x, _6589.y ? here.y : lampLot.y, _6589.z ? here.z : lampLot.z);
    bool3 _6599 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_6599.x ? lampLot.x : here.x, _6599.y ? lampLot.y : here.y, _6599.z ? lampLot.z : here.z);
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
    bool _6633 = depth < 0.0599999986588954925537109375f;
    bool _6642;
    if (!_6633)
    {
        _6642 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _6642 = _6633;
    }
    if (_6642)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _6672;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _6672 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _6672 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _6672) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param_6 = c;
    int param_7 = 2;
    int param_8 = 0;
    int bits = maskCatAt(param_6, param_7, param_8);
    bool _6699 = (bits & 8) == 0;
    bool _6714;
    if (!_6699)
    {
        int2 param_9 = c;
        int param_10 = 0;
        float param_11 = topZ - 1.0f;
        _6714 = abs(floorAt(param_9, param_10, param_11) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _6714 = _6699;
    }
    bool _6728;
    if (!_6714)
    {
        int param_12 = bits & 7;
        float2 param_13 = p - float2(c);
        _6728 = !inCellPart(param_12, param_13);
    }
    else
    {
        _6728 = _6714;
    }
    if (_6728)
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
    float _6891;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _6850 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _6857;
        if (_6850)
        {
            _6857 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _6857 = _6850;
        }
        bool between = _6857;
        bool _6860 = onFlatFloor > 0.5f;
        bool _6869;
        if (_6860)
        {
            _6869 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _6869 = _6860;
        }
        bool _6878;
        if (_6869)
        {
            _6878 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _6878 = _6869;
        }
        bool underReceiverFloor = _6878;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _6891 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _6891 = 1.0f;
        }
        float t = _6891;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_8 = c;
        int param_9 = s;
        float param_10 = nomZ;
        float slabZ = floorAt(param_8, param_9, param_10);
        bool _6931 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _6938;
        if (_6931)
        {
            _6938 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _6938 = _6931;
        }
        bool slabBetween = _6938;
        bool _6941 = onFlatFloor > 0.5f;
        bool _6949;
        if (_6941)
        {
            _6949 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _6949 = _6941;
        }
        bool _6958;
        if (_6949)
        {
            _6958 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _6958 = _6949;
        }
        bool slabUnderFloor = _6958;
        bool _6961 = slabBetween || slabUnderFloor;
        bool _6974;
        if (_6961)
        {
            int2 param_11 = c;
            int param_12 = s;
            float2 param_13 = p - float2(c);
            _6974 = hasFloorSlabAt(param_11, param_12, param_13);
        }
        else
        {
            _6974 = _6961;
        }
        if (_6974)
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
    uint _7018_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _7018_dummy_parameter));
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
    float _7156;
    float _7227;
    float _7250;
    float _7327;
    int2 _7403;
    float _7437;
    float2 _7475;
    int _7491;
    int _7512;
    float _7546;
    int2 _7612;
    for (int i = 0; i < 28; i++)
    {
        bool _7096 = cell.x < 0;
        bool _7102;
        if (_7096)
        {
            _7102 = stepDir.x <= 0;
        }
        else
        {
            _7102 = _7096;
        }
        bool _7117;
        if (!_7102)
        {
            bool _7110 = cell.x >= maskTexSize.x;
            bool _7116;
            if (_7110)
            {
                _7116 = stepDir.x >= 0;
            }
            else
            {
                _7116 = _7110;
            }
            _7117 = _7116;
        }
        else
        {
            _7117 = _7102;
        }
        bool _7130;
        if (!_7117)
        {
            bool _7123 = cell.y < 0;
            bool _7129;
            if (_7123)
            {
                _7129 = stepDir.y <= 0;
            }
            else
            {
                _7129 = _7123;
            }
            _7130 = _7129;
        }
        else
        {
            _7130 = _7117;
        }
        bool _7144;
        if (!_7130)
        {
            bool _7137 = cell.y >= maskBandH;
            bool _7143;
            if (_7137)
            {
                _7143 = stepDir.y >= 0;
            }
            else
            {
                _7143 = _7137;
            }
            _7144 = _7143;
        }
        else
        {
            _7144 = _7130;
        }
        if (_7144)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _7156 = next.x;
        }
        else
        {
            _7156 = next.y;
        }
        float t = _7156;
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
                    _7227 = direction.x - direction.y;
                }
                else
                {
                    _7227 = direction.x + direction.y;
                }
                float denom = _7227;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _7250 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _7250 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _7250;
                    bool _7290 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _7297;
                    if (_7290)
                    {
                        _7297 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _7297 = _7290;
                    }
                    if (_7297)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _7313 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _7321;
                        if (_7313)
                        {
                            _7321 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _7321 = _7313;
                        }
                        if (_7321)
                        {
                            if (rowCell == 0)
                            {
                                _7327 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _7327 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _7327;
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
                _7403 = int2(stepDir.x, 0);
            }
            else
            {
                _7403 = int2(0, stepDir.y);
            }
            int2 to = cell + _7403;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _7437 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _7437 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _7437;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _7475 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _7475 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _7475;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _7491 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _7491 = 0;
                }
                int roomA = _7491;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _7512 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _7512 = 0;
                }
                int roomB = _7512;
                bool _7532 = roomA != roomB;
                bool _7540;
                if (_7532)
                {
                    _7540 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _7540 = _7532;
                }
                if (_7540)
                {
                    if (row == 0)
                    {
                        _7546 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _7546 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _7546;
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
                _7612 = int2(stepDir.x, 0);
            }
            else
            {
                _7612 = int2(0, stepDir.y);
            }
            cell += _7612;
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
    bool _4877 = xy.x < (-0.449999988079071044921875f);
    bool _4884;
    if (!_4877)
    {
        _4884 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4884 = _4877;
    }
    bool _4894;
    if (!_4884)
    {
        _4894 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4894 = _4884;
    }
    bool _4904;
    if (!_4894)
    {
        _4904 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4904 = _4894;
    }
    if (_4904)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4935 = allMaxB == 0;
    bool _4948;
    if (!_4935)
    {
        _4948 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4948 = _4935;
    }
    if (_4948)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4967 = allMinB > 0;
    bool _4978;
    if (_4967)
    {
        _4978 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4978 = _4967;
    }
    if (_4978)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4998 = s1MaxB == 0;
    bool _5009;
    if (!_4998)
    {
        _5009 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5009 = _4998;
    }
    if (_5009)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _5028 = upMinB == 0;
        bool _5039;
        if (!_5028)
        {
            _5039 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5039 = _5028;
        }
        if (_5039)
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
    bool _4175 = maxR < 0.5f;
    bool _4186;
    if (!_4175)
    {
        _4186 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4186 = _4175;
    }
    if (_4186)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4200 = gR.x > 0.5f;
    bool _4210;
    if (_4200)
    {
        _4210 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4210 = _4200;
    }
    bool _4221;
    if (_4210)
    {
        _4221 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4221 = _4210;
    }
    bool _4224 = gR.y > 0.5f;
    bool _4234;
    if (_4224)
    {
        _4234 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4234 = _4224;
    }
    bool _4244;
    if (_4234)
    {
        _4244 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4244 = _4234;
    }
    bool _4247 = gR.z > 0.5f;
    bool _4257;
    if (_4247)
    {
        _4257 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4257 = _4247;
    }
    bool _4267;
    if (_4257)
    {
        _4267 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4267 = _4257;
    }
    bool _4270 = gR.w > 0.5f;
    bool _4280;
    if (_4270)
    {
        _4280 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4280 = _4270;
    }
    bool _4290;
    if (_4280)
    {
        _4290 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4290 = _4280;
    }
    bool4 cand = bool4(_4221, _4244, _4267, _4290);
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
    float _4522;
    if (f00 == 0)
    {
        _4522 = 0.0f;
    }
    else
    {
        _4522 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4522;
    float _4556;
    if (f10 == 0)
    {
        _4556 = 0.0f;
    }
    else
    {
        _4556 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4556;
    float _4590;
    if (f01 == 0)
    {
        _4590 = 0.0f;
    }
    else
    {
        _4590 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4590;
    float _4624;
    if (f11 == 0)
    {
        _4624 = 0.0f;
    }
    else
    {
        _4624 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4624;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4695 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4705;
    if (!_4695)
    {
        _4705 = op0.x >= float(oSize.x);
    }
    else
    {
        _4705 = _4695;
    }
    bool _4714;
    if (!_4705)
    {
        _4714 = op0.y >= float(halfH);
    }
    else
    {
        _4714 = _4705;
    }
    if (_4714)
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
    bool _4802 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4812;
    if (!_4802)
    {
        _4812 = op1.x >= float(oSize.x);
    }
    else
    {
        _4812 = _4802;
    }
    bool _4821;
    if (!_4812)
    {
        _4821 = op1.y >= float(halfH);
    }
    else
    {
        _4821 = _4812;
    }
    if (_4821)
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
    float2 _5076 = (-marginPx).xx;
    bool _5078 = any(bool2(op0Mid.x < _5076.x, op0Mid.y < _5076.y));
    bool _5090;
    if (!_5078)
    {
        _5090 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5090 = _5078;
    }
    bool _5101;
    if (!_5090)
    {
        _5101 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5101 = _5090;
    }
    if (_5101)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5142 = (-marginPx).xx;
    bool _5144 = any(bool2(op1Mid.x < _5142.x, op1Mid.y < _5142.y));
    bool _5156;
    if (!_5144)
    {
        _5156 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5156 = _5144;
    }
    bool _5167;
    if (!_5156)
    {
        _5167 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5167 = _5156;
    }
    if (_5167)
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
    bool _3801 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3811;
    if (!_3801)
    {
        float2 _3808 = wSize - 0.5f.xx;
        _3811 = any(bool2(wp.x >= _3808.x, wp.y >= _3808.y));
    }
    else
    {
        _3811 = _3801;
    }
    if (_3811)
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
    bool _3954 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3965;
    if (!_3954)
    {
        _3965 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3965 = _3954;
    }
    bool _3976;
    if (!_3965)
    {
        _3976 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3976 = _3965;
    }
    bool _3987;
    if (!_3976)
    {
        _3987 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3987 = _3976;
    }
    if (_3987)
    {
        return;
    }
    bool _3995 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _4005;
    if (!_3995)
    {
        float2 _4002 = wSize + 3.0f.xx;
        _4005 = any(bool2(wpMid.x >= _4002.x, wpMid.y >= _4002.y));
    }
    else
    {
        _4005 = _3995;
    }
    if (_4005)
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
    bool _2365 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _2375;
    if (!_2365)
    {
        float2 _2372 = wSize - 1.0f.xx;
        _2375 = any(bool2(wp.x >= _2372.x, wp.y >= _2372.y));
    }
    else
    {
        _2375 = _2365;
    }
    if (_2375)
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
        uint _2621_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2621_dummy_parameter)));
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
    bool _2692 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2701;
    if (!_2692)
    {
        _2701 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2701 = _2692;
    }
    bool _2710;
    if (!_2701)
    {
        _2710 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2710 = _2701;
    }
    if (_2710)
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
    uint _7747_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _7747_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _7757_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _7757_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _7771_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _7771_dummy_parameter)));
    int _7775;
    if (hasVoxels)
    {
        int2 param = vSize;
        _7775 = voxelAoRows(param);
    }
    else
    {
        _7775 = 1;
    }
    int vAoRows = _7775;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _7802 = hasVoxels && (vAoSize > 0);
    bool _7811;
    if (_7802)
    {
        _7811 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _7811 = _7802;
    }
    bool hasColBounds = _7811;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _7853;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _7853 = rayProj / projLen.xx;
    }
    else
    {
        _7853 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _7853;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _7919;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _7919 = outDir.xy / horizLen.xx;
    }
    else
    {
        _7919 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _7919;
    float2 _7932;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _7932 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _7932 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _7932;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _7961 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_7961.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _7961.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _7961.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _8101;
    float _8376;
    float _8382;
    float _8583;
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
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float3 param_1 = q;
        float3 param_2 = lampLot;
        bool param_3 = isFire;
        int sampleMode = lampSampleMode(param_1, param_2, param_3);
        if (sampleMode != 0)
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _8051 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _8060;
            if (_8051)
            {
                float2 _8057 = gridSize - 1.0f.xx;
                _8060 = all(bool2(texel.x <= _8057.x, texel.y <= _8057.y));
            }
            else
            {
                _8060 = _8051;
            }
            if (_8060)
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
                        _8101 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _8101 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _8101;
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
                        bool _8169 = !hasColBounds;
                        bool _8193;
                        if (!_8169)
                        {
                            float2 param_4 = q.xy;
                            float param_5 = q.z - halfDz;
                            float param_6 = q.z + halfDz;
                            int param_7 = vAoSize;
                            int param_8 = vAoYBase;
                            float2 param_9 = lotSz;
                            _8193 = voxelColumnOverlap(param_4, param_5, param_6, param_7, param_8, param_9);
                        }
                        else
                        {
                            _8193 = _8169;
                        }
                        if (_8193)
                        {
                            float3 param_10 = q;
                            float3 param_11 = dQ;
                            float3 param_12 = coneU;
                            float3 param_13 = coneV;
                            float param_14 = rTiles;
                            float param_15 = pad;
                            float param_16 = kTop;
                            float param_17 = fade;
                            int2 param_18 = vSize;
                            int param_19 = vHalfH;
                            float param_20 = vTopMarginHalf;
                            int2 param_21 = vSliceMax;
                            float2 param_22 = lotSz;
                            float2 param_23 = invVSize;
                            float4 param_24 = laneLit;
                            stepHullCone4(param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23, param_24);
                            laneLit = param_24;
                        }
                    }
                    else
                    {
                        float3 qA = float3(lampLot.xy + (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        float3 qB = float3(lampLot.xy - (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        bool _8252 = !hasColBounds;
                        bool _8299;
                        if (!_8252)
                        {
                            float2 param_25 = qA.xy;
                            float param_26 = q.z - halfDz;
                            float param_27 = q.z + halfDz;
                            int param_28 = vAoSize;
                            int param_29 = vAoYBase;
                            float2 param_30 = lotSz;
                            bool _8275 = voxelColumnOverlap(param_25, param_26, param_27, param_28, param_29, param_30);
                            bool _8298;
                            if (_8275)
                            {
                                float2 param_31 = qB.xy;
                                float param_32 = q.z - halfDz;
                                float param_33 = q.z + halfDz;
                                int param_34 = vAoSize;
                                int param_35 = vAoYBase;
                                float2 param_36 = lotSz;
                                _8298 = voxelColumnOverlap(param_31, param_32, param_33, param_34, param_35, param_36);
                            }
                            else
                            {
                                _8298 = _8275;
                            }
                            _8299 = _8298;
                        }
                        else
                        {
                            _8299 = _8252;
                        }
                        if (_8299)
                        {
                            float4 litA = laneLit;
                            float4 litB = laneLit;
                            float3 param_37 = qA;
                            float3 param_38 = dQ;
                            float3 param_39 = coneU;
                            float3 param_40 = coneV;
                            float param_41 = rTiles;
                            float param_42 = pad;
                            float param_43 = kTop;
                            float param_44 = fade;
                            int2 param_45 = vSize;
                            int param_46 = vHalfH;
                            float param_47 = vTopMarginHalf;
                            int2 param_48 = vSliceMax;
                            float2 param_49 = lotSz;
                            float2 param_50 = invVSize;
                            float4 param_51 = litA;
                            stepHullCone4(param_37, param_38, param_39, param_40, param_41, param_42, param_43, param_44, param_45, param_46, param_47, param_48, param_49, param_50, param_51);
                            litA = param_51;
                            float3 param_52 = qB;
                            float3 param_53 = dQ;
                            float3 param_54 = coneU;
                            float3 param_55 = coneV;
                            float param_56 = rTiles;
                            float param_57 = pad;
                            float param_58 = kTop;
                            float param_59 = fade;
                            int2 param_60 = vSize;
                            int param_61 = vHalfH;
                            float param_62 = vTopMarginHalf;
                            int2 param_63 = vSliceMax;
                            float2 param_64 = lotSz;
                            float2 param_65 = invVSize;
                            float4 param_66 = litB;
                            stepHullCone4(param_52, param_53, param_54, param_55, param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63, param_64, param_65, param_66);
                            litB = param_66;
                            laneLit = max(litA, litB);
                        }
                    }
                    if (sampleMode != 1)
                    {
                        _8376 = 0.0f;
                    }
                    else
                    {
                        if (onSim > 0.5f)
                        {
                            _8382 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _8382 = 1.0f;
                        }
                        _8376 = _8382;
                    }
                    float simLampGuard = _8376;
                    if (simLampGuard > 0.00999999977648258209228515625f)
                    {
                        float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                        float3 param_67 = lampLot + (simRay * rMid);
                        float3 param_68 = simRay * stepLen;
                        float param_69 = 0.180000007152557373046875f;
                        float param_70 = rSimPx;
                        float2 param_71 = rayPerp;
                        float param_72 = (((onFlatFloor > 0.5f) && (onSim < 0.5f)) ? sourceFade : fade) * simLampGuard;
                        float2 param_73 = wSize;
                        float2 param_74 = simLaneLit;
                        stepSimCone2(param_67, param_68, param_69, param_70, param_71, param_72, param_73, param_74);
                        simLaneLit = param_74;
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
                    bool _8464 = sampleMode == 1;
                    bool _8472;
                    if (_8464)
                    {
                        _8472 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _8472 = _8464;
                    }
                    if (_8472)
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
                                _8583 = solidRun + stepLen;
                            }
                            else
                            {
                                _8583 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _8583;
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
                        float3 param_75 = q;
                        float param_76 = spreadPx;
                        float2 param_77 = rayPerp;
                        float2 param_78 = rayDirPx;
                        float param_79 = keyPerPx;
                        float param_80 = shellDepth;
                        float param_81 = frontSoft;
                        float2 param_82 = diskJitter;
                        float2 seen = hiddenAtSoft(param_75, param_76, param_77, param_78, param_79, param_80, param_81, param_82);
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
    float3 _13059;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _13059 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _13059 = 0.0f.xxx;
    }
    return _13059;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _13076_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _13076_dummy_parameter));
    bool _13079 = bSize.x <= 1;
    bool _13087;
    if (!_13079)
    {
        _13087 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _13087 = _13079;
    }
    if (_13087)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _13100;
    if ((orient & 1) == 0)
    {
        _13100 = ambient_drift.zw;
    }
    else
    {
        _13100 = ambient_drift.wz;
    }
    float2 camLotSz = max(_13100, 1.0f.xx);
    bool2 _13117 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_13117.x ? horizN.x : 0.707106769084930419921875f.xx.x, _13117.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _13267;
    float2 _13274;
    float2 _13281;
    float _13298;
    float _13305;
    float _13313;
    float _13321;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _13267 = off0;
        }
        else
        {
            if (k == 1)
            {
                _13274 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _13281 = off2;
                }
                else
                {
                    bool2 _13290 = (k == 3).xx;
                    _13281 = float2(_13290.x ? off3.x : off4.x, _13290.y ? off3.y : off4.y);
                }
                _13274 = _13281;
            }
            _13267 = _13274;
        }
        float2 offK = _13267;
        if (k == 0)
        {
            _13298 = w0;
        }
        else
        {
            if (k == 1)
            {
                _13305 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _13313 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _13321 = w14.z;
                    }
                    else
                    {
                        _13321 = w14.w;
                    }
                    _13313 = _13321;
                }
                _13305 = _13313;
            }
            _13298 = _13305;
        }
        float wK = _13298;
        float2 qXY = probeXY + offK;
        bool _13339 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _13347;
        if (!_13339)
        {
            _13347 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _13347 = _13339;
        }
        if (_13347)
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
    float3 _13402;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _13402 = acc / wSum.xxx;
    }
    else
    {
        _13402 = 0.0f.xxx;
    }
    return _13402;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1720;
    if (orientation == 1)
    {
        _1720 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1734;
        if (orientation == 2)
        {
            _1734 = size - camera;
        }
        else
        {
            float2 _1743;
            if (orientation == 3)
            {
                _1743 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1743 = camera;
            }
            _1734 = _1743;
        }
        _1720 = _1734;
    }
    return _1720;
}

bool pavedGround(float2 here)
{
    float2 param = here;
    float2 lot = lotSource(param);
    bool _5938 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _5950;
    if (!_5938)
    {
        float2 _5947 = ambient_drift.zw - 1.0f.xx;
        _5950 = any(bool2(lot.x >= _5947.x, lot.y >= _5947.y));
    }
    else
    {
        _5950 = _5938;
    }
    if (_5950)
    {
        float margin = ambient_drift.y;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _5970 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _5981;
        if (!_5970)
        {
            uint _5978_dummy_parameter;
            int2 _5978 = int2(spvTextureSize(seasonalSurface, uint(0), _5978_dummy_parameter));
            _5981 = any(bool2(at.x >= _5978.x, at.y >= _5978.y));
        }
        else
        {
            _5981 = _5970;
        }
        if (_5981)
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
    bool _6026 = (floorBits & 176) == 16;
    bool _6036;
    if (_6026)
    {
        int param_4 = floorBits & 7;
        float2 param_5 = frac(at_1);
        _6036 = inCellPart(param_4, param_5);
    }
    else
    {
        _6036 = _6026;
    }
    return _6036;
}

float2 windowSource(float3 glass, int room, int row)
{
    float2 power = 0.0f.xx;
    float2 _5532;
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
        bool _5480 = _distance >= 7.0f;
        bool _5494;
        if (!_5480)
        {
            int2 param_4 = cell;
            int param_5 = row;
            float2 param_6 = frac(at);
            _5494 = effectiveRoomAt(param_4, param_5, param_6) != room;
        }
        else
        {
            _5494 = _5480;
        }
        if (_5494)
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
            _5532 = float2(0.0f, hit);
        }
        else
        {
            _5532 = float2(hit, 0.0f);
        }
        power += _5532;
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
    uint _5818_dummy_parameter;
    float2 invSize = 1.0f.xx / float2(int2(spvTextureSize(heightMap, uint(0), _5818_dummy_parameter)));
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
    float2 _6155;
    float2 _6161;
    int room;
    float2 _6228;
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
            bool _6103 = edges == 0;
            bool _6109;
            if (_6103)
            {
                _6109 = (code & 1) == 0;
            }
            else
            {
                _6109 = _6103;
            }
            if (_6109)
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
                        _6155 = float2(-1.0f, 1.0f);
                    }
                    else
                    {
                        if (part == 2)
                        {
                            _6161 = float2(1.0f, -1.0f);
                        }
                        else
                        {
                            bool2 _6167 = (part == 3).xx;
                            _6161 = float2(_6167.x ? 1.0f.xx.x : (-1.0f).xx.x, _6167.y ? 1.0f.xx.y : (-1.0f).xx.y);
                        }
                        _6155 = _6161;
                    }
                    normal = _6155 * 0.707107007503509521484375f;
                    room = code >> 1;
                }
                else
                {
                    if ((edges & ((axis == 0) ? 64 : 128)) == 0)
                    {
                        continue;
                    }
                    bool2 _6188 = (axis == 0).xx;
                    float2 stepDir = float2(_6188.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _6188.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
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
                        _6228 = stepDir;
                    }
                    else
                    {
                        _6228 = -stepDir;
                    }
                    normal = _6228;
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
                bool _6379 = weight <= best.x;
                bool _6385;
                if (_6379)
                {
                    _6385 = mirror <= reflection;
                }
                else
                {
                    _6385 = _6379;
                }
                if (_6385)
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
    bool _1138 = u.x < 0.2199999988079071044921875f;
    bool _1145;
    if (_1138)
    {
        _1145 = (here & 64) != 0;
    }
    else
    {
        _1145 = _1138;
    }
    if (_1145)
    {
        return true;
    }
    bool _1152 = u.y < 0.2199999988079071044921875f;
    bool _1159;
    if (_1152)
    {
        _1159 = (here & 128) != 0;
    }
    else
    {
        _1159 = _1152;
    }
    if (_1159)
    {
        return true;
    }
    bool _1166 = u.x > 0.7799999713897705078125f;
    bool _1185;
    if (_1166)
    {
        int2 param_6 = at + int2(1, 0);
        int param_7 = 4;
        int param_8 = row;
        int2 param_9 = size;
        int param_10 = bandH;
        int param_11 = stories;
        _1185 = (maskCatFast(param_6, param_7, param_8, param_9, param_10, param_11) & 64) != 0;
    }
    else
    {
        _1185 = _1166;
    }
    if (_1185)
    {
        return true;
    }
    bool _1191 = u.y > 0.7799999713897705078125f;
    bool _1210;
    if (_1191)
    {
        int2 param_12 = at + int2(0, 1);
        int param_13 = 4;
        int param_14 = row;
        int2 param_15 = size;
        int param_16 = bandH;
        int param_17 = stories;
        _1210 = (maskCatFast(param_12, param_13, param_14, param_15, param_16, param_17) & 128) != 0;
    }
    else
    {
        _1210 = _1191;
    }
    if (_1210)
    {
        return true;
    }
    bool _1220 = abs(u.x - u.y) >= 0.2199999988079071044921875f;
    bool _1231;
    if (_1220)
    {
        _1231 = abs((u.x + u.y) - 1.0f) >= 0.2199999988079071044921875f;
    }
    else
    {
        _1231 = _1220;
    }
    if (_1231)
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
    uint _5659_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _5659_dummy_parameter));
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
    bool _5711 = room == 0;
    bool _5726;
    if (!_5711)
    {
        int2 param_14 = int2(floor(outer));
        int param_15 = row;
        float2 param_16 = frac(outer);
        _5726 = effectiveRoomAt(param_14, param_15, param_16) != 0;
    }
    else
    {
        _5726 = _5711;
    }
    if (_5726)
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
    float2 _1773;
    if (orientation == 1)
    {
        _1773 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1787;
        if (orientation == 2)
        {
            _1787 = size - _point.xy;
        }
        else
        {
            float2 _1797;
            if (orientation == 3)
            {
                _1797 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1797 = _point.xy;
            }
            _1787 = _1797;
        }
        _1773 = _1787;
    }
    float2 source = _1773;
    bool _1817 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1825;
    if (!_1817)
    {
        _1825 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1825 = _1817;
    }
    if (_1825)
    {
        return 1.0f;
    }
    uint _1833_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1833_dummy_parameter));
    bool _1840 = mapSize.y >= (mapSize.x * 2);
    bool _1846;
    if (_1840)
    {
        _1846 = mapSize.x > 1;
    }
    else
    {
        _1846 = _1840;
    }
    bool hasBand1 = _1846;
    int2 _1849;
    if (hasBand1)
    {
        _1849 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1849 = mapSize;
    }
    int2 baseSize = _1849;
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
        bool _8875 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _8886;
        if (!_8875)
        {
            _8886 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _8886 = _8875;
        }
        if (_8886)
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
        bool _8912 = qML.w < 0.25f;
        bool _8923;
        if (_8912)
        {
            _8923 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _8923 = _8912;
        }
        bool _8929;
        if (_8923)
        {
            _8929 = qMR.w < 0.25f;
        }
        else
        {
            _8929 = _8923;
        }
        bool _8939;
        if (_8929)
        {
            _8939 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _8939 = _8929;
        }
        bool _8945;
        if (_8939)
        {
            _8945 = qT.w < 0.25f;
        }
        else
        {
            _8945 = _8939;
        }
        bool _8956;
        if (_8945)
        {
            _8956 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _8956 = _8945;
        }
        bool _8962;
        if (_8956)
        {
            _8962 = qL.w < 0.25f;
        }
        else
        {
            _8962 = _8956;
        }
        bool _8972;
        if (_8962)
        {
            _8972 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _8972 = _8962;
        }
        bool _8978;
        if (_8972)
        {
            _8978 = qR.w < 0.25f;
        }
        else
        {
            _8978 = _8972;
        }
        bool _8988;
        if (_8978)
        {
            _8988 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _8988 = _8978;
        }
        bool _8999;
        if (_8988)
        {
            _8999 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _8999 = _8988;
        }
        if (_8999)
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
                bool _9038 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _9044;
                if (_9038)
                {
                    _9044 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _9044 = _9038;
                }
                bool _9052;
                if (_9044)
                {
                    _9052 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _9052 = _9044;
                }
                if (_9052)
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
            bool _9193 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _9201;
            if (!_9193)
            {
                _9201 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _9201 = _9193;
            }
            bool _9208;
            if (!_9201)
            {
                _9208 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _9208 = _9201;
            }
            bool _9216;
            if (!_9208)
            {
                _9216 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _9216 = _9208;
            }
            bool _9223;
            if (!_9216)
            {
                _9223 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _9223 = _9216;
            }
            bool _9231;
            if (!_9223)
            {
                _9231 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _9231 = _9223;
            }
            bool _9238;
            if (!_9231)
            {
                _9238 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _9238 = _9231;
            }
            bool _9246;
            if (!_9238)
            {
                _9246 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _9246 = _9238;
            }
            bool _9253;
            if (!_9246)
            {
                _9253 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _9253 = _9246;
            }
            bool _9261;
            if (!_9253)
            {
                _9261 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _9261 = _9253;
            }
            if (_9261)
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
            bool _9287 = qML_1.w < 0.25f;
            bool _9298;
            if (_9287)
            {
                _9298 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _9298 = _9287;
            }
            bool _9304;
            if (_9298)
            {
                _9304 = qMR_1.w < 0.25f;
            }
            else
            {
                _9304 = _9298;
            }
            bool _9314;
            if (_9304)
            {
                _9314 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _9314 = _9304;
            }
            bool _9320;
            if (_9314)
            {
                _9320 = qT_1.w < 0.25f;
            }
            else
            {
                _9320 = _9314;
            }
            bool _9331;
            if (_9320)
            {
                _9331 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _9331 = _9320;
            }
            bool _9337;
            if (_9331)
            {
                _9337 = qL_1.w < 0.25f;
            }
            else
            {
                _9337 = _9331;
            }
            bool _9347;
            if (_9337)
            {
                _9347 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _9347 = _9337;
            }
            bool _9353;
            if (_9347)
            {
                _9353 = qR_1.w < 0.25f;
            }
            else
            {
                _9353 = _9347;
            }
            bool _9363;
            if (_9353)
            {
                _9363 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _9363 = _9353;
            }
            bool _9373;
            if (_9363)
            {
                _9373 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _9373 = _9363;
            }
            if (_9373)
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
                    bool _9409 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _9415;
                    if (_9409)
                    {
                        _9415 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _9415 = _9409;
                    }
                    if (_9415)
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

float dualViewHullAt(float3 q, int2 oSize, float2 lotSz, float2 jitter, float spreadPx)
{
    int2 param = oSize;
    int aoRows = voxelAoRows(param);
    int halfH = ((oSize.x / 2) + 128) + (256 * aoRows);
    float topMarginHalf = float(64 + (256 * aoRows));
    int2 sliceMax = int2(oSize.x - 1, halfH - 1);
    float3 param_1 = q;
    int2 param_2 = oSize;
    int param_3 = halfH;
    float param_4 = topMarginHalf;
    int2 param_5 = sliceMax;
    float2 param_6 = lotSz;
    float param_7 = spreadPx;
    return dualViewHullAtPrecomp(param_1, param_2, param_3, param_4, param_5, param_6, param_7);
}

void frag_main()
{
    float _13788;
    if (ambient_extent.w > 0.5f)
    {
        _13788 = ambient_extent.w;
    }
    else
    {
        _13788 = 1.0f;
    }
    float ambScale = _13788;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _13811 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _13822;
    if (!_13811)
    {
        _13822 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _13822 = _13811;
    }
    if (_13822)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    bool _13855 = centre.w > 0.25f;
    bool _13861;
    if (_13855)
    {
        _13861 = centre.w < 0.75f;
    }
    else
    {
        _13861 = _13855;
    }
    bool _13875;
    if (_13861)
    {
        _13875 = int((builtSurfaceMap.Load(int3(int2(pixel), 0)).w * 4.0f) + 0.5f) == 2;
    }
    else
    {
        _13875 = _13861;
    }
    bool builtMeshFace = _13875;
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    bool _13888 = ambient_drift.y <= 0.0f;
    bool _13896;
    if (_13888)
    {
        uint _13893_dummy_parameter;
        _13896 = int2(spvTextureSize(seasonalSurface, uint(0), _13893_dummy_parameter)).x > 1;
    }
    else
    {
        _13896 = _13888;
    }
    float4 _13897;
    if (_13896)
    {
        _13897 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _13897 = 0.0f.xxxx;
    }
    float4 lift = _13897;
    bool onSnow = lift.z > 0.5f;
    float _13913;
    if (builtMeshFace)
    {
        _13913 = groundMap.Load(int3(fullPx, 0)).x - (0.0030000000260770320892333984375f * ambient_view.w);
    }
    else
    {
        float _13927;
        if (onSnow)
        {
            _13927 = depthMap.Load(int3(fullPx, 0)).x;
        }
        else
        {
            int2 param_3 = fullPx;
            float param_4 = depthMap.Load(int3(fullPx, 0)).x;
            float param_5 = scale;
            int2 param_6 = limitPx;
            _13927 = closeSpritePinholesDepth(param_3, param_4, param_5, param_6);
        }
        _13913 = _13927;
    }
    float closedCentreDepth = _13913;
    if (closedCentreDepth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool isSprite = centre.w < 0.25f;
    float _13973;
    if (isSprite)
    {
        _13973 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _13973 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _13973;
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
    bool _14047 = leftP.w < 0.75f;
    bool _14055;
    if (_14047)
    {
        _14055 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _14055 = _14047;
    }
    bool _14066;
    if (_14055)
    {
        _14066 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _14066 = _14055;
    }
    bool lOk = _14066;
    bool _14070 = rightP.w < 0.75f;
    bool _14078;
    if (_14070)
    {
        _14078 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _14078 = _14070;
    }
    bool _14089;
    if (_14078)
    {
        _14089 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _14089 = _14078;
    }
    bool rOk = _14089;
    bool _14093 = upP.w < 0.75f;
    bool _14101;
    if (_14093)
    {
        _14101 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _14101 = _14093;
    }
    bool _14112;
    if (_14101)
    {
        _14112 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _14112 = _14101;
    }
    bool uOk = _14112;
    bool _14116 = downP.w < 0.75f;
    bool _14124;
    if (_14116)
    {
        _14124 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _14124 = _14116;
    }
    bool _14135;
    if (_14124)
    {
        _14135 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _14135 = _14124;
    }
    bool dOk = _14135;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _14171 = lOk && rOk;
    bool _14180;
    if (_14171)
    {
        _14180 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _14180 = _14171;
    }
    bool _14187;
    if (_14180)
    {
        _14187 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _14187 = _14180;
    }
    bool xSmooth = _14187;
    bool _14191 = uOk && dOk;
    bool _14200;
    if (_14191)
    {
        _14200 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _14200 = _14191;
    }
    bool _14207;
    if (_14200)
    {
        _14207 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _14207 = _14200;
    }
    bool ySmooth = _14207;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _14214;
    if (xSmooth)
    {
        _14214 = (right - left) * 0.5f;
    }
    else
    {
        float3 _14223;
        if (lOk)
        {
            _14223 = p - left;
        }
        else
        {
            float3 _14231;
            if (rOk)
            {
                _14231 = right - p;
            }
            else
            {
                _14231 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _14223 = _14231;
        }
        _14214 = _14223;
    }
    float3 dx = _14214;
    float3 _14248;
    if (ySmooth)
    {
        _14248 = (down - up) * 0.5f;
    }
    else
    {
        float3 _14257;
        if (uOk)
        {
            _14257 = p - up;
        }
        else
        {
            float3 _14265;
            if (dOk)
            {
                _14265 = down - p;
            }
            else
            {
                _14265 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _14257 = _14265;
        }
        _14248 = _14257;
    }
    float3 dy = _14248;
    float fineStep = max(1.0f, ambScale);
    bool _14287 = (!lOk) && (!rOk);
    bool _14294;
    if (_14287)
    {
        _14294 = _step > (fineStep + 0.5f);
    }
    else
    {
        _14294 = _14287;
    }
    if (_14294)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_11);
        float2 param_12 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_12);
        bool _14322 = lfP.w < 0.75f;
        bool _14330;
        if (_14322)
        {
            _14330 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _14330 = _14322;
        }
        bool _14341;
        if (_14330)
        {
            _14341 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _14341 = _14330;
        }
        bool lfOk = _14341;
        bool _14345 = rfP.w < 0.75f;
        bool _14353;
        if (_14345)
        {
            _14353 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _14353 = _14345;
        }
        bool _14364;
        if (_14353)
        {
            _14364 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _14364 = _14353;
        }
        bool rfOk = _14364;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _14374;
            if (lfOk && rfOk)
            {
                _14374 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _14385;
                if (lfOk)
                {
                    _14385 = p - lfP.xyz;
                }
                else
                {
                    _14385 = rfP.xyz - p;
                }
                _14374 = _14385;
            }
            dx = _14374;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _14406 = (!uOk) && (!dOk);
    bool _14413;
    if (_14406)
    {
        _14413 = _step > (fineStep + 0.5f);
    }
    else
    {
        _14413 = _14406;
    }
    if (_14413)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_13 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_13);
        float2 param_14 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_14);
        bool _14440 = ufP.w < 0.75f;
        bool _14448;
        if (_14440)
        {
            _14448 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _14448 = _14440;
        }
        bool _14459;
        if (_14448)
        {
            _14459 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _14459 = _14448;
        }
        bool ufOk = _14459;
        bool _14463 = dfP.w < 0.75f;
        bool _14471;
        if (_14463)
        {
            _14471 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _14471 = _14463;
        }
        bool _14482;
        if (_14471)
        {
            _14482 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _14482 = _14471;
        }
        bool dfOk = _14482;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _14493;
            if (ufOk && dfOk)
            {
                _14493 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _14504;
                if (ufOk)
                {
                    _14504 = p - ufP.xyz;
                }
                else
                {
                    _14504 = dfP.xyz - p;
                }
                _14493 = _14504;
            }
            dy = _14493;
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
        bool _14579;
        if (lOk)
        {
            _14579 = l2P.w < 0.25f;
        }
        else
        {
            _14579 = lOk;
        }
        bool _14590;
        if (_14579)
        {
            _14590 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _14590 = _14579;
        }
        bool _14601;
        if (_14590)
        {
            _14601 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _14601 = _14590;
        }
        bool _14618;
        if (_14601)
        {
            _14618 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _14618 = _14601;
        }
        bool l2Ok = _14618;
        bool _14626;
        if (rOk)
        {
            _14626 = r2P.w < 0.25f;
        }
        else
        {
            _14626 = rOk;
        }
        bool _14637;
        if (_14626)
        {
            _14637 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _14637 = _14626;
        }
        bool _14648;
        if (_14637)
        {
            _14648 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _14648 = _14637;
        }
        bool _14665;
        if (_14648)
        {
            _14665 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _14665 = _14648;
        }
        bool r2Ok = _14665;
        bool _14673;
        if (uOk)
        {
            _14673 = u2P.w < 0.25f;
        }
        else
        {
            _14673 = uOk;
        }
        bool _14684;
        if (_14673)
        {
            _14684 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _14684 = _14673;
        }
        bool _14695;
        if (_14684)
        {
            _14695 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _14695 = _14684;
        }
        bool _14712;
        if (_14695)
        {
            _14712 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _14712 = _14695;
        }
        bool u2Ok = _14712;
        bool _14720;
        if (dOk)
        {
            _14720 = d2P.w < 0.25f;
        }
        else
        {
            _14720 = dOk;
        }
        bool _14731;
        if (_14720)
        {
            _14731 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _14731 = _14720;
        }
        bool _14742;
        if (_14731)
        {
            _14742 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _14742 = _14731;
        }
        bool _14759;
        if (_14742)
        {
            _14759 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _14759 = _14742;
        }
        bool d2Ok = _14759;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _14782;
                if (l2Ok)
                {
                    _14782 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _14782 = 10000.0f;
                }
                float errL = _14782;
                float _14802;
                if (r2Ok)
                {
                    _14802 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _14802 = 10000.0f;
                }
                float errR = _14802;
                float3 _14822;
                if (errR < errL)
                {
                    float3 _14826;
                    if (r2Ok)
                    {
                        _14826 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _14826 = right - p;
                    }
                    _14822 = _14826;
                }
                else
                {
                    float3 _14840;
                    if (l2Ok)
                    {
                        _14840 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _14840 = p - left;
                    }
                    _14822 = _14840;
                }
                dx = _14822;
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
                float _14875;
                if (u2Ok)
                {
                    _14875 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _14875 = 10000.0f;
                }
                float errU = _14875;
                float _14894;
                if (d2Ok)
                {
                    _14894 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _14894 = 10000.0f;
                }
                float errD = _14894;
                float3 _14914;
                if (errD < errU)
                {
                    float3 _14918;
                    if (d2Ok)
                    {
                        _14918 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _14918 = down - p;
                    }
                    _14914 = _14918;
                }
                else
                {
                    float3 _14932;
                    if (u2Ok)
                    {
                        _14932 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _14932 = p - up;
                    }
                    _14914 = _14932;
                }
                dy = _14914;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _14957;
        if (lOk)
        {
            _14957 = xSmooth || (!rOk);
        }
        else
        {
            _14957 = lOk;
        }
        bool _14967;
        if (_14957)
        {
            _14967 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _14967 = _14957;
        }
        if (_14967)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _14983;
        if (rOk)
        {
            _14983 = xSmooth || (!lOk);
        }
        else
        {
            _14983 = rOk;
        }
        bool _14993;
        if (_14983)
        {
            _14993 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _14993 = _14983;
        }
        if (_14993)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _15009;
        if (uOk)
        {
            _15009 = ySmooth || (!dOk);
        }
        else
        {
            _15009 = uOk;
        }
        bool _15019;
        if (_15009)
        {
            _15019 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _15019 = _15009;
        }
        if (_15019)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _15035;
        if (dOk)
        {
            _15035 = ySmooth || (!uOk);
        }
        else
        {
            _15035 = dOk;
        }
        bool _15045;
        if (_15035)
        {
            _15045 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _15045 = _15035;
        }
        if (_15045)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _15056 = xSmooth && l2Ok;
        bool _15067;
        if (_15056)
        {
            _15067 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _15067 = _15056;
        }
        if (_15067)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _15079 = xSmooth && r2Ok;
        bool _15089;
        if (_15079)
        {
            _15089 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _15089 = _15079;
        }
        if (_15089)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _15101 = ySmooth && u2Ok;
        bool _15111;
        if (_15101)
        {
            _15111 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _15111 = _15101;
        }
        if (_15111)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _15123 = ySmooth && d2Ok;
        bool _15133;
        if (_15123)
        {
            _15133 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _15133 = _15123;
        }
        if (_15133)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _15157;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _15157 = rawCross / rawLen.xxx;
    }
    else
    {
        _15157 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _15157;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _15197;
    if (centre.w > 0.25f)
    {
        _15197 = n;
    }
    else
    {
        _15197 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _15197;
    uint _15210_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _15210_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _15217;
    if (hasVoxels)
    {
        int2 param_19 = vSize;
        _15217 = voxelAoRows(param_19);
    }
    else
    {
        _15217 = 1;
    }
    int vAoRows = _15217;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _15244 = hasVoxels && (vAoSize > 0);
    bool _15253;
    if (_15244)
    {
        _15253 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _15253 = _15244;
    }
    bool hasColBounds = _15253;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _15274 = centre.w < 0.25f;
    bool _15283;
    if (_15274)
    {
        uint _15280_dummy_parameter;
        _15283 = int2(spvTextureSize(simMaskMap, uint(0), _15280_dummy_parameter)).x > 1;
    }
    else
    {
        _15283 = _15274;
    }
    float _15284;
    if (_15283)
    {
        _15284 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _15284 = 0.0f;
    }
    float simMaskVal = _15284;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float radius = ambient_params.x;
    float thickness = ambient_params.w;
    float visibility = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = ambient_sunLot.w > 0.0f;
    bool _15316 = !worldSpaceAO;
    bool _15322;
    if (_15316)
    {
        _15322 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15322 = _15316;
    }
    bool runScreenGTAO = _15322 && (onAvatarMask < 0.5f);
    if (runScreenGTAO)
    {
        visibility = 0.0f;
        float3 bentAccum = 0.0f.xxx;
        float3 _15334;
        if (centre.w < 0.25f)
        {
            _15334 = pSmooth + (normal * 0.949999988079071044921875f);
        }
        else
        {
            _15334 = p;
        }
        float3 pAO = _15334;
        float _15348;
        if (centre.w > 0.25f)
        {
            _15348 = radius * 1.85000002384185791015625f;
        }
        else
        {
            _15348 = radius;
        }
        float aoDistLimit = _15348;
        float2 _15428;
        for (int slice = 0; slice < 4; slice++)
        {
            float phi = ((float(slice) + 0.5f) * 3.1415927410125732421875f) / 4.0f;
            float2 direction = float2(cos(phi), sin(phi));
            float3 axis = float3(direction.y, -direction.x, 0.0f);
            float3 projected = normal - (axis * dot(normal, axis));
            float projectedLength = max(length(projected), 9.9999997473787516355514526367188e-05f);
            float cosN = clamp(projected.z / projectedLength, -1.0f, 1.0f);
            float n_1 = sign(dot(projected.xy, direction)) * acos(cosN);
            float sliceRadialShift = (float(slice) + 0.5f) / 4.0f;
            float2 horizons = 0.0f.xx;
            for (int side = 0; side < 2; side++)
            {
                if (side == 0)
                {
                    _15428 = direction;
                }
                else
                {
                    _15428 = -direction;
                }
                float2 sideDirection = _15428;
                float best = -1.0f;
                for (int i = 0; i < 4; i++)
                {
                    float t = (float(i) + sliceRadialShift) / 4.0f;
                    float2 offset = (sideDirection * (((radius * t) * t) + 1.5f)) * scale;
                    float2 samplePixel = pixel + offset;
                    bool _15468 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _15477;
                    if (!_15468)
                    {
                        _15477 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _15477 = _15468;
                    }
                    bool _15486;
                    if (!_15477)
                    {
                        _15486 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _15486 = _15477;
                    }
                    if (_15486)
                    {
                        break;
                    }
                    float2 param_20 = samplePixel;
                    float4 samplePos = positionAt(param_20);
                    bool _15496 = samplePos.w > 0.75f;
                    bool _15509;
                    if (!_15496)
                    {
                        bool _15502 = centre.w < 0.25f;
                        bool _15508;
                        if (_15502)
                        {
                            _15508 = samplePos.w > 0.25f;
                        }
                        else
                        {
                            _15508 = _15502;
                        }
                        _15509 = _15508;
                    }
                    else
                    {
                        _15509 = _15496;
                    }
                    if (_15509)
                    {
                        continue;
                    }
                    float3 delta = samplePos.xyz - pAO;
                    float _distance = length(delta);
                    float distW = smoothstep(1.0f, 0.0f, _distance / max(aoDistLimit, 1.0f));
                    float falloff = (distW * distW) * clamp((thickness - delta.z) / (0.5f * thickness), 0.0f, 1.0f);
                    float cosine = lerp(-1.0f, delta.z / max(_distance, 9.9999997473787516355514526367188e-05f), falloff);
                    best = max(best, cosine);
                }
                if (side == 0)
                {
                    horizons.x = acos(clamp(best, -1.0f, 1.0f));
                }
                else
                {
                    horizons.y = -acos(clamp(best, -1.0f, 1.0f));
                }
            }
            float h1 = n_1 + min(horizons.x - n_1, 1.57079637050628662109375f);
            float h0 = n_1 + max(horizons.y - n_1, -1.57079637050628662109375f);
            float sinN = sin(n_1);
            float sliceVis = (projectedLength * 0.25f) * ((((-cos((2.0f * h0) - n_1)) + cosN) + ((2.0f * h0) * sinN)) + (((-cos((2.0f * h1) - n_1)) + cosN) + ((2.0f * h1) * sinN)));
            visibility += sliceVis;
            float bentAng = 0.5f * (h0 + h1);
            float3 sliceBent = float3(direction * sin(bentAng), cos(bentAng));
            bentAccum += (sliceBent * max(sliceVis, 0.0199999995529651641845703125f));
        }
        visibility = clamp(visibility / 4.0f, 0.0f, 1.0f);
        float bentLen = length(bentAccum);
        if (bentLen > 9.9999997473787516355514526367188e-05f)
        {
            bentNormal = normalize(lerp(normal, bentAccum / bentLen.xxx, clamp(ambient_params.y, 0.0f, 1.0f).xxx));
        }
    }
    float mbA = 0.116488002240657806396484375f;
    float mbB = -0.4132219851016998291015625f;
    float mbC = 1.29644405841827392578125f;
    float multiBounceVis = pow(clamp(visibility * ((visibility * ((mbA * visibility) + mbB)) + mbC), 0.0f, 1.0f), 1.2999999523162841796875f);
    float occlusion = clamp(lerp(1.0f, multiBounceVis, ambient_params.y), 0.20000000298023223876953125f, 1.0f);
    float _15698;
    if (centre.w < 0.25f)
    {
        _15698 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _15698 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _15698;
    float2 param_21 = p.xy;
    float param_22 = key;
    bool param_23 = centre.w > 0.25f;
    float2 param_24 = ambient_frame.xy;
    float3 here = lotPoint(param_21, param_22, param_23, param_24);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _15740 = ambient_sunLot.w > 0.0f;
        bool _15748;
        if (_15740)
        {
            uint _15745_dummy_parameter;
            _15748 = int2(spvTextureSize(overheadMap, uint(0), _15745_dummy_parameter)).x > 1;
        }
        else
        {
            _15748 = _15740;
        }
        if (_15748)
        {
            float2 param_25 = pixel;
            float gAtHere = groundAt(param_25);
            float _15758;
            if (gAtHere > (-10000.0f))
            {
                float2 param_26 = p.xy;
                float param_27 = gAtHere / 27.7128124237060546875f;
                bool param_28 = true;
                float2 param_29 = ambient_frame.xy;
                _15758 = lotPoint(param_26, param_27, param_28, param_29).z;
            }
            else
            {
                float2 param_30 = here.xy;
                float param_31 = ambient_contact.w;
                _15758 = terrainBaseClamped(param_30, param_31);
            }
            float fallbackBaseZ = _15758;
            float2 param_32 = here.xy;
            float param_33 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_32, param_33);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_34 = pixel;
            bool _15800 = groundAt(param_34) < (-10000.0f);
            bool _15809;
            if (!_15800)
            {
                float2 param_35 = pixel + float2(0.0f, 4.0f);
                _15809 = groundAt(param_35) < (-10000.0f);
            }
            else
            {
                _15809 = _15800;
            }
            float _15810;
            if (_15809)
            {
                _15810 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_36 = pixel;
                float param_37 = p.z;
                _15810 = riseAt(param_36, param_37);
            }
            riseHere = _15810;
        }
    }
    float _15838;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _15838 = 1.0f;
    }
    else
    {
        float2 param_38 = pixel;
        float param_39 = here.z;
        float param_40 = scale;
        _15838 = spriteFlatness(param_38, param_39, param_40);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _15838;
    float4 param_41 = lift;
    float3 snowOffset = snowSurfaceOffset(param_41);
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
    int2 param_42 = hereCell;
    int param_43 = 0;
    float param_44 = here.z;
    float hereBase0 = floorAt(param_42, param_43, param_44);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _15903;
    if (candUpperRow < storiesCount)
    {
        int2 param_45 = hereCell;
        int param_46 = candUpperRow;
        float param_47 = -100.0f;
        _15903 = floorAt(param_45, param_46, param_47);
    }
    else
    {
        _15903 = -100.0f;
    }
    float floor2Z = _15903;
    float _15919;
    if (floor2Z > (-50.0f))
    {
        _15919 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _15919 = 0.0f;
    }
    float onLevel2Floor = _15919;
    float _15938;
    if (floor2Z > (-50.0f))
    {
        _15938 = floor2Z;
    }
    else
    {
        float _15946;
        if (candUpperRow < storiesCount)
        {
            _15946 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _15946 = -100.0f;
        }
        _15938 = _15946;
    }
    float seamZ = _15938;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    float4 built = builtSurfaceMap.Load(int3(int2(pixel), 0));
    int _15975;
    if ((centre.w < 0.25f) && (!onSnow))
    {
        _15975 = int((built.w * 4.0f) + 0.5f);
    }
    else
    {
        _15975 = 0;
    }
    int builtKind = _15975;
    bool _15987 = builtKind == 1;
    bool _15996;
    if (_15987)
    {
        int2 param_48 = hereCell;
        int param_49 = 1;
        int param_50 = 0;
        _15996 = maskCatAt(param_48, param_49, param_50) != 0;
    }
    else
    {
        _15996 = _15987;
    }
    bool _16005;
    if (_15996)
    {
        _16005 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _16005 = _15996;
    }
    float _16006;
    if (_16005)
    {
        _16006 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16006 = 0.0f;
    }
    float onRaisedFloor = _16006;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _16026 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _16032;
    if (_16026)
    {
        _16032 = centre.w < 0.25f;
    }
    else
    {
        _16032 = _16026;
    }
    bool _16035 = _16032 && (seamZ > (-50.0f));
    bool _16043;
    if (_16035)
    {
        _16043 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _16043 = _16035;
    }
    bool _16051;
    if (_16043)
    {
        _16051 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _16051 = _16043;
    }
    if (_16051)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_51 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_51);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_52 = belowP.xy;
            float param_53 = belowP.z / 27.7128124237060546875f;
            bool param_54 = false;
            float2 param_55 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_52, param_53, param_54, param_55);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_56 = here + float3(0.0f, 0.0f, testDz);
            float2 param_57 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_58 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_59 = 0.0f;
            float3 param_60;
            float2 param_61;
            float _16138 = matchArchWall(param_56, param_57, param_58, param_59, param_60, param_61);
            float3 tmpPos = param_60;
            float2 tmpN = param_61;
            float rimWall = _16138;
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
    uint _16158_dummy_parameter;
    bool _16165 = ((int2(spvTextureSize(simMaskMap, uint(0), _16158_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _16171;
    if (_16165)
    {
        _16171 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _16171 = _16165;
    }
    bool _16177;
    if (_16171)
    {
        _16177 = centre.w < 0.25f;
    }
    else
    {
        _16177 = _16171;
    }
    if (_16177)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _16194 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _16202;
        if (_16194)
        {
            _16202 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _16202 = _16194;
        }
        bool _16210;
        if (_16202)
        {
            _16210 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _16210 = _16202;
        }
        bool _16218;
        if (_16210)
        {
            _16218 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _16218 = _16210;
        }
        if (_16218)
        {
            uint _16224_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _16224_dummy_parameter)));
            bool _16228 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _16235;
            if (_16228)
            {
                _16235 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _16235 = _16228;
            }
            if (_16235)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _16252 = wSelf < 0.99989998340606689453125f;
                bool _16262;
                if (_16252)
                {
                    _16262 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _16262 = _16252;
                }
                if (_16262)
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
        float2 param_62 = p.xy;
        float param_63 = key;
        float2 param_64 = matchedWallN;
        matchedWallPos = builtWallPoint(param_62, param_63, param_64);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _16297 = builtKind == 0;
        bool _16306;
        if (!_16297)
        {
            _16306 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _16306 = _16297;
        }
        bool _16311 = (_16306 && worldSpaceAO) && (!onSnow);
        bool _16317;
        if (_16311)
        {
            _16317 = centre.w < 0.25f;
        }
        else
        {
            _16317 = _16311;
        }
        if (((_16317 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _16334;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _16334 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _16334 = 0.0f;
            }
            float upCheck = _16334;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _16399;
                if (slabRim > 0.5f)
                {
                    _16399 = 0.0f;
                }
                else
                {
                    _16399 = nSurf.x;
                }
                float3 param_65 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_66 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_67 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_68 = _16399;
                float3 param_69;
                float2 param_70;
                float _16412 = matchArchWall(param_65, param_66, param_67, param_68, param_69, param_70);
                matchedWallPos = param_69;
                matchedWallN = param_70;
                archWallMatch = _16412;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _16436;
                    if (slabRim > 0.5f)
                    {
                        _16436 = 0.0f;
                    }
                    else
                    {
                        _16436 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _16436;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_71 = here;
                        int2 param_72 = vSize;
                        int param_73 = vHalfH;
                        float param_74 = vTopMarginHalf;
                        int2 param_75 = vSliceMax;
                        float2 param_76 = lotSz;
                        float param_77 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_71, param_72, param_73, param_74, param_75, param_76, param_77);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _16484 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _16490;
    if (_16484)
    {
        _16490 = centre.w < 0.25f;
    }
    else
    {
        _16490 = _16484;
    }
    bool _16493 = _16490 && (onLevel2Floor < 0.25f);
    bool _16499;
    if (_16493)
    {
        _16499 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16499 = _16493;
    }
    bool _16503 = _16499 && (riseHere > 108.0f);
    bool _16510;
    if (_16503)
    {
        float3 param_78 = here;
        _16510 = indoors(param_78) < 0.20000000298023223876953125f;
    }
    else
    {
        _16510 = _16503;
    }
    float _16511;
    if (_16510)
    {
        _16511 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _16511 = 0.0f;
    }
    float highRoof = _16511;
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
    bool _16555 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _16572;
    if (_16555)
    {
        bool _16560 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _16571;
        if (!_16560)
        {
            bool _16570;
            if (onSnow)
            {
                _16570 = ambient_contact.y > 0.0f;
            }
            else
            {
                _16570 = onSnow;
            }
            _16571 = _16570;
        }
        else
        {
            _16571 = _16560;
        }
        _16572 = _16571;
    }
    else
    {
        _16572 = _16555;
    }
    if (_16572)
    {
        float3 param_79 = here;
        wallFloor = floorWallAO(param_79);
        bool _16579 = !onSnow;
        bool _16585;
        if (_16579)
        {
            _16585 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _16585 = _16579;
        }
        if (_16585)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float simContact = 0.0f;
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _16613 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _16633;
        if (_16613)
        {
            bool _16618 = ambient_contact.y > 0.0f;
            bool _16632;
            if (!_16618)
            {
                bool _16625 = (!onSnow) && hasVoxels;
                bool _16631;
                if (_16625)
                {
                    _16631 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _16631 = _16625;
                }
                _16632 = _16631;
            }
            else
            {
                _16632 = _16618;
            }
            _16633 = _16632;
        }
        else
        {
            _16633 = _16613;
        }
        if (_16633)
        {
            float3 param_80 = here - snowOffset;
            simContact = simFootAO(param_80);
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_81 = here;
                float param_82 = simContact;
                int param_83 = levelRow;
                int2 param_84 = vSize;
                float param_85;
                float _16660 = voxelGroundAO(param_81, param_82, param_83, param_84, param_85);
                voxelContact = param_85;
                float voxelHemi = _16660;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_86 = here;
                    float param_87 = scale;
                    float param_88;
                    float _16698 = offLotGroundAO(param_86, param_87, param_88);
                    offContact = param_88;
                    float offHemi = _16698;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _16711 = !onSnow;
                bool _16717;
                if (_16711)
                {
                    _16717 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _16717 = _16711;
                }
                if (_16717)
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
                    uint _16766_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _16766_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best_1 = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _16879;
                    float _16887;
                    float _16895;
                    int2 _16914;
                    int2 _16920;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _16814 = (qb.x + 1) < 0;
                            bool _16822;
                            if (!_16814)
                            {
                                _16822 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _16822 = _16814;
                            }
                            bool _16831;
                            if (!_16822)
                            {
                                _16831 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _16831 = _16822;
                            }
                            bool _16840;
                            if (!_16831)
                            {
                                _16840 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _16840 = _16831;
                            }
                            if (_16840)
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
                                    _16879 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _16887 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _16895 = g.z;
                                        }
                                        else
                                        {
                                            _16895 = g.w;
                                        }
                                        _16887 = _16895;
                                    }
                                    _16879 = _16887;
                                }
                                float stored = _16879;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _16914 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _16920 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _16926 = (k == 2).xx;
                                        _16920 = int2(_16926.x ? int2(1, 0).x : int2(0, 0).x, _16926.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _16914 = _16920;
                                }
                                int2 qo = _16914;
                                int2 texel = qb + qo;
                                bool _16936 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _16944;
                                if (!_16936)
                                {
                                    _16944 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _16944 = _16936;
                                }
                                if (_16944)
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
                                best_1 = max(best_1, w);
                                sum += w;
                            }
                        }
                    }
                    float feet = max(clamp((0.819999992847442626953125f * best_1) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simContact);
                    uint _17002_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _17002_dummy_parameter)));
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
        bool _17044 = onGround > 0.0f;
        bool _17050;
        if (_17044)
        {
            _17050 = ambient_contact.y > 0.0f;
        }
        else
        {
            _17050 = _17044;
        }
        if (_17050)
        {
            float contactRadius = ambient_contact.x;
            float2 footHere = p.xy + float2(0.0f, riseHere);
            float covered = 0.0f;
            for (int d = 0; d < 8; d++)
            {
                float phi_1 = (((float(d) + 0.5f) * 2.0f) * 3.1415927410125732421875f) / 8.0f;
                float2 direction_1 = float2(cos(phi_1), sin(phi_1));
                float dirShift = 0.20000000298023223876953125f + (0.25f * float(d & 1));
                float best_2 = 0.0f;
                for (int i_1 = 1; i_1 <= 3; i_1++)
                {
                    float t_1 = (float(i_1) - dirShift) / 3.0f;
                    float2 samplePixel_1 = pixel + (((direction_1 * contactRadius) * t_1) * scale);
                    bool _17117 = any(bool2(samplePixel_1.x < 0.0f.xx.x, samplePixel_1.y < 0.0f.xx.y));
                    bool _17126;
                    if (!_17117)
                    {
                        _17126 = samplePixel_1.x >= ambient_extent.x;
                    }
                    else
                    {
                        _17126 = _17117;
                    }
                    bool _17135;
                    if (!_17126)
                    {
                        _17135 = samplePixel_1.y >= ambient_extent.y;
                    }
                    else
                    {
                        _17135 = _17126;
                    }
                    if (_17135)
                    {
                        break;
                    }
                    float2 param_89 = samplePixel_1;
                    float4 q = positionAt(param_89);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_90 = samplePixel_1;
                    float param_91 = q.z;
                    float rise = riseAt(param_90, param_91);
                    float height = (rise - riseHere) / 0.866025388240814208984375f;
                    float along = length(((q.xy + float2(0.0f, rise)) - footHere) * float2(1.0f, 2.0f));
                    if ((height < 1.0f) || (along > contactRadius))
                    {
                        continue;
                    }
                    float near_1 = 1.0f - (along / contactRadius);
                    best_2 = max(best_2, (height / ((height + (0.5f * along)) + 2.0f)) * near_1);
                }
                covered += best_2;
            }
            contact = 1.0f - ((ambient_contact.y * onGround) * clamp((covered / 8.0f) * 4.0f, 0.0f, 1.0f));
        }
    }
    float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
    float nRight = nSurf.x;
    float3 nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
    float2 _17241;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _17241 = normalize(nLot.xy);
    }
    else
    {
        _17241 = 0.0f.xx;
    }
    float2 horizN = _17241;
    float gableWall = 0.0f;
    bool _17258 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _17264;
    if (_17258)
    {
        _17264 = centre.w < 0.25f;
    }
    else
    {
        _17264 = _17258;
    }
    bool _17273 = ((_17264 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _17279;
    if (_17273)
    {
        _17279 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17279 = _17273;
    }
    bool _17283 = _17279 && (riseHere > 102.0f);
    bool _17290;
    if (_17283)
    {
        float3 param_92 = here;
        _17290 = indoors(param_92) < 0.20000000298023223876953125f;
    }
    else
    {
        _17290 = _17283;
    }
    if (_17290)
    {
        float upAbs = abs(nUp);
        bool _17297 = upAbs < 0.319999992847442626953125f;
        bool _17304;
        if (_17297)
        {
            _17304 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _17304 = _17297;
        }
        if (_17304)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_93 = here;
                int2 param_94 = vSize;
                int param_95 = vHalfH;
                float param_96 = vTopMarginHalf;
                int2 param_97 = vSliceMax;
                float2 param_98 = lotSz;
                float param_99 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_93, param_94, param_95, param_96, param_97, param_98, param_99);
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
        float3 param_100 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_100);
    }
    float2 param_101 = hereSurf.xy;
    float param_102 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_101, param_102);
    float vertSkyLift = 1.0f;
    bool _17494 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _17500;
    if (_17494)
    {
        _17500 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17500 = _17494;
    }
    if (_17500)
    {
        float3 _17510;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_103 = p.xy;
            float param_104 = pSmooth.z / 27.7128124237060546875f;
            bool param_105 = false;
            float2 param_106 = ambient_frame.xy;
            _17510 = lotPoint(param_103, param_104, param_105, param_106);
        }
        else
        {
            _17510 = hereSurf;
        }
        float3 hereWall = _17510;
        float2 param_107 = hereWall.xy;
        float param_108 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_107, param_108);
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
        float _17610;
        if (worldSpaceAO)
        {
            float3 param_109 = hereWall;
            float2 param_110 = horizN;
            _17610 = wallCornerAO(param_109, param_110);
        }
        else
        {
            _17610 = 0.0f;
        }
        float cornerOcc = _17610;
        if (worldSpaceAO && (builtKind == 2))
        {
            float3 param_111 = here;
            float2 param_112 = horizN;
            float param_113 = hereWall.z - wallRelZ;
            cornerOcc = max(cornerOcc, foundationFenceAO(param_111, param_112, param_113));
        }
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _17656;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_114 = hereWall;
            float2 param_115 = horizN;
            float param_116 = wallFloorZ;
            int2 param_117 = vSize;
            int param_118 = vHalfH;
            float param_119 = vTopMarginHalf;
            int2 param_120 = vSliceMax;
            float2 param_121 = lotSz;
            _17656 = voxelWallAO(param_114, param_115, param_116, param_117, param_118, param_119, param_120, param_121) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _17656 = 0.0f;
        }
        float staticWallOcc = _17656;
        float _17684;
        if (worldSpaceAO)
        {
            float3 param_122 = hereWall;
            float2 param_123 = horizN;
            _17684 = simWallProximityAO(param_122, param_123) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _17684 = 0.0f;
        }
        float simWallOcc = _17684;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _17752 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _17758;
    if (_17752)
    {
        _17758 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17758 = _17752;
    }
    if (_17758)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _17769_dummy_parameter;
        float _17772;
        if (int2(spvTextureSize(objectAoMap, uint(0), _17769_dummy_parameter)).x > 1)
        {
            _17772 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _17772 = 0.0f;
        }
        float creviceOcc = _17772;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_124 = fineScene;
        float param_125 = pSmooth.z / 27.7128124237060546875f;
        bool param_126 = false;
        float2 param_127 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_124, param_125, param_126, param_127);
        float2 param_128 = hereObj.xy;
        float param_129 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_128, param_129);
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
            bool _17872;
            if (hasVoxels)
            {
                _17872 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _17872 = hasVoxels;
            }
            bool _17880;
            if (_17872)
            {
                _17880 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _17880 = _17872;
            }
            if (_17880)
            {
                float2 param_130 = hereObj.xy;
                int param_131 = spriteRow;
                int2 param_132 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_130, param_131, param_132);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_133 = hereObj;
        int param_134 = spriteRow;
        float param_135 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_133, param_134, param_135) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _17955 = ambient_sunLot.w > 0.0f;
    bool _17961;
    if (_17955)
    {
        _17961 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17961 = _17955;
    }
    bool _17970;
    if (_17961)
    {
        uint _17967_dummy_parameter;
        _17970 = int2(spvTextureSize(sunShadowMap, uint(0), _17967_dummy_parameter)).x > 1;
    }
    else
    {
        _17970 = _17961;
    }
    if (_17970)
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
    float3 spriteLampNormal = normalize(lerp(nSurf, float3(0.0f, 0.0f, 1.0f), max(lerp(0.36000001430511474609375f, 0.85000002384185791015625f, onDynamicSim), 0.7799999713897705078125f * isObjectSprite).xxx));
    float3 _18066;
    if (centre.w > 0.25f)
    {
        _18066 = nSurf;
    }
    else
    {
        _18066 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _18066;
    bool _18079 = lampCount > 0;
    bool _18085;
    if (_18079)
    {
        _18085 = centre.w > 0.25f;
    }
    else
    {
        _18085 = _18079;
    }
    if ((_18085 && (!builtMeshFace)) && (onGround > 0.5f))
    {
        float2 param_136 = pixel;
        float3 param_137 = lampNormal;
        lampNormal = groundLampNormal(param_136, param_137);
    }
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _18109 = lampCount > 0;
    bool _18122;
    if (_18109)
    {
        bool _18114 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _18121;
        if (!_18114)
        {
            _18121 = ambient_extent.z > 5.5f;
        }
        else
        {
            _18121 = _18114;
        }
        _18122 = _18121;
    }
    else
    {
        _18122 = _18109;
    }
    if (_18122)
    {
        float _18216;
        float _18272;
        float _18313;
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
            float _distance_1 = length(toLamp);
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
                _18216 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _18216 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _18216;
            if (_distance_1 >= lampReach)
            {
                continue;
            }
            float3 direction_2 = toLamp / max(_distance_1, 9.9999997473787516355514526367188e-05f).xxx;
            float normD = clamp(_distance_1 / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
            float win = clamp(1.0f - (normD * normD), 0.0f, 1.0f);
            float falloff_1 = (1.12000000476837158203125f * (win * win)) / (1.0f + ((11.0f * normD) * normD));
            float nearBulb = 1.0f - smoothstep(14.0f, 34.0f, _distance_1);
            if (isFire)
            {
                _18272 = clamp((dot(lampNormal, direction_2) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _18272 = clamp((dot(lampNormal, direction_2) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _18272;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff_1) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _18308 = ambient_extent.z < 0.5f;
            bool _18324;
            if (_18308)
            {
                if (isFire)
                {
                    _18313 = fireGainEst;
                }
                else
                {
                    _18313 = ambient_lamp.z;
                }
                _18324 = (rawContrib * _18313) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _18324 = _18308;
            }
            if (_18324)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_138 = lamp.xy;
                float param_139 = lamp.z;
                bool param_140 = false;
                float2 param_141 = ambient_frame.xy;
                lampLot = lotPoint(param_138, param_139, param_140, param_141);
                float3 param_142 = lampLot;
                bool _18348 = indoors(param_142) > 0.25f;
                bool _18368;
                if (_18348)
                {
                    bool _18352 = roofCalm > 0.20000000298023223876953125f;
                    bool _18367;
                    if (!_18352)
                    {
                        bool _18357 = inside < 0.25f;
                        bool _18366;
                        if (_18357)
                        {
                            _18366 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _18366 = _18357;
                        }
                        _18367 = _18366;
                    }
                    else
                    {
                        _18367 = _18352;
                    }
                    _18368 = _18367;
                }
                else
                {
                    _18368 = _18348;
                }
                if (_18368)
                {
                    continue;
                }
                float3 param_143 = hereSurf;
                float3 param_144 = lampLot;
                float param_145 = onFlatFloor;
                sameSide = lampFloorVis(param_143, param_144, param_145);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_146 = hereSurf;
                float3 param_147 = lampLot;
                float param_148 = onFlatFloor;
                float2 param_149 = horizN;
                sameSide *= lampWallVis(param_146, param_147, param_148, param_149);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
            }
            bool3 _18403 = isFire.xxx;
            roomGlow += (float3(_18403.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _18403.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _18403.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((strength * win) * win) * sameSide) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, rawContrib * sameSide)));
            float contrib = rawContrib * sameSide;
            if (contrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            falloff_1 *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff_1) * sameSide, 0.0f, 1.0f));
            float open = 1.0f;
            if (sides)
            {
                float3 param_150 = hereSurf;
                float3 param_151 = snowOffset;
                float3 param_152 = lampLot;
                float param_153 = onFlatFloor;
                float param_154 = isVertical;
                float param_155 = nUp;
                float2 param_156 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
                bool param_157 = isFire;
                float param_158 = onDynamicSim;
                open = lampMarch(param_150, param_151, param_152, param_153, param_154, param_155, param_156, param_157, param_158);
            }
            else
            {
                for (int i_2 = 1; i_2 < 16; i_2++)
                {
                    float t_2 = ((float(i_2) - 0.5f) / 16.0f) * _distance_1;
                    bool _18493;
                    if (isFire)
                    {
                        _18493 = (_distance_1 - t_2) < 22.0f;
                    }
                    else
                    {
                        _18493 = isFire;
                    }
                    if (_18493)
                    {
                        continue;
                    }
                    float3 q_1 = pLamp + (direction_2 * t_2);
                    float2 samplePixel_2 = ambient_view.xy + (q_1.xy * scale);
                    bool _18514 = any(bool2(samplePixel_2.x < 0.0f.xx.x, samplePixel_2.y < 0.0f.xx.y));
                    bool _18523;
                    if (!_18514)
                    {
                        _18523 = samplePixel_2.x >= ambient_extent.x;
                    }
                    else
                    {
                        _18523 = _18514;
                    }
                    bool _18532;
                    if (!_18523)
                    {
                        _18532 = samplePixel_2.y >= ambient_extent.y;
                    }
                    else
                    {
                        _18532 = _18523;
                    }
                    if (_18532)
                    {
                        break;
                    }
                    float2 param_159 = samplePixel_2;
                    float4 samplePos_1 = positionAt(param_159);
                    float sampleZ = samplePos_1.z;
                    bool _18545 = samplePos_1.w > 0.25f;
                    bool _18551;
                    if (_18545)
                    {
                        _18551 = samplePos_1.w < 0.75f;
                    }
                    else
                    {
                        _18551 = _18545;
                    }
                    if (_18551)
                    {
                        float2 param_160 = samplePos_1.xy;
                        float param_161 = samplePos_1.z / 27.7128124237060546875f;
                        bool param_162 = true;
                        float2 param_163 = ambient_frame.xy;
                        float3 sampleLot = lotPoint(param_160, param_161, param_162, param_163);
                        sampleZ = ((sampleLot.x + sampleLot.y) + (0.800000011920928955078125f * sampleLot.z)) * 27.7128124237060546875f;
                    }
                    float h = sampleZ - q_1.z;
                    if (h > 2.0f)
                    {
                        float thickFade = 1.0f - smoothstep(0.64999997615814208984375f * thickness, thickness, h);
                        open = min(open, 1.0f - (thickFade * clamp((h - 2.0f) / ((0.100000001490116119384765625f * t_2) + 3.0f), 0.0f, 1.0f)));
                    }
                }
            }
            if (isFire)
            {
                float3 fireTint = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), flicker01.xxx);
                fireLight += (fireTint * (((((strength * flicker) * falloff_1) * facing) * open) * sameSide));
            }
            else
            {
                float3 coreLampCol = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, normD).xxx);
                lampLight += (coreLampCol * ((((strength * falloff_1) * facing) * open) * sameSide));
            }
        }
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _18667;
    if (ambient_tone.w >= 0.0f)
    {
        _18667 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _18667 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _18667;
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
    float _18803;
    if (runScreenGTAO || hasObjectGTAO)
    {
        _18803 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _18803 = 1.0f;
    }
    float bentSunOcc = _18803;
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
    float3 surfaceColor = 0.3499999940395355224609375f.xxx;
    float3 bounceAlbedo = 0.2800000011920928955078125f.xxx;
    bool hasSceneAlbedo = false;
    bool _18946 = !onSnow;
    bool _18955;
    if (_18946)
    {
        uint _18952_dummy_parameter;
        _18955 = int2(spvTextureSize(sceneColorMap, uint(0), _18952_dummy_parameter)).x > 1;
    }
    else
    {
        _18955 = _18946;
    }
    if (_18955)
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
    float3 _18998;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_170 = occlusion;
        float3 param_171 = bounceAlbedo;
        _18998 = lerp(occlusion.xxx, multiBounceAO(param_170, param_171), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _18998 = occlusion.xxx;
    }
    float3 mbOcc = _18998;
    bool _19024 = ((builtKind != 3) && (!onSnow)) && worldSpaceAO;
    bool _19030;
    if (_19024)
    {
        _19030 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _19030 = _19024;
    }
    float3 _19031;
    if (_19030)
    {
        float3 param_172 = hereSurf;
        float2 param_173 = horizN;
        float2 param_174 = nLot.xy;
        float param_175 = isVertical;
        float param_176 = onFlatFloor;
        float param_177 = onDynamicSim;
        int param_178 = storiesCount;
        _19031 = gatherRoomBounceGI(param_172, param_173, param_174, param_175, param_176, param_177, param_178);
    }
    else
    {
        _19031 = 0.0f.xxx;
    }
    float3 roomBounceGI = _19031;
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
    float _19237;
    if (dayProgress < 0.5f)
    {
        _19237 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _19237 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _19237;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.62999999523162841796875f, 0.910000026226043701171875f, 1.7200000286102294921875f);
    float3 moonShade = float3(0.5099999904632568359375f, 0.810000002384185791015625f, 1.7799999713897705078125f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    float _19318;
    if (ambient_skyExtra.x > 0.5f)
    {
        _19318 = 0.0f;
    }
    else
    {
        _19318 = ambient_weather.y * outdoor;
    }
    float rawWet = _19318;
    bool _19329 = rawWet > 0.0f;
    bool _19335;
    if (_19329)
    {
        _19335 = ambient_clouds.y > 0.5f;
    }
    else
    {
        _19335 = _19329;
    }
    bool _19341;
    if (_19335)
    {
        _19341 = centre.w > 0.25f;
    }
    else
    {
        _19341 = _19335;
    }
    bool _19344 = _19341 && (onGround > 0.5f);
    bool _19351;
    if (_19344)
    {
        float2 param_179 = here.xy;
        _19351 = pavedGround(param_179);
    }
    else
    {
        _19351 = _19344;
    }
    bool wetPaving = _19351;
    float reflectedWindow = 0.0f;
    float2 spill = 0.0f.xx;
    bool _19364 = (((builtKind < 2) && (onDynamicSim < 0.5f)) && (roofCalm < 0.5f)) && (nightFactor > 0.0500000007450580596923828125f);
    bool _19370;
    if (_19364)
    {
        _19370 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _19370 = _19364;
    }
    if (_19370 && (lampCount > 0))
    {
        if (onGround > 0.5f)
        {
            float3 param_180 = hereSurf;
            bool param_181 = wetPaving;
            float param_182;
            float2 _19385 = windowGroundLight(param_180, param_181, param_182);
            reflectedWindow = param_182;
            spill = _19385;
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
        bool _19495 = centre.w < 0.25f;
        bool _19501;
        if (_19495)
        {
            _19501 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _19501 = _19495;
        }
        bool _19513;
        if (_19501)
        {
            float2 param_187 = pixel;
            float3 param_188 = p;
            float3 param_189 = here;
            float3 param_190 = nSurf;
            _19513 = isRainRoofPixel(param_187, param_188, param_189, param_190);
        }
        else
        {
            _19513 = _19501;
        }
        bool onRoof = _19513;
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
    float mode = ambient_extent.z;
    if (mode > 16.5f)
    {
        float4 built_1 = builtSurfaceMap.Load(int3(int2(pixel), 0));
        float4 _19856;
        if (built_1.w > 0.100000001490116119384765625f)
        {
            _19856 = float4(built_1.xyz, 1.0f);
        }
        else
        {
            _19856 = float4(0.119999997317790985107421875f, 0.119999997317790985107421875f, 0.119999997317790985107421875f, 1.0f);
        }
        color = _19856;
        return;
    }
    if (mode > 14.5f)
    {
        color = float4(clamp((roomBounceGI * 1.7999999523162841796875f) + ((mbOcc - occlusion.xxx) * 1.39999997615814208984375f), 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 13.5f)
    {
        uint _19899_dummy_parameter;
        int2 oSize = int2(spvTextureSize(voxelMap, uint(0), _19899_dummy_parameter));
        float2 lotSz_1 = max(ambient_drift.zw, 1.0f.xx);
        float gDepth = groundMap.Sample(_groundMap_sampler, pixel / ambient_extent.xy).x;
        float3 _19917;
        if (gDepth < 0.99989998340606689453125f)
        {
            float2 param_203 = p.xy;
            float param_204 = (0.62000000476837158203125f - gDepth) / 0.0030000000260770320892333984375f;
            bool param_205 = true;
            float2 param_206 = ambient_frame.xy;
            _19917 = lotPoint(param_203, param_204, param_205, param_206);
        }
        else
        {
            _19917 = here;
        }
        float3 rayBase = _19917;
        bool _19940 = frac(rayBase.x) < 0.039999999105930328369140625f;
        bool _19948;
        if (!_19940)
        {
            _19948 = frac(rayBase.y) < 0.039999999105930328369140625f;
        }
        else
        {
            _19948 = _19940;
        }
        float gridLine = _19948 ? 1.14999997615814208984375f : 1.0f;
        float3 litGround = float3(0.4600000083446502685546875f, 0.5f, 0.439999997615814208984375f) * gridLine;
        float3 shadowGround = float3(0.0599999986588954925537109375f, 0.07999999821186065673828125f, 0.14000000059604644775390625f) * gridLine;
        float3 baseCol_1 = lerp(shadowGround, litGround, clamp(lit, 0.0f, 1.0f).xxx);
        bool _19967 = oSize.x > 1;
        bool _19973;
        if (_19967)
        {
            _19973 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _19973 = _19967;
        }
        if (_19973)
        {
            uint _19979_dummy_parameter;
            float2 wSize_1 = float2(int2(spvTextureSize(worldDepthMap, uint(0), _19979_dummy_parameter)));
            float2 wp = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
            float wFront = worldDepthMap.Load(int3(clamp(int2(floor(wp)), int2(0, 0), int2(wSize_1) - int2(1, 1)), 0)).x;
            if (wFront < 0.99989998340606689453125f)
            {
                float frontKeyA = (0.62000000476837158203125f - wFront) / 0.0030000000260770320892333984375f;
                float baseKeyA = (rayBase.x + rayBase.y) + (0.800000011920928955078125f * rayBase.z);
                float sFront = (frontKeyA - baseKeyA) / 2.6400001049041748046875f;
                float sEnd = max(-0.20000000298023223876953125f, sFront - 2.400000095367431640625f);
                float3 hitCol = baseCol_1;
                bool hit = false;
                for (int i_3 = 0; i_3 <= 48; i_3++)
                {
                    float s = lerp(sFront, sEnd, float(i_3) / 48.0f);
                    float3 q_2 = rayBase + (float3(1.0f, 1.0f, 0.800000011920928955078125f) * s);
                    float3 param_207 = q_2;
                    int2 param_208 = oSize;
                    float2 param_209 = lotSz_1;
                    float2 param_210 = 0.0f.xx;
                    float param_211 = 0.0f;
                    float oOcc = dualViewHullAt(param_207, param_208, param_209, param_210, param_211);
                    if (oOcc > 0.3499999940395355224609375f)
                    {
                        float relZ = max(0.0f, q_2.z - rayBase.z);
                        float hNorm = clamp(relZ / 4.5f, 0.0f, 1.0f);
                        float3 ramp_1 = lerp(float3(0.20000000298023223876953125f, 0.7799999713897705078125f, 0.980000019073486328125f), lerp(float3(0.3499999940395355224609375f, 0.949999988079071044921875f, 0.4000000059604644775390625f), float3(1.0f, 0.550000011920928955078125f, 0.180000007152557373046875f), clamp((hNorm * 2.0f) - 1.0f, 0.0f, 1.0f).xxx), clamp(hNorm * 2.0f, 0.0f, 1.0f).xxx);
                        hitCol = ramp_1 * (0.64999997615814208984375f + (0.3499999940395355224609375f * oOcc));
                        hit = true;
                        break;
                    }
                }
                bool3 _20107 = hit.xxx;
                color = float4(float3(_20107.x ? hitCol.x : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).x, _20107.y ? hitCol.y : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).y, _20107.z ? hitCol.z : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).z), 1.0f);
            }
            else
            {
                color = float4(baseCol_1, 1.0f);
            }
        }
        else
        {
            color = float4(baseCol_1, 1.0f);
        }
        return;
    }
    if (mode > 12.5f)
    {
        color = float4(0.0f, spill.x, spill.y, 1.0f);
        return;
    }
    if (mode > 11.5f)
    {
        color = 1.0f.xxxx;
        return;
    }
    if (mode > 10.5f)
    {
        int2 dbgCell = int2(floor(here.xy + ambient_frame.w.xx));
        int2 param_212 = dbgCell;
        float param_213 = here.z;
        float param_214 = here.z;
        float param_215 = 0.1500000059604644775390625f;
        int dbgRow = storyRowAt(param_212, param_213, param_214, param_215);
        int2 param_216 = dbgCell;
        int param_217 = 0;
        int param_218 = dbgRow;
        int cellMask = maskCatAt(param_216, param_217, param_218);
        int2 param_219 = dbgCell;
        int param_220 = 4;
        int param_221 = dbgRow;
        color = float4(window, (((cellMask & 1) | (maskCatAt(param_219, param_220, param_221) & 192)) != 0) ? 0.60000002384185791015625f : 0.0f, inside * 0.5f, 1.0f);
        return;
    }
    if (mode > 9.5f)
    {
        color = float4(litColumn, lit, litShell, 1.0f);
        return;
    }
    if (mode > 8.5f)
    {
        uint _20210_dummy_parameter;
        float2 gridSize_1 = float2(int2(spvTextureSize(heightMap, uint(0), _20210_dummy_parameter)));
        float top = (0.5f - heightMap.Sample(_heightMap_sampler, ((here.xy + ambient_frame.w.xx) * ambient_frame.z) / gridSize_1).x) * 128.0f;
        color = float4(clamp(top / 6.0f, 0.0f, 1.0f), frac(top), float(top < (-16.0f)), 1.0f);
        return;
    }
    if (mode > 7.5f)
    {
        float depth = depthMap.Load(int3(int2(pixel), 0)).x;
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _20261;
        if (depth < 1.0f)
        {
            _20261 = (0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _20261 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key_1 = _20261;
        float2 param_222 = p.xy;
        float param_223 = key_1;
        bool param_224 = depth >= 1.0f;
        float2 param_225 = ambient_frame.xy;
        float3 lot = lotPoint(param_222, param_223, param_224, param_225);
        float2 grid = step(0.89999997615814208984375f.xx, frac(lot.xy));
        color = float4(grid, step(0.5f, frac(lot.z)), 1.0f);
        float4 _20303 = color;
        float3 param_226 = lot;
        float3 _20311 = lerp(_20303.xyz, float3(1.0f, 0.800000011920928955078125f, 0.20000000298023223876953125f), (0.60000002384185791015625f * indoors(param_226)).xxx);
        color.x = _20311.x;
        color.y = _20311.y;
        color.z = _20311.z;
        return;
    }
    if (mode > 6.5f)
    {
        color = float4(contact.xxx, 1.0f);
        return;
    }
    if (mode > 5.5f)
    {
        color = float4(clamp(lampLight + fireLight, 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 4.5f)
    {
        float ground_1 = groundMap.Load(int3(int2(pixel), 0)).x;
        float _20364;
        if ((centre.w < 0.25f) && (ground_1 < 1.0f))
        {
            _20364 = ((0.62000000476837158203125f - depthMap.Load(int3(int2(pixel), 0)).x) - (0.62000000476837158203125f - ground_1)) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _20364 = 0.0f;
        }
        float difference = _20364;
        color = float4(clamp(0.5f + (difference / 64.0f), 0.0f, 1.0f), centre.w, float(ground_1 < 1.0f), 1.0f);
        return;
    }
    if (mode > 3.5f)
    {
        color = float4(frac(p.z / 32.0f), frac(p.z / 256.0f), centre.w, 1.0f);
        return;
    }
    if (mode > 2.5f)
    {
        color = float4((normal * 0.5f) + 0.5f.xxx, 1.0f);
        return;
    }
    if (mode > 1.5f)
    {
        color = float4(shadow.xxx, 1.0f);
        return;
    }
    if (mode > 0.5f)
    {
        color = float4((occlusion * contact).xxx, 1.0f);
        return;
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
