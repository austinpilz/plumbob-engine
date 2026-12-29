static const float2 _4194[4] = { float2(0.4199999868869781494140625f, 0.0f), float2(-0.4199999868869781494140625f, 0.0f), float2(0.0f, 0.4199999868869781494140625f), float2(0.0f, -0.4199999868869781494140625f) };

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

Texture2D<float4> indoorMap : register(t3, space2);
SamplerState _indoorMap_sampler : register(s3, space2);
Texture2D<float4> overheadMap : register(t4, space2);
SamplerState _overheadMap_sampler : register(s4, space2);
Texture2D<float4> voxelMap : register(t5, space2);
SamplerState _voxelMap_sampler : register(s5, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> sceneColorMap : register(t6, space2);
SamplerState _sceneColorMap_sampler : register(s6, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);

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

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _309;
    if ((orient & 1) == 0)
    {
        _309 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _309 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _309;
    int margin = int(ambient_frame.w + 0.5f);
    int _331;
    if (hTiles > 0)
    {
        _331 = hTiles + (2 * margin);
    }
    else
    {
        _331 = size.x;
    }
    return _331;
}

int indoorStories(int2 size, int bandH)
{
    int _348;
    if (size.x <= 1)
    {
        _348 = 2;
    }
    else
    {
        _348 = max(1, (size.y / (2 * bandH)));
    }
    return _348;
}

int indoorStories()
{
    uint _368_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _368_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _401 = width <= 1;
    bool _408;
    if (!_401)
    {
        _408 = at.x < 0;
    }
    else
    {
        _408 = _401;
    }
    bool _415;
    if (!_408)
    {
        _415 = at.y < 0;
    }
    else
    {
        _415 = _408;
    }
    bool _423;
    if (!_415)
    {
        _423 = at.x >= width;
    }
    else
    {
        _423 = _415;
    }
    bool _431;
    if (!_423)
    {
        _431 = at.y >= bandH;
    }
    else
    {
        _431 = _423;
    }
    if (_431)
    {
        return int4(0, 0, 0, 0);
    }
    return int4((indoorMap.Load(int3(int2(at.x, at.y + (row * bandH)), 0)) * 255.0f) + 0.5f.xxxx);
}

int4 indoorCell(int2 at, int row)
{
    uint _458_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _458_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _464 = row < 0;
    bool _475;
    if (!_464)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _475 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _475 = _464;
    }
    if (_475)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

int structureDistance(int4 ground)
{
    return ground.w >> 4;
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
    uint _665_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _665_dummy_parameter));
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

bool hasFloorSlabAt(int4 data, float2 localU)
{
    if (data.y == 0)
    {
        return false;
    }
    int part = data.z & 7;
    if (part == 0)
    {
        return true;
    }
    float2 _2377;
    if (part == 1)
    {
        _2377 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2383;
        if (part == 2)
        {
            _2383 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2389 = (part == 3).xx;
            _2383 = float2(_2389.x ? (-1.0f).xx.x : 1.0f.xx.x, _2389.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2377 = _2383;
    }
    float2 toward = _2377;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float floorHeight(int code, int row, float fallback)
{
    float _693;
    if (code == 0)
    {
        _693 = fallback;
    }
    else
    {
        _693 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _693;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _735 = size.x <= 0.0f;
    bool _742;
    if (!_735)
    {
        _742 = size.y <= 0.0f;
    }
    else
    {
        _742 = _735;
    }
    if (_742)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _755;
    if (orientation == 1)
    {
        _755 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _769;
        if (orientation == 2)
        {
            _769 = size - _point;
        }
        else
        {
            float2 _778;
            if (orientation == 3)
            {
                _778 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _778 = _point;
            }
            _769 = _778;
        }
        _755 = _769;
    }
    float2 source = _755;
    uint _798_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _798_dummy_parameter));
    bool _805 = mapSize.y >= (mapSize.x * 2);
    bool _811;
    if (_805)
    {
        _811 = mapSize.x > 1;
    }
    else
    {
        _811 = _805;
    }
    int2 _812;
    if (_811)
    {
        _812 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _812 = mapSize;
    }
    int2 baseSize = _812;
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

int cellRoom(int4 data, float2 localU)
{
    int room = data.x >> 1;
    int part = data.z & 7;
    if ((room == 0) || (part == 0))
    {
        return room;
    }
    float2 _556;
    if (part == 1)
    {
        _556 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _565;
        if (part == 2)
        {
            _565 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _575 = (part == 3).xx;
            _565 = float2(_575.x ? (-1.0f).xx.x : 1.0f.xx.x, _575.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _556 = _565;
    }
    float2 toward = _556;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _204;
    if (terrain)
    {
        _204 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _204 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _204;
    float _228;
    if (terrain)
    {
        _228 = key;
    }
    else
    {
        _228 = key - (0.800000011920928955078125f * h);
    }
    float s = _228;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

bool trySampleVisibleAlbedo(float3 q, bool allowGround, out float3 outAlb)
{
    outAlb = 0.0f.xxx;
    float3 param = q;
    float2 sc = sceneOf(param);
    float2 px = floor(ambient_view.xy + (sc * ambient_view.z)) + 0.5f.xx;
    bool _3762 = any(bool2(px.x < 0.0f.xx.x, px.y < 0.0f.xx.y));
    bool _3771;
    if (!_3762)
    {
        _3771 = px.x >= ambient_extent.x;
    }
    else
    {
        _3771 = _3762;
    }
    bool _3780;
    if (!_3771)
    {
        _3780 = px.y >= ambient_extent.y;
    }
    else
    {
        _3780 = _3771;
    }
    if (_3780)
    {
        return false;
    }
    int2 ip = int2(px);
    float expKey = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    float d = depthMap.Load(int3(ip, 0)).x;
    if (d < 1.0f)
    {
        float obsKey = (0.62000000476837158203125f - d) / 0.0030000000260770320892333984375f;
        if (abs(obsKey - expKey) > 0.60000002384185791015625f)
        {
            return false;
        }
        float4 s = sceneColorMap.Load(int3(ip, 0));
        if (s.w < 0.0500000007450580596923828125f)
        {
            return false;
        }
        outAlb = clamp(s.xyz, 0.039999999105930328369140625f.xxx, 0.86000001430511474609375f.xxx);
        return true;
    }
    if (!allowGround)
    {
        return false;
    }
    float g = groundMap.Load(int3(ip, 0)).x;
    if (g >= 1.0f)
    {
        return false;
    }
    float2 param_1 = sc;
    float param_2 = ((0.62000000476837158203125f - g) / 0.0030000000260770320892333984375f) + ambient_view.w;
    bool param_3 = true;
    float2 param_4 = ambient_frame.xy;
    float3 gl = lotPoint(param_1, param_2, param_3, param_4);
    if (abs(((gl.x + gl.y) + (0.800000011920928955078125f * gl.z)) - expKey) > 0.5f)
    {
        return false;
    }
    float4 s_1 = sceneColorMap.Load(int3(ip, 0));
    if (s_1.w < 0.0500000007450580596923828125f)
    {
        return false;
    }
    outAlb = clamp(s_1.xyz, 0.039999999105930328369140625f.xxx, 0.86000001430511474609375f.xxx);
    return true;
}

int effectiveRoomAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = row;
    int4 param_2 = indoorCell(param, param_1);
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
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

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

bool clearSegment(int4 ground, float2 delta)
{
    int4 param = ground;
    return (max(abs(delta.x), abs(delta.y)) + 1.0099999904632568359375f) < float(structureDistance(param));
}

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _592 = ground.y == 0;
    bool _600;
    if (!_592)
    {
        _600 = (ground.w & 2) == 0;
    }
    else
    {
        _600 = _592;
    }
    if (_600)
    {
        return 0;
    }
    int4 _606;
    if (row == 0)
    {
        _606 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _606 = indoorCell(param, param_1);
    }
    int4 param_2 = _606;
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

float3 bounceWallRay(float3 here)
{
    float3 sun = ambient_sunLot.xyz;
    float across = length(sun.xy);
    if (across < 0.001000000047497451305389404296875f)
    {
        return float3(1.0f, 0.0f, 0.0f);
    }
    uint _2759_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _2759_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int2 param_1 = maskTexSize;
    int param_2 = maskBandH;
    int stories = indoorStories(param_1, param_2);
    float2 direction = sun.xy / across.xx;
    float rise = sun.z / across;
    float2 start = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(start));
    int2 stepDir = int2(sign(direction));
    float2 safeDir = direction + (float2(bool2(direction.x == 0.0f.xx.x, direction.y == 0.0f.xx.y)) * 9.9999997473787516355514526367188e-06f);
    float2 delta = abs(1.0f.xx / safeDir);
    float2 next = ((float2(cell) + max(float2(stepDir), 0.0f.xx)) - start) / safeDir;
    float maxReachH = min((ambient_sunLot.w * across) + 0.25f, 16.0f);
    float vis = 1.0f;
    float winHit = 0.0f;
    float exitT = 0.0f;
    int2 param_3 = cell;
    int param_4 = 0;
    int param_5 = maskTexSize.x;
    int param_6 = maskBandH;
    int4 cellData = indoorData(param_3, param_4, param_5, param_6);
    int4 param_7 = cellData;
    float2 param_8 = direction * maxReachH;
    if (clearSegment(param_7, param_8))
    {
        return float3(1.0f, 0.0f, 0.0f);
    }
    float _2923;
    int2 _2948;
    float _2985;
    float2 _3023;
    float _3084;
    float _3144;
    for (int i = 0; i < 24; i++)
    {
        bool _2863 = cell.x < 0;
        bool _2869;
        if (_2863)
        {
            _2869 = stepDir.x <= 0;
        }
        else
        {
            _2869 = _2863;
        }
        bool _2884;
        if (!_2869)
        {
            bool _2877 = cell.x >= maskTexSize.x;
            bool _2883;
            if (_2877)
            {
                _2883 = stepDir.x >= 0;
            }
            else
            {
                _2883 = _2877;
            }
            _2884 = _2883;
        }
        else
        {
            _2884 = _2869;
        }
        bool _2897;
        if (!_2884)
        {
            bool _2890 = cell.y < 0;
            bool _2896;
            if (_2890)
            {
                _2896 = stepDir.y <= 0;
            }
            else
            {
                _2896 = _2890;
            }
            _2897 = _2896;
        }
        else
        {
            _2897 = _2884;
        }
        bool _2911;
        if (!_2897)
        {
            bool _2904 = cell.y >= maskBandH;
            bool _2910;
            if (_2904)
            {
                _2910 = stepDir.y >= 0;
            }
            else
            {
                _2910 = _2904;
            }
            _2911 = _2910;
        }
        else
        {
            _2911 = _2897;
        }
        if (_2911)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _2923 = next.x;
        }
        else
        {
            _2923 = next.y;
        }
        float t = _2923;
        if (t > maxReachH)
        {
            break;
        }
        float zCross = here.z + (t * rise);
        if (alongX)
        {
            _2948 = int2(stepDir.x, 0);
        }
        else
        {
            _2948 = int2(0, stepDir.y);
        }
        int2 to = cell + _2948;
        int2 param_9 = to;
        int param_10 = 0;
        int param_11 = maskTexSize.x;
        int param_12 = maskBandH;
        int4 toData = indoorData(param_9, param_10, param_11, param_12);
        int cellCode0 = cellData.y;
        int toCode0 = toData.y;
        if ((cellCode0 | toCode0) != 0)
        {
            if (cellCode0 != 0)
            {
                _2985 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            }
            else
            {
                _2985 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
            }
            float base0 = _2985;
            int wRow = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _3023 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _3023 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _3023;
            int2 param_13 = cell;
            int4 param_14 = cellData;
            int param_15 = wRow;
            float2 param_16 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            int rA = rayRoom(param_13, param_14, param_15, param_16);
            int2 param_17 = to;
            int4 param_18 = toData;
            int param_19 = wRow;
            float2 param_20 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int rB = rayRoom(param_17, param_18, param_19, param_20);
            bool _3070 = rA != rB;
            bool _3078;
            if (_3070)
            {
                _3078 = (rA > 0) || (rB > 0);
            }
            else
            {
                _3078 = _3070;
            }
            if (_3078)
            {
                if (wRow == 0)
                {
                    _3084 = base0;
                }
                else
                {
                    int2 param_21 = to;
                    int param_22 = wRow;
                    float param_23 = base0 + (float(wRow) * 2.9500000476837158203125f);
                    int2 param_24 = cell;
                    int param_25 = wRow;
                    float param_26 = floorAt(param_21, param_22, param_23);
                    _3084 = floorAt(param_24, param_25, param_26);
                }
                float winFloor = _3084;
                float wallTop = winFloor + 2.9500000476837158203125f;
                if ((here.z < (wallTop - 0.119999997317790985107421875f)) && (zCross < wallTop))
                {
                    float winOpen = 0.0f;
                    int2 param_27 = cell;
                    int2 param_28 = to;
                    int param_29 = wRow;
                    int2 param_30 = maskTexSize;
                    int param_31 = maskBandH;
                    int param_32 = stories;
                    if (windowEdge(param_27, param_28, param_29, param_30, param_31, param_32))
                    {
                        float relH = zCross - winFloor;
                        if (alongX)
                        {
                            _3144 = crossing.y;
                        }
                        else
                        {
                            _3144 = crossing.x;
                        }
                        float along = frac(_3144);
                        winOpen = ((smoothstep(0.62999999523162841796875f, 0.829999983310699462890625f, relH) * (1.0f - smoothstep(2.269999980926513671875f, 2.4700000286102294921875f, relH))) * smoothstep(0.0599999986588954925537109375f, 0.180000007152557373046875f, along)) * smoothstep(0.0599999986588954925537109375f, 0.180000007152557373046875f, 1.0f - along);
                    }
                    vis = min(vis, winOpen);
                    winHit = max(winHit, winOpen);
                    if (rB == 0)
                    {
                        exitT = max(exitT, t);
                    }
                    if (vis <= 0.0199999995529651641845703125f)
                    {
                        break;
                    }
                }
            }
        }
        cell = to;
        cellData = toData;
        if (alongX)
        {
            next.x += delta.x;
        }
        else
        {
            next.y += delta.y;
        }
    }
    return float3(vis, winHit * vis, exitT / across);
}

float canopyBlockedTexel(int4 data, int slabMask16, bool hasBand1, float canopyClearZ, float qPrevZ, float qZ, float pen, float smoothRoofTop)
{
    bool _888 = data.w == 0;
    bool _896;
    if (!_888)
    {
        _896 = data.w == 255;
    }
    else
    {
        _896 = _888;
    }
    if (_896)
    {
        return 0.0f;
    }
    bool hasCeil1 = (data.x & 32) != 0;
    bool hasAnyUpper = (data.x & 64) != 0;
    bool _915 = (!hasCeil1) && (!hasAnyUpper);
    bool _921;
    if (_915)
    {
        _921 = data.w <= 1;
    }
    else
    {
        _921 = _915;
    }
    if (_921)
    {
        return 0.0f;
    }
    float qBase = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    float prevRel = qPrevZ - qBase;
    float curRel = qZ - qBase;
    float topScale = hasBand1 ? 4.0f : 8.0f;
    float _951;
    if (data.w >= 2)
    {
        float _956;
        if (smoothRoofTop >= 0.0f)
        {
            _956 = smoothRoofTop;
        }
        else
        {
            _956 = float(data.w - 2) / topScale;
        }
        _951 = _956;
    }
    else
    {
        _951 = -1.0f;
    }
    float canopyTop = _951;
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
    int _1034;
    if (hasBand1)
    {
        _1034 = slabMask16 & 65534;
    }
    else
    {
        int _1042;
        if (hasAnyUpper)
        {
            _1042 = (data.x & 28) | 2;
        }
        else
        {
            _1042 = 0;
        }
        _1034 = _1042;
    }
    int upperBits = _1034;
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
        float _1151;
        if (hasCeil1 || hasAnyUpper)
        {
            _1151 = min(roofStories, float(topUpperStory));
        }
        else
        {
            _1151 = roofStories;
        }
        float eaveStories = _1151;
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
    float2 _1222;
    if (orientation == 1)
    {
        _1222 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1236;
        if (orientation == 2)
        {
            _1236 = size - _point;
        }
        else
        {
            float2 _1245;
            if (orientation == 3)
            {
                _1245 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1245 = _point;
            }
            _1236 = _1245;
        }
        _1222 = _1236;
    }
    float2 source = _1222;
    bool _1263 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1271;
    if (!_1263)
    {
        _1271 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1271 = _1263;
    }
    if (_1271)
    {
        return 0.0f;
    }
    uint _1278_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1278_dummy_parameter));
    bool _1285 = mapSize.y >= (mapSize.x * 2);
    bool _1291;
    if (_1285)
    {
        _1291 = mapSize.x > 1;
    }
    else
    {
        _1291 = _1285;
    }
    bool hasBand1 = _1291;
    int2 _1294;
    if (hasBand1)
    {
        _1294 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1294 = mapSize;
    }
    int2 baseSize = _1294;
    float2 fPos = (source * (float2(baseSize) / max(size, 1.0f.xx))) - 0.5f.xx;
    int2 i0 = int2(floor(fPos));
    float2 f = frac(fPos);
    int2 maxIdx = baseSize - int2(1, 1);
    int2 p00 = clamp(i0, int2(0, 0), maxIdx);
    int2 p10 = clamp(i0 + int2(1, 0), int2(0, 0), maxIdx);
    int2 p01 = clamp(i0 + int2(0, 1), int2(0, 0), maxIdx);
    int2 p11 = clamp(i0 + int2(1, 1), int2(0, 0), maxIdx);
    int4 c00 = int4((overheadMap.Load(int3(p00, 0)) * 255.0f) + 0.5f.xxxx);
    bool _1361 = (c00.x & 128) != 0;
    bool _1367;
    if (_1361)
    {
        _1367 = all(bool2(i0.x >= int2(0, 0).x, i0.y >= int2(0, 0).y));
    }
    else
    {
        _1367 = _1361;
    }
    bool homogeneous = _1367;
    bool _1376;
    if (homogeneous)
    {
        _1376 = (c00.x & 96) == 0;
    }
    else
    {
        _1376 = homogeneous;
    }
    bool _1382;
    if (_1376)
    {
        _1382 = c00.w <= 1;
    }
    else
    {
        _1382 = _1376;
    }
    if (_1382)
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
    bool _1456 = c00.w != 0;
    bool _1462;
    if (_1456)
    {
        _1462 = c00.w != 255;
    }
    else
    {
        _1462 = _1456;
    }
    bool v00 = _1462;
    bool _1466 = c10.w != 0;
    bool _1472;
    if (_1466)
    {
        _1472 = c10.w != 255;
    }
    else
    {
        _1472 = _1466;
    }
    bool v10 = _1472;
    bool _1476 = c01.w != 0;
    bool _1482;
    if (_1476)
    {
        _1482 = c01.w != 255;
    }
    else
    {
        _1482 = _1476;
    }
    bool v01 = _1482;
    bool _1486 = c11.w != 0;
    bool _1492;
    if (_1486)
    {
        _1492 = c11.w != 255;
    }
    else
    {
        _1492 = _1486;
    }
    bool v11 = _1492;
    if ((((!v00) && (!v10)) && (!v01)) && (!v11))
    {
        return 0.0f;
    }
    float _1509;
    if (v00)
    {
        _1509 = float(((c00.y * 256) + c00.z) - 32768) / 256.0f;
    }
    else
    {
        float _1523;
        if (v10)
        {
            _1523 = float(((c10.y * 256) + c10.z) - 32768) / 256.0f;
        }
        else
        {
            float _1537;
            if (v01)
            {
                _1537 = float(((c01.y * 256) + c01.z) - 32768) / 256.0f;
            }
            else
            {
                _1537 = float(((c11.y * 256) + c11.z) - 32768) / 256.0f;
            }
            _1523 = _1537;
        }
        _1509 = _1523;
    }
    float refBase = _1509;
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
                bool _1991 = c00.w >= 2;
                bool _1997;
                if (_1991)
                {
                    _1997 = c00.w != 255;
                }
                else
                {
                    _1997 = _1991;
                }
                int4 _1998;
                if (_1997)
                {
                    _1998 = c00;
                }
                else
                {
                    bool _2005 = c10.w >= 2;
                    bool _2011;
                    if (_2005)
                    {
                        _2011 = c10.w != 255;
                    }
                    else
                    {
                        _2011 = _2005;
                    }
                    int4 _2012;
                    if (_2011)
                    {
                        _2012 = c10;
                    }
                    else
                    {
                        bool _2019 = c01.w >= 2;
                        bool _2025;
                        if (_2019)
                        {
                            _2025 = c01.w != 255;
                        }
                        else
                        {
                            _2025 = _2019;
                        }
                        bool4 _2029 = _2025.xxxx;
                        _2012 = int4(_2029.x ? c01.x : c11.x, _2029.y ? c01.y : c11.y, _2029.z ? c01.z : c11.z, _2029.w ? c01.w : c11.w);
                    }
                    _1998 = _2012;
                }
                int4 cRef = _1998;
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
    bool _2116;
    if (hasBand1)
    {
        _2116 = (rUnion & 64) != 0;
    }
    else
    {
        _2116 = hasBand1;
    }
    if (_2116)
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
    float _2220;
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
        _2220 = canopyBlockedTexel(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    }
    else
    {
        _2220 = 0.0f;
    }
    float b00 = _2220;
    float _2252;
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
        _2252 = canopyBlockedTexel(param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23);
    }
    else
    {
        _2252 = 0.0f;
    }
    float b10 = _2252;
    float _2283;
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
        _2283 = canopyBlockedTexel(param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31);
    }
    else
    {
        _2283 = 0.0f;
    }
    float b01 = _2283;
    float _2314;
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
        _2314 = canopyBlockedTexel(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39);
    }
    else
    {
        _2314 = 0.0f;
    }
    float b11 = _2314;
    return max(roofOcc, lerp(lerp(b00, b10, f.x), lerp(b01, b11, f.x), f.y));
}

float sampleHullFast(float2 op, float key, int yOffset, int2 sliceMax)
{
    int2 c = clamp(int2(floor(op)), int2(0, 0), sliceMax);
    int4 r = int4((voxelMap.Load(int3(int2(c.x, c.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int f = (r.x * 256) + r.y;
    if (f == 0)
    {
        return 0.0f;
    }
    float fk = (float(f) / 256.0f) - 16.0f;
    float bk = (float((r.z * 256) + r.w) / 256.0f) - 16.0f;
    return smoothstep(-0.20000000298023223876953125f, 0.039999999105930328369140625f, fk - key) * smoothstep(-0.20000000298023223876953125f, 0.039999999105930328369140625f, key - bk);
}

float hullOccFast(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz)
{
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _2616 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _2626;
    if (!_2616)
    {
        _2626 = op0.x >= float(oSize.x);
    }
    else
    {
        _2626 = _2616;
    }
    bool _2635;
    if (!_2626)
    {
        _2635 = op0.y >= float(halfH);
    }
    else
    {
        _2635 = _2626;
    }
    if (_2635)
    {
        return 0.0f;
    }
    float2 param = op0;
    float param_1 = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    int param_2 = 0;
    int2 param_3 = sliceMax;
    float in0 = sampleHullFast(param, param_1, param_2, param_3);
    if (in0 <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - q.y, q.x, q.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _2698 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _2708;
    if (!_2698)
    {
        _2708 = op1.x >= float(oSize.x);
    }
    else
    {
        _2708 = _2698;
    }
    bool _2717;
    if (!_2708)
    {
        _2717 = op1.y >= float(halfH);
    }
    else
    {
        _2717 = _2708;
    }
    if (_2717)
    {
        return 0.0f;
    }
    float2 param_4 = op1;
    float param_5 = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    int param_6 = halfH;
    int2 param_7 = sliceMax;
    return min(in0, sampleHullFast(param_4, param_5, param_6, param_7));
}

float fastSunVis(float3 here, float startT, int2 vSize, bool hasVoxels, int vHalfH, float vTopMarginHalf, int2 vSliceMax, float2 sLotSz)
{
    uint _3224_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _3224_dummy_parameter)));
    float maxT = min(ambient_sunLot.w, 12.0f);
    if (maxT <= (startT + 0.0500000007450580596923828125f))
    {
        return 1.0f;
    }
    float lit = 1.0f;
    float3 qPrev = here + (ambient_sunLot.xyz * startT);
    for (int i = 1; i <= 12; i++)
    {
        float t = lerp(startT, maxT, float(i) / 12.0f);
        float3 q = here + (ambient_sunLot.xyz * t);
        float2 param = q.xy;
        float param_1 = here.z + 0.25f;
        float param_2 = qPrev.z;
        float param_3 = q.z;
        float param_4 = (0.07999999821186065673828125f * t) + 0.0599999986588954925537109375f;
        float canopy = canopyOcclusionAt(param, param_1, param_2, param_3, param_4);
        lit = min(lit, 1.0f - canopy);
        if (lit <= 0.0199999995529651641845703125f)
        {
            return 0.0f;
        }
        if (hasVoxels)
        {
            float3 param_5 = q;
            int2 param_6 = vSize;
            int param_7 = vHalfH;
            float param_8 = vTopMarginHalf;
            int2 param_9 = vSliceMax;
            float2 param_10 = sLotSz;
            float hOcc = hullOccFast(param_5, param_6, param_7, param_8, param_9, param_10);
            lit = min(lit, 1.0f - hOcc);
        }
        else
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _3333 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _3342;
            if (_3333)
            {
                float2 _3339 = gridSize - 1.0f.xx;
                _3342 = all(bool2(texel.x <= _3339.x, texel.y <= _3339.y));
            }
            else
            {
                _3342 = _3333;
            }
            if (_3342)
            {
                float top = (0.5f - heightMap.Load(int3(int2(floor(texel)), 0)).x) * 128.0f;
                lit = min(lit, 1.0f - clamp(((top - q.z) - 0.119999997317790985107421875f) / ((0.119999997317790985107421875f * t) + 0.1500000059604644775390625f), 0.0f, 1.0f));
            }
        }
        if (lit <= 0.0199999995529651641845703125f)
        {
            return 0.0f;
        }
        qPrev = q;
    }
    return lit;
}

float lampRoomVis(float3 here, float3 lampLot)
{
    float2 start = here.xy + ambient_frame.w.xx;
    float2 end = lampLot.xy + ambient_frame.w.xx;
    float2 deltaXY = end - start;
    float distXY = length(deltaXY);
    if (distXY < 0.119999997317790985107421875f)
    {
        return 1.0f;
    }
    uint _3410_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _3410_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int2 param_1 = maskTexSize;
    int param_2 = maskBandH;
    int stories = indoorStories(param_1, param_2);
    float2 direction = deltaXY / distXY.xx;
    float rise = (lampLot.z - here.z) / distXY;
    int2 cell = int2(floor(start));
    int2 stepDir = int2(sign(direction));
    float2 safeDir = direction + (float2(bool2(direction.x == 0.0f.xx.x, direction.y == 0.0f.xx.y)) * 9.9999997473787516355514526367188e-06f);
    float2 stepDelta = abs(1.0f.xx / safeDir);
    float2 next = ((float2(cell) + max(float2(stepDir), 0.0f.xx)) - start) / safeDir;
    float maxT = distXY - 0.0599999986588954925537109375f;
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
    float _3558;
    int2 _3576;
    float _3617;
    float2 _3662;
    for (int i = 0; i < 14; i++)
    {
        bool _3498 = cell.x < 0;
        bool _3504;
        if (_3498)
        {
            _3504 = stepDir.x <= 0;
        }
        else
        {
            _3504 = _3498;
        }
        bool _3519;
        if (!_3504)
        {
            bool _3512 = cell.x >= maskTexSize.x;
            bool _3518;
            if (_3512)
            {
                _3518 = stepDir.x >= 0;
            }
            else
            {
                _3518 = _3512;
            }
            _3519 = _3518;
        }
        else
        {
            _3519 = _3504;
        }
        bool _3532;
        if (!_3519)
        {
            bool _3525 = cell.y < 0;
            bool _3531;
            if (_3525)
            {
                _3531 = stepDir.y <= 0;
            }
            else
            {
                _3531 = _3525;
            }
            _3532 = _3531;
        }
        else
        {
            _3532 = _3519;
        }
        bool _3546;
        if (!_3532)
        {
            bool _3539 = cell.y >= maskBandH;
            bool _3545;
            if (_3539)
            {
                _3545 = stepDir.y >= 0;
            }
            else
            {
                _3545 = _3539;
            }
            _3546 = _3545;
        }
        else
        {
            _3546 = _3532;
        }
        if (_3546)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _3558 = next.x;
        }
        else
        {
            _3558 = next.y;
        }
        float t = _3558;
        if (t > maxT)
        {
            break;
        }
        if (alongX)
        {
            _3576 = int2(stepDir.x, 0);
        }
        else
        {
            _3576 = int2(0, stepDir.y);
        }
        int2 to = cell + _3576;
        int2 param_9 = to;
        int param_10 = 0;
        int param_11 = maskTexSize.x;
        int param_12 = maskBandH;
        int4 toData = indoorData(param_9, param_10, param_11, param_12);
        if (t > 0.039999999105930328369140625f)
        {
            int c0 = cellData.y;
            int n0 = toData.y;
            if ((c0 | n0) != 0)
            {
                if (c0 != 0)
                {
                    _3617 = ambient_contact.w + (float(c0 - 1) / 8.0f);
                }
                else
                {
                    _3617 = ambient_contact.w + (float(n0 - 1) / 8.0f);
                }
                float base0 = _3617;
                float zCross = here.z + (t * rise);
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _3662 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _3662 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _3662;
                int2 param_13 = cell;
                int4 param_14 = cellData;
                int param_15 = row;
                float2 param_16 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                int rA = rayRoom(param_13, param_14, param_15, param_16);
                int2 param_17 = to;
                int4 param_18 = toData;
                int param_19 = row;
                float2 param_20 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                int rB = rayRoom(param_17, param_18, param_19, param_20);
                bool _3709 = rA != rB;
                bool _3717;
                if (_3709)
                {
                    _3717 = (rA > 0) || (rB > 0);
                }
                else
                {
                    _3717 = _3709;
                }
                if (_3717)
                {
                    return 0.0f;
                }
            }
        }
        cell = to;
        cellData = toData;
        if (alongX)
        {
            next.x += stepDelta.x;
        }
        else
        {
            next.y += stepDelta.y;
        }
    }
    return 1.0f;
}

void frag_main()
{
    int2 frag = int2(gl_FragCoord.xy);
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _3920;
    if ((orient & 1) == 0)
    {
        _3920 = ambient_drift.zw;
    }
    else
    {
        _3920 = ambient_drift.wz;
    }
    float2 camLotSz = max(_3920, 1.0f.xx);
    int sliceW = clamp(int((camLotSz.x * 4.0f) + 0.5f), 16, 512);
    int sliceH = clamp(int((camLotSz.y * 4.0f) + 0.5f), 16, 512);
    int stories = clamp(indoorStories(), 1, 16);
    int cols = min(stories, 4);
    int colIdx = frag.x / sliceW;
    int rowIdx = frag.y / sliceH;
    int levelRow = (rowIdx * 4) + colIdx;
    if ((colIdx >= cols) || (levelRow >= stories))
    {
        color = 0.0f.xxxx;
        return;
    }
    int lx = frag.x - (colIdx * sliceW);
    int ly = frag.y - (rowIdx * sliceH);
    float2 lotXY = (float2(float(lx) + 0.5f, float(ly) + 0.5f) / float2(float(sliceW), float(sliceH))) * camLotSz;
    float2 cellAt = lotXY + ambient_frame.w.xx;
    int2 cell = int2(floor(cellAt));
    float2 localU = cellAt - float2(cell);
    int2 param = cell;
    int param_1 = levelRow;
    int4 cellData = indoorCell(param, param_1);
    int4 param_2 = cellData;
    bool clearFloor = structureDistance(param_2) >= 2;
    int _4039;
    if (clearFloor)
    {
        _4039 = 0;
    }
    else
    {
        int2 param_3 = cell;
        int param_4 = 3;
        int param_5 = levelRow;
        _4039 = maskCatAt(param_3, param_4, param_5);
    }
    int wallEdges = _4039;
    bool _4051 = levelRow > 0;
    bool _4060;
    if (_4051)
    {
        int4 param_6 = cellData;
        float2 param_7 = localU;
        _4060 = !hasFloorSlabAt(param_6, param_7);
    }
    else
    {
        _4060 = _4051;
    }
    if (_4060 && (wallEdges == 0))
    {
        color = 0.0f.xxxx;
        return;
    }
    float _4071;
    if (cellData.y != 0)
    {
        int param_8 = cellData.y;
        int param_9 = levelRow;
        float param_10 = 0.0f;
        _4071 = floorHeight(param_8, param_9, param_10);
    }
    else
    {
        float _4084;
        if (levelRow == 0)
        {
            float2 param_11 = lotXY;
            float param_12 = ambient_contact.w;
            _4084 = terrainBaseClamped(param_11, param_12);
        }
        else
        {
            float2 param_13 = lotXY;
            float param_14 = ambient_contact.w;
            int2 param_15 = cell;
            int param_16 = 0;
            float param_17 = terrainBaseClamped(param_13, param_14);
            _4084 = floorAt(param_15, param_16, param_17) + (float(levelRow) * 2.9500000476837158203125f);
        }
        _4071 = _4084;
    }
    float floorZ = _4071;
    float3 here = float3(lotXY, floorZ + 0.039999999105930328369140625f);
    int4 param_18 = cellData;
    float2 param_19 = localU;
    int roomHere = cellRoom(param_18, param_19);
    bool inside = roomHere > 0;
    float3 surfAlb = 0.0f.xxx;
    float albW = 0.0f;
    float3 param_20 = here;
    bool param_21 = levelRow == 0;
    float3 param_22;
    bool _4136 = trySampleVisibleAlbedo(param_20, param_21, param_22);
    float3 candAlb = param_22;
    if (_4136)
    {
        surfAlb += (candAlb * 1.39999997615814208984375f);
        albW += 1.39999997615814208984375f;
    }
    bool _4148 = wallEdges != 0;
    bool _4163;
    if (_4148)
    {
        float3 param_23 = float3(lotXY, floorZ + 0.89999997615814208984375f);
        bool param_24 = false;
        float3 param_25;
        bool _4161 = trySampleVisibleAlbedo(param_23, param_24, param_25);
        candAlb = param_25;
        _4163 = _4161;
    }
    else
    {
        _4163 = _4148;
    }
    if (_4163)
    {
        surfAlb += (candAlb * 0.89999997615814208984375f);
        albW += 0.89999997615814208984375f;
    }
    if (albW < 0.5f)
    {
        float3 param_31;
        for (int k = 0; k < 4; k++)
        {
            float2 qXY = clamp(lotXY + _4194[k], 0.0500000007450580596923828125f.xx, camLotSz - 0.0500000007450580596923828125f.xx);
            float2 qAt = qXY + ambient_frame.w.xx;
            int2 qCell = int2(floor(qAt));
            bool _4216 = !clearFloor;
            bool _4231;
            if (_4216)
            {
                int2 param_26 = qCell;
                int param_27 = levelRow;
                float2 param_28 = qAt - float2(qCell);
                _4231 = effectiveRoomAt(param_26, param_27, param_28) != roomHere;
            }
            else
            {
                _4231 = _4216;
            }
            if (_4231)
            {
                continue;
            }
            float3 param_29 = float3(qXY, floorZ + 0.039999999105930328369140625f);
            bool param_30 = levelRow == 0;
            bool _4246 = trySampleVisibleAlbedo(param_29, param_30, param_31);
            candAlb = param_31;
            if (_4246)
            {
                surfAlb += candAlb;
                albW += 1.0f;
            }
        }
    }
    float3 _4259;
    if (inside)
    {
        _4259 = float3(0.4600000083446502685546875f, 0.4099999964237213134765625f, 0.36000001430511474609375f);
    }
    else
    {
        bool3 _4274 = (ambient_skyExtra.x > 0.5f).xxx;
        _4259 = float3(_4274.x ? float3(0.7599999904632568359375f, 0.800000011920928955078125f, 0.86000001430511474609375f).x : float3(0.319999992847442626953125f, 0.36000001430511474609375f, 0.2800000011920928955078125f).x, _4274.y ? float3(0.7599999904632568359375f, 0.800000011920928955078125f, 0.86000001430511474609375f).y : float3(0.319999992847442626953125f, 0.36000001430511474609375f, 0.2800000011920928955078125f).y, _4274.z ? float3(0.7599999904632568359375f, 0.800000011920928955078125f, 0.86000001430511474609375f).z : float3(0.319999992847442626953125f, 0.36000001430511474609375f, 0.2800000011920928955078125f).z);
    }
    float3 fallbackAlb = _4259;
    float3 _4279;
    if (albW > 0.00999999977648258209228515625f)
    {
        _4279 = surfAlb / albW.xxx;
    }
    else
    {
        _4279 = fallbackAlb;
    }
    surfAlb = _4279;
    if (!inside)
    {
        float outLum = dot(surfAlb, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
        surfAlb = lerp(surfAlb, outLum.xxx, 0.4199999868869781494140625f.xxx);
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _4321;
    if (ambient_tone.w >= 0.0f)
    {
        _4321 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _4321 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _4321;
    float param_32 = dayProgress;
    float3 param_33;
    float3 param_34;
    float3 param_35;
    dayPalette(param_32, param_33, param_34, param_35);
    float3 warmSun = param_33;
    float3 coolShade = param_34;
    float3 dayWindowColor = param_35;
    warmSun /= max(dot(warmSun, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 9.9999997473787516355514526367188e-05f).xxx;
    dayWindowColor /= max(dot(dayWindowColor, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 9.9999997473787516355514526367188e-05f).xxx;
    uint _4360_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _4360_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _4367;
    if (hasVoxels)
    {
        int2 param_36 = vSize;
        _4367 = voxelAoRows(param_36);
    }
    else
    {
        _4367 = 1;
    }
    int vAoRows = _4367;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 sLotSz = max(ambient_drift.zw, 1.0f.xx);
    float3 directIrr = 0.0f.xxx;
    if ((ambient_params.z > 0.001000000047497451305389404296875f) && (nightFactor < 0.959999978542327880859375f))
    {
        float3 param_37 = here;
        float3 wRay = bounceWallRay(param_37);
        bool _4415 = wRay.x > 0.0199999995529651641845703125f;
        bool _4422;
        if (!_4415)
        {
            _4422 = wRay.y > 0.0199999995529651641845703125f;
        }
        else
        {
            _4422 = _4415;
        }
        if (_4422)
        {
            float _4427;
            if (inside)
            {
                _4427 = max(0.75f, wRay.z + 1.10000002384185791015625f);
            }
            else
            {
                _4427 = 0.14000000059604644775390625f;
            }
            float startT = _4427;
            float3 param_38 = here;
            float param_39 = startT;
            int2 param_40 = vSize;
            bool param_41 = hasVoxels;
            int param_42 = vHalfH;
            float param_43 = vTopMarginHalf;
            int2 param_44 = vSliceMax;
            float2 param_45 = sLotSz;
            float sunVis = fastSunVis(param_38, param_39, param_40, param_41, param_42, param_43, param_44, param_45);
            float dayAmt = (1.0f - nightFactor) * ambient_lamp.w;
            if (inside)
            {
                float patchAmt = max(wRay.x * 0.60000002384185791015625f, wRay.y * 1.25f) * sunVis;
                directIrr += (lerp(warmSun, dayWindowColor, 0.4799999892711639404296875f.xxx) * ((patchAmt * dayAmt) * 1.14999997615814208984375f));
            }
            else
            {
                directIrr += (warmSun * (((wRay.x * sunVis) * dayAmt) * 0.4199999868869781494140625f));
            }
        }
    }
    int lampCount = int(ambient_lamp.x);
    bool _4502 = lampCount > 0;
    bool _4508;
    if (_4502)
    {
        _4508 = ambient_lamp.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _4508 = _4502;
    }
    if (_4508)
    {
        float lampReachTiles = max(ambient_lamp.y / 32.0f, 2.5f);
        for (int i = 0; i < 64; i++)
        {
            if (i >= lampCount)
            {
                break;
            }
            float4 l = ambient_lamps[i];
            bool isFire = l.w < 0.0f;
            float strength = abs(l.w);
            if (strength < 0.00999999977648258209228515625f)
            {
                continue;
            }
            float2 param_46 = l.xy;
            float param_47 = l.z;
            bool param_48 = false;
            float2 param_49 = ambient_frame.xy;
            float3 lampLot = lotPoint(param_46, param_47, param_48, param_49);
            if (abs(lampLot.z - floorZ) > 2.7139999866485595703125f)
            {
                continue;
            }
            float distTiles = length(lampLot.xy - lotXY);
            float maxR = lampReachTiles * (isFire ? 1.14999997615814208984375f : 1.0f);
            if (distTiles >= maxR)
            {
                continue;
            }
            float atten = 1.0f - (distTiles / maxR);
            atten *= atten;
            if ((atten * strength) < 0.0199999995529651641845703125f)
            {
                continue;
            }
            float3 param_50 = here;
            float3 param_51 = lampLot;
            float vis = lampRoomVis(param_50, param_51);
            if (vis <= 0.00999999977648258209228515625f)
            {
                continue;
            }
            float flicker = 1.0f;
            if (isFire)
            {
                float phase = dot(l.xy, float2(0.037000000476837158203125f, 0.0529999993741512298583984375f));
                float wave = ((0.5f * sin((ambient_weather.z * 5.69999980926513671875f) + phase)) + (0.319999992847442626953125f * sin(((ambient_weather.z * 11.30000019073486328125f) + (phase * 1.7000000476837158203125f)) + 1.10000002384185791015625f))) + (0.180000007152557373046875f * sin(((ambient_weather.z * 19.1000003814697265625f) + (phase * 2.2999999523162841796875f)) + 2.400000095367431640625f));
                flicker = 0.839999973773956298828125f + (0.300000011920928955078125f * clamp(0.5f + (0.5f * wave), 0.0f, 1.0f));
            }
            bool3 _4673 = isFire.xxx;
            float3 lCol = float3(_4673.x ? float3(1.4500000476837158203125f, 0.4930000007152557373046875f, 0.072499997913837432861328125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _4673.y ? float3(1.4500000476837158203125f, 0.4930000007152557373046875f, 0.072499997913837432861328125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _4673.z ? float3(1.4500000476837158203125f, 0.4930000007152557373046875f, 0.072499997913837432861328125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z);
            directIrr += (lCol * (((((strength * flicker) * atten) * vis) * ambient_lamp.z) * 0.550000011920928955078125f));
        }
    }
    float3 bounce = surfAlb * directIrr;
    float peak = max(bounce.x, max(bounce.y, bounce.z));
    if (peak > 0.85000002384185791015625f)
    {
        bounce *= ((0.85000002384185791015625f + ((peak - 0.85000002384185791015625f) / (1.0f + ((peak - 0.85000002384185791015625f) * 1.7999999523162841796875f)))) / peak);
    }
    color = float4(max(bounce, 0.0f.xxx), 1.0f);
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
