struct SurfaceExposure
{
    float sky;
    float terrain;
};

static const float2 _1452[5] = { float2(-0.89442718029022216796875f, -0.447213590145111083984375f), float2(0.89442718029022216796875f, -0.447213590145111083984375f), (-0.7071068286895751953125f).xx, float2(0.7071068286895751953125f, -0.7071068286895751953125f), float2(0.0f, -1.0f) };
static const float2 _1884[2] = { (-0.7071068286895751953125f).xx, float2(0.7071068286895751953125f, -0.7071068286895751953125f) };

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
    float _215;
    if (terrain)
    {
        _215 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _215 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _215;
    float _239;
    if (terrain)
    {
        _239 = key;
    }
    else
    {
        _239 = key - (0.800000011920928955078125f * h);
    }
    float s = _239;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

SurfaceExposure exposureAt(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _669;
    if (orientation == 1)
    {
        _669 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _683;
        if (orientation == 2)
        {
            _683 = size - _point.xy;
        }
        else
        {
            float2 _693;
            if (orientation == 3)
            {
                _693 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _693 = _point.xy;
            }
            _683 = _693;
        }
        _669 = _683;
    }
    float2 source = _669;
    bool _714 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _722;
    if (!_714)
    {
        _722 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _722 = _714;
    }
    if (_722)
    {
        SurfaceExposure _727 = { 1.0f, _point.z };
        return _727;
    }
    uint _733_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _733_dummy_parameter));
    bool _740 = mapSize.y >= (mapSize.x * 2);
    bool _746;
    if (_740)
    {
        _746 = mapSize.x > 1;
    }
    else
    {
        _746 = _740;
    }
    bool hasBand1 = _746;
    int2 _749;
    if (hasBand1)
    {
        _749 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _749 = mapSize;
    }
    int2 baseSize = _749;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        SurfaceExposure _780 = { 1.0f, _point.z };
        return _780;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        SurfaceExposure _799 = { 1.0f, _point.z };
        return _799;
    }
    float base = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    int story = int(floor(((_point.z - base) + 0.100000001490116119384765625f) / 2.9500000476837158203125f));
    bool _825 = story < 0;
    bool _835;
    if (!_825)
    {
        _835 = story > (hasBand1 ? 15 : 4);
    }
    else
    {
        _835 = _825;
    }
    if (_835)
    {
        SurfaceExposure _839 = { 1.0f, base };
        return _839;
    }
    int covered = data.x;
    if (story > 4)
    {
        int4 upper = int4((overheadMap.Load(int3(int2(at.x, at.y + baseSize.y), 0)) * 255.0f) + 0.5f.xxxx);
        covered = upper.x | (upper.y << 8);
    }
    SurfaceExposure _877 = { ((covered & (1 << story)) != 0) ? 0.0f : 1.0f, base };
    return _877;
}

float architecturalExposure(float3 _point)
{
    float3 param = _point;
    return exposureAt(param).sky;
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
    float _1221;
    if (terrain)
    {
        _1221 = ambient_view.w;
    }
    else
    {
        _1221 = 0.0f;
    }
    float2 param = (pixel - ambient_view.xy) / ambient_view.z.xx;
    float param_1 = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _1221;
    bool param_2 = terrain;
    float2 param_3 = ambient_frame.xy;
    float3 _point = lotPoint(param, param_1, param_2, param_3);
    float3 param_4 = _point;
    return architecturalExposure(param_4);
}

float4 atmosPosAt(float2 px, bool roofOnly)
{
    float2 cpx = clamp(px, 0.5f.xx, ambient_extent.xy - 0.5f.xx);
    float2 sc = (cpx - ambient_view.xy) / max(ambient_view.z, 0.25f).xx;
    float d = depthMap.Load(int3(int2(cpx), 0)).x;
    if (d < 1.0f)
    {
        return float4(sc, (0.62000000476837158203125f - d) / 0.0030000000260770320892333984375f, 0.0f);
    }
    if (roofOnly)
    {
        return float4(sc, -100000.0f, 1.0f);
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

bool isExposedRoofAt(float2 px, float scale, float4 c)
{
    if (c.w > 0.25f)
    {
        return false;
    }
    float2 param = c.xy;
    float param_1 = c.z;
    bool param_2 = false;
    float2 param_3 = ambient_frame.xy;
    float3 lot = lotPoint(param, param_1, param_2, param_3);
    float3 param_4 = lot + float3(0.0f, 0.0f, 0.449999988079071044921875f);
    SurfaceExposure exposure = exposureAt(param_4);
    bool _1393 = (lot.z - exposure.terrain) <= 3.0f;
    bool _1400;
    if (!_1393)
    {
        _1400 = exposure.sky <= 0.5f;
    }
    else
    {
        _1400 = _1393;
    }
    if (_1400)
    {
        return false;
    }
    float3 v0 = float3(c.xy, c.z * 27.7128124237060546875f);
    float2 maxPx = ambient_extent.xy - 0.5f.xx;
    float rP = max(2.0f, 6.0f * scale);
    float wP = max(0.800000011920928955078125f, 1.5f * scale);
    for (int i = 0; i < 5; i++)
    {
        float2 dir = _1452[i];
        float2 perp = float2(-dir.y, dir.x);
        float2 pML = (px + (dir * (0.5f * rP))) + (perp * (0.5f * wP));
        float2 pMR = (px + (dir * (0.5f * rP))) - (perp * (0.5f * wP));
        float2 pT = px + (dir * rP);
        float2 pL = (px + (dir * rP)) + (perp * wP);
        float2 pR = (px + (dir * rP)) - (perp * wP);
        bool _1517 = any(bool2(pML.x < 0.5f.xx.x, pML.y < 0.5f.xx.y));
        bool _1525;
        if (!_1517)
        {
            _1525 = any(bool2(pML.x > maxPx.x, pML.y > maxPx.y));
        }
        else
        {
            _1525 = _1517;
        }
        bool _1532;
        if (!_1525)
        {
            _1532 = any(bool2(pMR.x < 0.5f.xx.x, pMR.y < 0.5f.xx.y));
        }
        else
        {
            _1532 = _1525;
        }
        bool _1540;
        if (!_1532)
        {
            _1540 = any(bool2(pMR.x > maxPx.x, pMR.y > maxPx.y));
        }
        else
        {
            _1540 = _1532;
        }
        bool _1547;
        if (!_1540)
        {
            _1547 = any(bool2(pT.x < 0.5f.xx.x, pT.y < 0.5f.xx.y));
        }
        else
        {
            _1547 = _1540;
        }
        bool _1555;
        if (!_1547)
        {
            _1555 = any(bool2(pT.x > maxPx.x, pT.y > maxPx.y));
        }
        else
        {
            _1555 = _1547;
        }
        bool _1562;
        if (!_1555)
        {
            _1562 = any(bool2(pL.x < 0.5f.xx.x, pL.y < 0.5f.xx.y));
        }
        else
        {
            _1562 = _1555;
        }
        bool _1570;
        if (!_1562)
        {
            _1570 = any(bool2(pL.x > maxPx.x, pL.y > maxPx.y));
        }
        else
        {
            _1570 = _1562;
        }
        bool _1577;
        if (!_1570)
        {
            _1577 = any(bool2(pR.x < 0.5f.xx.x, pR.y < 0.5f.xx.y));
        }
        else
        {
            _1577 = _1570;
        }
        bool _1585;
        if (!_1577)
        {
            _1585 = any(bool2(pR.x > maxPx.x, pR.y > maxPx.y));
        }
        else
        {
            _1585 = _1577;
        }
        if (_1585)
        {
            continue;
        }
        float2 param_5 = pL;
        bool param_6 = true;
        float4 qL = atmosPosAt(param_5, param_6);
        float3 vL = float3(qL.xy, qL.z * 27.7128124237060546875f);
        bool _1605 = qL.w >= 0.25f;
        bool _1617;
        if (!_1605)
        {
            _1617 = abs(vL.z - v0.z) >= 22.0f;
        }
        else
        {
            _1617 = _1605;
        }
        if (_1617)
        {
            continue;
        }
        float2 param_7 = pR;
        bool param_8 = true;
        float4 qR = atmosPosAt(param_7, param_8);
        float3 vR = float3(qR.xy, qR.z * 27.7128124237060546875f);
        bool _1637 = qR.w >= 0.25f;
        bool _1648;
        if (!_1637)
        {
            _1648 = abs(vR.z - v0.z) >= 22.0f;
        }
        else
        {
            _1648 = _1637;
        }
        bool _1660;
        if (!_1648)
        {
            _1660 = abs(vL.z - vR.z) >= 7.5f;
        }
        else
        {
            _1660 = _1648;
        }
        if (_1660)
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
        bool _1703 = (wFacing <= 0.319999992847442626953125f) || (wFacing >= 0.89999997615814208984375f);
        bool _1711;
        if (!_1703)
        {
            _1711 = nW.z <= 0.3499999940395355224609375f;
        }
        else
        {
            _1711 = _1703;
        }
        bool _1720;
        if (!_1711)
        {
            _1720 = abs(nW.x) <= 0.1500000059604644775390625f;
        }
        else
        {
            _1720 = _1711;
        }
        if (_1720)
        {
            continue;
        }
        float2 param_9 = pT;
        bool param_10 = true;
        float4 qT = atmosPosAt(param_9, param_10);
        float3 vT = float3(qT.xy, qT.z * 27.7128124237060546875f);
        bool _1740 = qT.w >= 0.25f;
        bool _1751;
        if (!_1740)
        {
            _1751 = abs(vT.z - v0.z) >= 22.0f;
        }
        else
        {
            _1751 = _1740;
        }
        bool _1766;
        if (!_1751)
        {
            _1766 = (abs(dot(vT - v0, nW)) / nW.z) >= 0.550000011920928955078125f;
        }
        else
        {
            _1766 = _1751;
        }
        if (_1766)
        {
            continue;
        }
        float2 param_11 = pML;
        bool param_12 = true;
        float4 qML = atmosPosAt(param_11, param_12);
        float3 vML = float3(qML.xy, qML.z * 27.7128124237060546875f);
        bool _1786 = qML.w >= 0.25f;
        bool _1798;
        if (!_1786)
        {
            _1798 = abs(vML.z - v0.z) >= 14.0f;
        }
        else
        {
            _1798 = _1786;
        }
        bool _1812;
        if (!_1798)
        {
            _1812 = (abs(dot(vML - v0, nW)) / nW.z) >= 0.550000011920928955078125f;
        }
        else
        {
            _1812 = _1798;
        }
        if (_1812)
        {
            continue;
        }
        float2 param_13 = pMR;
        bool param_14 = true;
        float4 qMR = atmosPosAt(param_13, param_14);
        float3 vMR = float3(qMR.xy, qMR.z * 27.7128124237060546875f);
        bool _1832 = qMR.w >= 0.25f;
        bool _1843;
        if (!_1832)
        {
            _1843 = abs(vMR.z - v0.z) >= 14.0f;
        }
        else
        {
            _1843 = _1832;
        }
        bool _1857;
        if (!_1843)
        {
            _1857 = (abs(dot(vMR - v0, nW)) / nW.z) >= 0.550000011920928955078125f;
        }
        else
        {
            _1857 = _1843;
        }
        if (_1857)
        {
            continue;
        }
        return true;
    }
    float rF = max(6.0f, 20.0f * scale);
    float wF = max(3.0f, 9.0f * scale);
    for (int i_1 = 0; i_1 < 2; i_1++)
    {
        float2 dir_1 = _1884[i_1];
        float2 perp_1 = float2(-dir_1.y, dir_1.x);
        float2 pML_1 = (px + (dir_1 * (0.5f * rF))) + (perp_1 * (0.5f * wF));
        float2 pMR_1 = (px + (dir_1 * (0.5f * rF))) - (perp_1 * (0.5f * wF));
        float2 pT_1 = px + (dir_1 * rF);
        float2 pL_1 = (px + (dir_1 * rF)) + (perp_1 * wF);
        float2 pR_1 = (px + (dir_1 * rF)) - (perp_1 * wF);
        bool _1949 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
        bool _1957;
        if (!_1949)
        {
            _1957 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
        }
        else
        {
            _1957 = _1949;
        }
        bool _1964;
        if (!_1957)
        {
            _1964 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
        }
        else
        {
            _1964 = _1957;
        }
        bool _1972;
        if (!_1964)
        {
            _1972 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
        }
        else
        {
            _1972 = _1964;
        }
        bool _1979;
        if (!_1972)
        {
            _1979 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
        }
        else
        {
            _1979 = _1972;
        }
        bool _1987;
        if (!_1979)
        {
            _1987 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
        }
        else
        {
            _1987 = _1979;
        }
        bool _1994;
        if (!_1987)
        {
            _1994 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
        }
        else
        {
            _1994 = _1987;
        }
        bool _2002;
        if (!_1994)
        {
            _2002 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
        }
        else
        {
            _2002 = _1994;
        }
        bool _2009;
        if (!_2002)
        {
            _2009 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
        }
        else
        {
            _2009 = _2002;
        }
        bool _2017;
        if (!_2009)
        {
            _2017 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
        }
        else
        {
            _2017 = _2009;
        }
        if (_2017)
        {
            continue;
        }
        float2 param_15 = pL_1;
        bool param_16 = true;
        float4 qL_1 = atmosPosAt(param_15, param_16);
        float3 vL_1 = float3(qL_1.xy, qL_1.z * 27.7128124237060546875f);
        bool _2037 = qL_1.w >= 0.25f;
        bool _2049;
        if (!_2037)
        {
            _2049 = abs(vL_1.z - v0.z) >= 48.0f;
        }
        else
        {
            _2049 = _2037;
        }
        if (_2049)
        {
            continue;
        }
        float2 param_17 = pR_1;
        bool param_18 = true;
        float4 qR_1 = atmosPosAt(param_17, param_18);
        float3 vR_1 = float3(qR_1.xy, qR_1.z * 27.7128124237060546875f);
        bool _2069 = qR_1.w >= 0.25f;
        bool _2080;
        if (!_2069)
        {
            _2080 = abs(vR_1.z - v0.z) >= 48.0f;
        }
        else
        {
            _2080 = _2069;
        }
        bool _2091;
        if (!_2080)
        {
            _2091 = abs(vL_1.z - vR_1.z) >= 20.0f;
        }
        else
        {
            _2091 = _2080;
        }
        if (_2091)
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
        bool _2128 = wFacing_1 < 0.920000016689300537109375f;
        bool _2135;
        if (!_2128)
        {
            _2135 = nW_1.z <= 0.3499999940395355224609375f;
        }
        else
        {
            _2135 = _2128;
        }
        if (_2135)
        {
            continue;
        }
        float2 param_19 = pT_1;
        bool param_20 = true;
        float4 qT_1 = atmosPosAt(param_19, param_20);
        float3 vT_1 = float3(qT_1.xy, qT_1.z * 27.7128124237060546875f);
        bool _2155 = qT_1.w >= 0.25f;
        bool _2166;
        if (!_2155)
        {
            _2166 = abs(vT_1.z - v0.z) >= 48.0f;
        }
        else
        {
            _2166 = _2155;
        }
        bool _2180;
        if (!_2166)
        {
            _2180 = (abs(dot(vT_1 - v0, nW_1)) / nW_1.z) >= 0.800000011920928955078125f;
        }
        else
        {
            _2180 = _2166;
        }
        if (_2180)
        {
            continue;
        }
        float2 param_21 = pML_1;
        bool param_22 = true;
        float4 qML_1 = atmosPosAt(param_21, param_22);
        float3 vML_1 = float3(qML_1.xy, qML_1.z * 27.7128124237060546875f);
        bool _2200 = qML_1.w >= 0.25f;
        bool _2212;
        if (!_2200)
        {
            _2212 = abs(vML_1.z - v0.z) >= 28.0f;
        }
        else
        {
            _2212 = _2200;
        }
        bool _2226;
        if (!_2212)
        {
            _2226 = (abs(dot(vML_1 - v0, nW_1)) / nW_1.z) >= 0.800000011920928955078125f;
        }
        else
        {
            _2226 = _2212;
        }
        if (_2226)
        {
            continue;
        }
        float2 param_23 = pMR_1;
        bool param_24 = true;
        float4 qMR_1 = atmosPosAt(param_23, param_24);
        float3 vMR_1 = float3(qMR_1.xy, qMR_1.z * 27.7128124237060546875f);
        bool _2246 = qMR_1.w >= 0.25f;
        bool _2257;
        if (!_2246)
        {
            _2257 = abs(vMR_1.z - v0.z) >= 28.0f;
        }
        else
        {
            _2257 = _2246;
        }
        bool _2271;
        if (!_2257)
        {
            _2271 = (abs(dot(vMR_1 - v0, nW_1)) / nW_1.z) >= 0.800000011920928955078125f;
        }
        else
        {
            _2271 = _2257;
        }
        if (_2271)
        {
            continue;
        }
        return true;
    }
    return false;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _348;
    if ((orient & 1) == 0)
    {
        _348 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _348 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _348;
    int margin = int(ambient_frame.w + 0.5f);
    int _370;
    if (hTiles > 0)
    {
        _370 = hTiles + (2 * margin);
    }
    else
    {
        _370 = size.x;
    }
    return _370;
}

int indoorStories(int2 size, int bandH)
{
    int _387;
    if (size.x <= 1)
    {
        _387 = 2;
    }
    else
    {
        _387 = max(1, (size.y / (2 * bandH)));
    }
    return _387;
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
    uint _462_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _462_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _468 = row < 0;
    bool _479;
    if (!_468)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _479 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _479 = _468;
    }
    if (_479)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

float floorHeight(int code, int row, float fallback)
{
    float _535;
    if (code == 0)
    {
        _535 = fallback;
    }
    else
    {
        _535 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _535;
}

int windowEdges(int2 at, int row)
{
    uint _498_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _498_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    int2 param_1 = size;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    if ((row < 0) || (row >= stories))
    {
        return 0;
    }
    int2 param_3 = at;
    int param_4 = stories + row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6).y;
}

float paneTransmission(float3 _point, int room, int row)
{
    float2 at = _point.xy + ambient_frame.w.xx;
    int2 tile = int2(floor(at));
    int2 param = tile;
    int param_1 = row;
    int4 data = indoorCell(param, param_1);
    bool _2299 = data.x >= 2;
    bool _2318;
    if (!_2299)
    {
        bool _2304 = row == 0;
        bool _2310;
        if (_2304)
        {
            _2310 = data.y != 0;
        }
        else
        {
            _2310 = _2304;
        }
        bool _2317;
        if (_2310)
        {
            _2317 = (data.w & 4) == 0;
        }
        else
        {
            _2317 = _2310;
        }
        _2318 = _2317;
    }
    else
    {
        _2318 = _2299;
    }
    if (_2318)
    {
        return 0.0f;
    }
    float transmission = 0.0f;
    int2 _2342;
    for (int i = 0; i < 4; i++)
    {
        bool2 _2336 = (i < 2).xx;
        int2 axis = int2(_2336.x ? int2(1, 0).x : int2(0, 1).x, _2336.y ? int2(1, 0).y : int2(0, 1).y);
        if ((i & 1) == 0)
        {
            _2342 = axis;
        }
        else
        {
            _2342 = -axis;
        }
        int2 stepToRoom = _2342;
        int2 edge = tile + max(stepToRoom, int2(0, 0));
        int2 param_2 = edge;
        int param_3 = row;
        if ((windowEdges(param_2, param_3) & ((i < 2) ? 64 : 128)) == 0)
        {
            continue;
        }
        int2 param_4 = tile + stepToRoom;
        int param_5 = row;
        int4 adjacent = indoorCell(param_4, param_5);
        if ((adjacent.x >> 1) != room)
        {
            continue;
        }
        int param_6 = adjacent.y;
        int param_7 = row;
        float param_8 = ambient_contact.w;
        float height = _point.z - floorHeight(param_6, param_7, param_8);
        float pane = smoothstep(0.0f, 0.89999997615814208984375f, height) * (1.0f - smoothstep(2.099999904632568359375f, 2.7999999523162841796875f, height));
        float2 delta = ((at - float2(tile)) - 0.5f.xx) - (float2(stepToRoom) * 0.5f);
        transmission = max(transmission, pane * (1.0f - smoothstep(0.0500000007450580596923828125f, 0.949999988079071044921875f, dot(delta, delta))));
    }
    return transmission;
}

float3 classicRainLight(float3 _point)
{
    float3 light = ambient_outdoorTint.xyz * ((1.0f - (0.20000000298023223876953125f * ambient_clouds.x)) - (0.100000001490116119384765625f * ambient_weather.x));
    int _2533;
    float _2550;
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
        int4 data = indoorCell(param_4, param_5);
        int param_6 = data.y;
        int param_7 = 0;
        float param_8 = pos.z;
        int row = max(0, int(floor(((pos.z - floorHeight(param_6, param_7, param_8)) + 0.100000001490116119384765625f) / 2.9500000476837158203125f)));
        if (row == 0)
        {
            _2533 = data.x;
        }
        else
        {
            int2 param_9 = tile;
            int param_10 = row;
            _2533 = indoorCell(param_9, param_10).x;
        }
        int room = _2533 >> 1;
        if (room == 0)
        {
            _2550 = 1.0f;
        }
        else
        {
            float3 param_11 = _point;
            int param_12 = room;
            int param_13 = row;
            _2550 = paneTransmission(param_11, param_12, param_13);
        }
        float visible = _2550;
        float power = ((visible * abs(lamp.w)) * (1.0f - smoothstep(0.0f, 12.25f, d2))) / (1.0f + (0.37999999523162841796875f * d2));
        bool3 _2585 = (lamp.w < 0.0f).xxx;
        light += (float3(_2585.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.63999998569488525390625f, 0.319999992847442626953125f).x, _2585.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.63999998569488525390625f, 0.319999992847442626953125f).y, _2585.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.63999998569488525390625f, 0.319999992847442626953125f).z) * power);
    }
    return light;
}

float terrainBaseAt(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _898;
    if (orientation == 1)
    {
        _898 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _912;
        if (orientation == 2)
        {
            _912 = size - _point;
        }
        else
        {
            float2 _921;
            if (orientation == 3)
            {
                _921 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _921 = _point;
            }
            _912 = _921;
        }
        _898 = _912;
    }
    float2 source = _898;
    bool _939 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _947;
    if (!_939)
    {
        _947 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _947 = _939;
    }
    if (_947)
    {
        return fallback;
    }
    uint _955_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _955_dummy_parameter));
    bool _962 = mapSize.y >= (mapSize.x * 2);
    bool _968;
    if (_962)
    {
        _968 = mapSize.x > 1;
    }
    else
    {
        _968 = _962;
    }
    int2 _969;
    if (_968)
    {
        _969 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _969 = mapSize;
    }
    int2 baseSize = _969;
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
    bool _2777 = all(bool2(foot.x >= 0.0f.xx.x, foot.y >= 0.0f.xx.y));
    bool _2786;
    if (_2777)
    {
        _2786 = all(bool2(foot.x < ambient_extent.xy.x, foot.y < ambient_extent.xy.y));
    }
    else
    {
        _2786 = _2777;
    }
    bool _2796;
    if (_2786)
    {
        _2796 = depthMap.Load(int3(int2(foot), 0)).x >= 1.0f;
    }
    else
    {
        _2796 = _2786;
    }
    if (_2796)
    {
        float scale = ambient_extent.w;
        float2 shift = mod(floor(ambient_view.xy + 0.5f.xx), scale.xx);
        uint _2823_dummy_parameter;
        int2 uv = clamp(int2((foot - shift) / scale.xx), int2(0, 0), int2(spvTextureSize(ambientMap, uint(0), _2823_dummy_parameter)) - int2(1, 1));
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

float4 rooftopEaveDroplets(float2 pixel, float4 surfPos, float2 q, float scale, float time, float dripDrive, float3 localLight, float flash)
{
    float zoomFade = smoothstep(0.449999988079071044921875f, 0.89999997615814208984375f, scale);
    bool _2849 = zoomFade <= 0.00999999977648258209228515625f;
    bool _2857;
    if (!_2849)
    {
        _2857 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _2857 = _2849;
    }
    if (_2857)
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
    bool _2909 = spoutPxX < 2.0f;
    bool _2918;
    if (!_2909)
    {
        _2918 = spoutPxX >= (ambient_extent.x - 2.0f);
    }
    else
    {
        _2918 = _2909;
    }
    if (_2918)
    {
        return 0.0f.xxxx;
    }
    float4 param_1 = surfPos;
    float keyPixel = atmosMeshKey(param_1);
    bool found = false;
    float foundDy = 0.0f;
    float eaveKey = 0.0f;
    for (int i = 0; i <= 13; i++)
    {
        float dy = 1.0f + (4.0f * float(i));
        float candY = pixel.y - (dy * scale);
        if (candY < 2.0f)
        {
            break;
        }
        float2 candidate = float2(spoutPxX, candY);
        float2 param_2 = candidate;
        bool param_3 = true;
        float4 cUp = atmosPosAt(param_2, param_3);
        bool _2972 = cUp.z > ((keyPixel + (0.0199999995529651641845703125f * dy)) + 0.119999997317790985107421875f);
        bool _2982;
        if (_2972)
        {
            float2 param_4 = candidate;
            float param_5 = scale;
            float4 param_6 = cUp;
            _2982 = isExposedRoofAt(param_4, param_5, param_6);
        }
        else
        {
            _2982 = _2972;
        }
        if (_2982)
        {
            found = true;
            foundDy = dy;
            eaveKey = cUp.z;
            break;
        }
    }
    if (!found)
    {
        return 0.0f.xxxx;
    }
    float lo = max(0.0f, foundDy - 4.0f);
    float hi = foundDy;
    for (int k = 0; k < 3; k++)
    {
        float mid = 0.5f * (lo + hi);
        float2 candidate_1 = float2(spoutPxX, pixel.y - (mid * scale));
        float2 param_7 = candidate_1;
        bool param_8 = true;
        float4 above = atmosPosAt(param_7, param_8);
        float2 param_9 = candidate_1;
        float param_10 = scale;
        float4 param_11 = above;
        if (isExposedRoofAt(param_9, param_10, param_11))
        {
            hi = mid;
            eaveKey = above.z;
        }
        else
        {
            lo = mid;
        }
    }
    float eaveDy = hi;
    float2 belowPx1 = float2(spoutPxX, pixel.y - ((eaveDy - 3.5f) * scale));
    float2 belowPx2 = float2(spoutPxX, pixel.y - ((eaveDy - 7.0f) * scale));
    float2 param_12 = belowPx1;
    bool param_13 = false;
    float4 below = atmosPosAt(param_12, param_13);
    float2 param_14 = belowPx1;
    float param_15 = scale;
    float4 param_16 = below;
    bool _3080 = isExposedRoofAt(param_14, param_15, param_16);
    bool _3094;
    if (!_3080)
    {
        float2 param_17 = belowPx2;
        bool param_18 = true;
        float2 param_19 = belowPx2;
        float param_20 = scale;
        float4 param_21 = atmosPosAt(param_17, param_18);
        _3094 = isExposedRoofAt(param_19, param_20, param_21);
    }
    else
    {
        _3094 = _3080;
    }
    if (_3094)
    {
        return 0.0f.xxxx;
    }
    float4 param_22 = below;
    float belowKey = atmosMeshKey(param_22);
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
    float2 param_23 = float2(colId, eaveBucket + 19.299999237060546875f);
    float spoutSeed = hash12(param_23);
    if (spoutSeed > (0.319999992847442626953125f + (0.37999999523162841796875f * dripDrive)))
    {
        return 0.0f.xxxx;
    }
    float2 param_24 = float2(colId + 11.69999980926513671875f, eaveBucket + 71.09999847412109375f);
    float period = 1.85000002384185791015625f * (0.7200000286102294921875f + (0.64999997615814208984375f * hash12(param_24)));
    float2 param_25 = float2(colId + 37.09999847412109375f, eaveBucket + 5.900000095367431640625f);
    float phaseOff = hash12(param_25);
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
    float _3271;
    if (rel.y < 0.0f)
    {
        _3271 = lerp(1.0f, 0.37999999523162841796875f, -vPos);
    }
    else
    {
        _3271 = lerp(1.0f, 0.819999992847442626953125f, vPos);
    }
    float taper = _3271;
    float d = length(float2(rel.x / max(effRx * taper, 0.14000000059604644775390625f), rel.y / max(ry, 0.20000000298023223876953125f)));
    float aa = 0.5f / scale;
    float body = ((1.0f - smoothstep(1.0f - aa, 1.0f + aa, d)) * fade) * zoomFade;
    if (body <= 0.004999999888241291046142578125f)
    {
        return 0.0f.xxxx;
    }
    float _3320;
    if (hanging)
    {
        _3320 = lerp(0.550000011920928955078125f, 1.0f, smoothstep(-0.85000002384185791015625f, 0.550000011920928955078125f, vPos));
    }
    else
    {
        _3320 = smoothstep(-1.0f, 0.449999988079071044921875f, vPos);
    }
    float tailGrad = _3320;
    float coreGrad = 1.0f - smoothstep(0.1500000059604644775390625f, 0.980000019073486328125f, d);
    float2 glintPos = float2(rel.x / max(effRx * 0.7200000286102294921875f, 0.14000000059604644775390625f), (rel.y - (ry * 0.319999992847442626953125f)) / max(ry * 0.4799999892711639404296875f, 0.180000007152557373046875f));
    float glint = exp((-dot(glintPos, glintPos)) * 2.400000095367431640625f) * body;
    float rim = smoothstep(0.550000011920928955078125f, 0.980000019073486328125f, d) * body;
    float2 param_26 = q;
    float param_27 = keyDrop;
    bool param_28 = false;
    float2 param_29 = ambient_frame.xy;
    float3 drop = lotPoint(param_26, param_27, param_28, param_29);
    float3 param_30 = drop;
    float3 param_31 = localLight;
    float3 param_32 = fallingLight(param_30, param_31);
    float param_33 = flash;
    float4 dripShade = rainLight(param_32, param_33);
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
    float2 _615;
    if (orientation == 1)
    {
        _615 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _629;
        if (orientation == 2)
        {
            _629 = size - camera;
        }
        else
        {
            float2 _639;
            if (orientation == 3)
            {
                _639 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _639 = camera;
            }
            _629 = _639;
        }
        _615 = _629;
    }
    return _615;
}

float rainSurface(float2 camera, float fallback, bool hideCovered)
{
    float2 param = camera;
    float2 source = lotSource(param);
    bool _3565 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _3575;
    if (!_3565)
    {
        _3575 = any(bool2(source.x >= ambient_drift.zw.x, source.y >= ambient_drift.zw.y));
    }
    else
    {
        _3575 = _3565;
    }
    if (_3575)
    {
        return fallback;
    }
    uint _3583_dummy_parameter;
    int2 size = int2(spvTextureSize(overheadMap, uint(0), _3583_dummy_parameter));
    bool _3590 = size.y >= (2 * size.x);
    bool _3596;
    if (_3590)
    {
        _3596 = size.x > 1;
    }
    else
    {
        _3596 = _3590;
    }
    bool extended = _3596;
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
    bool _3651;
    if (hideCovered)
    {
        _3651 = (data.x & 1) != 0;
    }
    else
    {
        _3651 = hideCovered;
    }
    if (_3651)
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
    bool _3680 = rain <= 0.004999999888241291046142578125f;
    bool _3687;
    if (!_3680)
    {
        _3687 = surfPos.w >= 0.75f;
    }
    else
    {
        _3687 = _3680;
    }
    bool _3694;
    if (!_3687)
    {
        _3694 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _3694 = _3687;
    }
    if (_3694)
    {
        return 0.0f.xxxx;
    }
    float2 scene = surfPos.xy - ambient_frame.xy;
    bool terrain = surfPos.w > 0.25f;
    float groundD = surfPos.z;
    if (!terrain)
    {
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _3725;
        if (ground < 1.0f)
        {
            _3725 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        else
        {
            _3725 = (scene.y + (40.0f * ambient_contact.w)) / 16.0f;
        }
        groundD = _3725;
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
        bool _3794 = !terrain;
        bool _3804;
        if (_3794)
        {
            _3804 = (depth + (0.800000011920928955078125f * height)) <= surfPos.z;
        }
        else
        {
            _3804 = _3794;
        }
        if (_3804)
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
    float _4158;
    if (ambient_season.x > 1.5f)
    {
        _4158 = smoothstep(0.0199999995529651641845703125f, 0.3499999940395355224609375f, ambient_season.y) * (1.0f - ambient_weather.w);
    }
    else
    {
        _4158 = 0.0f;
    }
    float snow = _4158;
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
    bool _3455 = ambient_sunLot.w <= 0.0f;
    bool _3468;
    if (!_3455)
    {
        bool _3461 = ambient_params.y > 0.5f;
        bool _3467;
        if (_3461)
        {
            _3467 = ambient_clouds.y < 0.5f;
        }
        else
        {
            _3467 = _3461;
        }
        _3468 = _3467;
    }
    else
    {
        _3468 = _3455;
    }
    if (_3468)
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
    bool _4256 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _4268;
    if (!_4256)
    {
        float2 _4265 = ambient_drift.zw - 1.0f.xx;
        _4268 = any(bool2(lot.x >= _4265.x, lot.y >= _4265.y));
    }
    else
    {
        _4268 = _4256;
    }
    if (_4268)
    {
        float margin = ambient_seasonExtra2.w;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _4289 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _4300;
        if (!_4289)
        {
            uint _4297_dummy_parameter;
            int2 _4297 = int2(spvTextureSize(surMask, uint(0), _4297_dummy_parameter));
            _4300 = any(bool2(at.x >= _4297.x, at.y >= _4297.y));
        }
        else
        {
            _4300 = _4289;
        }
        if (_4300)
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
    int param_1 = 0;
    int bits_1 = indoorCell(param, param_1).z;
    if ((bits_1 & 176) != 16)
    {
        return false;
    }
    int part = bits_1 & 7;
    if (part == 0)
    {
        return true;
    }
    float2 _4360;
    if (part == 1)
    {
        _4360 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _4366;
        if (part == 2)
        {
            _4366 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _4374 = (part == 3).xx;
            _4366 = float2(_4374.x ? (-1.0f).xx.x : 1.0f.xx.x, _4374.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _4360 = _4366;
    }
    float2 toward = _4360;
    return dot(frac(at_1) - 0.5f.xx, toward) >= 0.0f;
}

float2 cameraFromLot(float2 lot)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _4213;
    if (orientation == 1)
    {
        _4213 = float2(size.y - lot.y, lot.x);
    }
    else
    {
        float2 _4227;
        if (orientation == 2)
        {
            _4227 = size - lot;
        }
        else
        {
            float2 _4236;
            if (orientation == 3)
            {
                _4236 = float2(lot.y, size.x - lot.x);
            }
            else
            {
                _4236 = lot;
            }
            _4227 = _4236;
        }
        _4213 = _4227;
    }
    return _4213;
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

float4 rainImpacts(float2 pixel, float scale, float time, float rain, float water, float4 surfPos, float3 surf, float terrain, float3 localLight, float flash)
{
    float zoomFade = smoothstep(0.2800000011920928955078125f, 1.4500000476837158203125f, scale);
    bool _4437 = (zoomFade <= 0.00999999977648258209228515625f) || (rain <= 0.0199999995529651641845703125f);
    bool _4444;
    if (!_4437)
    {
        _4444 = surfPos.w >= 0.75f;
    }
    else
    {
        _4444 = _4437;
    }
    bool _4451;
    if (!_4444)
    {
        _4451 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _4451 = _4444;
    }
    if (_4451)
    {
        return 0.0f.xxxx;
    }
    bool ground = surfPos.w > 0.25f;
    bool _4460 = !ground;
    bool _4468;
    if (_4460)
    {
        _4468 = (surf.z - terrain) <= 3.0f;
    }
    else
    {
        _4468 = _4460;
    }
    if (_4468)
    {
        return 0.0f.xxxx;
    }
    float2 param = surf.xy;
    float2 lot = lotSource(param);
    float pool = 0.0f;
    bool _4487;
    if (ground)
    {
        float2 param_1 = surf.xy;
        float2 param_2 = lot;
        _4487 = pavedGround(param_1, param_2);
    }
    else
    {
        _4487 = ground;
    }
    if (_4487)
    {
        float _4493;
        if (ambient_params.y > 0.5f)
        {
            _4493 = water;
        }
        else
        {
            _4493 = smoothstep(0.119999997317790985107421875f, 0.85000002384185791015625f, ambient_weather.y);
        }
        pool = _4493;
    }
    float splash = 0.0f;
    float ripple = 0.0f;
    float trough = 0.0f;
    float2x2 _4525;
    for (int layer = 0; layer < 2; layer++)
    {
        float frequency = (layer == 0) ? 1.2799999713897705078125f : 2.190000057220458984375f;
        if (layer == 0)
        {
            _4525 = float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f));
        }
        else
        {
            _4525 = float2x2(float2(0.959999978542327880859375f, -0.2800000011920928955078125f), float2(0.2800000011920928955078125f, 0.959999978542327880859375f));
        }
        float2x2 basis = _4525;
        float2 g = (mul(lot, basis) * frequency) + (float2(17.299999237060546875f, 9.1000003814697265625f) * float(layer));
        float2 cell = floor(g);
        float2 param_3 = cell + (37.5f * float(layer)).xx;
        float seed = hash12(param_3);
        float rate = ((layer == 0) ? 1.03999996185302734375f : 1.46000003814697265625f) + (0.449999988079071044921875f * seed);
        float phase = (time * rate) + (seed * 23.700000762939453125f);
        float2 event = cell + (float2(1.37000000476837158203125f, -2.9100000858306884765625f) * floor(phase));
        float2 param_4 = event + 3.099999904632568359375f.xx;
        if (hash12(param_4) > (rain * (0.319999992847442626953125f + (0.23999999463558197021484375f * pool))))
        {
            continue;
        }
        float t = frac(phase);
        float age = t / rate;
        if ((age > 0.319999992847442626953125f) && (pool < 0.07999999821186065673828125f))
        {
            continue;
        }
        float2 param_5 = event + 7.900000095367431640625f.xx;
        float2 param_6 = event + 31.3999996185302734375f.xx;
        float2 jitter = float2(hash12(param_5), hash12(param_6));
        float2 d = mul(basis, (frac(g) - 0.310000002384185791015625f.xx) - (jitter * 0.37999999523162841796875f));
        float r = length(d);
        if (r > 0.310000002384185791015625f)
        {
            continue;
        }
        float2 param_7 = d;
        float2 param_8 = 0.0f.xx;
        float2 view = cameraFromLot(param_7) - cameraFromLot(param_8);
        float2 iso = float2(view.x - view.y, view.x + view.y) * 0.707107007503509521484375f;
        float px = frequency / (45.255001068115234375f * scale);
        float2 param_9 = event + 56.40000152587890625f.xx;
        float lean = (2.0f * hash12(param_9)) - 1.0f;
        float2 param_10 = event + 11.6000003814697265625f.xx;
        float mass = hash12(param_10);
        float lifetime = 0.23000000417232513427734375f + (0.0900000035762786865234375f * mass);
        if (age < lifetime)
        {
            float2 _point = float2(iso.x, 0.5f * iso.y);
            float width = (frequency * (0.00449999980628490447998046875f + (0.0024999999441206455230712890625f * mass))) + (0.680000007152557373046875f * px);
            float lift = 0.085000000894069671630859375f + (0.119999997317790985107421875f * mass);
            float side = (0.07500000298023223876953125f * lean) + (0.180000007152557373046875f * ambient_tone.y);
            float2 param_11 = _point;
            float2 param_12 = float2(side, -lift);
            float param_13 = age / lifetime;
            float param_14 = width;
            float spray = sprayBead(param_11, param_12, param_13, param_14);
            if ((pool > 0.07999999821186065673828125f) && (mass > 0.4799999892711639404296875f))
            {
                float2 param_15 = _point;
                float2 param_16 = float2((-side) * 0.829999983310699462890625f, (-lift) * 0.62000000476837158203125f);
                float param_17 = age / (0.7799999713897705078125f * lifetime);
                float param_18 = width * 0.87999999523162841796875f;
                spray = max(spray, 0.63999998569488525390625f * sprayBead(param_15, param_16, param_17, param_18));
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
    bool _4921 = !ground;
    bool _4932;
    if (_4921)
    {
        float2 param_19 = pixel;
        float param_20 = scale;
        float4 param_21 = surfPos;
        _4932 = !isExposedRoofAt(param_19, param_20, param_21);
    }
    else
    {
        _4932 = _4921;
    }
    if (_4932)
    {
        return 0.0f.xxxx;
    }
    float3 _4940;
    if (ambient_params.y < 0.00999999977648258209228515625f)
    {
        float3 param_22 = surf;
        _4940 = classicRainLight(param_22);
    }
    else
    {
        _4940 = localLight;
    }
    float3 light = _4940;
    float3 param_23 = light;
    float param_24 = flash;
    float4 lit = rainLight(param_23, param_24);
    float _4959;
    if (ambient_season.x > 1.5f)
    {
        _4959 = smoothstep(0.0199999995529651641845703125f, 0.3499999940395355224609375f, ambient_season.y) * (1.0f - ambient_weather.w);
    }
    else
    {
        _4959 = 0.0f;
    }
    float snow = _4959;
    float3 tint = lerp(lit.xyz, float3(0.180000007152557373046875f, 0.2599999904632568359375f, 0.4000000059604644775390625f), snow.xxx);
    float alpha = min((strength * lit.w) * (1.0f + snow), 0.4799999892711639404296875f);
    return float4(tint * alpha, alpha + (shade * (1.0f - alpha)));
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1033 = size.x <= 0.0f;
    bool _1040;
    if (!_1033)
    {
        _1040 = size.y <= 0.0f;
    }
    else
    {
        _1040 = _1033;
    }
    if (_1040)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1053;
    if (orientation == 1)
    {
        _1053 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1067;
        if (orientation == 2)
        {
            _1067 = size - _point;
        }
        else
        {
            float2 _1076;
            if (orientation == 3)
            {
                _1076 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1076 = _point;
            }
            _1067 = _1076;
        }
        _1053 = _1067;
    }
    float2 source = _1053;
    uint _1095_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1095_dummy_parameter));
    bool _1102 = mapSize.y >= (mapSize.x * 2);
    bool _1108;
    if (_1102)
    {
        _1108 = mapSize.x > 1;
    }
    else
    {
        _1108 = _1102;
    }
    int2 _1109;
    if (_1108)
    {
        _1109 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1109 = mapSize;
    }
    int2 baseSize = _1109;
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
    float3 _5012;
    if (s < 0.3400000035762786865234375f)
    {
        _5012 = lerp(float3(0.944999992847442626953125f, 0.86699998378753662109375f, 0.25499999523162841796875f), float3(0.8980000019073486328125f, 0.709999978542327880859375f, 0.17299999296665191650390625f), (s / 0.3400000035762786865234375f).xxx);
    }
    else
    {
        float3 _5030;
        if (s < 0.7200000286102294921875f)
        {
            _5030 = lerp(float3(0.8980000019073486328125f, 0.709999978542327880859375f, 0.17299999296665191650390625f), float3(0.834999978542327880859375f, 0.564999997615814208984375f, 0.16500000655651092529296875f), ((s - 0.3400000035762786865234375f) / 0.37999999523162841796875f).xxx);
        }
        else
        {
            _5030 = lerp(float3(0.834999978542327880859375f, 0.564999997615814208984375f, 0.16500000655651092529296875f), float3(0.68599998950958251953125f, 0.4550000131130218505859375f, 0.1410000026226043701171875f), ((s - 0.7200000286102294921875f) / 0.2800000011920928955078125f).xxx);
        }
        _5012 = _5030;
    }
    float3 goldLeaf = _5012;
    float3 _5057;
    if (s < 0.2800000011920928955078125f)
    {
        _5057 = lerp(float3(0.953000009059906005859375f, 0.834999978542327880859375f, 0.23499999940395355224609375f), float3(0.944999992847442626953125f, 0.587999999523162841796875f, 0.14499999582767486572265625f), (s / 0.2800000011920928955078125f).xxx);
    }
    else
    {
        float3 _5073;
        if (s < 0.63999998569488525390625f)
        {
            _5073 = lerp(float3(0.944999992847442626953125f, 0.587999999523162841796875f, 0.14499999582767486572265625f), float3(0.893999993801116943359375f, 0.3449999988079071044921875f, 0.097999997437000274658203125f), ((s - 0.2800000011920928955078125f) / 0.36000001430511474609375f).xxx);
        }
        else
        {
            _5073 = lerp(float3(0.893999993801116943359375f, 0.3449999988079071044921875f, 0.097999997437000274658203125f), float3(0.681999981403350830078125f, 0.23499999940395355224609375f, 0.08200000226497650146484375f), ((s - 0.63999998569488525390625f) / 0.36000001430511474609375f).xxx);
        }
        _5057 = _5073;
    }
    float3 spellboundLeaf = _5057;
    float3 _5099;
    if (s < 0.319999992847442626953125f)
    {
        _5099 = lerp(float3(0.94900000095367431640625f, 0.6549999713897705078125f, 0.18400000035762786865234375f), float3(0.88999998569488525390625f, 0.3490000069141387939453125f, 0.105999998748302459716796875f), (s / 0.319999992847442626953125f).xxx);
    }
    else
    {
        float3 _5117;
        if (s < 0.699999988079071044921875f)
        {
            _5117 = lerp(float3(0.88999998569488525390625f, 0.3490000069141387939453125f, 0.105999998748302459716796875f), float3(0.757000029087066650390625f, 0.208000004291534423828125f, 0.078000001609325408935546875f), ((s - 0.319999992847442626953125f) / 0.37999999523162841796875f).xxx);
        }
        else
        {
            _5117 = lerp(float3(0.757000029087066650390625f, 0.208000004291534423828125f, 0.078000001609325408935546875f), float3(0.545000016689300537109375f, 0.14900000393390655517578125f, 0.0670000016689300537109375f), ((s - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
        }
        _5099 = _5117;
    }
    float3 scarletLeaf = _5099;
    float3 _5144;
    if (s < 0.3400000035762786865234375f)
    {
        _5144 = lerp(float3(0.819999992847442626953125f, 0.4510000050067901611328125f, 0.45899999141693115234375f), float3(0.681999981403350830078125f, 0.31400001049041748046875f, 0.324999988079071044921875f), (s / 0.3400000035762786865234375f).xxx);
    }
    else
    {
        float3 _5160;
        if (s < 0.699999988079071044921875f)
        {
            _5160 = lerp(float3(0.681999981403350830078125f, 0.31400001049041748046875f, 0.324999988079071044921875f), float3(0.5490000247955322265625f, 0.2199999988079071044921875f, 0.231000006198883056640625f), ((s - 0.3400000035762786865234375f) / 0.36000001430511474609375f).xxx);
        }
        else
        {
            _5160 = lerp(float3(0.5490000247955322265625f, 0.2199999988079071044921875f, 0.231000006198883056640625f), float3(0.3959999978542327880859375f, 0.14499999582767486572265625f, 0.157000005245208740234375f), ((s - 0.699999988079071044921875f) / 0.300000011920928955078125f).xxx);
        }
        _5144 = _5160;
    }
    float3 burgundyLeaf = _5144;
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
    bool _5223 = ambient_season.x <= 0.5f;
    bool _5230;
    if (!_5223)
    {
        _5230 = ambient_season.x >= 1.5f;
    }
    else
    {
        _5230 = _5223;
    }
    bool _5237;
    if (!_5230)
    {
        _5237 = ambient_season.y <= 0.25f;
    }
    else
    {
        _5237 = _5230;
    }
    if (_5237)
    {
        return 0.0f.xxxx;
    }
    uint _5245_dummy_parameter;
    int2 trailSize = int2(spvTextureSize(trailMap, uint(0), _5245_dummy_parameter));
    uint _5250_dummy_parameter;
    int2 outSize = int2(spvTextureSize(outFloraMap, uint(0), _5250_dummy_parameter));
    bool _5254 = trailSize.x > 4;
    bool _5264;
    if (_5254)
    {
        _5264 = abs(trailMap.Load(int3(int2(0, 0), 0)).w - 0.5f) < 0.180000007152557373046875f;
    }
    else
    {
        _5264 = _5254;
    }
    bool hasInTrail = _5264;
    bool _5269 = ambient_prevView.w > 0.5f;
    bool _5275;
    if (_5269)
    {
        _5275 = ambient_prevView.x > 0.0f;
    }
    else
    {
        _5275 = _5269;
    }
    bool _5281;
    if (_5275)
    {
        _5281 = outSize.x > 4;
    }
    else
    {
        _5281 = _5275;
    }
    bool hasOutFlora = _5281;
    if ((!hasInTrail) && (!hasOutFlora))
    {
        return 0.0f.xxxx;
    }
    float3 _5294;
    if (surfPos.w < 0.75f)
    {
        float2 param = surfPos.xy;
        float param_1 = surfPos.z;
        bool param_2 = surfPos.w > 0.25f;
        float2 param_3 = ambient_frame.xy;
        _5294 = lotPoint(param, param_1, param_2, param_3);
    }
    else
    {
        _5294 = 0.0f.xxx;
    }
    float3 surf = _5294;
    float4 param_4 = surfPos;
    float surfKey = atmosMeshKey(param_4);
    float _5322;
    if (surfPos.w > 0.25f)
    {
        _5322 = surf.z;
    }
    else
    {
        float2 param_5 = surf.xy;
        float param_6 = ambient_contact.w;
        _5322 = terrainBaseClamped(param_5, param_6);
    }
    float surfGroundFallback = _5322;
    float _5340;
    if (surfPos.w < 0.75f)
    {
        float2 param_7 = surf.xy;
        float param_8 = surfGroundFallback;
        _5340 = terrainBaseAt(param_7, param_8);
    }
    else
    {
        _5340 = ambient_contact.w;
    }
    float refBaseZ = _5340;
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
    float _5893;
    float _5927;
    float3 _5963;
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
            bool _5532 = spawnLot.x >= (-0.5f);
            bool _5538;
            if (_5532)
            {
                _5538 = spawnLot.y >= (-0.5f);
            }
            else
            {
                _5538 = _5532;
            }
            bool _5547;
            if (_5538)
            {
                _5547 = spawnLot.x <= (lotSize.x + 0.5f);
            }
            else
            {
                _5547 = _5538;
            }
            bool _5556;
            if (_5547)
            {
                _5556 = spawnLot.y <= (lotSize.y + 0.5f);
            }
            else
            {
                _5556 = _5547;
            }
            bool inLot = _5556;
            float4 flora = 0.0f.xxxx;
            if (inLot && hasInTrail)
            {
                float2 texel = ((spawnLot + 1.0f.xx) * 32.0f) - 0.5f.xx;
                int2 tc = int2(floor(texel + 0.5f.xx));
                bool _5578 = any(bool2(tc.x < int2(0, 0).x, tc.y < int2(0, 0).y));
                bool _5586;
                if (!_5578)
                {
                    _5586 = any(bool2(tc.x >= trailSize.x, tc.y >= trailSize.y));
                }
                else
                {
                    _5586 = _5578;
                }
                if (_5586)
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
                    bool _5617 = any(bool2(tc_1.x < int2(0, 0).x, tc_1.y < int2(0, 0).y));
                    bool _5625;
                    if (!_5617)
                    {
                        _5625 = any(bool2(tc_1.x >= outSize.x, tc_1.y >= outSize.y));
                    }
                    else
                    {
                        _5625 = _5617;
                    }
                    if (_5625)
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
            bool _5637 = flora.y < 0.3499999940395355224609375f;
            bool _5644;
            if (!_5637)
            {
                _5644 = flora.x > 0.3499999940395355224609375f;
            }
            else
            {
                _5644 = _5637;
            }
            if (_5644)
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
                _5893 = 1.0f - smoothstep(-edgeSoft, edgeSoft, abs(lv) - profile);
            }
            else
            {
                _5893 = 0.0f;
            }
            float mask = _5893;
            float lifeFade = smoothstep(0.0f, 0.119999997317790985107421875f, p) * (1.0f - smoothstep(0.86000001430511474609375f, 1.0f, p));
            float alpha = (mask * 0.7799999713897705078125f) * lifeFade;
            if (alpha > 0.00999999977648258209228515625f)
            {
                if (flora.z > 0.039999999105930328369140625f)
                {
                    _5927 = flora.z;
                }
                else
                {
                    _5927 = 0.4199999868869781494140625f;
                }
                float speciesHue = _5927;
                float hueSeed = frac((rSpawn * 19.3700008392333984375f) + (rH * 7.13000011444091796875f));
                float param_23 = hueSeed;
                float param_24 = speciesHue;
                float3 leafCol = fallenLeafColorSrgb(param_23, param_24);
                float leafShade = lerp(0.7799999713897705078125f, 1.12000000476837158203125f, clamp((0.5f - (0.3499999940395355224609375f * lv)) + (0.25f * lu), 0.0f, 1.0f));
                if (ambient_params.y < 0.00999999977648258209228515625f)
                {
                    _5963 = dayDim.xxx;
                }
                else
                {
                    _5963 = lerp((0.3499999940395355224609375f * dayDim).xxx, clamp(localLight, 0.2199999988079071044921875f.xxx, 1.60000002384185791015625f.xxx), 0.85000002384185791015625f.xxx);
                }
                float3 leafLight = _5963;
                acc += float4(((leafCol * leafShade) * leafLight) * alpha, alpha);
            }
        }
    }
    return acc;
}

void frag_main()
{
    float2 pixel = floor(gl_FragCoord.xy) + 0.5f.xx;
    bool _6012 = pixel.x >= ambient_extent.x;
    bool _6021;
    if (!_6012)
    {
        _6021 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _6021 = _6012;
    }
    if (_6021)
    {
        color = 0.0f.xxxx;
        return;
    }
    float scale = max(ambient_view.z, 0.25f);
    float cover = 0.0f;
    float rain = ambient_weather.x;
    float time = ambient_weather.z;
    bool _6041 = ambient_seasonExtra.z > 0.5f;
    bool _6055;
    if (!_6041)
    {
        bool _6048 = abs(ambient_seasonExtra.z) < 0.25f;
        bool _6054;
        if (_6048)
        {
            _6054 = ambient_season.x > 1.5f;
        }
        else
        {
            _6054 = _6048;
        }
        _6055 = _6054;
    }
    else
    {
        _6055 = _6041;
    }
    bool snowing = _6055;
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
        bool _6238;
        if (empty)
        {
            _6238 = ambient_weather.y <= 0.001000000047497451305389404296875f;
        }
        else
        {
            _6238 = empty;
        }
        if (_6238)
        {
            color = 0.0f.xxxx;
            return;
        }
        float _6246;
        if (ambient_extent.w > 0.5f)
        {
            _6246 = ambient_extent.w;
        }
        else
        {
            _6246 = 1.0f;
        }
        float ambScaleSnow = _6246;
        uint _6256_dummy_parameter;
        int2 ambLimSnow = int2(spvTextureSize(ambientMap, uint(0), _6256_dummy_parameter)) - int2(1, 1);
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
        float3 _6332;
        if (ambient_params.y < 0.00999999977648258209228515625f)
        {
            _6332 = clamp(ambient_outdoorTint.xyz, 0.0f.xxx, 1.0f.xxx);
        }
        else
        {
            _6332 = lerp(0.449999988079071044921875f.xxx, clamp(snowLight, 0.2800000011920928955078125f.xxx, 1.64999997615814208984375f.xxx), 0.7799999713897705078125f.xxx);
        }
        float3 snowShade = _6332;
        float3 snowTint = float3(0.949999988079071044921875f, 0.959999978542327880859375f, 1.0f) * snowShade;
        color = float4(snowTint * cover, cover);
        return;
    }
    float _6367;
    if (ambient_extent.w > 0.5f)
    {
        _6367 = ambient_extent.w;
    }
    else
    {
        _6367 = 1.0f;
    }
    float ambScale = _6367;
    uint _6377_dummy_parameter;
    int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _6377_dummy_parameter)) - int2(1, 1);
    float2 shift = mod(floor(ambient_view.xy + 0.5f.xx), ambScale.xx);
    float4 ambientSample = ambientMap.Load(int3(clamp(int2(floor((pixel - shift) / ambScale.xx)), int2(0, 0), ambLimit), 0));
    float water = 1.0f - ambientSample.w;
    float3 localLight = ambientSample.xyz * 2.0f;
    float2 param_4 = pixel;
    bool param_5 = false;
    float4 surfPos = atmosPosAt(param_4, param_5);
    float3 sky = lerp(float3(0.319999992847442626953125f, 0.4000000059604644775390625f, 0.540000021457672119140625f), float3(0.23999999463558197021484375f, 0.2700000107288360595703125f, 0.319999992847442626953125f), clamp(ambient_clouds.x, 0.0f, 1.0f).xxx) * lerp(1.0f, 0.2199999988079071044921875f, ambient_weather.w);
    float4 reflection = (float4(sky, 1.0f) * 0.0280000008642673492431640625f) * water;
    float hail = clamp(ambient_seasonExtra2.x, 0.0f, 1.0f);
    float thunderPulse = clamp(ambient_seasonExtra2.z, 0.0f, 1.0f);
    float fireflies = clamp(ambient_seasonExtra.w, 0.0f, 1.0f);
    float thunderFlash = 0.0f;
    bool _6451 = rain > 0.0f;
    bool _6459;
    if (_6451)
    {
        _6459 = (rain > 0.60000002384185791015625f) || (thunderPulse > 0.5f);
    }
    else
    {
        _6459 = _6451;
    }
    bool hasThunder = _6459;
    if (hasThunder)
    {
        float slot = floor(time / 7.0f);
        float _6470;
        if (thunderPulse > 0.5f)
        {
            _6470 = 0.550000011920928955078125f;
        }
        else
        {
            _6470 = (rain - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float stormChance = _6470;
        float2 param_6 = float2(slot, 3.0f);
        float strikes = step(hash12(param_6), stormChance);
        float2 param_7 = float2(slot, 7.0f);
        float dt = ((time - (slot * 7.0f)) - 1.0f) - (4.0f * hash12(param_7));
        float _6500;
        if (dt < 0.0f)
        {
            _6500 = 0.0f;
        }
        else
        {
            float _6510;
            if (dt < 0.180000007152557373046875f)
            {
                _6510 = 0.0f;
            }
            else
            {
                _6510 = 0.699999988079071044921875f * exp((-(dt - 0.180000007152557373046875f)) * 9.0f);
            }
            _6500 = exp((-dt) * 10.0f) + _6510;
        }
        float flash = _6500;
        thunderFlash = clamp(flash * strikes, 0.0f, 1.0f) * 0.2800000011920928955078125f;
    }
    float3 flashVeil = (float3(0.920000016689300537109375f, 0.939999997615814208984375f, 1.0f) * thunderFlash) * ((ambient_params.y < 0.00999999977648258209228515625f) ? 1.0f : 0.02999999932944774627685546875f);
    float rainTime = ambient_tone.x;
    float dripDrive = ((!snowing) && (rain > 0.0199999995529651641845703125f)) ? rain : 0.0f;
    float4 _6552;
    if (dripDrive > 0.00999999977648258209228515625f)
    {
        float2 param_8 = pixel;
        float4 param_9 = surfPos;
        float2 param_10 = q;
        float param_11 = scale;
        float param_12 = rainTime;
        float param_13 = dripDrive;
        float3 param_14 = localLight;
        float param_15 = thunderFlash;
        _6552 = rooftopEaveDroplets(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    }
    else
    {
        _6552 = 0.0f.xxxx;
    }
    float4 eaveDrip = _6552;
    float2 param_16 = surfPos.xy;
    float param_17 = surfPos.z;
    bool param_18 = surfPos.w > 0.25f;
    float2 param_19 = ambient_frame.xy;
    float3 surface = lotPoint(param_16, param_17, param_18, param_19);
    SurfaceExposure _6594;
    if (surfPos.w < 0.75f)
    {
        float3 param_20 = surface;
        _6594 = exposureAt(param_20);
    }
    else
    {
        SurfaceExposure _6603 = { 1.0f, surface.z };
        _6594 = _6603;
    }
    SurfaceExposure exposure = _6594;
    float exposed = exposure.sky;
    float2 param_21 = pixel;
    float param_22 = scale;
    float param_23 = rainTime;
    float param_24 = rain;
    float4 param_25 = surfPos;
    float3 param_26 = localLight;
    float param_27 = thunderFlash;
    float4 rain3d = fallingRain(param_21, param_22, param_23, param_24, param_25, param_26, param_27);
    if (exposed <= 0.00999999977648258209228515625f)
    {
        float4 behind = (rain3d + (reflection * (1.0f - rain3d.w))) + float4(flashVeil, 0.0f);
        color = eaveDrip + (behind * (1.0f - eaveDrip.w));
        return;
    }
    float4 rainCol = 0.0f.xxxx;
    if (rain > 0.0f)
    {
        float4 _6659;
        if (surfPos.w < 0.75f)
        {
            float2 param_28 = pixel;
            float3 param_29 = surface;
            float param_30 = rain;
            float param_31 = rainTime;
            float3 param_32 = localLight;
            _6659 = rainMist(param_28, param_29, param_30, param_31, param_32);
        }
        else
        {
            _6659 = 0.0f.xxxx;
        }
        float4 mist = _6659;
        reflection = mist + (reflection * (1.0f - mist.w));
        float2 param_33 = pixel;
        float param_34 = scale;
        float param_35 = rainTime;
        float param_36 = rain;
        float param_37 = water;
        float4 param_38 = surfPos;
        float3 param_39 = surface;
        float param_40 = exposure.terrain;
        float3 param_41 = localLight;
        float param_42 = thunderFlash;
        float4 groundFx = rainImpacts(param_33, param_34, param_35, param_36, param_37, param_38, param_39, param_40, param_41, param_42);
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
                float2 param_43 = at_1 + (float(layer_1) * 53.0f).xx;
                if (hash12(param_43) > (hail * 0.449999988079071044921875f))
                {
                    continue;
                }
                float2 param_44 = at_1 + 11.0f.xx;
                float2 param_45 = at_1 + 19.0f.xx;
                float2 centre_1 = ((at_1 + 0.25f.xx) + (float2(hash12(param_44), hash12(param_45)) * 0.5f)) * cell_1;
                float r_1 = 1.2999999523162841796875f + (0.60000002384185791015625f * float(layer_1));
                hailCover += ((1.0f - smoothstep(r_1 * 0.4000000059604644775390625f, r_1 + (0.4000000059604644775390625f / scale), length(moved_1 - centre_1))) * 0.550000011920928955078125f);
            }
            hailCover = clamp(hailCover, 0.0f, 0.60000002384185791015625f) * exposed;
        }
        if (hasThunder || (hailCover > 0.001000000047497451305389404296875f))
        {
            float3 _6838;
            if (ambient_params.y < 0.00999999977648258209228515625f)
            {
                _6838 = clamp(ambient_outdoorTint.xyz, 0.0f.xxx, 1.0f.xxx);
            }
            else
            {
                _6838 = lerp(0.4799999892711639404296875f.xxx, clamp(localLight, 0.319999992847442626953125f.xxx, 1.7000000476837158203125f.xxx), 0.7599999904632568359375f.xxx) + (float3(0.5f, 0.560000002384185791015625f, 0.660000026226043701171875f) * thunderFlash);
            }
            float3 hailShade = _6838;
            float3 hailTint = float3(0.949999988079071044921875f, 0.980000019073486328125f, 1.0f) * hailShade;
            float4 baseCol = float4((rainCol.xyz + (hailTint * hailCover)) + flashVeil, clamp(rainCol.w + hailCover, 0.0f, 0.75f)) + (reflection * (1.0f - rainCol.w));
            color = eaveDrip + (baseCol * (1.0f - eaveDrip.w));
            return;
        }
    }
    float4 airborne = 0.0f.xxxx;
    if (rain <= 0.0199999995529651641845703125f)
    {
        float2 param_46 = q;
        float param_47 = scale;
        float param_48 = time;
        float4 param_49 = surfPos;
        float3 param_50 = localLight;
        airborne += treeFallingLeaves(param_46, param_47, param_48, param_49, param_50);
        if ((exposed > 0.5f) && (fireflies > 0.0500000007450580596923828125f))
        {
            float cell_2 = 320.0f;
            float2 moved_2 = q + float2(149.0f, 83.0f);
            float2 at_2 = floor(moved_2 / cell_2.xx);
            float2 param_51 = at_2 + 29.0f.xx;
            float r_2 = hash12(param_51);
            if (r_2 <= (fireflies * 0.054999999701976776123046875f))
            {
                float2 param_52 = at_2 + 5.0f.xx;
                float2 param_53 = at_2 + 17.0f.xx;
                float2 clump = ((at_2 + 0.25f.xx) + (float2(hash12(param_52), hash12(param_53)) * 0.5f)) * cell_2;
                if (length(moved_2 - clump) < 30.0f)
                {
                    for (int k = 0; k < 4; k++)
                    {
                        float fk = float(k);
                        float2 param_54 = at_2 + float2(fk * 11.30000019073486328125f, 3.7000000476837158203125f);
                        float h1 = hash12(param_54);
                        float2 param_55 = at_2 + float2(7.099999904632568359375f, fk * 17.8999996185302734375f);
                        float h2 = hash12(param_55);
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
