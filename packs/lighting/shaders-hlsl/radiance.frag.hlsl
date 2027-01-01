static const float2 _4202[4] = { float2(0.4199999868869781494140625f, 0.0f), float2(-0.4199999868869781494140625f, 0.0f), float2(0.0f, 0.4199999868869781494140625f), float2(0.0f, -0.4199999868869781494140625f) };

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
    int _321;
    if ((orient & 1) == 0)
    {
        _321 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _321 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _321;
    int margin = int(ambient_frame.w + 0.5f);
    int _343;
    if (hTiles > 0)
    {
        _343 = hTiles + (2 * margin);
    }
    else
    {
        _343 = size.x;
    }
    return _343;
}

int indoorStories(int2 size, int bandH)
{
    int _360;
    if (size.x <= 1)
    {
        _360 = 2;
    }
    else
    {
        _360 = max(1, (size.y / (2 * bandH)));
    }
    return _360;
}

int indoorStories()
{
    uint _380_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _380_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _413 = width <= 1;
    bool _420;
    if (!_413)
    {
        _420 = at.x < 0;
    }
    else
    {
        _420 = _413;
    }
    bool _427;
    if (!_420)
    {
        _427 = at.y < 0;
    }
    else
    {
        _427 = _420;
    }
    bool _435;
    if (!_427)
    {
        _435 = at.x >= width;
    }
    else
    {
        _435 = _427;
    }
    bool _443;
    if (!_435)
    {
        _443 = at.y >= bandH;
    }
    else
    {
        _443 = _435;
    }
    if (_443)
    {
        return int4(0, 0, 0, 0);
    }
    return int4((indoorMap.Load(int3(int2(at.x, at.y + (row * bandH)), 0)) * 255.0f) + 0.5f.xxxx);
}

int4 indoorCell(int2 at, int row)
{
    uint _470_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _470_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _476 = row < 0;
    bool _487;
    if (!_476)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _487 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _487 = _476;
    }
    if (_487)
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
    uint _677_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _677_dummy_parameter));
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
    float2 _2433;
    if (part == 1)
    {
        _2433 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2439;
        if (part == 2)
        {
            _2439 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2445 = (part == 3).xx;
            _2439 = float2(_2445.x ? (-1.0f).xx.x : 1.0f.xx.x, _2445.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2433 = _2439;
    }
    float2 toward = _2433;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float floorHeight(int code, int row, float fallback)
{
    float _705;
    if (code == 0)
    {
        _705 = fallback;
    }
    else
    {
        _705 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _705;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _791 = size.x <= 0.0f;
    bool _798;
    if (!_791)
    {
        _798 = size.y <= 0.0f;
    }
    else
    {
        _798 = _791;
    }
    if (_798)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _811;
    if (orientation == 1)
    {
        _811 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _825;
        if (orientation == 2)
        {
            _825 = size - _point;
        }
        else
        {
            float2 _834;
            if (orientation == 3)
            {
                _834 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _834 = _point;
            }
            _825 = _834;
        }
        _811 = _825;
    }
    float2 source = _811;
    uint _854_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _854_dummy_parameter));
    bool _861 = mapSize.y >= (mapSize.x * 2);
    bool _867;
    if (_861)
    {
        _867 = mapSize.x > 1;
    }
    else
    {
        _867 = _861;
    }
    int2 _868;
    if (_867)
    {
        _868 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _868 = mapSize;
    }
    int2 baseSize = _868;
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
    float2 _568;
    if (part == 1)
    {
        _568 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _577;
        if (part == 2)
        {
            _577 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _587 = (part == 3).xx;
            _577 = float2(_587.x ? (-1.0f).xx.x : 1.0f.xx.x, _587.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _568 = _577;
    }
    float2 toward = _568;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _216;
    if (terrain)
    {
        _216 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _216 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _216;
    float _240;
    if (terrain)
    {
        _240 = key;
    }
    else
    {
        _240 = key - (0.800000011920928955078125f * h);
    }
    float s = _240;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

bool trySampleVisibleAlbedo(float3 q, bool allowGround, out float3 outAlb)
{
    outAlb = 0.0f.xxx;
    float3 param = q;
    float2 sc = sceneOf(param);
    float2 px = floor(ambient_view.xy + (sc * ambient_view.z)) + 0.5f.xx;
    bool _3770 = any(bool2(px.x < 0.0f.xx.x, px.y < 0.0f.xx.y));
    bool _3779;
    if (!_3770)
    {
        _3779 = px.x >= ambient_extent.x;
    }
    else
    {
        _3779 = _3770;
    }
    bool _3788;
    if (!_3779)
    {
        _3788 = px.y >= ambient_extent.y;
    }
    else
    {
        _3788 = _3779;
    }
    if (_3788)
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

float wallBase(int a, int b)
{
    int param = max(a, b);
    int param_1 = 0;
    float param_2 = ambient_contact.w;
    return floorHeight(param, param_1, param_2);
}

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _604 = ground.y == 0;
    bool _612;
    if (!_604)
    {
        _612 = (ground.w & 2) == 0;
    }
    else
    {
        _612 = _604;
    }
    if (_612)
    {
        return 0;
    }
    int4 _618;
    if (row == 0)
    {
        _618 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _618 = indoorCell(param, param_1);
    }
    int4 param_2 = _618;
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
    uint _2815_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _2815_dummy_parameter));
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
    float _2979;
    int2 _3004;
    float2 _3063;
    float _3168;
    for (int i = 0; i < 24; i++)
    {
        bool _2919 = cell.x < 0;
        bool _2925;
        if (_2919)
        {
            _2925 = stepDir.x <= 0;
        }
        else
        {
            _2925 = _2919;
        }
        bool _2940;
        if (!_2925)
        {
            bool _2933 = cell.x >= maskTexSize.x;
            bool _2939;
            if (_2933)
            {
                _2939 = stepDir.x >= 0;
            }
            else
            {
                _2939 = _2933;
            }
            _2940 = _2939;
        }
        else
        {
            _2940 = _2925;
        }
        bool _2953;
        if (!_2940)
        {
            bool _2946 = cell.y < 0;
            bool _2952;
            if (_2946)
            {
                _2952 = stepDir.y <= 0;
            }
            else
            {
                _2952 = _2946;
            }
            _2953 = _2952;
        }
        else
        {
            _2953 = _2940;
        }
        bool _2967;
        if (!_2953)
        {
            bool _2960 = cell.y >= maskBandH;
            bool _2966;
            if (_2960)
            {
                _2966 = stepDir.y >= 0;
            }
            else
            {
                _2966 = _2960;
            }
            _2967 = _2966;
        }
        else
        {
            _2967 = _2953;
        }
        if (_2967)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _2979 = next.x;
        }
        else
        {
            _2979 = next.y;
        }
        float t = _2979;
        if (t > maxReachH)
        {
            break;
        }
        float zCross = here.z + (t * rise);
        if (alongX)
        {
            _3004 = int2(stepDir.x, 0);
        }
        else
        {
            _3004 = int2(0, stepDir.y);
        }
        int2 to = cell + _3004;
        int2 param_9 = to;
        int param_10 = 0;
        int param_11 = maskTexSize.x;
        int param_12 = maskBandH;
        int4 toData = indoorData(param_9, param_10, param_11, param_12);
        int cellCode0 = cellData.y;
        int toCode0 = toData.y;
        if ((cellCode0 | toCode0) != 0)
        {
            int param_13 = cellCode0;
            int param_14 = toCode0;
            float base0 = wallBase(param_13, param_14);
            int wRow = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _3063 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _3063 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _3063;
            int2 param_15 = cell;
            int4 param_16 = cellData;
            int param_17 = wRow;
            float2 param_18 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            int rA = rayRoom(param_15, param_16, param_17, param_18);
            int2 param_19 = to;
            int4 param_20 = toData;
            int param_21 = wRow;
            float2 param_22 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int rB = rayRoom(param_19, param_20, param_21, param_22);
            bool _3110 = rA != rB;
            bool _3118;
            if (_3110)
            {
                _3118 = (rA > 0) || (rB > 0);
            }
            else
            {
                _3118 = _3110;
            }
            if (_3118)
            {
                int2 param_23 = cell;
                int2 param_24 = to;
                int param_25 = wRow;
                float param_26 = base0;
                float winFloor = wallFloorAt(param_23, param_24, param_25, param_26);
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
                            _3168 = crossing.y;
                        }
                        else
                        {
                            _3168 = crossing.x;
                        }
                        float along = frac(_3168);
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
    bool _944 = data.w == 0;
    bool _952;
    if (!_944)
    {
        _952 = data.w == 255;
    }
    else
    {
        _952 = _944;
    }
    if (_952)
    {
        return 0.0f;
    }
    bool hasCeil1 = (data.x & 32) != 0;
    bool hasAnyUpper = (data.x & 64) != 0;
    bool _971 = (!hasCeil1) && (!hasAnyUpper);
    bool _977;
    if (_971)
    {
        _977 = data.w <= 1;
    }
    else
    {
        _977 = _971;
    }
    if (_977)
    {
        return 0.0f;
    }
    float qBase = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    float prevRel = qPrevZ - qBase;
    float curRel = qZ - qBase;
    float topScale = hasBand1 ? 4.0f : 8.0f;
    float _1007;
    if (data.w >= 2)
    {
        float _1012;
        if (smoothRoofTop >= 0.0f)
        {
            _1012 = smoothRoofTop;
        }
        else
        {
            _1012 = float(data.w - 2) / topScale;
        }
        _1007 = _1012;
    }
    else
    {
        _1007 = -1.0f;
    }
    float canopyTop = _1007;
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
    int _1090;
    if (hasBand1)
    {
        _1090 = slabMask16 & 65534;
    }
    else
    {
        int _1098;
        if (hasAnyUpper)
        {
            _1098 = (data.x & 28) | 2;
        }
        else
        {
            _1098 = 0;
        }
        _1090 = _1098;
    }
    int upperBits = _1090;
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
        float _1207;
        if (hasCeil1 || hasAnyUpper)
        {
            _1207 = min(roofStories, float(topUpperStory));
        }
        else
        {
            _1207 = roofStories;
        }
        float eaveStories = _1207;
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
    float2 _1278;
    if (orientation == 1)
    {
        _1278 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1292;
        if (orientation == 2)
        {
            _1292 = size - _point;
        }
        else
        {
            float2 _1301;
            if (orientation == 3)
            {
                _1301 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1301 = _point;
            }
            _1292 = _1301;
        }
        _1278 = _1292;
    }
    float2 source = _1278;
    bool _1319 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1327;
    if (!_1319)
    {
        _1327 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1327 = _1319;
    }
    if (_1327)
    {
        return 0.0f;
    }
    uint _1334_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1334_dummy_parameter));
    bool _1341 = mapSize.y >= (mapSize.x * 2);
    bool _1347;
    if (_1341)
    {
        _1347 = mapSize.x > 1;
    }
    else
    {
        _1347 = _1341;
    }
    bool hasBand1 = _1347;
    int2 _1350;
    if (hasBand1)
    {
        _1350 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1350 = mapSize;
    }
    int2 baseSize = _1350;
    float2 fPos = (source * (float2(baseSize) / max(size, 1.0f.xx))) - 0.5f.xx;
    int2 i0 = int2(floor(fPos));
    float2 f = frac(fPos);
    int2 maxIdx = baseSize - int2(1, 1);
    int2 p00 = clamp(i0, int2(0, 0), maxIdx);
    int2 p10 = clamp(i0 + int2(1, 0), int2(0, 0), maxIdx);
    int2 p01 = clamp(i0 + int2(0, 1), int2(0, 0), maxIdx);
    int2 p11 = clamp(i0 + int2(1, 1), int2(0, 0), maxIdx);
    int4 c00 = int4((overheadMap.Load(int3(p00, 0)) * 255.0f) + 0.5f.xxxx);
    bool _1417 = (c00.x & 128) != 0;
    bool _1423;
    if (_1417)
    {
        _1423 = all(bool2(i0.x >= int2(0, 0).x, i0.y >= int2(0, 0).y));
    }
    else
    {
        _1423 = _1417;
    }
    bool homogeneous = _1423;
    bool _1432;
    if (homogeneous)
    {
        _1432 = (c00.x & 96) == 0;
    }
    else
    {
        _1432 = homogeneous;
    }
    bool _1438;
    if (_1432)
    {
        _1438 = c00.w <= 1;
    }
    else
    {
        _1438 = _1432;
    }
    if (_1438)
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
    bool _1512 = c00.w != 0;
    bool _1518;
    if (_1512)
    {
        _1518 = c00.w != 255;
    }
    else
    {
        _1518 = _1512;
    }
    bool v00 = _1518;
    bool _1522 = c10.w != 0;
    bool _1528;
    if (_1522)
    {
        _1528 = c10.w != 255;
    }
    else
    {
        _1528 = _1522;
    }
    bool v10 = _1528;
    bool _1532 = c01.w != 0;
    bool _1538;
    if (_1532)
    {
        _1538 = c01.w != 255;
    }
    else
    {
        _1538 = _1532;
    }
    bool v01 = _1538;
    bool _1542 = c11.w != 0;
    bool _1548;
    if (_1542)
    {
        _1548 = c11.w != 255;
    }
    else
    {
        _1548 = _1542;
    }
    bool v11 = _1548;
    if ((((!v00) && (!v10)) && (!v01)) && (!v11))
    {
        return 0.0f;
    }
    float _1565;
    if (v00)
    {
        _1565 = float(((c00.y * 256) + c00.z) - 32768) / 256.0f;
    }
    else
    {
        float _1579;
        if (v10)
        {
            _1579 = float(((c10.y * 256) + c10.z) - 32768) / 256.0f;
        }
        else
        {
            float _1593;
            if (v01)
            {
                _1593 = float(((c01.y * 256) + c01.z) - 32768) / 256.0f;
            }
            else
            {
                _1593 = float(((c11.y * 256) + c11.z) - 32768) / 256.0f;
            }
            _1579 = _1593;
        }
        _1565 = _1579;
    }
    float refBase = _1565;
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
                bool _2047 = c00.w >= 2;
                bool _2053;
                if (_2047)
                {
                    _2053 = c00.w != 255;
                }
                else
                {
                    _2053 = _2047;
                }
                int4 _2054;
                if (_2053)
                {
                    _2054 = c00;
                }
                else
                {
                    bool _2061 = c10.w >= 2;
                    bool _2067;
                    if (_2061)
                    {
                        _2067 = c10.w != 255;
                    }
                    else
                    {
                        _2067 = _2061;
                    }
                    int4 _2068;
                    if (_2067)
                    {
                        _2068 = c10;
                    }
                    else
                    {
                        bool _2075 = c01.w >= 2;
                        bool _2081;
                        if (_2075)
                        {
                            _2081 = c01.w != 255;
                        }
                        else
                        {
                            _2081 = _2075;
                        }
                        bool4 _2085 = _2081.xxxx;
                        _2068 = int4(_2085.x ? c01.x : c11.x, _2085.y ? c01.y : c11.y, _2085.z ? c01.z : c11.z, _2085.w ? c01.w : c11.w);
                    }
                    _2054 = _2068;
                }
                int4 cRef = _2054;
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
    bool _2172;
    if (hasBand1)
    {
        _2172 = (rUnion & 64) != 0;
    }
    else
    {
        _2172 = hasBand1;
    }
    if (_2172)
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
    float _2276;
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
        _2276 = canopyBlockedTexel(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    }
    else
    {
        _2276 = 0.0f;
    }
    float b00 = _2276;
    float _2308;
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
        _2308 = canopyBlockedTexel(param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23);
    }
    else
    {
        _2308 = 0.0f;
    }
    float b10 = _2308;
    float _2339;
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
        _2339 = canopyBlockedTexel(param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31);
    }
    else
    {
        _2339 = 0.0f;
    }
    float b01 = _2339;
    float _2370;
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
        _2370 = canopyBlockedTexel(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39);
    }
    else
    {
        _2370 = 0.0f;
    }
    float b11 = _2370;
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
    bool _2672 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _2682;
    if (!_2672)
    {
        _2682 = op0.x >= float(oSize.x);
    }
    else
    {
        _2682 = _2672;
    }
    bool _2691;
    if (!_2682)
    {
        _2691 = op0.y >= float(halfH);
    }
    else
    {
        _2691 = _2682;
    }
    if (_2691)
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
    bool _2754 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _2764;
    if (!_2754)
    {
        _2764 = op1.x >= float(oSize.x);
    }
    else
    {
        _2764 = _2754;
    }
    bool _2773;
    if (!_2764)
    {
        _2773 = op1.y >= float(halfH);
    }
    else
    {
        _2773 = _2764;
    }
    if (_2773)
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
    uint _3248_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _3248_dummy_parameter)));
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
            bool _3357 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _3366;
            if (_3357)
            {
                float2 _3363 = gridSize - 1.0f.xx;
                _3366 = all(bool2(texel.x <= _3363.x, texel.y <= _3363.y));
            }
            else
            {
                _3366 = _3357;
            }
            if (_3366)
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
    uint _3434_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _3434_dummy_parameter));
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
    float _3582;
    int2 _3600;
    float2 _3670;
    for (int i = 0; i < 14; i++)
    {
        bool _3522 = cell.x < 0;
        bool _3528;
        if (_3522)
        {
            _3528 = stepDir.x <= 0;
        }
        else
        {
            _3528 = _3522;
        }
        bool _3543;
        if (!_3528)
        {
            bool _3536 = cell.x >= maskTexSize.x;
            bool _3542;
            if (_3536)
            {
                _3542 = stepDir.x >= 0;
            }
            else
            {
                _3542 = _3536;
            }
            _3543 = _3542;
        }
        else
        {
            _3543 = _3528;
        }
        bool _3556;
        if (!_3543)
        {
            bool _3549 = cell.y < 0;
            bool _3555;
            if (_3549)
            {
                _3555 = stepDir.y <= 0;
            }
            else
            {
                _3555 = _3549;
            }
            _3556 = _3555;
        }
        else
        {
            _3556 = _3543;
        }
        bool _3570;
        if (!_3556)
        {
            bool _3563 = cell.y >= maskBandH;
            bool _3569;
            if (_3563)
            {
                _3569 = stepDir.y >= 0;
            }
            else
            {
                _3569 = _3563;
            }
            _3570 = _3569;
        }
        else
        {
            _3570 = _3556;
        }
        if (_3570)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _3582 = next.x;
        }
        else
        {
            _3582 = next.y;
        }
        float t = _3582;
        if (t > maxT)
        {
            break;
        }
        if (alongX)
        {
            _3600 = int2(stepDir.x, 0);
        }
        else
        {
            _3600 = int2(0, stepDir.y);
        }
        int2 to = cell + _3600;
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
                int param_13 = c0;
                int param_14 = n0;
                float base0 = wallBase(param_13, param_14);
                float zCross = here.z + (t * rise);
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _3670 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _3670 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _3670;
                int2 param_15 = cell;
                int4 param_16 = cellData;
                int param_17 = row;
                float2 param_18 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                int rA = rayRoom(param_15, param_16, param_17, param_18);
                int2 param_19 = to;
                int4 param_20 = toData;
                int param_21 = row;
                float2 param_22 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                int rB = rayRoom(param_19, param_20, param_21, param_22);
                bool _3717 = rA != rB;
                bool _3725;
                if (_3717)
                {
                    _3725 = (rA > 0) || (rB > 0);
                }
                else
                {
                    _3725 = _3717;
                }
                if (_3725)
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
    float2 _3928;
    if ((orient & 1) == 0)
    {
        _3928 = ambient_drift.zw;
    }
    else
    {
        _3928 = ambient_drift.wz;
    }
    float2 camLotSz = max(_3928, 1.0f.xx);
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
    int _4047;
    if (clearFloor)
    {
        _4047 = 0;
    }
    else
    {
        int2 param_3 = cell;
        int param_4 = 3;
        int param_5 = levelRow;
        _4047 = maskCatAt(param_3, param_4, param_5);
    }
    int wallEdges = _4047;
    bool _4059 = levelRow > 0;
    bool _4068;
    if (_4059)
    {
        int4 param_6 = cellData;
        float2 param_7 = localU;
        _4068 = !hasFloorSlabAt(param_6, param_7);
    }
    else
    {
        _4068 = _4059;
    }
    if (_4068 && (wallEdges == 0))
    {
        color = 0.0f.xxxx;
        return;
    }
    float _4079;
    if (cellData.y != 0)
    {
        int param_8 = cellData.y;
        int param_9 = levelRow;
        float param_10 = 0.0f;
        _4079 = floorHeight(param_8, param_9, param_10);
    }
    else
    {
        float _4092;
        if (levelRow == 0)
        {
            float2 param_11 = lotXY;
            float param_12 = ambient_contact.w;
            _4092 = terrainBaseClamped(param_11, param_12);
        }
        else
        {
            float2 param_13 = lotXY;
            float param_14 = ambient_contact.w;
            int2 param_15 = cell;
            int param_16 = 0;
            float param_17 = terrainBaseClamped(param_13, param_14);
            _4092 = floorAt(param_15, param_16, param_17) + (float(levelRow) * 2.9500000476837158203125f);
        }
        _4079 = _4092;
    }
    float floorZ = _4079;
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
    bool _4144 = trySampleVisibleAlbedo(param_20, param_21, param_22);
    float3 candAlb = param_22;
    if (_4144)
    {
        surfAlb += (candAlb * 1.39999997615814208984375f);
        albW += 1.39999997615814208984375f;
    }
    bool _4156 = wallEdges != 0;
    bool _4171;
    if (_4156)
    {
        float3 param_23 = float3(lotXY, floorZ + 0.89999997615814208984375f);
        bool param_24 = false;
        float3 param_25;
        bool _4169 = trySampleVisibleAlbedo(param_23, param_24, param_25);
        candAlb = param_25;
        _4171 = _4169;
    }
    else
    {
        _4171 = _4156;
    }
    if (_4171)
    {
        surfAlb += (candAlb * 0.89999997615814208984375f);
        albW += 0.89999997615814208984375f;
    }
    if (albW < 0.5f)
    {
        float3 param_31;
        for (int k = 0; k < 4; k++)
        {
            float2 qXY = clamp(lotXY + _4202[k], 0.0500000007450580596923828125f.xx, camLotSz - 0.0500000007450580596923828125f.xx);
            float2 qAt = qXY + ambient_frame.w.xx;
            int2 qCell = int2(floor(qAt));
            bool _4224 = !clearFloor;
            bool _4239;
            if (_4224)
            {
                int2 param_26 = qCell;
                int param_27 = levelRow;
                float2 param_28 = qAt - float2(qCell);
                _4239 = effectiveRoomAt(param_26, param_27, param_28) != roomHere;
            }
            else
            {
                _4239 = _4224;
            }
            if (_4239)
            {
                continue;
            }
            float3 param_29 = float3(qXY, floorZ + 0.039999999105930328369140625f);
            bool param_30 = levelRow == 0;
            bool _4254 = trySampleVisibleAlbedo(param_29, param_30, param_31);
            candAlb = param_31;
            if (_4254)
            {
                surfAlb += candAlb;
                albW += 1.0f;
            }
        }
    }
    float3 _4267;
    if (inside)
    {
        _4267 = float3(0.4600000083446502685546875f, 0.4099999964237213134765625f, 0.36000001430511474609375f);
    }
    else
    {
        bool3 _4282 = (ambient_skyExtra.x > 0.5f).xxx;
        _4267 = float3(_4282.x ? float3(0.7599999904632568359375f, 0.800000011920928955078125f, 0.86000001430511474609375f).x : float3(0.319999992847442626953125f, 0.36000001430511474609375f, 0.2800000011920928955078125f).x, _4282.y ? float3(0.7599999904632568359375f, 0.800000011920928955078125f, 0.86000001430511474609375f).y : float3(0.319999992847442626953125f, 0.36000001430511474609375f, 0.2800000011920928955078125f).y, _4282.z ? float3(0.7599999904632568359375f, 0.800000011920928955078125f, 0.86000001430511474609375f).z : float3(0.319999992847442626953125f, 0.36000001430511474609375f, 0.2800000011920928955078125f).z);
    }
    float3 fallbackAlb = _4267;
    float3 _4287;
    if (albW > 0.00999999977648258209228515625f)
    {
        _4287 = surfAlb / albW.xxx;
    }
    else
    {
        _4287 = fallbackAlb;
    }
    surfAlb = _4287;
    if (!inside)
    {
        float outLum = dot(surfAlb, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
        surfAlb = lerp(surfAlb, outLum.xxx, 0.4199999868869781494140625f.xxx);
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _4329;
    if (ambient_tone.w >= 0.0f)
    {
        _4329 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _4329 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _4329;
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
    uint _4368_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _4368_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _4375;
    if (hasVoxels)
    {
        int2 param_36 = vSize;
        _4375 = voxelAoRows(param_36);
    }
    else
    {
        _4375 = 1;
    }
    int vAoRows = _4375;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 sLotSz = max(ambient_drift.zw, 1.0f.xx);
    float3 directIrr = 0.0f.xxx;
    if ((ambient_params.z > 0.001000000047497451305389404296875f) && (nightFactor < 0.959999978542327880859375f))
    {
        float3 param_37 = here;
        float3 wRay = bounceWallRay(param_37);
        bool _4423 = wRay.x > 0.0199999995529651641845703125f;
        bool _4430;
        if (!_4423)
        {
            _4430 = wRay.y > 0.0199999995529651641845703125f;
        }
        else
        {
            _4430 = _4423;
        }
        if (_4430)
        {
            float _4435;
            if (inside)
            {
                _4435 = max(0.75f, wRay.z + 1.10000002384185791015625f);
            }
            else
            {
                _4435 = 0.14000000059604644775390625f;
            }
            float startT = _4435;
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
    bool _4510 = lampCount > 0;
    bool _4516;
    if (_4510)
    {
        _4516 = ambient_lamp.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _4516 = _4510;
    }
    if (_4516)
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
            bool3 _4681 = isFire.xxx;
            float3 lCol = float3(_4681.x ? float3(1.4500000476837158203125f, 0.4930000007152557373046875f, 0.072499997913837432861328125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _4681.y ? float3(1.4500000476837158203125f, 0.4930000007152557373046875f, 0.072499997913837432861328125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _4681.z ? float3(1.4500000476837158203125f, 0.4930000007152557373046875f, 0.072499997913837432861328125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z);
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
