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
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> sceneColorMap : register(t13, space2);
SamplerState _sceneColorMap_sampler : register(s13, space2);
Texture2D<float4> objectAoMap : register(t14, space2);
SamplerState _objectAoMap_sampler : register(s14, space2);
Texture2D<float4> slotMap : register(t11, space2);
SamplerState _slotMap_sampler : register(s11, space2);
Texture2D<float4> seasonalSurface : register(t5, space2);
SamplerState _seasonalSurface_sampler : register(s5, space2);
Texture2D<float4> builtSurfaceMap : register(t15, space2);
SamplerState _builtSurfaceMap_sampler : register(s15, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);
Texture2D<float4> shadeMap : register(t12, space2);
SamplerState _shadeMap_sampler : register(s12, space2);
Texture2D<float4> restMap : register(t4, space2);
SamplerState _restMap_sampler : register(s4, space2);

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

uint spvPackHalf2x16(float2 value)
{
    uint2 Packed = f32tof16(value);
    return Packed.x | (Packed.y << 16);
}

float2 spvUnpackHalf2x16(uint value)
{
    return f16tof32(uint2(value & 0xffff, value >> 16));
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
    bool _638 = rawDepth >= 1.0f;
    bool _653;
    if (_638)
    {
        bool _642 = dR2 >= 1.0f;
        bool _652;
        if (!_642)
        {
            _652 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _652 = _642;
        }
        _653 = _652;
    }
    else
    {
        _653 = _638;
    }
    if (_653)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _709 = max(dU2, dD2) < 1.0f;
        bool _717;
        if (_709)
        {
            _717 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _717 = _709;
        }
        if (_717)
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
    bool _800 = bridge < 1.0f;
    bool _808;
    if (_800)
    {
        _808 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _808 = _800;
    }
    return _808 ? bridge : rawDepth;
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
    float _334;
    if (terrain)
    {
        _334 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _334 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _334;
    float _357;
    if (terrain)
    {
        _357 = key;
    }
    else
    {
        _357 = key - (0.800000011920928955078125f * h);
    }
    float s = _357;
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
    int _1196;
    if ((orient & 1) == 0)
    {
        _1196 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1196 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1196;
    int margin = int(ambient_frame.w + 0.5f);
    int _1217;
    if (hTiles > 0)
    {
        _1217 = hTiles + (2 * margin);
    }
    else
    {
        _1217 = size.x;
    }
    return _1217;
}

int indoorStories(int2 size, int bandH)
{
    int _1233;
    if (size.x <= 1)
    {
        _1233 = 2;
    }
    else
    {
        _1233 = max(1, (size.y / (2 * bandH)));
    }
    return _1233;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1267 = width <= 1;
    bool _1274;
    if (!_1267)
    {
        _1274 = at.x < 0;
    }
    else
    {
        _1274 = _1267;
    }
    bool _1281;
    if (!_1274)
    {
        _1281 = at.y < 0;
    }
    else
    {
        _1281 = _1274;
    }
    bool _1289;
    if (!_1281)
    {
        _1289 = at.x >= width;
    }
    else
    {
        _1289 = _1281;
    }
    bool _1297;
    if (!_1289)
    {
        _1297 = at.y >= bandH;
    }
    else
    {
        _1297 = _1289;
    }
    if (_1297)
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
    uint _1367_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1367_dummy_parameter));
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
    float _1395;
    if (code == 0)
    {
        _1395 = fallback;
    }
    else
    {
        _1395 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1395;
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
    bool _1859 = built.w > 0.100000001490116119384765625f;
    bool _1866;
    if (!_1859)
    {
        _1866 = built.x < 0.5f;
    }
    else
    {
        _1866 = _1859;
    }
    if (_1866)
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
    float _1044;
    if (ground < 1.0f)
    {
        _1044 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1044 = -100000.0f;
    }
    return _1044;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2062 = size.x <= 0.0f;
    bool _2069;
    if (!_2062)
    {
        _2069 = size.y <= 0.0f;
    }
    else
    {
        _2069 = _2062;
    }
    if (_2069)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2082;
    if (orientation == 1)
    {
        _2082 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2096;
        if (orientation == 2)
        {
            _2096 = size - _point;
        }
        else
        {
            float2 _2105;
            if (orientation == 3)
            {
                _2105 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2105 = _point;
            }
            _2096 = _2105;
        }
        _2082 = _2096;
    }
    float2 source = _2082;
    uint _2124_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2124_dummy_parameter));
    bool _2131 = mapSize.y >= (mapSize.x * 2);
    bool _2137;
    if (_2131)
    {
        _2137 = mapSize.x > 1;
    }
    else
    {
        _2137 = _2131;
    }
    int2 _2138;
    if (_2137)
    {
        _2138 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2138 = mapSize;
    }
    int2 baseSize = _2138;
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
    float2 _1922;
    if (orientation == 1)
    {
        _1922 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1936;
        if (orientation == 2)
        {
            _1936 = size - _point;
        }
        else
        {
            float2 _1945;
            if (orientation == 3)
            {
                _1945 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1945 = _point;
            }
            _1936 = _1945;
        }
        _1922 = _1936;
    }
    float2 source = _1922;
    bool _1964 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1972;
    if (!_1964)
    {
        _1972 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1972 = _1964;
    }
    if (_1972)
    {
        return fallback;
    }
    uint _1981_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1981_dummy_parameter));
    bool _1988 = mapSize.y >= (mapSize.x * 2);
    bool _1994;
    if (_1988)
    {
        _1994 = mapSize.x > 1;
    }
    else
    {
        _1994 = _1988;
    }
    int2 _1995;
    if (_1994)
    {
        _1995 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1995 = mapSize;
    }
    int2 baseSize = _1995;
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
    float _3244;
    if (slope > 0.100000001490116119384765625f)
    {
        _3244 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _3244 = 0.0f;
    }
    return _3244;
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
    float3 _1061;
    if (lift.z > 0.5f)
    {
        _1061 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1061 = 0.0f.xxx;
    }
    return _1061;
}

int indoorStories()
{
    uint _1250_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1250_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _2210_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2210_dummy_parameter));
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
    float _2354;
    int _2402;
    int _2409;
    int _2431;
    float _2452;
    float _2574;
    float _2595;
    float2 _2615;
    float2 _2622;
    float2 _2633;
    float2 _2649;
    float2 _2660;
    float2 _2667;
    bool _2824;
    float _2986;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _2303 = cell.x < 0;
            bool _2310;
            if (!_2303)
            {
                _2310 = cell.y < 0;
            }
            else
            {
                _2310 = _2303;
            }
            bool _2319;
            if (!_2310)
            {
                _2319 = cell.x >= mSize.x;
            }
            else
            {
                _2319 = _2310;
            }
            bool _2327;
            if (!_2319)
            {
                _2327 = cell.y >= bandH;
            }
            else
            {
                _2327 = _2319;
            }
            if (_2327)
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
                _2354 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _2354 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _2354;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _2402 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _2409 = rBase - 1;
                    }
                    else
                    {
                        _2409 = rBase + 1;
                    }
                    _2402 = _2409;
                }
                int r = _2402;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _2431 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _2431 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _2431;
                if (rowCode == 0)
                {
                    _2452 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _2452 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _2452;
                bool _2478 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _2489;
                if (!_2478)
                {
                    _2489 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _2489 = _2478;
                }
                if (_2489)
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
                bool2 _2569 = (d <= 1).xx;
                float2 wn = float2(_2569.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _2569.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _2574 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2574 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _2574;
                if (d <= 1)
                {
                    _2595 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2595 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _2595;
                if (d == 0)
                {
                    _2615 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _2622 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2633 = cMin;
                        }
                        else
                        {
                            _2633 = float2(cMin.x, cMax.y);
                        }
                        _2622 = _2633;
                    }
                    _2615 = _2622;
                }
                float2 segA = _2615;
                if (d == 0)
                {
                    _2649 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _2660 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2667 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _2667 = cMax;
                        }
                        _2660 = _2667;
                    }
                    _2649 = _2660;
                }
                float2 segB = _2649;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _2731 = useR.xx;
                    float2 closest = float2(_2731.x ? clR.x : clS.x, _2731.y ? clR.y : clS.y);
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
                            _2824 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _2824 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _2824;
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
                    bool2 _2942 = useR_1.xx;
                    float2 closest_1 = float2(_2942.x ? clR_1.x : clS_1.x, _2942.y ? clR_1.y : clS_1.y);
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
                        _2986 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _2986 = 0.0f;
                    }
                    float endPen_1 = _2986;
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
                    bool2 _3125 = useR_2.xx;
                    float2 closest_2 = float2(_3125.x ? clR_2.x : clS_2.x, _3125.y ? clR_2.y : clS_2.y);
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
    bool _1526 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _1537;
    if (_1526)
    {
        _1537 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _1537 = _1526;
    }
    if (_1537)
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
    bool _3401 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3411;
    if (!_3401)
    {
        _3411 = op0.x >= float(oSize.x);
    }
    else
    {
        _3411 = _3401;
    }
    bool _3420;
    if (!_3411)
    {
        _3420 = op0.y >= float(halfH);
    }
    else
    {
        _3420 = _3411;
    }
    if (_3420)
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
    bool _3485 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3495;
    if (!_3485)
    {
        _3495 = op1.x >= float(oSize.x);
    }
    else
    {
        _3495 = _3485;
    }
    bool _3504;
    if (!_3495)
    {
        _3504 = op1.y >= float(halfH);
    }
    else
    {
        _3504 = _3495;
    }
    if (_3504)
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
    uint _1612_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1612_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1662;
    float _1675;
    float2 _1810;
    float2 _1818;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1662 = f.x;
        }
        else
        {
            _1662 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1675 = f.y;
        }
        else
        {
            _1675 = 1.0f - f.y;
        }
        float weight = _1662 * _1675;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _1705 = i == 0;
        bool _1712;
        if (_1705)
        {
            int4 param_7 = data;
            _1712 = structureDistance(param_7) >= 2;
        }
        else
        {
            _1712 = _1705;
        }
        if (_1712)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _1720 = baseCode == 0;
        bool _1728;
        if (!_1720)
        {
            _1728 = (data.w & 2) == 0;
        }
        else
        {
            _1728 = _1720;
        }
        if (_1728)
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
            _1810 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1818 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1828 = (part == 3).xx;
                _1818 = float2(_1828.x ? (-1.0f).xx.x : 1.0f.xx.x, _1828.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1810 = _1818;
        }
        float2 toward = _1810;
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

float4 bytesFromTarget(float4 v)
{
    return float4(lerp(v.xyz * 12.9200000762939453125f, (pow(max(v.xyz, 9.9999999747524270787835121154785e-07f.xxx), 0.4166666567325592041015625f.xxx) * 1.05499994754791259765625f) - 0.054999999701976776123046875f.xxx, step(0.003130800090730190277099609375f.xxx, v.xyz)), v.w);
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
            float tFire = ambient_weather.z;
            float phase = dot(s.lamp.xy, float2(0.037000000476837158203125f, 0.0529999993741512298583984375f));
            float wave = ((0.5f * sin((tFire * 5.69999980926513671875f) + phase)) + (0.319999992847442626953125f * sin(((tFire * 11.30000019073486328125f) + (phase * 1.7000000476837158203125f)) + 1.10000002384185791015625f))) + (0.180000007152557373046875f * sin(((tFire * 19.1000003814697265625f) + (phase * 2.2999999523162841796875f)) + 2.400000095367431640625f));
            s.flicker01 = clamp(0.5f + (0.5f * wave), 0.0f, 1.0f);
        }
        s.strength *= (0.839999973773956298828125f + (0.300000011920928955078125f * s.flicker01));
    }
    float _4502;
    if (s.isFire)
    {
        _4502 = 1.41999995708465576171875f + (0.07999999821186065673828125f * s.flicker01);
    }
    else
    {
        _4502 = 1.35000002384185791015625f;
    }
    float lampReach = ambient_lamp.y * _4502;
    if (s._distance >= lampReach)
    {
        return s;
    }
    float3 direction = toLamp / max(s._distance, 9.9999997473787516355514526367188e-05f).xxx;
    s.normD = clamp(s._distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
    s.win = clamp(1.0f - (s.normD * s.normD), 0.0f, 1.0f);
    s.falloff = (1.12000000476837158203125f * (s.win * s.win)) / (1.0f + ((11.0f * s.normD) * s.normD));
    s.nearBulb = 1.0f - smoothstep(14.0f, 34.0f, s._distance);
    float _4571;
    if (s.isFire)
    {
        _4571 = clamp((dot(lampNormal, direction) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
    }
    else
    {
        _4571 = clamp((dot(lampNormal, direction) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
    }
    float facing = _4571;
    s.raw = (s.strength * s.falloff) * lerp(facing, 1.0f, s.nearBulb);
    return s;
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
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

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _3597 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3607;
    if (!_3597)
    {
        float2 _3604 = wSize - 0.5f.xx;
        _3607 = any(bool2(wp.x >= _3604.x, wp.y >= _3604.y));
    }
    else
    {
        _3607 = _3597;
    }
    if (_3607)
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
    bool _3758 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3769;
    if (!_3758)
    {
        _3769 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3769 = _3758;
    }
    bool _3780;
    if (!_3769)
    {
        _3780 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3780 = _3769;
    }
    bool _3791;
    if (!_3780)
    {
        _3791 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3791 = _3780;
    }
    if (_3791)
    {
        return;
    }
    bool _3799 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3809;
    if (!_3799)
    {
        float2 _3806 = wSize + 3.0f.xx;
        _3809 = any(bool2(wpMid.x >= _3806.x, wpMid.y >= _3806.y));
    }
    else
    {
        _3809 = _3799;
    }
    if (_3809)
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
    uint _4074_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _4074_dummy_parameter)));
    float lit = 1.0f;
    float padS = (2.599999904632568359375f * wScale) + 4.0f;
    float2 _4087 = max(wpA, wpB) + padS.xx;
    bool _4092 = any(bool2(_4087.x < ambient_dynShadowBounds.xy.x, _4087.y < ambient_dynShadowBounds.xy.y));
    bool _4107;
    if (!_4092)
    {
        float2 _4101 = min(wpA, wpB) - padS.xx;
        _4107 = any(bool2(_4101.x > ambient_dynShadowBounds.zw.x, _4101.y > ambient_dynShadowBounds.zw.y));
    }
    else
    {
        _4107 = _4092;
    }
    if (_4107)
    {
        return lit;
    }
    bool _4114 = ambient_shadowView.w <= 0.5f;
    bool _4123;
    if (!_4114)
    {
        _4123 = ambient_dynShadowBounds.x > ambient_dynShadowBounds.z;
    }
    else
    {
        _4123 = _4114;
    }
    if (_4123)
    {
        return lit;
    }
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _4152;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _4152 = rayProj / projLen.xx;
    }
    else
    {
        _4152 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _4152;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float steps = 32.0f;
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float farAccel = max(0.0f, ((rEnd - rStart) - (steps * drBase)) / ((0.5f * steps) * (steps - 1.0f)));
    uint _4196_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _4196_dummy_parameter)));
    float2 lanes = 1.0f.xx;
    float r = rStart;
    float _4291;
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
        float3 param_1 = q;
        float3 param_2 = lampLot;
        bool param_3 = isFire;
        bool _4262 = lampSampleMode(param_1, param_2, param_3) != 1;
        bool _4269;
        if (!_4262)
        {
            _4269 = any(bool2(texel.x < 1.0f.xx.x, texel.y < 1.0f.xx.y));
        }
        else
        {
            _4269 = _4262;
        }
        bool _4279;
        if (!_4269)
        {
            float2 _4276 = gridSize - 1.0f.xx;
            _4279 = any(bool2(texel.x > _4276.x, texel.y > _4276.y));
        }
        else
        {
            _4279 = _4269;
        }
        if (_4279)
        {
            continue;
        }
        float dToReceiver = max(rEnd - rMid, 0.0f);
        if (onSim > 0.5f)
        {
            _4291 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
        }
        else
        {
            _4291 = 1.0f;
        }
        float guard = _4291;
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
        float3 param_4 = lampLot + (simRay * rMid);
        float3 param_5 = simRay * stepLen;
        float param_6 = 0.180000007152557373046875f;
        float param_7 = radius;
        float2 param_8 = rayPerp;
        float param_9 = fade * guard;
        float2 param_10 = wSize;
        float2 param_11 = lanes;
        stepSimCone2(param_4, param_5, param_6, param_7, param_8, param_9, param_10, param_11);
        lanes = param_11;
        if (max(lanes.x, lanes.y) <= 0.008000000379979610443115234375f)
        {
            return 0.0f;
        }
    }
    return min(lit, 0.5f * (lanes.x + lanes.y));
}

float3 lampTint(LampShade s)
{
    float3 _4605;
    if (s.isFire)
    {
        _4605 = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), s.flicker01.xxx);
    }
    else
    {
        _4605 = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, s.normD).xxx);
    }
    return _4605;
}

void addLamp(int index, float side, float kept, float2 pixel, float3 hereSurf, float3 snowOffset, float3 pLamp, float3 lampNormal, float2 horizN, float onFlatFloor, float isVertical, float nUp, float onDynamicSim, float roofCalm, float inside)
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
        float _4708;
        if (s.isFire)
        {
            _4708 = fireGainEst;
        }
        else
        {
            _4708 = ambient_lamp.z;
        }
        if ((s.raw * _4708) < 0.0005000000237487256526947021484375f)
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
    float contrib = s.raw * side;
    bool3 _4751 = s.isFire.xxx;
    roomGlow += (float3(_4751.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _4751.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _4751.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((abs(s.lamp.w) * s.win) * s.win) * side) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, contrib)));
    if (contrib < 0.00120000005699694156646728515625f)
    {
        return;
    }
    float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
    maxNearBulb = max(maxNearBulb, s.nearBulb * clamp(((abs(s.lamp.w) * s.falloff) * fade) * side, 0.0f, 1.0f));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float open = kept;
    if (kept > 0.0040000001899898052215576171875f)
    {
        int param_8 = index;
        float param_9 = 1.0f;
        float3 param_10 = hereSurf;
        float3 param_11 = snowOffset;
        float3 param_12 = lampLot;
        float param_13 = onFlatFloor;
        float param_14 = isVertical;
        float param_15 = nUp;
        float2 param_16 = clearN;
        bool param_17 = s.isFire;
        float param_18 = onDynamicSim;
        float sims = lampSimVis(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18);
        if (sims < 1.0f)
        {
            open = min(kept, sims * side);
        }
    }
    LampShade param_19 = s;
    float3 colour = lampTint(param_19) * ((s.raw * fade) * open);
    if (s.isFire)
    {
        fireLight += colour;
    }
    else
    {
        lampLight += colour;
    }
}

uint lampBitsFromHalf(float v)
{
    return ((spvPackHalf2x16(float2(abs(v), 0.0f)) & 65535u) - 8192u) | ((v < 0.0f) ? 16384u : 0u);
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

void addRest(float4 rest, int first, float2 pixel, float3 hereSurf, float3 snowOffset, float3 pLamp, float3 lampNormal, float2 horizN, float onFlatFloor, float isVertical, float nUp, float onDynamicSim, float roofCalm, float inside)
{
    float param = rest.z;
    float param_1 = rest.w;
    uint2 seen = uint2(lampBitsFromHalf(param), lampBitsFromHalf(param_1));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float4 lampSum = 0.0f.xxxx;
    float4 fireSum = 0.0f.xxxx;
    float2 param_2 = pixel;
    uint2 candidates = lampsAt(param_2);
    float3 _4989;
    while ((candidates.x | candidates.y) != 0u)
    {
        uint2 param_3 = candidates;
        int _4898 = nextLamp(param_3);
        candidates = param_3;
        int index = _4898;
        int bit = index - first;
        if (bit < 0)
        {
            continue;
        }
        bool _4911 = bit < 30;
        bool _4923;
        if (_4911)
        {
            _4923 = (seen[bit / 15] & (1u << uint(bit % 15))) == 0u;
        }
        else
        {
            _4923 = _4911;
        }
        if (_4923)
        {
            continue;
        }
        int param_4 = index;
        float3 param_5 = pLamp;
        float3 param_6 = lampNormal;
        bool param_7 = false;
        LampShade s = shadeLamp(param_4, param_5, param_6, param_7);
        if (s.raw < 0.00120000005699694156646728515625f)
        {
            continue;
        }
        bool3 _4944 = s.isFire.xxx;
        roomGlow += (float3(_4944.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _4944.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _4944.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * (((abs(s.lamp.w) * s.win) * s.win) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, s.raw)));
        float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, s.raw);
        maxNearBulb = max(maxNearBulb, s.nearBulb * clamp((abs(s.lamp.w) * s.falloff) * fade, 0.0f, 1.0f));
        float weight = s.raw * fade;
        if (ambient_sunLot.w > 0.0f)
        {
            float2 param_8 = s.lamp.xy;
            float param_9 = s.lamp.z;
            bool param_10 = false;
            float2 param_11 = ambient_frame.xy;
            _4989 = lotPoint(param_8, param_9, param_10, param_11);
        }
        else
        {
            _4989 = 0.0f.xxx;
        }
        float3 lampLot = _4989;
        int param_12 = index;
        float param_13 = 1.0f;
        float3 param_14 = hereSurf;
        float3 param_15 = snowOffset;
        float3 param_16 = lampLot;
        float param_17 = onFlatFloor;
        float param_18 = isVertical;
        float param_19 = nUp;
        float2 param_20 = clearN;
        bool param_21 = s.isFire;
        float param_22 = onDynamicSim;
        float sims = lampSimVis(param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22);
        LampShade param_23 = s;
        float4 part = float4(lampTint(param_23) * (weight * sims), weight);
        if (s.isFire)
        {
            fireSum += part;
        }
        else
        {
            lampSum += part;
        }
    }
    float3 _5060;
    if (lampSum.w > 0.0f)
    {
        _5060 = lampSum.xyz / lampSum.w.xxx;
    }
    else
    {
        _5060 = float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f);
    }
    lampLight += (_5060 * rest.x);
    float3 _5079;
    if (fireSum.w > 0.0f)
    {
        _5079 = fireSum.xyz / fireSum.w.xxx;
    }
    else
    {
        _5079 = float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f);
    }
    fireLight += (_5079 * rest.y);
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
    float _5109;
    if (ambient_extent.w > 0.5f)
    {
        _5109 = ambient_extent.w;
    }
    else
    {
        _5109 = 1.0f;
    }
    float2 param = float2(texel);
    float param_1 = _5109;
    float2 at = termPixel(param, param_1);
    float4 scene = sceneColorMap.Load(int3(clamp(int2(floor(at)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0))), 0));
    if (scene.w > 0.0199999995529651641845703125f)
    {
        layers.x = scene.xyz.x;
        layers.y = scene.xyz.y;
        layers.z = scene.xyz.z;
    }
    uint _5153_dummy_parameter;
    float _5156;
    if (int2(spvTextureSize(objectAoMap, uint(0), _5153_dummy_parameter)).x > 1)
    {
        _5156 = 0.5f * objectAoMap.Load(int3(texel, 0)).x;
    }
    else
    {
        _5156 = 0.5f;
    }
    layers.w = _5156;
    bool _5170 = ambient_lamp.x < 0.5f;
    bool _5177;
    if (!_5170)
    {
        _5177 = ambient_lamp.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _5177 = _5170;
    }
    if (_5177)
    {
        return;
    }
    float4 slots = slotMap.Load(int3(texel, 0));
    if (slots.x < 0.0f)
    {
        return;
    }
    float _5197;
    if (ambient_extent.w > 0.5f)
    {
        _5197 = ambient_extent.w;
    }
    else
    {
        _5197 = 1.0f;
    }
    float ambScale = _5197;
    float2 param_2 = floor(gl_FragCoord.xy);
    float param_3 = ambScale;
    float2 rawPx = termPixel(param_2, param_3);
    bool _5218 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _5229;
    if (!_5218)
    {
        _5229 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _5229 = _5218;
    }
    if (_5229)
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
    bool _5270 = ambient_drift.y <= 0.0f;
    bool _5279;
    if (_5270)
    {
        uint _5276_dummy_parameter;
        _5279 = int2(spvTextureSize(seasonalSurface, uint(0), _5276_dummy_parameter)).x > 1;
    }
    else
    {
        _5279 = _5270;
    }
    float4 _5280;
    if (_5279)
    {
        _5280 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _5280 = 0.0f.xxxx;
    }
    float4 lift = _5280;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_5 = fullPx;
    int2 param_6 = limitPx;
    int param_7 = kind;
    bool param_8 = onSnow;
    float4 param_9 = centre;
    float _5316 = receiverDepth(param_5, param_6, param_7, param_8, param_9);
    centre = param_9;
    float closedCentreDepth = _5316;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _5336 = centre.w < 0.25f;
    bool _5345;
    if (_5336)
    {
        uint _5342_dummy_parameter;
        _5345 = int2(spvTextureSize(simMaskMap, uint(0), _5342_dummy_parameter)).x > 1;
    }
    else
    {
        _5345 = _5336;
    }
    float4 _5346;
    if (_5345)
    {
        _5346 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _5346 = 0.0f.xxxx;
    }
    float4 sim = _5346;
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
            float _5411;
            if (isSprite)
            {
                _5411 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _5411 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _5411;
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
            bool _5485 = leftP.w < 0.75f;
            bool _5493;
            if (_5485)
            {
                _5493 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _5493 = _5485;
            }
            bool _5504;
            if (_5493)
            {
                _5504 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _5504 = _5493;
            }
            bool lOk = _5504;
            bool _5508 = rightP.w < 0.75f;
            bool _5516;
            if (_5508)
            {
                _5516 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _5516 = _5508;
            }
            bool _5527;
            if (_5516)
            {
                _5527 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _5527 = _5516;
            }
            bool rOk = _5527;
            bool _5531 = upP.w < 0.75f;
            bool _5539;
            if (_5531)
            {
                _5539 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _5539 = _5531;
            }
            bool _5550;
            if (_5539)
            {
                _5550 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _5550 = _5539;
            }
            bool uOk = _5550;
            bool _5554 = downP.w < 0.75f;
            bool _5562;
            if (_5554)
            {
                _5562 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _5562 = _5554;
            }
            bool _5573;
            if (_5562)
            {
                _5573 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _5573 = _5562;
            }
            bool dOk = _5573;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _5609 = lOk && rOk;
            bool _5618;
            if (_5609)
            {
                _5618 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _5618 = _5609;
            }
            bool _5626;
            if (_5618)
            {
                _5626 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _5626 = _5618;
            }
            bool xSmooth = _5626;
            bool _5630 = uOk && dOk;
            bool _5639;
            if (_5630)
            {
                _5639 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _5639 = _5630;
            }
            bool _5646;
            if (_5639)
            {
                _5646 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _5646 = _5639;
            }
            bool ySmooth = _5646;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _5653;
            if (xSmooth)
            {
                _5653 = (right - left) * 0.5f;
            }
            else
            {
                float3 _5662;
                if (lOk)
                {
                    _5662 = p - left;
                }
                else
                {
                    float3 _5670;
                    if (rOk)
                    {
                        _5670 = right - p;
                    }
                    else
                    {
                        _5670 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _5662 = _5670;
                }
                _5653 = _5662;
            }
            float3 dx = _5653;
            float3 _5687;
            if (ySmooth)
            {
                _5687 = (down - up) * 0.5f;
            }
            else
            {
                float3 _5696;
                if (uOk)
                {
                    _5696 = p - up;
                }
                else
                {
                    float3 _5704;
                    if (dOk)
                    {
                        _5704 = down - p;
                    }
                    else
                    {
                        _5704 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _5696 = _5704;
                }
                _5687 = _5696;
            }
            float3 dy = _5687;
            float fineStep = max(1.0f, ambScale);
            bool _5726 = (!lOk) && (!rOk);
            bool _5733;
            if (_5726)
            {
                _5733 = _step > (fineStep + 0.5f);
            }
            else
            {
                _5733 = _5726;
            }
            if (_5733)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_15);
                float2 param_16 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_16);
                bool _5761 = lfP.w < 0.75f;
                bool _5769;
                if (_5761)
                {
                    _5769 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5769 = _5761;
                }
                bool _5780;
                if (_5769)
                {
                    _5780 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _5780 = _5769;
                }
                bool lfOk = _5780;
                bool _5784 = rfP.w < 0.75f;
                bool _5792;
                if (_5784)
                {
                    _5792 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5792 = _5784;
                }
                bool _5803;
                if (_5792)
                {
                    _5803 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _5803 = _5792;
                }
                bool rfOk = _5803;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _5813;
                    if (lfOk && rfOk)
                    {
                        _5813 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _5824;
                        if (lfOk)
                        {
                            _5824 = p - lfP.xyz;
                        }
                        else
                        {
                            _5824 = rfP.xyz - p;
                        }
                        _5813 = _5824;
                    }
                    dx = _5813;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _5845 = (!uOk) && (!dOk);
            bool _5852;
            if (_5845)
            {
                _5852 = _step > (fineStep + 0.5f);
            }
            else
            {
                _5852 = _5845;
            }
            if (_5852)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_17 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_17);
                float2 param_18 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_18);
                bool _5879 = ufP.w < 0.75f;
                bool _5887;
                if (_5879)
                {
                    _5887 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5887 = _5879;
                }
                bool _5898;
                if (_5887)
                {
                    _5898 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _5898 = _5887;
                }
                bool ufOk = _5898;
                bool _5902 = dfP.w < 0.75f;
                bool _5910;
                if (_5902)
                {
                    _5910 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5910 = _5902;
                }
                bool _5921;
                if (_5910)
                {
                    _5921 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _5921 = _5910;
                }
                bool dfOk = _5921;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _5932;
                    if (ufOk && dfOk)
                    {
                        _5932 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _5943;
                        if (ufOk)
                        {
                            _5943 = p - ufP.xyz;
                        }
                        else
                        {
                            _5943 = dfP.xyz - p;
                        }
                        _5932 = _5943;
                    }
                    dy = _5932;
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
                bool _6019;
                if (lOk)
                {
                    _6019 = l2P.w < 0.25f;
                }
                else
                {
                    _6019 = lOk;
                }
                bool _6030;
                if (_6019)
                {
                    _6030 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _6030 = _6019;
                }
                bool _6041;
                if (_6030)
                {
                    _6041 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _6041 = _6030;
                }
                bool _6058;
                if (_6041)
                {
                    _6058 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _6058 = _6041;
                }
                bool l2Ok = _6058;
                bool _6066;
                if (rOk)
                {
                    _6066 = r2P.w < 0.25f;
                }
                else
                {
                    _6066 = rOk;
                }
                bool _6077;
                if (_6066)
                {
                    _6077 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _6077 = _6066;
                }
                bool _6088;
                if (_6077)
                {
                    _6088 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _6088 = _6077;
                }
                bool _6105;
                if (_6088)
                {
                    _6105 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _6105 = _6088;
                }
                bool r2Ok = _6105;
                bool _6113;
                if (uOk)
                {
                    _6113 = u2P.w < 0.25f;
                }
                else
                {
                    _6113 = uOk;
                }
                bool _6124;
                if (_6113)
                {
                    _6124 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _6124 = _6113;
                }
                bool _6135;
                if (_6124)
                {
                    _6135 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _6135 = _6124;
                }
                bool _6152;
                if (_6135)
                {
                    _6152 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _6152 = _6135;
                }
                bool u2Ok = _6152;
                bool _6160;
                if (dOk)
                {
                    _6160 = d2P.w < 0.25f;
                }
                else
                {
                    _6160 = dOk;
                }
                bool _6171;
                if (_6160)
                {
                    _6171 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _6171 = _6160;
                }
                bool _6182;
                if (_6171)
                {
                    _6182 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _6182 = _6171;
                }
                bool _6199;
                if (_6182)
                {
                    _6199 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _6199 = _6182;
                }
                bool d2Ok = _6199;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _6222;
                        if (l2Ok)
                        {
                            _6222 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _6222 = 10000.0f;
                        }
                        float errL = _6222;
                        float _6242;
                        if (r2Ok)
                        {
                            _6242 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _6242 = 10000.0f;
                        }
                        float errR = _6242;
                        float3 _6262;
                        if (errR < errL)
                        {
                            float3 _6266;
                            if (r2Ok)
                            {
                                _6266 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _6266 = right - p;
                            }
                            _6262 = _6266;
                        }
                        else
                        {
                            float3 _6280;
                            if (l2Ok)
                            {
                                _6280 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _6280 = p - left;
                            }
                            _6262 = _6280;
                        }
                        dx = _6262;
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
                        float _6315;
                        if (u2Ok)
                        {
                            _6315 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _6315 = 10000.0f;
                        }
                        float errU = _6315;
                        float _6334;
                        if (d2Ok)
                        {
                            _6334 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _6334 = 10000.0f;
                        }
                        float errD = _6334;
                        float3 _6354;
                        if (errD < errU)
                        {
                            float3 _6358;
                            if (d2Ok)
                            {
                                _6358 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _6358 = down - p;
                            }
                            _6354 = _6358;
                        }
                        else
                        {
                            float3 _6372;
                            if (u2Ok)
                            {
                                _6372 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _6372 = p - up;
                            }
                            _6354 = _6372;
                        }
                        dy = _6354;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _6397;
                if (lOk)
                {
                    _6397 = xSmooth || (!rOk);
                }
                else
                {
                    _6397 = lOk;
                }
                bool _6407;
                if (_6397)
                {
                    _6407 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6407 = _6397;
                }
                if (_6407)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _6423;
                if (rOk)
                {
                    _6423 = xSmooth || (!lOk);
                }
                else
                {
                    _6423 = rOk;
                }
                bool _6433;
                if (_6423)
                {
                    _6433 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6433 = _6423;
                }
                if (_6433)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _6449;
                if (uOk)
                {
                    _6449 = ySmooth || (!dOk);
                }
                else
                {
                    _6449 = uOk;
                }
                bool _6459;
                if (_6449)
                {
                    _6459 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6459 = _6449;
                }
                if (_6459)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _6475;
                if (dOk)
                {
                    _6475 = ySmooth || (!uOk);
                }
                else
                {
                    _6475 = dOk;
                }
                bool _6485;
                if (_6475)
                {
                    _6485 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6485 = _6475;
                }
                if (_6485)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _6496 = xSmooth && l2Ok;
                bool _6507;
                if (_6496)
                {
                    _6507 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6507 = _6496;
                }
                if (_6507)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _6519 = xSmooth && r2Ok;
                bool _6529;
                if (_6519)
                {
                    _6529 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6529 = _6519;
                }
                if (_6529)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _6541 = ySmooth && u2Ok;
                bool _6551;
                if (_6541)
                {
                    _6551 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6551 = _6541;
                }
                if (_6551)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _6563 = ySmooth && d2Ok;
                bool _6573;
                if (_6563)
                {
                    _6573 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6573 = _6563;
                }
                if (_6573)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _6598;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _6598 = rawCross / rawLen.xxx;
            }
            else
            {
                _6598 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _6598;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _6635;
            if (centre.w > 0.25f)
            {
                _6635 = n_1;
            }
            else
            {
                float3 param_23 = n_1;
                _6635 = wrappedNormal(param_23);
            }
            normal = _6635;
        }
    }
    uint _6647_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6647_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _6654;
    if (hasVoxels)
    {
        int2 param_24 = vSize;
        _6654 = voxelAoRows(param_24);
    }
    else
    {
        _6654 = 1;
    }
    int vAoRows = _6654;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _6696;
    if (centre.w < 0.25f)
    {
        _6696 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _6696 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _6696;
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
        bool _6748 = ambient_sunLot.w > 0.0f;
        bool _6756;
        if (_6748)
        {
            uint _6753_dummy_parameter;
            _6756 = int2(spvTextureSize(overheadMap, uint(0), _6753_dummy_parameter)).x > 1;
        }
        else
        {
            _6756 = _6748;
        }
        if (_6756)
        {
            float2 param_31 = pixel;
            float gAtHere = groundAt(param_31);
            float _6766;
            if (gAtHere > (-10000.0f))
            {
                float2 param_32 = p.xy;
                float param_33 = gAtHere / 27.7128124237060546875f;
                bool param_34 = true;
                float2 param_35 = ambient_frame.xy;
                _6766 = lotPoint(param_32, param_33, param_34, param_35).z;
            }
            else
            {
                float2 param_36 = here.xy;
                float param_37 = ambient_contact.w;
                _6766 = terrainBaseClamped(param_36, param_37);
            }
            float fallbackBaseZ = _6766;
            float2 param_38 = here.xy;
            float param_39 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_38, param_39);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_40 = pixel;
            bool _6808 = groundAt(param_40) < (-10000.0f);
            bool _6817;
            if (!_6808)
            {
                float2 param_41 = pixel + float2(0.0f, 4.0f);
                _6817 = groundAt(param_41) < (-10000.0f);
            }
            else
            {
                _6817 = _6808;
            }
            float _6818;
            if (_6817)
            {
                _6818 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_42 = pixel;
                float param_43 = p.z;
                _6818 = riseAt(param_42, param_43);
            }
            riseHere = _6818;
        }
    }
    float _6846;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _6846 = 1.0f;
    }
    else
    {
        float2 param_44 = pixel;
        float param_45 = here.z;
        float param_46 = scale;
        _6846 = spriteFlatness(param_44, param_45, param_46);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _6846;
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
    float _6911;
    if (candUpperRow < storiesCount)
    {
        int2 param_51 = hereCell;
        int param_52 = candUpperRow;
        float param_53 = -100.0f;
        _6911 = floorAt(param_51, param_52, param_53);
    }
    else
    {
        _6911 = -100.0f;
    }
    float floor2Z = _6911;
    float _6927;
    if (floor2Z > (-50.0f))
    {
        _6927 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _6927 = 0.0f;
    }
    float onLevel2Floor = _6927;
    float _6946;
    if (floor2Z > (-50.0f))
    {
        _6946 = floor2Z;
    }
    else
    {
        float _6954;
        if (candUpperRow < storiesCount)
        {
            _6954 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _6954 = -100.0f;
        }
        _6946 = _6954;
    }
    float seamZ = _6946;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _6972 = builtKind == 1;
    bool _6981;
    if (_6972)
    {
        int2 param_54 = hereCell;
        int param_55 = 1;
        int param_56 = 0;
        _6981 = maskCatAt(param_54, param_55, param_56) != 0;
    }
    else
    {
        _6981 = _6972;
    }
    bool _6990;
    if (_6981)
    {
        _6990 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _6990 = _6981;
    }
    float _6991;
    if (_6990)
    {
        _6991 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _6991 = 0.0f;
    }
    float onRaisedFloor = _6991;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _7011 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _7017;
    if (_7011)
    {
        _7017 = centre.w < 0.25f;
    }
    else
    {
        _7017 = _7011;
    }
    bool _7020 = _7017 && (seamZ > (-50.0f));
    bool _7028;
    if (_7020)
    {
        _7028 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _7028 = _7020;
    }
    bool _7036;
    if (_7028)
    {
        _7036 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _7036 = _7028;
    }
    if (_7036)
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
            float _7124 = matchArchWall(param_62, param_63, param_64, param_65, param_66, param_67);
            float3 tmpPos = param_66;
            float2 tmpN = param_67;
            float rimWall = _7124;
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
    uint _7144_dummy_parameter;
    bool _7152 = ((int2(spvTextureSize(simMaskMap, uint(0), _7144_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _7158;
    if (_7152)
    {
        _7158 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _7158 = _7152;
    }
    bool _7164;
    if (_7158)
    {
        _7164 = centre.w < 0.25f;
    }
    else
    {
        _7164 = _7158;
    }
    if (_7164)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _7181 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _7189;
        if (_7181)
        {
            _7189 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _7189 = _7181;
        }
        bool _7197;
        if (_7189)
        {
            _7197 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _7197 = _7189;
        }
        bool _7205;
        if (_7197)
        {
            _7205 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _7205 = _7197;
        }
        if (_7205)
        {
            uint _7211_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _7211_dummy_parameter)));
            bool _7215 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _7222;
            if (_7215)
            {
                _7222 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _7222 = _7215;
            }
            if (_7222)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _7239 = wSelf < 0.99989998340606689453125f;
                bool _7249;
                if (_7239)
                {
                    _7249 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _7249 = _7239;
                }
                if (_7249)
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
        bool _7284 = builtKind == 0;
        bool _7293;
        if (!_7284)
        {
            _7293 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _7293 = _7284;
        }
        bool _7298 = (_7293 && worldSpaceAO) && (!onSnow);
        bool _7304;
        if (_7298)
        {
            _7304 = centre.w < 0.25f;
        }
        else
        {
            _7304 = _7298;
        }
        if (((_7304 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _7321;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _7321 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _7321 = 0.0f;
            }
            float upCheck = _7321;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _7389;
                if (slabRim > 0.5f)
                {
                    _7389 = 0.0f;
                }
                else
                {
                    _7389 = nSurf.x;
                }
                float3 param_71 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_72 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_73 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_74 = _7389;
                float3 param_75;
                float2 param_76;
                float _7402 = matchArchWall(param_71, param_72, param_73, param_74, param_75, param_76);
                matchedWallPos = param_75;
                matchedWallN = param_76;
                archWallMatch = _7402;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _7426;
                    if (slabRim > 0.5f)
                    {
                        _7426 = 0.0f;
                    }
                    else
                    {
                        _7426 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _7426;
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
    bool _7474 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _7480;
    if (_7474)
    {
        _7480 = centre.w < 0.25f;
    }
    else
    {
        _7480 = _7474;
    }
    bool _7483 = _7480 && (onLevel2Floor < 0.25f);
    bool _7489;
    if (_7483)
    {
        _7489 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _7489 = _7483;
    }
    bool _7493 = _7489 && (riseHere > 108.0f);
    bool _7500;
    if (_7493)
    {
        float3 param_84 = here;
        _7500 = indoors(param_84) < 0.20000000298023223876953125f;
    }
    else
    {
        _7500 = _7493;
    }
    float _7501;
    if (_7500)
    {
        _7501 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _7501 = 0.0f;
    }
    float highRoof = _7501;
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
    float2 _7566;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _7566 = normalize(nLot.xy);
    }
    else
    {
        _7566 = 0.0f.xx;
    }
    float2 horizN = _7566;
    float gableWall = 0.0f;
    bool _7583 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _7589;
    if (_7583)
    {
        _7589 = centre.w < 0.25f;
    }
    else
    {
        _7589 = _7583;
    }
    bool _7598 = ((_7589 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _7604;
    if (_7598)
    {
        _7604 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _7604 = _7598;
    }
    bool _7608 = _7604 && (riseHere > 102.0f);
    bool _7615;
    if (_7608)
    {
        float3 param_85 = here;
        _7615 = indoors(param_85) < 0.20000000298023223876953125f;
    }
    else
    {
        _7615 = _7608;
    }
    if (_7615)
    {
        float upAbs = abs(nUp);
        bool _7622 = upAbs < 0.319999992847442626953125f;
        bool _7629;
        if (_7622)
        {
            _7629 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _7629 = _7622;
        }
        if (_7629)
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
    float3 _7840;
    if (centre.w > 0.25f)
    {
        _7840 = nSurf;
    }
    else
    {
        _7840 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _7840;
    if (((centre.w > 0.25f) && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_95 = pixel;
        float3 param_96 = lampNormal;
        lampNormal = groundLampNormal(param_95, param_96);
    }
    float4 param_97 = shadeMap.Load(int3(texel, 0));
    float4 shades = bytesFromTarget(param_97);
    int last = -1;
    int i = 0;
    for (;;)
    {
        bool _7884 = i < 4;
        bool _7891;
        if (_7884)
        {
            _7891 = slots[i] >= 0.0f;
        }
        else
        {
            _7891 = _7884;
        }
        if (_7891)
        {
            last = int(slots[i] * 0.0625f);
            int param_98 = last;
            float param_99 = (slots[i] - (16.0f * float(last))) * 0.064516127109527587890625f;
            float param_100 = shades[i];
            float2 param_101 = pixel;
            float3 param_102 = hereSurf;
            float3 param_103 = snowOffset;
            float3 param_104 = pLamp;
            float3 param_105 = lampNormal;
            float2 param_106 = horizN;
            float param_107 = onFlatFloor;
            float param_108 = isVertical;
            float param_109 = nUp;
            float param_110 = onDynamicSim;
            float param_111 = roofCalm;
            float param_112 = inside;
            addLamp(param_98, param_99, param_100, param_101, param_102, param_103, param_104, param_105, param_106, param_107, param_108, param_109, param_110, param_111, param_112);
            i++;
            continue;
        }
        else
        {
            break;
        }
    }
    bool _7943 = slots.w >= 0.0f;
    bool _7952;
    if (_7943)
    {
        uint _7949_dummy_parameter;
        _7952 = int2(spvTextureSize(restMap, uint(0), _7949_dummy_parameter)).x > 1;
    }
    else
    {
        _7952 = _7943;
    }
    if (_7952)
    {
        float4 param_113 = restMap.Load(int3(texel, 0));
        int param_114 = last + 1;
        float2 param_115 = pixel;
        float3 param_116 = hereSurf;
        float3 param_117 = snowOffset;
        float3 param_118 = pLamp;
        float3 param_119 = lampNormal;
        float2 param_120 = horizN;
        float param_121 = onFlatFloor;
        float param_122 = isVertical;
        float param_123 = nUp;
        float param_124 = onDynamicSim;
        float param_125 = roofCalm;
        float param_126 = inside;
        addRest(param_113, param_114, param_115, param_116, param_117, param_118, param_119, param_120, param_121, param_122, param_123, param_124, param_125, param_126);
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_127 = lampLight * ambient_lamp.z;
    float param_128 = -lift.z;
    float3 lamps = snowLampLight(param_127, param_128);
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
