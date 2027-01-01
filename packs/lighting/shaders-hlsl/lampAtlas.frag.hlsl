struct LampShade
{
    float4 lamp;
    bool isFire;
    float strength;
    float flicker01;
    float _distance;
    float normD;
    float win;
    float falloff;
    float nearBulb;
    float raw;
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
    uint4 ambient_casterRows[64] : packoffset(c84);
    uint4 ambient_lampAxes[32] : packoffset(c148);
    uint4 ambient_lampCasters[4] : packoffset(c180);
    int4 ambient_lampSlots[16] : packoffset(c184);
    float4 ambient_flicker[16] : packoffset(c200);
};

Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> indoorMap : register(t3, space2);
SamplerState _indoorMap_sampler : register(s3, space2);
Texture2D<float4> overheadMap : register(t6, space2);
SamplerState _overheadMap_sampler : register(s6, space2);
Texture2D<float4> voxelMap : register(t9, space2);
SamplerState _voxelMap_sampler : register(s9, space2);
Texture2D<float4> worldDepthMap : register(t7, space2);
SamplerState _worldDepthMap_sampler : register(s7, space2);
Texture2D<float4> worldBackDepthMap : register(t8, space2);
SamplerState _worldBackDepthMap_sampler : register(s8, space2);
Texture2D<float4> contactMap : register(t4, space2);
SamplerState _contactMap_sampler : register(s4, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> sceneColorMap : register(t11, space2);
SamplerState _sceneColorMap_sampler : register(s11, space2);
Texture2D<float4> objectAoMap : register(t12, space2);
SamplerState _objectAoMap_sampler : register(s12, space2);
Texture2D<float4> seasonalSurface : register(t5, space2);
SamplerState _seasonalSurface_sampler : register(s5, space2);
Texture2D<float4> builtSurfaceMap : register(t13, space2);
SamplerState _builtSurfaceMap_sampler : register(s13, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);

static float4 gl_FragCoord;
static float4 light;
static float4 layers;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 light : SV_Target0;
    float4 layers : SV_Target1;
};

static float3 lampLight;
static float3 fireLight;
static float3 roomGlow;
static float maxNearBulb;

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

void noSurface()
{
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
    bool _687 = rawDepth >= 1.0f;
    bool _702;
    if (_687)
    {
        bool _691 = dR2 >= 1.0f;
        bool _701;
        if (!_691)
        {
            _701 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _701 = _691;
        }
        _702 = _701;
    }
    else
    {
        _702 = _687;
    }
    if (_702)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _758 = max(dU2, dD2) < 1.0f;
        bool _766;
        if (_758)
        {
            _766 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _766 = _758;
        }
        if (_766)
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
    bool _849 = bridge < 1.0f;
    bool _857;
    if (_849)
    {
        _857 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _857 = _849;
    }
    return _857 ? bridge : rawDepth;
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
    float _378;
    if (terrain)
    {
        _378 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _378 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _378;
    float _401;
    if (terrain)
    {
        _401 = key;
    }
    else
    {
        _401 = key - (0.800000011920928955078125f * h);
    }
    float s = _401;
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
    int _1245;
    if ((orient & 1) == 0)
    {
        _1245 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1245 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1245;
    int margin = int(ambient_frame.w + 0.5f);
    int _1266;
    if (hTiles > 0)
    {
        _1266 = hTiles + (2 * margin);
    }
    else
    {
        _1266 = size.x;
    }
    return _1266;
}

int indoorStories(int2 size, int bandH)
{
    int _1282;
    if (size.x <= 1)
    {
        _1282 = 2;
    }
    else
    {
        _1282 = max(1, (size.y / (2 * bandH)));
    }
    return _1282;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1332 = width <= 1;
    bool _1339;
    if (!_1332)
    {
        _1339 = at.x < 0;
    }
    else
    {
        _1339 = _1332;
    }
    bool _1346;
    if (!_1339)
    {
        _1346 = at.y < 0;
    }
    else
    {
        _1346 = _1339;
    }
    bool _1354;
    if (!_1346)
    {
        _1354 = at.x >= width;
    }
    else
    {
        _1354 = _1346;
    }
    bool _1362;
    if (!_1354)
    {
        _1362 = at.y >= bandH;
    }
    else
    {
        _1362 = _1354;
    }
    if (_1362)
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
    uint _1554_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1554_dummy_parameter));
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
    float _1582;
    if (code == 0)
    {
        _1582 = fallback;
    }
    else
    {
        _1582 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1582;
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
    bool _2072 = built.w > 0.100000001490116119384765625f;
    bool _2079;
    if (!_2072)
    {
        _2079 = built.x < 0.5f;
    }
    else
    {
        _2079 = _2072;
    }
    if (_2079)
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
    float _1093;
    if (ground < 1.0f)
    {
        _1093 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1093 = -100000.0f;
    }
    return _1093;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2308 = size.x <= 0.0f;
    bool _2315;
    if (!_2308)
    {
        _2315 = size.y <= 0.0f;
    }
    else
    {
        _2315 = _2308;
    }
    if (_2315)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2328;
    if (orientation == 1)
    {
        _2328 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2342;
        if (orientation == 2)
        {
            _2342 = size - _point;
        }
        else
        {
            float2 _2351;
            if (orientation == 3)
            {
                _2351 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2351 = _point;
            }
            _2342 = _2351;
        }
        _2328 = _2342;
    }
    float2 source = _2328;
    uint _2370_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2370_dummy_parameter));
    bool _2377 = mapSize.y >= (mapSize.x * 2);
    bool _2383;
    if (_2377)
    {
        _2383 = mapSize.x > 1;
    }
    else
    {
        _2383 = _2377;
    }
    int2 _2384;
    if (_2383)
    {
        _2384 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2384 = mapSize;
    }
    int2 baseSize = _2384;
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
    float2 _2168;
    if (orientation == 1)
    {
        _2168 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2182;
        if (orientation == 2)
        {
            _2182 = size - _point;
        }
        else
        {
            float2 _2191;
            if (orientation == 3)
            {
                _2191 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2191 = _point;
            }
            _2182 = _2191;
        }
        _2168 = _2182;
    }
    float2 source = _2168;
    bool _2210 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2218;
    if (!_2210)
    {
        _2218 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2218 = _2210;
    }
    if (_2218)
    {
        return fallback;
    }
    uint _2227_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2227_dummy_parameter));
    bool _2234 = mapSize.y >= (mapSize.x * 2);
    bool _2240;
    if (_2234)
    {
        _2240 = mapSize.x > 1;
    }
    else
    {
        _2240 = _2234;
    }
    int2 _2241;
    if (_2240)
    {
        _2241 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2241 = mapSize;
    }
    int2 baseSize = _2241;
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
    float _3489;
    if (slope > 0.100000001490116119384765625f)
    {
        _3489 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _3489 = 0.0f;
    }
    return _3489;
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
    float3 _1110;
    if (lift.z > 0.5f)
    {
        _1110 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1110 = 0.0f.xxx;
    }
    return _1110;
}

int indoorStories()
{
    uint _1299_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1299_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _2456_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2456_dummy_parameter));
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
    float _2600;
    int _2648;
    int _2655;
    int _2677;
    float _2698;
    float _2820;
    float _2841;
    float2 _2861;
    float2 _2868;
    float2 _2879;
    float2 _2895;
    float2 _2906;
    float2 _2913;
    bool _3070;
    float _3231;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _2549 = cell.x < 0;
            bool _2556;
            if (!_2549)
            {
                _2556 = cell.y < 0;
            }
            else
            {
                _2556 = _2549;
            }
            bool _2565;
            if (!_2556)
            {
                _2565 = cell.x >= mSize.x;
            }
            else
            {
                _2565 = _2556;
            }
            bool _2573;
            if (!_2565)
            {
                _2573 = cell.y >= bandH;
            }
            else
            {
                _2573 = _2565;
            }
            if (_2573)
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
                _2600 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _2600 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _2600;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _2648 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _2655 = rBase - 1;
                    }
                    else
                    {
                        _2655 = rBase + 1;
                    }
                    _2648 = _2655;
                }
                int r = _2648;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _2677 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _2677 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _2677;
                if (rowCode == 0)
                {
                    _2698 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _2698 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _2698;
                bool _2724 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _2735;
                if (!_2724)
                {
                    _2735 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _2735 = _2724;
                }
                if (_2735)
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
                bool2 _2815 = (d <= 1).xx;
                float2 wn = float2(_2815.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _2815.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _2820 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2820 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _2820;
                if (d <= 1)
                {
                    _2841 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2841 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _2841;
                if (d == 0)
                {
                    _2861 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _2868 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2879 = cMin;
                        }
                        else
                        {
                            _2879 = float2(cMin.x, cMax.y);
                        }
                        _2868 = _2879;
                    }
                    _2861 = _2868;
                }
                float2 segA = _2861;
                if (d == 0)
                {
                    _2895 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _2906 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2913 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _2913 = cMax;
                        }
                        _2906 = _2913;
                    }
                    _2895 = _2906;
                }
                float2 segB = _2895;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _2977 = useR.xx;
                    float2 closest = float2(_2977.x ? clR.x : clS.x, _2977.y ? clR.y : clS.y);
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
                            _3070 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _3070 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _3070;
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
                    bool2 _3188 = useR_1.xx;
                    float2 closest_1 = float2(_3188.x ? clR_1.x : clS_1.x, _3188.y ? clR_1.y : clS_1.y);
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
                        _3231 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _3231 = 0.0f;
                    }
                    float endPen_1 = _3231;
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
                    bool2 _3370 = useR_2.xx;
                    float2 closest_2 = float2(_3370.x ? clR_2.x : clS_2.x, _3370.y ? clR_2.y : clS_2.y);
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
    bool _1746 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _1757;
    if (_1746)
    {
        _1757 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _1757 = _1746;
    }
    if (_1757)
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
    bool _3646 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3656;
    if (!_3646)
    {
        _3656 = op0.x >= float(oSize.x);
    }
    else
    {
        _3656 = _3646;
    }
    bool _3665;
    if (!_3656)
    {
        _3665 = op0.y >= float(halfH);
    }
    else
    {
        _3665 = _3656;
    }
    if (_3665)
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
    bool _3730 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3740;
    if (!_3730)
    {
        _3740 = op1.x >= float(oSize.x);
    }
    else
    {
        _3740 = _3730;
    }
    bool _3749;
    if (!_3740)
    {
        _3749 = op1.y >= float(halfH);
    }
    else
    {
        _3749 = _3740;
    }
    if (_3749)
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
    uint _1832_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1832_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1882;
    float _1895;
    float2 _2029;
    float2 _2035;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1882 = f.x;
        }
        else
        {
            _1882 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1895 = f.y;
        }
        else
        {
            _1895 = 1.0f - f.y;
        }
        float weight = _1882 * _1895;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _1925 = i == 0;
        bool _1932;
        if (_1925)
        {
            int4 param_7 = data;
            _1932 = structureDistance(param_7) >= 2;
        }
        else
        {
            _1932 = _1925;
        }
        if (_1932)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _1940 = baseCode == 0;
        bool _1948;
        if (!_1940)
        {
            _1948 = (data.w & 2) == 0;
        }
        else
        {
            _1948 = _1940;
        }
        if (_1948)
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
            _2029 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _2035 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _2041 = (part == 3).xx;
                _2035 = float2(_2041.x ? (-1.0f).xx.x : 1.0f.xx.x, _2041.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _2029 = _2035;
        }
        float2 toward = _2029;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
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

LampShade shadeLamp(int index, float3 pLamp, float3 lampNormal, bool steady)
{
    LampShade s;
    s.lamp = ambient_lamps[index];
    s.isFire = s.lamp.w < 0.0f;
    s.strength = abs(s.lamp.w);
    s.raw = 0.0f;
    float3 toLamp = float3(s.lamp.xy, s.lamp.z * 27.7128124237060546875f) - pLamp;
    s._distance = length(toLamp);
    s.flicker01 = 0.5f;
    if (s.isFire)
    {
        if (!steady)
        {
            s.flicker01 = ambient_flicker[index >> 2][index & 3];
        }
        s.strength *= (0.839999973773956298828125f + (0.300000011920928955078125f * s.flicker01));
    }
    float _6191;
    if (s.isFire)
    {
        _6191 = 1.41999995708465576171875f + (0.07999999821186065673828125f * s.flicker01);
    }
    else
    {
        _6191 = 1.35000002384185791015625f;
    }
    float lampReach = ambient_lamp.y * _6191;
    if (s._distance >= lampReach)
    {
        return s;
    }
    float3 direction = toLamp / max(s._distance, 9.9999997473787516355514526367188e-05f).xxx;
    s.normD = clamp(s._distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
    s.win = clamp(1.0f - (s.normD * s.normD), 0.0f, 1.0f);
    s.falloff = (1.12000000476837158203125f * (s.win * s.win)) / (1.0f + ((11.0f * s.normD) * s.normD));
    s.nearBulb = 1.0f - smoothstep(14.0f, 34.0f, s._distance);
    float _6258;
    if (s.isFire)
    {
        _6258 = clamp((dot(lampNormal, direction) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
    }
    else
    {
        _6258 = clamp((dot(lampNormal, direction) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
    }
    float facing = _6258;
    s.raw = (s.strength * s.falloff) * lerp(facing, 1.0f, s.nearBulb);
    return s;
}

int4 indoorCell(int2 at, int row)
{
    uint _1389_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1389_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1395 = row < 0;
    bool _1406;
    if (!_1395)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1406 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1406 = _1395;
    }
    if (_1406)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

bool inCellPart(int part, float2 localU)
{
    if (part == 0)
    {
        return true;
    }
    float2 _2132;
    if (part == 1)
    {
        _2132 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2138;
        if (part == 2)
        {
            _2138 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2144 = (part == 3).xx;
            _2138 = float2(_2144.x ? (-1.0f).xx.x : 1.0f.xx.x, _2144.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2132 = _2138;
    }
    float2 toward = _2132;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _4198 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_4198.x ? here.x : lampLot.x, _4198.y ? here.y : lampLot.y, _4198.z ? here.z : lampLot.z);
    bool3 _4208 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_4208.x ? lampLot.x : here.x, _4208.y ? lampLot.y : here.y, _4208.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _4222 = depth < 0.0599999986588954925537109375f;
    bool _4231;
    if (!_4222)
    {
        _4231 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _4231 = _4222;
    }
    if (_4231)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _4261;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _4261 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _4261 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _4261) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _4289 = (slab.z & 8) == 0;
    bool _4305;
    if (!_4289)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _4305 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _4305 = _4289;
    }
    bool _4320;
    if (!_4305)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _4320 = !inCellPart(param_5, param_6);
    }
    else
    {
        _4320 = _4305;
    }
    if (_4320)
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
    float _4493;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _4451 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _4458;
        if (_4451)
        {
            _4458 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _4458 = _4451;
        }
        bool between = _4458;
        bool _4461 = onFlatFloor > 0.5f;
        bool _4470;
        if (_4461)
        {
            _4470 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _4470 = _4461;
        }
        bool _4480;
        if (_4470)
        {
            _4480 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _4480 = _4470;
        }
        bool underReceiverFloor = _4480;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _4493 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _4493 = 1.0f;
        }
        float t = _4493;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _4540 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _4547;
        if (_4540)
        {
            _4547 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _4547 = _4540;
        }
        bool slabBetween = _4547;
        bool _4550 = onFlatFloor > 0.5f;
        bool _4558;
        if (_4550)
        {
            _4558 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _4558 = _4550;
        }
        bool _4567;
        if (_4558)
        {
            _4567 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _4567 = _4558;
        }
        bool slabUnderFloor = _4567;
        bool _4570 = slabBetween || slabUnderFloor;
        bool _4576;
        if (_4570)
        {
            _4576 = slab.y != 0;
        }
        else
        {
            _4576 = _4570;
        }
        bool _4589;
        if (_4576)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _4589 = inCellPart(param_14, param_15);
        }
        else
        {
            _4589 = _4576;
        }
        if (_4589)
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

int cellRoom(int4 data, float2 localU)
{
    int room = data.x >> 1;
    int part = data.z & 7;
    if ((room == 0) || (part == 0))
    {
        return room;
    }
    float2 _1486;
    if (part == 1)
    {
        _1486 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1494;
        if (part == 2)
        {
            _1494 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1504 = (part == 3).xx;
            _1494 = float2(_1504.x ? (-1.0f).xx.x : 1.0f.xx.x, _1504.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1486 = _1494;
    }
    float2 toward = _1486;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _1520 = ground.y == 0;
    bool _1528;
    if (!_1520)
    {
        _1528 = (ground.w & 2) == 0;
    }
    else
    {
        _1528 = _1520;
    }
    if (_1528)
    {
        return 0;
    }
    int4 _1534;
    if (row == 0)
    {
        _1534 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _1534 = indoorCell(param, param_1);
    }
    int4 param_2 = _1534;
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
    uint _4633_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _4633_dummy_parameter));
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
    float _4787;
    int _4843;
    float _4864;
    float _4887;
    float _4963;
    int2 _5035;
    float2 _5113;
    for (int i = 0; i < 28; i++)
    {
        bool _4727 = cell.x < 0;
        bool _4733;
        if (_4727)
        {
            _4733 = stepDir.x <= 0;
        }
        else
        {
            _4733 = _4727;
        }
        bool _4748;
        if (!_4733)
        {
            bool _4741 = cell.x >= maskTexSize.x;
            bool _4747;
            if (_4741)
            {
                _4747 = stepDir.x >= 0;
            }
            else
            {
                _4747 = _4741;
            }
            _4748 = _4747;
        }
        else
        {
            _4748 = _4733;
        }
        bool _4761;
        if (!_4748)
        {
            bool _4754 = cell.y < 0;
            bool _4760;
            if (_4754)
            {
                _4760 = stepDir.y <= 0;
            }
            else
            {
                _4760 = _4754;
            }
            _4761 = _4760;
        }
        else
        {
            _4761 = _4748;
        }
        bool _4775;
        if (!_4761)
        {
            bool _4768 = cell.y >= maskBandH;
            bool _4774;
            if (_4768)
            {
                _4774 = stepDir.y >= 0;
            }
            else
            {
                _4774 = _4768;
            }
            _4775 = _4774;
        }
        else
        {
            _4775 = _4761;
        }
        if (_4775)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _4787 = next.x;
        }
        else
        {
            _4787 = next.y;
        }
        float t = _4787;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _4843 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _4843 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _4843 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _4864 = direction.x - direction.y;
                }
                else
                {
                    _4864 = direction.x + direction.y;
                }
                float denom = _4864;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _4887 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _4887 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _4887;
                    bool _4927 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _4934;
                    if (_4927)
                    {
                        _4934 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _4934 = _4927;
                    }
                    if (_4934)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _4950 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _4957;
                        if (_4950)
                        {
                            _4957 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _4957 = _4950;
                        }
                        if (_4957)
                        {
                            if (rowCell == 0)
                            {
                                _4963 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _4963 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _4963;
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
            _5035 = int2(stepDir.x, 0);
        }
        else
        {
            _5035 = int2(0, stepDir.y);
        }
        int2 to = cell + _5035;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _5061 = t > 0.02999999932944774627685546875f;
        bool _5071;
        if (_5061)
        {
            _5071 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _5071 = _5061;
        }
        bool _5078;
        if (_5071)
        {
            _5078 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _5078 = _5071;
        }
        if (_5078)
        {
            float zCross = here.z + (t * rise);
            int param_19 = cellCode0;
            int param_20 = toCode0;
            float base0 = wallBase(param_19, param_20);
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _5113 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _5113 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _5113;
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
            bool _5160 = roomA != roomB;
            bool _5168;
            if (_5160)
            {
                _5168 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _5168 = _5160;
            }
            if (_5168)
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

float peakFirePower(float _distance, float strength, float gain)
{
    float d = _distance / max(ambient_lamp.y * 1.5f, 9.9999997473787516355514526367188e-05f);
    float win = max(0.0f, 1.0f - (d * d));
    return (((((strength * gain) * 1.13999998569488525390625f) * 1.12000000476837158203125f) * win) * win) / (1.0f + ((11.0f * d) * d));
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float lampVisibility(int index, float3 dir, float rEnd, bool fire)
{
    uint _5368_dummy_parameter;
    float size = float(int2(spvTextureSize(contactMap, uint(0), _5368_dummy_parameter)).x >> 3);
    float2 oct = dir.xy / dot(abs(dir), 1.0f.xxx).xx;
    if (dir.z > 0.0f)
    {
        oct = (1.0f.xx - abs(oct.yx)) * ((step(0.0f.xx, oct) * 2.0f) - 1.0f.xx);
    }
    float2 origin = float2(float(index & 7), float(index >> 3)) * size;
    float2 pos = (origin + 1.0f.xx) + (((oct * 0.5f) + 0.5f.xx) * (size - 2.0f));
    int2 q = int2(floor(pos - 0.5f.xx));
    float2 f = frac(pos - 0.5f.xx);
    float4 d0 = contactMap.Load(int3(q, 0));
    float4 d1 = contactMap.Load(int3(q + int2(1, 0), 0));
    float4 d2 = contactMap.Load(int3(q + int2(0, 1), 0));
    float4 d3 = contactMap.Load(int3(q + int2(1, 1), 0));
    float nearDepth = min(min(d0.x, d1.x), min(d2.x, d3.x));
    if (rEnd <= nearDepth)
    {
        return 1.0f;
    }
    float4 lo = lerp(smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d0), smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d1), f.x.xxxx);
    float4 hi = lerp(smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d2), smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d3), f.x.xxxx);
    float shadow = dot(lerp(lo, hi, f.y.xxxx), 0.25f.xxxx);
    float spread = (((fire ? 0.10999999940395355224609375f : 0.07500000298023223876953125f) * max(0.0f, (1.0f / nearDepth) - (1.0f / rEnd))) * size) * 0.2800000011920928955078125f;
    if (spread > 0.64999997615814208984375f)
    {
        float2 u = float2(0.920000016689300537109375f, 0.37999999523162841796875f) * min(3.0f, spread);
        float2 v = float2(-u.y, u.x);
        float2 end = (origin + size.xx) - 1.0f.xx;
        float4 a = contactMap.Load(int3(int2(clamp(pos + u, origin, end)), 0));
        float4 b = contactMap.Load(int3(int2(clamp(pos - u, origin, end)), 0));
        float4 c = contactMap.Load(int3(int2(clamp(pos + v, origin, end)), 0));
        float4 d = contactMap.Load(int3(int2(clamp(pos - v, origin, end)), 0));
        float4 occ = ((smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - a) + smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - b)) + smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - c)) + smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d);
        shadow = lerp(shadow, dot(occ, 0.0625f.xxxx), 0.64999997615814208984375f * smoothstep(0.64999997615814208984375f, 1.60000002384185791015625f, spread));
    }
    return 1.0f - shadow;
}

int2 casterCell(float2 pixel, float2 size)
{
    return clamp(int2(pixel * (float2(128.0f, 64.0f) / size)), int2(0, 0), int2(127, 63));
}

bool crossesCaster(float2 from, float2 to, float2 size)
{
    float2 lo = min(from, to) - 0.00999999977648258209228515625f.xx;
    float2 hi = max(from, to) + 0.00999999977648258209228515625f.xx;
    float2 _5291 = ambient_dynShadowBounds.xy - 4.0f.xx;
    bool _5293 = any(bool2(hi.x < _5291.x, hi.y < _5291.y));
    bool _5305;
    if (!_5293)
    {
        float2 _5302 = ambient_dynShadowBounds.zw + 4.0f.xx;
        _5305 = any(bool2(lo.x > _5302.x, lo.y > _5302.y));
    }
    else
    {
        _5305 = _5293;
    }
    if (_5305)
    {
        return false;
    }
    float2 param = lo;
    float2 param_1 = size;
    int2 first = casterCell(param, param_1) >> int2(2, 2);
    float2 param_2 = hi;
    float2 param_3 = size;
    int2 last = casterCell(param_2, param_3) >> int2(2, 2);
    uint columns = (4294967295u << uint(first.x)) & (4294967295u >> uint(31 - last.x));
    for (int y = first.y; y <= last.y; y++)
    {
        if ((ambient_lampCasters[y >> 2][y & 3] & columns) != 0u)
        {
            return true;
        }
    }
    return false;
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

bool coversCaster(float2 pixel, float2 size)
{
    float2 param = pixel;
    float2 param_1 = size;
    int2 cell = casterCell(param, param_1);
    return (ambient_casterRows[cell.y][cell.x >> 5] & (1u << uint(cell.x & 31))) != 0u;
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _3842 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3852;
    if (!_3842)
    {
        float2 _3849 = wSize - 0.5f.xx;
        _3852 = any(bool2(wp.x >= _3849.x, wp.y >= _3849.y));
    }
    else
    {
        _3852 = _3842;
    }
    if (_3852)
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
    bool _4003 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _4014;
    if (!_4003)
    {
        _4014 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _4014 = _4003;
    }
    bool _4025;
    if (!_4014)
    {
        _4025 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _4025 = _4014;
    }
    bool _4036;
    if (!_4025)
    {
        _4036 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _4036 = _4025;
    }
    if (_4036)
    {
        return;
    }
    bool _4044 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _4054;
    if (!_4044)
    {
        float2 _4051 = wSize + 3.0f.xx;
        _4054 = any(bool2(wpMid.x >= _4051.x, wpMid.y >= _4051.y));
    }
    else
    {
        _4054 = _4044;
    }
    if (_4054)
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

float lampSimVis(int index, float power, float3 here, float3 snowOffset, float3 lampLot, float onFlatFloor, float isVertical, float nUp, float2 horizN, bool isFire, float onSim)
{
    float3 origin = here + float3(horizN * (0.1599999964237213134765625f * isVertical), 0.0f);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float2 wpA = ambient_shadowView.xy + (ambient_lamps[index].xy * ambient_shadowView.z);
    float3 param = origin - snowOffset;
    float2 wpB = ambient_shadowView.xy + (sceneOf(param) * ambient_shadowView.z);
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
    uint _5786_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _5786_dummy_parameter)));
    float lit = 1.0f;
    int param_1 = ambient_lampSlots[index >> 2][index & 3];
    float3 param_2 = outDir;
    float param_3 = rEnd;
    bool param_4 = isFire;
    lit = lampVisibility(param_1, param_2, param_3, param_4);
    bool _5808 = (power * lit) <= 0.001000000047497451305389404296875f;
    bool _5820;
    if (!_5808)
    {
        float2 param_5 = wpA;
        float2 param_6 = wpB;
        float2 param_7 = wSize;
        _5820 = !crossesCaster(param_5, param_6, param_7);
    }
    else
    {
        _5820 = _5808;
    }
    if (_5820)
    {
        return lit;
    }
    bool _5827 = ambient_shadowView.w <= 0.5f;
    bool _5836;
    if (!_5827)
    {
        _5836 = ambient_dynShadowBounds.x > ambient_dynShadowBounds.z;
    }
    else
    {
        _5836 = _5827;
    }
    if (_5836)
    {
        return lit;
    }
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _5865;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _5865 = rayProj / projLen.xx;
    }
    else
    {
        _5865 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _5865;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float maxSteps = (ambient_extent.w > 2.5f) ? 18.0f : 24.0f;
    float steps = min(maxSteps, lerp(8.0f, 24.0f, smoothstep(0.01200000010430812835693359375f, 0.104999996721744537353515625f, power * lit)));
    float drBase = (64.8000030517578125f / steps) / max(projLen * wScale, 20.0f);
    float farAccel = max(0.0f, ((rEnd - rStart) - (steps * drBase)) / ((0.5f * steps) * (steps - 1.0f)));
    uint _5927_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _5927_dummy_parameter)));
    float2 lanes = 1.0f.xx;
    float r = rStart;
    float _6022;
    for (int i = 0; (i < 32) && (r < rEnd); i++)
    {
        float rNext = min((r + drBase) + (farAccel * float(i)), rEnd);
        float stepLen = rNext - r;
        if (stepLen <= 9.9999997473787516355514526367188e-05f)
        {
            break;
        }
        float rMid = r + (0.5f * stepLen);
        r = rNext;
        float3 q = lampLot + (outDir * rMid);
        float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
        float3 param_8 = q;
        float3 param_9 = lampLot;
        bool param_10 = isFire;
        bool _5993 = lampSampleMode(param_8, param_9, param_10) != 1;
        bool _6000;
        if (!_5993)
        {
            _6000 = any(bool2(texel.x < 1.0f.xx.x, texel.y < 1.0f.xx.y));
        }
        else
        {
            _6000 = _5993;
        }
        bool _6010;
        if (!_6000)
        {
            float2 _6007 = gridSize - 1.0f.xx;
            _6010 = any(bool2(texel.x > _6007.x, texel.y > _6007.y));
        }
        else
        {
            _6010 = _6000;
        }
        if (_6010)
        {
            continue;
        }
        float dToReceiver = max(rEnd - rMid, 0.0f);
        if (onSim > 0.5f)
        {
            _6022 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
        }
        else
        {
            _6022 = 1.0f;
        }
        float guard = _6022;
        if (guard <= 0.00999999977648258209228515625f)
        {
            continue;
        }
        float fade = smoothstep(0.0f, 0.180000007152557373046875f, rMid - rStart);
        if (!isFire)
        {
            fade *= smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, length(q.xy - lampLot.xy));
        }
        if ((onFlatFloor <= 0.5f) || (onSim >= 0.5f))
        {
            fade *= smoothstep(0.0f, max(0.1599999964237213134765625f, stepLen * 1.5f), dToReceiver);
        }
        float coneFrac = clamp(dToReceiver / max(dist3D, 0.3499999940395355224609375f), 0.0f, 1.0f);
        float radius = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
        float3 param_11 = lampLot + (simRay * rMid);
        float3 param_12 = simRay * stepLen;
        float param_13 = 0.180000007152557373046875f;
        float param_14 = radius;
        float2 param_15 = rayPerp;
        float param_16 = fade * guard;
        float2 param_17 = wSize;
        float2 param_18 = lanes;
        stepSimCone2(param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18);
        lanes = param_18;
        if (max(lanes.x, lanes.y) <= 0.008000000379979610443115234375f)
        {
            return 0.0f;
        }
    }
    return min(lit, 0.5f * (lanes.x + lanes.y));
}

float3 lampTint(LampShade s)
{
    float3 _6291;
    if (s.isFire)
    {
        _6291 = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), s.flicker01.xxx);
    }
    else
    {
        _6291 = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, s.normD).xxx);
    }
    return _6291;
}

void addLamp(int index, float2 pixel, float3 hereSurf, float3 snowOffset, float3 pLamp, float3 lampNormal, float2 horizN, float onFlatFloor, float isVertical, float nUp, float onDynamicSim, float roofCalm, float inside)
{
    int param = index;
    float3 param_1 = pLamp;
    float3 param_2 = lampNormal;
    bool param_3 = false;
    LampShade s = shadeLamp(param, param_1, param_2, param_3);
    if (s.raw < 0.00120000005699694156646728515625f)
    {
        return;
    }
    if (ambient_extent.z < 0.5f)
    {
        float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
        float _6348;
        if (s.isFire)
        {
            _6348 = fireGainEst;
        }
        else
        {
            _6348 = ambient_lamp.z;
        }
        if ((s.raw * _6348) < 0.0005000000237487256526947021484375f)
        {
            return;
        }
    }
    float3 lampLot = 0.0f.xxx;
    if (ambient_sunLot.w > 0.0f)
    {
        float2 param_4 = s.lamp.xy;
        float param_5 = s.lamp.z;
        bool param_6 = false;
        float2 param_7 = ambient_frame.xy;
        lampLot = lotPoint(param_4, param_5, param_6, param_7);
    }
    float side = 1.0f;
    if (ambient_sunLot.w > 0.0f)
    {
        bool _6388 = roofCalm > 0.20000000298023223876953125f;
        bool _6403;
        if (!_6388)
        {
            bool _6393 = inside < 0.25f;
            bool _6402;
            if (_6393)
            {
                _6402 = hereSurf.z > (lampLot.z + 1.0f);
            }
            else
            {
                _6402 = _6393;
            }
            _6403 = _6402;
        }
        else
        {
            _6403 = _6388;
        }
        bool _6410;
        if (_6403)
        {
            float3 param_8 = lampLot;
            _6410 = indoors(param_8) > 0.25f;
        }
        else
        {
            _6410 = _6403;
        }
        if (_6410)
        {
            return;
        }
        float3 param_9 = hereSurf;
        float3 param_10 = lampLot;
        float param_11 = onFlatFloor;
        side = lampFloorVis(param_9, param_10, param_11);
        if (side <= 0.00999999977648258209228515625f)
        {
            return;
        }
        float3 param_12 = hereSurf;
        float3 param_13 = lampLot;
        float param_14 = onFlatFloor;
        float2 param_15 = horizN;
        side *= lampWallVis(param_12, param_13, param_14, param_15);
        if (side <= 0.00999999977648258209228515625f)
        {
            return;
        }
    }
    float contrib = s.raw * side;
    bool3 _6451 = s.isFire.xxx;
    roomGlow += (float3(_6451.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _6451.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _6451.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((abs(s.lamp.w) * s.win) * s.win) * side) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, contrib)));
    if (contrib < 0.00120000005699694156646728515625f)
    {
        return;
    }
    float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
    maxNearBulb = max(maxNearBulb, s.nearBulb * clamp(((abs(s.lamp.w) * s.falloff) * fade) * side, 0.0f, 1.0f));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float power = contrib * ambient_lamp.z;
    if (s.isFire)
    {
        float gain = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
        float param_16 = s._distance;
        float param_17 = abs(s.lamp.w) * side;
        float param_18 = gain;
        power = peakFirePower(param_16, param_17, param_18);
    }
    int param_19 = index;
    float param_20 = power;
    float3 param_21 = hereSurf;
    float3 param_22 = snowOffset;
    float3 param_23 = lampLot;
    float param_24 = onFlatFloor;
    float param_25 = isVertical;
    float param_26 = nUp;
    float2 param_27 = clearN;
    bool param_28 = s.isFire;
    float param_29 = onDynamicSim;
    float open = side * lampSimVis(param_19, param_20, param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29);
    LampShade param_30 = s;
    float3 colour = lampTint(param_30) * ((s.raw * fade) * open);
    if (s.isFire)
    {
        fireLight += colour;
    }
    else
    {
        lampLight += colour;
    }
}

float3 snowLampLight(float3 light_1, float coverage)
{
    float peak = max(light_1.x, max(light_1.y, light_1.z));
    if ((peak <= 0.2199999988079071044921875f) || (coverage <= 0.001000000047497451305389404296875f))
    {
        return light_1;
    }
    float excess = peak - 0.2199999988079071044921875f;
    float compressed = 0.2199999988079071044921875f + (excess / (1.0f + (2.7999999523162841796875f * excess)));
    return light_1 * lerp(1.0f, compressed / peak, smoothstep(0.001000000047497451305389404296875f, 0.3499999940395355224609375f, coverage));
}

void frag_main()
{
    lampLight = 0.0f.xxx;
    fireLight = 0.0f.xxx;
    roomGlow = 0.0f.xxx;
    maxNearBulb = 0.0f;
    int2 texel = int2(gl_FragCoord.xy);
    light = 0.0f.xxxx;
    layers = float4(-1.0f, 0.0f, 0.0f, 0.0f);
    float _6595;
    if (ambient_extent.w > 0.5f)
    {
        _6595 = ambient_extent.w;
    }
    else
    {
        _6595 = 1.0f;
    }
    float2 param = float2(texel);
    float param_1 = _6595;
    float2 at = termPixel(param, param_1);
    float4 scene = sceneColorMap.Load(int3(clamp(int2(floor(at)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0))), 0));
    if (scene.w > 0.0199999995529651641845703125f)
    {
        layers.x = scene.xyz.x;
        layers.y = scene.xyz.y;
        layers.z = scene.xyz.z;
    }
    uint _6639_dummy_parameter;
    float _6642;
    if (int2(spvTextureSize(objectAoMap, uint(0), _6639_dummy_parameter)).x > 1)
    {
        _6642 = 0.5f * objectAoMap.Load(int3(texel, 0)).x;
    }
    else
    {
        _6642 = 0.5f;
    }
    layers.w = _6642;
    bool _6656 = ambient_lamp.x < 0.5f;
    bool _6663;
    if (!_6656)
    {
        _6663 = ambient_lamp.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _6663 = _6656;
    }
    if (_6663)
    {
        return;
    }
    float _6671;
    if (ambient_extent.w > 0.5f)
    {
        _6671 = ambient_extent.w;
    }
    else
    {
        _6671 = 1.0f;
    }
    float ambScale = _6671;
    float2 param_2 = floor(gl_FragCoord.xy);
    float param_3 = ambScale;
    float2 rawPx = termPixel(param_2, param_3);
    bool _6692 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _6703;
    if (!_6692)
    {
        _6703 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _6703 = _6692;
    }
    if (_6703)
    {
        noSurface();
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_4 = pixel;
    float4 centre = positionAt(param_4);
    if (centre.w > 0.75f)
    {
        noSurface();
        return;
    }
    float scale = ambient_view.z;
    bool _6744 = ambient_drift.y <= 0.0f;
    bool _6753;
    if (_6744)
    {
        uint _6750_dummy_parameter;
        _6753 = int2(spvTextureSize(seasonalSurface, uint(0), _6750_dummy_parameter)).x > 1;
    }
    else
    {
        _6753 = _6744;
    }
    float4 _6754;
    if (_6753)
    {
        _6754 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _6754 = 0.0f.xxxx;
    }
    float4 lift = _6754;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_5 = fullPx;
    int2 param_6 = limitPx;
    int param_7 = kind;
    bool param_8 = onSnow;
    float4 param_9 = centre;
    float _6790 = receiverDepth(param_5, param_6, param_7, param_8, param_9);
    centre = param_9;
    float closedCentreDepth = _6790;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _6810 = centre.w < 0.25f;
    bool _6819;
    if (_6810)
    {
        uint _6816_dummy_parameter;
        _6819 = int2(spvTextureSize(simMaskMap, uint(0), _6816_dummy_parameter)).x > 1;
    }
    else
    {
        _6819 = _6810;
    }
    float4 _6820;
    if (_6819)
    {
        _6820 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _6820 = 0.0f.xxxx;
    }
    float4 sim = _6820;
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
            float3 param_10 = nSurf;
            normal = wrappedNormal(param_10);
            gradJump = 0.0f;
        }
        else
        {
            bool isSprite = centre.w < 0.25f;
            float _6885;
            if (isSprite)
            {
                _6885 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _6885 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _6885;
            float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
            float2 param_11 = pixel - float2(_step, 0.0f);
            float4 leftP = positionAt(param_11);
            float2 param_12 = pixel + float2(_step, 0.0f);
            float4 rightP = positionAt(param_12);
            float2 param_13 = pixel - float2(0.0f, _step);
            float4 upP = positionAt(param_13);
            float2 param_14 = pixel + float2(0.0f, _step);
            float4 downP = positionAt(param_14);
            float3 left = leftP.xyz;
            float3 right = rightP.xyz;
            float3 up = upP.xyz;
            float3 down = downP.xyz;
            bool _6960 = leftP.w < 0.75f;
            bool _6968;
            if (_6960)
            {
                _6968 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _6968 = _6960;
            }
            bool _6979;
            if (_6968)
            {
                _6979 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _6979 = _6968;
            }
            bool lOk = _6979;
            bool _6983 = rightP.w < 0.75f;
            bool _6991;
            if (_6983)
            {
                _6991 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _6991 = _6983;
            }
            bool _7002;
            if (_6991)
            {
                _7002 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _7002 = _6991;
            }
            bool rOk = _7002;
            bool _7006 = upP.w < 0.75f;
            bool _7014;
            if (_7006)
            {
                _7014 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _7014 = _7006;
            }
            bool _7025;
            if (_7014)
            {
                _7025 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _7025 = _7014;
            }
            bool uOk = _7025;
            bool _7029 = downP.w < 0.75f;
            bool _7037;
            if (_7029)
            {
                _7037 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _7037 = _7029;
            }
            bool _7048;
            if (_7037)
            {
                _7048 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _7048 = _7037;
            }
            bool dOk = _7048;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _7084 = lOk && rOk;
            bool _7093;
            if (_7084)
            {
                _7093 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _7093 = _7084;
            }
            bool _7101;
            if (_7093)
            {
                _7101 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _7101 = _7093;
            }
            bool xSmooth = _7101;
            bool _7105 = uOk && dOk;
            bool _7114;
            if (_7105)
            {
                _7114 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _7114 = _7105;
            }
            bool _7121;
            if (_7114)
            {
                _7121 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _7121 = _7114;
            }
            bool ySmooth = _7121;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _7128;
            if (xSmooth)
            {
                _7128 = (right - left) * 0.5f;
            }
            else
            {
                float3 _7137;
                if (lOk)
                {
                    _7137 = p - left;
                }
                else
                {
                    float3 _7145;
                    if (rOk)
                    {
                        _7145 = right - p;
                    }
                    else
                    {
                        _7145 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _7137 = _7145;
                }
                _7128 = _7137;
            }
            float3 dx = _7128;
            float3 _7162;
            if (ySmooth)
            {
                _7162 = (down - up) * 0.5f;
            }
            else
            {
                float3 _7171;
                if (uOk)
                {
                    _7171 = p - up;
                }
                else
                {
                    float3 _7179;
                    if (dOk)
                    {
                        _7179 = down - p;
                    }
                    else
                    {
                        _7179 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _7171 = _7179;
                }
                _7162 = _7171;
            }
            float3 dy = _7162;
            float fineStep = max(1.0f, ambScale);
            bool _7201 = (!lOk) && (!rOk);
            bool _7208;
            if (_7201)
            {
                _7208 = _step > (fineStep + 0.5f);
            }
            else
            {
                _7208 = _7201;
            }
            if (_7208)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_15);
                float2 param_16 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_16);
                bool _7236 = lfP.w < 0.75f;
                bool _7244;
                if (_7236)
                {
                    _7244 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7244 = _7236;
                }
                bool _7255;
                if (_7244)
                {
                    _7255 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _7255 = _7244;
                }
                bool lfOk = _7255;
                bool _7259 = rfP.w < 0.75f;
                bool _7267;
                if (_7259)
                {
                    _7267 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7267 = _7259;
                }
                bool _7278;
                if (_7267)
                {
                    _7278 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _7278 = _7267;
                }
                bool rfOk = _7278;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _7288;
                    if (lfOk && rfOk)
                    {
                        _7288 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _7299;
                        if (lfOk)
                        {
                            _7299 = p - lfP.xyz;
                        }
                        else
                        {
                            _7299 = rfP.xyz - p;
                        }
                        _7288 = _7299;
                    }
                    dx = _7288;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _7320 = (!uOk) && (!dOk);
            bool _7327;
            if (_7320)
            {
                _7327 = _step > (fineStep + 0.5f);
            }
            else
            {
                _7327 = _7320;
            }
            if (_7327)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_17 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_17);
                float2 param_18 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_18);
                bool _7354 = ufP.w < 0.75f;
                bool _7362;
                if (_7354)
                {
                    _7362 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7362 = _7354;
                }
                bool _7373;
                if (_7362)
                {
                    _7373 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _7373 = _7362;
                }
                bool ufOk = _7373;
                bool _7377 = dfP.w < 0.75f;
                bool _7385;
                if (_7377)
                {
                    _7385 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7385 = _7377;
                }
                bool _7396;
                if (_7385)
                {
                    _7396 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _7396 = _7385;
                }
                bool dfOk = _7396;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _7407;
                    if (ufOk && dfOk)
                    {
                        _7407 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _7418;
                        if (ufOk)
                        {
                            _7418 = p - ufP.xyz;
                        }
                        else
                        {
                            _7418 = dfP.xyz - p;
                        }
                        _7407 = _7418;
                    }
                    dy = _7407;
                }
            }
            if (isSprite)
            {
                float step2 = _step * 2.0f;
                float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
                float2 param_19 = pixel - float2(step2, 0.0f);
                float4 l2P = positionAt(param_19);
                float2 param_20 = pixel + float2(step2, 0.0f);
                float4 r2P = positionAt(param_20);
                float2 param_21 = pixel - float2(0.0f, step2);
                float4 u2P = positionAt(param_21);
                float2 param_22 = pixel + float2(0.0f, step2);
                float4 d2P = positionAt(param_22);
                float3 l2 = l2P.xyz;
                float3 r2 = r2P.xyz;
                float3 u2 = u2P.xyz;
                float3 d2 = d2P.xyz;
                bool _7494;
                if (lOk)
                {
                    _7494 = l2P.w < 0.25f;
                }
                else
                {
                    _7494 = lOk;
                }
                bool _7505;
                if (_7494)
                {
                    _7505 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _7505 = _7494;
                }
                bool _7516;
                if (_7505)
                {
                    _7516 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _7516 = _7505;
                }
                bool _7533;
                if (_7516)
                {
                    _7533 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _7533 = _7516;
                }
                bool l2Ok = _7533;
                bool _7541;
                if (rOk)
                {
                    _7541 = r2P.w < 0.25f;
                }
                else
                {
                    _7541 = rOk;
                }
                bool _7552;
                if (_7541)
                {
                    _7552 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _7552 = _7541;
                }
                bool _7563;
                if (_7552)
                {
                    _7563 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _7563 = _7552;
                }
                bool _7580;
                if (_7563)
                {
                    _7580 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _7580 = _7563;
                }
                bool r2Ok = _7580;
                bool _7588;
                if (uOk)
                {
                    _7588 = u2P.w < 0.25f;
                }
                else
                {
                    _7588 = uOk;
                }
                bool _7599;
                if (_7588)
                {
                    _7599 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _7599 = _7588;
                }
                bool _7610;
                if (_7599)
                {
                    _7610 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _7610 = _7599;
                }
                bool _7627;
                if (_7610)
                {
                    _7627 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _7627 = _7610;
                }
                bool u2Ok = _7627;
                bool _7635;
                if (dOk)
                {
                    _7635 = d2P.w < 0.25f;
                }
                else
                {
                    _7635 = dOk;
                }
                bool _7646;
                if (_7635)
                {
                    _7646 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _7646 = _7635;
                }
                bool _7657;
                if (_7646)
                {
                    _7657 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _7657 = _7646;
                }
                bool _7674;
                if (_7657)
                {
                    _7674 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _7674 = _7657;
                }
                bool d2Ok = _7674;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _7697;
                        if (l2Ok)
                        {
                            _7697 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _7697 = 10000.0f;
                        }
                        float errL = _7697;
                        float _7717;
                        if (r2Ok)
                        {
                            _7717 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _7717 = 10000.0f;
                        }
                        float errR = _7717;
                        float3 _7737;
                        if (errR < errL)
                        {
                            float3 _7741;
                            if (r2Ok)
                            {
                                _7741 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _7741 = right - p;
                            }
                            _7737 = _7741;
                        }
                        else
                        {
                            float3 _7755;
                            if (l2Ok)
                            {
                                _7755 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _7755 = p - left;
                            }
                            _7737 = _7755;
                        }
                        dx = _7737;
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
                        float _7790;
                        if (u2Ok)
                        {
                            _7790 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _7790 = 10000.0f;
                        }
                        float errU = _7790;
                        float _7809;
                        if (d2Ok)
                        {
                            _7809 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _7809 = 10000.0f;
                        }
                        float errD = _7809;
                        float3 _7829;
                        if (errD < errU)
                        {
                            float3 _7833;
                            if (d2Ok)
                            {
                                _7833 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _7833 = down - p;
                            }
                            _7829 = _7833;
                        }
                        else
                        {
                            float3 _7847;
                            if (u2Ok)
                            {
                                _7847 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _7847 = p - up;
                            }
                            _7829 = _7847;
                        }
                        dy = _7829;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _7872;
                if (lOk)
                {
                    _7872 = xSmooth || (!rOk);
                }
                else
                {
                    _7872 = lOk;
                }
                bool _7882;
                if (_7872)
                {
                    _7882 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _7882 = _7872;
                }
                if (_7882)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _7898;
                if (rOk)
                {
                    _7898 = xSmooth || (!lOk);
                }
                else
                {
                    _7898 = rOk;
                }
                bool _7908;
                if (_7898)
                {
                    _7908 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _7908 = _7898;
                }
                if (_7908)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _7924;
                if (uOk)
                {
                    _7924 = ySmooth || (!dOk);
                }
                else
                {
                    _7924 = uOk;
                }
                bool _7934;
                if (_7924)
                {
                    _7934 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _7934 = _7924;
                }
                if (_7934)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _7950;
                if (dOk)
                {
                    _7950 = ySmooth || (!uOk);
                }
                else
                {
                    _7950 = dOk;
                }
                bool _7960;
                if (_7950)
                {
                    _7960 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _7960 = _7950;
                }
                if (_7960)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _7971 = xSmooth && l2Ok;
                bool _7982;
                if (_7971)
                {
                    _7982 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _7982 = _7971;
                }
                if (_7982)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _7994 = xSmooth && r2Ok;
                bool _8004;
                if (_7994)
                {
                    _8004 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8004 = _7994;
                }
                if (_8004)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _8016 = ySmooth && u2Ok;
                bool _8026;
                if (_8016)
                {
                    _8026 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8026 = _8016;
                }
                if (_8026)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _8038 = ySmooth && d2Ok;
                bool _8048;
                if (_8038)
                {
                    _8048 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8048 = _8038;
                }
                if (_8048)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _8072;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _8072 = rawCross / rawLen.xxx;
            }
            else
            {
                _8072 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _8072;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _8109;
            if (centre.w > 0.25f)
            {
                _8109 = n_1;
            }
            else
            {
                float3 param_23 = n_1;
                _8109 = wrappedNormal(param_23);
            }
            normal = _8109;
        }
    }
    uint _8121_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8121_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _8128;
    if (hasVoxels)
    {
        int2 param_24 = vSize;
        _8128 = voxelAoRows(param_24);
    }
    else
    {
        _8128 = 1;
    }
    int vAoRows = _8128;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _8170;
    if (centre.w < 0.25f)
    {
        _8170 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _8170 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _8170;
    float2 param_25 = p.xy;
    float param_26 = key;
    bool param_27 = centre.w > 0.25f;
    float2 param_28 = ambient_frame.xy;
    float3 here = lotPoint(param_25, param_26, param_27, param_28);
    if (centre.w < 0.25f)
    {
        float3 param_29 = here;
        float4 param_30 = built;
        here = roomPoint(param_29, param_30);
    }
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _8222 = ambient_sunLot.w > 0.0f;
        bool _8230;
        if (_8222)
        {
            uint _8227_dummy_parameter;
            _8230 = int2(spvTextureSize(overheadMap, uint(0), _8227_dummy_parameter)).x > 1;
        }
        else
        {
            _8230 = _8222;
        }
        if (_8230)
        {
            float2 param_31 = pixel;
            float gAtHere = groundAt(param_31);
            float _8240;
            if (gAtHere > (-10000.0f))
            {
                float2 param_32 = p.xy;
                float param_33 = gAtHere / 27.7128124237060546875f;
                bool param_34 = true;
                float2 param_35 = ambient_frame.xy;
                _8240 = lotPoint(param_32, param_33, param_34, param_35).z;
            }
            else
            {
                float2 param_36 = here.xy;
                float param_37 = ambient_contact.w;
                _8240 = terrainBaseClamped(param_36, param_37);
            }
            float fallbackBaseZ = _8240;
            float2 param_38 = here.xy;
            float param_39 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_38, param_39);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_40 = pixel;
            bool _8282 = groundAt(param_40) < (-10000.0f);
            bool _8291;
            if (!_8282)
            {
                float2 param_41 = pixel + float2(0.0f, 4.0f);
                _8291 = groundAt(param_41) < (-10000.0f);
            }
            else
            {
                _8291 = _8282;
            }
            float _8292;
            if (_8291)
            {
                _8292 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_42 = pixel;
                float param_43 = p.z;
                _8292 = riseAt(param_42, param_43);
            }
            riseHere = _8292;
        }
    }
    float _8320;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _8320 = 1.0f;
    }
    else
    {
        float2 param_44 = pixel;
        float param_45 = here.z;
        float param_46 = scale;
        _8320 = spriteFlatness(param_44, param_45, param_46);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _8320;
    float4 param_47 = lift;
    float3 snowOffset = snowSurfaceOffset(param_47);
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
    int2 param_48 = hereCell;
    int param_49 = 0;
    float param_50 = here.z;
    float hereBase0 = floorAt(param_48, param_49, param_50);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _8385;
    if (candUpperRow < storiesCount)
    {
        int2 param_51 = hereCell;
        int param_52 = candUpperRow;
        float param_53 = -100.0f;
        _8385 = floorAt(param_51, param_52, param_53);
    }
    else
    {
        _8385 = -100.0f;
    }
    float floor2Z = _8385;
    float _8401;
    if (floor2Z > (-50.0f))
    {
        _8401 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _8401 = 0.0f;
    }
    float onLevel2Floor = _8401;
    float _8420;
    if (floor2Z > (-50.0f))
    {
        _8420 = floor2Z;
    }
    else
    {
        float _8428;
        if (candUpperRow < storiesCount)
        {
            _8428 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _8428 = -100.0f;
        }
        _8420 = _8428;
    }
    float seamZ = _8420;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _8446 = builtKind == 1;
    bool _8455;
    if (_8446)
    {
        int2 param_54 = hereCell;
        int param_55 = 1;
        int param_56 = 0;
        _8455 = maskCatAt(param_54, param_55, param_56) != 0;
    }
    else
    {
        _8455 = _8446;
    }
    bool _8464;
    if (_8455)
    {
        _8464 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _8464 = _8455;
    }
    float _8465;
    if (_8464)
    {
        _8465 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _8465 = 0.0f;
    }
    float onRaisedFloor = _8465;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _8485 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _8491;
    if (_8485)
    {
        _8491 = centre.w < 0.25f;
    }
    else
    {
        _8491 = _8485;
    }
    bool _8494 = _8491 && (seamZ > (-50.0f));
    bool _8502;
    if (_8494)
    {
        _8502 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _8502 = _8494;
    }
    bool _8510;
    if (_8502)
    {
        _8510 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _8510 = _8502;
    }
    if (_8510)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_57 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_57);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_58 = belowP.xy;
            float param_59 = belowP.z / 27.7128124237060546875f;
            bool param_60 = false;
            float2 param_61 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_58, param_59, param_60, param_61);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_62 = here + float3(0.0f, 0.0f, testDz);
            float2 param_63 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_64 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_65 = 0.0f;
            float3 param_66;
            float2 param_67;
            float _8598 = matchArchWall(param_62, param_63, param_64, param_65, param_66, param_67);
            float3 tmpPos = param_66;
            float2 tmpN = param_67;
            float rimWall = _8598;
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
    uint _8618_dummy_parameter;
    bool _8626 = ((int2(spvTextureSize(simMaskMap, uint(0), _8618_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _8632;
    if (_8626)
    {
        _8632 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _8632 = _8626;
    }
    bool _8638;
    if (_8632)
    {
        _8638 = centre.w < 0.25f;
    }
    else
    {
        _8638 = _8632;
    }
    if (_8638)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _8655 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _8663;
        if (_8655)
        {
            _8663 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _8663 = _8655;
        }
        bool _8671;
        if (_8663)
        {
            _8671 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _8671 = _8663;
        }
        bool _8679;
        if (_8671)
        {
            _8679 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _8679 = _8671;
        }
        if (_8679)
        {
            uint _8685_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8685_dummy_parameter)));
            bool _8689 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _8696;
            if (_8689)
            {
                _8696 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _8696 = _8689;
            }
            if (_8696)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _8713 = wSelf < 0.99989998340606689453125f;
                bool _8723;
                if (_8713)
                {
                    _8723 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _8723 = _8713;
                }
                if (_8723)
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
        float2 param_68 = p.xy;
        float param_69 = key;
        float2 param_70 = matchedWallN;
        matchedWallPos = builtWallPoint(param_68, param_69, param_70);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _8758 = builtKind == 0;
        bool _8767;
        if (!_8758)
        {
            _8767 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _8767 = _8758;
        }
        bool _8772 = (_8767 && worldSpaceAO) && (!onSnow);
        bool _8778;
        if (_8772)
        {
            _8778 = centre.w < 0.25f;
        }
        else
        {
            _8778 = _8772;
        }
        if (((_8778 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _8795;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _8795 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _8795 = 0.0f;
            }
            float upCheck = _8795;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _8863;
                if (slabRim > 0.5f)
                {
                    _8863 = 0.0f;
                }
                else
                {
                    _8863 = nSurf.x;
                }
                float3 param_71 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_72 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_73 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_74 = _8863;
                float3 param_75;
                float2 param_76;
                float _8876 = matchArchWall(param_71, param_72, param_73, param_74, param_75, param_76);
                matchedWallPos = param_75;
                matchedWallN = param_76;
                archWallMatch = _8876;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _8900;
                    if (slabRim > 0.5f)
                    {
                        _8900 = 0.0f;
                    }
                    else
                    {
                        _8900 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _8900;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_77 = here;
                        int2 param_78 = vSize;
                        int param_79 = vHalfH;
                        float param_80 = vTopMarginHalf;
                        int2 param_81 = vSliceMax;
                        float2 param_82 = lotSz;
                        float param_83 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_77, param_78, param_79, param_80, param_81, param_82, param_83);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _8948 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _8954;
    if (_8948)
    {
        _8954 = centre.w < 0.25f;
    }
    else
    {
        _8954 = _8948;
    }
    bool _8957 = _8954 && (onLevel2Floor < 0.25f);
    bool _8963;
    if (_8957)
    {
        _8963 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _8963 = _8957;
    }
    bool _8967 = _8963 && (riseHere > 108.0f);
    bool _8974;
    if (_8967)
    {
        float3 param_84 = here;
        _8974 = indoors(param_84) < 0.20000000298023223876953125f;
    }
    else
    {
        _8974 = _8967;
    }
    float _8975;
    if (_8974)
    {
        _8975 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _8975 = 0.0f;
    }
    float highRoof = _8975;
    float roofCalm = clamp(max(roofSnow, highRoof), 0.0f, 1.0f);
    if (roofCalm > 0.00999999977648258209228515625f)
    {
        occlusion = lerp(occlusion, 1.0f - ((1.0f - occlusion) * 0.14000000059604644775390625f), roofCalm);
    }
    if (worldSpaceAO && (onLevel2Floor > 0.00999999977648258209228515625f))
    {
        occlusion = lerp(occlusion, 1.0f, onLevel2Floor);
    }
    float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
    float nRight = nSurf.x;
    float3 nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
    float2 _9040;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _9040 = normalize(nLot.xy);
    }
    else
    {
        _9040 = 0.0f.xx;
    }
    float2 horizN = _9040;
    float gableWall = 0.0f;
    bool _9057 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _9063;
    if (_9057)
    {
        _9063 = centre.w < 0.25f;
    }
    else
    {
        _9063 = _9057;
    }
    bool _9072 = ((_9063 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _9078;
    if (_9072)
    {
        _9078 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _9078 = _9072;
    }
    bool _9082 = _9078 && (riseHere > 102.0f);
    bool _9089;
    if (_9082)
    {
        float3 param_85 = here;
        _9089 = indoors(param_85) < 0.20000000298023223876953125f;
    }
    else
    {
        _9089 = _9082;
    }
    if (_9089)
    {
        float upAbs = abs(nUp);
        bool _9096 = upAbs < 0.319999992847442626953125f;
        bool _9103;
        if (_9096)
        {
            _9103 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _9103 = _9096;
        }
        if (_9103)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_86 = here;
                int2 param_87 = vSize;
                int param_88 = vHalfH;
                float param_89 = vTopMarginHalf;
                int2 param_90 = vSliceMax;
                float2 param_91 = lotSz;
                float param_92 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_86, param_87, param_88, param_89, param_90, param_91, param_92);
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
            float3 param_93 = wallViewN;
            normal = normalize(lerp(normal, wrappedNormal(param_93), archWallMatch.xxx));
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
    float inside = 0.0f;
    if (ambient_sunLot.w > 0.0f)
    {
        float2 insideOffset = horizN * (0.25f * isVertical);
        float3 param_94 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_94);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    float3 pLamp = float3(p.xy, ((here.x + here.y) + (0.800000011920928955078125f * here.z)) * 27.7128124237060546875f);
    float lampWrap = lerp(max(0.36000001430511474609375f, 0.7799999713897705078125f * isObjectSprite), 0.37999999523162841796875f, onAvatarMask);
    float3 spriteLampNormal = normalize(lerp(nSurf, float3(0.0f, 0.0f, 1.0f), lampWrap.xxx));
    float3 _9312;
    if (centre.w > 0.25f)
    {
        _9312 = nSurf;
    }
    else
    {
        _9312 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _9312;
    if (((centre.w > 0.25f) && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_95 = pixel;
        float3 param_96 = lampNormal;
        lampNormal = groundLampNormal(param_95, param_96);
    }
    float2 param_97 = pixel;
    uint2 candidates = lampsAt(param_97);
    while ((candidates.x | candidates.y) != 0u)
    {
        uint2 param_98 = candidates;
        int _9357 = nextLamp(param_98);
        candidates = param_98;
        int param_99 = _9357;
        float2 param_100 = pixel;
        float3 param_101 = hereSurf;
        float3 param_102 = snowOffset;
        float3 param_103 = pLamp;
        float3 param_104 = lampNormal;
        float2 param_105 = horizN;
        float param_106 = onFlatFloor;
        float param_107 = isVertical;
        float param_108 = nUp;
        float param_109 = onDynamicSim;
        float param_110 = roofCalm;
        float param_111 = inside;
        addLamp(param_99, param_100, param_101, param_102, param_103, param_104, param_105, param_106, param_107, param_108, param_109, param_110, param_111);
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_112 = lampLight * ambient_lamp.z;
    float param_113 = -lift.z;
    float3 lamps = snowLampLight(param_112, param_113);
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
    light = float4(lamplight + fires, maxNearBulb);
    layers.w += floor((dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) * 16.0f) + 0.5f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.light = light;
    stage_output.layers = layers;
    return stage_output;
}
