struct GroundCover
{
    float paved;
    float water;
    float cement;
};

static const GroundCover _842 = { 0.0f, 0.0f, 0.0f };
static const float2 _1562[8] = { float2(1.0f, 0.0f), 0.707106769084930419921875f.xx, float2(0.0f, 1.0f), float2(-0.707106769084930419921875f, 0.707106769084930419921875f), float2(-1.0f, 0.0f), (-0.707106769084930419921875f).xx, float2(0.0f, -1.0f), float2(0.707106769084930419921875f, -0.707106769084930419921875f) };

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
    float4 ambient_season : packoffset(c12);
    float4 ambient_lamps[64] : packoffset(c13);
    float4 ambient_prints[16] : packoffset(c77);
    float4 ambient_seasonExtra : packoffset(c93);
    float4 ambient_seasonExtra2 : packoffset(c94);
    float4 ambient_shadowView : packoffset(c95);
    float4 ambient_prevView : packoffset(c96);
    float4 ambient_outdoorTint : packoffset(c97);
};

Texture2D<float4> indoorMap : register(t1, space2);
SamplerState _indoorMap_sampler : register(s1, space2);
Texture2D<float4> overheadMap : register(t2, space2);
SamplerState _overheadMap_sampler : register(s2, space2);
Texture2D<float4> surMask : register(t3, space2);
SamplerState _surMask_sampler : register(s3, space2);
Texture2D<float4> heightMap : register(t0, space2);
SamplerState _heightMap_sampler : register(s0, space2);

static float4 gl_FragCoord;
static float4 field0;
static float4 field1;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 field0 : SV_Target0;
    float4 field1 : SV_Target1;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _660 = size.x <= 0.0f;
    bool _667;
    if (!_660)
    {
        _667 = size.y <= 0.0f;
    }
    else
    {
        _667 = _660;
    }
    if (_667)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _680;
    if (orientation == 1)
    {
        _680 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _694;
        if (orientation == 2)
        {
            _694 = size - _point;
        }
        else
        {
            float2 _703;
            if (orientation == 3)
            {
                _703 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _703 = _point;
            }
            _694 = _703;
        }
        _680 = _694;
    }
    float2 source = _680;
    uint _723_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _723_dummy_parameter));
    bool _730 = mapSize.y >= (mapSize.x * 2);
    bool _736;
    if (_730)
    {
        _736 = mapSize.x > 1;
    }
    else
    {
        _736 = _730;
    }
    int2 _737;
    if (_736)
    {
        _737 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _737 = mapSize;
    }
    int2 baseSize = _737;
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

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _152;
    if ((orient & 1) == 0)
    {
        _152 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _152 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _152;
    int margin = int(ambient_frame.w + 0.5f);
    int _175;
    if (hTiles > 0)
    {
        _175 = hTiles + (2 * margin);
    }
    else
    {
        _175 = size.x;
    }
    return _175;
}

int indoorStories(int2 size, int bandH)
{
    int _192;
    if (size.x <= 1)
    {
        _192 = 2;
    }
    else
    {
        _192 = max(1, (size.y / (2 * bandH)));
    }
    return _192;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _212 = width <= 1;
    bool _219;
    if (!_212)
    {
        _219 = at.x < 0;
    }
    else
    {
        _219 = _212;
    }
    bool _226;
    if (!_219)
    {
        _226 = at.y < 0;
    }
    else
    {
        _226 = _219;
    }
    bool _234;
    if (!_226)
    {
        _234 = at.x >= width;
    }
    else
    {
        _234 = _226;
    }
    bool _242;
    if (!_234)
    {
        _242 = at.y >= bandH;
    }
    else
    {
        _242 = _234;
    }
    if (_242)
    {
        return int4(0, 0, 0, 0);
    }
    return int4((indoorMap.Load(int3(int2(at.x, at.y + (row * bandH)), 0)) * 255.0f) + 0.5f.xxxx);
}

int structureDistance(int4 ground)
{
    return ground.w >> 4;
}

float indoors(float3 lot)
{
    uint _309_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _309_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _361;
    float _374;
    float2 _509;
    float2 _517;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _361 = f.x;
        }
        else
        {
            _361 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _374 = f.y;
        }
        else
        {
            _374 = 1.0f - f.y;
        }
        float weight = _361 * _374;
        if (weight == 0.0f)
        {
            continue;
        }
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _409 = i == 0;
        bool _416;
        if (_409)
        {
            int4 param_7 = data;
            _416 = structureDistance(param_7) >= 2;
        }
        else
        {
            _416 = _409;
        }
        if (_416)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _424 = baseCode == 0;
        bool _432;
        if (!_424)
        {
            _432 = (data.w & 2) == 0;
        }
        else
        {
            _432 = _424;
        }
        if (_432)
        {
            continue;
        }
        float ground = ambient_contact.w + (float(baseCode - 1) / 8.0f);
        if (lot.z > ((ground + (float(stories) * 2.9500000476837158203125f)) - 0.100000001490116119384765625f))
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
            _509 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _517 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _528 = (part == 3).xx;
                _517 = float2(_528.x ? (-1.0f).xx.x : 1.0f.xx.x, _528.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _509 = _517;
        }
        float2 toward = _509;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

float topAt(float2 at)
{
    uint _1465_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _1465_dummy_parameter)));
    return (0.5f - heightMap.Sample(_heightMap_sampler, ((at + ambient_frame.w.xx) * ambient_frame.z) / gridSize).x) * 128.0f;
}

float wallBank(float2 q, float base)
{
    float2 param = q + float2(0.680000007152557373046875f, 0.0f);
    float2 param_1 = q - float2(0.680000007152557373046875f, 0.0f);
    float2 param_2 = q + float2(0.0f, 0.680000007152557373046875f);
    float2 param_3 = q - float2(0.0f, 0.680000007152557373046875f);
    float2 param_4 = q + 0.4799999892711639404296875f.xx;
    float2 param_5 = q - 0.4799999892711639404296875f.xx;
    float2 param_6 = q + float2(0.4799999892711639404296875f, -0.4799999892711639404296875f);
    float2 param_7 = q - float2(0.4799999892711639404296875f, -0.4799999892711639404296875f);
    float nearCheck = max(max(max(topAt(param), topAt(param_1)), max(topAt(param_2), topAt(param_3))), max(max(topAt(param_4), topAt(param_5)), max(topAt(param_6), topAt(param_7))));
    if (nearCheck <= (base + 0.25f))
    {
        return 0.0f;
    }
    float r1 = 0.0f;
    float r2 = 0.0f;
    float r3 = 0.0f;
    for (int i = 0; i < 8; i++)
    {
        float2 d = _1562[i];
        float2 param_8 = q + (d * 0.180000007152557373046875f);
        r1 += smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, topAt(param_8) - base);
        float2 param_9 = q + (d * 0.36000001430511474609375f);
        r2 += smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, topAt(param_9) - base);
        float2 param_10 = q + (d * 0.540000021457672119140625f);
        r3 += smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, topAt(param_10) - base);
    }
    return clamp((((r1 * 0.5f) + (r2 * 0.3499999940395355224609375f)) + (r3 * 0.1500000059604644775390625f)) / 8.0f, 0.0f, 1.0f);
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _613;
    if (orientation == 1)
    {
        _613 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _627;
        if (orientation == 2)
        {
            _627 = size - camera;
        }
        else
        {
            float2 _636;
            if (orientation == 3)
            {
                _636 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _636 = camera;
            }
            _627 = _636;
        }
        _613 = _627;
    }
    return _613;
}

float cornerWeight(float2 f, int i)
{
    float _814;
    if ((i & 1) == 1)
    {
        _814 = f.x;
    }
    else
    {
        _814 = 1.0f - f.x;
    }
    float _827;
    if ((i >> 1) == 1)
    {
        _827 = f.y;
    }
    else
    {
        _827 = 1.0f - f.y;
    }
    return _814 * _827;
}

GroundCover surroundingsCover(float2 sourcePoint, bool autumn)
{
    GroundCover result = _842;
    uint _847_dummy_parameter;
    int2 size = int2(spvTextureSize(surMask, uint(0), _847_dummy_parameter));
    float margin = ambient_seasonExtra2.w;
    if ((size.x <= 4) || (margin <= 0.5f))
    {
        return result;
    }
    float2 cell = (sourcePoint + margin.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = frac(cell);
    float2 hard = clamp(((f - 0.5f.xx) / 0.4000000059604644775390625f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    for (int i = 0; i < 4; i++)
    {
        int2 at = clamp(base + int2(i & 1, i >> 1), int2(0, 0), size - int2(1, 1));
        int bits = int((surMask.Load(int3(at, 0)).x * 255.0f) + 0.5f);
        if ((bits & 80) != 0)
        {
            bool2 _926 = autumn.xx;
            float2 param = float2(_926.x ? hard.x : f.x, _926.y ? hard.y : f.y);
            int param_1 = i;
            result.paved += cornerWeight(param, param_1);
        }
        if ((bits & 128) != 0)
        {
            float2 param_2 = hard;
            int param_3 = i;
            result.cement += cornerWeight(param_2, param_3);
        }
        bool _952 = !autumn;
        bool _959;
        if (_952)
        {
            _959 = (bits & 32) != 0;
        }
        else
        {
            _959 = _952;
        }
        if (_959)
        {
            float2 param_4 = f;
            int param_5 = i;
            result.water += cornerWeight(param_4, param_5);
        }
    }
    if (!autumn)
    {
        result.paved = smoothstep(0.5f, 0.949999988079071044921875f, result.paved);
    }
    return result;
}

int4 indoorCell(int2 at, int row)
{
    uint _273_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _273_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _279 = row < 0;
    bool _290;
    if (!_279)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _290 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _290 = _279;
    }
    if (_290)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

GroundCover groundCoverAt(float2 q, bool autumn)
{
    float2 param = q;
    float2 sourcePoint = lotSource(param);
    bool _992 = any(bool2(sourcePoint.x < 1.0f.xx.x, sourcePoint.y < 1.0f.xx.y));
    bool _1004;
    if (!_992)
    {
        float2 _1001 = ambient_drift.zw - 1.0f.xx;
        _1004 = any(bool2(sourcePoint.x > _1001.x, sourcePoint.y > _1001.y));
    }
    else
    {
        _1004 = _992;
    }
    bool scenery = _1004;
    bool _1014;
    if (scenery)
    {
        uint _1011_dummy_parameter;
        _1014 = int2(spvTextureSize(surMask, uint(0), _1011_dummy_parameter)).x > 4;
    }
    else
    {
        _1014 = scenery;
    }
    bool _1020;
    if (_1014)
    {
        _1020 = ambient_seasonExtra2.w > 0.5f;
    }
    else
    {
        _1020 = _1014;
    }
    bool hasSur = _1020;
    GroundCover result = _842;
    if (hasSur)
    {
        float2 param_1 = sourcePoint;
        bool param_2 = autumn;
        result = surroundingsCover(param_1, param_2);
        if (!autumn)
        {
            return result;
        }
    }
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    if ((orientation == 1) || (orientation == 3))
    {
        size = size.yx;
    }
    float2 edge = clamp(q, 1.5f.xx, size - 1.5f.xx);
    int2 inward = int2(sign(edge - q));
    float2 beyond = abs(edge - q);
    int reach = min(12, int(ceil(max(beyond.x, beyond.y) - 0.5f)));
    float2 cell = (edge + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = frac(cell);
    float2 _1100;
    if (autumn)
    {
        _1100 = clamp(((f - 0.5f.xx) / 0.4000000059604644775390625f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    }
    else
    {
        _1100 = f;
    }
    float2 road = _1100;
    float2 cementCell = (q + ambient_frame.w.xx) - 0.5f.xx;
    int2 cementBase = int2(floor(cementCell));
    float2 cement = clamp(((frac(cementCell) - 0.5f.xx) / 0.4000000059604644775390625f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    int4 _1172;
    float2 _1321;
    float2 _1327;
    for (int i = 0; i < 4; i++)
    {
        int2 corner = int2(i & 1, i >> 1);
        int2 at = base + corner;
        int2 param_3 = at;
        int param_4 = 0;
        int4 data = indoorCell(param_3, param_4);
        if (!scenery)
        {
            if (all(bool2(cementBase.x == base.x, cementBase.y == base.y)))
            {
                _1172 = data;
            }
            else
            {
                int2 param_5 = cementBase + corner;
                int param_6 = 0;
                _1172 = indoorCell(param_5, param_6);
            }
            int4 slab = _1172;
            bool _1186 = slab.y != 0;
            bool _1192;
            if (_1186)
            {
                _1192 = slab.x < 2;
            }
            else
            {
                _1192 = _1186;
            }
            bool _1199;
            if (_1192)
            {
                _1199 = (slab.z & 128) != 0;
            }
            else
            {
                _1199 = _1192;
            }
            if (_1199)
            {
                float2 param_7 = cement;
                int param_8 = i;
                result.cement += cornerWeight(param_7, param_8);
            }
        }
        if (data.x >= 2)
        {
            continue;
        }
        bool _1219 = data.y != 0;
        bool _1226;
        if (_1219)
        {
            _1226 = (data.z & 32) != 0;
        }
        else
        {
            _1226 = _1219;
        }
        if (_1226)
        {
            float2 param_9 = f;
            int param_10 = i;
            result.water += cornerWeight(param_9, param_10);
        }
        bool _1246;
        if (!hasSur)
        {
            _1246 = (data.z & 16) == 0;
        }
        else
        {
            _1246 = hasSur;
        }
        bool _1255;
        if (!_1246)
        {
            _1255 = (data.z & 160) != 0;
        }
        else
        {
            _1255 = _1246;
        }
        if (_1255)
        {
            continue;
        }
        if (scenery)
        {
            bool _1264 = reach <= 0;
            bool _1273;
            if (!_1264)
            {
                _1273 = (data.z & 64) != 0;
            }
            else
            {
                _1273 = _1264;
            }
            bool street = _1273;
            for (int k = 1; (k < reach) && street; k++)
            {
                int2 param_11 = at + (inward * k.xx);
                int param_12 = 0;
                street = (indoorCell(param_11, param_12).z & 64) != 0;
            }
            if (!street)
            {
                continue;
            }
        }
        float2 param_13 = road;
        int param_14 = i;
        float weight = cornerWeight(param_13, param_14);
        int part = data.z & 7;
        if (part != 0)
        {
            if (part == 1)
            {
                _1321 = float2(1.0f, -1.0f);
            }
            else
            {
                if (part == 2)
                {
                    _1327 = float2(-1.0f, 1.0f);
                }
                else
                {
                    bool2 _1333 = (part == 3).xx;
                    _1327 = float2(_1333.x ? (-1.0f).xx.x : 1.0f.xx.x, _1333.y ? (-1.0f).xx.y : 1.0f.xx.y);
                }
                _1321 = _1327;
            }
            float2 toward = _1321;
            weight *= smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((edge + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward));
        }
        result.paved += weight;
    }
    if (!autumn)
    {
        result.paved = smoothstep(0.5f, 0.949999988079071044921875f, result.paved);
    }
    return result;
}

float hash12(float2 q)
{
    float3 r = frac(q.xyx * 0.103100001811981201171875f);
    r += dot(r, r.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((r.x + r.y) * r.z);
}

float valueNoise(float2 q)
{
    float2 i = floor(q);
    float2 f = frac(q);
    f = (f * f) * (3.0f.xx - (f * 2.0f));
    float2 param = i;
    float2 param_1 = i + float2(1.0f, 0.0f);
    float2 param_2 = i + float2(0.0f, 1.0f);
    float2 param_3 = i + 1.0f.xx;
    return lerp(lerp(hash12(param), hash12(param_1), f.x), lerp(hash12(param_2), hash12(param_3), f.x), f.y);
}

float windSwellAt(float2 l)
{
    float2 wCoord = float2(dot(l, float2(0.92847669124603271484375f, 0.37139070034027099609375f)) * 0.085000000894069671630859375f, dot(l, float2(-0.37139070034027099609375f, 0.92847669124603271484375f)) * 0.2199999988079071044921875f);
    float2 param = wCoord + float2(3.7000000476837158203125f, 7.099999904632568359375f);
    float2 param_1 = (l * 0.14000000059604644775390625f) + 11.30000019073486328125f.xx;
    return (valueNoise(param) * 0.7599999904632568359375f) + (valueNoise(param_1) * 0.23999999463558197021484375f);
}

float dirtField(float2 l)
{
    float2 param = (l * 0.550000011920928955078125f) + 4.30000019073486328125f.xx;
    float2 param_1 = (l * 0.550000011920928955078125f) + 19.700000762939453125f.xx;
    float2 w = float2(valueNoise(param), valueNoise(param_1)) - 0.5f.xx;
    float2 param_2 = ((l + (w * 1.39999997615814208984375f)) * 0.300000011920928955078125f) + 2.099999904632568359375f.xx;
    float2 param_3 = (l * 0.949999988079071044921875f) + 13.69999980926513671875f.xx;
    float2 param_4 = (l * 2.7999999523162841796875f) + 27.299999237060546875f.xx;
    return ((valueNoise(param_2) * 0.550000011920928955078125f) + (valueNoise(param_3) * 0.300000011920928955078125f)) + (valueNoise(param_4) * 0.1500000059604644775390625f);
}

void frag_main()
{
    float2 q = (gl_FragCoord.xy / 24.0f.xx) - 14.0f.xx;
    float2 param = q;
    float param_1 = ambient_contact.w;
    float base = terrainBaseClamped(param, param_1);
    float3 p3 = float3(q, base + 0.100000001490116119384765625f);
    float3 param_2 = p3;
    float inRoom = indoors(param_2);
    float roomOut = 1.0f - smoothstep(0.319999992847442626953125f, 0.4799999892711639404296875f, inRoom);
    float2 param_3 = q;
    float param_4 = base;
    float bank = wallBank(param_3, param_4);
    float2 param_5 = q;
    float overhead = smoothstep(1.10000002384185791015625f, 2.5f, max(0.0f, topAt(param_5) - base));
    float2 param_6 = q + float2(0.2800000011920928955078125f, 0.0f);
    overhead += smoothstep(1.10000002384185791015625f, 2.5f, max(0.0f, topAt(param_6) - base));
    float2 param_7 = q - float2(0.2800000011920928955078125f, 0.0f);
    overhead += smoothstep(1.10000002384185791015625f, 2.5f, max(0.0f, topAt(param_7) - base));
    float2 param_8 = q + float2(0.0f, 0.2800000011920928955078125f);
    overhead += smoothstep(1.10000002384185791015625f, 2.5f, max(0.0f, topAt(param_8) - base));
    float2 param_9 = q - float2(0.0f, 0.2800000011920928955078125f);
    overhead += smoothstep(1.10000002384185791015625f, 2.5f, max(0.0f, topAt(param_9) - base));
    overhead *= 0.20000000298023223876953125f;
    float2 param_10 = q;
    float2 l = lotSource(param_10);
    float2 param_11 = q;
    bool param_12 = false;
    GroundCover cover = groundCoverAt(param_11, param_12);
    field0 = float4(roomOut, bank, overhead, cover.paved);
    float2 param_13 = l;
    float2 param_14 = l;
    field1 = float4(cover.water, cover.cement, windSwellAt(param_13), dirtField(param_14));
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.field0 = field0;
    stage_output.field1 = field1;
    return stage_output;
}
