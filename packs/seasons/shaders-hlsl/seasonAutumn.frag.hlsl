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

static const GroundCover _1761 = { 0.0f, 0.0f, 0.0f };
static const float2 _2924[8] = { float2(1.0f, 0.0f), 0.707106769084930419921875f.xx, float2(0.0f, 1.0f), float2(-0.707106769084930419921875f, 0.707106769084930419921875f), float2(-1.0f, 0.0f), (-0.707106769084930419921875f).xx, float2(0.0f, -1.0f), float2(0.707106769084930419921875f, -0.707106769084930419921875f) };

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
Texture2D<float4> surMask : register(t10, space2);
SamplerState _surMask_sampler : register(s10, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> trailMap : register(t5, space2);
SamplerState _trailMap_sampler : register(s5, space2);
Texture2D<float4> outFloraMap : register(t9, space2);
SamplerState _outFloraMap_sampler : register(s9, space2);
Texture2D<float4> source : register(t4, space2);
SamplerState _source_sampler : register(s4, space2);
Texture2D<float4> simMap : register(t7, space2);
SamplerState _simMap_sampler : register(s7, space2);
Texture2D<float4> spriteMap : register(t8, space2);
SamplerState _spriteMap_sampler : register(s8, space2);
Texture2D<float4> builtSurfaceMap : register(t11, space2);
SamplerState _builtSurfaceMap_sampler : register(s11, space2);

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
    float _222;
    if (terrain)
    {
        _222 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _222 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _222;
    float _246;
    if (terrain)
    {
        _246 = key;
    }
    else
    {
        _246 = key - (0.800000011920928955078125f * h);
    }
    float s = _246;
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
    int _330;
    if ((orient & 1) == 0)
    {
        _330 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _330 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _330;
    int margin = int(ambient_frame.w + 0.5f);
    int _353;
    if (hTiles > 0)
    {
        _353 = hTiles + (2 * margin);
    }
    else
    {
        _353 = size.x;
    }
    return _353;
}

int indoorStories(int2 size, int bandH)
{
    int _370;
    if (size.x <= 1)
    {
        _370 = 2;
    }
    else
    {
        _370 = max(1, (size.y / (2 * bandH)));
    }
    return _370;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _390 = width <= 1;
    bool _397;
    if (!_390)
    {
        _397 = at.x < 0;
    }
    else
    {
        _397 = _390;
    }
    bool _404;
    if (!_397)
    {
        _404 = at.y < 0;
    }
    else
    {
        _404 = _397;
    }
    bool _412;
    if (!_404)
    {
        _412 = at.x >= width;
    }
    else
    {
        _412 = _404;
    }
    bool _420;
    if (!_412)
    {
        _420 = at.y >= bandH;
    }
    else
    {
        _420 = _412;
    }
    if (_420)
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
    uint _484_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _484_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _536;
    float _549;
    float2 _684;
    float2 _692;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _536 = f.x;
        }
        else
        {
            _536 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _549 = f.y;
        }
        else
        {
            _549 = 1.0f - f.y;
        }
        float weight = _536 * _549;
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
        bool _584 = i == 0;
        bool _591;
        if (_584)
        {
            int4 param_7 = data;
            _591 = structureDistance(param_7) >= 2;
        }
        else
        {
            _591 = _584;
        }
        if (_591)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _599 = baseCode == 0;
        bool _607;
        if (!_599)
        {
            _607 = (data.w & 2) == 0;
        }
        else
        {
            _607 = _599;
        }
        if (_607)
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
            _684 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _692 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _703 = (part == 3).xx;
                _692 = float2(_703.x ? (-1.0f).xx.x : 1.0f.xx.x, _703.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _684 = _692;
        }
        float2 toward = _684;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

SurfaceExposure exposureAt(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _841;
    if (orientation == 1)
    {
        _841 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _855;
        if (orientation == 2)
        {
            _855 = size - _point.xy;
        }
        else
        {
            float2 _865;
            if (orientation == 3)
            {
                _865 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _865 = _point.xy;
            }
            _855 = _865;
        }
        _841 = _855;
    }
    float2 source_1 = _841;
    bool _885 = any(bool2(source_1.x < 0.0f.xx.x, source_1.y < 0.0f.xx.y));
    bool _893;
    if (!_885)
    {
        _893 = any(bool2(source_1.x >= size.x, source_1.y >= size.y));
    }
    else
    {
        _893 = _885;
    }
    if (_893)
    {
        SurfaceExposure _898 = { 1.0f, _point.z };
        return _898;
    }
    uint _904_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _904_dummy_parameter));
    bool _911 = mapSize.y >= (mapSize.x * 2);
    bool _917;
    if (_911)
    {
        _917 = mapSize.x > 1;
    }
    else
    {
        _917 = _911;
    }
    bool hasBand1 = _917;
    int2 _920;
    if (hasBand1)
    {
        _920 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _920 = mapSize;
    }
    int2 baseSize = _920;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source_1 * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        SurfaceExposure _951 = { 1.0f, _point.z };
        return _951;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        SurfaceExposure _969 = { 1.0f, _point.z };
        return _969;
    }
    float base = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    int story = int(floor(((_point.z - base) + 0.100000001490116119384765625f) / 2.9500000476837158203125f));
    bool _994 = story < 0;
    bool _1003;
    if (!_994)
    {
        _1003 = story > (hasBand1 ? 15 : 4);
    }
    else
    {
        _1003 = _994;
    }
    if (_1003)
    {
        SurfaceExposure _1007 = { 1.0f, base };
        return _1007;
    }
    int covered = data.x;
    if (story > 4)
    {
        int4 upper = int4((overheadMap.Load(int3(int2(at.x, at.y + baseSize.y), 0)) * 255.0f) + 0.5f.xxxx);
        covered = upper.x | (upper.y << 8);
    }
    SurfaceExposure _1045 = { ((covered & (1 << story)) != 0) ? 0.0f : 1.0f, base };
    return _1045;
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
    uint _1562_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1562_dummy_parameter));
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
    float2 _1670;
    if (part == 1)
    {
        _1670 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1676;
        if (part == 2)
        {
            _1676 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1682 = (part == 3).xx;
            _1676 = float2(_1682.x ? (-1.0f).xx.x : 1.0f.xx.x, _1682.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1670 = _1676;
    }
    float2 toward = _1670;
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
    float2 _788;
    if (orientation == 1)
    {
        _788 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _802;
        if (orientation == 2)
        {
            _802 = size - camera;
        }
        else
        {
            float2 _811;
            if (orientation == 3)
            {
                _811 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _811 = camera;
            }
            _802 = _811;
        }
        _788 = _802;
    }
    return _788;
}

float pondWaterOf(float3 c)
{
    return (smoothstep(1.17999994754791259765625f, 1.64999997615814208984375f, c.z / max(c.x, 0.0007999999797903001308441162109375f)) * smoothstep(0.920000016689300537109375f, 1.2200000286102294921875f, c.z / max(c.y, 0.0007999999797903001308441162109375f))) * smoothstep(0.0030000000260770320892333984375f, 0.00999999977648258209228515625f, c.z);
}

float cornerWeight(float2 f, int i)
{
    float _1733;
    if ((i & 1) == 1)
    {
        _1733 = f.x;
    }
    else
    {
        _1733 = 1.0f - f.x;
    }
    float _1746;
    if ((i >> 1) == 1)
    {
        _1746 = f.y;
    }
    else
    {
        _1746 = 1.0f - f.y;
    }
    return _1733 * _1746;
}

GroundCover surroundingsCover(float2 sourcePoint, bool autumn)
{
    GroundCover result = _1761;
    uint _1766_dummy_parameter;
    int2 size = int2(spvTextureSize(surMask, uint(0), _1766_dummy_parameter));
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
            bool2 _1845 = autumn.xx;
            float2 param = float2(_1845.x ? hard.x : f.x, _1845.y ? hard.y : f.y);
            int param_1 = i;
            result.paved += cornerWeight(param, param_1);
        }
        if ((bits & 128) != 0)
        {
            float2 param_2 = hard;
            int param_3 = i;
            result.cement += cornerWeight(param_2, param_3);
        }
        bool _1871 = !autumn;
        bool _1878;
        if (_1871)
        {
            _1878 = (bits & 32) != 0;
        }
        else
        {
            _1878 = _1871;
        }
        if (_1878)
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
    uint _448_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _448_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _454 = row < 0;
    bool _465;
    if (!_454)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _465 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _465 = _454;
    }
    if (_465)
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
    bool _1911 = any(bool2(sourcePoint.x < 1.0f.xx.x, sourcePoint.y < 1.0f.xx.y));
    bool _1923;
    if (!_1911)
    {
        float2 _1920 = ambient_drift.zw - 1.0f.xx;
        _1923 = any(bool2(sourcePoint.x > _1920.x, sourcePoint.y > _1920.y));
    }
    else
    {
        _1923 = _1911;
    }
    bool scenery = _1923;
    bool _1933;
    if (scenery)
    {
        uint _1930_dummy_parameter;
        _1933 = int2(spvTextureSize(surMask, uint(0), _1930_dummy_parameter)).x > 4;
    }
    else
    {
        _1933 = scenery;
    }
    bool _1939;
    if (_1933)
    {
        _1939 = ambient_seasonExtra2.w > 0.5f;
    }
    else
    {
        _1939 = _1933;
    }
    bool hasSur = _1939;
    GroundCover result = _1761;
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
    float2 _2019;
    if (autumn)
    {
        _2019 = clamp(((f - 0.5f.xx) / 0.4000000059604644775390625f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    }
    else
    {
        _2019 = f;
    }
    float2 road = _2019;
    float2 cementCell = (q + ambient_frame.w.xx) - 0.5f.xx;
    int2 cementBase = int2(floor(cementCell));
    float2 cement = clamp(((frac(cementCell) - 0.5f.xx) / 0.4000000059604644775390625f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    int4 _2091;
    float2 _2240;
    float2 _2246;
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
                _2091 = data;
            }
            else
            {
                int2 param_5 = cementBase + corner;
                int param_6 = 0;
                _2091 = indoorCell(param_5, param_6);
            }
            int4 slab = _2091;
            bool _2105 = slab.y != 0;
            bool _2111;
            if (_2105)
            {
                _2111 = slab.x < 2;
            }
            else
            {
                _2111 = _2105;
            }
            bool _2118;
            if (_2111)
            {
                _2118 = (slab.z & 128) != 0;
            }
            else
            {
                _2118 = _2111;
            }
            if (_2118)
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
        bool _2138 = data.y != 0;
        bool _2145;
        if (_2138)
        {
            _2145 = (data.z & 32) != 0;
        }
        else
        {
            _2145 = _2138;
        }
        if (_2145)
        {
            float2 param_9 = f;
            int param_10 = i;
            result.water += cornerWeight(param_9, param_10);
        }
        bool _2165;
        if (!hasSur)
        {
            _2165 = (data.z & 16) == 0;
        }
        else
        {
            _2165 = hasSur;
        }
        bool _2174;
        if (!_2165)
        {
            _2174 = (data.z & 160) != 0;
        }
        else
        {
            _2174 = _2165;
        }
        if (_2174)
        {
            continue;
        }
        if (scenery)
        {
            bool _2183 = reach <= 0;
            bool _2192;
            if (!_2183)
            {
                _2192 = (data.z & 64) != 0;
            }
            else
            {
                _2192 = _2183;
            }
            bool street = _2192;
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
                _2240 = float2(1.0f, -1.0f);
            }
            else
            {
                if (part == 2)
                {
                    _2246 = float2(-1.0f, 1.0f);
                }
                else
                {
                    bool2 _2252 = (part == 3).xx;
                    _2246 = float2(_2252.x ? (-1.0f).xx.x : 1.0f.xx.x, _2252.y ? (-1.0f).xx.y : 1.0f.xx.y);
                }
                _2240 = _2246;
            }
            float2 toward = _2240;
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

float3 srgbToLinear(float3 c)
{
    return lerp(c / 12.9200000762939453125f.xxx, pow((c + 0.054999999701976776123046875f.xxx) / 1.05499994754791259765625f.xxx, 2.400000095367431640625f.xxx), step(0.040449999272823333740234375f.xxx, c));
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

float3 recolor(float3 like, float3 hue)
{
    return hue * (dot(like, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / max(dot(hue, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 0.001000000047497451305389404296875f));
}

float4 sampleFloraTex(Texture2D<float4> tex, SamplerState _tex_sampler, float2 lotPt, float texels, float2 margin, inout float speciesLumRef)
{
    uint _2370_dummy_parameter;
    int2 size = int2(spvTextureSize(tex, uint(0), _2370_dummy_parameter));
    if (size.x < 4)
    {
        speciesLumRef = 0.0f;
        return 0.0f.xxxx;
    }
    float2 texel = ((lotPt + margin) * texels) - 0.5f.xx;
    bool _2389 = texel.x < (-0.5f);
    bool _2396;
    if (!_2389)
    {
        _2396 = texel.y < (-0.5f);
    }
    else
    {
        _2396 = _2389;
    }
    bool _2407;
    if (!_2396)
    {
        _2407 = texel.x > (float(size.x) - 0.5f);
    }
    else
    {
        _2407 = _2396;
    }
    bool _2418;
    if (!_2407)
    {
        _2418 = texel.y > (float(size.y) - 0.5f);
    }
    else
    {
        _2418 = _2407;
    }
    if (_2418)
    {
        speciesLumRef = 0.0f;
        return 0.0f.xxxx;
    }
    int2 base = int2(floor(texel));
    float2 f = texel - float2(base);
    float keepGreen = 0.0f;
    float drop = 0.0f;
    float hueSum = 0.0f;
    float lumSum = 0.0f;
    float hueW = 0.0f;
    float _2460;
    float _2473;
    for (int i = 0; i < 4; i++)
    {
        int2 c = clamp(base + int2(i & 1, i >> 1), int2(0, 0), size - int2(1, 1));
        if ((i & 1) == 1)
        {
            _2460 = f.x;
        }
        else
        {
            _2460 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _2473 = f.y;
        }
        else
        {
            _2473 = 1.0f - f.y;
        }
        float w = _2460 * _2473;
        float4 tap = tex.Load(int3(c, 0));
        keepGreen += (tap.x * w);
        drop += (tap.y * w);
        if (tap.z > 0.039999999105930328369140625f)
        {
            hueSum += (tap.z * w);
            lumSum += (tap.w * w);
            hueW += w;
        }
    }
    float _2529;
    if (hueW > 9.9999997473787516355514526367188e-05f)
    {
        _2529 = hueSum / hueW;
    }
    else
    {
        _2529 = 0.0f;
    }
    float hue = _2529;
    float _2539;
    if (hueW > 9.9999997473787516355514526367188e-05f)
    {
        _2539 = lerp(0.0199999995529651641845703125f, 0.14000000059604644775390625f, clamp(((lumSum / hueW) - 0.37999999523162841796875f) / 0.23999999463558197021484375f, 0.0f, 1.0f));
    }
    else
    {
        _2539 = 0.0f;
    }
    speciesLumRef = _2539;
    return float4(keepGreen, drop, hue, hueW);
}

float4 floraAt(float2 at, out float speciesLumRef)
{
    float2 param = at;
    float2 lotPt = lotSource(param);
    float2 lotSize = ambient_drift.zw;
    float2 outsideDist = max(max(-lotPt, lotPt - lotSize), 0.0f.xx);
    float outDist = max(outsideDist.x, outsideDist.y);
    uint _2587_dummy_parameter;
    int2 inSize = int2(spvTextureSize(trailMap, uint(0), _2587_dummy_parameter));
    bool _2591 = inSize.x > 4;
    bool _2602;
    if (_2591)
    {
        _2602 = abs(trailMap.Load(int3(int2(0, 0), 0)).w - 0.5f) < 0.180000007152557373046875f;
    }
    else
    {
        _2602 = _2591;
    }
    bool hasIn = _2602;
    bool _2607 = ambient_prevView.w > 0.5f;
    bool _2613;
    if (_2607)
    {
        _2613 = ambient_prevView.x > 0.0f;
    }
    else
    {
        _2613 = _2607;
    }
    bool _2622;
    if (_2613)
    {
        uint _2619_dummy_parameter;
        _2622 = int2(spvTextureSize(outFloraMap, uint(0), _2619_dummy_parameter)).x > 4;
    }
    else
    {
        _2622 = _2613;
    }
    bool hasOut = _2622;
    bool _2631;
    if (hasIn)
    {
        _2631 = (!hasOut) || (outDist <= 0.550000011920928955078125f);
    }
    else
    {
        _2631 = hasIn;
    }
    if (_2631)
    {
        float2 param_1 = lotPt;
        float param_2 = 32.0f;
        float2 param_3 = 1.0f.xx;
        float param_4;
        float4 _2639 = sampleFloraTex(trailMap, _trailMap_sampler, param_1, param_2, param_3, param_4);
        speciesLumRef = param_4;
        return _2639;
    }
    bool _2650;
    if (hasOut)
    {
        _2650 = (!hasIn) || (outDist >= 0.920000016689300537109375f);
    }
    else
    {
        _2650 = hasOut;
    }
    if (_2650)
    {
        float2 param_5 = lotPt;
        float param_6 = ambient_prevView.x;
        float2 param_7 = ambient_prevView.yz;
        float param_8;
        float4 _2663 = sampleFloraTex(outFloraMap, _outFloraMap_sampler, param_5, param_6, param_7, param_8);
        speciesLumRef = param_8;
        return _2663;
    }
    if ((!hasIn) && (!hasOut))
    {
        speciesLumRef = 0.0f;
        return 0.0f.xxxx;
    }
    float t = smoothstep(0.550000011920928955078125f, 0.920000016689300537109375f, outDist);
    float lumIn = 0.0f;
    float lumOut = 0.0f;
    float2 param_9 = lotPt;
    float param_10 = 32.0f;
    float2 param_11 = 1.0f.xx;
    float param_12;
    float4 _2685 = sampleFloraTex(trailMap, _trailMap_sampler, param_9, param_10, param_11, param_12);
    lumIn = param_12;
    float4 fIn = _2685;
    float2 param_13 = lotPt;
    float param_14 = ambient_prevView.x;
    float2 param_15 = ambient_prevView.yz;
    float param_16;
    float4 _2698 = sampleFloraTex(outFloraMap, _outFloraMap_sampler, param_13, param_14, param_15, param_16);
    lumOut = param_16;
    float4 fOut = _2698;
    float _2705;
    if ((lumIn > 0.0f) && (lumOut > 0.0f))
    {
        _2705 = lerp(lumIn, lumOut, t);
    }
    else
    {
        _2705 = (lumOut > 0.0f) ? lumOut : lumIn;
    }
    speciesLumRef = _2705;
    bool _2722 = fIn.w > 9.9999997473787516355514526367188e-05f;
    bool _2728;
    if (_2722)
    {
        _2728 = fOut.w > 9.9999997473787516355514526367188e-05f;
    }
    else
    {
        _2728 = _2722;
    }
    float _2729;
    if (_2728)
    {
        _2729 = lerp(fIn.z, fOut.z, t);
    }
    else
    {
        float _2742;
        if (fOut.w > 9.9999997473787516355514526367188e-05f)
        {
            _2742 = fOut.z;
        }
        else
        {
            _2742 = fIn.z;
        }
        _2729 = _2742;
    }
    float hue = _2729;
    return float4(lerp(fIn.x, fOut.x, t), lerp(fIn.y, fOut.y, t), hue, lerp(fIn.w, fOut.w, t));
}

float peakRiseAt(float2 q, float base)
{
    uint _2777_dummy_parameter;
    int2 size = int2(spvTextureSize(heightMap, uint(0), _2777_dummy_parameter));
    float2 t = ((q + ambient_frame.w.xx) * ambient_frame.z) - 0.5f.xx;
    int2 b = int2(floor(t));
    float peak = 0.0f;
    for (int i = 0; i < 4; i++)
    {
        int2 c = clamp(b + int2(i & 1, i >> 1), int2(0, 0), size - int2(1, 1));
        peak = max(peak, ((0.5f - heightMap.Load(int3(c, 0)).x) * 128.0f) - base);
    }
    return peak;
}

float topAt(float2 at)
{
    uint _2347_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2347_dummy_parameter)));
    return (0.5f - heightMap.Sample(_heightMap_sampler, ((at + ambient_frame.w.xx) * ambient_frame.z) / gridSize).x) * 128.0f;
}

float treeCrownAt(float2 q, float baseZ)
{
    float2 param = q;
    float param_1 = baseZ;
    float peak = peakRiseAt(param, param_1);
    if (peak <= 2.0499999523162841796875f)
    {
        return 0.0f;
    }
    float2 param_2 = q + float2(0.3499999940395355224609375f, 0.0f);
    float param_3 = baseZ;
    float2 param_4 = q - float2(0.3499999940395355224609375f, 0.0f);
    float param_5 = baseZ;
    float2 param_6 = q + float2(0.0f, 0.3499999940395355224609375f);
    float param_7 = baseZ;
    float2 param_8 = q - float2(0.0f, 0.3499999940395355224609375f);
    float param_9 = baseZ;
    float crownSpan = ((step(1.64999997615814208984375f, peakRiseAt(param_2, param_3)) + step(1.64999997615814208984375f, peakRiseAt(param_4, param_5))) + step(1.64999997615814208984375f, peakRiseAt(param_6, param_7))) + step(1.64999997615814208984375f, peakRiseAt(param_8, param_9));
    if (crownSpan < 2.0f)
    {
        return 0.0f;
    }
    float3 p = float3(q, baseZ + 0.100000001490116119384765625f);
    float3 param_10 = p;
    bool _2893 = indoors(param_10) > 0.0500000007450580596923828125f;
    bool _2901;
    if (!_2893)
    {
        float3 param_11 = p;
        _2901 = architecturalExposure(param_11) < 0.949999988079071044921875f;
    }
    else
    {
        _2901 = _2893;
    }
    if (_2901)
    {
        return 0.0f;
    }
    for (int i = 0; i < 8; i++)
    {
        float2 dir = _2924[i];
        bool connectedHigh = true;
        for (int k = 1; k <= 3; k++)
        {
            float2 nxy = q + (dir * (0.85000002384185791015625f * float(k)));
            float3 np = float3(nxy, baseZ + 0.100000001490116119384765625f);
            bool _2957 = k == 1;
            bool _2972;
            if (_2957)
            {
                float3 param_12 = np;
                bool _2963 = indoors(param_12) > 0.0500000007450580596923828125f;
                bool _2971;
                if (!_2963)
                {
                    float3 param_13 = np;
                    _2971 = architecturalExposure(param_13) < 0.949999988079071044921875f;
                }
                else
                {
                    _2971 = _2963;
                }
                _2972 = _2971;
            }
            else
            {
                _2972 = _2957;
            }
            if (_2972)
            {
                return 0.0f;
            }
            float2 param_14 = nxy;
            if ((topAt(param_14) - baseZ) <= 1.35000002384185791015625f)
            {
                connectedHigh = false;
                break;
            }
            bool _3002;
            if (connectedHigh)
            {
                float3 param_15 = np;
                bool _2993 = indoors(param_15) > 0.0500000007450580596923828125f;
                bool _3001;
                if (!_2993)
                {
                    float3 param_16 = np;
                    _3001 = architecturalExposure(param_16) < 0.949999988079071044921875f;
                }
                else
                {
                    _3001 = _2993;
                }
                _3002 = _3001;
            }
            else
            {
                _3002 = connectedHigh;
            }
            if (_3002)
            {
                return 0.0f;
            }
        }
    }
    return smoothstep(2.0499999523162841796875f, 2.650000095367431640625f, peak);
}

float4 fallenLeafLayer(float2 lot, float freq, float angleRad, float seed, float density, float minSize, float maxSize, float lotPixelScale)
{
    if (density <= 0.004999999888241291046142578125f)
    {
        return 0.0f.xxxx;
    }
    float ca = cos(angleRad);
    float sa = sin(angleRad);
    float2 g = mul(lot * freq, float2x2(float2(ca, sa), float2(-sa, ca)));
    float2 base = floor(g - 0.5f.xx);
    float bestOrder = -1.0f;
    float bestMask = 0.0f;
    float bestShade = 1.0f;
    float bestHue = 0.5f;
    float shadowAcc = 0.0f;
    for (int m = 0; m < 4; m++)
    {
        float2 cell = base + float2(float(m & 1), float(m >> 1));
        float2 param = cell + seed.xx;
        float h1 = hash12(param);
        if (h1 > density)
        {
            continue;
        }
        float2 param_1 = (cell + seed.xx) + float2(17.299999237060546875f, 9.1000003814697265625f);
        float h2 = hash12(param_1);
        float2 param_2 = (cell + seed.xx) + float2(43.700000762939453125f, 29.3999996185302734375f);
        float h3 = hash12(param_2);
        float2 param_3 = (cell + seed.xx) + float2(71.90000152587890625f, 53.200000762939453125f);
        float h4 = hash12(param_3);
        float2 center = (cell + 0.2199999988079071044921875f.xx) + (float2(frac(h1 * 13.69999980926513671875f), frac(h2 * 19.299999237060546875f)) * 0.560000002384185791015625f);
        float2 d = g - center;
        float size = lerp(minSize, maxSize, h3);
        if (dot(d, d) > ((size * size) * 1.440000057220458984375f))
        {
            continue;
        }
        float la = h4 * 6.283185482025146484375f;
        float lc = cos(la);
        float ls = sin(la);
        float2 local = float2((d.x * lc) + (d.y * ls), ((-d.x) * ls) + (d.y * lc)) / size.xx;
        float bend = (frac(h3 * 23.1000003814697265625f) - 0.5f) * 0.36000001430511474609375f;
        float ly = local.y + ((bend * local.x) * local.x);
        float ruffle = 1.0f + (0.0599999986588954925537109375f * sin((local.x * 7.0f) + (h4 * 6.283185482025146484375f)));
        float pinch = max(0.319999992847442626953125f, 1.0f - (0.4199999868869781494140625f * clamp(local.x * local.x, 0.0f, 1.0f))) * ruffle;
        float shape = length(float2(local.x / 0.85000002384185791015625f, ly / (0.4600000083446502685546875f * pinch)));
        float aa = clamp(((lotPixelScale * freq) * 0.85000002384185791015625f) / max(size, 0.119999997317790985107421875f), 0.100000001490116119384765625f, 0.4799999892711639404296875f);
        float alpha = 1.0f - smoothstep(1.0f - aa, 1.0f + aa, shape);
        float2 sOff = mul(0.100000001490116119384765625f.xx * size, float2x2(float2(ca, sa), float2(-sa, ca)));
        float2 sd = d - sOff;
        float2 sLocal = float2((sd.x * lc) + (sd.y * ls), ((-sd.x) * ls) + (sd.y * lc)) / (size * 1.12000000476837158203125f).xx;
        float sly = sLocal.y + ((bend * sLocal.x) * sLocal.x);
        float sPinch = max(0.319999992847442626953125f, 1.0f - (0.4199999868869781494140625f * clamp(sLocal.x * sLocal.x, 0.0f, 1.0f)));
        float sShape = length(float2(sLocal.x / 0.85000002384185791015625f, sly / (0.4799999892711639404296875f * sPinch)));
        float sAlpha = (1.0f - smoothstep(0.64999997615814208984375f, 1.25f, sShape)) * 0.64999997615814208984375f;
        shadowAcc = max(shadowAcc, sAlpha);
        if (alpha > 0.00999999977648258209228515625f)
        {
            float order = h2 + (0.00999999977648258209228515625f * float(m));
            if (order > bestOrder)
            {
                bestOrder = order;
                bestMask = alpha;
                bestShade = 0.86000001430511474609375f + ((0.2800000011920928955078125f * frac((h1 * 31.700000762939453125f) + (h3 * 7.30000019073486328125f))) * smoothstep(-0.89999997615814208984375f, 0.699999988079071044921875f, -local.y));
                bestHue = frac((h4 * 17.299999237060546875f) + (h2 * 5.900000095367431640625f));
            }
        }
    }
    return float4(bestMask, shadowAcc, bestShade, bestHue);
}

float3 fallenLeafColorSrgb(float hueSeed, float speciesHue)
{
    float s = clamp(hueSeed, 0.0f, 1.0f);
    float h = clamp(speciesHue, 0.0f, 1.0f);
    float3 _3223;
    if (s < 0.3400000035762786865234375f)
    {
        _3223 = lerp(float3(0.944999992847442626953125f, 0.86699998378753662109375f, 0.25499999523162841796875f), float3(0.8980000019073486328125f, 0.709999978542327880859375f, 0.17299999296665191650390625f), (s / 0.3400000035762786865234375f).xxx);
    }
    else
    {
        float3 _3241;
        if (s < 0.7200000286102294921875f)
        {
            _3241 = lerp(float3(0.8980000019073486328125f, 0.709999978542327880859375f, 0.17299999296665191650390625f), float3(0.834999978542327880859375f, 0.564999997615814208984375f, 0.16500000655651092529296875f), ((s - 0.3400000035762786865234375f) / 0.37999999523162841796875f).xxx);
        }
        else
        {
            _3241 = lerp(float3(0.834999978542327880859375f, 0.564999997615814208984375f, 0.16500000655651092529296875f), float3(0.68599998950958251953125f, 0.4550000131130218505859375f, 0.1410000026226043701171875f), ((s - 0.7200000286102294921875f) / 0.2800000011920928955078125f).xxx);
        }
        _3223 = _3241;
    }
    float3 goldLeaf = _3223;
    float3 _3268;
    if (s < 0.2800000011920928955078125f)
    {
        _3268 = lerp(float3(0.953000009059906005859375f, 0.834999978542327880859375f, 0.23499999940395355224609375f), float3(0.944999992847442626953125f, 0.587999999523162841796875f, 0.14499999582767486572265625f), (s / 0.2800000011920928955078125f).xxx);
    }
    else
    {
        float3 _3284;
        if (s < 0.63999998569488525390625f)
        {
            _3284 = lerp(float3(0.944999992847442626953125f, 0.587999999523162841796875f, 0.14499999582767486572265625f), float3(0.893999993801116943359375f, 0.3449999988079071044921875f, 0.097999997437000274658203125f), ((s - 0.2800000011920928955078125f) / 0.36000001430511474609375f).xxx);
        }
        else
        {
            _3284 = lerp(float3(0.893999993801116943359375f, 0.3449999988079071044921875f, 0.097999997437000274658203125f), float3(0.681999981403350830078125f, 0.23499999940395355224609375f, 0.08200000226497650146484375f), ((s - 0.63999998569488525390625f) / 0.36000001430511474609375f).xxx);
        }
        _3268 = _3284;
    }
    float3 spellboundLeaf = _3268;
    float3 _3308;
    if (s < 0.319999992847442626953125f)
    {
        _3308 = lerp(float3(0.94900000095367431640625f, 0.6549999713897705078125f, 0.18400000035762786865234375f), float3(0.88999998569488525390625f, 0.3490000069141387939453125f, 0.105999998748302459716796875f), (s / 0.319999992847442626953125f).xxx);
    }
    else
    {
        float3 _3324;
        if (s < 0.699999988079071044921875f)
        {
            _3324 = lerp(float3(0.88999998569488525390625f, 0.3490000069141387939453125f, 0.105999998748302459716796875f), float3(0.757000029087066650390625f, 0.208000004291534423828125f, 0.078000001609325408935546875f), ((s - 0.319999992847442626953125f) / 0.37999999523162841796875f).xxx);
        }
        else
        {
            _3324 = lerp(float3(0.757000029087066650390625f, 0.208000004291534423828125f, 0.078000001609325408935546875f), float3(0.545000016689300537109375f, 0.14900000393390655517578125f, 0.0670000016689300537109375f), ((s - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
        }
        _3308 = _3324;
    }
    float3 scarletLeaf = _3308;
    float3 _3350;
    if (s < 0.3400000035762786865234375f)
    {
        _3350 = lerp(float3(0.819999992847442626953125f, 0.4510000050067901611328125f, 0.45899999141693115234375f), float3(0.681999981403350830078125f, 0.31400001049041748046875f, 0.324999988079071044921875f), (s / 0.3400000035762786865234375f).xxx);
    }
    else
    {
        float3 _3364;
        if (s < 0.699999988079071044921875f)
        {
            _3364 = lerp(float3(0.681999981403350830078125f, 0.31400001049041748046875f, 0.324999988079071044921875f), float3(0.5490000247955322265625f, 0.2199999988079071044921875f, 0.231000006198883056640625f), ((s - 0.3400000035762786865234375f) / 0.36000001430511474609375f).xxx);
        }
        else
        {
            _3364 = lerp(float3(0.5490000247955322265625f, 0.2199999988079071044921875f, 0.231000006198883056640625f), float3(0.3959999978542327880859375f, 0.14499999582767486572265625f, 0.157000005245208740234375f), ((s - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
        }
        _3350 = _3364;
    }
    float3 burgundyLeaf = _3350;
    if (h < 0.300000011920928955078125f)
    {
        return lerp(goldLeaf, spellboundLeaf, (h / 0.300000011920928955078125f).xxx);
    }
    if (h < 0.62000000476837158203125f)
    {
        return lerp(spellboundLeaf, scarletLeaf, ((h - 0.300000011920928955078125f) / 0.319999992847442626953125f).xxx);
    }
    if (h < 0.800000011920928955078125f)
    {
        return lerp(scarletLeaf, burgundyLeaf, ((h - 0.62000000476837158203125f) / 0.180000007152557373046875f).xxx);
    }
    return burgundyLeaf;
}

float3 applyAutumnGround(float3 col, float3 hereG, float2 gLot, float gPixelScale, float amount, float gOutdoor, float gSkyExposed, bool mapped, bool hasLiveFloraMap, bool leavesOnlyOnTurf)
{
    float gLum = dot(col, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    float3 param = col;
    float pondWater = pondWaterOf(param);
    float gGreen = smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, (col.y - max(col.x, col.z)) / max(col.y, 0.039999999105930328369140625f)) * (1.0f - pondWater);
    float3 outCol = col;
    GroundCover _4290;
    if (mapped)
    {
        float2 param_1 = hereG.xy;
        bool param_2 = true;
        _4290 = groundCoverAt(param_1, param_2);
    }
    else
    {
        _4290 = _1761;
    }
    GroundCover cover = _4290;
    float onTurf = (gGreen * (1.0f - (0.949999988079071044921875f * cover.paved))) * (1.0f - cover.cement);
    if (onTurf > 0.00999999977648258209228515625f)
    {
        float bladeShade = smoothstep(0.02500000037252902984619140625f, 0.12999999523162841796875f, gLum);
        float3 param_3 = float3(0.40799999237060546875f, 0.23499999940395355224609375f, 0.125f);
        float3 param_4 = float3(0.564999997615814208984375f, 0.477999985218048095703125f, 0.2199999988079071044921875f);
        float3 mmGrass = lerp(srgbToLinear(param_3), srgbToLinear(param_4), bladeShade.xxx);
        float2 param_5 = gLot;
        float mulchPatch = smoothstep(0.519999980926513671875f, 0.839999973773956298828125f, dirtField(param_5)) * amount;
        float3 param_6 = float3(0.45899999141693115234375f, 0.2939999997615814208984375f, 0.157000005245208740234375f);
        float3 mmMulch = srgbToLinear(param_6) * clamp(gLum / 0.0949999988079071044921875f, 0.449999988079071044921875f, 1.25f);
        float3 param_7 = col;
        float3 param_8 = mmGrass;
        float3 autumnTurf = lerp(recolor(param_7, param_8), mmMulch, (mulchPatch * 0.4199999868869781494140625f).xxx);
        outCol = lerp(outCol, autumnTurf, (((onTurf * gOutdoor) * gSkyExposed) * clamp(0.7200000286102294921875f * amount, 0.0f, 0.7799999713897705078125f)).xxx);
    }
    if ((cover.water > 0.0199999995529651641845703125f) && (pondWater < 0.85000002384185791015625f))
    {
        float warmSand = ((smoothstep(0.00999999977648258209228515625f, 0.07999999821186065673828125f, col.x - col.y) * smoothstep(0.02999999932944774627685546875f, 0.119999997317790985107421875f, col.y - col.z)) * (1.0f - pondWater)) * smoothstep(0.0199999995529651641845703125f, 0.25f, cover.water);
        if (warmSand > 0.00999999977648258209228515625f)
        {
            float3 param_9 = float3(0.4799999892711639404296875f, 0.3499999940395355224609375f, 0.20000000298023223876953125f);
            float3 param_10 = col;
            float3 param_11 = srgbToLinear(param_9);
            float3 autBank = lerp(recolor(param_10, param_11), col * float3(0.87999999523162841796875f, 0.800000011920928955078125f, 0.680000007152557373046875f), 0.3499999940395355224609375f.xxx);
            outCol = lerp(outCol, autBank, (((warmSand * gOutdoor) * gSkyExposed) * clamp(0.75f * amount, 0.0f, 0.800000011920928955078125f)).xxx);
        }
    }
    if (pondWater > 0.0199999995529651641845703125f)
    {
        float3 autWater = lerp(col, col * float3(0.839999973773956298828125f, 0.87999999523162841796875f, 0.920000016689300537109375f), ((clamp(0.550000011920928955078125f * amount, 0.0f, 0.550000011920928955078125f) * gOutdoor) * gSkyExposed).xxx);
        outCol = lerp(outCol, autWater, pondWater.xxx);
    }
    float notWater = (1.0f - pondWater) * (1.0f - smoothstep(0.00999999977648258209228515625f, 0.0500000007450580596923828125f, col.z - max(col.x, col.y)));
    float leafGround = ((1.0f - (0.949999988079071044921875f * cover.paved)) * (1.0f - (0.89999997615814208984375f * cover.cement))) * notWater;
    if (leavesOnlyOnTurf)
    {
        leafGround *= smoothstep(0.0199999995529651641845703125f, 0.14000000059604644775390625f, onTurf);
    }
    if (((mapped && (leafGround > 0.0500000007450580596923828125f)) && (gOutdoor > 0.00999999977648258209228515625f)) && (gSkyExposed > 0.00999999977648258209228515625f))
    {
        float innerCanopy = 0.0f;
        float outerCanopy = 0.0f;
        float treeHue = 0.3499999940395355224609375f;
        if (hasLiveFloraMap)
        {
            float unusedLumRef = 0.0f;
            float2 param_12 = hereG.xy;
            float param_13;
            float4 _4515 = floraAt(param_12, param_13);
            unusedLumRef = param_13;
            float4 flora = _4515;
            float2 param_14 = (gLot * 1.39999997615814208984375f) + 9.19999980926513671875f.xx;
            float2 param_15 = (gLot * 3.7999999523162841796875f) + 21.3999996185302734375f.xx;
            float edgeBreak = (((valueNoise(param_14) * 0.64999997615814208984375f) + (valueNoise(param_15) * 0.3499999940395355224609375f)) - 0.5f) * 0.37999999523162841796875f;
            float dropField = clamp(flora.y + (edgeBreak * smoothstep(0.0f, 0.449999988079071044921875f, flora.y)), 0.0f, 1.0f);
            innerCanopy = smoothstep(0.2599999904632568359375f, 0.800000011920928955078125f, dropField);
            outerCanopy = smoothstep(0.0199999995529651641845703125f, 0.540000021457672119140625f, dropField);
            float2 param_16 = (gLot * 0.23999999463558197021484375f) + 7.30000019073486328125f.xx;
            float defaultHue = 0.1599999964237213134765625f + (0.579999983310699462890625f * valueNoise(param_16));
            treeHue = lerp(defaultHue, flora.z, clamp(flora.w * 2.5f, 0.0f, 1.0f));
        }
        else
        {
            float2 param_17 = hereG.xy;
            float param_18 = hereG.z;
            float anyPeak = peakRiseAt(param_17, param_18);
            if (anyPeak <= 2.0499999523162841796875f)
            {
                for (int i = 0; i < 8; i++)
                {
                    float2 param_19 = hereG.xy + (_2924[i] * 1.2000000476837158203125f);
                    float param_20 = hereG.z;
                    anyPeak = max(anyPeak, peakRiseAt(param_19, param_20));
                    if (anyPeak > 2.0499999523162841796875f)
                    {
                        break;
                    }
                }
            }
            if (anyPeak > 2.0499999523162841796875f)
            {
                float2 param_21 = hereG.xy;
                float param_22 = hereG.z;
                innerCanopy = treeCrownAt(param_21, param_22);
                outerCanopy = innerCanopy * 0.7200000286102294921875f;
                for (int i_1 = 0; i_1 < 8; i_1++)
                {
                    float2 dir = _2924[i_1];
                    float2 param_23 = hereG.xy + (dir * 0.449999988079071044921875f);
                    float param_24 = hereG.z;
                    innerCanopy = max(innerCanopy, 0.939999997615814208984375f * treeCrownAt(param_23, param_24));
                    float2 param_25 = hereG.xy + (dir * 0.89999997615814208984375f);
                    float param_26 = hereG.z;
                    outerCanopy = max(outerCanopy, 0.560000002384185791015625f * treeCrownAt(param_25, param_26));
                }
                outerCanopy = max(outerCanopy, innerCanopy * 0.7200000286102294921875f);
                float2 param_27 = (gLot * 0.23999999463558197021484375f) + 7.30000019073486328125f.xx;
                treeHue = valueNoise(param_27);
            }
        }
        if (outerCanopy > 0.0199999995529651641845703125f)
        {
            float2 param_28 = (gLot * 2.2000000476837158203125f) + 3.7000000476837158203125f.xx;
            float2 param_29 = (gLot * 5.0f) + 11.30000019073486328125f.xx;
            float patchNoise = (valueNoise(param_28) * 0.64999997615814208984375f) + (valueNoise(param_29) * 0.3499999940395355224609375f);
            float baseLumScale = clamp(gLum / 0.100000001490116119384765625f, 0.550000011920928955078125f, 1.14999997615814208984375f) * 0.920000016689300537109375f;
            float leafWeight = (gOutdoor * gSkyExposed) * leafGround;
            float d0 = clamp(((innerCanopy * amount) * smoothstep(0.14000000059604644775390625f, 0.63999998569488525390625f, patchNoise + (0.4199999868869781494140625f * innerCanopy))) * 0.959999978542327880859375f, 0.0f, 0.959999978542327880859375f);
            float d1 = clamp(((max(innerCanopy * 0.87999999523162841796875f, outerCanopy * 0.62000000476837158203125f) * amount) * smoothstep(0.20000000298023223876953125f, 0.699999988079071044921875f, patchNoise + (0.319999992847442626953125f * outerCanopy))) * 0.86000001430511474609375f, 0.0f, 0.87999999523162841796875f);
            float d2 = clamp(((max(innerCanopy * 0.660000026226043701171875f, outerCanopy * 0.4199999868869781494140625f) * amount) * smoothstep(0.2599999904632568359375f, 0.7599999904632568359375f, patchNoise + (0.23999999463558197021484375f * outerCanopy))) * 0.680000007152557373046875f, 0.0f, 0.699999988079071044921875f);
            float2 param_30 = gLot;
            float param_31 = 7.400000095367431640625f;
            float param_32 = 0.0f;
            float param_33 = 3.099999904632568359375f;
            float param_34 = d0;
            float param_35 = 0.300000011920928955078125f;
            float param_36 = 0.4199999868869781494140625f;
            float param_37 = gPixelScale;
            float4 l0 = fallenLeafLayer(param_30, param_31, param_32, param_33, param_34, param_35, param_36, param_37);
            bool _4774 = l0.x > 0.004999999888241291046142578125f;
            bool _4781;
            if (!_4774)
            {
                _4781 = l0.y > 0.004999999888241291046142578125f;
            }
            else
            {
                _4781 = _4774;
            }
            if (_4781)
            {
                outCol *= (1.0f - (((0.319999992847442626953125f * l0.y) * leafWeight) * (1.0f - l0.x)));
                float param_38 = l0.w;
                float param_39 = treeHue;
                float3 param_40 = fallenLeafColorSrgb(param_38, param_39);
                float3 c0 = ((srgbToLinear(param_40) * 0.7799999713897705078125f) * l0.z) * baseLumScale;
                outCol = lerp(outCol, c0, ((l0.x * leafWeight) * 0.939999997615814208984375f).xxx);
            }
            float2 param_41 = gLot;
            float param_42 = 9.3999996185302734375f;
            float param_43 = 0.670000016689300537109375f;
            float param_44 = 19.700000762939453125f;
            float param_45 = d1;
            float param_46 = 0.2800000011920928955078125f;
            float param_47 = 0.4000000059604644775390625f;
            float param_48 = gPixelScale;
            float4 l1 = fallenLeafLayer(param_41, param_42, param_43, param_44, param_45, param_46, param_47, param_48);
            bool _4837 = l1.x > 0.004999999888241291046142578125f;
            bool _4844;
            if (!_4837)
            {
                _4844 = l1.y > 0.004999999888241291046142578125f;
            }
            else
            {
                _4844 = _4837;
            }
            if (_4844)
            {
                outCol *= (1.0f - (((0.300000011920928955078125f * l1.y) * leafWeight) * (1.0f - l1.x)));
                float param_49 = l1.w;
                float param_50 = treeHue;
                float3 param_51 = fallenLeafColorSrgb(param_49, param_50);
                float3 c1 = ((srgbToLinear(param_51) * 1.03999996185302734375f) * l1.z) * baseLumScale;
                outCol = lerp(outCol, c1, ((l1.x * leafWeight) * 0.939999997615814208984375f).xxx);
            }
            float2 param_52 = gLot;
            float param_53 = 11.6000003814697265625f;
            float param_54 = 1.309999942779541015625f;
            float param_55 = 41.299999237060546875f;
            float param_56 = d2;
            float param_57 = 0.2700000107288360595703125f;
            float param_58 = 0.37999999523162841796875f;
            float param_59 = gPixelScale;
            float4 l2 = fallenLeafLayer(param_52, param_53, param_54, param_55, param_56, param_57, param_58, param_59);
            bool _4902 = l2.x > 0.004999999888241291046142578125f;
            bool _4909;
            if (!_4902)
            {
                _4909 = l2.y > 0.004999999888241291046142578125f;
            }
            else
            {
                _4909 = _4902;
            }
            if (_4909)
            {
                outCol *= (1.0f - (((0.2800000011920928955078125f * l2.y) * leafWeight) * (1.0f - l2.x)));
                float param_60 = l2.w;
                float param_61 = treeHue;
                float3 param_62 = fallenLeafColorSrgb(param_60, param_61);
                float3 c2 = ((srgbToLinear(param_62) * 1.17999994754791259765625f) * l2.z) * baseLumScale;
                outCol = lerp(outCol, c2, ((l2.x * leafWeight) * 0.939999997615814208984375f).xxx);
            }
        }
    }
    return outCol;
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _1536;
    if (ground < 1.0f)
    {
        _1536 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1536 = -100000.0f;
    }
    return _1536;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1201 = size.x <= 0.0f;
    bool _1208;
    if (!_1201)
    {
        _1208 = size.y <= 0.0f;
    }
    else
    {
        _1208 = _1201;
    }
    if (_1208)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1221;
    if (orientation == 1)
    {
        _1221 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1235;
        if (orientation == 2)
        {
            _1235 = size - _point;
        }
        else
        {
            float2 _1244;
            if (orientation == 3)
            {
                _1244 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1244 = _point;
            }
            _1235 = _1244;
        }
        _1221 = _1235;
    }
    float2 source_1 = _1221;
    uint _1263_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1263_dummy_parameter));
    bool _1270 = mapSize.y >= (mapSize.x * 2);
    bool _1276;
    if (_1270)
    {
        _1276 = mapSize.x > 1;
    }
    else
    {
        _1276 = _1270;
    }
    int2 _1277;
    if (_1276)
    {
        _1277 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1277 = mapSize;
    }
    int2 baseSize = _1277;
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

float3 maxUnlitOutdoor()
{
    return 1.0f.xxx / max(ambient_outdoorTint.xyz, 0.20000000298023223876953125f.xxx);
}

float terrainBaseAt(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1066;
    if (orientation == 1)
    {
        _1066 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1080;
        if (orientation == 2)
        {
            _1080 = size - _point;
        }
        else
        {
            float2 _1089;
            if (orientation == 3)
            {
                _1089 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1089 = _point;
            }
            _1080 = _1089;
        }
        _1066 = _1080;
    }
    float2 source_1 = _1066;
    bool _1107 = any(bool2(source_1.x < 0.0f.xx.x, source_1.y < 0.0f.xx.y));
    bool _1115;
    if (!_1107)
    {
        _1115 = any(bool2(source_1.x >= size.x, source_1.y >= size.y));
    }
    else
    {
        _1115 = _1107;
    }
    if (_1115)
    {
        return fallback;
    }
    uint _1123_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1123_dummy_parameter));
    bool _1130 = mapSize.y >= (mapSize.x * 2);
    bool _1136;
    if (_1130)
    {
        _1136 = mapSize.x > 1;
    }
    else
    {
        _1136 = _1130;
    }
    int2 _1137;
    if (_1136)
    {
        _1137 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1137 = mapSize;
    }
    int2 baseSize = _1137;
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

float3 autumnRamp5(float3 c0, float3 c1, float3 c2, float3 c3, float3 c4, float s)
{
    float3 _3018;
    if (s < 0.25f)
    {
        _3018 = lerp(c0, c1, (s / 0.25f).xxx);
    }
    else
    {
        float3 _3031;
        if (s < 0.519999980926513671875f)
        {
            _3031 = lerp(c1, c2, ((s - 0.25f) / 0.2700000107288360595703125f).xxx);
        }
        else
        {
            float3 _3045;
            if (s < 0.7799999713897705078125f)
            {
                _3045 = lerp(c2, c3, ((s - 0.519999980926513671875f) / 0.2599999904632568359375f).xxx);
            }
            else
            {
                _3045 = lerp(c3, c4, ((s - 0.7799999713897705078125f) / 0.2199999988079071044921875f).xxx);
            }
            _3031 = _3045;
        }
        _3018 = _3031;
    }
    return _3018;
}

float3 makinMagicTreeSrgb(float sunlitT, float familyHue)
{
    float s = clamp(sunlitT, 0.0f, 1.0f);
    float h = clamp(familyHue, 0.0f, 1.0f);
    float3 param = float3(0.324999988079071044921875f, 0.24699999392032623291015625f, 0.078000001609325408935546875f);
    float3 param_1 = float3(0.579999983310699462890625f, 0.4510000050067901611328125f, 0.1369999945163726806640625f);
    float3 param_2 = float3(0.808000028133392333984375f, 0.6349999904632568359375f, 0.180000007152557373046875f);
    float3 param_3 = float3(0.925000011920928955078125f, 0.783999979496002197265625f, 0.250999987125396728515625f);
    float3 param_4 = float3(0.984000027179718017578125f, 0.882000029087066650390625f, 0.3490000069141387939453125f);
    float param_5 = s;
    float3 goldColor = autumnRamp5(param, param_1, param_2, param_3, param_4, param_5);
    float3 param_6 = float3(0.3490000069141387939453125f, 0.1689999997615814208984375f, 0.046999998390674591064453125f);
    float3 param_7 = float3(0.62000000476837158203125f, 0.3059999942779541015625f, 0.07500000298023223876953125f);
    float3 param_8 = float3(0.8389999866485595703125f, 0.45899999141693115234375f, 0.125f);
    float3 param_9 = float3(0.94900000095367431640625f, 0.611999988555908203125f, 0.180000007152557373046875f);
    float3 param_10 = float3(0.984000027179718017578125f, 0.768999993801116943359375f, 0.250999987125396728515625f);
    float param_11 = s;
    float3 tangerineColor = autumnRamp5(param_6, param_7, param_8, param_9, param_10, param_11);
    float3 param_12 = float3(0.3059999942779541015625f, 0.086000002920627593994140625f, 0.02700000070035457611083984375f);
    float3 param_13 = float3(0.537000000476837158203125f, 0.14499999582767486572265625f, 0.046999998390674591064453125f);
    float3 param_14 = float3(0.74500000476837158203125f, 0.2240000069141387939453125f, 0.07500000298023223876953125f);
    float3 param_15 = float3(0.893999993801116943359375f, 0.352999985218048095703125f, 0.1180000007152557373046875f);
    float3 param_16 = float3(0.964999973773956298828125f, 0.52499997615814208984375f, 0.180000007152557373046875f);
    float param_17 = s;
    float3 scarletColor = autumnRamp5(param_12, param_13, param_14, param_15, param_16, param_17);
    float3 param_18 = float3(0.25499999523162841796875f, 0.08200000226497650146484375f, 0.0900000035762786865234375f);
    float3 param_19 = float3(0.412000000476837158203125f, 0.16099999845027923583984375f, 0.1689999997615814208984375f);
    float3 param_20 = float3(0.56099998950958251953125f, 0.2389999926090240478515625f, 0.24699999392032623291015625f);
    float3 param_21 = float3(0.70599997043609619140625f, 0.3449999988079071044921875f, 0.352999985218048095703125f);
    float3 param_22 = float3(0.834999978542327880859375f, 0.46700000762939453125f, 0.4749999940395355224609375f);
    float param_23 = s;
    float3 burgundyColor = autumnRamp5(param_18, param_19, param_20, param_21, param_22, param_23);
    if (h < 0.3400000035762786865234375f)
    {
        return lerp(goldColor, tangerineColor, (h / 0.3400000035762786865234375f).xxx);
    }
    if (h < 0.699999988079071044921875f)
    {
        return lerp(tangerineColor, scarletColor, ((h - 0.3400000035762786865234375f) / 0.36000001430511474609375f).xxx);
    }
    return lerp(scarletColor, burgundyColor, ((h - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
}

float3 applyAutumnFoliage(float3 col, float3 here, float fallbackBaseZ, float2 lot, float amount, float outdoor, bool sim, bool mapped, bool hasLiveFloraMap, out float outFolAct)
{
    outFolAct = 0.0f;
    float lum = dot(col, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    float denom = max(col.y, 0.00200000009499490261077880859375f);
    float blueDrop = (col.y - col.z) / denom;
    float greenVsRed = (col.y - col.x) / denom;
    float keepGreen = 0.0f;
    float explicitDeciduous = 0.0f;
    float stampedLumRef = 0.0f;
    float2 param = (lot * 0.23999999463558197021484375f) + 7.30000019073486328125f.xx;
    float speciesHue = 0.14000000059604644775390625f + (0.7599999904632568359375f * valueNoise(param));
    float _3839;
    if (mapped)
    {
        float2 param_1 = here.xy;
        float param_2 = fallbackBaseZ;
        _3839 = here.z - terrainBaseAt(param_1, param_2);
    }
    else
    {
        _3839 = here.z;
    }
    float relZ = _3839;
    if (hasLiveFloraMap)
    {
        float2 param_3 = here.xy;
        float param_4;
        float4 _3863 = floraAt(param_3, param_4);
        stampedLumRef = param_4;
        float4 flora = _3863;
        float lowBlock = smoothstep(0.2199999988079071044921875f, 0.4600000083446502685546875f, flora.x);
        float tallBlock = smoothstep(0.699999988079071044921875f, 0.87999999523162841796875f, flora.x);
        keepGreen = lerp(lowBlock, tallBlock, smoothstep(1.25f, 1.64999997615814208984375f, relZ));
        explicitDeciduous = clamp(flora.w * 2.5f, 0.0f, 1.0f);
        speciesHue = lerp(speciesHue, flora.z, explicitDeciduous);
    }
    float strictFoliage = smoothstep(0.20000000298023223876953125f, 0.5f, blueDrop) * smoothstep(-0.2199999988079071044921875f, 0.0599999986588954925537109375f, greenVsRed);
    float coolLeafFoliage = smoothstep(0.119999997317790985107421875f, 0.3400000035762786865234375f, blueDrop) * smoothstep(0.07999999821186065673828125f, 0.2599999904632568359375f, greenVsRed);
    float foliageGreen = lerp(strictFoliage, max(strictFoliage, coolLeafFoliage), explicitDeciduous);
    float _3914;
    if (hasLiveFloraMap)
    {
        _3914 = explicitDeciduous;
    }
    else
    {
        _3914 = smoothstep(0.14000000059604644775390625f, 0.319999992847442626953125f, relZ);
    }
    float isDeciduous = (1.0f - keepGreen) * _3914;
    float isCanopy = smoothstep(0.85000002384185791015625f, 1.4500000476837158203125f, relZ);
    float defaultLumRef = lerp(0.075999997556209564208984375f, 0.03599999845027923583984375f, isCanopy);
    float _3937;
    if (hasLiveFloraMap && (stampedLumRef > 0.004999999888241291046142578125f))
    {
        _3937 = lerp(defaultLumRef, stampedLumRef, explicitDeciduous);
    }
    else
    {
        _3937 = defaultLumRef;
    }
    float lumRef = _3937;
    float u = lum / max(lumRef, 0.017999999225139617919921875f);
    float sunlit = (0.86000001430511474609375f * smoothstep(0.1599999964237213134765625f, 1.9500000476837158203125f, u)) + (0.14000000059604644775390625f * clamp(u / 2.349999904632568359375f, 0.0f, 1.0f));
    float2 param_5 = ((lot * 5.5f) + float2(here.z * 3.099999904632568359375f, (-here.z) * 2.400000095367431640625f)) + 19.1000003814697265625f.xx;
    float leafDetail = valueNoise(param_5);
    float2 param_6 = ((lot * 2.2999999523162841796875f) + float2(relZ * 1.89999997615814208984375f, (-relZ) * 1.5f)) + 5.69999980926513671875f.xx;
    float2 param_7 = ((lot * 5.19999980926513671875f) - float2(relZ * 2.7000000476837158203125f, relZ * 2.099999904632568359375f)) + 31.3999996185302734375f.xx;
    float boughCluster = (valueNoise(param_6) * 0.64999997615814208984375f) + (valueNoise(param_7) * 0.3499999940395355224609375f);
    float sunlitT = clamp(((0.0500000007450580596923828125f + (0.87999999523162841796875f * sunlit)) + (0.0900000035762786865234375f * (leafDetail - 0.5f))) + (0.039999999105930328369140625f * (amount - 0.5f)), 0.0f, 1.0f);
    float evergreenWarm = ((((sim ? 0.0f : strictFoliage) * keepGreen) * outdoor) * smoothstep(0.07999999821186065673828125f, 0.699999988079071044921875f, amount)) * (0.14000000059604644775390625f + (0.1599999964237213134765625f * leafDetail));
    float turned = (((sim ? 0.0f : foliageGreen) * isDeciduous) * outdoor) * smoothstep(0.039999999105930328369140625f + (0.0599999986588954925537109375f * (1.0f - sunlit)), 0.2199999988079071044921875f + (0.07999999821186065673828125f * (1.0f - sunlit)), amount);
    float _4071;
    if ((!sim) && hasLiveFloraMap)
    {
        _4071 = (isDeciduous * outdoor) * smoothstep(0.3499999940395355224609375f, 0.85000002384185791015625f, relZ);
    }
    else
    {
        _4071 = 0.0f;
    }
    float decBranch = _4071;
    outFolAct = max(max(turned, evergreenWarm), decBranch);
    if ((turned <= 0.004999999888241291046142578125f) && (evergreenWarm <= 0.004999999888241291046142578125f))
    {
        return col;
    }
    float3 _4099;
    if (evergreenWarm > 0.004999999888241291046142578125f)
    {
        float3 param_8 = col;
        float3 param_9 = float3(0.4799999892711639404296875f, 0.439999997615814208984375f, 0.14000000059604644775390625f);
        _4099 = lerp(col, recolor(param_8, param_9), evergreenWarm.xxx);
    }
    else
    {
        _4099 = col;
    }
    float3 baseCol = _4099;
    if (turned <= 0.004999999888241291046142578125f)
    {
        return baseCol;
    }
    float localHue = speciesHue;
    if (speciesHue >= 0.769999980926513671875f)
    {
        float burgShift = ((boughCluster - 0.5f) * 0.119999997317790985107421875f) + ((leafDetail - 0.5f) * 0.0599999986588954925537109375f);
        localHue = clamp((0.7599999904632568359375f + ((speciesHue - 0.769999980926513671875f) * 1.14999997615814208984375f)) + burgShift, 0.75f, 1.0f);
    }
    else
    {
        if (isCanopy > 0.3499999940395355224609375f)
        {
            float spellWeight = smoothstep(0.180000007152557373046875f, 0.36000001430511474609375f, speciesHue);
            float crownGold = (((smoothstep(1.85000002384185791015625f, 3.150000095367431640625f, relZ) * 0.519999980926513671875f) + (sunlit * 0.4799999892711639404296875f)) * 0.23999999463558197021484375f) * spellWeight;
            float boughBlaze = (0.540000021457672119140625f - boughCluster) * lerp(0.180000007152557373046875f, 0.4600000083446502685546875f, spellWeight);
            localHue = clamp(((speciesHue - crownGold) + boughBlaze) + ((leafDetail - 0.5f) * 0.0599999986588954925537109375f), 0.0199999995529651641845703125f, 0.689999997615814208984375f);
        }
        else
        {
            float tipFlare = smoothstep(0.4799999892711639404296875f, 0.86000001430511474609375f, (leafDetail * 0.62000000476837158203125f) + (sunlit * 0.37999999523162841796875f)) * (1.0f - smoothstep(0.439999997615814208984375f, 0.680000007152557373046875f, speciesHue));
            float shrubVar = (boughCluster - 0.5f) * 0.1599999964237213134765625f;
            localHue = clamp((speciesHue + (0.300000011920928955078125f * tipFlare)) + shrubVar, 0.039999999105930328369140625f, 0.689999997615814208984375f);
        }
    }
    float param_10 = sunlitT;
    float param_11 = localHue;
    float3 param_12 = makinMagicTreeSrgb(param_10, param_11);
    float3 turnedColor = srgbToLinear(param_12);
    float darkCrevice = lerp(0.4000000059604644775390625f, 1.0f, smoothstep(0.02999999932944774627685546875f, 0.3400000035762786865234375f, u));
    float brightSpark = 1.0f + (0.119999997317790985107421875f * clamp(u - 1.64999997615814208984375f, 0.0f, 1.14999997615814208984375f));
    turnedColor *= (darkCrevice * brightSpark);
    float peak = max(turnedColor.x, max(turnedColor.y, turnedColor.z));
    if (peak > 1.0f)
    {
        turnedColor /= peak.xxx;
    }
    float blend = lerp(0.939999997615814208984375f, 0.99500000476837158203125f, sunlit);
    return lerp(baseCol, turnedColor, (turned * blend).xxx);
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
    bool _4975 = pixel.x >= ambient_extent.x;
    bool _4984;
    if (!_4975)
    {
        _4984 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _4984 = _4975;
    }
    if (_4984)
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
    bool ground = centre.w > 0.25f;
    bool mapped = ambient_sunLot.w > 0.0f;
    float _5016;
    if (ground)
    {
        _5016 = ((0.62000000476837158203125f - groundMap.Load(int3(ip, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    else
    {
        _5016 = (0.62000000476837158203125f - depthMap.Load(int3(ip, 0)).x) / 0.0030000000260770320892333984375f;
    }
    float key = _5016;
    float2 param_2 = centre.xy;
    float param_3 = key;
    bool param_4 = ground;
    float2 param_5 = ambient_frame.xy;
    float3 here = lotPoint(param_2, param_3, param_4, param_5);
    float _5053;
    if (mapped)
    {
        float3 param_6 = here;
        _5053 = 1.0f - indoors(param_6);
    }
    else
    {
        _5053 = 1.0f;
    }
    float outdoor = _5053;
    if (mapped && (!ground))
    {
        float3 param_7 = here - float3(0.0f, 0.0f, 0.25f);
        outdoor = min(outdoor, 1.0f - indoors(param_7));
    }
    if (outdoor <= 0.0f)
    {
        color = orig;
        return;
    }
    float _5084;
    if (mapped)
    {
        float3 _5088;
        if (ground)
        {
            _5088 = here;
        }
        else
        {
            _5088 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
        }
        float3 param_8 = _5088;
        _5084 = surfaceSkyExposure(param_8);
    }
    else
    {
        _5084 = 1.0f;
    }
    float skyExposed = _5084;
    float2 param_9 = here.xy;
    float2 lot = lotSource(param_9);
    float lotPixelScale = max(length(fwidth(lot)), 0.00200000009499490261077880859375f);
    float amount = ambient_season.y;
    float frost = clamp(ambient_seasonExtra2.y, 0.0f, 1.0f);
    float lum = dot(src, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    float _5123;
    if (ground)
    {
        float3 param_10 = src;
        _5123 = pondWaterOf(param_10);
    }
    else
    {
        _5123 = 0.0f;
    }
    float srcPondBlue = _5123;
    float green = smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, (src.y - max(src.x, src.z)) / max(src.y, 0.039999999105930328369140625f)) * (1.0f - srcPondBlue);
    float3 result = src;
    uint _5154_dummy_parameter;
    bool _5156 = int2(spvTextureSize(simMap, uint(0), _5154_dummy_parameter)).x > 1;
    bool _5165;
    if (_5156)
    {
        _5165 = simMap.Load(int3(ip, 0)).x > 0.5f;
    }
    else
    {
        _5165 = _5156;
    }
    bool sim = _5165;
    bool _5175;
    if (mapped)
    {
        uint _5172_dummy_parameter;
        _5175 = int2(spvTextureSize(trailMap, uint(0), _5172_dummy_parameter)).x > 4;
    }
    else
    {
        _5175 = mapped;
    }
    bool _5185;
    if (_5175)
    {
        _5185 = abs(trailMap.Load(int3(int2(0, 0), 0)).w - 0.5f) < 0.180000007152557373046875f;
    }
    else
    {
        _5185 = _5175;
    }
    bool hasInFloraMap = _5185;
    bool _5193;
    if (mapped)
    {
        _5193 = ambient_prevView.w > 0.5f;
    }
    else
    {
        _5193 = mapped;
    }
    bool _5199;
    if (_5193)
    {
        _5199 = ambient_prevView.x > 0.0f;
    }
    else
    {
        _5199 = _5193;
    }
    bool _5207;
    if (_5199)
    {
        uint _5204_dummy_parameter;
        _5207 = int2(spvTextureSize(outFloraMap, uint(0), _5204_dummy_parameter)).x > 4;
    }
    else
    {
        _5207 = _5199;
    }
    bool hasOutFloraMap = _5207;
    bool hasLiveFloraMap = hasInFloraMap || hasOutFloraMap;
    uint _5216_dummy_parameter;
    bool hasSpriteLayer = int2(spvTextureSize(spriteMap, uint(0), _5216_dummy_parameter)).x > 4;
    float4 _5221;
    if (hasSpriteLayer)
    {
        _5221 = spriteMap.Load(int3(ip, 0));
    }
    else
    {
        _5221 = 0.0f.xxxx;
    }
    float4 sp = _5221;
    float folAct = 0.0f;
    bool wall = int((builtSurfaceMap.Load(int3(ip, 0)).w * 4.0f) + 0.5f) == 2;
    if (ground && (!wall))
    {
        float3 param_11 = src;
        float3 param_12 = here;
        float2 param_13 = lot;
        float param_14 = lotPixelScale;
        float param_15 = amount;
        float param_16 = outdoor;
        float param_17 = skyExposed;
        bool param_18 = mapped;
        bool param_19 = hasLiveFloraMap;
        bool param_20 = false;
        result = applyAutumnGround(param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19, param_20);
    }
    else
    {
        if (!wall)
        {
            float _5276;
            if (mapped)
            {
                float2 param_21 = pixel;
                _5276 = groundAt(param_21);
            }
            else
            {
                _5276 = -100000.0f;
            }
            float autGroundAlt = _5276;
            float _5288;
            if (autGroundAlt > (-10000.0f))
            {
                float2 param_22 = centre.xy;
                float param_23 = autGroundAlt / 27.7128124237060546875f;
                bool param_24 = true;
                float2 param_25 = ambient_frame.xy;
                _5288 = lotPoint(param_22, param_23, param_24, param_25).z;
            }
            else
            {
                float2 param_26 = here.xy;
                float param_27 = ambient_contact.w;
                _5288 = terrainBaseClamped(param_26, param_27);
            }
            float autFallbackBase = _5288;
            bool _5319;
            if (hasSpriteLayer)
            {
                _5319 = sp.w > 0.00200000009499490261077880859375f;
            }
            else
            {
                _5319 = hasSpriteLayer;
            }
            bool _5326;
            if (_5319)
            {
                _5326 = sp.w < 0.9900000095367431640625f;
            }
            else
            {
                _5326 = _5319;
            }
            if (_5326)
            {
                float3 param_28 = sp.xyz;
                float3 spUnlit = unlitOutdoor(param_28);
                float3 maxUnlit = maxUnlitOutdoor();
                float3 F = clamp(spUnlit / sp.w.xxx, 0.0f.xxx, maxUnlit);
                float3 B = clamp((src - spUnlit) / max(1.0f - sp.w, 0.0199999995529651641845703125f).xxx, 0.0f.xxx, maxUnlit);
                float3 param_29 = F;
                float3 param_30 = here;
                float param_31 = autFallbackBase;
                float2 param_32 = lot;
                float param_33 = amount;
                float param_34 = outdoor;
                bool param_35 = sim;
                bool param_36 = mapped;
                bool param_37 = hasLiveFloraMap;
                float param_38;
                float3 _5376 = applyAutumnFoliage(param_29, param_30, param_31, param_32, param_33, param_34, param_35, param_36, param_37, param_38);
                folAct = param_38;
                float3 F_aut = _5376;
                folAct *= smoothstep(0.0199999995529651641845703125f, 0.25f, sp.w);
                float3 B_aut = B;
                float gDepth = groundMap.Load(int3(ip, 0)).x;
                if ((!sim) && (gDepth < 1.0f))
                {
                    float gKey = ((0.62000000476837158203125f - gDepth) / 0.0030000000260770320892333984375f) + ambient_view.w;
                    float2 param_39 = centre.xy;
                    float param_40 = gKey;
                    bool param_41 = true;
                    float2 param_42 = ambient_frame.xy;
                    float3 hereG = lotPoint(param_39, param_40, param_41, param_42);
                    float _5419;
                    if (mapped)
                    {
                        float3 param_43 = hereG;
                        _5419 = 1.0f - indoors(param_43);
                    }
                    else
                    {
                        _5419 = 1.0f;
                    }
                    float gOutdoor = _5419;
                    if (gOutdoor > 0.0f)
                    {
                        float _5434;
                        if (mapped)
                        {
                            float3 param_44 = hereG;
                            _5434 = architecturalExposure(param_44);
                        }
                        else
                        {
                            _5434 = 1.0f;
                        }
                        float gSkyExposed = _5434;
                        float2 param_45 = hereG.xy;
                        float2 gLot = lotSource(param_45);
                        float gPixelScale = max(1.0f / (36.0f * max(ambient_view.z, 0.119999997317790985107421875f)), 0.00200000009499490261077880859375f);
                        float3 param_46 = B;
                        float3 param_47 = hereG;
                        float2 param_48 = gLot;
                        float param_49 = gPixelScale;
                        float param_50 = amount;
                        float param_51 = gOutdoor;
                        float param_52 = gSkyExposed;
                        bool param_53 = mapped;
                        bool param_54 = hasLiveFloraMap;
                        bool param_55 = true;
                        B_aut = applyAutumnGround(param_46, param_47, param_48, param_49, param_50, param_51, param_52, param_53, param_54, param_55);
                    }
                }
                result = (src + ((F_aut - F) * sp.w)) + ((B_aut - B) * (1.0f - sp.w));
            }
            else
            {
                float3 param_56 = src;
                float3 param_57 = here;
                float param_58 = autFallbackBase;
                float2 param_59 = lot;
                float param_60 = amount;
                float param_61 = outdoor;
                bool param_62 = sim;
                bool param_63 = mapped;
                bool param_64 = hasLiveFloraMap;
                float param_65;
                float3 _5511 = applyAutumnFoliage(param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63, param_64, param_65);
                folAct = param_65;
                result = _5511;
            }
            if ((!sim) && (folAct > 0.00999999977648258209228515625f))
            {
                lift = float4(clamp(folAct, 0.0f, 1.0f), 0.0f, 0.0f, 0.0f);
            }
        }
    }
    bool _5533 = (((frost > 0.0199999995529651641845703125f) && (skyExposed > 0.001000000047497451305389404296875f)) && (!sim)) && (!wall);
    bool _5540;
    if (_5533)
    {
        _5540 = ground || (green > 0.0500000007450580596923828125f);
    }
    else
    {
        _5540 = _5533;
    }
    if (_5540)
    {
        float2 param_66 = lot * 6.0f;
        float2 param_67 = (lot * 19.0f) + 7.099999904632568359375f.xx;
        float rime = smoothstep(0.37999999523162841796875f, 0.839999973773956298828125f, (valueNoise(param_66) * 0.550000011920928955078125f) + (valueNoise(param_67) * 0.449999988079071044921875f));
        float _5563;
        if (ground)
        {
            float2 param_68 = here.xy;
            bool param_69 = true;
            _5563 = 1.0f - (0.85000002384185791015625f * groundCoverAt(param_68, param_69).paved);
        }
        else
        {
            _5563 = green;
        }
        float mask = _5563;
        float3 param_70 = float3(0.7799999713897705078125f, 0.86000001430511474609375f, 0.949999988079071044921875f);
        float3 frostTint = srgbToLinear(param_70) * clamp(lum / 0.119999997317790985107421875f, 0.3499999940395355224609375f, 1.25f);
        result = lerp(result, frostTint, ((((frost * rime) * mask) * skyExposed) * (ground ? 0.300000011920928955078125f : 0.20000000298023223876953125f)).xxx);
    }
    if ((ambient_params.y < 0.00999999977648258209228515625f) && (skyExposed > 0.001000000047497451305389404296875f))
    {
        float overcastDim = (1.0f - (0.2199999988079071044921875f * clamp(ambient_clouds.x, 0.0f, 1.0f))) - (0.100000001490116119384765625f * clamp(ambient_weather.x, 0.0f, 1.0f));
        float wetDark = 1.0f - ((0.2199999988079071044921875f * clamp(ambient_weather.y, 0.0f, 1.0f)) * (ground ? 1.0f : 0.550000011920928955078125f));
        result *= lerp(1.0f, overcastDim * wetDark, skyExposed);
    }
    float3 _5638 = abs(result - src);
    if (all(bool3(_5638.x < 9.9999997473787516355514526367188e-05f.xxx.x, _5638.y < 9.9999997473787516355514526367188e-05f.xxx.y, _5638.z < 9.9999997473787516355514526367188e-05f.xxx.z)))
    {
        color = orig;
        return;
    }
    float3 param_71 = result;
    color = float4(litOutdoor(param_71), 1.0f);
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
