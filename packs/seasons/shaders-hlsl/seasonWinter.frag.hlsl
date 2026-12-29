struct SurfaceExposure
{
    float sky;
    float terrain;
};

struct GroundCover
{
    float paved;
    float water;
    float cement;
};

struct SnowProfile
{
    float base;
    float full;
    float amount;
    float wear;
    int2 size;
    bool hasTrail;
};

static const GroundCover _1969 = { 0.0f, 0.0f, 0.0f };
static const float2 _2620[4] = { float2(1.0f, 0.0f), float2(-1.0f, 0.0f), float2(0.0f, 1.0f), float2(0.0f, -1.0f) };
static const float3 _6567[14] = { float3(-3.5f, -2.5f, 1.0f), float3(3.5f, -2.5f, 1.0f), float3(-3.5f, 2.5f, 1.0f), float3(3.5f, 2.5f, 1.0f), float3(0.0f, -6.5f, 1.2999999523162841796875f), float3(0.0f, 6.5f, 1.2999999523162841796875f), float3(-6.5f, 0.0f, 1.0f), float3(6.5f, 0.0f, 1.0f), float3(-9.5f, -6.5f, 0.800000011920928955078125f), float3(9.5f, -6.5f, 0.800000011920928955078125f), float3(-9.5f, 6.5f, 0.800000011920928955078125f), float3(9.5f, 6.5f, 0.800000011920928955078125f), float3(0.0f, -12.5f, 0.75f), float3(0.0f, 12.5f, 0.75f) };
static const float3 _7244[9] = { float3(0.0f, -4.5f, 0.1599999964237213134765625f), float3(-3.5f, -5.5f, 0.119999997317790985107421875f), float3(3.5f, -5.5f, 0.119999997317790985107421875f), float3(0.0f, -9.5f, 0.180000007152557373046875f), float3(-5.5f, -10.5f, 0.10999999940395355224609375f), float3(5.5f, -10.5f, 0.10999999940395355224609375f), float3(0.0f, -15.5f, 0.100000001490116119384765625f), float3(-4.5f, -15.5f, 0.0500000007450580596923828125f), float3(4.5f, -15.5f, 0.0500000007450580596923828125f) };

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

Texture2D<float4> indoorMap : register(t3, space2);
SamplerState _indoorMap_sampler : register(s3, space2);
Texture2D<float4> overheadMap : register(t6, space2);
SamplerState _overheadMap_sampler : register(s6, space2);
Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> surMask : register(t11, space2);
SamplerState _surMask_sampler : register(s11, space2);
Texture2D<float4> snowField0 : register(t9, space2);
SamplerState _snowField0_sampler : register(s9, space2);
Texture2D<float4> snowField1 : register(t10, space2);
SamplerState _snowField1_sampler : register(s10, space2);
Texture2D<float4> trailMap : register(t5, space2);
SamplerState _trailMap_sampler : register(s5, space2);
Texture2D<float4> source : register(t4, space2);
SamplerState _source_sampler : register(s4, space2);
Texture2D<float4> spriteMap : register(t8, space2);
SamplerState _spriteMap_sampler : register(s8, space2);
Texture2D<float4> builtSurfaceMap : register(t12, space2);
SamplerState _builtSurfaceMap_sampler : register(s12, space2);
Texture2D<float4> simMap : register(t7, space2);
SamplerState _simMap_sampler : register(s7, space2);

static float4 gl_FragCoord;
static float4 lift;
static float4 color;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
    float4 lift : SV_Target1;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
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

float3 unlitOutdoor(float3 c)
{
    return c / max(ambient_outdoorTint.xyz, 0.0199999995529651641845703125f.xxx);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _285;
    if (terrain)
    {
        _285 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _285 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _285;
    float _309;
    if (terrain)
    {
        _309 = key;
    }
    else
    {
        _309 = key - (0.800000011920928955078125f * h);
    }
    float s = _309;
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
    int _393;
    if ((orient & 1) == 0)
    {
        _393 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _393 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _393;
    int margin = int(ambient_frame.w + 0.5f);
    int _416;
    if (hTiles > 0)
    {
        _416 = hTiles + (2 * margin);
    }
    else
    {
        _416 = size.x;
    }
    return _416;
}

int indoorStories(int2 size, int bandH)
{
    int _433;
    if (size.x <= 1)
    {
        _433 = 2;
    }
    else
    {
        _433 = max(1, (size.y / (2 * bandH)));
    }
    return _433;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _470 = width <= 1;
    bool _477;
    if (!_470)
    {
        _477 = at.x < 0;
    }
    else
    {
        _477 = _470;
    }
    bool _484;
    if (!_477)
    {
        _484 = at.y < 0;
    }
    else
    {
        _484 = _477;
    }
    bool _492;
    if (!_484)
    {
        _492 = at.x >= width;
    }
    else
    {
        _492 = _484;
    }
    bool _500;
    if (!_492)
    {
        _500 = at.y >= bandH;
    }
    else
    {
        _500 = _492;
    }
    if (_500)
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
    uint _563_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _563_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _615;
    float _628;
    float2 _763;
    float2 _771;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _615 = f.x;
        }
        else
        {
            _615 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _628 = f.y;
        }
        else
        {
            _628 = 1.0f - f.y;
        }
        float weight = _615 * _628;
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
        bool _663 = i == 0;
        bool _670;
        if (_663)
        {
            int4 param_7 = data;
            _670 = structureDistance(param_7) >= 2;
        }
        else
        {
            _670 = _663;
        }
        if (_670)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _678 = baseCode == 0;
        bool _686;
        if (!_678)
        {
            _686 = (data.w & 2) == 0;
        }
        else
        {
            _686 = _678;
        }
        if (_686)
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
            _763 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _771 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _782 = (part == 3).xx;
                _771 = float2(_782.x ? (-1.0f).xx.x : 1.0f.xx.x, _782.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _763 = _771;
        }
        float2 toward = _763;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

SurfaceExposure exposureAt(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _920;
    if (orientation == 1)
    {
        _920 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _934;
        if (orientation == 2)
        {
            _934 = size - _point.xy;
        }
        else
        {
            float2 _944;
            if (orientation == 3)
            {
                _944 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _944 = _point.xy;
            }
            _934 = _944;
        }
        _920 = _934;
    }
    float2 source_1 = _920;
    bool _964 = any(bool2(source_1.x < 0.0f.xx.x, source_1.y < 0.0f.xx.y));
    bool _972;
    if (!_964)
    {
        _972 = any(bool2(source_1.x >= size.x, source_1.y >= size.y));
    }
    else
    {
        _972 = _964;
    }
    if (_972)
    {
        SurfaceExposure _977 = { 1.0f, _point.z };
        return _977;
    }
    uint _983_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _983_dummy_parameter));
    bool _990 = mapSize.y >= (mapSize.x * 2);
    bool _996;
    if (_990)
    {
        _996 = mapSize.x > 1;
    }
    else
    {
        _996 = _990;
    }
    bool hasBand1 = _996;
    int2 _999;
    if (hasBand1)
    {
        _999 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _999 = mapSize;
    }
    int2 baseSize = _999;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source_1 * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        SurfaceExposure _1030 = { 1.0f, _point.z };
        return _1030;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        SurfaceExposure _1048 = { 1.0f, _point.z };
        return _1048;
    }
    float base = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    int story = int(floor(((_point.z - base) + 0.100000001490116119384765625f) / 2.9500000476837158203125f));
    bool _1073 = story < 0;
    bool _1082;
    if (!_1073)
    {
        _1082 = story > (hasBand1 ? 15 : 4);
    }
    else
    {
        _1082 = _1073;
    }
    if (_1082)
    {
        SurfaceExposure _1086 = { 1.0f, base };
        return _1086;
    }
    int covered = data.x;
    if (story > 4)
    {
        int4 upper = int4((overheadMap.Load(int3(int2(at.x, at.y + baseSize.y), 0)) * 255.0f) + 0.5f.xxxx);
        covered = upper.x | (upper.y << 8);
    }
    SurfaceExposure _1124 = { ((covered & (1 << story)) != 0) ? 0.0f : 1.0f, base };
    return _1124;
}

float architecturalExposure(float3 _point)
{
    float3 param = _point;
    return exposureAt(param).sky;
}

float surfaceSkyExposure(float3 _point)
{
    float3 param = _point;
    float exp0 = architecturalExposure(param);
    if (exp0 > 0.5f)
    {
        return 1.0f;
    }
    uint _1712_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1712_dummy_parameter));
    if (mSize.x <= 1)
    {
        return exp0;
    }
    int2 param_1 = mSize;
    int bandH = indoorBandH(param_1);
    int2 param_2 = mSize;
    int param_3 = bandH;
    int stories = indoorStories(param_2, param_3);
    int2 iAt = int2(floor(_point.xy + ambient_frame.w.xx));
    int2 param_4 = iAt;
    int param_5 = 0;
    int param_6 = mSize.x;
    int param_7 = bandH;
    int4 data = indoorData(param_4, param_5, param_6, param_7);
    if ((data.w & 1) == 0)
    {
        return exp0;
    }
    int baseCode = data.y;
    if (baseCode == 0)
    {
        return exp0;
    }
    float ground = ambient_contact.w + (float(baseCode - 1) / 8.0f);
    int row = clamp(int(floor(((_point.z - ground) + 0.099899999797344207763671875f) / 2.9500000476837158203125f)), 0, stories - 1);
    if (row > 0)
    {
        int2 param_8 = iAt;
        int param_9 = row;
        int param_10 = mSize.x;
        int param_11 = bandH;
        data = indoorData(param_8, param_9, param_10, param_11);
    }
    if (data.x < 2)
    {
        return exp0;
    }
    int part = data.z & 7;
    if (part == 0)
    {
        return exp0;
    }
    float2 _1820;
    if (part == 1)
    {
        _1820 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1826;
        if (part == 2)
        {
            _1826 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1832 = (part == 3).xx;
            _1826 = float2(_1832.x ? (-1.0f).xx.x : 1.0f.xx.x, _1832.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1820 = _1826;
    }
    float2 toward = _1820;
    float d = dot(((_point.xy + ambient_frame.w.xx) - float2(iAt)) - 0.5f.xx, toward);
    if (d >= 0.0599999986588954925537109375f)
    {
        return 0.0f;
    }
    float2 outStep = (-normalize(toward)) * 0.7799999713897705078125f;
    float3 param_12 = float3(_point.xy + outStep, _point.z);
    float nbrExp = architecturalExposure(param_12);
    return nbrExp * (1.0f - smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, d));
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _867;
    if (orientation == 1)
    {
        _867 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _881;
        if (orientation == 2)
        {
            _881 = size - camera;
        }
        else
        {
            float2 _890;
            if (orientation == 3)
            {
                _890 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _890 = camera;
            }
            _881 = _890;
        }
        _867 = _881;
    }
    return _867;
}

float snowFieldInterior(float2 q, int2 sfSize)
{
    float2 sfMaxQ = (float2(sfSize) / 24.0f.xx) - 14.0f.xx;
    return min(min((q.x + 14.0f) - 0.75f, (q.y + 14.0f) - 0.75f), min((sfMaxQ.x - 0.75f) - q.x, (sfMaxQ.y - 0.75f) - q.y));
}

float2 snowFieldUv(float2 q, int2 sfSize)
{
    return ((q + 14.0f.xx) * 24.0f) / float2(sfSize);
}

float cornerWeight(float2 f, int i)
{
    float _1941;
    if ((i & 1) == 1)
    {
        _1941 = f.x;
    }
    else
    {
        _1941 = 1.0f - f.x;
    }
    float _1954;
    if ((i >> 1) == 1)
    {
        _1954 = f.y;
    }
    else
    {
        _1954 = 1.0f - f.y;
    }
    return _1941 * _1954;
}

GroundCover surroundingsCover(float2 sourcePoint, bool autumn)
{
    GroundCover result = _1969;
    uint _1974_dummy_parameter;
    int2 size = int2(spvTextureSize(surMask, uint(0), _1974_dummy_parameter));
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
            bool2 _2053 = autumn.xx;
            float2 param = float2(_2053.x ? hard.x : f.x, _2053.y ? hard.y : f.y);
            int param_1 = i;
            result.paved += cornerWeight(param, param_1);
        }
        if ((bits & 128) != 0)
        {
            float2 param_2 = hard;
            int param_3 = i;
            result.cement += cornerWeight(param_2, param_3);
        }
        bool _2079 = !autumn;
        bool _2086;
        if (_2079)
        {
            _2086 = (bits & 32) != 0;
        }
        else
        {
            _2086 = _2079;
        }
        if (_2086)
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

float windSwellAt(float2 l)
{
    float2 wCoord = float2(dot(l, float2(0.92847669124603271484375f, 0.37139070034027099609375f)) * 0.085000000894069671630859375f, dot(l, float2(-0.37139070034027099609375f, 0.92847669124603271484375f)) * 0.2199999988079071044921875f);
    float2 param = wCoord + float2(3.7000000476837158203125f, 7.099999904632568359375f);
    float2 param_1 = (l * 0.14000000059604644775390625f) + 11.30000019073486328125f.xx;
    return (valueNoise(param) * 0.7599999904632568359375f) + (valueNoise(param_1) * 0.23999999463558197021484375f);
}

void evalExtendedSnowFields(float2 q, bool needDirt, out float4 outSf0, out float4 outSf1)
{
    float2 param = q;
    float2 l = lotSource(param);
    float2 param_1 = l;
    bool param_2 = false;
    GroundCover cover = surroundingsCover(param_1, param_2);
    float _2214;
    if (needDirt)
    {
        float2 param_3 = l;
        _2214 = dirtField(param_3);
    }
    else
    {
        _2214 = 0.0f;
    }
    float dirt = _2214;
    outSf0 = float4(1.0f, 0.0f, 0.0f, cover.paved);
    float2 param_4 = l;
    outSf1 = float4(cover.water, cover.cement, windSwellAt(param_4), dirt);
}

void sampleSnowFields(float2 q, int2 sfSize, bool needDirt, out float4 outSf0, out float4 outSf1)
{
    float2 param = q;
    int2 param_1 = sfSize;
    float inBox = snowFieldInterior(param, param_1);
    if (inBox >= 0.75f)
    {
        float2 param_2 = q;
        int2 param_3 = sfSize;
        float2 uv = snowFieldUv(param_2, param_3);
        outSf0 = snowField0.Sample(_snowField0_sampler, uv);
        outSf1 = snowField1.Sample(_snowField1_sampler, uv);
        return;
    }
    float2 param_4 = q;
    bool param_5 = needDirt;
    float4 param_6;
    float4 param_7;
    evalExtendedSnowFields(param_4, param_5, param_6, param_7);
    float4 ext0 = param_6;
    float4 ext1 = param_7;
    if (inBox <= (-0.75f))
    {
        outSf0 = ext0;
        outSf1 = ext1;
        return;
    }
    float t = smoothstep(-0.75f, 0.75f, inBox);
    float2 param_8 = q;
    int2 param_9 = sfSize;
    float2 uv_1 = snowFieldUv(param_8, param_9);
    outSf0 = lerp(ext0, snowField0.Sample(_snowField0_sampler, uv_1), t.xxxx);
    outSf1 = lerp(ext1, snowField1.Sample(_snowField1_sampler, uv_1), t.xxxx);
}

float topAt(float2 at)
{
    uint _1907_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _1907_dummy_parameter)));
    return (0.5f - heightMap.Sample(_heightMap_sampler, ((at + ambient_frame.w.xx) * ambient_frame.z) / gridSize).x) * 128.0f;
}

float3 maxUnlitOutdoor()
{
    return 1.0f.xxx / max(ambient_outdoorTint.xyz, 0.20000000298023223876953125f.xxx);
}

float pondWaterOf(float3 c)
{
    return (smoothstep(1.17999994754791259765625f, 1.64999997615814208984375f, c.z / max(c.x, 0.0007999999797903001308441162109375f)) * smoothstep(0.920000016689300537109375f, 1.2200000286102294921875f, c.z / max(c.y, 0.0007999999797903001308441162109375f))) * smoothstep(0.0030000000260770320892333984375f, 0.00999999977648258209228515625f, c.z);
}

float greenOf(float3 c)
{
    return smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, (c.y - max(c.x, c.z)) / max(c.y, 0.039999999105930328369140625f));
}

void evalGroundTerms(float3 c, float3 groundFields, float isGroundF, float vacLot, inout float isVacSnowLot, out float earthMask, out float terrainWear, inout float greenOut, out float lumOut, out float wTileOut)
{
    lumOut = dot(c, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    float3 param = c;
    float pondBlue = pondWaterOf(param);
    float3 param_1 = c;
    greenOut = greenOf(param_1) * (1.0f - pondBlue);
    float pavedHere = groundFields.x;
    float waterHere = groundFields.y;
    float cementHere = groundFields.z;
    wTileOut = waterHere;
    float _3290;
    if ((((isGroundF > 0.5f) && (pavedHere < 0.3499999940395355224609375f)) && (cementHere < 0.3499999940395355224609375f)) && (waterHere < 0.100000001490116119384765625f))
    {
        _3290 = smoothstep(0.319999992847442626953125f, 0.519999980926513671875f, c.z) * smoothstep(0.00999999977648258209228515625f, 0.0500000007450580596923828125f, c.z - c.x);
    }
    else
    {
        _3290 = 0.0f;
    }
    float vacSnowBlue = _3290;
    isVacSnowLot = clamp(max(vacLot, vacSnowBlue), 0.0f, 1.0f);
    float warmOverGreen = smoothstep(-0.00999999977648258209228515625f, 0.039999999105930328369140625f, (c.x - c.y) / max(c.x, 0.0500000007450580596923828125f));
    float vacWarmth = (c.x - c.z) / max(c.x + c.z, 0.0500000007450580596923828125f);
    float naturalEarth = max(greenOut, smoothstep(0.3400000035762786865234375f, 0.519999980926513671875f, vacWarmth)) * (1.0f - pondBlue);
    earthMask = (isGroundF * clamp(max(naturalEarth, isVacSnowLot * (1.0f - pondBlue)), 0.0f, 1.0f)) * (1.0f - cementHere);
    float _3365;
    if (((isGroundF > 0.5f) && (pavedHere < 0.3499999940395355224609375f)) && (pondBlue < 0.25f))
    {
        _3365 = (((warmOverGreen * smoothstep(0.014999999664723873138427734375f, 0.23999999463558197021484375f, vacWarmth)) * smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, c.x)) * isVacSnowLot) * (1.0f - cementHere);
    }
    else
    {
        _3365 = 0.0f;
    }
    float vacDirt = _3365;
    float _3396;
    if ((((isGroundF > 0.5f) && (pavedHere < 0.3499999940395355224609375f)) && (waterHere < 0.100000001490116119384765625f)) && (pondBlue < 0.25f))
    {
        _3396 = (((smoothstep(0.7599999904632568359375f, 1.12000000476837158203125f, c.x / max(c.y, 0.014999999664723873138427734375f)) * smoothstep(0.4199999868869781494140625f, 0.579999983310699462890625f, vacWarmth)) * smoothstep(0.014999999664723873138427734375f, 0.04500000178813934326171875f, max(c.x, c.y))) * (1.0f - isVacSnowLot)) * (1.0f - cementHere);
    }
    else
    {
        _3396 = 0.0f;
    }
    float homeWear = _3396;
    terrainWear = max(vacDirt, homeWear);
}

float snowCrust(float2 lq)
{
    float2 param = (lq * 3.599999904632568359375f) + 3.2000000476837158203125f.xx;
    float2 param_1 = (lq * 8.80000019073486328125f) + 17.3999996185302734375f.xx;
    return (valueNoise(param) * 0.64999997615814208984375f) + (valueNoise(param_1) * 0.3499999940395355224609375f);
}

float samplePondWaterTap(inout int2 ip, int2 maxI, bool hasSprite)
{
    ip = clamp(ip, int2(0, 0), maxI);
    float3 param = source.Load(int3(ip, 0)).xyz;
    float3 c = unlitOutdoor(param);
    if (hasSprite)
    {
        float4 sp = spriteMap.Load(int3(ip, 0));
        bool _2476 = sp.w > 0.0040000001899898052215576171875f;
        bool _2483;
        if (_2476)
        {
            _2483 = sp.w < 0.9900000095367431640625f;
        }
        else
        {
            _2483 = _2476;
        }
        if (_2483)
        {
            float3 param_1 = sp.xyz;
            c = clamp((c - unlitOutdoor(param_1)) / max(1.0f - sp.w, 0.0199999995529651641845703125f).xxx, 0.0f.xxx, maxUnlitOutdoor());
        }
    }
    float3 param_2 = c;
    return pondWaterOf(param_2);
}

float samplePondGroundWater(float2 q, float base, float wTile)
{
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * base)) + ambient_frame.xy;
    float2 px = (scene * ambient_view.z) + ambient_view.xy;
    bool _2537 = px.x < 0.5f;
    bool _2544;
    if (!_2537)
    {
        _2544 = px.y < 0.5f;
    }
    else
    {
        _2544 = _2537;
    }
    bool _2554;
    if (!_2544)
    {
        _2554 = px.x >= (ambient_extent.x - 0.5f);
    }
    else
    {
        _2554 = _2544;
    }
    bool _2564;
    if (!_2554)
    {
        _2564 = px.y >= (ambient_extent.y - 0.5f);
    }
    else
    {
        _2564 = _2554;
    }
    if (_2564)
    {
        return smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, wTile);
    }
    int2 maxI = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 ip0 = clamp(int2(floor(px)), int2(0, 0), maxI);
    uint _2588_dummy_parameter;
    bool hasSprite = int2(spvTextureSize(spriteMap, uint(0), _2588_dummy_parameter)).x > 4;
    if (depthMap.Load(int3(ip0, 0)).x < 1.0f)
    {
        float stepPx = max(2.0f, 3.0f * ambient_view.z);
        float acc = 0.0f;
        float wSum = 0.0f;
        for (int k = 0; k < 4; k++)
        {
            int2 np = clamp(int2(floor(px + (_2620[k] * stepPx))), int2(0, 0), maxI);
            if (depthMap.Load(int3(np, 0)).x >= 1.0f)
            {
                int2 param = np;
                int2 param_1 = maxI;
                bool param_2 = hasSprite;
                float _2647 = samplePondWaterTap(param, param_1, param_2);
                acc += _2647;
                wSum += 1.0f;
            }
        }
        float _2656;
        if (wSum > 0.0f)
        {
            _2656 = acc / wSum;
        }
        else
        {
            _2656 = smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, wTile);
        }
        return _2656;
    }
    float2 t = px - 0.5f.xx;
    int2 b = int2(floor(t));
    float2 f = t - float2(b);
    float sum = 0.0f;
    float _2703;
    float _2716;
    float _2734;
    for (int i = 0; i < 4; i++)
    {
        int2 cIdx = clamp(b + int2(i & 1, i >> 1), int2(0, 0), maxI);
        if ((i & 1) == 1)
        {
            _2703 = f.x;
        }
        else
        {
            _2703 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _2716 = f.y;
        }
        else
        {
            _2716 = 1.0f - f.y;
        }
        float w = _2703 * _2716;
        if (depthMap.Load(int3(cIdx, 0)).x >= 1.0f)
        {
            int2 param_3 = cIdx;
            int2 param_4 = maxI;
            bool param_5 = hasSprite;
            float _2743 = samplePondWaterTap(param_3, param_4, param_5);
            _2734 = _2743;
        }
        else
        {
            int2 param_6 = ip0;
            int2 param_7 = maxI;
            bool param_8 = hasSprite;
            float _2751 = samplePondWaterTap(param_6, param_7, param_8);
            _2734 = _2751;
        }
        float tap = _2734;
        sum += (tap * w);
    }
    return sum;
}

float3 srgbToLinear(float3 c)
{
    return lerp(c / 12.9200000762939453125f.xxx, pow((c + 0.054999999701976776123046875f.xxx) / 1.05499994754791259765625f.xxx, 2.400000095367431640625f.xxx), step(0.040449999272823333740234375f.xxx, c));
}

float3 recolor(float3 like, float3 hue)
{
    return hue * (dot(like, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / max(dot(hue, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 0.001000000047497451305389404296875f));
}

float3 winterDullColor(float3 c, float3 herePt, float2 lotPt, float lumVal, float greenVal, float hereCrust, float isVacSnowLot, float coveredVal, bool isGround, float amount, float wTile)
{
    float snowPresence = smoothstep(0.0f, 0.3499999940395355224609375f, amount);
    if (isGround && (wTile > 0.008000000379979610443115234375f))
    {
        float2 xy = herePt.xy;
        float3 param = c;
        float pondWater = pondWaterOf(param);
        float baseZ = herePt.z;
        float2 param_1 = xy + float2(0.054999999701976776123046875f, 0.0f);
        float param_2 = baseZ;
        float param_3 = wTile;
        float2 param_4 = xy - float2(0.054999999701976776123046875f, 0.0f);
        float param_5 = baseZ;
        float param_6 = wTile;
        float2 param_7 = xy + float2(0.0f, 0.054999999701976776123046875f);
        float param_8 = baseZ;
        float param_9 = wTile;
        float2 param_10 = xy - float2(0.0f, 0.054999999701976776123046875f);
        float param_11 = baseZ;
        float param_12 = wTile;
        float wInner = 0.25f * (((samplePondGroundWater(param_1, param_2, param_3) + samplePondGroundWater(param_4, param_5, param_6)) + samplePondGroundWater(param_7, param_8, param_9)) + samplePondGroundWater(param_10, param_11, param_12));
        float2 param_13 = xy + float2(0.115000002086162567138671875f, 0.0f);
        float param_14 = baseZ;
        float param_15 = wTile;
        float2 param_16 = xy - float2(0.115000002086162567138671875f, 0.0f);
        float param_17 = baseZ;
        float param_18 = wTile;
        float2 param_19 = xy + float2(0.0f, 0.115000002086162567138671875f);
        float param_20 = baseZ;
        float param_21 = wTile;
        float2 param_22 = xy - float2(0.0f, 0.115000002086162567138671875f);
        float param_23 = baseZ;
        float param_24 = wTile;
        float2 param_25 = xy + 0.0813049972057342529296875f.xx;
        float param_26 = baseZ;
        float param_27 = wTile;
        float2 param_28 = xy + float2(-0.0813049972057342529296875f, 0.0813049972057342529296875f);
        float param_29 = baseZ;
        float param_30 = wTile;
        float2 param_31 = xy + float2(0.0813049972057342529296875f, -0.0813049972057342529296875f);
        float param_32 = baseZ;
        float param_33 = wTile;
        float2 param_34 = xy + (-0.0813049972057342529296875f).xx;
        float param_35 = baseZ;
        float param_36 = wTile;
        float wOuter = 0.125f * (((((((samplePondGroundWater(param_13, param_14, param_15) + samplePondGroundWater(param_16, param_17, param_18)) + samplePondGroundWater(param_19, param_20, param_21)) + samplePondGroundWater(param_22, param_23, param_24)) + samplePondGroundWater(param_25, param_26, param_27)) + samplePondGroundWater(param_28, param_29, param_30)) + samplePondGroundWater(param_31, param_32, param_33)) + samplePondGroundWater(param_34, param_35, param_36));
        float2 param_37 = (lotPt * 2.400000095367431640625f) + 5.69999980926513671875f.xx;
        float2 param_38 = (lotPt * 6.80000019073486328125f) + 19.299999237060546875f.xx;
        float freezeNoise = (valueNoise(param_37) * 0.60000002384185791015625f) + (valueNoise(param_38) * 0.4000000059604644775390625f);
        float wField = (0.449999988079071044921875f * wInner) + (0.550000011920928955078125f * wOuter);
        float shoreRim = smoothstep(0.039999999105930328369140625f, 0.7799999713897705078125f, (1.0f - wField) + ((freezeNoise - 0.5f) * 0.23999999463558197021484375f));
        float ripple = clamp((lumVal - 0.039999999105930328369140625f) * 3.0f, -0.070000000298023223876953125f, 0.0900000035762786865234375f);
        float3 param_39 = float3(0.1599999964237213134765625f, 0.2800000011920928955078125f, 0.4199999868869781494140625f);
        float3 coldWater = lerp(c, srgbToLinear(param_39) * clamp(lumVal / 0.0419999994337558746337890625f, 0.64999997615814208984375f, 1.35000002384185791015625f), (0.579999983310699462890625f * snowPresence).xxx);
        float effFreeze = ((amount * (1.0f - (0.180000007152557373046875f * coveredVal))) + (0.2800000011920928955078125f * shoreRim)) + ((freezeNoise - 0.5f) * 0.1599999964237213134765625f);
        float iceSheet = smoothstep(0.1500000059604644775390625f, 0.660000026226043701171875f, effFreeze);
        float rimeCover = smoothstep(0.4199999868869781494140625f, 1.12000000476837158203125f, (effFreeze + (0.23999999463558197021484375f * shoreRim)) + ((hereCrust - 0.5f) * 0.180000007152557373046875f));
        float3 param_40 = float3(0.4600000083446502685546875f, 0.589999973773956298828125f, 0.730000019073486328125f);
        float3 blueIce = srgbToLinear(param_40) * ((0.939999997615814208984375f + ripple) + (0.10999999940395355224609375f * hereCrust));
        float3 frostRim = lerp(float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f), float3(0.7599999904632568359375f, 0.829999983310699462890625f, 0.939999997615814208984375f), (0.540000021457672119140625f + (0.2800000011920928955078125f * hereCrust)).xxx);
        float3 frozen = lerp(blueIce, frostRim, clamp((0.23999999463558197021484375f * rimeCover) + ((0.63999998569488525390625f * shoreRim) * smoothstep(0.180000007152557373046875f, 0.699999988079071044921875f, amount)), 0.0f, 0.89999997615814208984375f).xxx);
        float3 icedPond = lerp(coldWater, frozen, iceSheet.xxx);
        float bankMask = clamp(max(max(wInner, wOuter) * 2.2000000476837158203125f, smoothstep(0.07999999821186065673828125f, 0.36000001430511474609375f, (c.x - c.z) / max(c.x + c.z, 0.039999999105930328369140625f)) * (1.0f - greenVal)), 0.0f, 1.0f);
        float3 param_41 = float3(0.4199999868869781494140625f, 0.449999988079071044921875f, 0.4900000095367431640625f);
        float3 param_42 = c;
        float3 param_43 = srgbToLinear(param_41);
        float3 coldBank = recolor(param_42, param_43);
        float3 snowBank = lerp(float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f), float3(0.7599999904632568359375f, 0.829999983310699462890625f, 0.939999997615814208984375f), (0.62000000476837158203125f + (0.23999999463558197021484375f * hereCrust)).xxx);
        float3 frostedBank = lerp(coldBank, snowBank, smoothstep(0.07999999821186065673828125f, 0.4199999868869781494140625f, amount).xxx);
        float3 nonWaterCol = lerp(c, frostedBank, (bankMask * snowPresence).xxx);
        if ((pondWater > 0.00999999977648258209228515625f) || (bankMask > 0.00999999977648258209228515625f))
        {
            return lerp(nonWaterCol, icedPond, pondWater.xxx);
        }
    }
    bool3 _3775 = (isGround && (isVacSnowLot < 0.5f)).xxx;
    float3 targetHue = float3(_3775.x ? float3(0.310000002384185791015625f, 0.37999999523162841796875f, 0.2800000011920928955078125f).x : float3(0.300000011920928955078125f, 0.4199999868869781494140625f, 0.36000001430511474609375f).x, _3775.y ? float3(0.310000002384185791015625f, 0.37999999523162841796875f, 0.2800000011920928955078125f).y : float3(0.300000011920928955078125f, 0.4199999868869781494140625f, 0.36000001430511474609375f).y, _3775.z ? float3(0.310000002384185791015625f, 0.37999999523162841796875f, 0.2800000011920928955078125f).z : float3(0.300000011920928955078125f, 0.4199999868869781494140625f, 0.36000001430511474609375f).z);
    float3 param_44 = c;
    float3 param_45 = targetHue;
    return lerp(c, recolor(param_44, param_45), ((0.37999999523162841796875f * greenVal) * snowPresence).xxx);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _1686;
    if (ground < 1.0f)
    {
        _1686 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1686 = -100000.0f;
    }
    return _1686;
}

float terrainBaseAt(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1145;
    if (orientation == 1)
    {
        _1145 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1159;
        if (orientation == 2)
        {
            _1159 = size - _point;
        }
        else
        {
            float2 _1168;
            if (orientation == 3)
            {
                _1168 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1168 = _point;
            }
            _1159 = _1168;
        }
        _1145 = _1159;
    }
    float2 source_1 = _1145;
    bool _1186 = any(bool2(source_1.x < 0.0f.xx.x, source_1.y < 0.0f.xx.y));
    bool _1194;
    if (!_1186)
    {
        _1194 = any(bool2(source_1.x >= size.x, source_1.y >= size.y));
    }
    else
    {
        _1194 = _1186;
    }
    if (_1194)
    {
        return fallback;
    }
    uint _1202_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1202_dummy_parameter));
    bool _1209 = mapSize.y >= (mapSize.x * 2);
    bool _1215;
    if (_1209)
    {
        _1215 = mapSize.x > 1;
    }
    else
    {
        _1215 = _1209;
    }
    int2 _1216;
    if (_1215)
    {
        _1216 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1216 = mapSize;
    }
    int2 baseSize = _1216;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source_1 * texelsPerTile));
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

float foliageOf(float3 c)
{
    float3 param = c;
    float g = greenOf(param);
    float olive = (smoothstep(1.2999999523162841796875f, 1.7999999523162841796875f, c.y / max(c.z, 0.008000000379979610443115234375f)) * smoothstep(1.10000002384185791015625f, 0.959999978542327880859375f, c.x / max(c.y, 0.008000000379979610443115234375f))) * smoothstep(0.014999999664723873138427734375f, 0.04500000178813934326171875f, c.y);
    return max(g, 0.85000002384185791015625f * olive);
}

int indoorStories()
{
    uint _453_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _453_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

int4 indoorCell(int2 at, int row)
{
    uint _527_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _527_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _533 = row < 0;
    bool _544;
    if (!_533)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _544 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _544 = _533;
    }
    if (_544)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

bool clearOfWalls(float2 xy)
{
    int2 param = int2(floor(xy + ambient_frame.w.xx));
    int param_1 = 0;
    int4 param_2 = indoorCell(param, param_1);
    return structureDistance(param_2) >= 3;
}

float nearIndoorWall(float2 xy, float z, float radius)
{
    float2 param = xy;
    if (clearOfWalls(param))
    {
        return 0.0f;
    }
    float w = 0.0f;
    float _2921;
    float _2931;
    for (int i = 0; (i < 4) && (w < 0.25f); i++)
    {
        if (i == 0)
        {
            _2921 = 1.0f;
        }
        else
        {
            _2921 = (i == 1) ? (-1.0f) : 0.0f;
        }
        if (i == 2)
        {
            _2931 = 1.0f;
        }
        else
        {
            _2931 = (i == 3) ? (-1.0f) : 0.0f;
        }
        float2 card = float2(_2921, _2931) * radius;
        float2 diag = float2((i < 2) ? 1.0f : (-1.0f), ((i & 1) == 1) ? 1.0f : (-1.0f)) * radius;
        float3 param_1 = float3(xy + card, z);
        w = max(w, indoors(param_1));
        float3 param_2 = float3(xy + diag, z);
        w = max(w, indoors(param_2));
    }
    return w;
}

float3 mixPerceptual(float3 a, float3 b, float t)
{
    float3 m = lerp(sqrt(max(a, 0.0f.xxx)), sqrt(max(b, 0.0f.xxx)), clamp(t, 0.0f, 1.0f).xxx);
    return m * m;
}

float pressedAt(float2 at)
{
    uint _2383_dummy_parameter;
    int2 size = int2(spvTextureSize(trailMap, uint(0), _2383_dummy_parameter));
    if (size.x < 4)
    {
        return 0.0f;
    }
    float2 param = at;
    float2 lotPt = lotSource(param);
    float2 texel = ((lotPt + 1.0f.xx) * 32.0f) - 0.5f.xx;
    bool _2404 = texel.x < (-0.5f);
    bool _2411;
    if (!_2404)
    {
        _2411 = texel.y < (-0.5f);
    }
    else
    {
        _2411 = _2404;
    }
    bool _2422;
    if (!_2411)
    {
        _2422 = texel.x > (float(size.x) - 0.5f);
    }
    else
    {
        _2422 = _2411;
    }
    bool _2433;
    if (!_2422)
    {
        _2433 = texel.y > (float(size.y) - 0.5f);
    }
    else
    {
        _2433 = _2422;
    }
    if (_2433)
    {
        return 0.0f;
    }
    float sum = trailMap.Sample(_trailMap_sampler, ((lotPt + 1.0f.xx) * 32.0f) / float2(size)).x;
    return smoothstep(0.3499999940395355224609375f, 0.64999997615814208984375f, sum);
}

float openSnowHeight(float windSwell, float full, float amount)
{
    float windLead = (((windSwell - 0.5f) * 0.180000007152557373046875f) * smoothstep(0.0f, 0.100000001490116119384765625f, amount)) * (1.0f - (0.64999997615814208984375f * smoothstep(0.550000011920928955078125f, 1.0499999523162841796875f, amount)));
    float onset = clamp((amount + windLead) / max(amount, 9.9999997473787516355514526367188e-05f), 0.0f, 1.35000002384185791015625f);
    float _3005;
    if (onset <= 0.001000000047497451305389404296875f)
    {
        _3005 = 0.0f;
    }
    else
    {
        _3005 = (full * onset) * (0.839999973773956298828125f + (0.319999992847442626953125f * windSwell));
    }
    return _3005;
}

float sampleWindSwellAt(float2 q, int2 sfSize)
{
    float2 param = q;
    int2 param_1 = sfSize;
    float inBox = snowFieldInterior(param, param_1);
    if (inBox >= 0.75f)
    {
        float2 param_2 = q;
        int2 param_3 = sfSize;
        return snowField1.Sample(_snowField1_sampler, snowFieldUv(param_2, param_3)).z;
    }
    float2 param_4 = q;
    float2 param_5 = lotSource(param_4);
    float swell = windSwellAt(param_5);
    if (inBox <= (-0.75f))
    {
        return swell;
    }
    float2 param_6 = q;
    int2 param_7 = sfSize;
    return lerp(swell, snowField1.Sample(_snowField1_sampler, snowFieldUv(param_6, param_7)).z, smoothstep(-0.75f, 0.75f, inBox));
}

float pondBasinKeep(float2 q, float base, float wTile)
{
    if (wTile <= 0.008000000379979610443115234375f)
    {
        return 1.0f;
    }
    float2 param = q;
    float param_1 = base;
    float param_2 = wTile;
    float w0 = samplePondGroundWater(param, param_1, param_2);
    float2 param_3 = q + float2(0.048000000417232513427734375f, 0.0f);
    float param_4 = base;
    float param_5 = wTile;
    float2 param_6 = q - float2(0.048000000417232513427734375f, 0.0f);
    float param_7 = base;
    float param_8 = wTile;
    float2 param_9 = q + float2(0.0f, 0.048000000417232513427734375f);
    float param_10 = base;
    float param_11 = wTile;
    float2 param_12 = q - float2(0.0f, 0.048000000417232513427734375f);
    float param_13 = base;
    float param_14 = wTile;
    float wCard = 0.25f * (((samplePondGroundWater(param_3, param_4, param_5) + samplePondGroundWater(param_6, param_7, param_8)) + samplePondGroundWater(param_9, param_10, param_11)) + samplePondGroundWater(param_12, param_13, param_14));
    if ((w0 > 0.85000002384185791015625f) && (wCard > 0.800000011920928955078125f))
    {
        return 0.0f;
    }
    float2 param_15 = q + 0.0719999969005584716796875f.xx;
    float param_16 = base;
    float param_17 = wTile;
    float2 param_18 = q - 0.0719999969005584716796875f.xx;
    float param_19 = base;
    float param_20 = wTile;
    float2 param_21 = q + float2(0.0719999969005584716796875f, -0.0719999969005584716796875f);
    float param_22 = base;
    float param_23 = wTile;
    float2 param_24 = q - float2(0.0719999969005584716796875f, -0.0719999969005584716796875f);
    float param_25 = base;
    float param_26 = wTile;
    float wDiag = 0.25f * (((samplePondGroundWater(param_15, param_16, param_17) + samplePondGroundWater(param_18, param_19, param_20)) + samplePondGroundWater(param_21, param_22, param_23)) + samplePondGroundWater(param_24, param_25, param_26));
    float wSmooth = ((0.2599999904632568359375f * w0) + (0.439999997615814208984375f * wCard)) + (0.300000011920928955078125f * wDiag);
    return 1.0f - smoothstep(0.07999999821186065673828125f, 0.560000002384185791015625f, wSmooth);
}

float snowHeight(float2 q, SnowProfile snow, bool needSurface, bool needDirt, inout float4 sf0, inout float4 sf1)
{
    float amount = snow.amount;
    if (amount <= 0.001000000047497451305389404296875f)
    {
        return 0.0f;
    }
    float3 param = float3(q, snow.base + 0.100000001490116119384765625f);
    float expOut = surfaceSkyExposure(param);
    if ((expOut <= 0.001000000047497451305389404296875f) && (!needSurface))
    {
        return 0.0f;
    }
    float2 param_1 = q;
    int2 param_2 = snow.size;
    bool param_3 = needDirt;
    float4 param_4;
    float4 param_5;
    sampleSnowFields(param_1, param_2, param_3, param_4, param_5);
    sf0 = param_4;
    sf1 = param_5;
    float outside = min(sf0.x, expOut);
    if (outside <= 0.001000000047497451305389404296875f)
    {
        return 0.0f;
    }
    float bank = sf0.y;
    float overhead = sf0.z;
    float paved = sf0.w;
    float windSwell = sf1.z;
    float vacWear = snow.wear;
    float shelterDelay = ((0.1599999964237213134765625f * overhead) + (0.14000000059604644775390625f * vacWear)) * (1.0f - (0.62000000476837158203125f * smoothstep(0.4199999868869781494140625f, 1.0499999523162841796875f, amount)));
    float windLead = ((((windSwell - 0.5f) * 0.180000007152557373046875f) + (0.0500000007450580596923828125f * bank)) * smoothstep(0.0f, 0.100000001490116119384765625f, amount)) * (1.0f - (0.64999997615814208984375f * smoothstep(0.550000011920928955078125f, 1.0499999523162841796875f, amount)));
    float effAmt = max(0.0f, ((amount * (1.0f + (0.14000000059604644775390625f * bank))) - shelterDelay) + windLead);
    float onset = clamp(effAmt / max(amount, 9.9999997473787516355514526367188e-05f), 0.0f, 1.35000002384185791015625f);
    if (onset <= 0.001000000047497451305389404296875f)
    {
        return 0.0f;
    }
    float depthScale = (0.839999973773956298828125f + (0.319999992847442626953125f * windSwell)) * ((1.0f - (0.23999999463558197021484375f * overhead)) - (0.449999988079071044921875f * vacWear));
    float paveKeep = 1.0f;
    if (paved > 0.001000000047497451305389404296875f)
    {
        float2 param_6 = q;
        float2 lqP = lotSource(param_6);
        float2 param_7 = (lqP * 1.35000002384185791015625f) + 5.099999904632568359375f.xx;
        float2 param_8 = (lqP * 4.19999980926513671875f) + 19.299999237060546875f.xx;
        float driftN = (valueNoise(param_7) * 0.62000000476837158203125f) + (valueNoise(param_8) * 0.37999999523162841796875f);
        float effPaved = smoothstep(0.0599999986588954925537109375f + (0.4600000083446502685546875f * driftN), 0.7799999713897705078125f + (0.20000000298023223876953125f * driftN), paved);
        paveKeep = 1.0f - (effPaved * lerp(0.9700000286102294921875f, 0.995999991893768310546875f, clamp(amount - 0.60000002384185791015625f, 0.0f, 1.0f)));
    }
    float _3200;
    if (sf1.x > 0.008000000379979610443115234375f)
    {
        float2 param_9 = q;
        float param_10 = snow.base;
        float param_11 = sf1.x;
        _3200 = pondBasinKeep(param_9, param_10, param_11);
    }
    else
    {
        _3200 = 1.0f;
    }
    float waterKeep = _3200;
    float height = (((((snow.full * onset) * outside) * depthScale) * (1.0f + (0.1599999964237213134765625f * bank))) * paveKeep) * waterKeep;
    if (height <= 0.001000000047497451305389404296875f)
    {
        return 0.0f;
    }
    float _3238;
    if (snow.hasTrail)
    {
        float2 param_12 = q;
        _3238 = height - (min(0.02500000037252902984619140625f, height * 0.5f) * pressedAt(param_12));
    }
    else
    {
        _3238 = height;
    }
    return _3238;
}

float3 marchSnowDrift(float3 srcCol, inout float3 baseCol, float lumVal, float3 pt, float baseZ, float h0, float amount, float deep, float earthMask, float terrainWear, float isVacSnowLot, bool isGround, int2 sfSize, float4 sf0A, float4 sf1A, float capCoverage, out float outEdge, out float outHitT, out float outHitS)
{
    outEdge = 0.0f;
    outHitT = -1.0f;
    outHitS = 0.0f;
    if (sfSize.x <= 4)
    {
        return baseCol;
    }
    float full = (0.054999999701976776123046875f * min(amount, 1.0f)) + (0.2849999964237213134765625f * deep);
    float top = full * 1.9500000476837158203125f;
    if (h0 >= top)
    {
        return baseCol;
    }
    bool _3818 = !isGround;
    bool _3826;
    if (_3818)
    {
        float2 param = pt.xy;
        _3826 = !clearOfWalls(param);
    }
    else
    {
        _3826 = _3818;
    }
    if (_3826)
    {
        bool _3833 = pt.z < (baseZ - 0.0199999995529651641845703125f);
        bool _3846;
        if (_3833)
        {
            float2 param_1 = pt.xy;
            float param_2 = baseZ + 0.100000001490116119384765625f;
            float param_3 = 0.119999997317790985107421875f;
            _3846 = nearIndoorWall(param_1, param_2, param_3) >= 0.0500000007450580596923828125f;
        }
        else
        {
            _3846 = _3833;
        }
        if (_3846)
        {
            return baseCol;
        }
        float _3862;
        for (int i = 0; i < 3; i++)
        {
            if (i == 0)
            {
                _3862 = 0.07999999821186065673828125f;
            }
            else
            {
                _3862 = (i == 1) ? 0.20000000298023223876953125f : 0.319999992847442626953125f;
            }
            float toCamera = _3862;
            float3 param_4 = float3(pt.xy + toCamera.xx, baseZ + 0.100000001490116119384765625f);
            if (indoors(param_4) > 0.300000011920928955078125f)
            {
                return baseCol;
            }
        }
        float mWallR = 0.4199999868869781494140625f * smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, h0);
        if (mWallR > 0.004999999888241291046142578125f)
        {
            float2 param_5 = pt.xy;
            float param_6 = baseZ + 0.100000001490116119384765625f;
            float param_7 = mWallR;
            bool _3907 = nearIndoorWall(param_5, param_6, param_7) >= 0.0500000007450580596923828125f;
            bool _3922;
            if (!_3907)
            {
                float2 param_8 = pt.xy;
                float param_9 = (baseZ + 2.9500000476837158203125f) + 0.100000001490116119384765625f;
                float param_10 = mWallR;
                _3922 = nearIndoorWall(param_8, param_9, param_10) >= 0.0500000007450580596923828125f;
            }
            else
            {
                _3922 = _3907;
            }
            bool _3936;
            if (!_3922)
            {
                float2 param_11 = pt.xy;
                float param_12 = pt.z;
                float param_13 = mWallR;
                _3936 = nearIndoorWall(param_11, param_12, param_13) >= 0.0500000007450580596923828125f;
            }
            else
            {
                _3936 = _3922;
            }
            if (_3936)
            {
                return baseCol;
            }
        }
    }
    float groundWear = (isGround && (earthMask > 0.00999999977648258209228515625f)) ? terrainWear : 0.0f;
    uint _3951_dummy_parameter;
    bool hasTrail = int2(spvTextureSize(trailMap, uint(0), _3951_dummy_parameter)).x > 1;
    float e = 0.119999997317790985107421875f;
    float hitT = -1.0f;
    float hitS = 0.0f;
    float faceBlend = 0.0f;
    float2 q = pt.xy;
    float gx = 0.0f;
    float gy = 0.0f;
    bool analyticDone = false;
    float4 qSf0 = 0.0f.xxxx;
    float4 qSf1 = 0.0f.xxxx;
    if (((isGround && (h0 == 0.0f)) && (groundWear <= 9.9999997473787516355514526367188e-05f)) && (amount > 0.001000000047497451305389404296875f))
    {
        float maxOff = (0.5f * (top / 0.4000000059604644775390625f)) + 0.14000000059604644775390625f;
        float2 farPt = pt.xy + maxOff.xx;
        float2 param_14 = farPt;
        int2 param_15 = sfSize;
        bool param_16 = false;
        float4 param_17;
        float4 param_18;
        sampleSnowFields(param_14, param_15, param_16, param_17, param_18);
        float4 sf0B = param_17;
        float4 sf1B = param_18;
        bool _4008 = min(sf0A.x, sf0B.x) > 0.999000012874603271484375f;
        bool _4023;
        if (_4008)
        {
            _4023 = max(max(sf0A.y, sf0B.y), max(sf0A.z, sf0B.z)) <= 9.9999997473787516355514526367188e-05f;
        }
        else
        {
            _4023 = _4008;
        }
        bool _4032;
        if (_4023)
        {
            _4032 = max(sf0A.w, sf0B.w) <= 9.9999997473787516355514526367188e-05f;
        }
        else
        {
            _4032 = _4023;
        }
        if (_4032)
        {
            bool _4040 = max(sf1A.x, sf1B.x) <= 9.9999997473787516355514526367188e-05f;
            bool _4053;
            if (_4040)
            {
                float3 param_19 = float3(pt.xy, baseZ + 0.100000001490116119384765625f);
                _4053 = surfaceSkyExposure(param_19) > 0.999000012874603271484375f;
            }
            else
            {
                _4053 = _4040;
            }
            bool _4065;
            if (_4053)
            {
                float3 param_20 = float3(farPt, baseZ + 0.100000001490116119384765625f);
                _4065 = surfaceSkyExposure(param_20) > 0.999000012874603271484375f;
            }
            else
            {
                _4065 = _4053;
            }
            bool _4091;
            if (_4065)
            {
                bool _4069 = !hasTrail;
                bool _4090;
                if (!_4069)
                {
                    float2 param_21 = pt.xy;
                    float _4076 = pressedAt(param_21);
                    bool _4077 = _4076 <= 0.0f;
                    bool _4089;
                    if (_4077)
                    {
                        float2 param_22 = pt.xy + (0.5f * maxOff).xx;
                        _4089 = pressedAt(param_22) <= 0.0f;
                    }
                    else
                    {
                        _4089 = _4077;
                    }
                    _4090 = _4089;
                }
                else
                {
                    _4090 = _4069;
                }
                _4091 = _4090;
            }
            else
            {
                _4091 = _4065;
            }
            if (_4091)
            {
                float param_23 = sf1A.z;
                float param_24 = full;
                float param_25 = amount;
                float shA = openSnowHeight(param_23, param_24, param_25);
                if (shA > 0.001000000047497451305389404296875f)
                {
                    float param_26 = sf1B.z;
                    float param_27 = full;
                    float param_28 = amount;
                    float shB = openSnowHeight(param_26, param_27, param_28);
                    float slope = (shB - shA) / max(0.800000011920928955078125f * maxOff, 9.9999997473787516355514526367188e-05f);
                    float candT = max(0.0f, (shA / 0.4000000059604644775390625f) / max(1.0f - slope, 0.20000000298023223876953125f));
                    float2 candQ = pt.xy + (0.5f * candT).xx;
                    bool _4140 = !hasTrail;
                    bool _4148;
                    if (!_4140)
                    {
                        float2 param_29 = candQ;
                        _4148 = pressedAt(param_29) <= 0.0f;
                    }
                    else
                    {
                        _4148 = _4140;
                    }
                    if (_4148)
                    {
                        hitT = candT;
                        q = candQ;
                        float2 param_30 = q;
                        int2 param_31 = sfSize;
                        bool param_32 = isVacSnowLot > 0.3499999940395355224609375f;
                        float4 param_33;
                        float4 param_34;
                        sampleSnowFields(param_30, param_31, param_32, param_33, param_34);
                        qSf0 = param_33;
                        qSf1 = param_34;
                        float param_35 = qSf1.z;
                        float param_36 = full;
                        float param_37 = amount;
                        hitS = openSnowHeight(param_35, param_36, param_37);
                        float2 param_38 = q + float2(e, 0.0f);
                        int2 param_39 = sfSize;
                        float param_40 = sampleWindSwellAt(param_38, param_39);
                        float param_41 = full;
                        float param_42 = amount;
                        gx = (openSnowHeight(param_40, param_41, param_42) - hitS) / e;
                        float2 param_43 = q + float2(0.0f, e);
                        int2 param_44 = sfSize;
                        float param_45 = sampleWindSwellAt(param_43, param_44);
                        float param_46 = full;
                        float param_47 = amount;
                        gy = (openSnowHeight(param_45, param_46, param_47) - hitS) / e;
                        analyticDone = true;
                    }
                }
            }
        }
    }
    float4 nearX;
    float4 nearY;
    if (!analyticDone)
    {
        SnowProfile _4224 = { baseZ, full, amount, (isVacSnowLot * groundWear) * 0.7200000286102294921875f, sfSize, hasTrail };
        SnowProfile profile = _4224;
        int steps = (amount > 1.0f) ? 8 : 6;
        float dt = ((top - h0) / 0.4000000059604644775390625f) / float(steps);
        float nextS = -1.0f;
        float prevDiff = 0.0f;
        float prevS = 0.0f;
        bool hasPrev = false;
        int _4243 = steps - 1;
        float4 unused1;
        float4 param_52;
        float4 param_53;
        for (int i_1 = _4243; i_1 >= 0; i_1--)
        {
            float t = float(i_1) * dt;
            float2 param_48 = pt.xy + (0.5f * t).xx;
            SnowProfile param_49 = profile;
            bool param_50 = false;
            bool param_51 = false;
            float _4272 = snowHeight(param_48, param_49, param_50, param_51, param_52, param_53);
            float4 unused0 = param_52;
            unused1 = param_53;
            float sh = _4272;
            float diff = sh - (h0 + (0.4000000059604644775390625f * t));
            if (diff > 0.0f)
            {
                hitT = t;
                hitS = sh;
                if (hasPrev)
                {
                    hitT += ((dt * diff) / max(diff - prevDiff, 9.9999997473787516355514526367188e-05f));
                    nextS = prevS;
                }
                break;
            }
            prevDiff = diff;
            prevS = sh;
            hasPrev = true;
        }
        if (hitT < 0.0f)
        {
            return baseCol;
        }
        q = pt.xy + (0.5f * hitT).xx;
        float _4321;
        if (nextS >= 0.0f)
        {
            _4321 = smoothstep((0.7200000286102294921875f * dt) + 0.017999999225139617919921875f, (0.7200000286102294921875f * dt) + 0.05200000107288360595703125f, hitS - nextS);
        }
        else
        {
            _4321 = 0.0f;
        }
        faceBlend = _4321;
        float _4340;
        if (isGround)
        {
            float2 param_54 = q;
            SnowProfile param_55 = profile;
            bool param_56 = true;
            bool param_57 = isVacSnowLot > 0.3499999940395355224609375f;
            float4 param_58;
            float4 param_59;
            float _4353 = snowHeight(param_54, param_55, param_56, param_57, param_58, param_59);
            qSf0 = param_58;
            qSf1 = param_59;
            _4340 = _4353;
        }
        else
        {
            _4340 = h0 + (0.4000000059604644775390625f * hitT);
        }
        float s0 = _4340;
        float2 param_60 = q + float2(e, 0.0f);
        SnowProfile param_61 = profile;
        bool param_62 = isGround;
        bool param_63 = false;
        float4 param_64;
        float4 param_65;
        float _4375 = snowHeight(param_60, param_61, param_62, param_63, param_64, param_65);
        nearX = param_64;
        unused1 = param_65;
        gx = (_4375 - s0) / e;
        float2 param_66 = q + float2(0.0f, e);
        SnowProfile param_67 = profile;
        bool param_68 = isGround;
        bool param_69 = false;
        float4 param_70;
        float4 param_71;
        float _4395 = snowHeight(param_66, param_67, param_68, param_69, param_70, param_71);
        nearY = param_70;
        unused1 = param_71;
        gy = (_4395 - s0) / e;
    }
    float _4404;
    if (isGround)
    {
        _4404 = qSf0.w;
    }
    else
    {
        _4404 = 0.0f;
    }
    float qPaved = _4404;
    float _4413;
    if (isGround)
    {
        _4413 = qSf1.y;
    }
    else
    {
        _4413 = 0.0f;
    }
    float qCement = _4413;
    float _4422;
    if (isGround)
    {
        _4422 = 1.0f - smoothstep(0.014999999664723873138427734375f, 0.085000000894069671630859375f, hitS);
    }
    else
    {
        _4422 = 0.0f;
    }
    float thinTaper = _4422;
    float paveEdgeSoft = max(smoothstep(0.0199999995529651641845703125f, 0.36000001430511474609375f, qPaved), thinTaper);
    faceBlend *= (1.0f - paveEdgeSoft);
    float3 n2 = normalize(float3(-gx, -gy, 1.0f));
    float3 sunDir = normalize(ambient_sunLot.xyz);
    float lit = clamp(1.0f + (1.0499999523162841796875f * (dot(n2, sunDir) - sunDir.z)), 0.7200000286102294921875f, 1.17999994754791259765625f);
    lit = lerp(lit, max(lit, 0.980000019073486328125f), paveEdgeSoft);
    if (isGround && (!analyticDone))
    {
        float roadside = smoothstep(0.0f, 0.0500000007450580596923828125f, max(qPaved, max(nearX.w, nearY.w)));
        lit = lerp(lit, clamp(lit, 0.980000019073486328125f, 1.03999996185302734375f), roadside);
    }
    float2 param_72 = q;
    float2 lq = lotSource(param_72);
    float2 param_73 = lq;
    float qCrust = snowCrust(param_73);
    float2 param_74 = (lq * 0.2599999904632568359375f) + 9.0f.xx;
    float qSwell = valueNoise(param_74);
    float grainShade = ((1.0f - qCrust) * lerp(0.0900000035762786865234375f, 0.039999999105930328369140625f, deep)) + ((1.0f - smoothstep(0.20000000298023223876953125f, 0.800000011920928955078125f, qSwell)) * 0.0900000035762786865234375f);
    float3 qSnow = lerp(float3(0.7599999904632568359375f, 0.829999983310699462890625f, 0.939999997615814208984375f), float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f), clamp(grainShade, 0.0f, 0.300000011920928955078125f).xxx);
    float _4522;
    if (isGround)
    {
        float3 param_75 = srcCol;
        _4522 = clamp(max(qCement, smoothstep(0.1599999964237213134765625f, 0.319999992847442626953125f, lumVal) * (1.0f - smoothstep(0.02999999932944774627685546875f, 0.119999997317790985107421875f, greenOf(param_75)))), 0.0f, 1.0f);
    }
    else
    {
        _4522 = 0.0f;
    }
    float greySlab = _4522;
    float _4540;
    if (isGround)
    {
        _4540 = lerp(min(lumVal, 0.2199999988079071044921875f), 0.0900000035762786865234375f, greySlab);
    }
    else
    {
        _4540 = 0.20999999344348907470703125f;
    }
    float under = _4540;
    qSnow *= (1.0f + ((0.2599999904632568359375f * (1.0f - smoothstep(0.017999999225139617919921875f, 0.064999997615814208984375f, hitS))) * (under - 0.1599999964237213134765625f)));
    if ((isGround && (qPaved < 0.3499999940395355224609375f)) && (isVacSnowLot > 0.3499999940395355224609375f))
    {
        float qEarth = earthMask * (1.0f - qCement);
        if (qEarth > 0.00999999977648258209228515625f)
        {
            float thinness = 1.0f - smoothstep(0.01200000010430812835693359375f, 0.100000001490116119384765625f, hitS);
            float qBank = qSf0.y;
            float patchDirt = smoothstep(0.560000002384185791015625f, 0.87999999523162841796875f, qSf1.w) * (1.0f - (0.800000011920928955078125f * qBank));
            float rawDirt = max(terrainWear * 0.86000001430511474609375f, patchDirt * 0.100000001490116119384765625f);
            float thinScale = lerp(0.699999988079071044921875f + (0.300000011920928955078125f * thinness), 0.4000000059604644775390625f + (0.60000002384185791015625f * thinness), 1.0f - terrainWear);
            float dirtMix = clamp(((rawDirt * thinScale) * (1.0f - qPaved)) * qEarth, 0.0f, 0.86000001430511474609375f);
            float dirtBlend = smoothstep(0.119999997317790985107421875f, 0.819999992847442626953125f, dirtMix + ((0.5f - qCrust) * 0.100000001490116119384765625f)) * isVacSnowLot;
            float3 qDirt = lerp(float3(0.08200000226497650146484375f, 0.04500000178813934326171875f, 0.006000000052154064178466796875f), float3(0.33700001239776611328125f, 0.1780000030994415283203125f, 0.0529999993741512298583984375f), (0.3499999940395355224609375f + (0.550000011920928955078125f * qCrust)).xxx) * lerp(0.819999992847442626953125f, 1.14999997615814208984375f, smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, lumVal));
            qDirt = lerp(qDirt, srcCol, ((0.64999997615814208984375f * isVacSnowLot) * smoothstep(0.100000001490116119384765625f, 0.300000011920928955078125f, terrainWear)).xxx);
            float3 param_76 = qSnow;
            float3 param_77 = qDirt;
            float param_78 = dirtBlend;
            qSnow = mixPerceptual(param_76, param_77, param_78);
        }
    }
    float _4672;
    if ((!analyticDone) && hasTrail)
    {
        float2 param_79 = q;
        _4672 = pressedAt(param_79);
    }
    else
    {
        _4672 = 0.0f;
    }
    float pressed = _4672;
    if (pressed > 0.0f)
    {
        float2 toSun = normalize(ambient_sunLot.xy + 9.9999997473787516355514526367188e-05f.xx) * 0.02999999932944774627685546875f;
        float2 param_80 = q + toSun;
        float shaded = clamp(pressed - pressedAt(param_80), 0.0f, 1.0f);
        float2 param_81 = q - toSun;
        float facing2 = clamp(pressed - pressedAt(param_81), 0.0f, 1.0f);
        qSnow = lerp(qSnow, float3(0.4140000045299530029296875f, 0.49500000476837158203125f, 0.6480000019073486328125f), (0.2800000011920928955078125f * pressed).xxx) * ((1.0f - (0.119999997317790985107421875f * shaded)) + (0.070000000298023223876953125f * facing2));
    }
    float daySun2 = max(0.0f, 1.0f - ambient_weather.w);
    float2 param_82 = lq * 24.0f;
    float2 param_83 = (lq * 41.0f) + 31.700000762939453125f.xx;
    float qGlint = smoothstep(0.680000007152557373046875f, 0.939999997615814208984375f, valueNoise(param_82) * valueNoise(param_83)) * daySun2;
    qSnow += (float3(0.0199999995529651641845703125f, 0.0240000002086162567138671875f, 0.034000001847743988037109375f) * qGlint);
    float3 seen = lerp(qSnow * lit, float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f) * (0.89999997615814208984375f + (0.07999999821186065673828125f * qCrust)), faceBlend.xxx);
    float3 param_84 = srcCol;
    float pondWater = pondWaterOf(param_84);
    float normSnow = hitS / 0.054999999701976776123046875f;
    float2 param_85 = (lq * 22.0f) + 4.099999904632568359375f.xx;
    float2 param_86 = (lq * 39.0f) + 13.69999980926513671875f.xx;
    float tuft = (valueNoise(param_85) * 0.64999997615814208984375f) + (valueNoise(param_86) * 0.3499999940395355224609375f);
    float3 param_87 = srcCol;
    float grassBlade = (greenOf(param_87) * (1.0f - pondWater)) * clamp((0.449999988079071044921875f * smoothstep(0.039999999105930328369140625f, 0.1599999964237213134765625f, lumVal)) + (0.550000011920928955078125f * tuft), 0.0f, 1.0f);
    float roughness = lerp(grassBlade, max(grassBlade, 0.300000011920928955078125f + (0.4000000059604644775390625f * tuft)), greySlab);
    float _4822;
    if (qPaved > 0.00999999977648258209228515625f)
    {
        _4822 = 0.550000011920928955078125f + (0.449999988079071044921875f * tuft);
    }
    else
    {
        _4822 = 1.0f;
    }
    float stoneGrain = _4822;
    float dust = smoothstep(0.02999999932944774627685546875f, 0.319999992847442626953125f, normSnow * stoneGrain) * (1.0f - ((0.4799999892711639404296875f * roughness) * (1.0f - smoothstep(0.2199999988079071044921875f, 0.62000000476837158203125f, normSnow))));
    float blanket = smoothstep(0.2199999988079071044921875f + (0.100000001490116119384765625f * roughness), 0.62000000476837158203125f, normSnow);
    baseCol *= lerp(1.0f, 0.300000011920928955078125f, greySlab * smoothstep(0.119999997317790985107421875f, 0.449999988079071044921875f, normSnow));
    float edge = clamp(lerp(0.449999988079071044921875f * dust, 1.0f, blanket), 0.0f, 1.0f);
    outEdge = edge;
    outHitT = hitT;
    outHitS = hitS;
    float extra = max(0.0f, edge - capCoverage) / max(1.0f - capCoverage, 9.9999997473787516355514526367188e-05f);
    float3 param_88 = baseCol;
    float3 param_89 = seen;
    float param_90 = extra;
    return mixPerceptual(param_88, param_89, param_90);
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1280 = size.x <= 0.0f;
    bool _1287;
    if (!_1280)
    {
        _1287 = size.y <= 0.0f;
    }
    else
    {
        _1287 = _1280;
    }
    if (_1287)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1300;
    if (orientation == 1)
    {
        _1300 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1314;
        if (orientation == 2)
        {
            _1314 = size - _point;
        }
        else
        {
            float2 _1323;
            if (orientation == 3)
            {
                _1323 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1323 = _point;
            }
            _1314 = _1323;
        }
        _1300 = _1314;
    }
    float2 source_1 = _1300;
    uint _1342_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1342_dummy_parameter));
    bool _1349 = mapSize.y >= (mapSize.x * 2);
    bool _1355;
    if (_1349)
    {
        _1355 = mapSize.x > 1;
    }
    else
    {
        _1355 = _1349;
    }
    int2 _1356;
    if (_1355)
    {
        _1356 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1356 = mapSize;
    }
    int2 baseSize = _1356;
    if (baseSize.x <= 1)
    {
        return fallback;
    }
    float2 clamped = clamp(source_1, 0.0f.xx, max(size - 0.001000000047497451305389404296875f.xx, 0.0f.xx));
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = clamp(int2(floor(clamped * texelsPerTile)), int2(0, 0), baseSize - int2(1, 1));
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return fallback;
    }
    return float(((data.y * 256) + data.z) - 32768) / 256.0f;
}

float3 litOutdoor(float3 c)
{
    return c * clamp(ambient_outdoorTint.xyz, 0.0f.xxx, 1.0f.xxx);
}

void frag_main()
{
    int2 ip = int2(floor(gl_FragCoord.xy));
    float4 orig = source.Load(int3(ip, 0));
    lift = 0.0f.xxxx;
    float2 pixel = float2(ip) + 0.5f.xx;
    bool _4907 = pixel.x >= ambient_extent.x;
    bool _4916;
    if (!_4907)
    {
        _4916 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _4916 = _4907;
    }
    if (_4916)
    {
        color = orig;
        return;
    }
    float2 param = pixel;
    float4 centre = positionAt(param);
    if (centre.w > 0.75f)
    {
        color = orig;
        return;
    }
    float3 param_1 = orig.xyz;
    float3 src = unlitOutdoor(param_1);
    float4 built = builtSurfaceMap.Load(int3(ip, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    bool onRoof = kind == 3;
    bool _4956 = !onRoof;
    bool _4962;
    if (_4956)
    {
        _4962 = centre.w > 0.25f;
    }
    else
    {
        _4962 = _4956;
    }
    bool ground = _4962;
    bool mapped = ambient_sunLot.w > 0.0f;
    float _4969;
    if (ground)
    {
        _4969 = ((0.62000000476837158203125f - groundMap.Load(int3(ip, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    else
    {
        _4969 = (0.62000000476837158203125f - depthMap.Load(int3(ip, 0)).x) / 0.0030000000260770320892333984375f;
    }
    float key = _4969;
    float2 param_2 = centre.xy;
    float param_3 = key;
    bool param_4 = ground;
    float2 param_5 = ambient_frame.xy;
    float3 here = lotPoint(param_2, param_3, param_4, param_5);
    float _5009;
    if (mapped && (!onRoof))
    {
        float3 param_6 = here;
        _5009 = indoors(param_6);
    }
    else
    {
        _5009 = 0.0f;
    }
    float inHere = _5009;
    float _5019;
    if (mapped)
    {
        _5019 = 1.0f - inHere;
    }
    else
    {
        _5019 = 1.0f;
    }
    float outdoor = _5019;
    if ((mapped && (!ground)) && (!onRoof))
    {
        float3 param_7 = here - float3(0.0f, 0.0f, 0.25f);
        outdoor = min(outdoor, 1.0f - indoors(param_7));
    }
    if (outdoor <= 0.0f)
    {
        color = orig;
        return;
    }
    float _5054;
    if (mapped && (!onRoof))
    {
        float3 _5058;
        if (ground)
        {
            _5058 = here;
        }
        else
        {
            _5058 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
        }
        float3 param_8 = _5058;
        _5054 = surfaceSkyExposure(param_8);
    }
    else
    {
        _5054 = 1.0f;
    }
    float skyExposed = _5054;
    float winterOutdoor = min(outdoor, skyExposed);
    if (mapped)
    {
        winterOutdoor *= (1.0f - smoothstep(0.319999992847442626953125f, 0.4799999892711639404296875f, inHere));
    }
    float3 result = src;
    if (winterOutdoor > 9.9999997473787516355514526367188e-05f)
    {
        float2 param_9 = here.xy;
        float2 lot = lotSource(param_9);
        float amount = ambient_season.y;
        uint _5101_dummy_parameter;
        int2 sfSize = int2(spvTextureSize(snowField0, uint(0), _5101_dummy_parameter));
        float4 sf0Here = float4(1.0f, 0.0f, 0.0f, 0.0f);
        float4 sf1Here = 0.0f.xxxx;
        bool _5111;
        if (ground)
        {
            _5111 = sfSize.x > 4;
        }
        else
        {
            _5111 = ground;
        }
        if (_5111)
        {
            float2 param_10 = here.xy;
            int2 param_11 = sfSize;
            bool param_12 = false;
            float4 param_13;
            float4 param_14;
            sampleSnowFields(param_10, param_11, param_12, param_13, param_14);
            sf0Here = param_13;
            sf1Here = param_14;
        }
        float covered = 0.0f;
        bool _5149;
        if (mapped)
        {
            bool _5135;
            if (ground)
            {
                _5135 = sfSize.x > 4;
            }
            else
            {
                _5135 = ground;
            }
            bool _5141;
            if (_5135)
            {
                _5141 = sf0Here.y <= 9.9999997473787516355514526367188e-05f;
            }
            else
            {
                _5141 = _5135;
            }
            bool _5147;
            if (_5141)
            {
                _5147 = sf0Here.z <= 9.9999997473787516355514526367188e-05f;
            }
            else
            {
                _5147 = _5141;
            }
            _5149 = !_5147;
        }
        else
        {
            _5149 = mapped;
        }
        if (_5149)
        {
            float2 param_15 = here.xy;
            covered = smoothstep(0.300000011920928955078125f, 0.89999997615814208984375f, topAt(param_15) - here.z);
            float2 param_16 = here.xy + float2(0.3499999940395355224609375f, 0.0f);
            covered += smoothstep(0.300000011920928955078125f, 0.89999997615814208984375f, topAt(param_16) - here.z);
            float2 param_17 = here.xy - float2(0.3499999940395355224609375f, 0.0f);
            covered += smoothstep(0.300000011920928955078125f, 0.89999997615814208984375f, topAt(param_17) - here.z);
            float2 param_18 = here.xy + float2(0.0f, 0.3499999940395355224609375f);
            covered += smoothstep(0.300000011920928955078125f, 0.89999997615814208984375f, topAt(param_18) - here.z);
            float2 param_19 = here.xy - float2(0.0f, 0.3499999940395355224609375f);
            covered += smoothstep(0.300000011920928955078125f, 0.89999997615814208984375f, topAt(param_19) - here.z);
            covered *= 0.20000000298023223876953125f;
        }
        uint _5212_dummy_parameter;
        bool _5214 = int2(spvTextureSize(simMap, uint(0), _5212_dummy_parameter)).x > 1;
        bool _5223;
        if (_5214)
        {
            _5223 = simMap.Load(int3(ip, 0)).x > 0.5f;
        }
        else
        {
            _5223 = _5214;
        }
        bool sim = _5223;
        uint _5227_dummy_parameter;
        bool hasSpriteLayer = int2(spvTextureSize(spriteMap, uint(0), _5227_dummy_parameter)).x > 4;
        float4 _5232;
        if (hasSpriteLayer)
        {
            _5232 = spriteMap.Load(int3(ip, 0));
        }
        else
        {
            _5232 = 0.0f.xxxx;
        }
        float4 sp = _5232;
        bool _5245 = (!onRoof) && hasSpriteLayer;
        bool _5251;
        if (_5245)
        {
            _5251 = sp.w > 0.0040000001899898052215576171875f;
        }
        else
        {
            _5251 = _5245;
        }
        bool _5257;
        if (_5251)
        {
            _5257 = sp.w < 0.9900000095367431640625f;
        }
        else
        {
            _5257 = _5251;
        }
        bool hasPartialSprite = _5257;
        float3 param_20 = sp.xyz;
        float3 spUnlit = unlitOutdoor(param_20);
        float3 maxUnlit = maxUnlitOutdoor();
        float3 _5267;
        if (hasPartialSprite)
        {
            _5267 = clamp((src - spUnlit) / max(1.0f - sp.w, 0.0199999995529651641845703125f).xxx, 0.0f.xxx, maxUnlit);
        }
        else
        {
            _5267 = src;
        }
        float3 spriteB = _5267;
        float3 _5286;
        if (hasPartialSprite)
        {
            _5286 = clamp(spUnlit / sp.w.xxx, 0.0f.xxx, maxUnlit);
        }
        else
        {
            _5286 = src;
        }
        float3 spriteF = _5286;
        float3 _5303;
        if (ground && hasPartialSprite)
        {
            _5303 = spriteB;
        }
        else
        {
            bool3 _5314 = ((!ground) && hasPartialSprite).xxx;
            _5303 = float3(_5314.x ? spriteF.x : src.x, _5314.y ? spriteF.y : src.y, _5314.z ? spriteF.z : src.z);
        }
        float3 workSrc = _5303;
        float vacLot = 1.0f - smoothstep(0.25f, 0.75f, ambient_seasonExtra.x);
        float3 param_21 = workSrc;
        float3 param_22 = float3(sf0Here.w, sf1Here.xy);
        float param_23 = float(ground);
        float param_24 = vacLot;
        float param_25;
        float param_26;
        float param_27;
        float param_28;
        float param_29;
        float param_30;
        evalGroundTerms(param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29, param_30);
        float isVacSnowLot = param_25;
        float earthMask = param_26;
        float terrainWear = param_27;
        float workGreen = param_28;
        float workLum = param_29;
        float wTileHere = param_30;
        float2 param_31 = lot;
        float hereCrust = snowCrust(param_31);
        float3 _5362;
        if (sim)
        {
            _5362 = workSrc;
        }
        else
        {
            float3 param_32 = workSrc;
            float3 param_33 = here;
            float2 param_34 = lot;
            float param_35 = workLum;
            float param_36 = workGreen;
            float param_37 = hereCrust;
            float param_38 = isVacSnowLot;
            float param_39 = covered;
            bool param_40 = ground;
            float param_41 = amount;
            float param_42 = wTileHere;
            _5362 = winterDullColor(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39, param_40, param_41, param_42);
        }
        float3 dull = _5362;
        float deep = clamp(amount - 1.0f, 0.0f, 1.0f);
        float poolWater = 0.0f;
        bool hasClampedBaseG = ground || (!mapped);
        float clampedBaseG = here.z;
        bool _5405 = !sim;
        bool _5413;
        if (_5405)
        {
            _5413 = (!ground) || (!mapped);
        }
        else
        {
            _5413 = _5405;
        }
        if (_5413)
        {
            float2 maxIdx = ambient_extent.xy - 1.0f.xx;
            float facing = 1.0f;
            bool smoothVertWall = false;
            if (((!ground) && (!onRoof)) && (kind != 2))
            {
                float3 p = centre.xyz;
                float s1 = max(2.0f, 2.0f * ambient_view.z);
                float s2 = s1 * 2.0f;
                float wxSum = 0.0f;
                float wySum = 0.0f;
                float3 dxAcc = 0.0f.xxx;
                float3 dyAcc = 0.0f.xxx;
                bool lOk1 = false;
                bool rOk1 = false;
                bool uOk1 = false;
                bool dOk1 = false;
                for (int r = 0; r < 2; r++)
                {
                    float st = (r == 0) ? s1 : s2;
                    float w = (r == 0) ? 0.60000002384185791015625f : 0.4000000059604644775390625f;
                    float2 lPx = floor(clamp(pixel - float2(st, 0.0f), 0.0f.xx, maxIdx)) + 0.5f.xx;
                    float2 rPx = floor(clamp(pixel + float2(st, 0.0f), 0.0f.xx, maxIdx)) + 0.5f.xx;
                    float2 param_43 = lPx;
                    float4 ql = positionAt(param_43);
                    float2 param_44 = rPx;
                    float4 qr = positionAt(param_44);
                    float dxl = abs(p.x - ql.x);
                    float dxr = abs(qr.x - p.x);
                    bool _5519 = (ql.w < 0.25f) && (dxl > 0.25f);
                    bool _5534;
                    if (_5519)
                    {
                        _5534 = abs(ql.z - p.z) < ((1.60000002384185791015625f * dxl) + 4.5f);
                    }
                    else
                    {
                        _5534 = _5519;
                    }
                    bool lOk = _5534;
                    bool _5541 = (qr.w < 0.25f) && (dxr > 0.25f);
                    bool _5554;
                    if (_5541)
                    {
                        _5554 = abs(qr.z - p.z) < ((1.60000002384185791015625f * dxr) + 4.5f);
                    }
                    else
                    {
                        _5554 = _5541;
                    }
                    bool rOk = _5554;
                    if (workGreen < 0.1500000059604644775390625f)
                    {
                        bool _5573;
                        if (lOk)
                        {
                            float3 param_45 = source.Load(int3(int2(lPx), 0)).xyz;
                            float3 param_46 = unlitOutdoor(param_45);
                            _5573 = greenOf(param_46) > 0.3499999940395355224609375f;
                        }
                        else
                        {
                            _5573 = lOk;
                        }
                        if (_5573)
                        {
                            lOk = false;
                        }
                        bool _5590;
                        if (rOk)
                        {
                            float3 param_47 = source.Load(int3(int2(rPx), 0)).xyz;
                            float3 param_48 = unlitOutdoor(param_47);
                            _5590 = greenOf(param_48) > 0.3499999940395355224609375f;
                        }
                        else
                        {
                            _5590 = rOk;
                        }
                        if (_5590)
                        {
                            rOk = false;
                        }
                        if (r == 0)
                        {
                            if (lOk)
                            {
                                float2 mPx = floor(clamp(pixel - float2(0.5f * st, 0.0f), 0.0f.xx, maxIdx)) + 0.5f.xx;
                                float2 param_49 = mPx;
                                float4 qm = positionAt(param_49);
                                bool _5617 = qm.w >= 0.25f;
                                bool _5636;
                                if (!_5617)
                                {
                                    _5636 = abs(qm.z - p.z) >= ((1.60000002384185791015625f * abs(p.x - qm.x)) + 4.5f);
                                }
                                else
                                {
                                    _5636 = _5617;
                                }
                                bool _5651;
                                if (!_5636)
                                {
                                    float3 param_50 = source.Load(int3(int2(mPx), 0)).xyz;
                                    float3 param_51 = unlitOutdoor(param_50);
                                    _5651 = greenOf(param_51) > 0.3499999940395355224609375f;
                                }
                                else
                                {
                                    _5651 = _5636;
                                }
                                if (_5651)
                                {
                                    lOk = false;
                                }
                            }
                            if (rOk)
                            {
                                float2 mPx_1 = floor(clamp(pixel + float2(0.5f * st, 0.0f), 0.0f.xx, maxIdx)) + 0.5f.xx;
                                float2 param_52 = mPx_1;
                                float4 qm_1 = positionAt(param_52);
                                bool _5674 = qm_1.w >= 0.25f;
                                bool _5693;
                                if (!_5674)
                                {
                                    _5693 = abs(qm_1.z - p.z) >= ((1.60000002384185791015625f * abs(qm_1.x - p.x)) + 4.5f);
                                }
                                else
                                {
                                    _5693 = _5674;
                                }
                                bool _5708;
                                if (!_5693)
                                {
                                    float3 param_53 = source.Load(int3(int2(mPx_1), 0)).xyz;
                                    float3 param_54 = unlitOutdoor(param_53);
                                    _5708 = greenOf(param_54) > 0.3499999940395355224609375f;
                                }
                                else
                                {
                                    _5708 = _5693;
                                }
                                if (_5708)
                                {
                                    rOk = false;
                                }
                            }
                        }
                        else
                        {
                            lOk = lOk && lOk1;
                            rOk = rOk && rOk1;
                        }
                    }
                    if (r == 0)
                    {
                        lOk1 = lOk;
                        rOk1 = rOk;
                    }
                    if (lOk && rOk)
                    {
                        dxAcc += ((qr.xyz - ql.xyz) * (0.5f * w));
                        wxSum += w;
                    }
                    else
                    {
                        if (rOk)
                        {
                            dxAcc += ((qr.xyz - p) * w);
                            wxSum += w;
                        }
                        else
                        {
                            if (lOk)
                            {
                                dxAcc += ((p - ql.xyz) * w);
                                wxSum += w;
                            }
                        }
                    }
                    float2 uPx = floor(clamp(pixel - float2(0.0f, st), 0.0f.xx, maxIdx)) + 0.5f.xx;
                    float2 dPx = floor(clamp(pixel + float2(0.0f, st), 0.0f.xx, maxIdx)) + 0.5f.xx;
                    float2 param_55 = uPx;
                    float4 qu = positionAt(param_55);
                    float2 param_56 = dPx;
                    float4 qd = positionAt(param_56);
                    float dyu = abs(p.y - qu.y);
                    float dyd = abs(qd.y - p.y);
                    bool _5820 = (qu.w < 0.25f) && (dyu > 0.25f);
                    bool _5833;
                    if (_5820)
                    {
                        _5833 = abs(qu.z - p.z) < ((2.2000000476837158203125f * dyu) + 4.5f);
                    }
                    else
                    {
                        _5833 = _5820;
                    }
                    bool uOk = _5833;
                    bool _5840 = (qd.w < 0.25f) && (dyd > 0.25f);
                    bool _5853;
                    if (_5840)
                    {
                        _5853 = abs(qd.z - p.z) < ((2.2000000476837158203125f * dyd) + 4.5f);
                    }
                    else
                    {
                        _5853 = _5840;
                    }
                    bool dOk = _5853;
                    if (workGreen < 0.1500000059604644775390625f)
                    {
                        bool _5872;
                        if (uOk)
                        {
                            float3 param_57 = source.Load(int3(int2(uPx), 0)).xyz;
                            float3 param_58 = unlitOutdoor(param_57);
                            _5872 = greenOf(param_58) > 0.3499999940395355224609375f;
                        }
                        else
                        {
                            _5872 = uOk;
                        }
                        if (_5872)
                        {
                            uOk = false;
                        }
                        bool _5889;
                        if (dOk)
                        {
                            float3 param_59 = source.Load(int3(int2(dPx), 0)).xyz;
                            float3 param_60 = unlitOutdoor(param_59);
                            _5889 = greenOf(param_60) > 0.3499999940395355224609375f;
                        }
                        else
                        {
                            _5889 = dOk;
                        }
                        if (_5889)
                        {
                            dOk = false;
                        }
                        if (r == 0)
                        {
                            if (uOk)
                            {
                                float2 mPx_2 = floor(clamp(pixel - float2(0.0f, 0.5f * st), 0.0f.xx, maxIdx)) + 0.5f.xx;
                                float2 param_61 = mPx_2;
                                float4 qm_2 = positionAt(param_61);
                                bool _5916 = qm_2.w >= 0.25f;
                                bool _5935;
                                if (!_5916)
                                {
                                    _5935 = abs(qm_2.z - p.z) >= ((2.2000000476837158203125f * abs(p.y - qm_2.y)) + 4.5f);
                                }
                                else
                                {
                                    _5935 = _5916;
                                }
                                bool _5950;
                                if (!_5935)
                                {
                                    float3 param_62 = source.Load(int3(int2(mPx_2), 0)).xyz;
                                    float3 param_63 = unlitOutdoor(param_62);
                                    _5950 = greenOf(param_63) > 0.3499999940395355224609375f;
                                }
                                else
                                {
                                    _5950 = _5935;
                                }
                                if (_5950)
                                {
                                    uOk = false;
                                }
                            }
                            if (dOk)
                            {
                                float2 mPx_3 = floor(clamp(pixel + float2(0.0f, 0.5f * st), 0.0f.xx, maxIdx)) + 0.5f.xx;
                                float2 param_64 = mPx_3;
                                float4 qm_3 = positionAt(param_64);
                                bool _5973 = qm_3.w >= 0.25f;
                                bool _5992;
                                if (!_5973)
                                {
                                    _5992 = abs(qm_3.z - p.z) >= ((2.2000000476837158203125f * abs(qm_3.y - p.y)) + 4.5f);
                                }
                                else
                                {
                                    _5992 = _5973;
                                }
                                bool _6007;
                                if (!_5992)
                                {
                                    float3 param_65 = source.Load(int3(int2(mPx_3), 0)).xyz;
                                    float3 param_66 = unlitOutdoor(param_65);
                                    _6007 = greenOf(param_66) > 0.3499999940395355224609375f;
                                }
                                else
                                {
                                    _6007 = _5992;
                                }
                                if (_6007)
                                {
                                    dOk = false;
                                }
                            }
                        }
                        else
                        {
                            uOk = uOk && uOk1;
                            dOk = dOk && dOk1;
                        }
                    }
                    if (r == 0)
                    {
                        uOk1 = uOk;
                        dOk1 = dOk;
                    }
                    if (uOk && dOk)
                    {
                        dyAcc += ((qd.xyz - qu.xyz) * (0.5f * w));
                        wySum += w;
                    }
                    else
                    {
                        if (dOk)
                        {
                            dyAcc += ((qd.xyz - p) * w);
                            wySum += w;
                        }
                        else
                        {
                            if (uOk)
                            {
                                dyAcc += ((p - qu.xyz) * w);
                                wySum += w;
                            }
                        }
                    }
                }
                facing = 0.0f;
                if ((wxSum > 0.0f) && (wySum > 0.0f))
                {
                    float3 dx = dxAcc / wxSum.xxx;
                    float3 dy = dyAcc / wySum.xxx;
                    float3 cr = cross(dy, dx);
                    float crLen = length(cr);
                    if (crLen > 9.9999997473787516355514526367188e-06f)
                    {
                        float3 n = cr / crLen.xxx;
                        if (n.z < 0.0f)
                        {
                            n = -n;
                        }
                        facing = clamp(dot(n, float3(0.0f, -0.866025388240814208984375f, 0.5f)), 0.0f, 1.0f);
                    }
                }
                smoothVertWall = (((lOk1 && rOk1) && uOk1) && dOk1) && (facing < 0.2199999988079071044921875f);
            }
            float2 param_67 = (lot * 0.180000007152557373046875f) + 4.30000019073486328125f.xx;
            float2 param_68 = (lot * 0.4199999868869781494140625f) + 13.1000003814697265625f.xx;
            float macroWind = (valueNoise(param_67) * 0.7400000095367431640625f) + (valueNoise(param_68) * 0.2599999904632568359375f);
            float effDepth = max(0.0f, (amount * (1.0f - (0.319999992847442626953125f * covered))) + (((macroWind - 0.5f) * 0.0500000007450580596923828125f) * smoothstep(0.0f, 0.1599999964237213134765625f, amount)));
            float lying = clamp(lerp(0.449999988079071044921875f * smoothstep(0.01200000010430812835693359375f, 0.2800000011920928955078125f, effDepth), 1.0f, smoothstep(0.20000000298023223876953125f, 0.680000007152557373046875f, effDepth)), 0.0f, 1.0f);
            float _6171;
            if (mapped)
            {
                float2 param_69 = pixel;
                _6171 = groundAt(param_69);
            }
            else
            {
                _6171 = -100000.0f;
            }
            float baseAlt = _6171;
            float _6183;
            if (baseAlt > (-10000.0f))
            {
                float2 param_70 = centre.xy;
                float param_71 = baseAlt / 27.7128124237060546875f;
                bool param_72 = true;
                float2 param_73 = ambient_frame.xy;
                _6183 = lotPoint(param_70, param_71, param_72, param_73).z;
            }
            else
            {
                _6183 = ambient_contact.w;
            }
            float groundFallback = _6183;
            float _6205;
            if (mapped)
            {
                float2 param_74 = here.xy;
                float param_75 = groundFallback;
                _6205 = terrainBaseAt(param_74, param_75);
            }
            else
            {
                _6205 = groundFallback;
            }
            float roofBase = _6205;
            if (mapped && (baseAlt > (-10000.0f)))
            {
                clampedBaseG = roofBase;
                hasClampedBaseG = true;
            }
            float _6226;
            if (mapped)
            {
                _6226 = here.z - roofBase;
            }
            else
            {
                _6226 = 0.0f;
            }
            float relZ = _6226;
            bool _6241 = ((!ground) && mapped) && (!onRoof);
            bool _6247;
            if (_6241)
            {
                _6247 = abs(relZ) < 0.2199999988079071044921875f;
            }
            else
            {
                _6247 = _6241;
            }
            float _6251;
            if (_6247 && (facing > 0.819999992847442626953125f))
            {
                _6251 = (smoothstep(0.14000000059604644775390625f, 0.2599999904632568359375f, workSrc.z) * smoothstep(1.5499999523162841796875f, 2.150000095367431640625f, workSrc.z / max(workSrc.x, 0.014999999664723873138427734375f))) * smoothstep(1.25f, 1.75f, workSrc.y / max(workSrc.x, 0.014999999664723873138427734375f));
            }
            else
            {
                _6251 = 0.0f;
            }
            poolWater = _6251;
            float settle = 1.0f;
            float organic = 0.0f;
            float clippedTop = 0.0f;
            float pillowField = 0.0f;
            float _6285;
            if (onRoof)
            {
                _6285 = 0.0f;
            }
            else
            {
                float3 param_76 = workSrc;
                _6285 = foliageOf(param_76);
            }
            float selfFol = _6285;
            float isFoliage = selfFol;
            float2 capLot = lot;
            float capCrust = hereCrust;
            float capLying = lying;
            float rimGuard = 1.0f;
            float ledgeShade = 0.0f;
            float snowGrow = clamp(amount / 1.14999997615814208984375f, 0.0f, 1.0f);
            if (!ground)
            {
                if (onRoof)
                {
                    float roofSlope = clamp((built.z * 2.0f) - 1.0f, 0.0f, 1.0f);
                    bool shingleEdge = roofSlope < 0.0500000007450580596923828125f;
                    float _6324;
                    if (shingleEdge)
                    {
                        _6324 = 0.87999999523162841796875f * smoothstep(0.119999997317790985107421875f, 0.699999988079071044921875f, amount);
                    }
                    else
                    {
                        _6324 = 1.0f;
                    }
                    settle = _6324;
                    float3 roofNormal = normalize((built.xyz * 2.0f) - 1.0f.xxx);
                    float roofSun = max(0.0f, dot(roofNormal, normalize(ambient_sunLot.xyz)));
                    float _6348;
                    if (shingleEdge)
                    {
                        _6348 = 0.4600000083446502685546875f;
                    }
                    else
                    {
                        _6348 = (0.4000000059604644775390625f * (1.0f - roofSun)) * (1.0f - (0.5f * roofSlope));
                    }
                    ledgeShade = _6348;
                    float pitchHold = smoothstep(0.23999999463558197021484375f, 0.7799999713897705078125f, roofSlope);
                    float eaveBase = max(1.0f, floor((relZ + 0.44249999523162841796875f) / 2.9500000476837158203125f)) * 2.9500000476837158203125f;
                    float upSlope = clamp((relZ - eaveBase) / 2.5074999332427978515625f, 0.0f, 1.0f);
                    float2 param_77 = float2(dot(lot, float2(0.92847669124603271484375f, 0.37139070034027099609375f)) * 0.0900000035762786865234375f, dot(lot, float2(-0.37139070034027099609375f, 0.92847669124603271484375f)) * 0.23999999463558197021484375f) + float2(6.30000019073486328125f, 2.900000095367431640625f);
                    float roofRibbon = valueNoise(param_77);
                    float tileRidge = smoothstep(0.0500000007450580596923828125f, 0.2199999988079071044921875f, workLum);
                    float eaveLead = (((0.1500000059604644775390625f * (1.0f - upSlope)) + ((roofRibbon - 0.5f) * 0.14000000059604644775390625f)) * smoothstep(0.0f, 0.100000001490116119384765625f, amount)) * (1.0f - (0.64999997615814208984375f * smoothstep(0.5f, 0.949999988079071044921875f, amount)));
                    float roofAmt = max(0.0f, (amount * (0.86000001430511474609375f + (0.2199999988079071044921875f * pitchHold))) + eaveLead);
                    float roofDust = smoothstep(0.0199999995529651641845703125f, 0.300000011920928955078125f, roofAmt) * (1.0f - ((0.4199999868869781494140625f * tileRidge) * (1.0f - smoothstep(0.2199999988079071044921875f, 0.60000002384185791015625f, roofAmt))));
                    float roofBlanket = smoothstep(0.2199999988079071044921875f, 0.680000007152557373046875f, roofAmt - (0.100000001490116119384765625f * tileRidge));
                    capLying = clamp(lerp(0.4199999868869781494140625f * roofDust, 1.0f, roofBlanket), 0.0f, 1.0f);
                }
                else
                {
                    if ((kind == 2) || (amount <= 0.001000000047497451305389404296875f))
                    {
                        isFoliage = 0.0f;
                        settle = 0.0f;
                    }
                    else
                    {
                        bool _6456 = (selfFol < 0.1500000059604644775390625f) && (workLum > 0.07999999821186065673828125f);
                        bool _6462;
                        if (_6456)
                        {
                            _6462 = workSrc.z > 0.07999999821186065673828125f;
                        }
                        else
                        {
                            _6462 = _6456;
                        }
                        bool _6471;
                        if (_6462)
                        {
                            _6471 = workSrc.z > (0.680000007152557373046875f * workSrc.y);
                        }
                        else
                        {
                            _6471 = _6462;
                        }
                        bool blossomCand = _6471;
                        bool _6477 = (selfFol < 0.1500000059604644775390625f) && (workLum < 0.02500000037252902984619140625f);
                        bool _6490;
                        if (_6477)
                        {
                            _6490 = workSrc.y > (1.2000000476837158203125f * max(workSrc.x, workSrc.z));
                        }
                        else
                        {
                            _6490 = _6477;
                        }
                        bool darkCreviceCand = _6490;
                        if (((smoothVertWall && (selfFol <= 0.07999999821186065673828125f)) && (!blossomCand)) && (!darkCreviceCand))
                        {
                            isFoliage = 0.0f;
                            settle = 0.0f;
                        }
                        else
                        {
                            float3 p_1 = centre.xyz;
                            float sc = max(ambient_view.z, 0.25f);
                            float wSum = 0.3499999940395355224609375f;
                            float folW = 0.3499999940395355224609375f * smoothstep(0.0500000007450580596923828125f, 0.25f, selfFol);
                            float mxSum = 0.0f;
                            float mySum = 0.0f;
                            float mzSum = 0.3499999940395355224609375f * p_1.z;
                            float greenNbr = selfFol;
                            float greenW = 1.0f;
                            float rawFolNbr = selfFol;
                            float rawFolW = 1.0f;
                            float tightGreen = 0.0f;
                            float tightW = 0.0f;
                            float dw;
                            float _6720;
                            float4 tapData[14];
                            for (int i = 0; i < 14; i++)
                            {
                                float2 qPx = floor(clamp(pixel + (_6567[i].xy * sc), 0.0f.xx, maxIdx)) + 0.5f.xx;
                                float2 param_78 = qPx;
                                float4 q = positionAt(param_78);
                                if (q.w < 0.25f)
                                {
                                    float2 dxy = q.xy - p_1.xy;
                                    float dist = length(dxy);
                                    float3 param_79 = source.Load(int3(int2(qPx), 0)).xyz;
                                    float3 qCol = unlitOutdoor(param_79);
                                    float3 param_80 = qCol;
                                    float qFol = foliageOf(param_80);
                                    float qBlos = smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, qCol.z) * smoothstep(0.680000007152557373046875f, 0.920000016689300537109375f, qCol.z / max(qCol.y, 0.0199999995529651641845703125f));
                                    float qPlant = max(qFol, 0.60000002384185791015625f * qBlos);
                                    float fw = _6567[i].z * (1.0f - smoothstep(12.0f, 22.0f, abs(q.z - p_1.z)));
                                    rawFolNbr += (qFol * fw);
                                    rawFolW += fw;
                                    if (i < 4)
                                    {
                                        float tw = _6567[i].z * (1.0f - smoothstep(10.0f, 18.0f, abs(q.z - p_1.z)));
                                        tightGreen += (qFol * tw);
                                        tightW += tw;
                                    }
                                    if (selfFol >= 0.1500000059604644775390625f)
                                    {
                                        dw = (1.0f - smoothstep(20.0f, 42.0f, abs(q.z - p_1.z))) * smoothstep(0.0599999986588954925537109375f, 0.300000011920928955078125f, qPlant);
                                    }
                                    else
                                    {
                                        if (blossomCand || darkCreviceCand)
                                        {
                                            dw = (1.0f - smoothstep(14.0f, 28.0f, abs(q.z - p_1.z))) * smoothstep(0.0599999986588954925537109375f, 0.300000011920928955078125f, qPlant);
                                        }
                                        else
                                        {
                                            if (qFol > 0.3499999940395355224609375f)
                                            {
                                                _6720 = 0.0f;
                                            }
                                            else
                                            {
                                                _6720 = 1.0f - smoothstep((1.7999999523162841796875f * dist) + 3.0f, (2.2000000476837158203125f * dist) + 6.0f, abs(q.z - p_1.z));
                                            }
                                            dw = _6720;
                                            if (dw > 9.9999997473787516355514526367188e-05f)
                                            {
                                                float2 mPx_4 = floor(clamp((pixel + qPx) * 0.5f, 0.0f.xx, maxIdx)) + 0.5f.xx;
                                                float2 param_81 = mPx_4;
                                                float4 qm_4 = positionAt(param_81);
                                                bool _6760 = qm_4.w >= 0.25f;
                                                bool _6780;
                                                if (!_6760)
                                                {
                                                    _6780 = abs(qm_4.z - (0.5f * (p_1.z + q.z))) >= ((1.7999999523162841796875f * (0.5f * dist)) + 5.0f);
                                                }
                                                else
                                                {
                                                    _6780 = _6760;
                                                }
                                                bool _6795;
                                                if (!_6780)
                                                {
                                                    float3 param_82 = source.Load(int3(int2(mPx_4), 0)).xyz;
                                                    float3 param_83 = unlitOutdoor(param_82);
                                                    _6795 = foliageOf(param_83) > 0.3499999940395355224609375f;
                                                }
                                                else
                                                {
                                                    _6795 = _6780;
                                                }
                                                if (_6795)
                                                {
                                                    dw = 0.0f;
                                                }
                                            }
                                        }
                                    }
                                    float wt = _6567[i].z * dw;
                                    if (wt > 9.9999997473787516355514526367188e-05f)
                                    {
                                        wSum += wt;
                                        folW += (wt * smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, qPlant));
                                        mxSum += (wt * dxy.x);
                                        mySum += (wt * dxy.y);
                                        mzSum += (wt * q.z);
                                        greenNbr += (qFol * wt);
                                        greenW += wt;
                                        tapData[i] = float4(dxy.x, dxy.y, q.z, wt);
                                    }
                                    else
                                    {
                                        tapData[i] = 0.0f.xxxx;
                                    }
                                }
                                else
                                {
                                    tapData[i] = 0.0f.xxxx;
                                }
                            }
                            float mx = mxSum / wSum;
                            float my = mySum / wSum;
                            float zSmooth = mzSum / wSum;
                            float sxx = (0.3499999940395355224609375f * mx) * mx;
                            float syy = (0.3499999940395355224609375f * my) * my;
                            float sxy = (0.3499999940395355224609375f * mx) * my;
                            float sxz = ((-0.3499999940395355224609375f) * mx) * (p_1.z - zSmooth);
                            float syz = ((-0.3499999940395355224609375f) * my) * (p_1.z - zSmooth);
                            for (int i_1 = 0; i_1 < 14; i_1++)
                            {
                                float wt_1 = tapData[i_1].w;
                                if (wt_1 > 0.0f)
                                {
                                    float dx_1 = tapData[i_1].x - mx;
                                    float dy_1 = tapData[i_1].y - my;
                                    float dz = tapData[i_1].z - zSmooth;
                                    sxx += ((wt_1 * dx_1) * dx_1);
                                    syy += ((wt_1 * dy_1) * dy_1);
                                    sxy += ((wt_1 * dx_1) * dy_1);
                                    sxz += ((wt_1 * dx_1) * dz);
                                    syz += ((wt_1 * dy_1) * dz);
                                }
                            }
                            float det = (sxx * syy) - (sxy * sxy);
                            float gx_m = 0.0f;
                            float gy_m = 0.0f;
                            float facMacro = 0.0f;
                            float planeErr = 0.0f;
                            if (det > 32.0f)
                            {
                                gx_m = ((syy * sxz) - (sxy * syz)) / det;
                                gy_m = ((sxx * syz) - (sxy * sxz)) / det;
                                float3 nm = normalize(float3(-gx_m, -gy_m, 1.0f));
                                facMacro = clamp(dot(nm, float3(0.0f, -0.866025388240814208984375f, 0.5f)), 0.0f, 1.0f);
                                float errSum = 0.0f;
                                float errW = 0.0f;
                                for (int i_2 = 0; i_2 < 14; i_2++)
                                {
                                    float wt_2 = tapData[i_2].w;
                                    if (wt_2 > 0.0f)
                                    {
                                        float pred = (zSmooth + (gx_m * (tapData[i_2].x - mx))) + (gy_m * (tapData[i_2].y - my));
                                        errSum += (wt_2 * abs(tapData[i_2].z - pred));
                                        errW += wt_2;
                                    }
                                }
                                float _7077;
                                if (errW > 9.9999997473787516355514526367188e-05f)
                                {
                                    _7077 = errSum / errW;
                                }
                                else
                                {
                                    _7077 = 0.0f;
                                }
                                planeErr = _7077;
                            }
                            float greenLocal = greenNbr / max(greenW, 9.9999997473787516355514526367188e-05f);
                            float _7093;
                            if (tightW > 9.9999997473787516355514526367188e-05f)
                            {
                                _7093 = tightGreen / tightW;
                            }
                            else
                            {
                                _7093 = 0.0f;
                            }
                            float tg = _7093;
                            float selfFoliage = smoothstep(0.07999999821186065673828125f, 0.2800000011920928955078125f, selfFol);
                            float blossom = ((smoothstep(0.07999999821186065673828125f, 0.180000007152557373046875f, workLum) * smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, workSrc.z)) * smoothstep(0.680000007152557373046875f, 0.920000016689300537109375f, workSrc.z / max(workSrc.y, 0.0199999995529651641845703125f))) * smoothstep(0.5f, 0.800000011920928955078125f, tg);
                            float _7124;
                            if (darkCreviceCand)
                            {
                                _7124 = smoothstep(0.579999983310699462890625f, 0.819999992847442626953125f, tg) * smoothstep(2.599999904632568359375f, 3.599999904632568359375f, tightW);
                            }
                            else
                            {
                                _7124 = 0.0f;
                            }
                            float darkCrevice = _7124;
                            isFoliage = max(selfFoliage, max(blossom, darkCrevice));
                            organic = (isFoliage * smoothstep(0.23999999463558197021484375f, 0.4799999892711639404296875f, greenLocal)) * smoothstep(0.949999988079071044921875f, 1.85000002384185791015625f, planeErr);
                            float _7151;
                            if (det > 32.0f)
                            {
                                _7151 = smoothstep(1.2999999523162841796875f, 0.449999988079071044921875f, planeErr);
                            }
                            else
                            {
                                _7151 = 0.0f;
                            }
                            float planarFactor = _7151;
                            float solidSupport = smoothstep(2.2000000476837158203125f, 4.599999904632568359375f, wSum) * smoothstep(28.0f, 96.0f, det);
                            float nearFolFrac = rawFolNbr / max(rawFolW, 9.9999997473787516355514526367188e-05f);
                            float notBushRim = lerp(1.0f, 1.0f - (smoothstep(0.14000000059604644775390625f, 0.36000001430511474609375f, nearFolFrac) * (1.0f - isFoliage)), smoothstep(0.0500000007450580596923828125f, 0.180000007152557373046875f, relZ));
                            rimGuard = lerp(1.0f, notBushRim, smoothstep(0.949999988079071044921875f, 1.85000002384185791015625f, planeErr));
                            float solidFacing = max(lerp(facing, facMacro, 0.64999997615814208984375f * planarFactor), facMacro * planarFactor);
                            bool _7197 = organic > 9.9999997473787516355514526367188e-05f;
                            bool _7212;
                            if (!_7197)
                            {
                                _7212 = ((solidFacing > (0.540000021457672119140625f - (0.119999997317790985107421875f * snowGrow))) && (solidSupport > 9.9999997473787516355514526367188e-05f)) && (notBushRim > 9.9999997473787516355514526367188e-05f);
                            }
                            else
                            {
                                _7212 = _7197;
                            }
                            bool needUpTaps = _7212;
                            float topClear = 0.0f;
                            float overhang = 0.0f;
                            if (needUpTaps)
                            {
                                for (int i_3 = 0; i_3 < 9; i_3++)
                                {
                                    float2 qPx_1 = floor(clamp(pixel + (_7244[i_3].xy * sc), 0.0f.xx, maxIdx)) + 0.5f.xx;
                                    float2 param_84 = qPx_1;
                                    float4 q_1 = positionAt(param_84);
                                    float distY = max(p_1.y - q_1.y, 1.0f);
                                    float openW = max(step(0.25f, q_1.w), smoothstep(18.0f, 36.0f, zSmooth - q_1.z));
                                    float slopeOpen = smoothstep(-0.2199999988079071044921875f, 0.519999980926513671875f, (zSmooth - q_1.z) / distY);
                                    float overT = (1.0f - openW) * smoothstep(0.1599999964237213134765625f, 0.85000002384185791015625f, (q_1.z - zSmooth) / distY);
                                    float wt_3 = _7244[i_3].z;
                                    topClear += ((openW + ((1.0f - openW) * slopeOpen)) * wt_3);
                                    overhang += (overT * wt_3);
                                }
                            }
                            float settleSolid = ((smoothstep(0.540000021457672119140625f - (0.119999997317790985107421875f * snowGrow), 0.839999973773956298828125f - (0.14000000059604644775390625f * snowGrow), solidFacing) * solidSupport) * notBushRim) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.550000011920928955078125f, overhang));
                            float settleFoliage = 0.0f;
                            if (organic > 9.9999997473787516355514526367188e-05f)
                            {
                                float2 param_85 = centre.xy;
                                float param_86 = zSmooth / 27.7128124237060546875f;
                                bool param_87 = false;
                                float2 param_88 = ambient_frame.xy;
                                float3 hereSm = lotPoint(param_85, param_86, param_87, param_88);
                                float2 param_89 = hereSm.xy;
                                float2 lotSm = lotSource(param_89);
                                float edgeSupport = smoothstep(1.60000002384185791015625f, 5.19999980926513671875f, folW);
                                float leafSoft = smoothstep(0.014999999664723873138427734375f, 0.12999999523162841796875f, workLum);
                                float2 param_90 = (lotSm * 1.39999997615814208984375f) + float2(hereSm.z * 1.10000002384185791015625f, (-hereSm.z) * 0.89999997615814208984375f);
                                float pillowNoise = valueNoise(param_90);
                                float dome = (facMacro * 0.4600000083446502685546875f) + (topClear * 0.540000021457672119140625f);
                                pillowField = ((dome * (1.0f - smoothstep(0.20000000298023223876953125f, 0.579999983310699462890625f, overhang))) + ((pillowNoise - 0.5f) * 0.07999999821186065673828125f)) + ((leafSoft - 0.449999988079071044921875f) * 0.0500000007450580596923828125f);
                                float folAmt = max(0.0f, amount * (1.0f - (0.300000011920928955078125f * covered)));
                                float folGrow = clamp(folAmt / 1.14999997615814208984375f, 0.0f, 1.0f);
                                settleFoliage = smoothstep(0.540000021457672119140625f - (0.23999999463558197021484375f * folGrow), 0.86000001430511474609375f - (0.2199999988079071044921875f * folGrow), pillowField) * edgeSupport;
                                if (organic > 0.00999999977648258209228515625f)
                                {
                                    capLot = lerp(lot, lotSm, organic.xx);
                                    float2 param_91 = capLot;
                                    capCrust = snowCrust(param_91);
                                    float folDust = smoothstep(0.014999999664723873138427734375f, 0.2800000011920928955078125f, folAmt);
                                    float folBlanket = smoothstep(0.20000000298023223876953125f, 0.680000007152557373046875f, folAmt);
                                    float folLying = clamp(lerp(0.4600000083446502685546875f * folDust, 1.0f, folBlanket), 0.0f, 1.0f);
                                    capLying = lerp(lying, folLying, organic);
                                }
                            }
                            clippedTop = ((smoothstep(0.5f, 0.7799999713897705078125f, nearFolFrac) * smoothstep(0.64999997615814208984375f, 0.910000026226043701171875f, facMacro)) * (1.0f - smoothstep(2.0f, 4.0f, planeErr))) * smoothstep(0.800000011920928955078125f, 2.2000000476837158203125f, wSum);
                            rimGuard *= (1.0f - (nearFolFrac * (1.0f - clippedTop)));
                            settle = max(lerp(settleSolid, settleFoliage, organic), clippedTop) * (1.0f - poolWater);
                            organic = lerp(organic, 0.0f, clippedTop);
                        }
                    }
                }
            }
            if ((((((!ground) && mapped) && (kind == 0)) && (amount > 0.001000000047497451305389404296875f)) && (relZ > 0.07999999821186065673828125f)) && (organic < 0.5f))
            {
                float2 param_92 = lot * 5.0f;
                float ledge = ((2.0f * min(amount, 1.0f)) + (2.599999904632568359375f * deep)) * (0.75f + (0.5f * valueNoise(param_92)));
                for (int i_4 = 1; i_4 <= 4; i_4++)
                {
                    float rise = ((0.25f * float(i_4)) * ledge) * max(ambient_view.z, 0.25f);
                    float2 param_93 = floor(clamp(pixel - float2(0.0f, rise), 0.0f.xx, ambient_extent.xy - 1.0f.xx)) + 0.5f.xx;
                    float4 q_2 = positionAt(param_93);
                    bool _7553 = q_2.w >= 0.25f;
                    bool _7563;
                    if (!_7553)
                    {
                        _7563 = (centre.z - q_2.z) > 14.0f;
                    }
                    else
                    {
                        _7563 = _7553;
                    }
                    if (_7563)
                    {
                        float ledgeSnow = (((1.0f - (0.100000001490116119384765625f * float(i_4 - 1))) * rimGuard) * (1.0f - (2.0f * organic))) * (1.0f - poolWater);
                        ledgeShade = (0.1599999964237213134765625f + (0.1599999964237213134765625f * float(i_4))) * smoothstep(0.0f, 0.5f, ledgeSnow - settle);
                        settle = max(settle, ledgeSnow);
                        break;
                    }
                }
            }
            float wallBlock = 0.0f;
            if ((((!ground) && mapped) && (!onRoof)) && (settle > 9.9999997473787516355514526367188e-05f))
            {
                int storiesN = indoorStories();
                float solidWallR = lerp(0.119999997317790985107421875f, 0.4799999892711639404296875f, smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, relZ));
                float wallR = (isFoliage > 0.25f) ? 0.10999999940395355224609375f : solidWallR;
                float2 param_94 = here.xy;
                float param_95 = here.z;
                float param_96 = wallR;
                wallBlock = nearIndoorWall(param_94, param_95, param_96);
                int maxCheckRow = min((storiesN - 1), max(1, int(floor(max(0.0f, relZ + 0.1500000059604644775390625f) / 2.9500000476837158203125f))));
                for (int r_1 = 0; (r_1 <= maxCheckRow) && (wallBlock < 0.25f); r_1++)
                {
                    float zr = (roofBase + (float(r_1) * 2.9500000476837158203125f)) + 0.100000001490116119384765625f;
                    float2 param_97 = here.xy;
                    float param_98 = zr;
                    float param_99 = wallR;
                    wallBlock = max(wallBlock, nearIndoorWall(param_97, param_98, param_99));
                    bool _7670 = isFoliage < 0.25f;
                    bool _7680;
                    if (_7670)
                    {
                        _7680 = relZ > ((float(r_1 + 1) * 2.9500000476837158203125f) - 0.1500000059604644775390625f);
                    }
                    else
                    {
                        _7680 = _7670;
                    }
                    if (_7680)
                    {
                        float2 wallXY = here.xy - (1.25f * max(0.0f, relZ - (float(r_1 + 1) * 2.9500000476837158203125f))).xx;
                        float3 param_100 = float3(wallXY, zr);
                        float2 param_101 = wallXY;
                        float param_102 = zr;
                        float param_103 = 0.519999980926513671875f;
                        wallBlock = max(wallBlock, max(indoors(param_100), nearIndoorWall(param_101, param_102, param_103)));
                    }
                }
            }
            settle *= (1.0f - smoothstep(0.0199999995529651641845703125f, 0.25f, wallBlock));
            float _7721;
            if (onRoof)
            {
                _7721 = lerp(0.87999999523162841796875f, 0.939999997615814208984375f, smoothstep(0.5f, 1.0499999523162841796875f, amount));
            }
            else
            {
                _7721 = lerp(0.87999999523162841796875f, 0.939999997615814208984375f, organic) + (0.0900000035762786865234375f * clippedTop);
            }
            float capAlpha = _7721;
            float _7736;
            if (ground)
            {
                _7736 = capLying * winterOutdoor;
            }
            else
            {
                _7736 = clamp(((capLying * settle) * winterOutdoor) * capAlpha, 0.0f, 1.0f);
            }
            float cover = _7736;
            if (cover > 9.9999997473787516355514526367188e-05f)
            {
                float2 param_104 = (capLot * 0.2599999904632568359375f) + 9.0f.xx;
                float swell = valueNoise(param_104);
                float capShade = ((1.0f - capCrust) * lerp(0.0900000035762786865234375f, 0.039999999105930328369140625f, deep)) + ((1.0f - smoothstep(0.20000000298023223876953125f, 0.800000011920928955078125f, swell)) * 0.0900000035762786865234375f);
                float3 snow = lerp(float3(0.7599999904632568359375f, 0.829999983310699462890625f, 0.939999997615814208984375f), float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f), min(clamp(capShade, 0.0f, 0.300000011920928955078125f) + ledgeShade, 1.0f).xxx);
                float _7784;
                if (ground)
                {
                    _7784 = workLum;
                }
                else
                {
                    _7784 = lerp(max(workLum, 0.1599999964237213134765625f), 0.2199999988079071044921875f, clippedTop);
                }
                float objUnder = _7784;
                snow *= (1.0f + ((0.2800000011920928955078125f * (1.0f - (0.699999988079071044921875f * deep))) * (objUnder - 0.2199999988079071044921875f)));
                if (((!ground) && (!onRoof)) && (organic > 0.00999999977648258209228515625f))
                {
                    float pillowTop = smoothstep(0.4199999868869781494140625f, 0.819999992847442626953125f, pillowField);
                    float orgShade = clamp(((1.0f - pillowTop) * 0.4799999892711639404296875f) + ((1.0f - capCrust) * 0.0599999986588954925537109375f), 0.0f, 0.519999980926513671875f);
                    float3 snowOrg = lerp(float3(0.7599999904632568359375f, 0.829999983310699462890625f, 0.939999997615814208984375f), float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f), orgShade.xxx) * (0.959999978542327880859375f + (0.07999999821186065673828125f * smoothstep(0.014999999664723873138427734375f, 0.12999999523162841796875f, workLum)));
                    snow = lerp(snow, snowOrg, organic.xxx);
                }
                float daySun = max(0.0f, 1.0f - ambient_weather.w);
                float2 param_105 = capLot * 24.0f;
                float2 param_106 = (capLot * 41.0f) + 31.700000762939453125f.xx;
                float glint = smoothstep(0.680000007152557373046875f, 0.939999997615814208984375f, valueNoise(param_105) * valueNoise(param_106)) * daySun;
                snow += ((float3(0.0199999995529651641845703125f, 0.0240000002086162567138671875f, 0.034000001847743988037109375f) * glint) * winterOutdoor);
                float3 param_107 = dull;
                float3 param_108 = snow;
                float param_109 = cover;
                result = mixPerceptual(param_107, param_108, param_109);
            }
            else
            {
                result = dull;
            }
            if (poolWater > 0.00999999977648258209228515625f)
            {
                float coolT = smoothstep(0.0f, 0.4000000059604644775390625f, amount) * winterOutdoor;
                float3 param_110 = workSrc;
                float3 param_111 = float3(0.20000000298023223876953125f, 0.37999999523162841796875f, 0.540000021457672119140625f);
                float3 coldPool = lerp(workSrc, recolor(param_110, param_111), (0.3400000035762786865234375f * coolT).xxx);
                float2 param_112 = here.xy;
                int2 param_113 = sfSize;
                bool param_114 = false;
                float4 param_115;
                float4 param_116;
                sampleSnowFields(param_112, param_113, param_114, param_115, param_116);
                float4 sf0Pool = param_115;
                float4 sf1Pool = param_116;
                float rimBank = sf0Pool.y;
                float iceFreeze = smoothstep(0.319999992847442626953125f - (0.100000001490116119384765625f * rimBank), 1.0499999523162841796875f - (0.1500000059604644775390625f * rimBank), amount * (1.0f - (0.25f * covered))) * winterOutdoor;
                float3 iceCol = lerp(float3(0.4600000083446502685546875f, 0.550000011920928955078125f, 0.7200000286102294921875f), float3(0.7599999904632568359375f, 0.829999983310699462890625f, 0.939999997615814208984375f), (0.550000011920928955078125f + (0.25f * capCrust)).xxx) * clamp(0.7200000286102294921875f + (0.550000011920928955078125f * workLum), 0.680000007152557373046875f, 1.0499999523162841796875f);
                float3 icedPool = lerp(coldPool, iceCol, (iceFreeze * (0.4199999868869781494140625f + (0.2599999904632568359375f * rimBank))).xxx);
                result = lerp(result, icedPool, poolWater.xxx);
            }
            if ((!ground) && hasPartialSprite)
            {
                float3 B_win = spriteB;
                float _7962;
                if (mapped)
                {
                    _7962 = groundMap.Load(int3(ip, 0)).x;
                }
                else
                {
                    _7962 = 1.0f;
                }
                float behindDepth = _7962;
                bool _7973 = behindDepth < 1.0f;
                bool _7994;
                if (_7973)
                {
                    float3 param_117 = spriteB;
                    bool _7979 = greenOf(param_117) > 0.0500000007450580596923828125f;
                    bool _7993;
                    if (!_7979)
                    {
                        bool _7984 = vacLot > 0.5f;
                        bool _7992;
                        if (_7984)
                        {
                            _7992 = spriteB.z > spriteB.x;
                        }
                        else
                        {
                            _7992 = _7984;
                        }
                        _7993 = _7992;
                    }
                    else
                    {
                        _7993 = _7979;
                    }
                    _7994 = _7993;
                }
                else
                {
                    _7994 = _7973;
                }
                if (_7994)
                {
                    float gKey = ((0.62000000476837158203125f - behindDepth) / 0.0030000000260770320892333984375f) + ambient_view.w;
                    float2 param_118 = centre.xy;
                    float param_119 = gKey;
                    bool param_120 = true;
                    float2 param_121 = ambient_frame.xy;
                    float3 hereG = lotPoint(param_118, param_119, param_120, param_121);
                    float3 param_122 = hereG;
                    float3 param_123 = hereG;
                    float gWinOut = min(1.0f - indoors(param_122), surfaceSkyExposure(param_123));
                    if (gWinOut > 0.0f)
                    {
                        float2 param_124 = hereG.xy;
                        float2 gLot = lotSource(param_124);
                        float2 param_125 = hereG.xy;
                        float gOver = smoothstep(0.300000011920928955078125f, 0.89999997615814208984375f, topAt(param_125) - hereG.z);
                        float4 gSf0 = 0.0f.xxxx;
                        float4 gSf1 = 0.0f.xxxx;
                        if (sfSize.x > 4)
                        {
                            float2 param_126 = hereG.xy;
                            int2 param_127 = sfSize;
                            bool param_128 = false;
                            float4 param_129;
                            float4 param_130;
                            sampleSnowFields(param_126, param_127, param_128, param_129, param_130);
                            gSf0 = param_129;
                            gSf1 = param_130;
                        }
                        float3 param_131 = spriteB;
                        float3 param_132 = float3(gSf0.w, gSf1.xy);
                        float param_133 = 1.0f;
                        float param_134 = vacLot;
                        float param_135;
                        float param_136;
                        float param_137;
                        float param_138;
                        float param_139;
                        float param_140;
                        evalGroundTerms(param_131, param_132, param_133, param_134, param_135, param_136, param_137, param_138, param_139, param_140);
                        float gVacSnow = param_135;
                        float gEarth = param_136;
                        float gWear = param_137;
                        float gGrn = param_138;
                        float gLum = param_139;
                        float gWTile = param_140;
                        float2 param_141 = gLot;
                        float3 param_142 = spriteB;
                        float3 param_143 = hereG;
                        float2 param_144 = gLot;
                        float param_145 = gLum;
                        float param_146 = gGrn;
                        float param_147 = snowCrust(param_141);
                        float param_148 = gVacSnow;
                        float param_149 = gOver;
                        bool param_150 = true;
                        float param_151 = amount;
                        float param_152 = gWTile;
                        float3 gDull = winterDullColor(param_142, param_143, param_144, param_145, param_146, param_147, param_148, param_149, param_150, param_151, param_152);
                        float3 param_153 = spriteB;
                        float3 param_154 = gDull;
                        float param_155 = gLum;
                        float3 param_156 = hereG;
                        float param_157 = hereG.z;
                        float param_158 = 0.0f;
                        float param_159 = amount;
                        float param_160 = deep;
                        float param_161 = gEarth;
                        float param_162 = gWear;
                        float param_163 = gVacSnow;
                        bool param_164 = true;
                        int2 param_165 = sfSize;
                        float4 param_166 = gSf0;
                        float4 param_167 = gSf1;
                        float param_168 = 0.0f;
                        float param_169;
                        float param_170;
                        float param_171;
                        float3 _8155 = marchSnowDrift(param_153, param_154, param_155, param_156, param_157, param_158, param_159, param_160, param_161, param_162, param_163, param_164, param_165, param_166, param_167, param_168, param_169, param_170, param_171);
                        float gEdge = param_169;
                        float gHitT = param_170;
                        float gHitS = param_171;
                        float3 gMarch = _8155;
                        B_win = lerp(spriteB, gMarch, gWinOut.xxx);
                    }
                }
                result = (result * sp.w) + (B_win * (1.0f - sp.w));
            }
            if (!ground)
            {
                if (!hasClampedBaseG)
                {
                    float2 param_172 = here.xy;
                    float param_173 = ambient_contact.w;
                    float2 param_174 = here.xy;
                    float param_175 = terrainBaseClamped(param_172, param_173);
                    clampedBaseG = terrainBaseAt(param_174, param_175);
                    hasClampedBaseG = true;
                }
                float _8196;
                if (mapped)
                {
                    _8196 = max(0.0f, here.z - clampedBaseG);
                }
                else
                {
                    _8196 = 1.0f;
                }
                float h0Cap = _8196;
                float roofW = onRoof ? cover : 0.0f;
                lift = float4(isFoliage, h0Cap, -max(cover, 0.001000000047497451305389404296875f), roofW);
            }
        }
        else
        {
            result = dull;
        }
        if (((mapped && (!sim)) && (!onRoof)) && (poolWater < 0.5f))
        {
            float base = here.z;
            if (!ground)
            {
                if (!hasClampedBaseG)
                {
                    float2 param_176 = pixel;
                    float terrain = groundAt(param_176);
                    float _8249;
                    if (terrain > (-10000.0f))
                    {
                        float2 param_177 = centre.xy;
                        float param_178 = terrain / 27.7128124237060546875f;
                        bool param_179 = true;
                        float2 param_180 = ambient_frame.xy;
                        _8249 = lotPoint(param_177, param_178, param_179, param_180).z;
                    }
                    else
                    {
                        float2 param_181 = here.xy;
                        float param_182 = ambient_contact.w;
                        _8249 = terrainBaseClamped(param_181, param_182);
                    }
                    float fallbackBase = _8249;
                    float2 param_183 = here.xy;
                    float param_184 = fallbackBase;
                    clampedBaseG = terrainBaseAt(param_183, param_184);
                    hasClampedBaseG = true;
                }
                base = clampedBaseG;
            }
            float _8283;
            if (ground)
            {
                _8283 = 0.0f;
            }
            else
            {
                _8283 = max(0.0f, here.z - base);
            }
            float h0 = _8283;
            float _8299;
            if ((!ground) && (!hasPartialSprite))
            {
                _8299 = max(0.0f, -lift.z);
            }
            else
            {
                _8299 = 0.0f;
            }
            float cap = _8299;
            float3 param_185 = workSrc;
            float3 param_186 = result;
            float param_187 = workLum;
            float3 param_188 = here;
            float param_189 = base;
            float param_190 = h0;
            float param_191 = amount;
            float param_192 = deep;
            float param_193 = earthMask;
            float param_194 = terrainWear;
            float param_195 = isVacSnowLot;
            bool param_196 = ground;
            int2 param_197 = sfSize;
            float4 param_198 = sf0Here;
            float4 param_199 = sf1Here;
            float param_200 = cap;
            float param_201;
            float param_202;
            float param_203;
            float3 _8347 = marchSnowDrift(param_185, param_186, param_187, param_188, param_189, param_190, param_191, param_192, param_193, param_194, param_195, param_196, param_197, param_198, param_199, param_200, param_201, param_202, param_203);
            float mEdge = param_201;
            float mHitT = param_202;
            float mHitS = param_203;
            result = _8347;
            if ((mEdge > 0.85000002384185791015625f) && (mHitS > 0.0320000015199184417724609375f))
            {
                lift = float4(mHitT, (base + mHitS) - here.z, 1.0f, 0.0f);
            }
            else
            {
                if (ground && hasPartialSprite)
                {
                    lift = float4(1.0f, 0.0f, 0.0f, 0.0f);
                }
            }
        }
        else
        {
            if ((((!mapped) && ground) && hasPartialSprite) && (!sim))
            {
                lift = float4(1.0f, 0.0f, 0.0f, 0.0f);
            }
        }
    }
    else
    {
        float3 _8389 = abs(result - src);
        if (all(bool3(_8389.x < 9.9999997473787516355514526367188e-05f.xxx.x, _8389.y < 9.9999997473787516355514526367188e-05f.xxx.y, _8389.z < 9.9999997473787516355514526367188e-05f.xxx.z)))
        {
            color = orig;
            return;
        }
    }
    if ((ambient_params.y < 0.00999999977648258209228515625f) && (skyExposed > 0.001000000047497451305389404296875f))
    {
        float overcastDim = (1.0f - (0.2199999988079071044921875f * clamp(ambient_clouds.x, 0.0f, 1.0f))) - (0.100000001490116119384765625f * clamp(ambient_weather.x, 0.0f, 1.0f));
        result *= lerp(1.0f, overcastDim, skyExposed);
    }
    float3 _8424 = abs(result - src);
    if (all(bool3(_8424.x < 9.9999997473787516355514526367188e-05f.xxx.x, _8424.y < 9.9999997473787516355514526367188e-05f.xxx.y, _8424.z < 9.9999997473787516355514526367188e-05f.xxx.z)))
    {
        color = orig;
        return;
    }
    float3 param_204 = result;
    color = float4(litOutdoor(param_204), 1.0f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.lift = lift;
    stage_output.color = color;
    return stage_output;
}
