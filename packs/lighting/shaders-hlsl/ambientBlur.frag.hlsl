struct SurfaceSample
{
    float3 lot;
    float2 wallNormal;
    float z;
    float soft;
    int cls;
    bool floorMesh;
};

static const int2 _2008[8] = { int2(-1, 1), int2(4, 1), int2(1, -1), int2(1, 4), int2(-1, 2), int2(4, 2), int2(2, -1), int2(2, 4) };
static const int2 _2483[8] = { int2(2, 0), int2(-2, 0), int2(0, 2), int2(0, -2), int2(2, 2), int2(-2, 2), int2(2, -2), int2(-2, -2) };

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

Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);
Texture2D<float4> groundMap : register(t2, space2);
SamplerState _groundMap_sampler : register(s2, space2);
Texture2D<float4> builtSurfaceMap : register(t6, space2);
SamplerState _builtSurfaceMap_sampler : register(s6, space2);
Texture2D<float4> liftMap : register(t3, space2);
SamplerState _liftMap_sampler : register(s3, space2);
Texture2D<float4> simMaskMap : register(t4, space2);
SamplerState _simMaskMap_sampler : register(s4, space2);
Texture2D<float4> guideMap : register(t7, space2);
SamplerState _guideMap_sampler : register(s7, space2);
Texture2D<float4> ambientMap : register(t0, space2);
SamplerState _ambientMap_sampler : register(s0, space2);
Texture2D<float4> previousLightMap : register(t5, space2);
SamplerState _previousLightMap_sampler : register(s5, space2);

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

float4 filterWeights(float phase)
{
    float4 u = max(0.0f.xxxx, 1.0f.xxxx - (abs(float4(-1.0f, 0.0f, 1.0f, 2.0f) - phase.xxxx) * 0.5102040767669677734375f));
    return (u * u) * (3.0f.xxxx - (u * 2.0f));
}

float3 smoothLight(float2 cell, float2 uvScale)
{
    float param = frac(cell.x);
    float4 x = filterWeights(param);
    float param_1 = frac(cell.y);
    float4 y = filterWeights(param_1);
    float2 lo = float2(x.x + x.y, y.x + y.y);
    float2 hi = float2(x.z + x.w, y.z + y.w);
    float2 a = ((floor(cell) - 0.5f.xx) + (float2(x.y, y.y) / lo)) * uvScale;
    float2 b = ((floor(cell) + 1.5f.xx) + (float2(x.w, y.w) / hi)) * uvScale;
    float2 t = hi / (lo + hi);
    float3 top = lerp(ambientMap.SampleLevel(_ambientMap_sampler, a, 0.0f).xyz, ambientMap.SampleLevel(_ambientMap_sampler, float2(b.x, a.y), 0.0f).xyz, t.x.xxx);
    float3 bottom = lerp(ambientMap.SampleLevel(_ambientMap_sampler, float2(a.x, b.y), 0.0f).xyz, ambientMap.SampleLevel(_ambientMap_sampler, b, 0.0f).xyz, t.x.xxx);
    return lerp(top, bottom, t.y.xxx);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _103;
    if (terrain)
    {
        _103 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _103 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _103;
    float _127;
    if (terrain)
    {
        _127 = key;
    }
    else
    {
        _127 = key - (0.800000011920928955078125f * h);
    }
    float s = _127;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

SurfaceSample surfaceSampleAt(int2 pixel, bool hasLift, bool hasSimMask)
{
    SurfaceSample s;
    s.lot = 0.0f.xxx;
    s.wallNormal = 0.0f.xx;
    s.z = -100000.0f;
    s.soft = 0.0f;
    s.cls = -1;
    s.floorMesh = false;
    float depth = depthMap.Load(int3(pixel, 0)).x;
    bool terrain = depth >= 1.0f;
    float scale = max(ambient_view.z, 0.25f);
    float4 _388;
    if (hasLift)
    {
        _388 = liftMap.Load(int3(pixel, 0));
    }
    else
    {
        _388 = 0.0f.xxxx;
    }
    float4 lift = _388;
    bool _405;
    if (terrain)
    {
        _405 = lift.z <= 0.5f;
    }
    else
    {
        _405 = terrain;
    }
    if (_405)
    {
        int2 lim = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
        int s1 = max(1, int(round(scale * 0.550000011920928955078125f)));
        int s2 = max(2, int(round(scale * 1.14999997615814208984375f)));
        float dL = min(depthMap.Load(int3(clamp(pixel - int2(s1, 0), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel - int2(s2, 0), int2(0, 0), lim), 0)).x);
        if (dL < 1.0f)
        {
            float dR = min(depthMap.Load(int3(clamp(pixel + int2(s1, 0), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel + int2(s2, 0), int2(0, 0), lim), 0)).x);
            float dU = min(depthMap.Load(int3(clamp(pixel - int2(0, s1), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel - int2(0, s2), int2(0, 0), lim), 0)).x);
            float dD = min(depthMap.Load(int3(clamp(pixel + int2(0, s1), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel + int2(0, s2), int2(0, 0), lim), 0)).x);
            bool _527 = max(dR, max(dU, dD)) < 1.0f;
            bool _536;
            if (_527)
            {
                _536 = abs(dL - dR) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _536 = _527;
            }
            bool _544;
            if (_536)
            {
                _544 = abs(dU - dD) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _544 = _536;
            }
            if (_544)
            {
                depth = 0.25f * (((dL + dR) + dU) + dD);
                terrain = false;
            }
        }
    }
    if (terrain)
    {
        depth = groundMap.Load(int3(pixel, 0)).x;
    }
    if (depth >= 1.0f)
    {
        return s;
    }
    float2 scene = ((float2(pixel) + 0.5f.xx) - ambient_view.xy) / scale.xx;
    float _587;
    if (terrain)
    {
        _587 = ambient_view.w;
    }
    else
    {
        _587 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _587;
    float2 param = scene;
    float param_1 = key;
    bool param_2 = terrain;
    float2 param_3 = ambient_frame.xy;
    float3 surface = lotPoint(param, param_1, param_2, param_3);
    int cls = int(terrain);
    if (hasLift)
    {
        if (lift.z > 0.5f)
        {
            surface += (float3(1.25f, 1.25f, 1.0f) * lift.y);
            key = (surface.x + surface.y) + (0.800000011920928955078125f * surface.z);
            cls = 2;
        }
        else
        {
            bool _638 = !terrain;
            bool _645;
            if (_638)
            {
                _645 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _645 = _638;
            }
            if (_645)
            {
                s.soft = clamp(-lift.z, 0.0f, 1.0f);
            }
        }
    }
    else
    {
        if (terrain)
        {
            key = (surface.x + surface.y) + (0.800000011920928955078125f * surface.z);
        }
    }
    if (cls == 0)
    {
        float4 built = builtSurfaceMap.Load(int3(pixel, 0));
        int kind = int((built.w * 4.0f) + 0.5f);
        s.floorMesh = kind == 1;
        if (kind == 2)
        {
            s.wallNormal = (built.xy * 2.0f) - 1.0f.xx;
        }
        if (hasSimMask)
        {
            s.soft = max(s.soft, simMaskMap.Load(int3(pixel, 0)).x * 0.64999997615814208984375f);
        }
    }
    s.lot = surface;
    s.z = key * 27.7128124237060546875f;
    s.cls = cls;
    return s;
}

bool reconstructPlane(SurfaceSample c, SurfaceSample l, SurfaceSample r, SurfaceSample u, SurfaceSample d, float scale, float pStep, out float3 outN)
{
    outN = float3(0.0f, 0.0f, 1.0f);
    float maxStep = ((0.300000011920928955078125f * pStep) / max(scale, 0.3499999940395355224609375f)) + 0.119999997317790985107421875f;
    bool _817 = l.cls == c.cls;
    bool _828;
    if (_817)
    {
        _828 = length(c.lot - l.lot) < maxStep;
    }
    else
    {
        _828 = _817;
    }
    bool lOk = _828;
    bool _834 = r.cls == c.cls;
    bool _845;
    if (_834)
    {
        _845 = length(r.lot - c.lot) < maxStep;
    }
    else
    {
        _845 = _834;
    }
    bool rOk = _845;
    bool _851 = u.cls == c.cls;
    bool _862;
    if (_851)
    {
        _862 = length(c.lot - u.lot) < maxStep;
    }
    else
    {
        _862 = _851;
    }
    bool uOk = _862;
    bool _868 = d.cls == c.cls;
    bool _879;
    if (_868)
    {
        _879 = length(d.lot - c.lot) < maxStep;
    }
    else
    {
        _879 = _868;
    }
    bool dOk = _879;
    if (!(((lOk && rOk) && uOk) && dOk))
    {
        return false;
    }
    float curvX = length((r.lot - c.lot) - (c.lot - l.lot));
    float curvY = length((d.lot - c.lot) - (c.lot - u.lot));
    if (max(curvX, curvY) > (0.07500000298023223876953125f * max(1.0f, pStep / max(scale, 1.0f))))
    {
        return false;
    }
    float3 cr = cross(r.lot - l.lot, d.lot - u.lot);
    float crLen = length(cr);
    if (crLen <= 9.9999999747524270787835121154785e-07f)
    {
        return false;
    }
    outN = cr / crLen.xxx;
    return true;
}

float2 termPixel(float2 texel, float s)
{
    float param = s;
    return (texel * s) + termShift(param);
}

SurfaceSample guidedSurface(int2 cell, int2 pixel, float scale, bool hasLift)
{
    float4 guide = guideMap.Load(int3(cell, 0));
    int kind = (int(guide.z) & 7) - 1;
    SurfaceSample s;
    s.cls = (kind >= 3) ? 0 : kind;
    s.floorMesh = kind == 3;
    float2 _746;
    if (kind == 4)
    {
        _746 = (builtSurfaceMap.Load(int3(pixel, 0)).xy * 2.0f) - 1.0f.xx;
    }
    else
    {
        _746 = 0.0f.xx;
    }
    s.wallNormal = _746;
    s.soft = guide.w;
    float key = guide.x + guide.y;
    s.z = key * 27.7128124237060546875f;
    float2 scene = ((float2(pixel) + 0.5f.xx) - ambient_view.xy) / scale.xx;
    float2 param = scene;
    float param_1 = key;
    bool param_2 = hasLift && (kind == 1);
    float2 param_3 = ambient_frame.xy;
    s.lot = lotPoint(param, param_1, param_2, param_3);
    return s;
}

float effectiveDepthDelta(SurfaceSample here, SurfaceSample tap, bool isPlanar, float3 nLot, float2 deltaPx, float scale, float localTol)
{
    float2 turn = here.wallNormal - tap.wallNormal;
    if (dot(turn, turn) > 1.5f)
    {
        return 100000.0f;
    }
    float rawDz = abs(tap.z - here.z);
    if (here.floorMesh != tap.floorMesh)
    {
        return rawDz + (8.0f * localTol);
    }
    float minSoft = min(here.soft, tap.soft);
    bool _1008;
    if (isPlanar)
    {
        _1008 = tap.cls == here.cls;
    }
    else
    {
        _1008 = isPlanar;
    }
    if (_1008)
    {
        float planeDist = abs(dot(nLot, tap.lot - here.lot));
        float maxInPlane = (length(deltaPx) / (13.5f * max(scale, 0.25f))) + 0.119999997317790985107421875f;
        float excess3D = max(0.0f, length(tap.lot - here.lot) - maxInPlane);
        return ((planeDist * 2.150000095367431640625f) + (excess3D * 1.85000002384185791015625f)) * 27.7128124237060546875f;
    }
    bool _1051 = here.cls >= 1;
    bool _1057;
    if (_1051)
    {
        _1057 = tap.cls >= 1;
    }
    else
    {
        _1057 = _1051;
    }
    bool snowVsTerrain = _1057;
    float _1067;
    if ((tap.cls != here.cls) && (!snowVsTerrain))
    {
        _1067 = (1.5499999523162841796875f * localTol) * (1.0f - smoothstep(0.100000001490116119384765625f, 0.550000011920928955078125f, minSoft));
    }
    else
    {
        _1067 = 0.0f;
    }
    float clsPenalty = _1067;
    bool _1084 = min(here.cls, tap.cls) == 0;
    bool _1093;
    if (_1084)
    {
        _1093 = max(here.cls, tap.cls) == 2;
    }
    else
    {
        _1093 = _1084;
    }
    if (_1093)
    {
        clsPenalty = 8.0f * localTol;
    }
    return rawDz + clsPenalty;
}

float4 resolveLight(int2 pixel)
{
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    if (any(bool2(pixel.x > limit.x, pixel.y > limit.y)))
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    uint _1260_dummy_parameter;
    bool hasLift = int2(spvTextureSize(liftMap, uint(0), _1260_dummy_parameter)).x > 1;
    uint _1266_dummy_parameter;
    bool hasSimMask = int2(spvTextureSize(simMaskMap, uint(0), _1266_dummy_parameter)).x > 1;
    float scale = max(ambient_view.z, 0.25f);
    float tolerance = lerp(3.2000000476837158203125f, 8.5f, clamp((1.5f - ambient_view.z) / 1.0f, 0.0f, 1.0f));
    float _1286;
    if (ambient_extent.w > 0.5f)
    {
        _1286 = ambient_extent.w;
    }
    else
    {
        _1286 = 1.0f;
    }
    float ambScale = _1286;
    float3 total = 0.0f.xxx;
    float weight = 0.0f;
    if (ambScale > 1.5f)
    {
        uint _1302_dummy_parameter;
        int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _1302_dummy_parameter)) - int2(1, 1);
        float2 pCenter = float2(pixel) + 0.5f.xx;
        float param = ambScale;
        float2 ambCoord = ((pCenter - 0.5f.xx) - termShift(param)) / ambScale.xx;
        int2 baseAmb = int2(floor(ambCoord)) - int2(1, 1);
        float rMax = 1.96000003814697265625f * ambScale;
        int2 cell = baseAmb + int2(1, 1);
        int _1339;
        if (any(bool2(cell.x < int2(0, 0).x, cell.y < int2(0, 0).y)))
        {
            _1339 = 0;
        }
        else
        {
            _1339 = int(guideMap.Load(int3(cell, 0)).z);
        }
        int flags = _1339;
        float dC = depthMap.Load(int3(pixel, 0)).x;
        bool _1366;
        if (hasLift)
        {
            _1366 = liftMap.Load(int3(pixel, 0)).z > 0.5f;
        }
        else
        {
            _1366 = hasLift;
        }
        bool snow = _1366;
        bool _1378;
        if (hasSimMask)
        {
            _1378 = simMaskMap.Load(int3(pixel, 0)).x > 0.001000000047497451305389404296875f;
        }
        else
        {
            _1378 = hasSimMask;
        }
        bool onSim = _1378;
        if ((flags >= 16) && (!onSim))
        {
            bool _1388 = dC >= 1.0f;
            bool _1397;
            if (_1388)
            {
                _1397 = groundMap.Load(int3(pixel, 0)).x >= 1.0f;
            }
            else
            {
                _1397 = _1388;
            }
            if (_1397)
            {
                return float4(0.5f, 0.5f, 0.5f, -1.0f);
            }
            float3 light = ambientMap.SampleLevel(_ambientMap_sampler, (ambCoord + 0.5f.xx) / float2(ambLimit + int2(1, 1)), 0.0f).xyz;
            float _1415;
            if (snow)
            {
                _1415 = 2.0f;
            }
            else
            {
                _1415 = float(dC >= 1.0f);
            }
            return float4(light, _1415);
        }
        int smoothClass = -1;
        int2 pTL = clamp(pixel + int2(-3, -3), int2(0, 0), limit);
        int2 pTR = clamp(pixel + int2(3, -3), int2(0, 0), limit);
        int2 pBL = clamp(pixel + int2(-3, 3), int2(0, 0), limit);
        int2 pBR = clamp(pixel + int2(3, 3), int2(0, 0), limit);
        float dTL = depthMap.Load(int3(pTL, 0)).x;
        float dTR = depthMap.Load(int3(pTR, 0)).x;
        float dBL = depthMap.Load(int3(pBL, 0)).x;
        float dBR = depthMap.Load(int3(pBR, 0)).x;
        if (min(dC, min(min(dTL, dTR), min(dBL, dBR))) >= 1.0f)
        {
            float gC = groundMap.Load(int3(pixel, 0)).x;
            if (gC >= 1.0f)
            {
                return float4(0.5f, 0.5f, 0.5f, -1.0f);
            }
            float gTL = groundMap.Load(int3(pTL, 0)).x;
            float gBR = groundMap.Load(int3(pBR, 0)).x;
            if (max(abs(gTL - gC), abs(gBR - gC)) < 0.00120000005699694156646728515625f)
            {
                smoothClass = snow ? 2 : 1;
            }
        }
        else
        {
            bool _1531 = flags >= 8;
            bool _1544;
            if (_1531)
            {
                _1544 = max(dC, max(max(dTL, dTR), max(dBL, dBR))) < 1.0f;
            }
            else
            {
                _1544 = _1531;
            }
            bool _1556;
            if (_1544)
            {
                _1556 = abs((0.5f * (dTL + dBR)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1556 = _1544;
            }
            bool _1567;
            if (_1556)
            {
                _1567 = abs((0.5f * (dTR + dBL)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1567 = _1556;
            }
            bool _1581;
            if (_1567)
            {
                _1581 = max(abs(dBR - dTL), abs(dBL - dTR)) < 0.00200000009499490261077880859375f;
            }
            else
            {
                _1581 = _1567;
            }
            if (_1581 && (!onSim))
            {
                if (!hasLift)
                {
                    smoothClass = 0;
                }
                else
                {
                    float4 lC = liftMap.Load(int3(pixel, 0));
                    float4 lTL = liftMap.Load(int3(pTL, 0));
                    float4 lBR = liftMap.Load(int3(pBR, 0));
                    bool _1609 = lC.z <= 0.5f;
                    bool _1615;
                    if (_1609)
                    {
                        _1615 = lTL.z <= 0.5f;
                    }
                    else
                    {
                        _1615 = _1609;
                    }
                    bool _1621;
                    if (_1615)
                    {
                        _1621 = lBR.z <= 0.5f;
                    }
                    else
                    {
                        _1621 = _1615;
                    }
                    if (_1621)
                    {
                        smoothClass = 0;
                    }
                    bool _1626 = lC.z > 0.5f;
                    bool _1632;
                    if (_1626)
                    {
                        _1632 = lTL.z > 0.5f;
                    }
                    else
                    {
                        _1632 = _1626;
                    }
                    bool _1638;
                    if (_1632)
                    {
                        _1638 = lBR.z > 0.5f;
                    }
                    else
                    {
                        _1638 = _1632;
                    }
                    bool _1656;
                    if (_1638)
                    {
                        _1656 = max(abs(lTL.y - lC.y), abs(lBR.y - lC.y)) < 0.0599999986588954925537109375f;
                    }
                    else
                    {
                        _1656 = _1638;
                    }
                    if (_1656)
                    {
                        smoothClass = 2;
                    }
                }
            }
        }
        if ((smoothClass >= 0) && (!onSim))
        {
            float2 param_1 = ambCoord;
            float2 param_2 = 1.0f.xx / float2(ambLimit + int2(1, 1));
            return float4(smoothLight(param_1, param_2), float(smoothClass));
        }
        int2 param_3 = pixel;
        bool param_4 = hasLift;
        bool param_5 = hasSimMask;
        SurfaceSample here = surfaceSampleAt(param_3, param_4, param_5);
        if (here.cls < 0)
        {
            return float4(0.5f, 0.5f, 0.5f, -1.0f);
        }
        int _1701;
        if (here.cls == 0)
        {
            _1701 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
        }
        else
        {
            _1701 = 1;
        }
        int pStep = _1701;
        int2 param_6 = clamp(pixel + int2(-pStep, 0), int2(0, 0), limit);
        bool param_7 = hasLift;
        bool param_8 = hasSimMask;
        SurfaceSample sL = surfaceSampleAt(param_6, param_7, param_8);
        int2 param_9 = clamp(pixel + int2(pStep, 0), int2(0, 0), limit);
        bool param_10 = hasLift;
        bool param_11 = hasSimMask;
        SurfaceSample sR = surfaceSampleAt(param_9, param_10, param_11);
        int2 param_12 = clamp(pixel + int2(0, -pStep), int2(0, 0), limit);
        bool param_13 = hasLift;
        bool param_14 = hasSimMask;
        SurfaceSample sU = surfaceSampleAt(param_12, param_13, param_14);
        int2 param_15 = clamp(pixel + int2(0, pStep), int2(0, 0), limit);
        bool param_16 = hasLift;
        bool param_17 = hasSimMask;
        SurfaceSample sD = surfaceSampleAt(param_15, param_16, param_17);
        SurfaceSample param_18 = here;
        SurfaceSample param_19 = sL;
        SurfaceSample param_20 = sR;
        SurfaceSample param_21 = sU;
        SurfaceSample param_22 = sD;
        float param_23 = scale;
        float param_24 = float(pStep);
        float3 param_25;
        bool _1783 = reconstructPlane(param_18, param_19, param_20, param_21, param_22, param_23, param_24, param_25);
        float3 nLot = param_25;
        bool isPlanar = _1783;
        float bestDz = 1000000000.0f;
        float maxTapZ = -1000000000.0f;
        float bestLuma = -1.0f;
        float3 bestColor = 0.5f.xxx;
        float3 brightColor = 0.5f.xxx;
        float _1940;
        for (int y = 0; y < 4; y++)
        {
            for (int x = 0; x < 4; x++)
            {
                int2 ambTap = clamp(baseAmb + int2(x, y), int2(0, 0), ambLimit);
                float2 param_26 = float2(ambTap);
                float param_27 = ambScale;
                int2 fullTap = clamp(int2(termPixel(param_26, param_27)), int2(0, 0), limit);
                float2 fullCenter = float2(fullTap) + 0.5f.xx;
                float2 delta = fullCenter - pCenter;
                float uDist = clamp(1.0f - (length(delta) / rMax), 0.0f, 1.0f);
                if (uDist <= 0.0f)
                {
                    continue;
                }
                int2 param_28 = ambTap;
                int2 param_29 = fullTap;
                float param_30 = scale;
                bool param_31 = hasLift;
                SurfaceSample tap = guidedSurface(param_28, param_29, param_30, param_31);
                if (tap.cls < 0)
                {
                    continue;
                }
                float3 tapCol = ambientMap.Load(int3(ambTap, 0)).xyz;
                float localTol = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap.soft)));
                SurfaceSample param_32 = here;
                SurfaceSample param_33 = tap;
                bool param_34 = isPlanar;
                float3 param_35 = nLot;
                float2 param_36 = delta;
                float param_37 = scale;
                float param_38 = localTol;
                float dz = effectiveDepthDelta(param_32, param_33, param_34, param_35, param_36, param_37, param_38);
                maxTapZ = max(maxTapZ, tap.z);
                float lum = dot(tapCol, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
                if (lum > bestLuma)
                {
                    bestLuma = lum;
                    brightColor = tapCol;
                }
                if (dz < bestDz)
                {
                    bestDz = dz;
                    bestColor = tapCol;
                }
                float spatialW = (uDist * uDist) * (3.0f - (2.0f * uDist));
                bool _1933 = here.cls == 0;
                bool _1939;
                if (_1933)
                {
                    _1939 = tap.cls == 0;
                }
                else
                {
                    _1939 = _1933;
                }
                if (_1939)
                {
                    _1940 = (0.2800000011920928955078125f * smoothstep(0.60000002384185791015625f, 0.89999997615814208984375f, uDist)) * (1.0f - smoothstep(5.0f, 18.0f, dz));
                }
                else
                {
                    _1940 = 0.0f;
                }
                float creaseAA = _1940;
                float w = max(exp((-dz) / localTol), creaseAA) * spatialW;
                total += (tapCol * w);
                weight += w;
            }
        }
        if (weight < 0.0500000007450580596923828125f)
        {
            float rOuter = 2.849999904632568359375f * ambScale;
            for (int i = 0; i < 8; i++)
            {
                int2 ambTap_1 = clamp(baseAmb + _2008[i], int2(0, 0), ambLimit);
                float2 param_39 = float2(ambTap_1);
                float param_40 = ambScale;
                int2 fullTap_1 = clamp(int2(termPixel(param_39, param_40)), int2(0, 0), limit);
                float2 fullCenter_1 = float2(fullTap_1) + 0.5f.xx;
                float2 delta_1 = fullCenter_1 - pCenter;
                float uDist_1 = clamp(1.0f - (length(delta_1) / rOuter), 0.0f, 1.0f);
                if (uDist_1 <= 0.0f)
                {
                    continue;
                }
                int2 param_41 = ambTap_1;
                int2 param_42 = fullTap_1;
                float param_43 = scale;
                bool param_44 = hasLift;
                SurfaceSample tap_1 = guidedSurface(param_41, param_42, param_43, param_44);
                if (tap_1.cls < 0)
                {
                    continue;
                }
                float localTol_1 = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap_1.soft)));
                SurfaceSample param_45 = here;
                SurfaceSample param_46 = tap_1;
                bool param_47 = isPlanar;
                float3 param_48 = nLot;
                float2 param_49 = delta_1;
                float param_50 = scale;
                float param_51 = localTol_1;
                float dz_1 = effectiveDepthDelta(param_45, param_46, param_47, param_48, param_49, param_50, param_51);
                float3 tapCol_1 = ambientMap.Load(int3(ambTap_1, 0)).xyz;
                maxTapZ = max(maxTapZ, tap_1.z);
                if (dz_1 < bestDz)
                {
                    bestDz = dz_1;
                    bestColor = tapCol_1;
                }
                float w_1 = exp((-dz_1) / localTol_1) * ((uDist_1 * uDist_1) * (3.0f - (2.0f * uDist_1)));
                total += (tapCol_1 * w_1);
                weight += w_1;
            }
        }
        bool3 _2143 = ((here.z - maxTapZ) > (2.5f * tolerance)).xxx;
        float3 fallbackCol = float3(_2143.x ? brightColor.x : bestColor.x, _2143.y ? brightColor.y : bestColor.y, _2143.z ? brightColor.z : bestColor.z);
        float3 _2149;
        if (weight > 9.9999997473787516355514526367188e-05f)
        {
            _2149 = total / weight.xxx;
        }
        else
        {
            _2149 = fallbackCol;
        }
        float3 resolved = _2149;
        return float4(resolved, float(here.cls));
    }
    int2 param_52 = pixel;
    bool param_53 = hasLift;
    bool param_54 = hasSimMask;
    SurfaceSample here_1 = surfaceSampleAt(param_52, param_53, param_54);
    if (here_1.cls < 0)
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    int gIdx = 0;
    SurfaceSample grid[9];
    SurfaceSample _2210;
    for (int y_1 = -1; y_1 <= 1; y_1++)
    {
        for (int x_1 = -1; x_1 <= 1; x_1++)
        {
            int _2203 = gIdx;
            gIdx = _2203 + 1;
            if ((x_1 == 0) && (y_1 == 0))
            {
                _2210 = here_1;
            }
            else
            {
                int2 param_55 = clamp(pixel + int2(x_1, y_1), int2(0, 0), limit);
                bool param_56 = hasLift;
                bool param_57 = hasSimMask;
                _2210 = surfaceSampleAt(param_55, param_56, param_57);
            }
            grid[_2203] = _2210;
        }
    }
    int _2238;
    if (here_1.cls == 0)
    {
        _2238 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
    }
    else
    {
        _2238 = 1;
    }
    int pStep1 = _2238;
    bool _2251;
    float3 nLot_1;
    if (pStep1 == 1)
    {
        SurfaceSample param_58 = here_1;
        SurfaceSample param_59 = grid[3];
        SurfaceSample param_60 = grid[5];
        SurfaceSample param_61 = grid[1];
        SurfaceSample param_62 = grid[7];
        float param_63 = scale;
        float param_64 = 1.0f;
        float3 param_65;
        bool _2273 = reconstructPlane(param_58, param_59, param_60, param_61, param_62, param_63, param_64, param_65);
        nLot_1 = param_65;
        _2251 = _2273;
    }
    else
    {
        int2 param_66 = clamp(pixel + int2(-pStep1, 0), int2(0, 0), limit);
        bool param_67 = hasLift;
        bool param_68 = hasSimMask;
        int2 param_69 = clamp(pixel + int2(pStep1, 0), int2(0, 0), limit);
        bool param_70 = hasLift;
        bool param_71 = hasSimMask;
        int2 param_72 = clamp(pixel + int2(0, -pStep1), int2(0, 0), limit);
        bool param_73 = hasLift;
        bool param_74 = hasSimMask;
        int2 param_75 = clamp(pixel + int2(0, pStep1), int2(0, 0), limit);
        bool param_76 = hasLift;
        bool param_77 = hasSimMask;
        SurfaceSample param_78 = here_1;
        SurfaceSample param_79 = surfaceSampleAt(param_66, param_67, param_68);
        SurfaceSample param_80 = surfaceSampleAt(param_69, param_70, param_71);
        SurfaceSample param_81 = surfaceSampleAt(param_72, param_73, param_74);
        SurfaceSample param_82 = surfaceSampleAt(param_75, param_76, param_77);
        float param_83 = scale;
        float param_84 = float(pStep1);
        float3 param_85;
        bool _2338 = reconstructPlane(param_78, param_79, param_80, param_81, param_82, param_83, param_84, param_85);
        nLot_1 = param_85;
        _2251 = _2338;
    }
    bool isPlanar_1 = _2251;
    float _2345;
    if (here_1.cls == 0)
    {
        _2345 = max(tolerance * 2.099999904632568359375f, 9.5f);
    }
    else
    {
        _2345 = tolerance;
    }
    float baseTol1 = _2345;
    gIdx = 0;
    for (int y_2 = -1; y_2 <= 1; y_2++)
    {
        for (int x_2 = -1; x_2 <= 1; x_2++)
        {
            int2 tapPx = clamp(pixel + int2(x_2, y_2), int2(0, 0), limit);
            int _2381 = gIdx;
            gIdx = _2381 + 1;
            SurfaceSample tap_2 = grid[_2381];
            if (tap_2.cls < 0)
            {
                continue;
            }
            float localTol_2 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_2.soft)));
            SurfaceSample param_86 = here_1;
            SurfaceSample param_87 = tap_2;
            bool param_88 = isPlanar_1;
            float3 param_89 = nLot_1;
            float2 param_90 = float2(float(x_2), float(y_2));
            float param_91 = scale;
            float param_92 = localTol_2;
            float dz_2 = effectiveDepthDelta(param_86, param_87, param_88, param_89, param_90, param_91, param_92);
            float w_2 = exp((-dz_2) / localTol_2) * exp((-float((x_2 * x_2) + (y_2 * y_2))) / 2.599999904632568359375f);
            total += (ambientMap.Load(int3(tapPx, 0)).xyz * w_2);
            weight += w_2;
        }
    }
    float outerFade = smoothstep(1.14999997615814208984375f, 1.64999997615814208984375f, ambient_view.z);
    if (outerFade > 0.001000000047497451305389404296875f)
    {
        for (int i_1 = 0; i_1 < 8; i_1++)
        {
            float d2 = float((_2483[i_1].x * _2483[i_1].x) + (_2483[i_1].y * _2483[i_1].y));
            float outerSpatial = outerFade * exp((-d2) / 3.400000095367431640625f);
            int2 tapPx_1 = clamp(pixel + _2483[i_1], int2(0, 0), limit);
            int2 param_93 = tapPx_1;
            bool param_94 = hasLift;
            bool param_95 = hasSimMask;
            SurfaceSample tap_3 = surfaceSampleAt(param_93, param_94, param_95);
            if (tap_3.cls < 0)
            {
                continue;
            }
            float localTol_3 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_3.soft)));
            SurfaceSample param_96 = here_1;
            SurfaceSample param_97 = tap_3;
            bool param_98 = isPlanar_1;
            float3 param_99 = nLot_1;
            float2 param_100 = float2(_2483[i_1]);
            float param_101 = scale;
            float param_102 = localTol_3;
            float dz_3 = effectiveDepthDelta(param_96, param_97, param_98, param_99, param_100, param_101, param_102);
            float w_3 = exp((-dz_3) / localTol_3) * outerSpatial;
            total += (ambientMap.Load(int3(tapPx_1, 0)).xyz * w_3);
            weight += w_3;
        }
    }
    float3 _2590;
    if (weight > 9.9999997473787516355514526367188e-05f)
    {
        _2590 = total / weight.xxx;
    }
    else
    {
        _2590 = ambientMap.Load(int3(pixel, 0)).xyz;
    }
    float3 outCol = _2590;
    return float4(outCol, float(here_1.cls));
}

bool sameSurface(int2 at, bool ground, float depth, float4 surface, float reach)
{
    float other = depthMap.Load(int3(at, 0)).x;
    if ((other >= 1.0f) != ground)
    {
        return false;
    }
    if (ground)
    {
        other = groundMap.Load(int3(at, 0)).x;
    }
    bool _217 = abs(other - depth) <= reach;
    bool _233;
    if (_217)
    {
        float4 _227 = abs(builtSurfaceMap.Load(int3(at, 0)) - surface);
        _233 = all(bool4(_227.x < 0.119999997317790985107421875f.xxxx.x, _227.y < 0.119999997317790985107421875f.xxxx.y, _227.z < 0.119999997317790985107421875f.xxxx.z, _227.w < 0.119999997317790985107421875f.xxxx.w));
    }
    else
    {
        _233 = _217;
    }
    return _233;
}

float2 surfaceInterior(int2 pixel, int2 limit)
{
    float4 surface = builtSurfaceMap.Load(int3(pixel, 0));
    float depth = depthMap.Load(int3(pixel, 0)).x;
    bool ground = depth >= 1.0f;
    if (ground)
    {
        depth = groundMap.Load(int3(pixel, 0)).x;
    }
    float reach = 0.0030000000260770320892333984375f * (0.119999997317790985107421875f + (0.100000001490116119384765625f / max(ambient_view.z, 0.25f)));
    float2 offset = 0.0f.xx;
    int2 param = min((pixel + int2(1, 0)), limit);
    bool param_1 = ground;
    float param_2 = depth;
    float4 param_3 = surface;
    float param_4 = reach;
    if (sameSurface(param, param_1, param_2, param_3, param_4))
    {
        offset.x += 1.0f;
    }
    int2 param_5 = max((pixel - int2(1, 0)), int2(0, 0));
    bool param_6 = ground;
    float param_7 = depth;
    float4 param_8 = surface;
    float param_9 = reach;
    if (sameSurface(param_5, param_6, param_7, param_8, param_9))
    {
        offset.x -= 1.0f;
    }
    int2 param_10 = min((pixel + int2(0, 1)), limit);
    bool param_11 = ground;
    float param_12 = depth;
    float4 param_13 = surface;
    float param_14 = reach;
    if (sameSurface(param_10, param_11, param_12, param_13, param_14))
    {
        offset.y += 1.0f;
    }
    int2 param_15 = max((pixel - int2(0, 1)), int2(0, 0));
    bool param_16 = ground;
    float param_17 = depth;
    float4 param_18 = surface;
    float param_19 = reach;
    if (sameSurface(param_15, param_16, param_17, param_18, param_19))
    {
        offset.y -= 1.0f;
    }
    return offset;
}

void frag_main()
{
    int2 param = int2(gl_FragCoord.xy);
    color = resolveLight(param);
    bool _2626 = ambient_previousView.z <= 0.0f;
    bool _2634;
    if (!_2626)
    {
        _2634 = color.w < 0.0f;
    }
    else
    {
        _2634 = _2626;
    }
    bool _2641;
    if (!_2634)
    {
        _2641 = color.w > 1.0f;
    }
    else
    {
        _2641 = _2634;
    }
    if (_2641)
    {
        return;
    }
    int2 param_1 = int2(gl_FragCoord.xy);
    int2 param_2 = int2(ambient_extent.xy) - int2(1, 1);
    float2 inside = surfaceInterior(param_1, param_2);
    float2 scene = ((gl_FragCoord.xy + inside) - ambient_view.xy) / ambient_view.z.xx;
    float2 previousPx = (scene * ambient_previousView.z) + ambient_previousView.xy;
    bool _2683 = any(bool2(previousPx.x < 0.5f.xx.x, previousPx.y < 0.5f.xx.y));
    bool _2695;
    if (!_2683)
    {
        float2 _2692 = ambient_extent.xy - 0.5f.xx;
        _2695 = any(bool2(previousPx.x > _2692.x, previousPx.y > _2692.y));
    }
    else
    {
        _2695 = _2683;
    }
    if (_2695)
    {
        return;
    }
    uint _2701_dummy_parameter;
    bool _2703 = int2(spvTextureSize(simMaskMap, uint(0), _2701_dummy_parameter)).x > 1;
    bool _2714;
    if (_2703)
    {
        _2714 = simMaskMap.Load(int3(int2(gl_FragCoord.xy), 0)).x > 0.0f;
    }
    else
    {
        _2714 = _2703;
    }
    if (_2714)
    {
        return;
    }
    float4 history = previousLightMap.SampleLevel(_previousLightMap_sampler, previousPx / ambient_extent.xy, 0.0f);
    if (abs(history.w - color.w) > 0.100000001490116119384765625f)
    {
        return;
    }
    float3 delta = history.xyz - color.xyz;
    float difference = max(max(abs(delta.x), abs(delta.y)), abs(delta.z));
    float4 _2762 = color;
    float3 _2764 = _2762.xyz + (delta * (0.920000016689300537109375f * (1.0f - smoothstep(0.0599999986588954925537109375f, 0.25f, difference))));
    color.x = _2764.x;
    color.y = _2764.y;
    color.z = _2764.z;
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
