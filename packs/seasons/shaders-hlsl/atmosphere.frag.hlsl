static const float2 _1400[5] = { float2(-0.89442718029022216796875f, -0.447213590145111083984375f), float2(0.89442718029022216796875f, -0.447213590145111083984375f), (-0.7071068286895751953125f).xx, float2(0.7071068286895751953125f, -0.7071068286895751953125f), float2(0.0f, -1.0f) };
static const float2 _1829[2] = { (-0.7071068286895751953125f).xx, float2(0.7071068286895751953125f, -0.7071068286895751953125f) };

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

Texture2D<float4> indoorMap : register(t6, space2);
SamplerState _indoorMap_sampler : register(s6, space2);
Texture2D<float4> overheadMap : register(t3, space2);
SamplerState _overheadMap_sampler : register(s3, space2);
Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);
Texture2D<float4> groundMap : register(t2, space2);
SamplerState _groundMap_sampler : register(s2, space2);
Texture2D<float4> ambientMap : register(t0, space2);
SamplerState _ambientMap_sampler : register(s0, space2);
Texture2D<float4> surMask : register(t7, space2);
SamplerState _surMask_sampler : register(s7, space2);
Texture2D<float4> trailMap : register(t4, space2);
SamplerState _trailMap_sampler : register(s4, space2);
Texture2D<float4> outFloraMap : register(t5, space2);
SamplerState _outFloraMap_sampler : register(s5, space2);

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

float hash12(float2 q)
{
    float3 r = frac(q.xyx * 0.103100001811981201171875f);
    r += dot(r, r.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((r.x + r.y) * r.z);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _199;
    if (terrain)
    {
        _199 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _199 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _199;
    float _223;
    if (terrain)
    {
        _223 = key;
    }
    else
    {
        _223 = key - (0.800000011920928955078125f * h);
    }
    float s = _223;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float architecturalExposure(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _632;
    if (orientation == 1)
    {
        _632 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _646;
        if (orientation == 2)
        {
            _646 = size - _point.xy;
        }
        else
        {
            float2 _656;
            if (orientation == 3)
            {
                _656 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _656 = _point.xy;
            }
            _646 = _656;
        }
        _632 = _646;
    }
    float2 source = _632;
    bool _677 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _685;
    if (!_677)
    {
        _685 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _685 = _677;
    }
    if (_685)
    {
        return 1.0f;
    }
    uint _693_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _693_dummy_parameter));
    bool _700 = mapSize.y >= (mapSize.x * 2);
    bool _706;
    if (_700)
    {
        _706 = mapSize.x > 1;
    }
    else
    {
        _706 = _700;
    }
    bool hasBand1 = _706;
    int2 _709;
    if (hasBand1)
    {
        _709 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _709 = mapSize;
    }
    int2 baseSize = _709;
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

float exposedAt(float2 pixel)
{
    float depth = depthMap.Load(int3(int2(pixel), 0)).x;
    bool terrain = depth >= 1.0f;
    if (terrain)
    {
        depth = groundMap.Load(int3(int2(pixel), 0)).x;
    }
    if (depth >= 1.0f)
    {
        return 1.0f;
    }
    float _1173;
    if (terrain)
    {
        _1173 = ambient_view.w;
    }
    else
    {
        _1173 = 0.0f;
    }
    float2 param = (pixel - ambient_view.xy) / ambient_view.z.xx;
    float param_1 = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _1173;
    bool param_2 = terrain;
    float2 param_3 = ambient_frame.xy;
    float3 _point = lotPoint(param, param_1, param_2, param_3);
    float3 param_4 = _point;
    return architecturalExposure(param_4);
}

float4 atmosPosAt(float2 px)
{
    float2 cpx = clamp(px, 0.5f.xx, ambient_extent.xy - 0.5f.xx);
    float2 sc = (cpx - ambient_view.xy) / max(ambient_view.z, 0.25f).xx;
    float d = depthMap.Load(int3(int2(cpx), 0)).x;
    if (d < 1.0f)
    {
        return float4(sc, (0.62000000476837158203125f - d) / 0.0030000000260770320892333984375f, 0.0f);
    }
    float g = groundMap.Load(int3(int2(cpx), 0)).x;
    if (g < 1.0f)
    {
        return float4(sc, ((0.62000000476837158203125f - g) / 0.0030000000260770320892333984375f) + ambient_view.w, 0.5f);
    }
    return float4(sc, -100000.0f, 1.0f);
}

float atmosMeshKey(float4 pos)
{
    if (pos.w < 0.25f)
    {
        return pos.z;
    }
    if (pos.w < 0.75f)
    {
        float2 param = pos.xy;
        float param_1 = pos.z;
        bool param_2 = true;
        float2 param_3 = ambient_frame.xy;
        float3 lp = lotPoint(param, param_1, param_2, param_3);
        return (lp.x + lp.y) + (0.800000011920928955078125f * lp.z);
    }
    return -100000.0f;
}

float terrainBaseAt(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _850;
    if (orientation == 1)
    {
        _850 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _864;
        if (orientation == 2)
        {
            _864 = size - _point;
        }
        else
        {
            float2 _873;
            if (orientation == 3)
            {
                _873 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _873 = _point;
            }
            _864 = _873;
        }
        _850 = _864;
    }
    float2 source = _850;
    bool _891 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _899;
    if (!_891)
    {
        _899 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _899 = _891;
    }
    if (_899)
    {
        return fallback;
    }
    uint _907_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _907_dummy_parameter));
    bool _914 = mapSize.y >= (mapSize.x * 2);
    bool _920;
    if (_914)
    {
        _920 = mapSize.x > 1;
    }
    else
    {
        _920 = _914;
    }
    int2 _921;
    if (_920)
    {
        _921 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _921 = mapSize;
    }
    int2 baseSize = _921;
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

bool isExposedRoofAt(float2 px, float scale, out float outKey)
{
    outKey = -100000.0f;
    float2 param = px;
    float4 c = atmosPosAt(param);
    if (c.w > 0.25f)
    {
        return false;
    }
    float2 param_1 = c.xy;
    float param_2 = c.z;
    bool param_3 = false;
    float2 param_4 = ambient_frame.xy;
    float3 lot = lotPoint(param_1, param_2, param_3, param_4);
    float2 param_5 = lot.xy;
    float param_6 = lot.z;
    if ((lot.z - terrainBaseAt(param_5, param_6)) <= 3.0f)
    {
        return false;
    }
    float3 param_7 = lot + float3(0.0f, 0.0f, 0.449999988079071044921875f);
    if (architecturalExposure(param_7) <= 0.5f)
    {
        return false;
    }
    float3 v0 = float3(c.xy, c.z * 27.7128124237060546875f);
    float2 maxPx = ambient_extent.xy - 0.5f.xx;
    float rP = max(2.0f, 6.0f * scale);
    float wP = max(0.800000011920928955078125f, 1.5f * scale);
    for (int i = 0; i < 5; i++)
    {
        float2 dir = _1400[i];
        float2 perp = float2(-dir.y, dir.x);
        float2 pML = (px + (dir * (0.5f * rP))) + (perp * (0.5f * wP));
        float2 pMR = (px + (dir * (0.5f * rP))) - (perp * (0.5f * wP));
        float2 pT = px + (dir * rP);
        float2 pL = (px + (dir * rP)) + (perp * wP);
        float2 pR = (px + (dir * rP)) - (perp * wP);
        bool _1465 = any(bool2(pML.x < 0.5f.xx.x, pML.y < 0.5f.xx.y));
        bool _1473;
        if (!_1465)
        {
            _1473 = any(bool2(pML.x > maxPx.x, pML.y > maxPx.y));
        }
        else
        {
            _1473 = _1465;
        }
        bool _1480;
        if (!_1473)
        {
            _1480 = any(bool2(pMR.x < 0.5f.xx.x, pMR.y < 0.5f.xx.y));
        }
        else
        {
            _1480 = _1473;
        }
        bool _1488;
        if (!_1480)
        {
            _1488 = any(bool2(pMR.x > maxPx.x, pMR.y > maxPx.y));
        }
        else
        {
            _1488 = _1480;
        }
        bool _1495;
        if (!_1488)
        {
            _1495 = any(bool2(pT.x < 0.5f.xx.x, pT.y < 0.5f.xx.y));
        }
        else
        {
            _1495 = _1488;
        }
        bool _1503;
        if (!_1495)
        {
            _1503 = any(bool2(pT.x > maxPx.x, pT.y > maxPx.y));
        }
        else
        {
            _1503 = _1495;
        }
        bool _1510;
        if (!_1503)
        {
            _1510 = any(bool2(pL.x < 0.5f.xx.x, pL.y < 0.5f.xx.y));
        }
        else
        {
            _1510 = _1503;
        }
        bool _1518;
        if (!_1510)
        {
            _1518 = any(bool2(pL.x > maxPx.x, pL.y > maxPx.y));
        }
        else
        {
            _1518 = _1510;
        }
        bool _1525;
        if (!_1518)
        {
            _1525 = any(bool2(pR.x < 0.5f.xx.x, pR.y < 0.5f.xx.y));
        }
        else
        {
            _1525 = _1518;
        }
        bool _1533;
        if (!_1525)
        {
            _1533 = any(bool2(pR.x > maxPx.x, pR.y > maxPx.y));
        }
        else
        {
            _1533 = _1525;
        }
        if (_1533)
        {
            continue;
        }
        float2 param_8 = pL;
        float4 qL = atmosPosAt(param_8);
        float3 vL = float3(qL.xy, qL.z * 27.7128124237060546875f);
        bool _1552 = qL.w >= 0.25f;
        bool _1564;
        if (!_1552)
        {
            _1564 = abs(vL.z - v0.z) >= 22.0f;
        }
        else
        {
            _1564 = _1552;
        }
        if (_1564)
        {
            continue;
        }
        float2 param_9 = pR;
        float4 qR = atmosPosAt(param_9);
        float3 vR = float3(qR.xy, qR.z * 27.7128124237060546875f);
        bool _1583 = qR.w >= 0.25f;
        bool _1594;
        if (!_1583)
        {
            _1594 = abs(vR.z - v0.z) >= 22.0f;
        }
        else
        {
            _1594 = _1583;
        }
        bool _1606;
        if (!_1594)
        {
            _1606 = abs(vL.z - vR.z) >= 7.5f;
        }
        else
        {
            _1606 = _1594;
        }
        if (_1606)
        {
            continue;
        }
        float3 cr = cross(vL - v0, vR - v0);
        float crLen = length(cr);
        if (crLen <= 1.0f)
        {
            continue;
        }
        float3 nW = cr / crLen.xxx;
        if (nW.z < 0.0f)
        {
            nW = -nW;
        }
        float wFacing = dot(nW, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        bool _1649 = (wFacing <= 0.319999992847442626953125f) || (wFacing >= 0.89999997615814208984375f);
        bool _1657;
        if (!_1649)
        {
            _1657 = nW.z <= 0.3499999940395355224609375f;
        }
        else
        {
            _1657 = _1649;
        }
        bool _1666;
        if (!_1657)
        {
            _1666 = abs(nW.x) <= 0.1500000059604644775390625f;
        }
        else
        {
            _1666 = _1657;
        }
        if (_1666)
        {
            continue;
        }
        float2 param_10 = pT;
        float4 qT = atmosPosAt(param_10);
        float3 vT = float3(qT.xy, qT.z * 27.7128124237060546875f);
        bool _1685 = qT.w >= 0.25f;
        bool _1696;
        if (!_1685)
        {
            _1696 = abs(vT.z - v0.z) >= 22.0f;
        }
        else
        {
            _1696 = _1685;
        }
        bool _1711;
        if (!_1696)
        {
            _1711 = (abs(dot(vT - v0, nW)) / nW.z) >= 0.550000011920928955078125f;
        }
        else
        {
            _1711 = _1696;
        }
        if (_1711)
        {
            continue;
        }
        float2 param_11 = pML;
        float4 qML = atmosPosAt(param_11);
        float3 vML = float3(qML.xy, qML.z * 27.7128124237060546875f);
        bool _1730 = qML.w >= 0.25f;
        bool _1742;
        if (!_1730)
        {
            _1742 = abs(vML.z - v0.z) >= 14.0f;
        }
        else
        {
            _1742 = _1730;
        }
        bool _1756;
        if (!_1742)
        {
            _1756 = (abs(dot(vML - v0, nW)) / nW.z) >= 0.550000011920928955078125f;
        }
        else
        {
            _1756 = _1742;
        }
        if (_1756)
        {
            continue;
        }
        float2 param_12 = pMR;
        float4 qMR = atmosPosAt(param_12);
        float3 vMR = float3(qMR.xy, qMR.z * 27.7128124237060546875f);
        bool _1775 = qMR.w >= 0.25f;
        bool _1786;
        if (!_1775)
        {
            _1786 = abs(vMR.z - v0.z) >= 14.0f;
        }
        else
        {
            _1786 = _1775;
        }
        bool _1800;
        if (!_1786)
        {
            _1800 = (abs(dot(vMR - v0, nW)) / nW.z) >= 0.550000011920928955078125f;
        }
        else
        {
            _1800 = _1786;
        }
        if (_1800)
        {
            continue;
        }
        outKey = c.z;
        return true;
    }
    float rF = max(6.0f, 20.0f * scale);
    float wF = max(3.0f, 9.0f * scale);
    for (int i_1 = 0; i_1 < 2; i_1++)
    {
        float2 dir_1 = _1829[i_1];
        float2 perp_1 = float2(-dir_1.y, dir_1.x);
        float2 pML_1 = (px + (dir_1 * (0.5f * rF))) + (perp_1 * (0.5f * wF));
        float2 pMR_1 = (px + (dir_1 * (0.5f * rF))) - (perp_1 * (0.5f * wF));
        float2 pT_1 = px + (dir_1 * rF);
        float2 pL_1 = (px + (dir_1 * rF)) + (perp_1 * wF);
        float2 pR_1 = (px + (dir_1 * rF)) - (perp_1 * wF);
        bool _1894 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
        bool _1902;
        if (!_1894)
        {
            _1902 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
        }
        else
        {
            _1902 = _1894;
        }
        bool _1909;
        if (!_1902)
        {
            _1909 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
        }
        else
        {
            _1909 = _1902;
        }
        bool _1917;
        if (!_1909)
        {
            _1917 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
        }
        else
        {
            _1917 = _1909;
        }
        bool _1924;
        if (!_1917)
        {
            _1924 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
        }
        else
        {
            _1924 = _1917;
        }
        bool _1932;
        if (!_1924)
        {
            _1932 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
        }
        else
        {
            _1932 = _1924;
        }
        bool _1939;
        if (!_1932)
        {
            _1939 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
        }
        else
        {
            _1939 = _1932;
        }
        bool _1947;
        if (!_1939)
        {
            _1947 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
        }
        else
        {
            _1947 = _1939;
        }
        bool _1954;
        if (!_1947)
        {
            _1954 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
        }
        else
        {
            _1954 = _1947;
        }
        bool _1962;
        if (!_1954)
        {
            _1962 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
        }
        else
        {
            _1962 = _1954;
        }
        if (_1962)
        {
            continue;
        }
        float2 param_13 = pL_1;
        float4 qL_1 = atmosPosAt(param_13);
        float3 vL_1 = float3(qL_1.xy, qL_1.z * 27.7128124237060546875f);
        bool _1981 = qL_1.w >= 0.25f;
        bool _1993;
        if (!_1981)
        {
            _1993 = abs(vL_1.z - v0.z) >= 48.0f;
        }
        else
        {
            _1993 = _1981;
        }
        if (_1993)
        {
            continue;
        }
        float2 param_14 = pR_1;
        float4 qR_1 = atmosPosAt(param_14);
        float3 vR_1 = float3(qR_1.xy, qR_1.z * 27.7128124237060546875f);
        bool _2012 = qR_1.w >= 0.25f;
        bool _2023;
        if (!_2012)
        {
            _2023 = abs(vR_1.z - v0.z) >= 48.0f;
        }
        else
        {
            _2023 = _2012;
        }
        bool _2034;
        if (!_2023)
        {
            _2034 = abs(vL_1.z - vR_1.z) >= 20.0f;
        }
        else
        {
            _2034 = _2023;
        }
        if (_2034)
        {
            continue;
        }
        float3 cr_1 = cross(vL_1 - v0, vR_1 - v0);
        float crLen_1 = length(cr_1);
        if (crLen_1 <= 1.0f)
        {
            continue;
        }
        float3 nW_1 = cr_1 / crLen_1.xxx;
        if (nW_1.z < 0.0f)
        {
            nW_1 = -nW_1;
        }
        float wFacing_1 = dot(nW_1, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        bool _2071 = wFacing_1 < 0.920000016689300537109375f;
        bool _2078;
        if (!_2071)
        {
            _2078 = nW_1.z <= 0.3499999940395355224609375f;
        }
        else
        {
            _2078 = _2071;
        }
        if (_2078)
        {
            continue;
        }
        float2 param_15 = pT_1;
        float4 qT_1 = atmosPosAt(param_15);
        float3 vT_1 = float3(qT_1.xy, qT_1.z * 27.7128124237060546875f);
        bool _2097 = qT_1.w >= 0.25f;
        bool _2108;
        if (!_2097)
        {
            _2108 = abs(vT_1.z - v0.z) >= 48.0f;
        }
        else
        {
            _2108 = _2097;
        }
        bool _2122;
        if (!_2108)
        {
            _2122 = (abs(dot(vT_1 - v0, nW_1)) / nW_1.z) >= 0.800000011920928955078125f;
        }
        else
        {
            _2122 = _2108;
        }
        if (_2122)
        {
            continue;
        }
        float2 param_16 = pML_1;
        float4 qML_1 = atmosPosAt(param_16);
        float3 vML_1 = float3(qML_1.xy, qML_1.z * 27.7128124237060546875f);
        bool _2141 = qML_1.w >= 0.25f;
        bool _2153;
        if (!_2141)
        {
            _2153 = abs(vML_1.z - v0.z) >= 28.0f;
        }
        else
        {
            _2153 = _2141;
        }
        bool _2167;
        if (!_2153)
        {
            _2167 = (abs(dot(vML_1 - v0, nW_1)) / nW_1.z) >= 0.800000011920928955078125f;
        }
        else
        {
            _2167 = _2153;
        }
        if (_2167)
        {
            continue;
        }
        float2 param_17 = pMR_1;
        float4 qMR_1 = atmosPosAt(param_17);
        float3 vMR_1 = float3(qMR_1.xy, qMR_1.z * 27.7128124237060546875f);
        bool _2186 = qMR_1.w >= 0.25f;
        bool _2197;
        if (!_2186)
        {
            _2197 = abs(vMR_1.z - v0.z) >= 28.0f;
        }
        else
        {
            _2197 = _2186;
        }
        bool _2211;
        if (!_2197)
        {
            _2211 = (abs(dot(vMR_1 - v0, nW_1)) / nW_1.z) >= 0.800000011920928955078125f;
        }
        else
        {
            _2211 = _2197;
        }
        if (_2211)
        {
            continue;
        }
        outKey = c.z;
        return true;
    }
    return false;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _337;
    if ((orient & 1) == 0)
    {
        _337 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _337 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _337;
    int margin = int(ambient_frame.w + 0.5f);
    int _359;
    if (hTiles > 0)
    {
        _359 = hTiles + (2 * margin);
    }
    else
    {
        _359 = size.x;
    }
    return _359;
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _378 = (row < 0) || (row >= stories);
    bool _385;
    if (!_378)
    {
        _385 = at.x < 0;
    }
    else
    {
        _385 = _378;
    }
    bool _392;
    if (!_385)
    {
        _392 = at.y < 0;
    }
    else
    {
        _392 = _385;
    }
    bool _401;
    if (!_392)
    {
        _401 = at.x >= size.x;
    }
    else
    {
        _401 = _392;
    }
    bool _409;
    if (!_401)
    {
        _409 = at.y >= bandH;
    }
    else
    {
        _409 = _401;
    }
    if (_409)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _420 = band < 0;
    bool _431;
    if (!_420)
    {
        _431 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _431 = _420;
    }
    if (_431)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _461_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _461_dummy_parameter));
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
    float _499;
    if (code == 0)
    {
        _499 = fallback;
    }
    else
    {
        _499 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _499;
}

float paneTransmission(float3 _point, int room, int row)
{
    float2 at = _point.xy + ambient_frame.w.xx;
    int2 tile = int2(floor(at));
    int2 param = tile;
    int param_1 = 0;
    int param_2 = row;
    if (maskCatAt(param, param_1, param_2) >= 2)
    {
        return 0.0f;
    }
    float transmission = 0.0f;
    int2 _2263;
    for (int i = 0; i < 4; i++)
    {
        bool2 _2257 = (i < 2).xx;
        int2 axis = int2(_2257.x ? int2(1, 0).x : int2(0, 1).x, _2257.y ? int2(1, 0).y : int2(0, 1).y);
        if ((i & 1) == 0)
        {
            _2263 = axis;
        }
        else
        {
            _2263 = -axis;
        }
        int2 stepToRoom = _2263;
        int2 edge = tile + max(stepToRoom, int2(0, 0));
        int2 param_3 = edge;
        int param_4 = 4;
        int param_5 = row;
        if ((maskCatAt(param_3, param_4, param_5) & ((i < 2) ? 64 : 128)) == 0)
        {
            continue;
        }
        int2 param_6 = tile + stepToRoom;
        int param_7 = 0;
        int param_8 = row;
        if ((maskCatAt(param_6, param_7, param_8) >> 1) != room)
        {
            continue;
        }
        int2 param_9 = tile + stepToRoom;
        int param_10 = row;
        float param_11 = ambient_contact.w;
        float height = _point.z - floorAt(param_9, param_10, param_11);
        float pane = smoothstep(0.0f, 0.89999997615814208984375f, height) * (1.0f - smoothstep(2.099999904632568359375f, 2.7999999523162841796875f, height));
        float2 delta = ((at - float2(tile)) - 0.5f.xx) - (float2(stepToRoom) * 0.5f);
        transmission = max(transmission, pane * (1.0f - smoothstep(0.0500000007450580596923828125f, 0.949999988079071044921875f, dot(delta, delta))));
    }
    return transmission;
}

float3 classicRainLight(float3 _point)
{
    float3 light = ambient_outdoorTint.xyz * ((1.0f - (0.20000000298023223876953125f * ambient_clouds.x)) - (0.100000001490116119384765625f * ambient_weather.x));
    float _2455;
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
        float3 delta = pos - _point;
        float d2 = dot(delta, delta);
        if (d2 >= 12.25f)
        {
            continue;
        }
        int2 tile = int2(floor(pos.xy + ambient_frame.w.xx));
        int2 param_4 = tile;
        int param_5 = 0;
        float param_6 = pos.z;
        int row = max(0, int(floor(((pos.z - floorAt(param_4, param_5, param_6)) + 0.100000001490116119384765625f) / 2.9500000476837158203125f)));
        int2 param_7 = tile;
        int param_8 = 0;
        int param_9 = row;
        int room = maskCatAt(param_7, param_8, param_9) >> 1;
        if (room == 0)
        {
            _2455 = 1.0f;
        }
        else
        {
            float3 param_10 = _point;
            int param_11 = room;
            int param_12 = row;
            _2455 = paneTransmission(param_10, param_11, param_12);
        }
        float visible = _2455;
        float power = ((visible * abs(lamp.w)) * (1.0f - smoothstep(0.0f, 12.25f, d2))) / (1.0f + (0.37999999523162841796875f * d2));
        bool3 _2490 = (lamp.w < 0.0f).xxx;
        light += (float3(_2490.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.63999998569488525390625f, 0.319999992847442626953125f).x, _2490.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.63999998569488525390625f, 0.319999992847442626953125f).y, _2490.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.63999998569488525390625f, 0.319999992847442626953125f).z) * power);
    }
    return light;
}

float lampWarmth(float3 light)
{
    float moon = ambient_params.y * ambient_weather.w;
    return smoothstep(0.01200000010430812835693359375f, 0.104999996721744537353515625f, light.x - (light.z * (1.0f - (0.560000002384185791015625f * moon))));
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float3 fallingLight(float3 drop, float3 localLight)
{
    if (ambient_params.y < 0.00999999977648258209228515625f)
    {
        float3 param = drop;
        return classicRainLight(param);
    }
    float2 param_1 = drop.xy;
    float param_2 = ambient_contact.w;
    float base = terrainBaseAt(param_1, param_2);
    float height = max(0.0f, drop.z - base);
    float low = 1.0f - smoothstep(0.5f, 3.2000000476837158203125f, height);
    float3 sky = lerp(float3(0.7200000286102294921875f, 0.7599999904632568359375f, 0.819999992847442626953125f), float3(0.0900000035762786865234375f, 0.119999997317790985107421875f, 0.180000007152557373046875f), ambient_weather.w.xxx);
    float3 param_3 = localLight;
    float bounce = lampWarmth(param_3);
    float3 light = lerp(sky, localLight, (0.519999980926513671875f + (0.4799999892711639404296875f * max(low, bounce))).xxx);
    if (low <= 0.0f)
    {
        return light;
    }
    float3 param_4 = float3(drop.xy, base);
    float2 foot = (sceneOf(param_4) * ambient_view.z) + ambient_view.xy;
    bool _2682 = all(bool2(foot.x >= 0.0f.xx.x, foot.y >= 0.0f.xx.y));
    bool _2691;
    if (_2682)
    {
        _2691 = all(bool2(foot.x < ambient_extent.xy.x, foot.y < ambient_extent.xy.y));
    }
    else
    {
        _2691 = _2682;
    }
    bool _2701;
    if (_2691)
    {
        _2701 = depthMap.Load(int3(int2(foot), 0)).x >= 1.0f;
    }
    else
    {
        _2701 = _2691;
    }
    if (_2701)
    {
        float scale = ambient_extent.w;
        float2 shift = mod(floor(ambient_view.xy + 0.5f.xx), scale.xx);
        uint _2728_dummy_parameter;
        int2 uv = clamp(int2((foot - shift) / scale.xx), int2(0, 0), int2(spvTextureSize(ambientMap, uint(0), _2728_dummy_parameter)) - int2(1, 1));
        float3 below = ambientMap.Load(int3(uv, 0)).xyz * 2.0f;
        light = lerp(light, below, (low * lerp(0.63999998569488525390625f, 0.119999997317790985107421875f, bounce)).xxx);
    }
    return light;
}

float4 rainLight(float3 light, float flash)
{
    float3 param = light;
    float warm = lampWarmth(param) * smoothstep(0.00999999977648258209228515625f, 0.12999999523162841796875f, light.x - light.z);
    float energy = clamp((dot(light, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) + (0.2800000011920928955078125f * warm)) + flash, 0.0f, 1.0f);
    float3 cool = lerp(float3(0.769999980926513671875f, 0.87000000476837158203125f, 0.959999978542327880859375f), float3(0.430000007152557373046875f, 0.579999983310699462890625f, 0.819999992847442626953125f), ambient_weather.w.xxx);
    float3 tint = lerp(cool, float3(1.0f, 0.660000026226043701171875f, 0.310000002384185791015625f), warm.xxx);
    float3 glint = tint * ((0.0949999988079071044921875f + (0.4799999892711639404296875f * energy)).xxx + (light * 0.62999999523162841796875f));
    return float4(min(glint, 1.2000000476837158203125f.xxx) + (float3(0.7200000286102294921875f, 0.810000002384185791015625f, 1.0f) * flash), 0.550000011920928955078125f + (0.449999988079071044921875f * smoothstep(0.039999999105930328369140625f, 0.62000000476837158203125f, energy)));
}

float4 rooftopEaveDroplets(float2 pixel, float2 q, float scale, float time, float dripDrive, float3 localLight, float flash)
{
    float zoomFade = smoothstep(0.449999988079071044921875f, 0.89999997615814208984375f, scale);
    bool _2754 = zoomFade <= 0.00999999977648258209228515625f;
    bool _2762;
    if (!_2754)
    {
        _2762 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _2762 = _2754;
    }
    if (_2762)
    {
        return 0.0f.xxxx;
    }
    float colX = q.x - ambient_frame.x;
    float colId = floor(colX / 18.0f);
    float2 param = float2(colId, 47.299999237060546875f);
    float colHash = hash12(param);
    float spoutSceneX = (((colId + 0.180000007152557373046875f) + (0.63999998569488525390625f * colHash)) * 18.0f) + ambient_frame.x;
    float dxScene = q.x - spoutSceneX;
    if (abs(dxScene) > 1.7999999523162841796875f)
    {
        return 0.0f.xxxx;
    }
    float spoutPxX = ambient_view.x + (spoutSceneX * scale);
    bool _2814 = spoutPxX < 2.0f;
    bool _2823;
    if (!_2814)
    {
        _2823 = spoutPxX >= (ambient_extent.x - 2.0f);
    }
    else
    {
        _2823 = _2814;
    }
    if (_2823)
    {
        return 0.0f.xxxx;
    }
    float2 param_1 = pixel;
    float4 cHere = atmosPosAt(param_1);
    float4 param_2 = cHere;
    float keyPixel = atmosMeshKey(param_2);
    bool found = false;
    float foundDy = 0.0f;
    float eaveKey = 0.0f;
    float param_6;
    for (int i = 0; i <= 13; i++)
    {
        float dy = 1.0f + (4.0f * float(i));
        float candY = pixel.y - (dy * scale);
        if (candY < 2.0f)
        {
            break;
        }
        float2 param_3 = float2(spoutPxX, candY);
        float4 cUp = atmosPosAt(param_3);
        bool _2872 = cUp.w < 0.25f;
        bool _2884;
        if (_2872)
        {
            _2884 = cUp.z > ((keyPixel + (0.0199999995529651641845703125f * dy)) + 0.119999997317790985107421875f);
        }
        else
        {
            _2884 = _2872;
        }
        if (_2884)
        {
            float candKey = 0.0f;
            float2 param_4 = float2(spoutPxX, candY);
            float param_5 = scale;
            bool _2895 = isExposedRoofAt(param_4, param_5, param_6);
            candKey = param_6;
            if (_2895)
            {
                found = true;
                foundDy = dy;
                eaveKey = candKey;
                break;
            }
        }
    }
    if (!found)
    {
        return 0.0f.xxxx;
    }
    float lo = max(0.0f, foundDy - 4.0f);
    float hi = foundDy;
    float param_9;
    for (int k = 0; k < 3; k++)
    {
        float mid = 0.5f * (lo + hi);
        float candKey_1 = 0.0f;
        float2 param_7 = float2(spoutPxX, pixel.y - (mid * scale));
        float param_8 = scale;
        bool _2941 = isExposedRoofAt(param_7, param_8, param_9);
        candKey_1 = param_9;
        if (_2941)
        {
            hi = mid;
            eaveKey = candKey_1;
        }
        else
        {
            lo = mid;
        }
    }
    float eaveDy = hi;
    float2 belowPx1 = float2(spoutPxX, pixel.y - ((eaveDy - 3.5f) * scale));
    float2 belowPx2 = float2(spoutPxX, pixel.y - ((eaveDy - 7.0f) * scale));
    float dummyKey = 0.0f;
    float2 param_10 = belowPx1;
    float param_11 = scale;
    float param_12;
    bool _2981 = isExposedRoofAt(param_10, param_11, param_12);
    dummyKey = param_12;
    bool _2993;
    if (!_2981)
    {
        float2 param_13 = belowPx2;
        float param_14 = scale;
        float param_15;
        bool _2991 = isExposedRoofAt(param_13, param_14, param_15);
        dummyKey = param_15;
        _2993 = _2991;
    }
    else
    {
        _2993 = _2981;
    }
    if (_2993)
    {
        return 0.0f.xxxx;
    }
    float2 param_16 = belowPx1;
    float4 param_17 = atmosPosAt(param_16);
    float belowKey = atmosMeshKey(param_17);
    if ((eaveKey - belowKey) <= 0.1599999964237213134765625f)
    {
        return 0.0f.xxxx;
    }
    float fallDist = eaveDy;
    float keyDrop = eaveKey - (0.0199999995529651641845703125f * fallDist);
    if (keyDrop <= (keyPixel + 0.119999997317790985107421875f))
    {
        return 0.0f.xxxx;
    }
    float eaveSceneY = q.y - fallDist;
    float eaveBucket = floor((eaveSceneY - ambient_frame.y) / 16.0f);
    float2 param_18 = float2(colId, eaveBucket + 19.299999237060546875f);
    float spoutSeed = hash12(param_18);
    if (spoutSeed > (0.319999992847442626953125f + (0.37999999523162841796875f * dripDrive)))
    {
        return 0.0f.xxxx;
    }
    float2 param_19 = float2(colId + 11.69999980926513671875f, eaveBucket + 71.09999847412109375f);
    float period = 1.85000002384185791015625f * (0.7200000286102294921875f + (0.64999997615814208984375f * hash12(param_19)));
    float2 param_20 = float2(colId + 37.09999847412109375f, eaveBucket + 5.900000095367431640625f);
    float phaseOff = hash12(param_20);
    float phase = frac((time / period) + phaseOff);
    bool hanging = phase < 0.20000000298023223876953125f;
    float dropY = 0.0f;
    float rx = 0.0f;
    float ry = 0.0f;
    float fade = 0.0f;
    if (hanging)
    {
        float swell = smoothstep(0.0f, 0.180000007152557373046875f, phase);
        dropY = 0.550000011920928955078125f + ((0.75f * swell) * swell);
        rx = lerp(0.2800000011920928955078125f, 0.439999997615814208984375f, swell);
        ry = lerp(0.449999988079071044921875f, 0.949999988079071044921875f, swell);
        fade = swell;
    }
    else
    {
        if (phase < 0.839999973773956298828125f)
        {
            float t = (phase - 0.20000000298023223876953125f) / 0.63999998569488525390625f;
            dropY = 1.2999999523162841796875f + ((46.0f * t) * t);
            rx = lerp(0.4000000059604644775390625f, 0.2800000011920928955078125f, t);
            ry = lerp(1.39999997615814208984375f, 4.400000095367431640625f, t);
            fade = 1.0f - smoothstep(0.7200000286102294921875f, 1.0f, t);
        }
        else
        {
            return 0.0f.xxxx;
        }
    }
    float effRx = max(rx, 0.36000001430511474609375f / scale);
    float dropX = clamp((ambient_tone.y * dropY) * 0.0500000007450580596923828125f, -0.5f, 0.5f);
    float2 rel = float2(dxScene - dropX, fallDist - dropY);
    float vPos = clamp(rel.y / max(ry, 0.20000000298023223876953125f), -1.0f, 1.0f);
    float _3172;
    if (rel.y < 0.0f)
    {
        _3172 = lerp(1.0f, 0.37999999523162841796875f, -vPos);
    }
    else
    {
        _3172 = lerp(1.0f, 0.819999992847442626953125f, vPos);
    }
    float taper = _3172;
    float d = length(float2(rel.x / max(effRx * taper, 0.14000000059604644775390625f), rel.y / max(ry, 0.20000000298023223876953125f)));
    float aa = 0.5f / scale;
    float body = ((1.0f - smoothstep(1.0f - aa, 1.0f + aa, d)) * fade) * zoomFade;
    if (body <= 0.004999999888241291046142578125f)
    {
        return 0.0f.xxxx;
    }
    float _3221;
    if (hanging)
    {
        _3221 = lerp(0.550000011920928955078125f, 1.0f, smoothstep(-0.85000002384185791015625f, 0.550000011920928955078125f, vPos));
    }
    else
    {
        _3221 = smoothstep(-1.0f, 0.449999988079071044921875f, vPos);
    }
    float tailGrad = _3221;
    float coreGrad = 1.0f - smoothstep(0.1500000059604644775390625f, 0.980000019073486328125f, d);
    float2 glintPos = float2(rel.x / max(effRx * 0.7200000286102294921875f, 0.14000000059604644775390625f), (rel.y - (ry * 0.319999992847442626953125f)) / max(ry * 0.4799999892711639404296875f, 0.180000007152557373046875f));
    float glint = exp((-dot(glintPos, glintPos)) * 2.400000095367431640625f) * body;
    float rim = smoothstep(0.550000011920928955078125f, 0.980000019073486328125f, d) * body;
    float2 param_21 = q;
    float param_22 = keyDrop;
    bool param_23 = false;
    float2 param_24 = ambient_frame.xy;
    float3 drop = lotPoint(param_21, param_22, param_23, param_24);
    float3 param_25 = drop;
    float3 param_26 = localLight;
    float3 param_27 = fallingLight(param_25, param_26);
    float param_28 = flash;
    float4 dripShade = rainLight(param_27, param_28);
    float streakCover = ((body * tailGrad) * (0.14000000059604644775390625f + (0.100000001490116119384765625f * dripDrive))) * (0.64999997615814208984375f + (0.3499999940395355224609375f * coreGrad));
    float glintCover = glint * (0.14000000059604644775390625f + (0.07999999821186065673828125f * dripDrive));
    float darkRim = rim * (0.07999999821186065673828125f + (0.039999999105930328369140625f * dripDrive));
    float3 waterCol = float3(0.660000026226043701171875f, 0.7400000095367431640625f, 0.839999973773956298828125f) * dripShade.xyz;
    float3 glintCol = float3(0.800000011920928955078125f, 0.86000001430511474609375f, 0.939999997615814208984375f) * dripShade.xyz;
    float3 premulRgb = (waterCol * streakCover) + (glintCol * glintCover);
    float outAlpha = clamp((streakCover + glintCover) + darkRim, 0.0f, 0.37999999523162841796875f);
    return float4(premulRgb, outAlpha) * dripShade.w;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _578;
    if (orientation == 1)
    {
        _578 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _592;
        if (orientation == 2)
        {
            _592 = size - camera;
        }
        else
        {
            float2 _602;
            if (orientation == 3)
            {
                _602 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _602 = camera;
            }
            _592 = _602;
        }
        _578 = _592;
    }
    return _578;
}

float rainSurface(float2 camera, float fallback, bool hideCovered)
{
    float2 param = camera;
    float2 source = lotSource(param);
    bool _3466 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _3476;
    if (!_3466)
    {
        _3476 = any(bool2(source.x >= ambient_drift.zw.x, source.y >= ambient_drift.zw.y));
    }
    else
    {
        _3476 = _3466;
    }
    if (_3476)
    {
        return fallback;
    }
    uint _3484_dummy_parameter;
    int2 size = int2(spvTextureSize(overheadMap, uint(0), _3484_dummy_parameter));
    bool _3491 = size.y >= (2 * size.x);
    bool _3497;
    if (_3491)
    {
        _3497 = size.x > 1;
    }
    else
    {
        _3497 = _3491;
    }
    bool extended = _3497;
    if (extended)
    {
        size.y /= 2;
    }
    int2 at = min(int2((source * float2(size)) / ambient_drift.zw), (size - int2(1, 1)));
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return fallback;
    }
    float base = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    bool _3552;
    if (hideCovered)
    {
        _3552 = (data.x & 1) != 0;
    }
    else
    {
        _3552 = hideCovered;
    }
    if (_3552)
    {
        return 100000.0f;
    }
    float top = float(max(0, (data.w - 2))) / (extended ? 4.0f : 8.0f);
    if ((data.x & 33) != 0)
    {
        top = max(top, 2.9500000476837158203125f);
    }
    return base + top;
}

float4 fallingRain(float2 pixel, float scale, float time, float rain, float4 surfPos, float3 localLight, float flash)
{
    bool _3581 = rain <= 0.004999999888241291046142578125f;
    bool _3588;
    if (!_3581)
    {
        _3588 = surfPos.w >= 0.75f;
    }
    else
    {
        _3588 = _3581;
    }
    bool _3595;
    if (!_3588)
    {
        _3595 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _3595 = _3588;
    }
    if (_3595)
    {
        return 0.0f.xxxx;
    }
    float2 scene = surfPos.xy - ambient_frame.xy;
    bool terrain = surfPos.w > 0.25f;
    float groundD = surfPos.z;
    if (!terrain)
    {
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _3626;
        if (ground < 1.0f)
        {
            _3626 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        else
        {
            _3626 = (scene.y + (40.0f * ambient_contact.w)) / 16.0f;
        }
        groundD = _3626;
    }
    float groundZ = ((16.0f * groundD) - scene.y) / 40.0f;
    float wind = clamp(ambient_tone.y * (3.400000095367431640625f + (3.2000000476837158203125f * rain)), -0.37999999523162841796875f, 0.37999999523162841796875f);
    float first = floor(groundD / 3.83500003814697265625f) + 1.0f;
    float coverage = 0.0f;
    float strongest = 0.0f;
    float3 head = 0.0f.xxx;
    for (int i = 0; i < 5; i++)
    {
        float plane = first + float(i);
        float depth = plane * 3.83500003814697265625f;
        float height = ((16.0f * depth) - scene.y) / 40.0f;
        bool _3695 = !terrain;
        bool _3705;
        if (_3695)
        {
            _3705 = (depth + (0.800000011920928955078125f * height)) <= surfPos.z;
        }
        else
        {
            _3705 = _3695;
        }
        if (_3705)
        {
            continue;
        }
        float2 param = float2(plane, 3.400000095367431640625f);
        float layer = hash12(param);
        float slope = (wind * (0.7200000286102294921875f + (0.519999980926513671875f * layer))) + (0.0350000001490116119384765625f * (layer - 0.5f));
        float lane = ((scene.x + ((slope * height) * 40.0f)) / 8.6000003814697265625f) + (layer * 9.69999980926513671875f);
        float2 column = float2(floor(lane), plane);
        float2 param_1 = column + 7.30000019073486328125f.xx;
        float rate = 5.19999980926513671875f + (3.900000095367431640625f * hash12(param_1));
        float2 param_2 = column + 32.700000762939453125f.xx;
        float cycle = ((height + (time * rate)) / 2.849999904632568359375f) + hash12(param_2);
        float trail = frac(cycle) * 2.849999904632568359375f;
        if (trail > 0.7599999904632568359375f)
        {
            continue;
        }
        float2 event = column + float2(floor(cycle), (-floor(cycle)) * 0.730000019073486328125f);
        float2 param_3 = event + 1.2999999523162841796875f.xx;
        trail -= (0.37999999523162841796875f * hash12(param_3));
        float2 param_4 = event + 19.700000762939453125f.xx;
        float size = hash12(param_4);
        float span = (0.100000001490116119384765625f + ((0.17000000178813934326171875f * size) * size)) * (0.699999988079071044921875f + (0.054999999701976776123046875f * rate));
        if ((trail < 0.0f) || (trail >= span))
        {
            continue;
        }
        float2 param_5 = event + 34.799999237060546875f.xx;
        float density = smoothstep(0.0f, 0.17000000178813934326171875f, (0.20000000298023223876953125f + (0.920000016689300537109375f * rain)) - hash12(param_5));
        if (density <= 0.0f)
        {
            continue;
        }
        float t = trail / span;
        float2 param_6 = event + 9.1000003814697265625f.xx;
        float dx = ((frac(lane) - 0.119999997317790985107421875f) - (0.7599999904632568359375f * hash12(param_6))) * 8.6000003814697265625f;
        float radius = ((0.23999999463558197021484375f + (0.180000007152557373046875f * size)) * (1.0f - (0.2800000011920928955078125f * t))) * sqrt(scale);
        float _line = (1.0f - smoothstep(max(0.0f, radius - 0.7200000286102294921875f), radius + 0.7200000286102294921875f, abs(dx) * scale)) * min(1.0f, radius * 2.099999904632568359375f);
        if (_line <= 0.004999999888241291046142578125f)
        {
            continue;
        }
        float u = ((scene.x - dx) + ((slope * trail) * 40.0f)) / 32.0f;
        float3 drop = float3(0.5f * (depth + u), 0.5f * (depth - u), height - trail);
        float2 param_7 = drop.xy;
        float param_8 = groundZ;
        bool param_9 = ambient_params.z < 0.5f;
        float clearance = drop.z - rainSurface(param_7, param_8, param_9);
        if (clearance <= 0.0f)
        {
            continue;
        }
        for (int story = 1; story <= 2; story++)
        {
            float eave = groundZ + (float(story) * 2.9500000476837158203125f);
            if (drop.z >= eave)
            {
                continue;
            }
            float2 upstream = drop.xy - (float2(1.0f, -1.0f) * ((slope * 0.625f) * (eave - drop.z)));
            float2 param_10 = upstream;
            float param_11 = groundZ;
            bool param_12 = false;
            if (rainSurface(param_10, param_11, param_12) >= (eave - 0.0599999986588954925537109375f))
            {
                clearance = 0.0f;
            }
        }
        float visibility = smoothstep(0.0f, 0.319999992847442626953125f, clearance) * (1.0f - smoothstep(2.9500000476837158203125f, 7.6700000762939453125f, height - groundZ));
        float taper = smoothstep(0.0f, 0.10999999940395355224609375f, t) * (1.0f - smoothstep(0.23999999463558197021484375f, 1.0f, t));
        float glint = 1.0f - smoothstep(0.0f, 0.12999999523162841796875f, abs(t - 0.14000000059604644775390625f));
        float weight = (((_line * (taper + (0.14000000059604644775390625f * glint))) * visibility) * density) * (0.4000000059604644775390625f + (0.4199999868869781494140625f * size));
        if (weight > strongest)
        {
            head = drop;
            strongest = weight;
        }
        coverage += weight;
    }
    if (coverage <= 0.00200000009499490261077880859375f)
    {
        return 0.0f.xxxx;
    }
    float3 param_13 = head;
    float3 param_14 = localLight;
    float3 param_15 = fallingLight(param_13, param_14);
    float param_16 = flash;
    float4 lit = rainLight(param_15, param_16);
    float _4059;
    if (ambient_season.x > 1.5f)
    {
        _4059 = smoothstep(0.0199999995529651641845703125f, 0.3499999940395355224609375f, ambient_season.y) * (1.0f - ambient_weather.w);
    }
    else
    {
        _4059 = 0.0f;
    }
    float snow = _4059;
    float3 tint = lerp(lit.xyz, float3(0.1599999964237213134765625f, 0.23999999463558197021484375f, 0.37999999523162841796875f), snow.xxx);
    float alpha = min(((coverage * lerp(0.23000000417232513427734375f, 0.319999992847442626953125f, rain)) * lit.w) * smoothstep(0.0f, 0.100000001490116119384765625f, rain), 0.4199999868869781494140625f);
    return float4(tint, lerp(0.7799999713897705078125f, 1.0f, snow)) * alpha;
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

float4 rainMist(float2 pixel, float3 _point, float rain, float time, float3 light)
{
    bool _3356 = ambient_sunLot.w <= 0.0f;
    bool _3369;
    if (!_3356)
    {
        bool _3362 = ambient_params.y > 0.5f;
        bool _3368;
        if (_3362)
        {
            _3368 = ambient_clouds.y < 0.5f;
        }
        else
        {
            _3368 = _3362;
        }
        _3369 = _3368;
    }
    else
    {
        _3369 = _3356;
    }
    if (_3369)
    {
        return 0.0f.xxxx;
    }
    float rise = max(0.0f, _point.z - ambient_contact.w);
    float _distance = (((0.64999997615814208984375f * ambient_extent.y) - pixel.y) / ambient_view.z) - (40.0f * rise);
    float farSide = smoothstep(0.0f, 620.0f, _distance);
    float density = smoothstep(0.100000001490116119384765625f, 0.949999988079071044921875f, rain) * (0.0040000001899898052215576171875f + (0.046999998390674591064453125f * farSide));
    if (density < 0.0005000000237487256526947021484375f)
    {
        return 0.0f.xxxx;
    }
    float2 param = _point.xy;
    float2 field = (lotSource(param) * float2(0.104999996721744537353515625f, 0.1500000059604644775390625f)) - (float2(0.0240000002086162567138671875f, 0.010999999940395355224609375f) * time);
    float2 param_1 = field;
    float3 param_2 = light;
    float veil = (density * (0.4000000059604644775390625f + (0.60000002384185791015625f * valueNoise(param_1)))) * (1.0f - (0.64999997615814208984375f * lampWarmth(param_2)));
    float3 mist = lerp(float3(0.4000000059604644775390625f, 0.5099999904632568359375f, 0.60000002384185791015625f), float3(0.04500000178813934326171875f, 0.06599999964237213134765625f, 0.1019999980926513671875f), ambient_weather.w.xxx);
    return float4(mist, 1.0f) * veil;
}

bool pavedGround(float2 camera, float2 lot)
{
    bool _4157 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _4169;
    if (!_4157)
    {
        float2 _4166 = ambient_drift.zw - 1.0f.xx;
        _4169 = any(bool2(lot.x >= _4166.x, lot.y >= _4166.y));
    }
    else
    {
        _4169 = _4157;
    }
    if (_4169)
    {
        float margin = ambient_seasonExtra2.w;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _4190 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _4201;
        if (!_4190)
        {
            uint _4198_dummy_parameter;
            int2 _4198 = int2(spvTextureSize(surMask, uint(0), _4198_dummy_parameter));
            _4201 = any(bool2(at.x >= _4198.x, at.y >= _4198.y));
        }
        else
        {
            _4201 = _4190;
        }
        if (_4201)
        {
            return false;
        }
        int bits = int((surMask.Load(int3(at, 0)).x * 255.0f) + 0.5f);
        bool paved = (bits & 80) != 0;
        bool waterOrSidewalk = (bits & 160) != 0;
        return paved && (!waterOrSidewalk);
    }
    float2 at_1 = camera + ambient_frame.w.xx;
    int2 param = int2(floor(at_1));
    int param_1 = 2;
    int param_2 = 0;
    int bits_1 = maskCatAt(param, param_1, param_2);
    if ((bits_1 & 176) != 16)
    {
        return false;
    }
    int part = bits_1 & 7;
    if (part == 0)
    {
        return true;
    }
    float2 _4261;
    if (part == 1)
    {
        _4261 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _4267;
        if (part == 2)
        {
            _4267 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _4275 = (part == 3).xx;
            _4267 = float2(_4275.x ? (-1.0f).xx.x : 1.0f.xx.x, _4275.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _4261 = _4267;
    }
    float2 toward = _4261;
    return dot(frac(at_1) - 0.5f.xx, toward) >= 0.0f;
}

float2 cameraFromLot(float2 lot)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _4114;
    if (orientation == 1)
    {
        _4114 = float2(size.y - lot.y, lot.x);
    }
    else
    {
        float2 _4128;
        if (orientation == 2)
        {
            _4128 = size - lot;
        }
        else
        {
            float2 _4137;
            if (orientation == 3)
            {
                _4137 = float2(lot.y, size.x - lot.x);
            }
            else
            {
                _4137 = lot;
            }
            _4128 = _4137;
        }
        _4114 = _4128;
    }
    return _4114;
}

float sprayBead(float2 _point, float2 velocity, float age, float width)
{
    float flight = min(age * 1.5f, 1.0f);
    float2 d = _point - (velocity * float2(flight, flight * (1.0f - flight)));
    float settle = smoothstep(0.519999980926513671875f, 0.7799999713897705078125f, age);
    d *= lerp(float2(1.0f, 0.86000001430511474609375f), float2(0.64999997615814208984375f, 1.2200000286102294921875f), settle.xx);
    float fade = smoothstep(0.0f, 0.100000001490116119384765625f, age) * (1.0f - smoothstep(0.23999999463558197021484375f, 1.0f, age));
    return (1.0f - smoothstep(0.0f, width, length(d))) * fade;
}

float4 rainImpacts(float2 pixel, float scale, float time, float rain, float water, float4 surfPos, float3 localLight, float flash)
{
    float zoomFade = smoothstep(0.2800000011920928955078125f, 1.4500000476837158203125f, scale);
    bool _4338 = (zoomFade <= 0.00999999977648258209228515625f) || (rain <= 0.0199999995529651641845703125f);
    bool _4345;
    if (!_4338)
    {
        _4345 = surfPos.w >= 0.75f;
    }
    else
    {
        _4345 = _4338;
    }
    bool _4352;
    if (!_4345)
    {
        _4352 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _4352 = _4345;
    }
    if (_4352)
    {
        return 0.0f.xxxx;
    }
    bool ground = surfPos.w > 0.25f;
    float2 param = surfPos.xy;
    float param_1 = surfPos.z;
    bool param_2 = ground;
    float2 param_3 = ambient_frame.xy;
    float3 surf = lotPoint(param, param_1, param_2, param_3);
    bool _4375 = !ground;
    bool _4389;
    if (_4375)
    {
        float2 param_4 = surf.xy;
        float param_5 = surf.z;
        _4389 = (surf.z - terrainBaseAt(param_4, param_5)) <= 3.0f;
    }
    else
    {
        _4389 = _4375;
    }
    if (_4389)
    {
        return 0.0f.xxxx;
    }
    float2 param_6 = surf.xy;
    float2 lot = lotSource(param_6);
    float pool = 0.0f;
    bool _4408;
    if (ground)
    {
        float2 param_7 = surf.xy;
        float2 param_8 = lot;
        _4408 = pavedGround(param_7, param_8);
    }
    else
    {
        _4408 = ground;
    }
    if (_4408)
    {
        float _4414;
        if (ambient_params.y > 0.5f)
        {
            _4414 = water;
        }
        else
        {
            _4414 = smoothstep(0.119999997317790985107421875f, 0.85000002384185791015625f, ambient_weather.y);
        }
        pool = _4414;
    }
    float splash = 0.0f;
    float ripple = 0.0f;
    float trough = 0.0f;
    float2x2 _4446;
    for (int layer = 0; layer < 2; layer++)
    {
        float frequency = (layer == 0) ? 1.2799999713897705078125f : 2.190000057220458984375f;
        if (layer == 0)
        {
            _4446 = float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f));
        }
        else
        {
            _4446 = float2x2(float2(0.959999978542327880859375f, -0.2800000011920928955078125f), float2(0.2800000011920928955078125f, 0.959999978542327880859375f));
        }
        float2x2 basis = _4446;
        float2 g = (mul(lot, basis) * frequency) + (float2(17.299999237060546875f, 9.1000003814697265625f) * float(layer));
        float2 cell = floor(g);
        float2 param_9 = cell + (37.5f * float(layer)).xx;
        float seed = hash12(param_9);
        float rate = ((layer == 0) ? 1.03999996185302734375f : 1.46000003814697265625f) + (0.449999988079071044921875f * seed);
        float phase = (time * rate) + (seed * 23.700000762939453125f);
        float2 event = cell + (float2(1.37000000476837158203125f, -2.9100000858306884765625f) * floor(phase));
        float2 param_10 = event + 3.099999904632568359375f.xx;
        if (hash12(param_10) > (rain * (0.319999992847442626953125f + (0.23999999463558197021484375f * pool))))
        {
            continue;
        }
        float t = frac(phase);
        float age = t / rate;
        if ((age > 0.319999992847442626953125f) && (pool < 0.07999999821186065673828125f))
        {
            continue;
        }
        float2 param_11 = event + 7.900000095367431640625f.xx;
        float2 param_12 = event + 31.3999996185302734375f.xx;
        float2 jitter = float2(hash12(param_11), hash12(param_12));
        float2 d = mul(basis, (frac(g) - 0.310000002384185791015625f.xx) - (jitter * 0.37999999523162841796875f));
        float r = length(d);
        if (r > 0.310000002384185791015625f)
        {
            continue;
        }
        float2 param_13 = d;
        float2 param_14 = 0.0f.xx;
        float2 view = cameraFromLot(param_13) - cameraFromLot(param_14);
        float2 iso = float2(view.x - view.y, view.x + view.y) * 0.707107007503509521484375f;
        float px = frequency / (45.255001068115234375f * scale);
        float2 param_15 = event + 56.40000152587890625f.xx;
        float lean = (2.0f * hash12(param_15)) - 1.0f;
        float2 param_16 = event + 11.6000003814697265625f.xx;
        float mass = hash12(param_16);
        float lifetime = 0.23000000417232513427734375f + (0.0900000035762786865234375f * mass);
        if (age < lifetime)
        {
            float2 _point = float2(iso.x, 0.5f * iso.y);
            float width = (frequency * (0.00449999980628490447998046875f + (0.0024999999441206455230712890625f * mass))) + (0.680000007152557373046875f * px);
            float lift = 0.085000000894069671630859375f + (0.119999997317790985107421875f * mass);
            float side = (0.07500000298023223876953125f * lean) + (0.180000007152557373046875f * ambient_tone.y);
            float2 param_17 = _point;
            float2 param_18 = float2(side, -lift);
            float param_19 = age / lifetime;
            float param_20 = width;
            float spray = sprayBead(param_17, param_18, param_19, param_20);
            if ((pool > 0.07999999821186065673828125f) && (mass > 0.4799999892711639404296875f))
            {
                float2 param_21 = _point;
                float2 param_22 = float2((-side) * 0.829999983310699462890625f, (-lift) * 0.62000000476837158203125f);
                float param_23 = age / (0.7799999713897705078125f * lifetime);
                float param_24 = width * 0.87999999523162841796875f;
                spray = max(spray, 0.63999998569488525390625f * sprayBead(param_21, param_22, param_23, param_24));
            }
            splash += (spray * ((0.4199999868869781494140625f + (0.3300000131130218505859375f * mass)) + (0.1500000059604644775390625f * pool)));
        }
        if (pool < 0.07999999821186065673828125f)
        {
            continue;
        }
        float radius = ((0.14000000059604644775390625f + (0.085000000894069671630859375f * mass)) * t) * (1.7200000286102294921875f - (0.7200000286102294921875f * t));
        float2 dir = iso / max(r, 0.001000000047497451305389404296875f).xx;
        float width_1 = (0.00650000013411045074462890625f * frequency) + (px * (0.64999997615814208984375f + (0.579999983310699462890625f * abs(dir.y))));
        float offset = (r - radius) / width_1;
        float crest = 1.0f - smoothstep(0.0f, 1.0f, abs(offset));
        float shadow = 1.0f - smoothstep(0.0f, 1.2000000476837158203125f, abs(offset + 1.0499999523162841796875f));
        float facing = dot(dir, normalize(float2(lean * 0.7599999904632568359375f, 1.0f)));
        float glint = 0.07999999821186065673828125f + (((0.920000016689300537109375f * facing) * facing) * (0.7200000286102294921875f + (0.2800000011920928955078125f * facing)));
        float fade = smoothstep(0.0199999995529651641845703125f, 0.1599999964237213134765625f, t) * (1.0f - smoothstep(0.180000007152557373046875f, 0.89999997615814208984375f, t));
        float energy = fade * (0.62000000476837158203125f + (0.37999999523162841796875f * mass));
        ripple += ((energy * glint) * crest);
        trough += ((energy * (1.08000004291534423828125f - (0.540000021457672119140625f * glint))) * shadow);
    }
    float strength = ((0.12999999523162841796875f * splash) + ((0.070000000298023223876953125f * ripple) * pool)) * zoomFade;
    float shade = ((0.078000001609325408935546875f * trough) * pool) * zoomFade;
    if ((strength + shade) < 0.00200000009499490261077880859375f)
    {
        return 0.0f.xxxx;
    }
    if (!ground)
    {
        float2 param_25 = pixel;
        float param_26 = scale;
        float param_27;
        bool _4851 = isExposedRoofAt(param_25, param_26, param_27);
        float roofKey = param_27;
        if (!_4851)
        {
            return 0.0f.xxxx;
        }
    }
    float3 _4861;
    if (ambient_params.y < 0.00999999977648258209228515625f)
    {
        float3 param_28 = surf;
        _4861 = classicRainLight(param_28);
    }
    else
    {
        _4861 = localLight;
    }
    float3 light = _4861;
    float3 param_29 = light;
    float param_30 = flash;
    float4 lit = rainLight(param_29, param_30);
    float _4880;
    if (ambient_season.x > 1.5f)
    {
        _4880 = smoothstep(0.0199999995529651641845703125f, 0.3499999940395355224609375f, ambient_season.y) * (1.0f - ambient_weather.w);
    }
    else
    {
        _4880 = 0.0f;
    }
    float snow = _4880;
    float3 tint = lerp(lit.xyz, float3(0.180000007152557373046875f, 0.2599999904632568359375f, 0.4000000059604644775390625f), snow.xxx);
    float alpha = min((strength * lit.w) * (1.0f + snow), 0.4799999892711639404296875f);
    return float4(tint * alpha, alpha + (shade * (1.0f - alpha)));
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _985 = size.x <= 0.0f;
    bool _992;
    if (!_985)
    {
        _992 = size.y <= 0.0f;
    }
    else
    {
        _992 = _985;
    }
    if (_992)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1005;
    if (orientation == 1)
    {
        _1005 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1019;
        if (orientation == 2)
        {
            _1019 = size - _point;
        }
        else
        {
            float2 _1028;
            if (orientation == 3)
            {
                _1028 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1028 = _point;
            }
            _1019 = _1028;
        }
        _1005 = _1019;
    }
    float2 source = _1005;
    uint _1047_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1047_dummy_parameter));
    bool _1054 = mapSize.y >= (mapSize.x * 2);
    bool _1060;
    if (_1054)
    {
        _1060 = mapSize.x > 1;
    }
    else
    {
        _1060 = _1054;
    }
    int2 _1061;
    if (_1060)
    {
        _1061 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1061 = mapSize;
    }
    int2 baseSize = _1061;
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

float3 fallenLeafColorSrgb(float hueSeed, float speciesHue)
{
    float s = clamp(hueSeed, 0.0f, 1.0f);
    float h = clamp(speciesHue, 0.0f, 1.0f);
    float3 _4933;
    if (s < 0.3400000035762786865234375f)
    {
        _4933 = lerp(float3(0.944999992847442626953125f, 0.86699998378753662109375f, 0.25499999523162841796875f), float3(0.8980000019073486328125f, 0.709999978542327880859375f, 0.17299999296665191650390625f), (s / 0.3400000035762786865234375f).xxx);
    }
    else
    {
        float3 _4951;
        if (s < 0.7200000286102294921875f)
        {
            _4951 = lerp(float3(0.8980000019073486328125f, 0.709999978542327880859375f, 0.17299999296665191650390625f), float3(0.834999978542327880859375f, 0.564999997615814208984375f, 0.16500000655651092529296875f), ((s - 0.3400000035762786865234375f) / 0.37999999523162841796875f).xxx);
        }
        else
        {
            _4951 = lerp(float3(0.834999978542327880859375f, 0.564999997615814208984375f, 0.16500000655651092529296875f), float3(0.68599998950958251953125f, 0.4550000131130218505859375f, 0.1410000026226043701171875f), ((s - 0.7200000286102294921875f) / 0.2800000011920928955078125f).xxx);
        }
        _4933 = _4951;
    }
    float3 goldLeaf = _4933;
    float3 _4978;
    if (s < 0.2800000011920928955078125f)
    {
        _4978 = lerp(float3(0.953000009059906005859375f, 0.834999978542327880859375f, 0.23499999940395355224609375f), float3(0.944999992847442626953125f, 0.587999999523162841796875f, 0.14499999582767486572265625f), (s / 0.2800000011920928955078125f).xxx);
    }
    else
    {
        float3 _4994;
        if (s < 0.63999998569488525390625f)
        {
            _4994 = lerp(float3(0.944999992847442626953125f, 0.587999999523162841796875f, 0.14499999582767486572265625f), float3(0.893999993801116943359375f, 0.3449999988079071044921875f, 0.097999997437000274658203125f), ((s - 0.2800000011920928955078125f) / 0.36000001430511474609375f).xxx);
        }
        else
        {
            _4994 = lerp(float3(0.893999993801116943359375f, 0.3449999988079071044921875f, 0.097999997437000274658203125f), float3(0.681999981403350830078125f, 0.23499999940395355224609375f, 0.08200000226497650146484375f), ((s - 0.63999998569488525390625f) / 0.36000001430511474609375f).xxx);
        }
        _4978 = _4994;
    }
    float3 spellboundLeaf = _4978;
    float3 _5020;
    if (s < 0.319999992847442626953125f)
    {
        _5020 = lerp(float3(0.94900000095367431640625f, 0.6549999713897705078125f, 0.18400000035762786865234375f), float3(0.88999998569488525390625f, 0.3490000069141387939453125f, 0.105999998748302459716796875f), (s / 0.319999992847442626953125f).xxx);
    }
    else
    {
        float3 _5038;
        if (s < 0.699999988079071044921875f)
        {
            _5038 = lerp(float3(0.88999998569488525390625f, 0.3490000069141387939453125f, 0.105999998748302459716796875f), float3(0.757000029087066650390625f, 0.208000004291534423828125f, 0.078000001609325408935546875f), ((s - 0.319999992847442626953125f) / 0.37999999523162841796875f).xxx);
        }
        else
        {
            _5038 = lerp(float3(0.757000029087066650390625f, 0.208000004291534423828125f, 0.078000001609325408935546875f), float3(0.545000016689300537109375f, 0.14900000393390655517578125f, 0.0670000016689300537109375f), ((s - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
        }
        _5020 = _5038;
    }
    float3 scarletLeaf = _5020;
    float3 _5065;
    if (s < 0.3400000035762786865234375f)
    {
        _5065 = lerp(float3(0.819999992847442626953125f, 0.4510000050067901611328125f, 0.45899999141693115234375f), float3(0.681999981403350830078125f, 0.31400001049041748046875f, 0.324999988079071044921875f), (s / 0.3400000035762786865234375f).xxx);
    }
    else
    {
        float3 _5081;
        if (s < 0.699999988079071044921875f)
        {
            _5081 = lerp(float3(0.681999981403350830078125f, 0.31400001049041748046875f, 0.324999988079071044921875f), float3(0.5490000247955322265625f, 0.2199999988079071044921875f, 0.231000006198883056640625f), ((s - 0.3400000035762786865234375f) / 0.36000001430511474609375f).xxx);
        }
        else
        {
            _5081 = lerp(float3(0.5490000247955322265625f, 0.2199999988079071044921875f, 0.231000006198883056640625f), float3(0.3959999978542327880859375f, 0.14499999582767486572265625f, 0.157000005245208740234375f), ((s - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
        }
        _5065 = _5081;
    }
    float3 burgundyLeaf = _5065;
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

float4 treeFallingLeaves(float2 q, float scale, float time, float4 surfPos, float3 localLight)
{
    bool _5144 = ambient_season.x <= 0.5f;
    bool _5151;
    if (!_5144)
    {
        _5151 = ambient_season.x >= 1.5f;
    }
    else
    {
        _5151 = _5144;
    }
    bool _5158;
    if (!_5151)
    {
        _5158 = ambient_season.y <= 0.25f;
    }
    else
    {
        _5158 = _5151;
    }
    if (_5158)
    {
        return 0.0f.xxxx;
    }
    uint _5166_dummy_parameter;
    int2 trailSize = int2(spvTextureSize(trailMap, uint(0), _5166_dummy_parameter));
    uint _5171_dummy_parameter;
    int2 outSize = int2(spvTextureSize(outFloraMap, uint(0), _5171_dummy_parameter));
    bool _5175 = trailSize.x > 4;
    bool _5185;
    if (_5175)
    {
        _5185 = abs(trailMap.Load(int3(int2(0, 0), 0)).w - 0.5f) < 0.180000007152557373046875f;
    }
    else
    {
        _5185 = _5175;
    }
    bool hasInTrail = _5185;
    bool _5190 = ambient_prevView.w > 0.5f;
    bool _5196;
    if (_5190)
    {
        _5196 = ambient_prevView.x > 0.0f;
    }
    else
    {
        _5196 = _5190;
    }
    bool _5202;
    if (_5196)
    {
        _5202 = outSize.x > 4;
    }
    else
    {
        _5202 = _5196;
    }
    bool hasOutFlora = _5202;
    if ((!hasInTrail) && (!hasOutFlora))
    {
        return 0.0f.xxxx;
    }
    float3 _5215;
    if (surfPos.w < 0.75f)
    {
        float2 param = surfPos.xy;
        float param_1 = surfPos.z;
        bool param_2 = surfPos.w > 0.25f;
        float2 param_3 = ambient_frame.xy;
        _5215 = lotPoint(param, param_1, param_2, param_3);
    }
    else
    {
        _5215 = 0.0f.xxx;
    }
    float3 surf = _5215;
    float4 param_4 = surfPos;
    float surfKey = atmosMeshKey(param_4);
    float _5243;
    if (surfPos.w > 0.25f)
    {
        _5243 = surf.z;
    }
    else
    {
        float2 param_5 = surf.xy;
        float param_6 = ambient_contact.w;
        _5243 = terrainBaseClamped(param_5, param_6);
    }
    float surfGroundFallback = _5243;
    float _5261;
    if (surfPos.w < 0.75f)
    {
        float2 param_7 = surf.xy;
        float param_8 = surfGroundFallback;
        _5261 = terrainBaseAt(param_7, param_8);
    }
    else
    {
        _5261 = ambient_contact.w;
    }
    float refBaseZ = _5261;
    float u = (q.x - ambient_frame.x) / 32.0f;
    float localY = q.y - ambient_frame.y;
    float midH = refBaseZ + 1.5f;
    float midD = (localY + (40.0f * midH)) / 16.0f;
    float2 midCam = float2(0.5f * (midD + u), 0.5f * (midD - u));
    float2 param_9 = midCam;
    float2 midLot = lotSource(param_9);
    float2 lotSize = ambient_drift.zw;
    float2 baseCell = floor(midLot / 3.0f.xx);
    float spawnProb = clamp((ambient_season.y - 0.25f) * 0.800000011920928955078125f, 0.0f, 0.550000011920928955078125f);
    float dayDim = lerp(1.0f, 0.2800000011920928955078125f, ambient_weather.w);
    float4 acc = 0.0f.xxxx;
    float _5814;
    float _5848;
    float3 _5884;
    for (int oy = -1; oy <= 1; oy++)
    {
        for (int ox = -1; ox <= 1; ox++)
        {
            float2 cell = baseCell + float2(float(ox), float(oy));
            float2 param_10 = cell + float2(17.299999237060546875f, 41.90000152587890625f);
            float period = 16.0f + (10.0f * hash12(param_10));
            float2 param_11 = cell + float2(53.09999847412109375f, 7.69999980926513671875f);
            float phase = hash12(param_11);
            float cycleT = (time / period) + phase;
            float cycleId = floor(cycleT);
            float cycleFrac = frac(cycleT);
            float2 param_12 = (cell * 1.37000000476837158203125f) + float2(cycleId * 13.1000003814697265625f, 29.700000762939453125f);
            float rSpawn = hash12(param_12);
            if (rSpawn > spawnProb)
            {
                continue;
            }
            float2 param_13 = cell + float2(cycleId * 7.30000019073486328125f, 61.09999847412109375f);
            float fallDur = 3.7999999523162841796875f + (1.60000002384185791015625f * hash12(param_13));
            float activeFrac = fallDur / period;
            if (cycleFrac >= activeFrac)
            {
                continue;
            }
            float p = cycleFrac / activeFrac;
            float2 param_14 = cell + float2(cycleId * 19.700000762939453125f, 3.099999904632568359375f);
            float2 param_15 = cell + float2(11.30000019073486328125f, cycleId * 23.8999996185302734375f);
            float2 spawnLot = (cell + float2(hash12(param_14), hash12(param_15))) * 3.0f;
            bool _5453 = spawnLot.x >= (-0.5f);
            bool _5459;
            if (_5453)
            {
                _5459 = spawnLot.y >= (-0.5f);
            }
            else
            {
                _5459 = _5453;
            }
            bool _5468;
            if (_5459)
            {
                _5468 = spawnLot.x <= (lotSize.x + 0.5f);
            }
            else
            {
                _5468 = _5459;
            }
            bool _5477;
            if (_5468)
            {
                _5477 = spawnLot.y <= (lotSize.y + 0.5f);
            }
            else
            {
                _5477 = _5468;
            }
            bool inLot = _5477;
            float4 flora = 0.0f.xxxx;
            if (inLot && hasInTrail)
            {
                float2 texel = ((spawnLot + 1.0f.xx) * 32.0f) - 0.5f.xx;
                int2 tc = int2(floor(texel + 0.5f.xx));
                bool _5499 = any(bool2(tc.x < int2(0, 0).x, tc.y < int2(0, 0).y));
                bool _5507;
                if (!_5499)
                {
                    _5507 = any(bool2(tc.x >= trailSize.x, tc.y >= trailSize.y));
                }
                else
                {
                    _5507 = _5499;
                }
                if (_5507)
                {
                    continue;
                }
                flora = trailMap.Load(int3(tc, 0));
            }
            else
            {
                if (hasOutFlora)
                {
                    float2 texel_1 = ((spawnLot + ambient_prevView.yz) * ambient_prevView.x) - 0.5f.xx;
                    int2 tc_1 = int2(floor(texel_1 + 0.5f.xx));
                    bool _5538 = any(bool2(tc_1.x < int2(0, 0).x, tc_1.y < int2(0, 0).y));
                    bool _5546;
                    if (!_5538)
                    {
                        _5546 = any(bool2(tc_1.x >= outSize.x, tc_1.y >= outSize.y));
                    }
                    else
                    {
                        _5546 = _5538;
                    }
                    if (_5546)
                    {
                        continue;
                    }
                    flora = outFloraMap.Load(int3(tc_1, 0));
                }
                else
                {
                    continue;
                }
            }
            bool _5558 = flora.y < 0.3499999940395355224609375f;
            bool _5565;
            if (!_5558)
            {
                _5565 = flora.x > 0.3499999940395355224609375f;
            }
            else
            {
                _5565 = _5558;
            }
            if (_5565)
            {
                continue;
            }
            float2 param_16 = spawnLot;
            float2 spawnCam = cameraFromLot(param_16);
            float2 param_17 = spawnCam;
            float param_18 = refBaseZ;
            float leafBaseZ = terrainBaseAt(param_17, param_18);
            float2 param_19 = cell + float2(cycleId * 31.299999237060546875f, 47.09999847412109375f);
            float rH = hash12(param_19);
            float hStart = (leafBaseZ + 1.85000002384185791015625f) + (0.949999988079071044921875f * rH);
            float hEnd = leafBaseZ + 0.039999999105930328369140625f;
            float flutterFreq = 1.35000002384185791015625f + (0.75f * rH);
            float flutterPhase = (rSpawn * 6.28318023681640625f) * 7.0f;
            float swayArg = ((p * 6.28318023681640625f) * flutterFreq) + flutterPhase;
            float pVert = clamp(p + (0.02199999988079071044921875f * sin(swayArg * 2.0f)), 0.0f, 1.0f);
            float lh = lerp(hStart, hEnd, pVert);
            float windMag = 0.2800000011920928955078125f + (0.2599999904632568359375f * abs(ambient_tone.y));
            float2 driftDir = normalize(float2(0.75f, -0.449999988079071044921875f) + (float2(rH - 0.5f, frac(rSpawn * 17.299999237060546875f) - 0.5f) * 0.3499999940395355224609375f));
            float2 perpDir = float2(-driftDir.y, driftDir.x);
            float sway = (sin(swayArg) * 0.1599999964237213134765625f) * sin(p * 3.141590118408203125f);
            float2 leafLot = (spawnLot + (driftDir * (windMag * p))) + (perpDir * sway);
            float2 param_20 = leafLot;
            float2 leafCam = cameraFromLot(param_20);
            float3 param_21 = float3(leafCam, lh);
            float2 leafScene = sceneOf(param_21);
            float2 d = q - leafScene;
            if (dot(d, d) > 12.0f)
            {
                continue;
            }
            float3 param_22 = float3(leafCam, lh);
            if (architecturalExposure(param_22) <= 0.5f)
            {
                continue;
            }
            float leafKey = (leafCam.x + leafCam.y) + (0.800000011920928955078125f * lh);
            if (leafKey < (surfKey - 0.4000000059604644775390625f))
            {
                continue;
            }
            float ang = (0.64999997615814208984375f * cos(swayArg)) + ((rH - 0.5f) * 1.39999997615814208984375f);
            float ca = cos(ang);
            float sa = sin(ang);
            float2 rd = float2((d.x * ca) - (d.y * sa), (d.x * sa) + (d.y * ca));
            float tumble = 0.4199999868869781494140625f + (0.579999983310699462890625f * abs(sin((swayArg * 0.85000002384185791015625f) + 1.10000002384185791015625f)));
            float halfLen = 1.85000002384185791015625f;
            float halfWid = 0.920000016689300537109375f * tumble;
            float lu = rd.x / halfLen;
            float bend = (((lu * lu) - 0.3499999940395355224609375f) * 0.2800000011920928955078125f) * halfWid;
            float lv = (rd.y - bend) / max(halfWid, 0.2800000011920928955078125f);
            float profile = sqrt(max(0.0f, 1.0f - (lu * lu))) * (1.0f - (0.25f * lu));
            float edgeSoft = 0.3400000035762786865234375f / max(scale, 0.5f);
            if (abs(lu) < 1.0f)
            {
                _5814 = 1.0f - smoothstep(-edgeSoft, edgeSoft, abs(lv) - profile);
            }
            else
            {
                _5814 = 0.0f;
            }
            float mask = _5814;
            float lifeFade = smoothstep(0.0f, 0.119999997317790985107421875f, p) * (1.0f - smoothstep(0.86000001430511474609375f, 1.0f, p));
            float alpha = (mask * 0.7799999713897705078125f) * lifeFade;
            if (alpha > 0.00999999977648258209228515625f)
            {
                if (flora.z > 0.039999999105930328369140625f)
                {
                    _5848 = flora.z;
                }
                else
                {
                    _5848 = 0.4199999868869781494140625f;
                }
                float speciesHue = _5848;
                float hueSeed = frac((rSpawn * 19.3700008392333984375f) + (rH * 7.13000011444091796875f));
                float param_23 = hueSeed;
                float param_24 = speciesHue;
                float3 leafCol = fallenLeafColorSrgb(param_23, param_24);
                float leafShade = lerp(0.7799999713897705078125f, 1.12000000476837158203125f, clamp((0.5f - (0.3499999940395355224609375f * lv)) + (0.25f * lu), 0.0f, 1.0f));
                if (ambient_params.y < 0.00999999977648258209228515625f)
                {
                    _5884 = dayDim.xxx;
                }
                else
                {
                    _5884 = lerp((0.3499999940395355224609375f * dayDim).xxx, clamp(localLight, 0.2199999988079071044921875f.xxx, 1.60000002384185791015625f.xxx), 0.85000002384185791015625f.xxx);
                }
                float3 leafLight = _5884;
                acc += float4(((leafCol * leafShade) * leafLight) * alpha, alpha);
            }
        }
    }
    return acc;
}

void frag_main()
{
    float2 pixel = floor(gl_FragCoord.xy) + 0.5f.xx;
    bool _5933 = pixel.x >= ambient_extent.x;
    bool _5942;
    if (!_5933)
    {
        _5942 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _5942 = _5933;
    }
    if (_5942)
    {
        color = 0.0f.xxxx;
        return;
    }
    float scale = max(ambient_view.z, 0.25f);
    float cover = 0.0f;
    float rain = ambient_weather.x;
    float time = ambient_weather.z;
    bool _5962 = ambient_seasonExtra.z > 0.5f;
    bool _5976;
    if (!_5962)
    {
        bool _5969 = abs(ambient_seasonExtra.z) < 0.25f;
        bool _5975;
        if (_5969)
        {
            _5975 = ambient_season.x > 1.5f;
        }
        else
        {
            _5975 = _5969;
        }
        _5976 = _5975;
    }
    else
    {
        _5976 = _5962;
    }
    bool snowing = _5976;
    float2 q = (pixel - ambient_view.xy) / scale.xx;
    if ((rain > 0.0f) && snowing)
    {
        float aaPad = 0.5f / scale;
        for (int layer = 0; layer < 3; layer++)
        {
            float cell = 26.0f + (14.0f * float(layer));
            float speed = 40.0f + (25.0f * float(layer));
            float radius = 1.2000000476837158203125f + (0.800000011920928955078125f * float(layer));
            float2 moved = (q - float2(((ambient_tone.y * speed) * 1.5f) * time, speed * time)) + (float(layer) * 113.0f).xx;
            float2 at = floor(moved / cell.xx);
            float2 param = at + (float(layer) * 31.0f).xx;
            float r = hash12(param);
            if (r > (rain * 0.89999997615814208984375f))
            {
                continue;
            }
            float maxR = radius + aaPad;
            float2 param_1 = at + 9.0f.xx;
            float centreY = ((at.y + 0.20000000298023223876953125f) + (0.60000002384185791015625f * hash12(param_1))) * cell;
            if (abs(moved.y - centreY) >= maxR)
            {
                continue;
            }
            float2 param_2 = at + 5.0f.xx;
            float2 centre = float2(((at.x + 0.20000000298023223876953125f) + (0.60000002384185791015625f * hash12(param_2))) * cell, centreY);
            centre.x += (4.0f * sin((time * (1.2000000476837158203125f + r)) + (r * 40.0f)));
            if (abs(moved.x - centre.x) >= maxR)
            {
                continue;
            }
            float d = length(moved - centre);
            cover += ((1.0f - smoothstep(radius * 0.4000000059604644775390625f, maxR, d)) * (0.5f + (0.20000000298023223876953125f * float(layer))));
        }
        bool empty = cover <= 0.0005000000237487256526947021484375f;
        bool _6159;
        if (empty)
        {
            _6159 = ambient_weather.y <= 0.001000000047497451305389404296875f;
        }
        else
        {
            _6159 = empty;
        }
        if (_6159)
        {
            color = 0.0f.xxxx;
            return;
        }
        float _6167;
        if (ambient_extent.w > 0.5f)
        {
            _6167 = ambient_extent.w;
        }
        else
        {
            _6167 = 1.0f;
        }
        float ambScaleSnow = _6167;
        uint _6177_dummy_parameter;
        int2 ambLimSnow = int2(spvTextureSize(ambientMap, uint(0), _6177_dummy_parameter)) - int2(1, 1);
        float4 sampleSnow = ambientMap.Load(int3(clamp(int2(floor(pixel / ambScaleSnow.xx)), int2(0, 0), ambLimSnow), 0));
        float waterSnow = 1.0f - sampleSnow.w;
        if (empty && (waterSnow <= 0.0f))
        {
            color = 0.0f.xxxx;
            return;
        }
        float2 param_3 = pixel;
        float exposedSnow = exposedAt(param_3);
        if (exposedSnow <= 0.00999999977648258209228515625f)
        {
            if (ambient_weather.y <= 0.001000000047497451305389404296875f)
            {
                color = 0.0f.xxxx;
                return;
            }
            float3 skySnow = lerp(float3(0.319999992847442626953125f, 0.4000000059604644775390625f, 0.540000021457672119140625f), float3(0.23999999463558197021484375f, 0.2700000107288360595703125f, 0.319999992847442626953125f), clamp(ambient_clouds.x, 0.0f, 1.0f).xxx) * lerp(1.0f, 0.2199999988079071044921875f, ambient_weather.w);
            color = (float4(skySnow, 1.0f) * 0.0280000008642673492431640625f) * waterSnow;
            return;
        }
        cover = clamp(cover * 0.800000011920928955078125f, 0.0f, 0.75f) * exposedSnow;
        float3 snowLight = sampleSnow.xyz * 2.0f;
        float3 _6253;
        if (ambient_params.y < 0.00999999977648258209228515625f)
        {
            _6253 = clamp(ambient_outdoorTint.xyz, 0.0f.xxx, 1.0f.xxx);
        }
        else
        {
            _6253 = lerp(0.449999988079071044921875f.xxx, clamp(snowLight, 0.2800000011920928955078125f.xxx, 1.64999997615814208984375f.xxx), 0.7799999713897705078125f.xxx);
        }
        float3 snowShade = _6253;
        float3 snowTint = float3(0.949999988079071044921875f, 0.959999978542327880859375f, 1.0f) * snowShade;
        color = float4(snowTint * cover, cover);
        return;
    }
    float _6288;
    if (ambient_extent.w > 0.5f)
    {
        _6288 = ambient_extent.w;
    }
    else
    {
        _6288 = 1.0f;
    }
    float ambScale = _6288;
    uint _6298_dummy_parameter;
    int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _6298_dummy_parameter)) - int2(1, 1);
    float2 shift = mod(floor(ambient_view.xy + 0.5f.xx), ambScale.xx);
    float4 ambientSample = ambientMap.Load(int3(clamp(int2(floor((pixel - shift) / ambScale.xx)), int2(0, 0), ambLimit), 0));
    float water = 1.0f - ambientSample.w;
    float3 localLight = ambientSample.xyz * 2.0f;
    float2 param_4 = pixel;
    float4 surfPos = atmosPosAt(param_4);
    float3 sky = lerp(float3(0.319999992847442626953125f, 0.4000000059604644775390625f, 0.540000021457672119140625f), float3(0.23999999463558197021484375f, 0.2700000107288360595703125f, 0.319999992847442626953125f), clamp(ambient_clouds.x, 0.0f, 1.0f).xxx) * lerp(1.0f, 0.2199999988079071044921875f, ambient_weather.w);
    float4 reflection = (float4(sky, 1.0f) * 0.0280000008642673492431640625f) * water;
    float hail = clamp(ambient_seasonExtra2.x, 0.0f, 1.0f);
    float thunderPulse = clamp(ambient_seasonExtra2.z, 0.0f, 1.0f);
    float fireflies = clamp(ambient_seasonExtra.w, 0.0f, 1.0f);
    float thunderFlash = 0.0f;
    bool _6371 = rain > 0.0f;
    bool _6379;
    if (_6371)
    {
        _6379 = (rain > 0.60000002384185791015625f) || (thunderPulse > 0.5f);
    }
    else
    {
        _6379 = _6371;
    }
    bool hasThunder = _6379;
    if (hasThunder)
    {
        float slot = floor(time / 7.0f);
        float _6390;
        if (thunderPulse > 0.5f)
        {
            _6390 = 0.550000011920928955078125f;
        }
        else
        {
            _6390 = (rain - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float stormChance = _6390;
        float2 param_5 = float2(slot, 3.0f);
        float strikes = step(hash12(param_5), stormChance);
        float2 param_6 = float2(slot, 7.0f);
        float dt = ((time - (slot * 7.0f)) - 1.0f) - (4.0f * hash12(param_6));
        float _6420;
        if (dt < 0.0f)
        {
            _6420 = 0.0f;
        }
        else
        {
            float _6430;
            if (dt < 0.180000007152557373046875f)
            {
                _6430 = 0.0f;
            }
            else
            {
                _6430 = 0.699999988079071044921875f * exp((-(dt - 0.180000007152557373046875f)) * 9.0f);
            }
            _6420 = exp((-dt) * 10.0f) + _6430;
        }
        float flash = _6420;
        thunderFlash = clamp(flash * strikes, 0.0f, 1.0f) * 0.2800000011920928955078125f;
    }
    float3 flashVeil = (float3(0.920000016689300537109375f, 0.939999997615814208984375f, 1.0f) * thunderFlash) * ((ambient_params.y < 0.00999999977648258209228515625f) ? 1.0f : 0.02999999932944774627685546875f);
    float rainTime = ambient_tone.x;
    float dripDrive = ((!snowing) && (rain > 0.0199999995529651641845703125f)) ? rain : 0.0f;
    float4 _6472;
    if (dripDrive > 0.00999999977648258209228515625f)
    {
        float2 param_7 = pixel;
        float2 param_8 = q;
        float param_9 = scale;
        float param_10 = rainTime;
        float param_11 = dripDrive;
        float3 param_12 = localLight;
        float param_13 = thunderFlash;
        _6472 = rooftopEaveDroplets(param_7, param_8, param_9, param_10, param_11, param_12, param_13);
    }
    else
    {
        _6472 = 0.0f.xxxx;
    }
    float4 eaveDrip = _6472;
    float2 param_14 = surfPos.xy;
    float param_15 = surfPos.z;
    bool param_16 = surfPos.w > 0.25f;
    float2 param_17 = ambient_frame.xy;
    float3 surface = lotPoint(param_14, param_15, param_16, param_17);
    float _6512;
    if (surfPos.w < 0.75f)
    {
        float3 param_18 = surface;
        _6512 = architecturalExposure(param_18);
    }
    else
    {
        _6512 = 1.0f;
    }
    float exposed = _6512;
    float2 param_19 = pixel;
    float param_20 = scale;
    float param_21 = rainTime;
    float param_22 = rain;
    float4 param_23 = surfPos;
    float3 param_24 = localLight;
    float param_25 = thunderFlash;
    float4 rain3d = fallingRain(param_19, param_20, param_21, param_22, param_23, param_24, param_25);
    if (exposed <= 0.00999999977648258209228515625f)
    {
        float4 behind = (rain3d + (reflection * (1.0f - rain3d.w))) + float4(flashVeil, 0.0f);
        color = eaveDrip + (behind * (1.0f - eaveDrip.w));
        return;
    }
    float4 rainCol = 0.0f.xxxx;
    if (rain > 0.0f)
    {
        float4 _6571;
        if (surfPos.w < 0.75f)
        {
            float2 param_26 = pixel;
            float3 param_27 = surface;
            float param_28 = rain;
            float param_29 = rainTime;
            float3 param_30 = localLight;
            _6571 = rainMist(param_26, param_27, param_28, param_29, param_30);
        }
        else
        {
            _6571 = 0.0f.xxxx;
        }
        float4 mist = _6571;
        reflection = mist + (reflection * (1.0f - mist.w));
        float2 param_31 = pixel;
        float param_32 = scale;
        float param_33 = rainTime;
        float param_34 = rain;
        float param_35 = water;
        float4 param_36 = surfPos;
        float3 param_37 = localLight;
        float param_38 = thunderFlash;
        float4 groundFx = rainImpacts(param_31, param_32, param_33, param_34, param_35, param_36, param_37, param_38);
        rainCol = rain3d + (groundFx * (1.0f - rain3d.w));
        cover = rainCol.w;
        float hailCover = 0.0f;
        if (hail > 0.0500000007450580596923828125f)
        {
            for (int layer_1 = 0; layer_1 < 2; layer_1++)
            {
                float cell_1 = 24.0f + (12.0f * float(layer_1));
                float speed_1 = 640.0f + (220.0f * float(layer_1));
                float2 moved_1 = (q - float2(((ambient_tone.y * speed_1) * 0.60000002384185791015625f) * rainTime, speed_1 * rainTime)) + (float(layer_1) * 79.0f).xx;
                float2 at_1 = floor(moved_1 / cell_1.xx);
                float2 param_39 = at_1 + (float(layer_1) * 53.0f).xx;
                if (hash12(param_39) > (hail * 0.449999988079071044921875f))
                {
                    continue;
                }
                float2 param_40 = at_1 + 11.0f.xx;
                float2 param_41 = at_1 + 19.0f.xx;
                float2 centre_1 = ((at_1 + 0.25f.xx) + (float2(hash12(param_40), hash12(param_41)) * 0.5f)) * cell_1;
                float r_1 = 1.2999999523162841796875f + (0.60000002384185791015625f * float(layer_1));
                hailCover += ((1.0f - smoothstep(r_1 * 0.4000000059604644775390625f, r_1 + (0.4000000059604644775390625f / scale), length(moved_1 - centre_1))) * 0.550000011920928955078125f);
            }
            hailCover = clamp(hailCover, 0.0f, 0.60000002384185791015625f) * exposed;
        }
        if (hasThunder || (hailCover > 0.001000000047497451305389404296875f))
        {
            float3 _6745;
            if (ambient_params.y < 0.00999999977648258209228515625f)
            {
                _6745 = clamp(ambient_outdoorTint.xyz, 0.0f.xxx, 1.0f.xxx);
            }
            else
            {
                _6745 = lerp(0.4799999892711639404296875f.xxx, clamp(localLight, 0.319999992847442626953125f.xxx, 1.7000000476837158203125f.xxx), 0.7599999904632568359375f.xxx) + (float3(0.5f, 0.560000002384185791015625f, 0.660000026226043701171875f) * thunderFlash);
            }
            float3 hailShade = _6745;
            float3 hailTint = float3(0.949999988079071044921875f, 0.980000019073486328125f, 1.0f) * hailShade;
            float4 baseCol = float4((rainCol.xyz + (hailTint * hailCover)) + flashVeil, clamp(rainCol.w + hailCover, 0.0f, 0.75f)) + (reflection * (1.0f - rainCol.w));
            color = eaveDrip + (baseCol * (1.0f - eaveDrip.w));
            return;
        }
    }
    float4 airborne = 0.0f.xxxx;
    if (rain <= 0.0199999995529651641845703125f)
    {
        float2 param_42 = q;
        float param_43 = scale;
        float param_44 = time;
        float4 param_45 = surfPos;
        float3 param_46 = localLight;
        airborne += treeFallingLeaves(param_42, param_43, param_44, param_45, param_46);
        if ((exposed > 0.5f) && (fireflies > 0.0500000007450580596923828125f))
        {
            float cell_2 = 320.0f;
            float2 moved_2 = q + float2(149.0f, 83.0f);
            float2 at_2 = floor(moved_2 / cell_2.xx);
            float2 param_47 = at_2 + 29.0f.xx;
            float r_2 = hash12(param_47);
            if (r_2 <= (fireflies * 0.054999999701976776123046875f))
            {
                float2 param_48 = at_2 + 5.0f.xx;
                float2 param_49 = at_2 + 17.0f.xx;
                float2 clump = ((at_2 + 0.25f.xx) + (float2(hash12(param_48), hash12(param_49)) * 0.5f)) * cell_2;
                if (length(moved_2 - clump) < 30.0f)
                {
                    for (int k = 0; k < 4; k++)
                    {
                        float fk = float(k);
                        float2 param_50 = at_2 + float2(fk * 11.30000019073486328125f, 3.7000000476837158203125f);
                        float h1 = hash12(param_50);
                        float2 param_51 = at_2 + float2(7.099999904632568359375f, fk * 17.8999996185302734375f);
                        float h2 = hash12(param_51);
                        float2 pos = clump + float2(((h1 - 0.5f) * 18.0f) + (4.5f * sin(((time * (0.64999997615814208984375f + (0.449999988079071044921875f * h2))) + (fk * 2.099999904632568359375f)) + (h1 * 19.0f))), ((h2 - 0.5f) * 12.0f) + (3.2000000476837158203125f * cos(((time * (0.800000011920928955078125f + (0.3499999940395355224609375f * h1))) + (fk * 3.400000095367431640625f)) + (h2 * 13.0f))));
                        float pulse = pow(0.5f + (0.5f * sin(((time * (0.949999988079071044921875f + (0.699999988079071044921875f * h1))) + (fk * 1.89999997615814208984375f)) + (h2 * 29.0f))), 4.19999980926513671875f);
                        float dist = length(moved_2 - pos);
                        float core = ((((1.0f - smoothstep(0.1500000059604644775390625f, 0.85000002384185791015625f, dist)) * pulse) * fireflies) * 0.949999988079071044921875f) * exposed;
                        float halo = (((exp(((-dist) * dist) / 24.0f) * pulse) * fireflies) * 0.2199999988079071044921875f) * exposed;
                        airborne += float4((float3(1.0f, 0.939999997615814208984375f, 0.579999983310699462890625f) * core) + (float3(1.0f, 0.86000001430511474609375f, 0.3400000035762786865234375f) * halo), clamp((core * 0.75f) + (halo * 0.319999992847442626953125f), 0.0f, 0.85000002384185791015625f));
                    }
                }
            }
        }
    }
    airborne = clamp(airborne, 0.0f.xxxx, 1.0f.xxxx);
    float4 baseCol_1 = (rainCol + (reflection * (1.0f - cover))) + (airborne * (1.0f - cover));
    color = eaveDrip + (baseCol_1 * (1.0f - eaveDrip.w));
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
