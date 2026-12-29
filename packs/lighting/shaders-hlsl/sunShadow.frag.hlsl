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
    uint4 ambient_casterRows[64] : packoffset(c12);
    float4 ambient_skyExtra : packoffset(c76);
    float4 ambient_shadowView : packoffset(c77);
    float4 ambient_dynShadowBounds : packoffset(c78);
    float4 ambient_voxShadowBounds : packoffset(c79);
    float4 ambient_roofShadowBounds : packoffset(c80);
    float4 ambient_casterZBounds : packoffset(c81);
    float4 ambient_sceneryShadowView : packoffset(c82);
    float4 ambient_previousView : packoffset(c83);
    uint4 ambient_rayRows[64] : packoffset(c84);
};

Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> indoorMap : register(t2, space2);
SamplerState _indoorMap_sampler : register(s2, space2);
Texture2D<float4> overheadMap : register(t4, space2);
SamplerState _overheadMap_sampler : register(s4, space2);
Texture2D<float4> contactMap : register(t12, space2);
SamplerState _contactMap_sampler : register(s12, space2);
Texture2D<float4> voxelMap : register(t7, space2);
SamplerState _voxelMap_sampler : register(s7, space2);
Texture2D<float4> worldDepthMap : register(t5, space2);
SamplerState _worldDepthMap_sampler : register(s5, space2);
Texture2D<float4> worldBackDepthMap : register(t6, space2);
SamplerState _worldBackDepthMap_sampler : register(s6, space2);
Texture2D<float4> sceneryDepthMap : register(t9, space2);
SamplerState _sceneryDepthMap_sampler : register(s9, space2);
Texture2D<float4> sceneryCoverageMap : register(t11, space2);
SamplerState _sceneryCoverageMap_sampler : register(s11, space2);
Texture2D<float4> liftMap : register(t3, space2);
SamplerState _liftMap_sampler : register(s3, space2);
Texture2D<float4> builtSurfaceMap : register(t10, space2);
SamplerState _builtSurfaceMap_sampler : register(s10, space2);
Texture2D<float4> simMaskMap : register(t8, space2);
SamplerState _simMaskMap_sampler : register(s8, space2);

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

float3 snowSurfaceOffset(float4 lift)
{
    float3 _1233;
    if (lift.z > 0.5f)
    {
        _1233 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1233 = 0.0f.xxx;
    }
    return _1233;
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
    bool _722 = rawDepth >= 1.0f;
    bool _737;
    if (_722)
    {
        bool _726 = dR2 >= 1.0f;
        bool _736;
        if (!_726)
        {
            _736 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _736 = _726;
        }
        _737 = _736;
    }
    else
    {
        _737 = _722;
    }
    if (_737)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _793 = max(dU2, dD2) < 1.0f;
        bool _801;
        if (_793)
        {
            _801 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _801 = _793;
        }
        if (_801)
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
    bool _884 = bridge < 1.0f;
    bool _892;
    if (_884)
    {
        _892 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _892 = _884;
    }
    return _892 ? bridge : rawDepth;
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

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _1262;
    if ((orient & 1) == 0)
    {
        _1262 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1262 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1262;
    int margin = int(ambient_frame.w + 0.5f);
    int _1283;
    if (hTiles > 0)
    {
        _1283 = hTiles + (2 * margin);
    }
    else
    {
        _1283 = size.x;
    }
    return _1283;
}

int indoorStories(int2 size, int bandH)
{
    int _1299;
    if (size.x <= 1)
    {
        _1299 = 2;
    }
    else
    {
        _1299 = max(1, (size.y / (2 * bandH)));
    }
    return _1299;
}

int indoorStories()
{
    uint _1316_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1316_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _418;
    if (terrain)
    {
        _418 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _418 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _418;
    float _442;
    if (terrain)
    {
        _442 = key;
    }
    else
    {
        _442 = key - (0.800000011920928955078125f * h);
    }
    float s = _442;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float3 wrappedNormal(float3 n)
{
    return normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _1216;
    if (ground < 1.0f)
    {
        _1216 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1216 = -100000.0f;
    }
    return _1216;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2159 = size.x <= 0.0f;
    bool _2166;
    if (!_2159)
    {
        _2166 = size.y <= 0.0f;
    }
    else
    {
        _2166 = _2159;
    }
    if (_2166)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2179;
    if (orientation == 1)
    {
        _2179 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2193;
        if (orientation == 2)
        {
            _2193 = size - _point;
        }
        else
        {
            float2 _2202;
            if (orientation == 3)
            {
                _2202 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2202 = _point;
            }
            _2193 = _2202;
        }
        _2179 = _2193;
    }
    float2 source = _2179;
    uint _2221_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2221_dummy_parameter));
    bool _2228 = mapSize.y >= (mapSize.x * 2);
    bool _2234;
    if (_2228)
    {
        _2234 = mapSize.x > 1;
    }
    else
    {
        _2234 = _2228;
    }
    int2 _2235;
    if (_2234)
    {
        _2235 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2235 = mapSize;
    }
    int2 baseSize = _2235;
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
    float2 _2019;
    if (orientation == 1)
    {
        _2019 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2033;
        if (orientation == 2)
        {
            _2033 = size - _point;
        }
        else
        {
            float2 _2042;
            if (orientation == 3)
            {
                _2042 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2042 = _point;
            }
            _2033 = _2042;
        }
        _2019 = _2033;
    }
    float2 source = _2019;
    bool _2061 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2069;
    if (!_2061)
    {
        _2069 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2069 = _2061;
    }
    if (_2069)
    {
        return fallback;
    }
    uint _2078_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2078_dummy_parameter));
    bool _2085 = mapSize.y >= (mapSize.x * 2);
    bool _2091;
    if (_2085)
    {
        _2091 = mapSize.x > 1;
    }
    else
    {
        _2091 = _2085;
    }
    int2 _2092;
    if (_2091)
    {
        _2092 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2092 = mapSize;
    }
    int2 baseSize = _2092;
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
    float _4799;
    if (slope > 0.100000001490116119384765625f)
    {
        _4799 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _4799 = 0.0f;
    }
    return _4799;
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

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1349 = width <= 1;
    bool _1356;
    if (!_1349)
    {
        _1356 = at.x < 0;
    }
    else
    {
        _1356 = _1349;
    }
    bool _1363;
    if (!_1356)
    {
        _1363 = at.y < 0;
    }
    else
    {
        _1363 = _1356;
    }
    bool _1371;
    if (!_1363)
    {
        _1371 = at.x >= width;
    }
    else
    {
        _1371 = _1363;
    }
    bool _1379;
    if (!_1371)
    {
        _1379 = at.y >= bandH;
    }
    else
    {
        _1379 = _1371;
    }
    if (_1379)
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
    uint _1704_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1704_dummy_parameter));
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
    float _1732;
    if (code == 0)
    {
        _1732 = fallback;
    }
    else
    {
        _1732 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1732;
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
    uint _3768_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _3768_dummy_parameter));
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
    float _3913;
    int _3961;
    int _3968;
    int _3990;
    float _4011;
    float _4131;
    float _4152;
    float2 _4172;
    float2 _4179;
    float2 _4190;
    float2 _4206;
    float2 _4217;
    float2 _4224;
    bool _4381;
    float _4541;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _3862 = cell.x < 0;
            bool _3869;
            if (!_3862)
            {
                _3869 = cell.y < 0;
            }
            else
            {
                _3869 = _3862;
            }
            bool _3878;
            if (!_3869)
            {
                _3878 = cell.x >= mSize.x;
            }
            else
            {
                _3878 = _3869;
            }
            bool _3886;
            if (!_3878)
            {
                _3886 = cell.y >= bandH;
            }
            else
            {
                _3886 = _3878;
            }
            if (_3886)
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
                _3913 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _3913 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _3913;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _3961 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _3968 = rBase - 1;
                    }
                    else
                    {
                        _3968 = rBase + 1;
                    }
                    _3961 = _3968;
                }
                int r = _3961;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _3990 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _3990 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _3990;
                if (rowCode == 0)
                {
                    _4011 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _4011 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _4011;
                bool _4037 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _4048;
                if (!_4037)
                {
                    _4048 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _4048 = _4037;
                }
                if (_4048)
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
                bool2 _4126 = (d <= 1).xx;
                float2 wn = float2(_4126.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _4126.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _4131 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _4131 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _4131;
                if (d <= 1)
                {
                    _4152 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _4152 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _4152;
                if (d == 0)
                {
                    _4172 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _4179 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _4190 = cMin;
                        }
                        else
                        {
                            _4190 = float2(cMin.x, cMax.y);
                        }
                        _4179 = _4190;
                    }
                    _4172 = _4179;
                }
                float2 segA = _4172;
                if (d == 0)
                {
                    _4206 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _4217 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _4224 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _4224 = cMax;
                        }
                        _4217 = _4224;
                    }
                    _4206 = _4217;
                }
                float2 segB = _4206;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _4288 = useR.xx;
                    float2 closest = float2(_4288.x ? clR.x : clS.x, _4288.y ? clR.y : clS.y);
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
                            _4381 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _4381 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _4381;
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
                    bool2 _4498 = useR_1.xx;
                    float2 closest_1 = float2(_4498.x ? clR_1.x : clS_1.x, _4498.y ? clR_1.y : clS_1.y);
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
                        _4541 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _4541 = 0.0f;
                    }
                    float endPen_1 = _4541;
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
                    bool2 _4680 = useR_2.xx;
                    float2 closest_2 = float2(_4680.x ? clR_2.x : clS_2.x, _4680.y ? clR_2.y : clS_2.y);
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

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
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
    bool _7426 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _7436;
    if (!_7426)
    {
        _7436 = op0.x >= float(oSize.x);
    }
    else
    {
        _7436 = _7426;
    }
    bool _7445;
    if (!_7436)
    {
        _7445 = op0.y >= float(halfH);
    }
    else
    {
        _7445 = _7436;
    }
    if (_7445)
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
    bool _7509 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _7519;
    if (!_7509)
    {
        _7519 = op1.x >= float(oSize.x);
    }
    else
    {
        _7519 = _7509;
    }
    bool _7528;
    if (!_7519)
    {
        _7528 = op1.y >= float(halfH);
    }
    else
    {
        _7528 = _7519;
    }
    if (_7528)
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
    uint _1769_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1769_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1819;
    float _1832;
    float2 _1966;
    float2 _1972;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1819 = f.x;
        }
        else
        {
            _1819 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1832 = f.y;
        }
        else
        {
            _1832 = 1.0f - f.y;
        }
        float weight = _1819 * _1832;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _1862 = i == 0;
        bool _1869;
        if (_1862)
        {
            int4 param_7 = data;
            _1869 = structureDistance(param_7) >= 2;
        }
        else
        {
            _1869 = _1862;
        }
        if (_1869)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _1877 = baseCode == 0;
        bool _1885;
        if (!_1877)
        {
            _1885 = (data.w & 2) == 0;
        }
        else
        {
            _1885 = _1877;
        }
        if (_1885)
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
            _1966 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1972 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1978 = (part == 3).xx;
                _1972 = float2(_1978.x ? (-1.0f).xx.x : 1.0f.xx.x, _1978.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1966 = _1972;
        }
        float2 toward = _1966;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

bool clearSegment(int4 ground, float2 delta)
{
    int4 param = ground;
    return (max(abs(delta.x), abs(delta.y)) + 1.0099999904632568359375f) < float(structureDistance(param));
}

float foundationHitT(int2 c, int code, float2 start, float2 direction, float rise, float startZ, float tEnter, float tExit, int halfCode)
{
    if ((halfCode & 8) == 0)
    {
        return -1.0f;
    }
    float top = (ambient_contact.w + (float(code - 1) / 8.0f)) - 0.0599999986588954925537109375f;
    if ((startZ + (tEnter * rise)) >= top)
    {
        return -1.0f;
    }
    int part = halfCode & 7;
    if (part == 0)
    {
        return tEnter;
    }
    float2 _4851;
    if (part == 1)
    {
        _4851 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _4857;
        if (part == 2)
        {
            _4857 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _4863 = (part == 3).xx;
            _4857 = float2(_4863.x ? (-1.0f).xx.x : 1.0f.xx.x, _4863.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _4851 = _4857;
    }
    float2 toward = _4851;
    float2 entry = (start + (direction * tEnter)) - float2(c);
    if (dot(entry - 0.5f.xx, toward) >= 0.0f)
    {
        return tEnter;
    }
    float _4889;
    if (part <= 2)
    {
        _4889 = direction.x - direction.y;
    }
    else
    {
        _4889 = direction.x + direction.y;
    }
    float denom = _4889;
    if (abs(denom) <= 9.9999997473787516355514526367188e-05f)
    {
        return -1.0f;
    }
    float _4913;
    if (part <= 2)
    {
        _4913 = ((start.y - float(c.y)) - (start.x - float(c.x))) / denom;
    }
    else
    {
        _4913 = ((1.0f - (start.x - float(c.x))) - (start.y - float(c.y))) / denom;
    }
    float tD = _4913;
    bool _4955 = (tD > tEnter) && (tD <= tExit);
    bool _4965;
    if (_4955)
    {
        _4965 = (startZ + (tD * rise)) < top;
    }
    else
    {
        _4965 = _4955;
    }
    return _4965 ? tD : (-1.0f);
}

int4 indoorCell(int2 at, int row)
{
    uint _1406_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1406_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1412 = row < 0;
    bool _1423;
    if (!_1412)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1423 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1423 = _1412;
    }
    if (_1423)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

int cellRoom(int4 data, float2 localU)
{
    int room = data.x >> 1;
    int part = data.z & 7;
    if ((room == 0) || (part == 0))
    {
        return room;
    }
    float2 _1503;
    if (part == 1)
    {
        _1503 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1511;
        if (part == 2)
        {
            _1511 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1521 = (part == 3).xx;
            _1511 = float2(_1521.x ? (-1.0f).xx.x : 1.0f.xx.x, _1521.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1503 = _1511;
    }
    float2 toward = _1503;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int effectiveRoomAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = row;
    int4 param_2 = indoorCell(param, param_1);
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
}

bool windowEdge(int2 from, int2 to, int row, int2 size, int bandH, int stories)
{
    int bit = (from.x != to.x) ? 64 : 128;
    int2 param = max(from, to);
    int param_1 = 4;
    int param_2 = row;
    int2 param_3 = size;
    int param_4 = bandH;
    int param_5 = stories;
    return (maskCatFast(param, param_1, param_2, param_3, param_4, param_5) & bit) != 0;
}

float3 wallRay(float3 here, float onFlatFloor, float2 horizN)
{
    float3 sun = ambient_sunLot.xyz;
    float across = length(sun.xy);
    if (across < 0.001000000047497451305389404296875f)
    {
        return float3(1.0f, 0.0f, 0.0f);
    }
    uint _4987_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _4987_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int2 param_1 = maskTexSize;
    int param_2 = maskBandH;
    int stories = indoorStories(param_1, param_2);
    float2 direction = sun.xy / across.xx;
    float rise = sun.z / across;
    float invAcross = length(sun) / across;
    float2 start = (here.xy + ambient_frame.w.xx) + (horizN * (0.0599999986588954925537109375f * (1.0f - onFlatFloor)));
    float startZ = here.z;
    float topGuard = lerp(0.0f, 0.119999997317790985107421875f, onFlatFloor);
    int2 cell = int2(floor(start));
    int2 stepDir = int2(sign(direction));
    float2 safeDir = direction + (float2(bool2(direction.x == 0.0f.xx.x, direction.y == 0.0f.xx.y)) * 9.9999997473787516355514526367188e-06f);
    float2 delta = abs(1.0f.xx / safeDir);
    float2 next = ((float2(cell) + max(float2(stepDir), 0.0f.xx)) - start) / safeDir;
    float maxReachH = (ambient_sunLot.w * across) + 0.25f;
    float maxDist = min(maxReachH, ((float(stories) * 2.9500000476837158203125f) + 1.5f) / max(rise, 0.119999997317790985107421875f));
    float vis = 1.0f;
    float winHit = 0.0f;
    float wallOccTSum = 0.0f;
    float wallOccW = 0.0f;
    float tPrev = 0.0f;
    int2 param_3 = cell;
    int param_4 = 0;
    int param_5 = maskTexSize.x;
    int param_6 = maskBandH;
    int4 cellData = indoorData(param_3, param_4, param_5, param_6);
    int4 param_7 = cellData;
    float2 param_8 = direction * maxDist;
    if (clearSegment(param_7, param_8))
    {
        return float3(1.0f, 0.0f, 0.0f);
    }
    float _5180;
    float _5374;
    float _5398;
    int2 _5965;
    float _5996;
    float _6009;
    float _6069;
    float2 _6118;
    int _6169;
    int _6176;
    int _6198;
    int _6213;
    int _6258;
    int _6274;
    int _6318;
    int _6334;
    float _6493;
    for (int i = 0; i < 64; i++)
    {
        bool _5117 = cell.x < 0;
        bool _5123;
        if (_5117)
        {
            _5123 = stepDir.x <= 0;
        }
        else
        {
            _5123 = _5117;
        }
        bool _5138;
        if (!_5123)
        {
            bool _5131 = cell.x >= maskTexSize.x;
            bool _5137;
            if (_5131)
            {
                _5137 = stepDir.x >= 0;
            }
            else
            {
                _5137 = _5131;
            }
            _5138 = _5137;
        }
        else
        {
            _5138 = _5123;
        }
        bool _5151;
        if (!_5138)
        {
            bool _5144 = cell.y < 0;
            bool _5150;
            if (_5144)
            {
                _5150 = stepDir.y <= 0;
            }
            else
            {
                _5150 = _5144;
            }
            _5151 = _5150;
        }
        else
        {
            _5151 = _5138;
        }
        bool _5165;
        if (!_5151)
        {
            bool _5158 = cell.y >= maskBandH;
            bool _5164;
            if (_5158)
            {
                _5164 = stepDir.y >= 0;
            }
            else
            {
                _5164 = _5158;
            }
            _5165 = _5164;
        }
        else
        {
            _5165 = _5151;
        }
        if (_5165)
        {
            break;
        }
        int cellCode0 = cellData.y;
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5180 = next.x;
        }
        else
        {
            _5180 = next.y;
        }
        float t = _5180;
        float segEnd = min(t, maxDist);
        if ((i == 0) && (cellCode0 != 0))
        {
            int2 param_9 = cell;
            int param_10 = cellCode0;
            float2 param_11 = start;
            float2 param_12 = direction;
            float param_13 = rise;
            float param_14 = startZ;
            float param_15 = 0.0f;
            float param_16 = segEnd;
            int param_17 = cellData.z;
            float tB = foundationHitT(param_9, param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17);
            if (tB > 0.0f)
            {
                wallOccTSum += (vis * (tB * invAcross));
                wallOccW += vis;
                vis = 0.0f;
                break;
            }
        }
        bool _5240 = (segEnd > tPrev) && (cellCode0 != 0);
        bool _5247;
        if (_5240)
        {
            _5247 = (cellData.w & 1) != 0;
        }
        else
        {
            _5247 = _5240;
        }
        if (_5247)
        {
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            float zMid = startZ + ((0.5f * (tPrev + segEnd)) * rise);
            int midRow = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            int lowR = max(0, (midRow - 1));
            int highR = min((stories - 1), (midRow + 1));
            int firstPart = 0;
            int secondPart = 0;
            for (int r = lowR; r <= highR; r++)
            {
                int2 param_18 = cell;
                int param_19 = 0;
                int param_20 = r;
                int2 param_21 = maskTexSize;
                int param_22 = maskBandH;
                int param_23 = stories;
                if (maskCatFast(param_18, param_19, param_20, param_21, param_22, param_23) < 2)
                {
                    continue;
                }
                int2 param_24 = cell;
                int param_25 = 2;
                int param_26 = r;
                int2 param_27 = maskTexSize;
                int param_28 = maskBandH;
                int param_29 = stories;
                int p = maskCatFast(param_24, param_25, param_26, param_27, param_28, param_29) & 7;
                if (p == 0)
                {
                    continue;
                }
                if (firstPart == 0)
                {
                    firstPart = p;
                }
                else
                {
                    if ((p != firstPart) && (secondPart == 0))
                    {
                        secondPart = p;
                    }
                }
            }
            for (int _pass = 0; _pass < 2; _pass++)
            {
                int part = (_pass == 0) ? firstPart : secondPart;
                if (part == 0)
                {
                    continue;
                }
                if (part <= 2)
                {
                    _5374 = direction.x - direction.y;
                }
                else
                {
                    _5374 = direction.x + direction.y;
                }
                float denom = _5374;
                if (abs(denom) <= 9.9999997473787516355514526367188e-05f)
                {
                    continue;
                }
                if (part <= 2)
                {
                    _5398 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                }
                else
                {
                    _5398 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                }
                float tDiag = _5398;
                bool _5437 = tDiag <= (tPrev + 9.9999997473787516355514526367188e-05f);
                bool _5445;
                if (!_5437)
                {
                    _5445 = tDiag > (t + 9.9999997473787516355514526367188e-05f);
                }
                else
                {
                    _5445 = _5437;
                }
                if (_5445 || (tDiag > maxDist))
                {
                    continue;
                }
                float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                bool _5466 = any(bool2(uDiag.x < (-0.00999999977648258209228515625f).xx.x, uDiag.y < (-0.00999999977648258209228515625f).xx.y));
                bool _5474;
                if (!_5466)
                {
                    _5474 = any(bool2(uDiag.x > 1.0099999904632568359375f.xx.x, uDiag.y > 1.0099999904632568359375f.xx.y));
                }
                else
                {
                    _5474 = _5466;
                }
                if (_5474)
                {
                    continue;
                }
                float zDiag = startZ + (tDiag * rise);
                int dRow = clamp(int(floor(((zDiag - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                int hitRow = -1;
                int2 param_30 = cell;
                int param_31 = 0;
                int param_32 = dRow;
                int2 param_33 = maskTexSize;
                int param_34 = maskBandH;
                int param_35 = stories;
                bool _5508 = maskCatFast(param_30, param_31, param_32, param_33, param_34, param_35) >= 2;
                bool _5526;
                if (_5508)
                {
                    int2 param_36 = cell;
                    int param_37 = 2;
                    int param_38 = dRow;
                    int2 param_39 = maskTexSize;
                    int param_40 = maskBandH;
                    int param_41 = stories;
                    _5526 = (maskCatFast(param_36, param_37, param_38, param_39, param_40, param_41) & 7) == part;
                }
                else
                {
                    _5526 = _5508;
                }
                if (_5526)
                {
                    hitRow = dRow;
                }
                else
                {
                    bool _5532 = dRow > 0;
                    bool _5549;
                    if (_5532)
                    {
                        int2 param_42 = cell;
                        int param_43 = 0;
                        int param_44 = dRow - 1;
                        int2 param_45 = maskTexSize;
                        int param_46 = maskBandH;
                        int param_47 = stories;
                        _5549 = maskCatFast(param_42, param_43, param_44, param_45, param_46, param_47) >= 2;
                    }
                    else
                    {
                        _5549 = _5532;
                    }
                    bool _5568;
                    if (_5549)
                    {
                        int2 param_48 = cell;
                        int param_49 = 2;
                        int param_50 = dRow - 1;
                        int2 param_51 = maskTexSize;
                        int param_52 = maskBandH;
                        int param_53 = stories;
                        _5568 = (maskCatFast(param_48, param_49, param_50, param_51, param_52, param_53) & 7) == part;
                    }
                    else
                    {
                        _5568 = _5549;
                    }
                    if (_5568)
                    {
                        hitRow = dRow - 1;
                    }
                    else
                    {
                        bool _5577 = (dRow + 1) < stories;
                        bool _5594;
                        if (_5577)
                        {
                            int2 param_54 = cell;
                            int param_55 = 0;
                            int param_56 = dRow + 1;
                            int2 param_57 = maskTexSize;
                            int param_58 = maskBandH;
                            int param_59 = stories;
                            _5594 = maskCatFast(param_54, param_55, param_56, param_57, param_58, param_59) >= 2;
                        }
                        else
                        {
                            _5594 = _5577;
                        }
                        bool _5613;
                        if (_5594)
                        {
                            int2 param_60 = cell;
                            int param_61 = 2;
                            int param_62 = dRow + 1;
                            int2 param_63 = maskTexSize;
                            int param_64 = maskBandH;
                            int param_65 = stories;
                            _5613 = (maskCatFast(param_60, param_61, param_62, param_63, param_64, param_65) & 7) == part;
                        }
                        else
                        {
                            _5613 = _5594;
                        }
                        if (_5613)
                        {
                            hitRow = dRow + 1;
                        }
                    }
                }
                if (hitRow < 0)
                {
                    continue;
                }
                int botRow = hitRow;
                for (;;)
                {
                    bool _5631 = botRow > 0;
                    bool _5648;
                    if (_5631)
                    {
                        int2 param_66 = cell;
                        int param_67 = 0;
                        int param_68 = botRow - 1;
                        int2 param_69 = maskTexSize;
                        int param_70 = maskBandH;
                        int param_71 = stories;
                        _5648 = maskCatFast(param_66, param_67, param_68, param_69, param_70, param_71) >= 2;
                    }
                    else
                    {
                        _5648 = _5631;
                    }
                    bool _5667;
                    if (_5648)
                    {
                        int2 param_72 = cell;
                        int param_73 = 2;
                        int param_74 = botRow - 1;
                        int2 param_75 = maskTexSize;
                        int param_76 = maskBandH;
                        int param_77 = stories;
                        _5667 = (maskCatFast(param_72, param_73, param_74, param_75, param_76, param_77) & 7) == part;
                    }
                    else
                    {
                        _5667 = _5648;
                    }
                    if (_5667)
                    {
                        botRow--;
                        continue;
                    }
                    else
                    {
                        break;
                    }
                }
                int topRow = hitRow;
                for (;;)
                {
                    bool _5680 = (topRow + 1) < stories;
                    bool _5697;
                    if (_5680)
                    {
                        int2 param_78 = cell;
                        int param_79 = 0;
                        int param_80 = topRow + 1;
                        int2 param_81 = maskTexSize;
                        int param_82 = maskBandH;
                        int param_83 = stories;
                        _5697 = maskCatFast(param_78, param_79, param_80, param_81, param_82, param_83) >= 2;
                    }
                    else
                    {
                        _5697 = _5680;
                    }
                    bool _5716;
                    if (_5697)
                    {
                        int2 param_84 = cell;
                        int param_85 = 2;
                        int param_86 = topRow + 1;
                        int2 param_87 = maskTexSize;
                        int param_88 = maskBandH;
                        int param_89 = stories;
                        _5716 = (maskCatFast(param_84, param_85, param_86, param_87, param_88, param_89) & 7) == part;
                    }
                    else
                    {
                        _5716 = _5697;
                    }
                    if (_5716)
                    {
                        topRow++;
                        continue;
                    }
                    else
                    {
                        break;
                    }
                }
                int2 param_90 = cell;
                int param_91 = botRow;
                float param_92 = cellBase0 + (float(botRow) * 2.9500000476837158203125f);
                float wallBot = floorAt(param_90, param_91, param_92);
                int2 param_93 = cell;
                int param_94 = topRow;
                float param_95 = cellBase0 + (float(topRow) * 2.9500000476837158203125f);
                float wallTop = floorAt(param_93, param_94, param_95) + 2.9500000476837158203125f;
                float topClearD = 1.0f - smoothstep(wallTop - max(topGuard, 0.1599999964237213134765625f), wallTop - 0.02999999932944774627685546875f, here.z);
                if (topClearD > 0.001000000047497451305389404296875f)
                {
                    float pen = min((0.04500000178813934326171875f * tDiag) + 0.0350000001490116119384765625f, 0.5f);
                    float wallV = (topClearD * smoothstep(wallBot - 0.039999999105930328369140625f, wallBot + 0.039999999105930328369140625f, zDiag)) * (1.0f - smoothstep(wallTop - (0.25f * pen), wallTop + (0.75f * pen), zDiag));
                    float winOpen = 0.0f;
                    int winRow = clamp(int(floor(((zDiag - cellBase0) + 0.00999999977648258209228515625f) / 2.9500000476837158203125f)), botRow, topRow);
                    int2 param_96 = cell;
                    int param_97 = 0;
                    int param_98 = winRow;
                    int2 param_99 = maskTexSize;
                    int param_100 = maskBandH;
                    int param_101 = stories;
                    int winMask = maskCatFast(param_96, param_97, param_98, param_99, param_100, param_101);
                    bool _5815 = winMask >= 2;
                    bool _5833;
                    if (_5815)
                    {
                        int2 param_102 = cell;
                        int param_103 = 2;
                        int param_104 = winRow;
                        int2 param_105 = maskTexSize;
                        int param_106 = maskBandH;
                        int param_107 = stories;
                        _5833 = (maskCatFast(param_102, param_103, param_104, param_105, param_106, param_107) & 7) == part;
                    }
                    else
                    {
                        _5833 = _5815;
                    }
                    bool _5839;
                    if (_5833)
                    {
                        _5839 = (winMask & 1) != 0;
                    }
                    else
                    {
                        _5839 = _5833;
                    }
                    if (_5839)
                    {
                        int2 param_108 = cell;
                        int param_109 = winRow;
                        float param_110 = cellBase0 + (float(winRow) * 2.9500000476837158203125f);
                        float winFloor = floorAt(param_108, param_109, param_110);
                        float relH = zDiag - winFloor;
                        float along = uDiag.x;
                        float wPen = (0.039999999105930328369140625f * tDiag) + 0.039999999105930328369140625f;
                        winOpen = ((smoothstep(0.75f - wPen, 0.75f + wPen, relH) * (1.0f - smoothstep(2.349999904632568359375f - wPen, 2.349999904632568359375f + wPen, relH))) * smoothstep(0.14000000059604644775390625f - wPen, 0.14000000059604644775390625f + wPen, along)) * smoothstep(0.14000000059604644775390625f - wPen, 0.14000000059604644775390625f + wPen, 1.0f - along);
                    }
                    float distFade = 1.0f - smoothstep(maxReachH * 0.86000001430511474609375f, maxReachH, tDiag);
                    float occ = (wallV * (1.0f - winOpen)) * distFade;
                    float prevVis = vis;
                    vis = min(vis, 1.0f - occ);
                    float dVis = max(0.0f, prevVis - vis);
                    wallOccTSum += (dVis * (tDiag * invAcross));
                    wallOccW += dVis;
                    winHit = max(winHit, (winOpen * wallV) * distFade);
                    if (vis <= 0.00999999977648258209228515625f)
                    {
                        break;
                    }
                }
            }
            if (vis <= 0.00999999977648258209228515625f)
            {
                break;
            }
        }
        if (t > maxDist)
        {
            break;
        }
        float zCross = startZ + (t * rise);
        if (alongX)
        {
            _5965 = int2(stepDir.x, 0);
        }
        else
        {
            _5965 = int2(0, stepDir.y);
        }
        int2 to = cell + _5965;
        int2 param_111 = to;
        int param_112 = 0;
        int param_113 = maskTexSize.x;
        int param_114 = maskBandH;
        int4 toData = indoorData(param_111, param_112, param_113, param_114);
        int toCode0 = toData.y;
        if (toCode0 != 0)
        {
            if (alongX)
            {
                _5996 = next.x + delta.x;
            }
            else
            {
                _5996 = next.x;
            }
            if (alongX)
            {
                _6009 = next.y;
            }
            else
            {
                _6009 = next.y + delta.y;
            }
            float tExit = min(_5996, _6009);
            int2 param_115 = to;
            int param_116 = toCode0;
            float2 param_117 = start;
            float2 param_118 = direction;
            float param_119 = rise;
            float param_120 = startZ;
            float param_121 = t;
            float param_122 = min(tExit, maxDist);
            int param_123 = toData.z;
            float tB_1 = foundationHitT(param_115, param_116, param_117, param_118, param_119, param_120, param_121, param_122, param_123);
            if (tB_1 >= 0.0f)
            {
                wallOccTSum += (vis * (tB_1 * invAcross));
                wallOccW += vis;
                vis = 0.0f;
                break;
            }
        }
        if ((cellCode0 | toCode0) != 0)
        {
            if (cellCode0 != 0)
            {
                _6069 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            }
            else
            {
                _6069 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
            }
            float base0 = _6069;
            if (zCross > ((base0 + (float(stories) * 2.9500000476837158203125f)) + 0.25f))
            {
                break;
            }
            int wRow = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _6118 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _6118 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _6118;
            float2 localA = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            float2 localB = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int hitRow_1 = -1;
            bool hasRoom = ((cellData.w | toData.w) & 2) != 0;
            for (int off = 0; hasRoom && (off <= 2); off++)
            {
                if (off == 0)
                {
                    _6169 = wRow;
                }
                else
                {
                    if (off == 1)
                    {
                        _6176 = wRow - 1;
                    }
                    else
                    {
                        _6176 = wRow + 1;
                    }
                    _6169 = _6176;
                }
                int r_1 = _6169;
                if ((r_1 < 0) || (r_1 >= stories))
                {
                    continue;
                }
                if (cellCode0 != 0)
                {
                    int2 param_124 = cell;
                    int param_125 = r_1;
                    float2 param_126 = localA;
                    _6198 = effectiveRoomAt(param_124, param_125, param_126);
                }
                else
                {
                    _6198 = 0;
                }
                int rA = _6198;
                if (toCode0 != 0)
                {
                    int2 param_127 = to;
                    int param_128 = r_1;
                    float2 param_129 = localB;
                    _6213 = effectiveRoomAt(param_127, param_128, param_129);
                }
                else
                {
                    _6213 = 0;
                }
                int rB = _6213;
                bool _6227 = rA != rB;
                bool _6235;
                if (_6227)
                {
                    _6235 = (rA > 0) || (rB > 0);
                }
                else
                {
                    _6235 = _6227;
                }
                if (_6235)
                {
                    hitRow_1 = r_1;
                    break;
                }
            }
            if (hitRow_1 >= 0)
            {
                int botRow_1 = hitRow_1;
                while (botRow_1 > 0)
                {
                    if (cellCode0 != 0)
                    {
                        int2 param_130 = cell;
                        int param_131 = botRow_1 - 1;
                        float2 param_132 = localA;
                        _6258 = effectiveRoomAt(param_130, param_131, param_132);
                    }
                    else
                    {
                        _6258 = 0;
                    }
                    int rA_1 = _6258;
                    if (toCode0 != 0)
                    {
                        int2 param_133 = to;
                        int param_134 = botRow_1 - 1;
                        float2 param_135 = localB;
                        _6274 = effectiveRoomAt(param_133, param_134, param_135);
                    }
                    else
                    {
                        _6274 = 0;
                    }
                    int rB_1 = _6274;
                    bool _6289 = rA_1 == rB_1;
                    bool _6298;
                    if (!_6289)
                    {
                        _6298 = (rA_1 == 0) && (rB_1 == 0);
                    }
                    else
                    {
                        _6298 = _6289;
                    }
                    if (_6298)
                    {
                        break;
                    }
                    botRow_1--;
                }
                int topRow_1 = hitRow_1;
                while ((topRow_1 + 1) < stories)
                {
                    if (cellCode0 != 0)
                    {
                        int2 param_136 = cell;
                        int param_137 = topRow_1 + 1;
                        float2 param_138 = localA;
                        _6318 = effectiveRoomAt(param_136, param_137, param_138);
                    }
                    else
                    {
                        _6318 = 0;
                    }
                    int rA_2 = _6318;
                    if (toCode0 != 0)
                    {
                        int2 param_139 = to;
                        int param_140 = topRow_1 + 1;
                        float2 param_141 = localB;
                        _6334 = effectiveRoomAt(param_139, param_140, param_141);
                    }
                    else
                    {
                        _6334 = 0;
                    }
                    int rB_2 = _6334;
                    bool _6349 = rA_2 == rB_2;
                    bool _6358;
                    if (!_6349)
                    {
                        _6358 = (rA_2 == 0) && (rB_2 == 0);
                    }
                    else
                    {
                        _6358 = _6349;
                    }
                    if (_6358)
                    {
                        break;
                    }
                    topRow_1++;
                }
                int2 param_142 = to;
                int param_143 = botRow_1;
                float param_144 = base0 + (float(botRow_1) * 2.9500000476837158203125f);
                int2 param_145 = cell;
                int param_146 = botRow_1;
                float param_147 = floorAt(param_142, param_143, param_144);
                float wallBot_1 = floorAt(param_145, param_146, param_147);
                int2 param_148 = to;
                int param_149 = topRow_1;
                float param_150 = base0 + (float(topRow_1) * 2.9500000476837158203125f);
                int2 param_151 = cell;
                int param_152 = topRow_1;
                float param_153 = floorAt(param_148, param_149, param_150);
                float wallTop_1 = floorAt(param_151, param_152, param_153) + 2.9500000476837158203125f;
                float topClearO = 1.0f - smoothstep(wallTop_1 - max(topGuard, 0.1599999964237213134765625f), wallTop_1 - 0.02999999932944774627685546875f, here.z);
                if (topClearO > 0.001000000047497451305389404296875f)
                {
                    float pen_1 = min((0.04500000178813934326171875f * t) + 0.0350000001490116119384765625f, 0.5f);
                    float wallV_1 = (topClearO * smoothstep(wallBot_1 - 0.039999999105930328369140625f, wallBot_1 + 0.039999999105930328369140625f, zCross)) * (1.0f - smoothstep(wallTop_1 - (0.25f * pen_1), wallTop_1 + (0.75f * pen_1), zCross));
                    float winOpen_1 = 0.0f;
                    int winRow_1 = clamp(int(floor(((zCross - base0) + 0.00999999977648258209228515625f) / 2.9500000476837158203125f)), botRow_1, topRow_1);
                    int2 param_154 = cell;
                    int2 param_155 = to;
                    int param_156 = winRow_1;
                    int2 param_157 = maskTexSize;
                    int param_158 = maskBandH;
                    int param_159 = stories;
                    if (windowEdge(param_154, param_155, param_156, param_157, param_158, param_159))
                    {
                        int2 param_160 = to;
                        int param_161 = winRow_1;
                        float param_162 = base0 + (float(winRow_1) * 2.9500000476837158203125f);
                        int2 param_163 = cell;
                        int param_164 = winRow_1;
                        float param_165 = floorAt(param_160, param_161, param_162);
                        float winFloor_1 = floorAt(param_163, param_164, param_165);
                        float relH_1 = zCross - winFloor_1;
                        if (alongX)
                        {
                            _6493 = crossing.y;
                        }
                        else
                        {
                            _6493 = crossing.x;
                        }
                        float along_1 = frac(_6493);
                        float wPen_1 = (0.039999999105930328369140625f * t) + 0.039999999105930328369140625f;
                        winOpen_1 = ((smoothstep(0.75f - wPen_1, 0.75f + wPen_1, relH_1) * (1.0f - smoothstep(2.349999904632568359375f - wPen_1, 2.349999904632568359375f + wPen_1, relH_1))) * smoothstep(0.100000001490116119384765625f - wPen_1, 0.100000001490116119384765625f + wPen_1, along_1)) * smoothstep(0.100000001490116119384765625f - wPen_1, 0.100000001490116119384765625f + wPen_1, 1.0f - along_1);
                    }
                    float distFade_1 = 1.0f - smoothstep(maxReachH * 0.86000001430511474609375f, maxReachH, t);
                    float occ_1 = (wallV_1 * (1.0f - winOpen_1)) * distFade_1;
                    float prevVis_1 = vis;
                    vis = min(vis, 1.0f - occ_1);
                    float dVis_1 = max(0.0f, prevVis_1 - vis);
                    wallOccTSum += (dVis_1 * (t * invAcross));
                    wallOccW += dVis_1;
                    winHit = max(winHit, (winOpen_1 * wallV_1) * distFade_1);
                    if (vis <= 0.00999999977648258209228515625f)
                    {
                        break;
                    }
                }
            }
        }
        cell = to;
        cellData = toData;
        tPrev = t;
        if (alongX)
        {
            next.x += delta.x;
        }
        else
        {
            next.y += delta.y;
        }
    }
    float _6610;
    if (wallOccW > 9.9999997473787516355514526367188e-05f)
    {
        _6610 = wallOccTSum / wallOccW;
    }
    else
    {
        _6610 = 0.0f;
    }
    return float3(vis, winHit * vis, _6610);
}

void clipAxisSlab(float orig, float dir, float lo, float hi, inout float tEnter, inout float tExit)
{
    if (abs(dir) < 9.9999999747524270787835121154785e-07f)
    {
        if ((orig < lo) || (orig > hi))
        {
            tEnter = 1000000.0f;
            tExit = -1000000.0f;
        }
        return;
    }
    float invD = 1.0f / dir;
    float a = (lo - orig) * invD;
    float b = (hi - orig) * invD;
    tEnter = max(tEnter, min(a, b));
    tExit = min(tExit, max(a, b));
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

int2 casterCell(float2 pixel, float2 size)
{
    return clamp(int2(pixel * (float2(128.0f, 64.0f) / size)), int2(0, 0), int2(127, 63));
}

float rayStepOf(float relT, float dtBase, float sCap, float relTCap)
{
    if (relT <= 0.0f)
    {
        return 0.0f;
    }
    float _8763;
    if (relT <= relTCap)
    {
        _8763 = log(1.0f + ((0.03599999845027923583984375f * relT) / dtBase)) / 0.03599999845027923583984375f;
    }
    else
    {
        _8763 = sCap + ((relT - relTCap) / 0.20000000298023223876953125f);
    }
    return _8763;
}

float rayRelT(float s, float dtBase, float sCap, float relTCap)
{
    float _8734;
    if (s <= sCap)
    {
        _8734 = (dtBase / 0.03599999845027923583984375f) * (exp(0.03599999845027923583984375f * s) - 1.0f);
    }
    else
    {
        _8734 = relTCap + (0.20000000298023223876953125f * (s - sCap));
    }
    return _8734;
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

float canopyBlockedTexel(int4 data, int slabMask16, bool hasBand1, float canopyClearZ, float qPrevZ, float qZ, float pen, float smoothRoofTop)
{
    bool _2306 = data.w == 0;
    bool _2314;
    if (!_2306)
    {
        _2314 = data.w == 255;
    }
    else
    {
        _2314 = _2306;
    }
    if (_2314)
    {
        return 0.0f;
    }
    bool hasCeil1 = (data.x & 32) != 0;
    bool hasAnyUpper = (data.x & 64) != 0;
    bool _2333 = (!hasCeil1) && (!hasAnyUpper);
    bool _2339;
    if (_2333)
    {
        _2339 = data.w <= 1;
    }
    else
    {
        _2339 = _2333;
    }
    if (_2339)
    {
        return 0.0f;
    }
    float qBase = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    float prevRel = qPrevZ - qBase;
    float curRel = qZ - qBase;
    float topScale = hasBand1 ? 4.0f : 8.0f;
    float _2369;
    if (data.w >= 2)
    {
        float _2374;
        if (smoothRoofTop >= 0.0f)
        {
            _2374 = smoothRoofTop;
        }
        else
        {
            _2374 = float(data.w - 2) / topScale;
        }
        _2369 = _2374;
    }
    else
    {
        _2369 = -1.0f;
    }
    float canopyTop = _2369;
    float botPen = min(pen, 0.14000000059604644775390625f);
    float topPen = min(pen, 0.62000000476837158203125f);
    if (prevRel > ((max(canopyTop, 2.9500000476837158203125f) + 0.3499999940395355224609375f) + (0.64999997615814208984375f * topPen)))
    {
        return 0.0f;
    }
    float occ = 0.0f;
    float clear1 = 1.0f - smoothstep(2.730000019073486328125f, 2.8900001049041748046875f, canopyClearZ);
    if (hasCeil1 && (clear1 > 0.001000000047497451305389404296875f))
    {
        float top1 = max(canopyTop, 3.13000011444091796875f);
        occ = max(occ, (clear1 * smoothstep(2.849999904632568359375f - botPen, 2.849999904632568359375f + botPen, curRel)) * (1.0f - smoothstep(top1 - (0.3499999940395355224609375f * topPen), top1 + (0.64999997615814208984375f * topPen), prevRel)));
    }
    int topUpperStory = 1;
    int _2449;
    if (hasBand1)
    {
        _2449 = slabMask16 & 65534;
    }
    else
    {
        int _2457;
        if (hasAnyUpper)
        {
            _2457 = (data.x & 28) | 2;
        }
        else
        {
            _2457 = 0;
        }
        _2449 = _2457;
    }
    int upperBits = _2449;
    while (upperBits != 0)
    {
        int k = firstbitlow(upperBits) + 1;
        upperBits &= (upperBits - 1);
        topUpperStory = k;
        float slabH = float(k) * 2.9500000476837158203125f;
        float clearK = 1.0f - smoothstep(slabH - 0.2199999988079071044921875f, slabH - 0.0599999986588954925537109375f, canopyClearZ);
        if (clearK > 0.001000000047497451305389404296875f)
        {
            float prevH = float(k - 1) * 2.9500000476837158203125f;
            float botK = lerp(prevH - 0.100000001490116119384765625f, slabH - 0.100000001490116119384765625f, smoothstep(prevH - 0.2199999988079071044921875f, prevH - 0.0599999986588954925537109375f, canopyClearZ));
            float topK = max(canopyTop, slabH + 0.180000007152557373046875f);
            occ = max(occ, (clearK * smoothstep(botK - botPen, botK + botPen, curRel)) * (1.0f - smoothstep(topK - (0.3499999940395355224609375f * topPen), topK + (0.64999997615814208984375f * topPen), prevRel)));
        }
    }
    if (canopyTop >= 2.900000095367431640625f)
    {
        float roofStories = max(floor((canopyTop + 0.0500000007450580596923828125f) / 2.9500000476837158203125f), 1.0f);
        float _2562;
        if (hasCeil1 || hasAnyUpper)
        {
            _2562 = min(roofStories, float(topUpperStory));
        }
        else
        {
            _2562 = roofStories;
        }
        float eaveStories = _2562;
        float eaveBase = eaveStories * 2.9500000476837158203125f;
        float clearE = 1.0f - smoothstep(eaveBase - 0.2199999988079071044921875f, eaveBase - 0.0599999986588954925537109375f, canopyClearZ);
        if (clearE > 0.001000000047497451305389404296875f)
        {
            float topR = max(canopyTop, eaveBase + 0.180000007152557373046875f);
            occ = max(occ, (clearE * smoothstep((eaveBase - 0.14000000059604644775390625f) - botPen, (eaveBase - 0.14000000059604644775390625f) + botPen, curRel)) * (1.0f - smoothstep(topR - (0.3499999940395355224609375f * topPen), topR + (0.64999997615814208984375f * topPen), prevRel)));
        }
    }
    return occ;
}

float canopyOcclusionAt(float2 _point, float canopyClearZ, float qPrevZ, float qZ, float pen)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2633;
    if (orientation == 1)
    {
        _2633 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2647;
        if (orientation == 2)
        {
            _2647 = size - _point;
        }
        else
        {
            float2 _2656;
            if (orientation == 3)
            {
                _2656 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2656 = _point;
            }
            _2647 = _2656;
        }
        _2633 = _2647;
    }
    float2 source = _2633;
    bool _2674 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2682;
    if (!_2674)
    {
        _2682 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2682 = _2674;
    }
    if (_2682)
    {
        return 0.0f;
    }
    uint _2689_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2689_dummy_parameter));
    bool _2696 = mapSize.y >= (mapSize.x * 2);
    bool _2702;
    if (_2696)
    {
        _2702 = mapSize.x > 1;
    }
    else
    {
        _2702 = _2696;
    }
    bool hasBand1 = _2702;
    int2 _2705;
    if (hasBand1)
    {
        _2705 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2705 = mapSize;
    }
    int2 baseSize = _2705;
    float2 fPos = (source * (float2(baseSize) / max(size, 1.0f.xx))) - 0.5f.xx;
    int2 i0 = int2(floor(fPos));
    float2 f = frac(fPos);
    int2 maxIdx = baseSize - int2(1, 1);
    int2 p00 = clamp(i0, int2(0, 0), maxIdx);
    int2 p10 = clamp(i0 + int2(1, 0), int2(0, 0), maxIdx);
    int2 p01 = clamp(i0 + int2(0, 1), int2(0, 0), maxIdx);
    int2 p11 = clamp(i0 + int2(1, 1), int2(0, 0), maxIdx);
    int4 c00 = int4((overheadMap.Load(int3(p00, 0)) * 255.0f) + 0.5f.xxxx);
    bool _2770 = (c00.x & 128) != 0;
    bool _2776;
    if (_2770)
    {
        _2776 = all(bool2(i0.x >= int2(0, 0).x, i0.y >= int2(0, 0).y));
    }
    else
    {
        _2776 = _2770;
    }
    bool homogeneous = _2776;
    bool _2785;
    if (homogeneous)
    {
        _2785 = (c00.x & 96) == 0;
    }
    else
    {
        _2785 = homogeneous;
    }
    bool _2791;
    if (_2785)
    {
        _2791 = c00.w <= 1;
    }
    else
    {
        _2791 = _2785;
    }
    if (_2791)
    {
        return 0.0f;
    }
    int4 c10 = c00;
    int4 c01 = c00;
    int4 c11 = c00;
    if (!homogeneous)
    {
        c10 = int4((overheadMap.Load(int3(p10, 0)) * 255.0f) + 0.5f.xxxx);
        c01 = int4((overheadMap.Load(int3(p01, 0)) * 255.0f) + 0.5f.xxxx);
        c11 = int4((overheadMap.Load(int3(p11, 0)) * 255.0f) + 0.5f.xxxx);
    }
    int rUnion = ((c00.x | c10.x) | c01.x) | c11.x;
    int aMax = max(max(c00.w, c10.w), max(c01.w, c11.w));
    if (((rUnion & 96) == 0) && (aMax <= 1))
    {
        return 0.0f;
    }
    bool _2865 = c00.w != 0;
    bool _2871;
    if (_2865)
    {
        _2871 = c00.w != 255;
    }
    else
    {
        _2871 = _2865;
    }
    bool v00 = _2871;
    bool _2875 = c10.w != 0;
    bool _2881;
    if (_2875)
    {
        _2881 = c10.w != 255;
    }
    else
    {
        _2881 = _2875;
    }
    bool v10 = _2881;
    bool _2885 = c01.w != 0;
    bool _2891;
    if (_2885)
    {
        _2891 = c01.w != 255;
    }
    else
    {
        _2891 = _2885;
    }
    bool v01 = _2891;
    bool _2895 = c11.w != 0;
    bool _2901;
    if (_2895)
    {
        _2901 = c11.w != 255;
    }
    else
    {
        _2901 = _2895;
    }
    bool v11 = _2901;
    if ((((!v00) && (!v10)) && (!v01)) && (!v11))
    {
        return 0.0f;
    }
    float _2918;
    if (v00)
    {
        _2918 = float(((c00.y * 256) + c00.z) - 32768) / 256.0f;
    }
    else
    {
        float _2932;
        if (v10)
        {
            _2932 = float(((c10.y * 256) + c10.z) - 32768) / 256.0f;
        }
        else
        {
            float _2946;
            if (v01)
            {
                _2946 = float(((c01.y * 256) + c01.z) - 32768) / 256.0f;
            }
            else
            {
                _2946 = float(((c11.y * 256) + c11.z) - 32768) / 256.0f;
            }
            _2932 = _2946;
        }
        _2918 = _2932;
    }
    float refBase = _2918;
    if ((qZ - refBase) < 2.5299999713897705078125f)
    {
        return 0.0f;
    }
    float roofOcc = 0.0f;
    if (aMax >= 2)
    {
        float topScale = hasBand1 ? 4.0f : 8.0f;
        if ((qPrevZ - refBase) <= (((float(aMax - 2) / topScale) + 0.60000002384185791015625f) + min(pen, 0.62000000476837158203125f)))
        {
            float2 um = 1.0f.xx - f;
            float4 wx = float4(((um.x * um.x) * um.x) / 6.0f, (((((3.0f * f.x) * f.x) * f.x) - ((6.0f * f.x) * f.x)) + 4.0f) / 6.0f, (((((((-3.0f) * f.x) * f.x) * f.x) + ((3.0f * f.x) * f.x)) + (3.0f * f.x)) + 1.0f) / 6.0f, ((f.x * f.x) * f.x) / 6.0f);
            float4 wy = float4(((um.y * um.y) * um.y) / 6.0f, (((((3.0f * f.y) * f.y) * f.y) - ((6.0f * f.y) * f.y)) + 4.0f) / 6.0f, (((((((-3.0f) * f.y) * f.y) * f.y) + ((3.0f * f.y) * f.y)) + (3.0f * f.y)) + 1.0f) / 6.0f, ((f.y * f.y) * f.y) / 6.0f);
            float2 invM = 1.0f.xx / float2(max(mapSize, int2(1, 1)));
            int2 gTL = clamp(i0 - int2(1, 1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            int2 gTR = clamp(i0 + int2(1, -1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            int2 gBL = clamp(i0 + int2(-1, 1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            int2 gBR = clamp(i0 + int2(1, 1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            float4 qTL = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gTL) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 qTR = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gTR) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 qBL = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gBL) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 qBR = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gBR) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 vTL = step(1.5f.xxxx, qTL) * step(qTL, 254.5f.xxxx);
            float4 vTR = step(1.5f.xxxx, qTR) * step(qTR, 254.5f.xxxx);
            float4 vBL = step(1.5f.xxxx, qBL) * step(qBL, 254.5f.xxxx);
            float4 vBR = step(1.5f.xxxx, qBR) * step(qBR, 254.5f.xxxx);
            float4 wTL = vTL * float4(wx.x * wy.y, wx.y * wy.y, wx.y * wy.x, wx.x * wy.x);
            float4 wTR = vTR * float4(wx.z * wy.y, wx.w * wy.y, wx.w * wy.x, wx.z * wy.x);
            float4 wBL = vBL * float4(wx.x * wy.w, wx.y * wy.w, wx.y * wy.z, wx.x * wy.z);
            float4 wBR = vBR * float4(wx.z * wy.w, wx.w * wy.w, wx.w * wy.z, wx.z * wy.z);
            float roofW = ((dot(wTL, 1.0f.xxxx) + dot(wTR, 1.0f.xxxx)) + dot(wBL, 1.0f.xxxx)) + dot(wBR, 1.0f.xxxx);
            if (roofW > 9.9999997473787516355514526367188e-05f)
            {
                float sumTop = (((dot(wTL, qTL - 2.0f.xxxx) + dot(wTR, qTR - 2.0f.xxxx)) + dot(wBL, qBL - 2.0f.xxxx)) + dot(wBR, qBR - 2.0f.xxxx)) / topScale;
                float smoothRoofTop = sumTop / roofW;
                bool _3398 = c00.w >= 2;
                bool _3404;
                if (_3398)
                {
                    _3404 = c00.w != 255;
                }
                else
                {
                    _3404 = _3398;
                }
                int4 _3405;
                if (_3404)
                {
                    _3405 = c00;
                }
                else
                {
                    bool _3412 = c10.w >= 2;
                    bool _3418;
                    if (_3412)
                    {
                        _3418 = c10.w != 255;
                    }
                    else
                    {
                        _3418 = _3412;
                    }
                    int4 _3419;
                    if (_3418)
                    {
                        _3419 = c10;
                    }
                    else
                    {
                        bool _3426 = c01.w >= 2;
                        bool _3432;
                        if (_3426)
                        {
                            _3432 = c01.w != 255;
                        }
                        else
                        {
                            _3432 = _3426;
                        }
                        bool4 _3436 = _3432.xxxx;
                        _3419 = int4(_3436.x ? c01.x : c11.x, _3436.y ? c01.y : c11.y, _3436.z ? c01.z : c11.z, _3436.w ? c01.w : c11.w);
                    }
                    _3405 = _3419;
                }
                int4 cRef = _3405;
                int4 param = cRef;
                int param_1 = 0;
                bool param_2 = hasBand1;
                float param_3 = canopyClearZ;
                float param_4 = qPrevZ;
                float param_5 = qZ;
                float param_6 = pen;
                float param_7 = smoothRoofTop;
                roofOcc = clamp(roofW, 0.0f, 1.0f) * canopyBlockedTexel(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
            }
        }
    }
    if (((rUnion & 96) == 0) || (roofOcc >= 1.0f))
    {
        return roofOcc;
    }
    int baseMax = max(max(((c00.y * 256) + c00.z), ((c10.y * 256) + c10.z)), max(((c01.y * 256) + c01.z), ((c11.y * 256) + c11.z)));
    if ((qPrevZ - (float(baseMax - 32768) / 256.0f)) > (3.2999999523162841796875f + (0.64999997615814208984375f * min(pen, 0.62000000476837158203125f))))
    {
        return roofOcc;
    }
    int s00 = 0;
    int s10 = 0;
    int s01 = 0;
    int s11 = 0;
    bool _3523;
    if (hasBand1)
    {
        _3523 = (rUnion & 64) != 0;
    }
    else
    {
        _3523 = hasBand1;
    }
    if (_3523)
    {
        int2 bOff = int2(0, baseSize.y);
        if ((c00.x & 64) != 0)
        {
            int4 d = int4((overheadMap.Load(int3(p00 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s00 = d.z | (d.w << 8);
        }
        if ((c10.x & 64) != 0)
        {
            int4 d_1 = int4((overheadMap.Load(int3(p10 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s10 = d_1.z | (d_1.w << 8);
        }
        if ((c01.x & 64) != 0)
        {
            int4 d_2 = int4((overheadMap.Load(int3(p01 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s01 = d_2.z | (d_2.w << 8);
        }
        if ((c11.x & 64) != 0)
        {
            int4 d_3 = int4((overheadMap.Load(int3(p11 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s11 = d_3.z | (d_3.w << 8);
        }
    }
    float _3627;
    if ((c00.x & 96) != 0)
    {
        int4 param_8 = int4(c00.xyz, 1);
        int param_9 = s00;
        bool param_10 = hasBand1;
        float param_11 = canopyClearZ;
        float param_12 = qPrevZ;
        float param_13 = qZ;
        float param_14 = pen;
        float param_15 = -1.0f;
        _3627 = canopyBlockedTexel(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    }
    else
    {
        _3627 = 0.0f;
    }
    float b00 = _3627;
    float _3659;
    if ((c10.x & 96) != 0)
    {
        int4 param_16 = int4(c10.xyz, 1);
        int param_17 = s10;
        bool param_18 = hasBand1;
        float param_19 = canopyClearZ;
        float param_20 = qPrevZ;
        float param_21 = qZ;
        float param_22 = pen;
        float param_23 = -1.0f;
        _3659 = canopyBlockedTexel(param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23);
    }
    else
    {
        _3659 = 0.0f;
    }
    float b10 = _3659;
    float _3690;
    if ((c01.x & 96) != 0)
    {
        int4 param_24 = int4(c01.xyz, 1);
        int param_25 = s01;
        bool param_26 = hasBand1;
        float param_27 = canopyClearZ;
        float param_28 = qPrevZ;
        float param_29 = qZ;
        float param_30 = pen;
        float param_31 = -1.0f;
        _3690 = canopyBlockedTexel(param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31);
    }
    else
    {
        _3690 = 0.0f;
    }
    float b01 = _3690;
    float _3721;
    if ((c11.x & 96) != 0)
    {
        int4 param_32 = int4(c11.xyz, 1);
        int param_33 = s11;
        bool param_34 = hasBand1;
        float param_35 = canopyClearZ;
        float param_36 = qPrevZ;
        float param_37 = qZ;
        float param_38 = pen;
        float param_39 = -1.0f;
        _3721 = canopyBlockedTexel(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39);
    }
    else
    {
        _3721 = 0.0f;
    }
    float b11 = _3721;
    return max(roofOcc, lerp(lerp(b00, b10, f.x), lerp(b01, b11, f.x), f.y));
}

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int size, float2 lotSz, inout int2 cachedCell, inout int4 cachedBounds)
{
    bool _6671 = xy.x < (-0.449999988079071044921875f);
    bool _6678;
    if (!_6671)
    {
        _6678 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _6678 = _6671;
    }
    bool _6688;
    if (!_6678)
    {
        _6688 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _6688 = _6678;
    }
    bool _6698;
    if (!_6688)
    {
        _6698 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _6698 = _6688;
    }
    if (_6698)
    {
        return false;
    }
    float2 param = xy;
    int param_1 = size;
    int2 cell = voxelCell(param, param_1);
    int2 delta = abs(cell - cachedCell);
    bool _6715 = cachedBounds.x == 0;
    bool _6726;
    if (_6715)
    {
        _6726 = max(delta.x, delta.y) < cachedBounds.y;
    }
    else
    {
        _6726 = _6715;
    }
    if (_6726)
    {
        return false;
    }
    int2 param_2 = cell;
    int2 param_3 = cachedCell;
    int4 param_4 = cachedBounds;
    int4 _6737 = voxelColumn(param_2, param_3, param_4);
    cachedCell = param_3;
    cachedBounds = param_4;
    int4 bounds = _6737;
    bool _6742 = bounds.x == 0;
    bool _6756;
    if (!_6742)
    {
        _6756 = qMinZ > ((float(bounds.x - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _6756 = _6742;
    }
    if (_6756)
    {
        return false;
    }
    bool _6762 = bounds.y > 0;
    bool _6774;
    if (_6762)
    {
        _6774 = qMaxZ < ((float(bounds.y - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _6774 = _6762;
    }
    if (_6774)
    {
        return false;
    }
    bool _6780 = bounds.z == 0;
    bool _6792;
    if (!_6780)
    {
        _6792 = qMinZ > ((float(bounds.z - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _6792 = _6780;
    }
    if (_6792)
    {
        bool _6797 = bounds.w == 0;
        bool _6809;
        if (!_6797)
        {
            _6809 = qMaxZ < ((float(bounds.w - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _6809 = _6797;
        }
        if (_6809)
        {
            return false;
        }
    }
    return true;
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
    bool _1590 = u.x < 0.2199999988079071044921875f;
    bool _1596;
    if (_1590)
    {
        _1596 = (here & 64) != 0;
    }
    else
    {
        _1596 = _1590;
    }
    if (_1596)
    {
        return true;
    }
    bool _1603 = u.y < 0.2199999988079071044921875f;
    bool _1609;
    if (_1603)
    {
        _1609 = (here & 128) != 0;
    }
    else
    {
        _1609 = _1603;
    }
    if (_1609)
    {
        return true;
    }
    bool _1616 = u.x > 0.7799999713897705078125f;
    bool _1635;
    if (_1616)
    {
        int2 param_6 = at + int2(1, 0);
        int param_7 = 4;
        int param_8 = row;
        int2 param_9 = size;
        int param_10 = bandH;
        int param_11 = stories;
        _1635 = (maskCatFast(param_6, param_7, param_8, param_9, param_10, param_11) & 64) != 0;
    }
    else
    {
        _1635 = _1616;
    }
    if (_1635)
    {
        return true;
    }
    bool _1641 = u.y > 0.7799999713897705078125f;
    bool _1660;
    if (_1641)
    {
        int2 param_12 = at + int2(0, 1);
        int param_13 = 4;
        int param_14 = row;
        int2 param_15 = size;
        int param_16 = bandH;
        int param_17 = stories;
        _1660 = (maskCatFast(param_12, param_13, param_14, param_15, param_16, param_17) & 128) != 0;
    }
    else
    {
        _1660 = _1641;
    }
    if (_1660)
    {
        return true;
    }
    bool _1670 = abs(u.x - u.y) >= 0.2199999988079071044921875f;
    bool _1681;
    if (_1670)
    {
        _1681 = abs((u.x + u.y) - 1.0f) >= 0.2199999988079071044921875f;
    }
    else
    {
        _1681 = _1670;
    }
    if (_1681)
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
    bool _6878 = maxR < 0.5f;
    bool _6889;
    if (!_6878)
    {
        _6889 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _6889 = _6878;
    }
    if (_6889)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _6899 = (kMin - pad) < (-15.0f);
    bool _6919;
    if (!_6899)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _6919 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _6919 = _6899;
    }
    if (_6919)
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
    bool _7127 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _7137;
    if (!_7127)
    {
        _7137 = op0.x >= float(oSize.x);
    }
    else
    {
        _7137 = _7127;
    }
    bool _7146;
    if (!_7137)
    {
        _7146 = op0.y >= float(halfH);
    }
    else
    {
        _7146 = _7137;
    }
    if (_7146)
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
    bool _7234 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _7244;
    if (!_7234)
    {
        _7244 = op1.x >= float(oSize.x);
    }
    else
    {
        _7244 = _7234;
    }
    bool _7253;
    if (!_7244)
    {
        _7253 = op1.y >= float(halfH);
    }
    else
    {
        _7253 = _7244;
    }
    if (_7253)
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
    float2 _8443 = (-marginPx).xx;
    bool _8445 = any(bool2(op0Mid.x < _8443.x, op0Mid.y < _8443.y));
    bool _8457;
    if (!_8445)
    {
        _8457 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _8457 = _8445;
    }
    bool _8468;
    if (!_8457)
    {
        _8468 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _8468 = _8457;
    }
    if (_8468)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _8509 = (-marginPx).xx;
    bool _8511 = any(bool2(op1Mid.x < _8509.x, op1Mid.y < _8509.y));
    bool _8523;
    if (!_8511)
    {
        _8523 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _8523 = _8511;
    }
    bool _8534;
    if (!_8523)
    {
        _8534 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _8534 = _8523;
    }
    if (_8534)
    {
        return;
    }
    float3 halfStepQ = dQ * 0.5f;
    if (rTiles <= 0.02199999988079071044921875f)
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
    float3 off0 = (uScaled * 0.1599999964237213134765625f) + (vScaled * 0.36000001430511474609375f);
    float3 off1 = ((-uScaled) * 0.579999983310699462890625f) + (vScaled * 0.300000011920928955078125f);
    float3 off2 = ((-uScaled) * 0.439999997615814208984375f) - (vScaled * 0.680000007152557373046875f);
    float3 off3 = (uScaled * 0.86000001430511474609375f) + (vScaled * 0.0199999995529651641845703125f);
    float3 _8631[4] = { off0, off1, off2, off3 };
    float3 offsets[4] = _8631;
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
        float4 _8680 = min(laneLit, (1.0f - occ).xxxx);
        int4 _8683 = i.xxxx;
        bool4 _8684 = bool4(int4(0, 1, 2, 3).x == _8683.x, int4(0, 1, 2, 3).y == _8683.y, int4(0, 1, 2, 3).z == _8683.z, int4(0, 1, 2, 3).w == _8683.w);
        laneLit = float4(_8684.x ? _8680.x : laneLit.x, _8684.y ? _8680.y : laneLit.y, _8684.z ? _8680.z : laneLit.z, _8684.w ? _8680.w : laneLit.w);
    }
}

float sceneryShellOcc(float2 sp, float2 scSize, float key, float shellDepth, float frontSoft)
{
    bool _7906 = any(bool2(sp.x < 1.0f.xx.x, sp.y < 1.0f.xx.y));
    bool _7916;
    if (!_7906)
    {
        float2 _7913 = scSize - 1.0f.xx;
        _7916 = any(bool2(sp.x >= _7913.x, sp.y >= _7913.y));
    }
    else
    {
        _7916 = _7906;
    }
    if (_7916)
    {
        return 0.0f;
    }
    float4 wFront = sceneryDepthMap.GatherRed(_sceneryDepthMap_sampler, sp / scSize);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float2 f = frac(sp - 0.5f.xx);
    float backSoft = max(0.180000007152557373046875f, 0.449999988079071044921875f * shellDepth);
    float4 vFront = step(wFront, 0.99989998340606689453125f.xxxx);
    float4 bFront = ((0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx;
    float4 shl = (vFront * clamp((bFront + (0.550000011920928955078125f * frontSoft).xxxx) / frontSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx)) * clamp((shellDepth.xxxx - bFront) / backSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx);
    return lerp(lerp(shl.w, shl.z, f.x), lerp(shl.x, shl.y, f.x), f.y);
}

void stepSceneryCone4(float3 qMid, float3 dQ, float3 rotU, float3 rotV, float rTiles, float shellDepth, float frontSoft, float distFade, float2 scSize, inout int2 emptyBlock, inout float4 laneLit)
{
    float scScale = ambient_sceneryShadowView.z;
    float3 param = qMid;
    float2 spMid = ambient_sceneryShadowView.xy + (sceneOf(param) * scScale);
    float marginPx = (((rTiles * 42.0f) + 3.0f) * scScale) + 2.0f;
    float2 _8032 = (-marginPx).xx;
    bool _8034 = any(bool2(spMid.x < _8032.x, spMid.y < _8032.y));
    bool _8045;
    if (!_8034)
    {
        float2 _8042 = scSize + marginPx.xx;
        _8045 = any(bool2(spMid.x >= _8042.x, spMid.y >= _8042.y));
    }
    else
    {
        _8045 = _8034;
    }
    if (_8045)
    {
        return;
    }
    int2 block = int2(clamp(spMid, 0.0f.xx, scSize - 1.0f.xx)) / int2(16, 16);
    if (all(bool2(block.x == emptyBlock.x, block.y == emptyBlock.y)))
    {
        return;
    }
    if (sceneryCoverageMap.Load(int3(block, 0)).x == 0.0f)
    {
        emptyBlock = block;
        return;
    }
    float kMid = (qMid.x + qMid.y) + (0.800000011920928955078125f * qMid.z);
    float dkHalf = 0.5f * abs((dQ.x + dQ.y) + (0.800000011920928955078125f * dQ.z));
    float effFront = frontSoft + dkHalf;
    float effShell = shellDepth + dkHalf;
    if (rTiles <= 0.02199999988079071044921875f)
    {
        if (max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w)) > 0.006000000052154064178466796875f)
        {
            float2 param_1 = spMid;
            float2 param_2 = scSize;
            float param_3 = kMid;
            float param_4 = effShell;
            float param_5 = effFront;
            float occC = sceneryShellOcc(param_1, param_2, param_3, param_4, param_5) * distFade;
            laneLit = min(laneLit, (1.0f - occC).xxxx);
        }
        return;
    }
    float3 uScaled = rotU * rTiles;
    float3 vScaled = rotV * rTiles;
    float3 off0 = (uScaled * 0.1599999964237213134765625f) + (vScaled * 0.36000001430511474609375f);
    float3 off1 = ((-uScaled) * 0.579999983310699462890625f) + (vScaled * 0.300000011920928955078125f);
    float3 off2 = ((-uScaled) * 0.439999997615814208984375f) - (vScaled * 0.680000007152557373046875f);
    float3 off3 = (uScaled * 0.86000001430511474609375f) + (vScaled * 0.0199999995529651641845703125f);
    if (laneLit.x > 0.006000000052154064178466796875f)
    {
        float2 sp0 = spMid + (float2(32.0f * (off0.x - off0.y), (16.0f * (off0.x + off0.y)) - (40.0f * off0.z)) * scScale);
        float2 param_6 = sp0;
        float2 param_7 = scSize;
        float param_8 = ((kMid + off0.x) + off0.y) + (0.800000011920928955078125f * off0.z);
        float param_9 = effShell;
        float param_10 = effFront;
        float occ0 = sceneryShellOcc(param_6, param_7, param_8, param_9, param_10) * distFade;
        laneLit.x = min(laneLit.x, 1.0f - occ0);
    }
    if (laneLit.y > 0.006000000052154064178466796875f)
    {
        float2 sp1 = spMid + (float2(32.0f * (off1.x - off1.y), (16.0f * (off1.x + off1.y)) - (40.0f * off1.z)) * scScale);
        float2 param_11 = sp1;
        float2 param_12 = scSize;
        float param_13 = ((kMid + off1.x) + off1.y) + (0.800000011920928955078125f * off1.z);
        float param_14 = effShell;
        float param_15 = effFront;
        float occ1 = sceneryShellOcc(param_11, param_12, param_13, param_14, param_15) * distFade;
        laneLit.y = min(laneLit.y, 1.0f - occ1);
    }
    if (laneLit.z > 0.006000000052154064178466796875f)
    {
        float2 sp2 = spMid + (float2(32.0f * (off2.x - off2.y), (16.0f * (off2.x + off2.y)) - (40.0f * off2.z)) * scScale);
        float2 param_16 = sp2;
        float2 param_17 = scSize;
        float param_18 = ((kMid + off2.x) + off2.y) + (0.800000011920928955078125f * off2.z);
        float param_19 = effShell;
        float param_20 = effFront;
        float occ2 = sceneryShellOcc(param_16, param_17, param_18, param_19, param_20) * distFade;
        laneLit.z = min(laneLit.z, 1.0f - occ2);
    }
    if (laneLit.w > 0.006000000052154064178466796875f)
    {
        float2 sp3 = spMid + (float2(32.0f * (off3.x - off3.y), (16.0f * (off3.x + off3.y)) - (40.0f * off3.z)) * scScale);
        float2 param_21 = sp3;
        float2 param_22 = scSize;
        float param_23 = ((kMid + off3.x) + off3.y) + (0.800000011920928955078125f * off3.z);
        float param_24 = effShell;
        float param_25 = effFront;
        float occ3 = sceneryShellOcc(param_21, param_22, param_23, param_24, param_25) * distFade;
        laneLit.w = min(laneLit.w, 1.0f - occ3);
    }
}

bool coversCaster(float2 pixel, float2 size)
{
    float2 param = pixel;
    float2 param_1 = size;
    int2 cell = casterCell(param, param_1);
    return (ambient_casterRows[cell.y][cell.x >> 5] & (1u << uint(cell.x & 31))) != 0u;
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _7559 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _7569;
    if (!_7559)
    {
        float2 _7566 = wSize - 0.5f.xx;
        _7569 = any(bool2(wp.x >= _7566.x, wp.y >= _7566.y));
    }
    else
    {
        _7569 = _7559;
    }
    if (_7569)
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

void stepSimCone2(float3 qMid, float3 dQ, float pad, float rPx, float2 simOffUnit, float distFade, float2 wSize, inout float2 simLaneLit)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return;
    }
    float2 sceneMid = float2(32.0f * (qMid.x - qMid.y), (16.0f * (qMid.x + qMid.y)) - (40.0f * qMid.z)) + ambient_frame.xy;
    float2 wpMid = ambient_shadowView.xy + (sceneMid * ambient_shadowView.z);
    float rBound = (0.64999997615814208984375f * rPx) + 2.0f;
    bool _7718 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _7729;
    if (!_7718)
    {
        _7729 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _7729 = _7718;
    }
    bool _7740;
    if (!_7729)
    {
        _7740 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _7740 = _7729;
    }
    bool _7751;
    if (!_7740)
    {
        _7751 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _7751 = _7740;
    }
    if (_7751)
    {
        return;
    }
    bool _7758 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _7768;
    if (!_7758)
    {
        float2 _7765 = wSize + 3.0f.xx;
        _7768 = any(bool2(wpMid.x >= _7765.x, wpMid.y >= _7765.y));
    }
    else
    {
        _7768 = _7758;
    }
    if (_7768)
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
    if (rPx <= 0.75f)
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
    float2 off = simOffUnit * (0.579999983310699462890625f * rPx);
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

float3 sunMarchFast(float3 here, float3 snowOffset, float start, float canopyClearZ, float selfSimGuard, float scenerySelfGuard, float ignPhase, float ignAngle, int2 vSize, int stories)
{
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _8796_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8796_dummy_parameter)));
    uint _8801_dummy_parameter;
    float2 scSize = float2(int2(spvTextureSize(sceneryDepthMap, uint(0), _8801_dummy_parameter)));
    bool _8806 = ambient_sceneryShadowView.w > 0.5f;
    bool _8812;
    if (_8806)
    {
        _8812 = scSize.x > 1.5f;
    }
    else
    {
        _8812 = _8806;
    }
    bool hasScenery = _8812;
    uint _8816_dummy_parameter;
    bool hasOverhead = int2(spvTextureSize(overheadMap, uint(0), _8816_dummy_parameter)).x > 1;
    int _8821;
    if (hasVoxels)
    {
        int2 param = vSize;
        _8821 = voxelAoRows(param);
    }
    else
    {
        _8821 = 1;
    }
    int vAoRows = _8821;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    uint _8840_dummy_parameter;
    int columnSize = int2(spvTextureSize(contactMap, uint(0), _8840_dummy_parameter)).x;
    bool hasColBounds = hasVoxels && (columnSize > 1);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 sLotSz = max(ambient_drift.zw, 1.0f.xx);
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _8873;
    if ((orient & 1) == 0)
    {
        _8873 = ambient_drift.zw;
    }
    else
    {
        _8873 = ambient_drift.wz;
    }
    float2 camLotSz = max(_8873, 1.0f.xx);
    uint _8888_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8888_dummy_parameter));
    int2 param_1 = mSize;
    int mBandH = indoorBandH(param_1);
    float3 sunDir = ambient_sunLot.xyz;
    float2 sunProj = float2(32.0f * (sunDir.x - sunDir.y), (16.0f * (sunDir.x + sunDir.y)) - (40.0f * sunDir.z));
    float projLen = length(sunProj);
    float2 _8921;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8921 = sunProj / projLen.xx;
    }
    else
    {
        _8921 = float2(1.0f, 0.0f);
    }
    float2 sunDirPx = _8921;
    float2 sunPerp = float2(-sunDirPx.y, sunDirPx.x);
    float maxCasterH = max(10.5f, (float(stories) * 2.9500000476837158203125f) + 4.599999904632568359375f);
    float maxVoxelH = (float(stories) * 2.9500000476837158203125f) + 3.7999999523162841796875f;
    float maxSimH = (float(stories) * 2.9500000476837158203125f) + 2.400000095367431640625f;
    float minCanopyZ = (ambient_contact.w + 2.9500000476837158203125f) - 0.449999988079071044921875f;
    float maxReach = ambient_sunLot.w + 0.20000000298023223876953125f;
    float maxT = min(maxReach, maxCasterH / max(sunDir.z, 0.14000000059604644775390625f));
    if (maxT <= (start + 0.00999999977648258209228515625f))
    {
        return float3(1.0f, 1.0f, 0.0f);
    }
    float marginLo = (-ambient_frame.w) + (1.0f / max(ambient_frame.z, 1.0f));
    float2 marginHi = (camLotSz + ambient_frame.w.xx) - (1.0f / max(ambient_frame.z, 1.0f)).xx;
    float lotEnter = start;
    float lotExit = maxT;
    float param_2 = here.x;
    float param_3 = sunDir.x;
    float param_4 = marginLo;
    float param_5 = marginHi.x;
    float param_6 = lotEnter;
    float param_7 = lotExit;
    clipAxisSlab(param_2, param_3, param_4, param_5, param_6, param_7);
    lotEnter = param_6;
    lotExit = param_7;
    float param_8 = here.y;
    float param_9 = sunDir.y;
    float param_10 = marginLo;
    float param_11 = marginHi.y;
    float param_12 = lotEnter;
    float param_13 = lotExit;
    clipAxisSlab(param_8, param_9, param_10, param_11, param_12, param_13);
    lotEnter = param_12;
    lotExit = param_13;
    bool hitsLotRegion = lotEnter < (lotExit - 0.00999999977648258209228515625f);
    float2 tVox = float2(1000000.0f, -1000000.0f);
    bool _9052 = hitsLotRegion && hasVoxels;
    bool _9060;
    if (_9052)
    {
        _9060 = ambient_voxShadowBounds.x <= ambient_voxShadowBounds.z;
    }
    else
    {
        _9060 = _9052;
    }
    bool _9069;
    if (_9060)
    {
        _9069 = ambient_casterZBounds.x <= ambient_casterZBounds.y;
    }
    else
    {
        _9069 = _9060;
    }
    if (_9069)
    {
        float ve = lotEnter;
        float vx = min(lotExit, (maxVoxelH + 0.25f) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
        float param_14 = here.x;
        float param_15 = sunDir.x;
        float param_16 = ambient_voxShadowBounds.x;
        float param_17 = ambient_voxShadowBounds.z;
        float param_18 = ve;
        float param_19 = vx;
        clipAxisSlab(param_14, param_15, param_16, param_17, param_18, param_19);
        ve = param_18;
        vx = param_19;
        float param_20 = here.y;
        float param_21 = sunDir.y;
        float param_22 = ambient_voxShadowBounds.y;
        float param_23 = ambient_voxShadowBounds.w;
        float param_24 = ve;
        float param_25 = vx;
        clipAxisSlab(param_20, param_21, param_22, param_23, param_24, param_25);
        ve = param_24;
        vx = param_25;
        float param_26 = here.z;
        float param_27 = sunDir.z;
        float param_28 = ambient_casterZBounds.x;
        float param_29 = ambient_casterZBounds.y;
        float param_30 = ve;
        float param_31 = vx;
        clipAxisSlab(param_26, param_27, param_28, param_29, param_30, param_31);
        ve = param_30;
        vx = param_31;
        if (ve <= vx)
        {
            tVox = float2(ve, vx);
        }
    }
    float2 tRoof = float2(1000000.0f, -1000000.0f);
    bool _9151 = hitsLotRegion && hasOverhead;
    bool _9160;
    if (_9151)
    {
        _9160 = ambient_roofShadowBounds.x <= ambient_roofShadowBounds.z;
    }
    else
    {
        _9160 = _9151;
    }
    bool _9168;
    if (_9160)
    {
        _9168 = ambient_casterZBounds.z <= ambient_casterZBounds.w;
    }
    else
    {
        _9168 = _9160;
    }
    if (_9168)
    {
        float re = lotEnter;
        float rx = lotExit;
        float param_32 = here.x;
        float param_33 = sunDir.x;
        float param_34 = ambient_roofShadowBounds.x;
        float param_35 = ambient_roofShadowBounds.z;
        float param_36 = re;
        float param_37 = rx;
        clipAxisSlab(param_32, param_33, param_34, param_35, param_36, param_37);
        re = param_36;
        rx = param_37;
        float param_38 = here.y;
        float param_39 = sunDir.y;
        float param_40 = ambient_roofShadowBounds.y;
        float param_41 = ambient_roofShadowBounds.w;
        float param_42 = re;
        float param_43 = rx;
        clipAxisSlab(param_38, param_39, param_40, param_41, param_42, param_43);
        re = param_42;
        rx = param_43;
        float param_44 = here.z;
        float param_45 = sunDir.z;
        float param_46 = max(minCanopyZ, ambient_casterZBounds.z);
        float param_47 = ambient_casterZBounds.w;
        float param_48 = re;
        float param_49 = rx;
        clipAxisSlab(param_44, param_45, param_46, param_47, param_48, param_49);
        re = param_48;
        rx = param_49;
        if (re <= rx)
        {
            tRoof = float2(re, rx);
        }
    }
    float wScale = max(ambient_shadowView.z, 0.5f);
    bool _9253;
    if (hitsLotRegion)
    {
        _9253 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _9253 = hitsLotRegion;
    }
    bool _9261;
    if (_9253)
    {
        _9261 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _9261 = _9253;
    }
    bool hasAnyDynSims = _9261;
    float2 tSim = float2(1000000.0f, -1000000.0f);
    bool crossCaster = false;
    if (hasAnyDynSims)
    {
        float se = max(lotEnter, selfSimGuard - 0.180000007152557373046875f);
        float sx = min(lotExit, (maxSimH + 0.25f) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
        float3 param_50 = here;
        float2 wpOrig = ambient_shadowView.xy + (sceneOf(param_50) * ambient_shadowView.z);
        float2 wpDir = sunProj * ambient_shadowView.z;
        float simPad = ((1.60000002384185791015625f * wScale) + (0.25f * length(wpDir))) + 4.0f;
        float param_51 = wpOrig.x;
        float param_52 = wpDir.x;
        float param_53 = ambient_dynShadowBounds.x - simPad;
        float param_54 = ambient_dynShadowBounds.z + simPad;
        float param_55 = se;
        float param_56 = sx;
        clipAxisSlab(param_51, param_52, param_53, param_54, param_55, param_56);
        se = param_55;
        sx = param_56;
        float param_57 = wpOrig.y;
        float param_58 = wpDir.y;
        float param_59 = ambient_dynShadowBounds.y - simPad;
        float param_60 = ambient_dynShadowBounds.w + simPad;
        float param_61 = se;
        float param_62 = sx;
        clipAxisSlab(param_57, param_58, param_59, param_60, param_61, param_62);
        se = param_61;
        sx = param_62;
        float2 param_63 = wpOrig;
        float2 param_64 = wSize;
        int2 cell = casterCell(param_63, param_64);
        crossCaster = (ambient_rayRows[cell.y][cell.x >> 5] & (1u << uint(cell.x & 31))) != 0u;
        if (se <= sx)
        {
            tSim = float2(se, sx);
        }
    }
    float2 tScn = float2(1000000.0f, -1000000.0f);
    float2 tCore = float2(1000000.0f, -1000000.0f);
    if (hasScenery)
    {
        float sce = max(start, scenerySelfGuard);
        float scx = min(maxT, 7.19999980926513671875f / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
        float3 param_65 = here;
        float2 scOrig = ambient_sceneryShadowView.xy + (sceneOf(param_65) * ambient_sceneryShadowView.z);
        float2 scDir = sunProj * ambient_sceneryShadowView.z;
        float scPad = 14.0f;
        float param_66 = scOrig.x;
        float param_67 = scDir.x;
        float param_68 = -scPad;
        float param_69 = scSize.x + scPad;
        float param_70 = sce;
        float param_71 = scx;
        clipAxisSlab(param_66, param_67, param_68, param_69, param_70, param_71);
        sce = param_70;
        scx = param_71;
        float param_72 = scOrig.y;
        float param_73 = scDir.y;
        float param_74 = -scPad;
        float param_75 = scSize.y + scPad;
        float param_76 = sce;
        float param_77 = scx;
        clipAxisSlab(param_72, param_73, param_74, param_75, param_76, param_77);
        sce = param_76;
        scx = param_77;
        if (sce <= scx)
        {
            tScn = float2(sce, scx);
        }
        bool _9468 = camLotSz.x > 4.5f;
        bool _9474;
        if (_9468)
        {
            _9474 = camLotSz.y > 4.5f;
        }
        else
        {
            _9474 = _9468;
        }
        if (_9474)
        {
            float ce = start;
            float cx = maxT;
            float param_78 = here.x;
            float param_79 = sunDir.x;
            float param_80 = 2.2000000476837158203125f;
            float param_81 = camLotSz.x - 2.2000000476837158203125f;
            float param_82 = ce;
            float param_83 = cx;
            clipAxisSlab(param_78, param_79, param_80, param_81, param_82, param_83);
            ce = param_82;
            cx = param_83;
            float param_84 = here.y;
            float param_85 = sunDir.y;
            float param_86 = 2.2000000476837158203125f;
            float param_87 = camLotSz.y - 2.2000000476837158203125f;
            float param_88 = ce;
            float param_89 = cx;
            clipAxisSlab(param_84, param_85, param_86, param_87, param_88, param_89);
            ce = param_88;
            cx = param_89;
            if (ce <= cx)
            {
                tCore = float2(ce, cx);
            }
        }
    }
    float _9532;
    if (tVox.x <= tVox.y)
    {
        _9532 = tVox.x;
    }
    else
    {
        _9532 = 1000000.0f;
    }
    float _9544;
    if (tRoof.x <= tRoof.y)
    {
        _9544 = tRoof.x;
    }
    else
    {
        _9544 = 1000000.0f;
    }
    float _9557;
    if (tSim.x <= tSim.y)
    {
        _9557 = tSim.x;
    }
    else
    {
        _9557 = 1000000.0f;
    }
    float _9569;
    if (tScn.x <= tScn.y)
    {
        _9569 = tScn.x;
    }
    else
    {
        _9569 = 1000000.0f;
    }
    float tEnter = min(min(_9532, _9544), min(_9557, _9569));
    float _9584;
    if (tVox.x <= tVox.y)
    {
        _9584 = tVox.y;
    }
    else
    {
        _9584 = -1000000.0f;
    }
    float _9596;
    if (tRoof.x <= tRoof.y)
    {
        _9596 = tRoof.y;
    }
    else
    {
        _9596 = -1000000.0f;
    }
    float _9609;
    if (tSim.x <= tSim.y)
    {
        _9609 = tSim.y;
    }
    else
    {
        _9609 = -1000000.0f;
    }
    float _9621;
    if (tScn.x <= tScn.y)
    {
        _9621 = tScn.y;
    }
    else
    {
        _9621 = -1000000.0f;
    }
    float tExit = max(max(_9584, _9596), max(_9609, _9621));
    float2 casterRange = tSim;
    if (!crossCaster)
    {
        tSim = float2(1000000.0f, -1000000.0f);
    }
    if (tEnter > tExit)
    {
        return float3(1.0f, 1.0f, 0.0f);
    }
    float dtBase = clamp(1.32000005245208740234375f / max(projLen, 20.0f), 0.048000000417232513427734375f, 0.0579999983310699462890625f);
    float sCap = log(0.20000000298023223876953125f / dtBase) / 0.03599999845027923583984375f;
    float relTCap = (0.20000000298023223876953125f - dtBase) / 0.03599999845027923583984375f;
    float param_90 = tEnter - start;
    float param_91 = dtBase;
    float param_92 = sCap;
    float param_93 = relTCap;
    int iStart = max(0, int(floor(rayStepOf(param_90, param_91, param_92, param_93))));
    float param_94 = tExit - start;
    float param_95 = dtBase;
    float param_96 = sCap;
    float param_97 = relTCap;
    int iEnd = min(168, (int(ceil(rayStepOf(param_94, param_95, param_96, param_97))) + 1));
    if (iStart >= iEnd)
    {
        return float3(1.0f, 1.0f, 0.0f);
    }
    float sunChebRate = max(max(abs(sunDir.x), abs(sunDir.y)), 9.9999997473787516355514526367188e-05f);
    float3 sunDir3 = normalize(sunDir);
    bool3 _9716 = (abs(sunDir3.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_9716.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _9716.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _9716.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 baseU = normalize(cross(sunDir3, refAxis));
    float3 baseV = cross(sunDir3, baseU);
    float phi = ignAngle * 6.283185482025146484375f;
    float cPhi = cos(phi);
    float sPhi = sin(phi);
    float3 rotU = (baseU * cPhi) + (baseV * sPhi);
    float3 rotV = ((-baseU) * sPhi) + (baseV * cPhi);
    float2 simOffUnit = normalize((sunPerp * cPhi) + (sunDirPx * (0.3499999940395355224609375f * sPhi)));
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float roofLit = 1.0f;
    float blockerTSum = 0.0f;
    float blockerW = 0.0f;
    int2 prevWinCell = int2(-99999, -99999);
    int2 emptySceneryBlock = int2(-1, -1);
    int2 cachedColumn = int2(-1, -1);
    int4 cachedBounds = int4(0, 0, 0, 0);
    int4 cachedCell = int4(0, 0, 0, 0);
    int _10564;
    float _10585;
    float _10737;
    for (int i = iStart; i < iEnd; i++)
    {
        float param_98 = float(i);
        float param_99 = dtBase;
        float param_100 = sCap;
        float param_101 = relTCap;
        float t = start + rayRelT(param_98, param_99, param_100, param_101);
        if (t >= tExit)
        {
            break;
        }
        float param_102 = float(i + 1);
        float param_103 = dtBase;
        float param_104 = sCap;
        float param_105 = relTCap;
        float tNext = min(start + rayRelT(param_102, param_103, param_104, param_105), tExit);
        float stepLen = tNext - t;
        if (stepLen <= 9.9999997473787516355514526367188e-05f)
        {
            break;
        }
        float param_106 = float(i) + ignPhase;
        float param_107 = dtBase;
        float param_108 = sCap;
        float param_109 = relTCap;
        float tMid = min(start + rayRelT(param_106, param_107, param_108, param_109), tExit);
        bool _9853 = tRoof.x <= tRoof.y;
        bool _9860;
        if (_9853)
        {
            _9860 = tNext >= tRoof.x;
        }
        else
        {
            _9860 = _9853;
        }
        bool _9867;
        if (_9860)
        {
            _9867 = t <= tRoof.y;
        }
        else
        {
            _9867 = _9860;
        }
        bool inRoof = _9867;
        bool _9873 = tVox.x <= tVox.y;
        bool _9880;
        if (_9873)
        {
            _9880 = tNext >= tVox.x;
        }
        else
        {
            _9880 = _9873;
        }
        bool _9887;
        if (_9880)
        {
            _9887 = t <= tVox.y;
        }
        else
        {
            _9887 = _9880;
        }
        bool inVox = _9887;
        bool _9893 = tSim.x <= tSim.y;
        bool _9900;
        if (_9893)
        {
            _9900 = tNext >= tSim.x;
        }
        else
        {
            _9900 = _9893;
        }
        bool _9907;
        if (_9900)
        {
            _9907 = t <= tSim.y;
        }
        else
        {
            _9907 = _9900;
        }
        bool inSim = _9907;
        bool _9913 = tCore.x <= tCore.y;
        bool _9920;
        if (_9913)
        {
            _9920 = t >= tCore.x;
        }
        else
        {
            _9920 = _9913;
        }
        bool _9927;
        if (_9920)
        {
            _9927 = tNext <= tCore.y;
        }
        else
        {
            _9927 = _9920;
        }
        bool insideCore = _9927;
        bool _9933 = tScn.x <= tScn.y;
        bool _9940;
        if (_9933)
        {
            _9940 = tNext >= tScn.x;
        }
        else
        {
            _9940 = _9933;
        }
        bool _9947;
        if (_9940)
        {
            _9947 = t <= tScn.y;
        }
        else
        {
            _9947 = _9940;
        }
        bool inScn = _9947 && (!insideCore);
        if ((((!inRoof) && (!inVox)) && (!inSim)) && (!inScn))
        {
            float nextEnter = 1000000.0f;
            bool _9969 = tVox.x <= tVox.y;
            bool _9976;
            if (_9969)
            {
                _9976 = tVox.x > tNext;
            }
            else
            {
                _9976 = _9969;
            }
            if (_9976)
            {
                nextEnter = min(nextEnter, tVox.x);
            }
            bool _9987 = tRoof.x <= tRoof.y;
            bool _9994;
            if (_9987)
            {
                _9994 = tRoof.x > tNext;
            }
            else
            {
                _9994 = _9987;
            }
            if (_9994)
            {
                nextEnter = min(nextEnter, tRoof.x);
            }
            bool _10005 = tSim.x <= tSim.y;
            bool _10012;
            if (_10005)
            {
                _10012 = tSim.x > tNext;
            }
            else
            {
                _10012 = _10005;
            }
            if (_10012)
            {
                nextEnter = min(nextEnter, tSim.x);
            }
            if (tScn.x <= tScn.y)
            {
                if (tScn.x > tNext)
                {
                    nextEnter = min(nextEnter, tScn.x);
                }
                else
                {
                    bool _10045;
                    if (insideCore)
                    {
                        _10045 = tCore.y <= tScn.y;
                    }
                    else
                    {
                        _10045 = insideCore;
                    }
                    bool _10052;
                    if (_10045)
                    {
                        _10052 = tCore.y > tNext;
                    }
                    else
                    {
                        _10052 = _10045;
                    }
                    if (_10052)
                    {
                        nextEnter = min(nextEnter, tCore.y);
                    }
                }
            }
            if (nextEnter >= 100000.0f)
            {
                break;
            }
            float param_110 = nextEnter - start;
            float param_111 = dtBase;
            float param_112 = sCap;
            float param_113 = relTCap;
            int jumpIdx = int(floor(rayStepOf(param_110, param_111, param_112, param_113))) - 1;
            if (jumpIdx > i)
            {
                i = jumpIdx;
            }
            continue;
        }
        float3 qPrev = here + (sunDir * t);
        float3 q = here + (sunDir * tNext);
        bool _10110;
        if (inRoof)
        {
            _10110 = max(qPrev.z, q.z) >= minCanopyZ;
        }
        else
        {
            _10110 = inRoof;
        }
        bool activeRoof = _10110;
        bool _10116 = casterRange.x <= casterRange.y;
        bool _10123;
        if (_10116)
        {
            _10123 = tNext >= casterRange.x;
        }
        else
        {
            _10123 = _10116;
        }
        bool _10130;
        if (_10123)
        {
            _10130 = t <= casterRange.y;
        }
        else
        {
            _10130 = _10123;
        }
        bool inCasterRange = _10130;
        bool _10140 = (((!activeRoof) && (!inSim)) && (!inScn)) && hasColBounds;
        bool _10146;
        if (_10140)
        {
            _10146 = qPrev.x >= 0.0f;
        }
        else
        {
            _10146 = _10140;
        }
        bool _10152;
        if (_10146)
        {
            _10152 = qPrev.y >= 0.0f;
        }
        else
        {
            _10152 = _10146;
        }
        bool _10160;
        if (_10152)
        {
            _10160 = qPrev.x < sLotSz.x;
        }
        else
        {
            _10160 = _10152;
        }
        bool _10168;
        if (_10160)
        {
            _10168 = qPrev.y < sLotSz.y;
        }
        else
        {
            _10168 = _10160;
        }
        if (_10168)
        {
            float2 param_114 = qPrev.xy;
            int param_115 = columnSize;
            int2 param_116 = voxelCell(param_114, param_115);
            int2 param_117 = cachedColumn;
            int4 param_118 = cachedBounds;
            int4 _10183 = voxelColumn(param_116, param_117, param_118);
            cachedColumn = param_117;
            cachedBounds = param_118;
            int4 column = _10183;
            if (column.x == 0)
            {
                int dCheb = column.y;
                if (dCheb >= 2)
                {
                    float tTarget = min(t + ((float(dCheb - 1) * 0.125f) / sunChebRate), tExit);
                    bool _10213 = tRoof.x <= tRoof.y;
                    bool _10220;
                    if (_10213)
                    {
                        _10220 = tRoof.y > t;
                    }
                    else
                    {
                        _10220 = _10213;
                    }
                    if (_10220)
                    {
                        float tRoofActive = max(tRoof.x, (minCanopyZ - here.z) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
                        if (tRoofActive > t)
                        {
                            tTarget = min(tTarget, tRoofActive);
                        }
                    }
                    bool _10247 = casterRange.x <= casterRange.y;
                    bool _10254;
                    if (_10247)
                    {
                        _10254 = casterRange.x > t;
                    }
                    else
                    {
                        _10254 = _10247;
                    }
                    if (_10254)
                    {
                        tTarget = min(tTarget, casterRange.x);
                    }
                    if (tScn.x <= tScn.y)
                    {
                        if (tScn.x > t)
                        {
                            tTarget = min(tTarget, tScn.x);
                        }
                        bool _10285;
                        if (insideCore)
                        {
                            _10285 = tCore.y > t;
                        }
                        else
                        {
                            _10285 = insideCore;
                        }
                        if (_10285)
                        {
                            tTarget = min(tTarget, tCore.y);
                        }
                    }
                    float param_119 = tTarget - start;
                    float param_120 = dtBase;
                    float param_121 = sCap;
                    float param_122 = relTCap;
                    int jumpIdx_1 = int(floor(rayStepOf(param_119, param_120, param_121, param_122))) - 1;
                    if (jumpIdx_1 > i)
                    {
                        i = jumpIdx_1;
                        continue;
                    }
                }
                if (!inCasterRange)
                {
                    continue;
                }
            }
        }
        float3 qMid = here + (sunDir * tMid);
        float relZPrev = qPrev.z - here.z;
        if ((qMid.z - here.z) > maxCasterH)
        {
            break;
        }
        float startFade = smoothstep(0.0f, dtBase * 1.14999997615814208984375f, tMid - start);
        float reachFade = 1.0f - smoothstep(maxReach * 0.86000001430511474609375f, maxReach, tMid);
        float distFade = reachFade * startFade;
        float prevVis = min(roofLit, min(dot(laneLit, 0.25f.xxxx), 0.5f * (simLaneLit.x + simLaneLit.y)));
        bool _10382;
        if (inRoof)
        {
            _10382 = max(qPrev.z, q.z) >= minCanopyZ;
        }
        else
        {
            _10382 = inRoof;
        }
        if (_10382)
        {
            float roofPen = (0.08200000226497650146484375f * tMid) + 0.054999999701976776123046875f;
            float2 param_123 = qMid.xy;
            float param_124 = canopyClearZ;
            float param_125 = qPrev.z;
            float param_126 = q.z;
            float param_127 = roofPen;
            float cOcc = canopyOcclusionAt(param_123, param_124, param_125, param_126, param_127) * distFade;
            roofLit = min(roofLit, 1.0f - cOcc);
        }
        bool _10413 = roofLit > 0.004999999888241291046142578125f;
        bool _10421;
        if (_10413)
        {
            _10421 = (inVox || inSim) || inScn;
        }
        else
        {
            _10421 = _10413;
        }
        if (_10421 && (relZPrev <= maxVoxelH))
        {
            float3 dQ = sunDir * stepLen;
            float rTiles = clamp(0.017999999225139617919921875f + (0.026000000536441802978515625f * tMid), 0.017999999225139617919921875f, 0.25f);
            if (inVox)
            {
                bool _10444 = !hasColBounds;
                bool _10474;
                if (!_10444)
                {
                    float2 param_128 = qMid.xy;
                    float param_129 = min(qPrev.z, q.z);
                    float param_130 = max(qPrev.z, q.z);
                    int param_131 = columnSize;
                    float2 param_132 = sLotSz;
                    int2 param_133 = cachedColumn;
                    int4 param_134 = cachedBounds;
                    bool _10471 = voxelColumnOverlap(param_128, param_129, param_130, param_131, param_132, param_133, param_134);
                    cachedColumn = param_133;
                    cachedBounds = param_134;
                    _10474 = _10471;
                }
                else
                {
                    _10474 = _10444;
                }
                bool checkHull = _10474;
                if (checkHull)
                {
                    bool skipWindow = false;
                    int2 qCell = int2(floor(qMid.xy + ambient_frame.w.xx));
                    if (any(bool2(qCell.x != prevWinCell.x, qCell.y != prevWinCell.y)))
                    {
                        prevWinCell = qCell;
                        int2 param_135 = qCell;
                        int param_136 = 0;
                        int param_137 = mSize.x;
                        int param_138 = mBandH;
                        cachedCell = indoorData(param_135, param_136, param_137, param_138);
                    }
                    int qBaseCode0 = cachedCell.y;
                    bool _10508 = qBaseCode0 != 0;
                    bool _10515;
                    if (_10508)
                    {
                        _10515 = (cachedCell.w & 4) != 0;
                    }
                    else
                    {
                        _10515 = _10508;
                    }
                    if (_10515)
                    {
                        float qBase0 = ambient_contact.w + (float(qBaseCode0 - 1) / 8.0f);
                        int qRow = clamp(int(floor(((qMid.z - qBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                        float2 qFrac = frac(qMid.xy + ambient_frame.w.xx);
                        int2 param_139 = qCell;
                        float2 param_140 = qFrac;
                        int param_141 = qRow;
                        int2 param_142 = mSize;
                        int param_143 = mBandH;
                        int param_144 = stories;
                        if (nearWindow(param_139, param_140, param_141, param_142, param_143, param_144))
                        {
                            if (qRow == 0)
                            {
                                _10564 = qBaseCode0;
                            }
                            else
                            {
                                int2 param_145 = qCell;
                                int param_146 = 1;
                                int param_147 = qRow;
                                int2 param_148 = mSize;
                                int param_149 = mBandH;
                                int param_150 = stories;
                                _10564 = maskCatFast(param_145, param_146, param_147, param_148, param_149, param_150);
                            }
                            int rCode = _10564;
                            if (rCode != 0)
                            {
                                _10585 = (ambient_contact.w + (float(qRow) * 2.9500000476837158203125f)) + (float(rCode - 1) / 8.0f);
                            }
                            else
                            {
                                _10585 = qBase0 + (float(qRow) * 2.9500000476837158203125f);
                            }
                            float qFloorH = _10585;
                            float qRelH = qMid.z - qFloorH;
                            skipWindow = (qRelH > 0.670000016689300537109375f) && (qRelH < 2.4300000667572021484375f);
                        }
                    }
                    if (!skipWindow)
                    {
                        float pad = 0.2199999988079071044921875f + (1.0499999523162841796875f * rTiles);
                        float kTop = 0.100000001490116119384765625f + (0.550000011920928955078125f * rTiles);
                        float3 param_151 = qMid;
                        float3 param_152 = dQ;
                        float3 param_153 = rotU;
                        float3 param_154 = rotV;
                        float param_155 = rTiles;
                        float param_156 = pad;
                        float param_157 = kTop;
                        float param_158 = distFade;
                        int2 param_159 = vSize;
                        int param_160 = vHalfH;
                        float param_161 = vTopMarginHalf;
                        int2 param_162 = vSliceMax;
                        float2 param_163 = sLotSz;
                        float2 param_164 = invVSize;
                        float4 param_165 = laneLit;
                        stepHullCone4(param_151, param_152, param_153, param_154, param_155, param_156, param_157, param_158, param_159, param_160, param_161, param_162, param_163, param_164, param_165);
                        laneLit = param_165;
                    }
                }
            }
            if ((inScn && (tMid >= scenerySelfGuard)) && (relZPrev <= 7.0f))
            {
                float scnGate = smoothstep(scenerySelfGuard, scenerySelfGuard + 0.180000007152557373046875f, tMid) * distFade;
                float canopyLift = smoothstep(0.85000002384185791015625f, 2.349999904632568359375f, qMid.z - here.z);
                float shellDepth = lerp(0.579999983310699462890625f, 1.4500000476837158203125f, canopyLift);
                float frontSoft = 0.2199999988079071044921875f + (0.04500000178813934326171875f * tMid);
                float3 param_166 = qMid;
                float3 param_167 = dQ;
                float3 param_168 = rotU;
                float3 param_169 = rotV;
                float param_170 = rTiles;
                float param_171 = shellDepth;
                float param_172 = frontSoft;
                float param_173 = scnGate;
                float2 param_174 = scSize;
                int2 param_175 = emptySceneryBlock;
                float4 param_176 = laneLit;
                stepSceneryCone4(param_166, param_167, param_168, param_169, param_170, param_171, param_172, param_173, param_174, param_175, param_176);
                emptySceneryBlock = param_175;
                laneLit = param_176;
            }
            if ((inSim && (tMid >= selfSimGuard)) && (relZPrev <= maxSimH))
            {
                if (selfSimGuard <= 0.0f)
                {
                    _10737 = reachFade;
                }
                else
                {
                    _10737 = smoothstep(selfSimGuard, selfSimGuard + 0.2199999988079071044921875f, tMid) * distFade;
                }
                float simGate = _10737;
                float rSimPx = clamp(0.3499999940395355224609375f + (0.4799999892711639404296875f * tMid), 0.3499999940395355224609375f, 2.599999904632568359375f) * wScale;
                float3 param_177 = qMid - snowOffset;
                float3 param_178 = dQ;
                float param_179 = 0.180000007152557373046875f + (0.0199999995529651641845703125f * rSimPx);
                float param_180 = rSimPx;
                float2 param_181 = simOffUnit;
                float param_182 = simGate;
                float2 param_183 = wSize;
                float2 param_184 = simLaneLit;
                stepSimCone2(param_177, param_178, param_179, param_180, param_181, param_182, param_183, param_184);
                simLaneLit = param_184;
            }
        }
        float curVis = min(roofLit, min(dot(laneLit, 0.25f.xxxx), 0.5f * (simLaneLit.x + simLaneLit.y)));
        float dOcc = max(0.0f, prevVis - curVis);
        if (dOcc > 9.9999997473787516355514526367188e-05f)
        {
            blockerTSum += (dOcc * tMid);
            blockerW += dOcc;
        }
        if (roofLit <= 0.004999999888241291046142578125f)
        {
            break;
        }
        float maxLane = max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w));
        float maxSim = max(simLaneLit.x, simLaneLit.y);
        if (min(maxLane, maxSim) <= 0.004999999888241291046142578125f)
        {
            roofLit = 0.0f;
            break;
        }
    }
    float hullVis = dot(laneLit, 0.25f.xxxx);
    float simVis = 0.5f * (simLaneLit.x + simLaneLit.y);
    float combined = min(roofLit, min(hullVis, simVis));
    float _10860;
    if (blockerW > 9.9999997473787516355514526367188e-05f)
    {
        _10860 = blockerTSum / blockerW;
    }
    else
    {
        _10860 = 0.0f;
    }
    float avgBlockerT = _10860;
    return float3(combined, combined, avgBlockerT);
}

void frag_main()
{
    float _10877;
    if (ambient_extent.w > 0.5f)
    {
        _10877 = ambient_extent.w;
    }
    else
    {
        _10877 = 1.0f;
    }
    float ambScale = _10877;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _10900 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _10911;
    if (!_10900)
    {
        _10911 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _10911 = _10900;
    }
    bool _10918;
    if (!_10911)
    {
        _10918 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _10918 = _10911;
    }
    bool _10925;
    if (!_10918)
    {
        _10925 = ambient_params.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _10925 = _10918;
    }
    if (_10925)
    {
        color = float4(1.0f, 0.0f, 1.0f, 0.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    if (centre.w > 0.75f)
    {
        color = float4(1.0f, 0.0f, 1.0f, 0.0f);
        return;
    }
    float scale = ambient_view.z;
    uint _10968_dummy_parameter;
    float4 _10971;
    if (int2(spvTextureSize(liftMap, uint(0), _10968_dummy_parameter)).x > 1)
    {
        _10971 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _10971 = 0.0f.xxxx;
    }
    float4 lift = _10971;
    bool onSnow = lift.z > 0.5f;
    float4 param_3 = lift;
    float3 snowOffset = snowSurfaceOffset(param_3);
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_4 = fullPx;
    int2 param_5 = limitPx;
    int param_6 = kind;
    bool param_7 = onSnow;
    float4 param_8 = centre;
    float _11011 = receiverDepth(param_4, param_5, param_6, param_7, param_8);
    centre = param_8;
    float closedCentreDepth = _11011;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    uint _11028_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _11028_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int storiesCount = indoorStories();
    float2 horizN = 0.0f.xx;
    float3 nLot = float3(0.0f, 0.0f, 1.0f);
    float onFlatFloor = 1.0f;
    float isVertical = 0.0f;
    float roofCalm = 0.0f;
    float onDynamicSim = 0.0f;
    float surfFaceLit = 1.0f;
    float selfShadow = 1.0f;
    bool _11045 = centre.w > 0.25f;
    bool _11051;
    if (_11045)
    {
        _11051 = lift.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11051 = _11045;
    }
    float3 hereSurf;
    if (_11051)
    {
        float gKey = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
        float2 param_9 = p.xy;
        float param_10 = gKey;
        bool param_11 = true;
        float2 param_12 = ambient_frame.xy;
        hereSurf = lotPoint(param_9, param_10, param_11, param_12);
        if (onSnow)
        {
            hereSurf += snowOffset;
        }
    }
    else
    {
        bool hasVertGrad = true;
        float3 nSurf;
        float3 normal;
        if (builtKind == 1)
        {
            nSurf = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            float3 param_13 = nSurf;
            normal = wrappedNormal(param_13);
        }
        else
        {
            bool isSprite = centre.w < 0.25f;
            float _11103;
            if (isSprite)
            {
                _11103 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _11103 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _11103;
            float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
            float2 param_14 = pixel - float2(_step, 0.0f);
            float4 leftP = positionAt(param_14);
            float2 param_15 = pixel + float2(_step, 0.0f);
            float4 rightP = positionAt(param_15);
            float2 param_16 = pixel - float2(0.0f, _step);
            float4 upP = positionAt(param_16);
            float2 param_17 = pixel + float2(0.0f, _step);
            float4 downP = positionAt(param_17);
            float3 left = leftP.xyz;
            float3 right = rightP.xyz;
            float3 up = upP.xyz;
            float3 down = downP.xyz;
            bool _11179 = leftP.w < 0.75f;
            bool _11187;
            if (_11179)
            {
                _11187 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _11187 = _11179;
            }
            bool _11198;
            if (_11187)
            {
                _11198 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _11198 = _11187;
            }
            bool lOk = _11198;
            bool _11202 = rightP.w < 0.75f;
            bool _11210;
            if (_11202)
            {
                _11210 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _11210 = _11202;
            }
            bool _11221;
            if (_11210)
            {
                _11221 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _11221 = _11210;
            }
            bool rOk = _11221;
            bool _11225 = upP.w < 0.75f;
            bool _11233;
            if (_11225)
            {
                _11233 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _11233 = _11225;
            }
            bool _11244;
            if (_11233)
            {
                _11244 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _11244 = _11233;
            }
            bool uOk = _11244;
            bool _11248 = downP.w < 0.75f;
            bool _11256;
            if (_11248)
            {
                _11256 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _11256 = _11248;
            }
            bool _11267;
            if (_11256)
            {
                _11267 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _11267 = _11256;
            }
            bool dOk = _11267;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _11302 = lOk && rOk;
            bool _11311;
            if (_11302)
            {
                _11311 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _11311 = _11302;
            }
            bool _11319;
            if (_11311)
            {
                _11319 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _11319 = _11311;
            }
            bool xSmooth = _11319;
            bool _11323 = uOk && dOk;
            bool _11332;
            if (_11323)
            {
                _11332 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _11332 = _11323;
            }
            bool _11339;
            if (_11332)
            {
                _11339 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _11339 = _11332;
            }
            bool ySmooth = _11339;
            float3 _11342;
            if (xSmooth)
            {
                _11342 = (right - left) * 0.5f;
            }
            else
            {
                float3 _11351;
                if (lOk)
                {
                    _11351 = p - left;
                }
                else
                {
                    float3 _11359;
                    if (rOk)
                    {
                        _11359 = right - p;
                    }
                    else
                    {
                        _11359 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _11351 = _11359;
                }
                _11342 = _11351;
            }
            float3 dx = _11342;
            float3 _11376;
            if (ySmooth)
            {
                _11376 = (down - up) * 0.5f;
            }
            else
            {
                float3 _11385;
                if (uOk)
                {
                    _11385 = p - up;
                }
                else
                {
                    float3 _11393;
                    if (dOk)
                    {
                        _11393 = down - p;
                    }
                    else
                    {
                        _11393 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _11385 = _11393;
                }
                _11376 = _11385;
            }
            float3 dy = _11376;
            float fineStep = max(1.0f, ambScale);
            bool _11415 = (!lOk) && (!rOk);
            bool _11422;
            if (_11415)
            {
                _11422 = _step > (fineStep + 0.5f);
            }
            else
            {
                _11422 = _11415;
            }
            if (_11422)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_18 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_18);
                float2 param_19 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_19);
                bool _11450 = lfP.w < 0.75f;
                bool _11458;
                if (_11450)
                {
                    _11458 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _11458 = _11450;
                }
                bool _11469;
                if (_11458)
                {
                    _11469 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _11469 = _11458;
                }
                bool lfOk = _11469;
                bool _11473 = rfP.w < 0.75f;
                bool _11481;
                if (_11473)
                {
                    _11481 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _11481 = _11473;
                }
                bool _11492;
                if (_11481)
                {
                    _11492 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _11492 = _11481;
                }
                bool rfOk = _11492;
                if (lfOk || rfOk)
                {
                    float3 _11501;
                    if (lfOk && rfOk)
                    {
                        _11501 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _11512;
                        if (lfOk)
                        {
                            _11512 = p - lfP.xyz;
                        }
                        else
                        {
                            _11512 = rfP.xyz - p;
                        }
                        _11501 = _11512;
                    }
                    dx = _11501;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _11533 = (!uOk) && (!dOk);
            bool _11540;
            if (_11533)
            {
                _11540 = _step > (fineStep + 0.5f);
            }
            else
            {
                _11540 = _11533;
            }
            if (_11540)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_20 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_20);
                float2 param_21 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_21);
                bool _11567 = ufP.w < 0.75f;
                bool _11581;
                if (_11567)
                {
                    bool _11572 = ufP.w < 0.75f;
                    bool _11578;
                    if (_11572)
                    {
                        _11578 = ufP.w < 0.25f;
                    }
                    else
                    {
                        _11578 = _11572;
                    }
                    _11581 = _11578 == isSprite;
                }
                else
                {
                    _11581 = _11567;
                }
                bool _11592;
                if (_11581)
                {
                    _11592 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _11592 = _11581;
                }
                bool ufOk = _11592;
                bool _11596 = dfP.w < 0.75f;
                bool _11610;
                if (_11596)
                {
                    bool _11601 = dfP.w < 0.75f;
                    bool _11607;
                    if (_11601)
                    {
                        _11607 = dfP.w < 0.25f;
                    }
                    else
                    {
                        _11607 = _11601;
                    }
                    _11610 = _11607 == isSprite;
                }
                else
                {
                    _11610 = _11596;
                }
                bool _11621;
                if (_11610)
                {
                    _11621 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _11621 = _11610;
                }
                bool dfOk = _11621;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    float3 _11631;
                    if (ufOk && dfOk)
                    {
                        _11631 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _11642;
                        if (ufOk)
                        {
                            _11642 = p - ufP.xyz;
                        }
                        else
                        {
                            _11642 = dfP.xyz - p;
                        }
                        _11631 = _11642;
                    }
                    dy = _11631;
                }
            }
            if (isSprite)
            {
                float step2 = _step * 2.0f;
                float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
                float2 param_22 = pixel - float2(step2, 0.0f);
                float4 l2P = positionAt(param_22);
                float2 param_23 = pixel + float2(step2, 0.0f);
                float4 r2P = positionAt(param_23);
                float2 param_24 = pixel - float2(0.0f, step2);
                float4 u2P = positionAt(param_24);
                float2 param_25 = pixel + float2(0.0f, step2);
                float4 d2P = positionAt(param_25);
                float3 l2 = l2P.xyz;
                float3 r2 = r2P.xyz;
                float3 u2 = u2P.xyz;
                float3 d2 = d2P.xyz;
                bool _11717;
                if (lOk)
                {
                    _11717 = l2P.w < 0.25f;
                }
                else
                {
                    _11717 = lOk;
                }
                bool _11728;
                if (_11717)
                {
                    _11728 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _11728 = _11717;
                }
                bool _11739;
                if (_11728)
                {
                    _11739 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _11739 = _11728;
                }
                bool _11756;
                if (_11739)
                {
                    _11756 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _11756 = _11739;
                }
                bool l2Ok = _11756;
                bool _11764;
                if (rOk)
                {
                    _11764 = r2P.w < 0.25f;
                }
                else
                {
                    _11764 = rOk;
                }
                bool _11775;
                if (_11764)
                {
                    _11775 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _11775 = _11764;
                }
                bool _11786;
                if (_11775)
                {
                    _11786 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _11786 = _11775;
                }
                bool _11803;
                if (_11786)
                {
                    _11803 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _11803 = _11786;
                }
                bool r2Ok = _11803;
                bool _11811;
                if (uOk)
                {
                    _11811 = u2P.w < 0.25f;
                }
                else
                {
                    _11811 = uOk;
                }
                bool _11822;
                if (_11811)
                {
                    _11822 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _11822 = _11811;
                }
                bool _11833;
                if (_11822)
                {
                    _11833 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _11833 = _11822;
                }
                bool _11850;
                if (_11833)
                {
                    _11850 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _11850 = _11833;
                }
                bool u2Ok = _11850;
                bool _11858;
                if (dOk)
                {
                    _11858 = d2P.w < 0.25f;
                }
                else
                {
                    _11858 = dOk;
                }
                bool _11869;
                if (_11858)
                {
                    _11869 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _11869 = _11858;
                }
                bool _11880;
                if (_11869)
                {
                    _11880 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _11880 = _11869;
                }
                bool _11897;
                if (_11880)
                {
                    _11897 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _11897 = _11880;
                }
                bool d2Ok = _11897;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _11920;
                        if (l2Ok)
                        {
                            _11920 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _11920 = 10000.0f;
                        }
                        float errL = _11920;
                        float _11940;
                        if (r2Ok)
                        {
                            _11940 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _11940 = 10000.0f;
                        }
                        float errR = _11940;
                        float3 _11960;
                        if (errR < errL)
                        {
                            float3 _11964;
                            if (r2Ok)
                            {
                                _11964 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _11964 = right - p;
                            }
                            _11960 = _11964;
                        }
                        else
                        {
                            float3 _11978;
                            if (l2Ok)
                            {
                                _11978 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _11978 = p - left;
                            }
                            _11960 = _11978;
                        }
                        dx = _11960;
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
                        float _12013;
                        if (u2Ok)
                        {
                            _12013 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _12013 = 10000.0f;
                        }
                        float errU = _12013;
                        float _12032;
                        if (d2Ok)
                        {
                            _12032 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _12032 = 10000.0f;
                        }
                        float errD = _12032;
                        float3 _12052;
                        if (errD < errU)
                        {
                            float3 _12056;
                            if (d2Ok)
                            {
                                _12056 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _12056 = down - p;
                            }
                            _12052 = _12056;
                        }
                        else
                        {
                            float3 _12070;
                            if (u2Ok)
                            {
                                _12070 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _12070 = p - up;
                            }
                            _12052 = _12070;
                        }
                        dy = _12052;
                    }
                }
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _12093;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _12093 = rawCross / rawLen.xxx;
            }
            else
            {
                _12093 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n = _12093;
            if (n.z < 0.0f)
            {
                n = -n;
            }
            nSurf = n;
            float3 _12113;
            if (centre.w > 0.25f)
            {
                _12113 = n;
            }
            else
            {
                float3 param_26 = n;
                _12113 = wrappedNormal(param_26);
            }
            normal = _12113;
        }
        float _12126;
        if (centre.w < 0.25f)
        {
            _12126 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _12126 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key = _12126;
        float2 param_27 = p.xy;
        float param_28 = key;
        bool param_29 = centre.w > 0.25f;
        float2 param_30 = ambient_frame.xy;
        float3 here = lotPoint(param_27, param_28, param_29, param_30);
        float riseHere;
        if (centre.w > 0.25f)
        {
            riseHere = 0.0f;
        }
        else
        {
            uint _12168_dummy_parameter;
            if (int2(spvTextureSize(overheadMap, uint(0), _12168_dummy_parameter)).x > 1)
            {
                float2 param_31 = pixel;
                float gAtHere = groundAt(param_31);
                float _12180;
                if (gAtHere > (-10000.0f))
                {
                    float2 param_32 = p.xy;
                    float param_33 = gAtHere / 27.7128124237060546875f;
                    bool param_34 = true;
                    float2 param_35 = ambient_frame.xy;
                    _12180 = lotPoint(param_32, param_33, param_34, param_35).z;
                }
                else
                {
                    float2 param_36 = here.xy;
                    float param_37 = ambient_contact.w;
                    _12180 = terrainBaseClamped(param_36, param_37);
                }
                float fallbackBaseZ = _12180;
                float2 param_38 = here.xy;
                float param_39 = fallbackBaseZ;
                float groundBaseZ = terrainBaseAt(param_38, param_39);
                riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
            }
            else
            {
                float2 param_40 = pixel;
                bool _12222 = groundAt(param_40) < (-10000.0f);
                bool _12231;
                if (!_12222)
                {
                    float2 param_41 = pixel + float2(0.0f, 4.0f);
                    _12231 = groundAt(param_41) < (-10000.0f);
                }
                else
                {
                    _12231 = _12222;
                }
                float _12232;
                if (_12231)
                {
                    _12232 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
                }
                else
                {
                    float2 param_42 = pixel;
                    float param_43 = p.z;
                    _12232 = riseAt(param_42, param_43);
                }
                riseHere = _12232;
            }
        }
        float _12260;
        if ((centre.w > 0.25f) || (riseHere >= 6.0f))
        {
            _12260 = 1.0f;
        }
        else
        {
            float2 param_44 = pixel;
            float param_45 = here.z;
            float param_46 = scale;
            _12260 = spriteFlatness(param_44, param_45, param_46);
        }
        float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _12260;
        if (onSnow)
        {
            here += snowOffset;
            onGround = 1.0f;
        }
        int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
        int2 param_47 = hereCell;
        int param_48 = 0;
        float param_49 = here.z;
        float hereBase0 = floorAt(param_47, param_48, param_49);
        int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
        float _12314;
        if (candUpperRow < storiesCount)
        {
            int2 param_50 = hereCell;
            int param_51 = candUpperRow;
            float param_52 = -100.0f;
            _12314 = floorAt(param_50, param_51, param_52);
        }
        else
        {
            _12314 = -100.0f;
        }
        float floor2Z = _12314;
        float _12330;
        if (floor2Z > (-50.0f))
        {
            _12330 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
        }
        else
        {
            _12330 = 0.0f;
        }
        float onLevel2Floor = _12330;
        float _12350;
        if (floor2Z > (-50.0f))
        {
            _12350 = floor2Z;
        }
        else
        {
            float _12358;
            if (candUpperRow < storiesCount)
            {
                _12358 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
            }
            else
            {
                _12358 = -100.0f;
            }
            _12350 = _12358;
        }
        float seamZ = _12350;
        float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
        float slabRim = 0.0f;
        float slabDz = 0.0f;
        bool _12383 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
        bool _12389;
        if (_12383)
        {
            _12389 = centre.w < 0.25f;
        }
        else
        {
            _12389 = _12383;
        }
        bool _12392 = _12389 && (seamZ > (-50.0f));
        bool _12400;
        if (_12392)
        {
            _12400 = here.z >= (seamZ - 0.0599999986588954925537109375f);
        }
        else
        {
            _12400 = _12392;
        }
        bool _12409;
        if (_12400)
        {
            _12409 = here.z <= (seamZ + 0.23999999463558197021484375f);
        }
        else
        {
            _12409 = _12400;
        }
        if (_12409)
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
                float _12497 = matchArchWall(param_58, param_59, param_60, param_61, param_62, param_63);
                float3 tmpPos = param_62;
                float2 tmpN = param_63;
                float rimWall = _12497;
                if (rimWall > 0.5f)
                {
                    slabRim = 1.0f;
                    slabDz = testDz;
                }
            }
        }
        onLevel2Floor *= (1.0f - slabRim);
        onFlatFloor = max(onGround, onLevel2Floor);
        bool _12515 = centre.w < 0.25f;
        bool _12524;
        if (_12515)
        {
            uint _12521_dummy_parameter;
            _12524 = int2(spvTextureSize(simMaskMap, uint(0), _12521_dummy_parameter)).x > 1;
        }
        else
        {
            _12524 = _12515;
        }
        float _12525;
        if (_12524)
        {
            _12525 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
        }
        else
        {
            _12525 = 0.0f;
        }
        float simMaskVal = _12525;
        onDynamicSim = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
        uint _12542_dummy_parameter;
        bool _12550 = ((int2(spvTextureSize(simMaskMap, uint(0), _12542_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
        bool _12556;
        if (_12550)
        {
            _12556 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _12556 = _12550;
        }
        bool _12562;
        if (_12556)
        {
            _12562 = centre.w < 0.25f;
        }
        else
        {
            _12562 = _12556;
        }
        if (_12562)
        {
            float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
            bool _12579 = wpSelf.x >= ambient_dynShadowBounds.x;
            bool _12587;
            if (_12579)
            {
                _12587 = wpSelf.y >= ambient_dynShadowBounds.y;
            }
            else
            {
                _12587 = _12579;
            }
            bool _12595;
            if (_12587)
            {
                _12595 = wpSelf.x <= ambient_dynShadowBounds.z;
            }
            else
            {
                _12595 = _12587;
            }
            bool _12603;
            if (_12595)
            {
                _12603 = wpSelf.y <= ambient_dynShadowBounds.w;
            }
            else
            {
                _12603 = _12595;
            }
            if (_12603)
            {
                uint _12609_dummy_parameter;
                float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _12609_dummy_parameter)));
                bool _12613 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
                bool _12620;
                if (_12613)
                {
                    _12620 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
                }
                else
                {
                    _12620 = _12613;
                }
                if (_12620)
                {
                    float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                    bool _12637 = wSelf < 0.99989998340606689453125f;
                    bool _12647;
                    if (_12637)
                    {
                        _12647 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                    }
                    else
                    {
                        _12647 = _12637;
                    }
                    if (_12647)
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
        if ((onDynamicSim < 0.5f) && (builtKind == 2))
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
            bool _12680 = builtKind == 0;
            bool _12689;
            if (!_12680)
            {
                _12689 = (builtKind == 1) && (slabRim > 0.5f);
            }
            else
            {
                _12689 = _12680;
            }
            bool _12692 = _12689 && (!onSnow);
            bool _12698;
            if (_12692)
            {
                _12698 = centre.w < 0.25f;
            }
            else
            {
                _12698 = _12692;
            }
            if (((_12698 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
            {
                float _12715;
                if (hasVertGrad && (slabRim < 0.5f))
                {
                    _12715 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
                }
                else
                {
                    _12715 = 0.0f;
                }
                float upCheck = _12715;
                float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
                float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
                float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
                float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
                if (upCheck < upHi)
                {
                    float wallKey = key - (slabRim * rimKeyShift);
                    float _12784;
                    if (slabRim > 0.5f)
                    {
                        _12784 = 0.0f;
                    }
                    else
                    {
                        _12784 = nSurf.x;
                    }
                    float3 param_67 = here + float3(0.0f, 0.0f, slabDz);
                    float2 param_68 = p.xy - float2(0.0f, 40.0f * slabDz);
                    float param_69 = wallKey + (0.800000011920928955078125f * slabDz);
                    float param_70 = _12784;
                    float3 param_71;
                    float2 param_72;
                    float _12797 = matchArchWall(param_67, param_68, param_69, param_70, param_71, param_72);
                    matchedWallPos = param_71;
                    matchedWallN = param_72;
                    archWallMatch = _12797;
                    if (archWallMatch > 0.001000000047497451305389404296875f)
                    {
                        if (slabRim > 0.5f)
                        {
                            matchedWallPos.z = here.z;
                        }
                        archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                        float _12821;
                        if (slabRim > 0.5f)
                        {
                            _12821 = 0.0f;
                        }
                        else
                        {
                            _12821 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                        }
                        float frontOfWall = _12821;
                        if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                        {
                            int2 param_73 = vSize;
                            int vAoRows = voxelAoRows(param_73);
                            int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
                            float vTopMarginHalf = float(64 + (256 * vAoRows));
                            int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
                            float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
                            float3 param_74 = here;
                            int2 param_75 = vSize;
                            int param_76 = vHalfH;
                            float param_77 = vTopMarginHalf;
                            int2 param_78 = vSliceMax;
                            float2 param_79 = lotSz;
                            float param_80 = 0.07999999821186065673828125f;
                            float selfHull = frontOfWall * dualViewHullSolid(param_74, param_75, param_76, param_77, param_78, param_79, param_80);
                            archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                        }
                    }
                }
            }
        }
        bool _12898 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
        bool _12904;
        if (_12898)
        {
            _12904 = centre.w < 0.25f;
        }
        else
        {
            _12904 = _12898;
        }
        bool _12911 = (_12904 && (onLevel2Floor < 0.25f)) && (riseHere > 108.0f);
        bool _12918;
        if (_12911)
        {
            float3 param_81 = here;
            _12918 = indoors(param_81) < 0.20000000298023223876953125f;
        }
        else
        {
            _12918 = _12911;
        }
        float _12919;
        if (_12918)
        {
            _12919 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
        }
        else
        {
            _12919 = 0.0f;
        }
        float highRoof = _12919;
        roofCalm = clamp(max(roofSnow, highRoof), 0.0f, 1.0f);
        float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
        float nRight = nSurf.x;
        nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
        float2 _12963;
        if (length(nLot.xy) > 0.1500000059604644775390625f)
        {
            _12963 = normalize(nLot.xy);
        }
        else
        {
            _12963 = 0.0f.xx;
        }
        horizN = _12963;
        float gableWall = 0.0f;
        bool _12978 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
        bool _12984;
        if (_12978)
        {
            _12984 = centre.w < 0.25f;
        }
        else
        {
            _12984 = _12978;
        }
        bool _12997 = (((_12984 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f)) && (riseHere > 102.0f);
        bool _13004;
        if (_12997)
        {
            float3 param_82 = here;
            _13004 = indoors(param_82) < 0.20000000298023223876953125f;
        }
        else
        {
            _13004 = _12997;
        }
        if (_13004)
        {
            float upAbs = abs(nUp);
            bool _13011 = upAbs < 0.319999992847442626953125f;
            bool _13018;
            if (_13011)
            {
                _13018 = length(nLot.xy) > 0.5f;
            }
            else
            {
                _13018 = _13011;
            }
            if (_13018)
            {
                gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
                if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
                {
                    int2 param_83 = vSize;
                    int vAoRows_1 = voxelAoRows(param_83);
                    int vHalfH_1 = ((vSize.x / 2) + 128) + (256 * vAoRows_1);
                    float vTopMarginHalf_1 = float(64 + (256 * vAoRows_1));
                    int2 vSliceMax_1 = int2(vSize.x - 1, vHalfH_1 - 1);
                    float2 lotSz_1 = max(ambient_drift.zw, 1.0f.xx);
                    float3 param_84 = here;
                    int2 param_85 = vSize;
                    int param_86 = vHalfH_1;
                    float param_87 = vTopMarginHalf_1;
                    int2 param_88 = vSliceMax_1;
                    float2 param_89 = lotSz_1;
                    float param_90 = 0.1599999964237213134765625f;
                    float gHull = dualViewHullSolid(param_84, param_85, param_86, param_87, param_88, param_89, param_90);
                    gableWall *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, gHull));
                }
            }
        }
        hereSurf = here;
        if (archWallMatch > 0.001000000047497451305389404296875f)
        {
            isVertical = ((archWallMatch * (1.0f - onFlatFloor)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
            hereSurf = lerp(here, matchedWallPos, archWallMatch.xxx);
            horizN = matchedWallN;
            float3 wallViewN = normalize((float3(0.0f, 0.5f, 0.866025388240814208984375f) * ((matchedWallN.x + matchedWallN.y) * 0.707106769084930419921875f)) + float3((matchedWallN.x - matchedWallN.y) * 0.707106769084930419921875f, 0.0f, 0.0f));
            nSurf = normalize(lerp(nSurf, wallViewN, archWallMatch.xxx));
            nLot = float3(matchedWallN, 0.0f);
        }
        if (gableWall > 0.001000000047497451305389404296875f)
        {
            isVertical = max(isVertical, gableWall * (1.0f - roofCalm));
            nLot = normalize(lerp(nLot, float3(horizN, 0.0f), gableWall.xxx));
        }
        float3 sunView = normalize(ambient_light.xyz + float3(0.0f, 0.0f, 9.9999997473787516355514526367188e-05f));
        float faceLit = smoothstep(-0.07999999821186065673828125f, 0.2199999988079071044921875f, dot(nSurf, sunView));
        float sunHorizLen = length(ambient_sunLot.xy);
        float2 _13174;
        if (sunHorizLen > 9.9999997473787516355514526367188e-05f)
        {
            _13174 = ambient_sunLot.xy / sunHorizLen.xx;
        }
        else
        {
            _13174 = float2(1.0f, 0.0f);
        }
        float2 sunDirXY = _13174;
        float _13189;
        if (length(horizN) > 0.5f)
        {
            _13189 = smoothstep(0.0f, 0.20000000298023223876953125f, dot(horizN, sunDirXY));
        }
        else
        {
            _13189 = faceLit;
        }
        float vertFaceLit = _13189;
        surfFaceLit = lerp(faceLit, vertFaceLit, isVertical);
        selfShadow = lerp(1.0f, surfFaceLit, max(isVertical, roofCalm));
        if (selfShadow <= 0.00999999977648258209228515625f)
        {
            color = float4(0.0f, 0.0f, 0.0f, 0.039999999105930328369140625f);
            return;
        }
    }
    float3 param_91 = hereSurf;
    float param_92 = onFlatFloor;
    float2 param_93 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float3 wall = wallRay(param_91, param_92, param_93);
    if (wall.x <= 0.00999999977648258209228515625f)
    {
        color = float4(0.0f, 0.0f, 0.0f, clamp(wall.z / 7.5f, 0.039999999105930328369140625f, 1.0f));
        return;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _13246;
    if ((orient & 1) == 0)
    {
        _13246 = ambient_drift.zw;
    }
    else
    {
        _13246 = ambient_drift.wz;
    }
    float2 camLotSz = max(_13246, 1.0f.xx);
    bool _13264 = (centre.w < 0.25f) && (onFlatFloor < 0.5f);
    bool _13297;
    if (_13264)
    {
        bool _13269 = hereSurf.x < 0.25f;
        bool _13276;
        if (!_13269)
        {
            _13276 = hereSurf.y < 0.25f;
        }
        else
        {
            _13276 = _13269;
        }
        bool _13286;
        if (!_13276)
        {
            _13286 = hereSurf.x > (camLotSz.x - 0.25f);
        }
        else
        {
            _13286 = _13276;
        }
        bool _13296;
        if (!_13286)
        {
            _13296 = hereSurf.y > (camLotSz.y - 0.25f);
        }
        else
        {
            _13296 = _13286;
        }
        _13297 = _13296;
    }
    else
    {
        _13297 = _13264;
    }
    bool onOffLotSprite = _13297;
    float scenerySelfGuard = onOffLotSprite ? 1.0499999523162841796875f : 0.0500000007450580596923828125f;
    float2 ignCoord = floor(gl_FragCoord.xy) - floor(floor(ambient_view.xy + 0.5f.xx) / ambScale.xx);
    float ignPhase = frac(52.98291778564453125f * frac(dot(ignCoord, float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
    float ignAngle = frac(52.98291778564453125f * frac(dot(ignCoord + float2(17.0f, 31.0f), float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
    float2 param_94 = hereSurf.xy;
    float param_95 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_94, param_95);
    float3 marchOrigin = (hereSurf + float3(horizN * (0.20000000298023223876953125f * isVertical), 0.0f)) + (nLot * (0.180000007152557373046875f * roofCalm));
    float marchStart = lerp(lerp(0.64999997615814208984375f, 0.180000007152557373046875f, roofCalm), 0.1599999964237213134765625f, isVertical);
    marchStart = lerp(marchStart, 0.0599999986588954925537109375f, onFlatFloor);
    float selfSimGuard = lerp(0.100000001490116119384765625f * (1.0f - onFlatFloor), 0.62000000476837158203125f, onDynamicSim);
    float canopyClearZ = hereRelZ + lerp(0.20000000298023223876953125f, -0.0500000007450580596923828125f, isVertical);
    float3 param_96 = marchOrigin;
    float3 param_97 = snowOffset;
    float param_98 = marchStart;
    float param_99 = canopyClearZ;
    float param_100 = selfSimGuard;
    float param_101 = scenerySelfGuard;
    float param_102 = ignPhase;
    float param_103 = ignAngle;
    int2 param_104 = vSize;
    int param_105 = storiesCount;
    float3 march = sunMarchFast(param_96, param_97, param_98, param_99, param_100, param_101, param_102, param_103, param_104, param_105);
    float lit = min(min(wall.x, march.x), selfShadow);
    float window = 0.0f;
    bool _13414 = wall.y > 0.001000000047497451305389404296875f;
    bool _13420;
    if (_13414)
    {
        _13420 = march.x > 0.001000000047497451305389404296875f;
    }
    else
    {
        _13420 = _13414;
    }
    if (_13420)
    {
        float2 insideOffset = horizN * (0.25f * isVertical);
        float3 param_106 = hereSurf + float3(insideOffset, 0.0f);
        float inside = indoors(param_106);
        window = ((inside * max(onFlatFloor, isVertical * surfFaceLit)) * wall.y) * march.x;
    }
    float wallOcc = 1.0f - wall.x;
    float marchOcc = 1.0f - march.x;
    float selfOcc = 1.0f - selfShadow;
    float bSum = (wallOcc * wall.z) + (marchOcc * march.z);
    float bW = (wallOcc + marchOcc) + selfOcc;
    float _13480;
    if (bW > 9.9999997473787516355514526367188e-05f)
    {
        _13480 = clamp((bSum / bW) / 7.5f, 0.039999999105930328369140625f, 1.0f);
    }
    else
    {
        _13480 = 0.0f;
    }
    float penumbra = _13480;
    color = float4(lit, window, min(min(wall.x, march.y), selfShadow), penumbra);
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
