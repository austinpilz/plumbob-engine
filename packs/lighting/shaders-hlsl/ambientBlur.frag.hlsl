struct SurfaceSample
{
    float3 lot;
    float2 wallNormal;
    float z;
    float soft;
    int cls;
};

static const int2 _1736[8] = { int2(-1, 1), int2(4, 1), int2(1, -1), int2(1, 4), int2(-1, 2), int2(4, 2), int2(2, -1), int2(2, 4) };
static const int2 _2210[8] = { int2(2, 0), int2(-2, 0), int2(0, 2), int2(0, -2), int2(2, 2), int2(-2, 2), int2(2, -2), int2(-2, -2) };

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
Texture2D<float4> liftMap : register(t3, space2);
SamplerState _liftMap_sampler : register(s3, space2);
Texture2D<float4> groundMap : register(t2, space2);
SamplerState _groundMap_sampler : register(s2, space2);
Texture2D<float4> builtSurfaceMap : register(t6, space2);
SamplerState _builtSurfaceMap_sampler : register(s6, space2);
Texture2D<float4> simMaskMap : register(t4, space2);
SamplerState _simMaskMap_sampler : register(s4, space2);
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

float2 termPixel(float2 texel, float s)
{
    float param = s;
    return (texel * s) + termShift(param);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _73;
    if (terrain)
    {
        _73 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _73 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _73;
    float _97;
    if (terrain)
    {
        _97 = key;
    }
    else
    {
        _97 = key - (0.800000011920928955078125f * h);
    }
    float s = _97;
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
    float depth = depthMap.Load(int3(pixel, 0)).x;
    bool terrain = depth >= 1.0f;
    float scale = max(ambient_view.z, 0.25f);
    float4 _194;
    if (hasLift)
    {
        _194 = liftMap.Load(int3(pixel, 0));
    }
    else
    {
        _194 = 0.0f.xxxx;
    }
    float4 lift = _194;
    bool _211;
    if (terrain)
    {
        _211 = lift.z <= 0.5f;
    }
    else
    {
        _211 = terrain;
    }
    if (_211)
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
            bool _334 = max(dR, max(dU, dD)) < 1.0f;
            bool _343;
            if (_334)
            {
                _343 = abs(dL - dR) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _343 = _334;
            }
            bool _351;
            if (_343)
            {
                _351 = abs(dU - dD) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _351 = _343;
            }
            if (_351)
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
    float _397;
    if (terrain)
    {
        _397 = ambient_view.w;
    }
    else
    {
        _397 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _397;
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
            bool _448 = !terrain;
            bool _455;
            if (_448)
            {
                _455 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _455 = _448;
            }
            if (_455)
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
        if (int((built.w * 4.0f) + 0.5f) == 2)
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
    bool _544 = l.cls == c.cls;
    bool _555;
    if (_544)
    {
        _555 = length(c.lot - l.lot) < maxStep;
    }
    else
    {
        _555 = _544;
    }
    bool lOk = _555;
    bool _561 = r.cls == c.cls;
    bool _572;
    if (_561)
    {
        _572 = length(r.lot - c.lot) < maxStep;
    }
    else
    {
        _572 = _561;
    }
    bool rOk = _572;
    bool _578 = u.cls == c.cls;
    bool _589;
    if (_578)
    {
        _589 = length(c.lot - u.lot) < maxStep;
    }
    else
    {
        _589 = _578;
    }
    bool uOk = _589;
    bool _595 = d.cls == c.cls;
    bool _606;
    if (_595)
    {
        _606 = length(d.lot - c.lot) < maxStep;
    }
    else
    {
        _606 = _595;
    }
    bool dOk = _606;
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

float effectiveDepthDelta(SurfaceSample here, SurfaceSample tap, bool isPlanar, float3 nLot, float2 deltaPx, float scale, float localTol)
{
    float2 turn = here.wallNormal - tap.wallNormal;
    if (dot(turn, turn) > 1.5f)
    {
        return 100000.0f;
    }
    float rawDz = abs(tap.z - here.z);
    float minSoft = min(here.soft, tap.soft);
    bool _722;
    if (isPlanar)
    {
        _722 = tap.cls == here.cls;
    }
    else
    {
        _722 = isPlanar;
    }
    if (_722)
    {
        float planeDist = abs(dot(nLot, tap.lot - here.lot));
        float maxInPlane = (length(deltaPx) / (13.5f * max(scale, 0.25f))) + 0.119999997317790985107421875f;
        float excess3D = max(0.0f, length(tap.lot - here.lot) - maxInPlane);
        return ((planeDist * 2.150000095367431640625f) + (excess3D * 1.85000002384185791015625f)) * 27.7128124237060546875f;
    }
    bool _765 = here.cls >= 1;
    bool _771;
    if (_765)
    {
        _771 = tap.cls >= 1;
    }
    else
    {
        _771 = _765;
    }
    bool snowVsTerrain = _771;
    float _781;
    if ((tap.cls != here.cls) && (!snowVsTerrain))
    {
        _781 = (1.5499999523162841796875f * localTol) * (1.0f - smoothstep(0.100000001490116119384765625f, 0.550000011920928955078125f, minSoft));
    }
    else
    {
        _781 = 0.0f;
    }
    float clsPenalty = _781;
    bool _799 = min(here.cls, tap.cls) == 0;
    bool _808;
    if (_799)
    {
        _808 = max(here.cls, tap.cls) == 2;
    }
    else
    {
        _808 = _799;
    }
    if (_808)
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
    uint _839_dummy_parameter;
    bool hasLift = int2(spvTextureSize(liftMap, uint(0), _839_dummy_parameter)).x > 1;
    uint _845_dummy_parameter;
    bool hasSimMask = int2(spvTextureSize(simMaskMap, uint(0), _845_dummy_parameter)).x > 1;
    float scale = max(ambient_view.z, 0.25f);
    float tolerance = lerp(3.2000000476837158203125f, 8.5f, clamp((1.5f - ambient_view.z) / 1.0f, 0.0f, 1.0f));
    float _865;
    if (ambient_extent.w > 0.5f)
    {
        _865 = ambient_extent.w;
    }
    else
    {
        _865 = 1.0f;
    }
    float ambScale = _865;
    float3 total = 0.0f.xxx;
    float weight = 0.0f;
    if (ambScale > 1.5f)
    {
        uint _882_dummy_parameter;
        int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _882_dummy_parameter)) - int2(1, 1);
        float2 pCenter = float2(pixel) + 0.5f.xx;
        float param = ambScale;
        float2 ambCoord = ((pCenter - 0.5f.xx) - termShift(param)) / ambScale.xx;
        int2 baseAmb = int2(floor(ambCoord)) - int2(1, 1);
        float rMax = 1.96000003814697265625f * ambScale;
        float3 minC = 2.0f.xxx;
        float3 maxC = (-1.0f).xxx;
        float3 c00 = 0.5f.xxx;
        float3 c10 = 0.5f.xxx;
        float3 c01 = 0.5f.xxx;
        float3 c11 = 0.5f.xxx;
        float3 radTotal = 0.0f.xxx;
        float radWeight = 0.0f;
        for (int y = 0; y < 4; y++)
        {
            for (int x = 0; x < 4; x++)
            {
                int2 ambTap = clamp(baseAmb + int2(x, y), int2(0, 0), ambLimit);
                float3 v = ambientMap.Load(int3(ambTap, 0)).xyz;
                minC = min(minC, v);
                maxC = max(maxC, v);
                if ((y == 1) && (x == 1))
                {
                    c00 = v;
                }
                else
                {
                    if ((y == 1) && (x == 2))
                    {
                        c10 = v;
                    }
                    else
                    {
                        if ((y == 2) && (x == 1))
                        {
                            c01 = v;
                        }
                        else
                        {
                            if ((y == 2) && (x == 2))
                            {
                                c11 = v;
                            }
                        }
                    }
                }
                float2 param_1 = float2(ambTap);
                float param_2 = ambScale;
                int2 fullTap = clamp(int2(termPixel(param_1, param_2)), int2(0, 0), limit);
                float uDist = clamp(1.0f - (length((float2(fullTap) + 0.5f.xx) - pCenter) / rMax), 0.0f, 1.0f);
                float sw = (uDist * uDist) * (3.0f - (2.0f * uDist));
                radTotal += (v * sw);
                radWeight += sw;
            }
        }
        float2 biFrac = clamp(ambCoord - float2(baseAmb + int2(1, 1)), 0.0f.xx, 1.0f.xx);
        float3 biCol = lerp(lerp(c00, c10, biFrac.x.xxx), lerp(c01, c11, biFrac.x.xxx), biFrac.y.xxx);
        float3 span = maxC - minC;
        float maxSpan = max(span.x, max(span.y, span.z));
        float dC = depthMap.Load(int3(pixel, 0)).x;
        bool _1092;
        if (hasLift)
        {
            _1092 = liftMap.Load(int3(pixel, 0)).z > 0.5f;
        }
        else
        {
            _1092 = hasLift;
        }
        bool snow = _1092;
        if (maxSpan <= 0.0024999999441206455230712890625f)
        {
            bool _1099 = dC >= 1.0f;
            bool _1108;
            if (_1099)
            {
                _1108 = groundMap.Load(int3(pixel, 0)).x >= 1.0f;
            }
            else
            {
                _1108 = _1099;
            }
            if (_1108)
            {
                return float4(0.5f, 0.5f, 0.5f, -1.0f);
            }
            float _1114;
            if (snow)
            {
                _1114 = 2.0f;
            }
            else
            {
                _1114 = float(dC >= 1.0f);
            }
            return float4(biCol, _1114);
        }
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
            if ((max(abs(gTL - gC), abs(gBR - gC)) < 0.00120000005699694156646728515625f) && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                return float4(radTotal / radWeight.xxx, snow ? 2.0f : 1.0f);
            }
        }
        else
        {
            bool _1242 = maxSpan <= 0.008000000379979610443115234375f;
            bool _1255;
            if (_1242)
            {
                _1255 = max(dC, max(max(dTL, dTR), max(dBL, dBR))) < 1.0f;
            }
            else
            {
                _1255 = _1242;
            }
            bool _1267;
            if (_1255)
            {
                _1267 = abs((0.5f * (dTL + dBR)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1267 = _1255;
            }
            bool _1278;
            if (_1267)
            {
                _1278 = abs((0.5f * (dTR + dBL)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1278 = _1267;
            }
            bool _1292;
            if (_1278)
            {
                _1292 = max(abs(dBR - dTL), abs(dBL - dTR)) < 0.00200000009499490261077880859375f;
            }
            else
            {
                _1292 = _1278;
            }
            bool _1308;
            if (_1292)
            {
                bool _1296 = !hasSimMask;
                bool _1307;
                if (!_1296)
                {
                    _1307 = simMaskMap.Load(int3(pixel, 0)).x <= 0.001000000047497451305389404296875f;
                }
                else
                {
                    _1307 = _1296;
                }
                _1308 = _1307;
            }
            else
            {
                _1308 = _1292;
            }
            if (_1308 && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                if (!hasLift)
                {
                    return float4(radTotal / radWeight.xxx, 0.0f);
                }
                float4 lC = liftMap.Load(int3(pixel, 0));
                float4 lTL = liftMap.Load(int3(pTL, 0));
                float4 lBR = liftMap.Load(int3(pBR, 0));
                bool _1344 = lC.z <= 0.5f;
                bool _1350;
                if (_1344)
                {
                    _1350 = lTL.z <= 0.5f;
                }
                else
                {
                    _1350 = _1344;
                }
                bool _1356;
                if (_1350)
                {
                    _1356 = lBR.z <= 0.5f;
                }
                else
                {
                    _1356 = _1350;
                }
                if (_1356)
                {
                    return float4(radTotal / radWeight.xxx, 0.0f);
                }
                bool _1370 = lC.z > 0.5f;
                bool _1376;
                if (_1370)
                {
                    _1376 = lTL.z > 0.5f;
                }
                else
                {
                    _1376 = _1370;
                }
                bool _1382;
                if (_1376)
                {
                    _1382 = lBR.z > 0.5f;
                }
                else
                {
                    _1382 = _1376;
                }
                bool _1400;
                if (_1382)
                {
                    _1400 = max(abs(lTL.y - lC.y), abs(lBR.y - lC.y)) < 0.0599999986588954925537109375f;
                }
                else
                {
                    _1400 = _1382;
                }
                if (_1400)
                {
                    return float4(radTotal / radWeight.xxx, 2.0f);
                }
            }
        }
        int2 param_3 = pixel;
        bool param_4 = hasLift;
        bool param_5 = hasSimMask;
        SurfaceSample here = surfaceSampleAt(param_3, param_4, param_5);
        if (here.cls < 0)
        {
            return float4(0.5f, 0.5f, 0.5f, -1.0f);
        }
        int _1430;
        if (here.cls == 0)
        {
            _1430 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
        }
        else
        {
            _1430 = 1;
        }
        int pStep = _1430;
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
        bool _1512 = reconstructPlane(param_18, param_19, param_20, param_21, param_22, param_23, param_24, param_25);
        float3 nLot = param_25;
        bool isPlanar = _1512;
        float bestDz = 1000000000.0f;
        float maxTapZ = -1000000000.0f;
        float bestLuma = -1.0f;
        float3 bestColor = 0.5f.xxx;
        float3 brightColor = c00;
        float _1667;
        for (int y_1 = 0; y_1 < 4; y_1++)
        {
            for (int x_1 = 0; x_1 < 4; x_1++)
            {
                int2 ambTap_1 = clamp(baseAmb + int2(x_1, y_1), int2(0, 0), ambLimit);
                float2 param_26 = float2(ambTap_1);
                float param_27 = ambScale;
                int2 fullTap_1 = clamp(int2(termPixel(param_26, param_27)), int2(0, 0), limit);
                float2 fullCenter = float2(fullTap_1) + 0.5f.xx;
                float2 delta = fullCenter - pCenter;
                float uDist_1 = clamp(1.0f - (length(delta) / rMax), 0.0f, 1.0f);
                if (uDist_1 <= 0.0f)
                {
                    continue;
                }
                int2 param_28 = fullTap_1;
                bool param_29 = hasLift;
                bool param_30 = hasSimMask;
                SurfaceSample tap = surfaceSampleAt(param_28, param_29, param_30);
                if (tap.cls < 0)
                {
                    continue;
                }
                float3 tapCol = ambientMap.Load(int3(ambTap_1, 0)).xyz;
                float localTol = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap.soft)));
                SurfaceSample param_31 = here;
                SurfaceSample param_32 = tap;
                bool param_33 = isPlanar;
                float3 param_34 = nLot;
                float2 param_35 = delta;
                float param_36 = scale;
                float param_37 = localTol;
                float dz = effectiveDepthDelta(param_31, param_32, param_33, param_34, param_35, param_36, param_37);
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
                float spatialW = (uDist_1 * uDist_1) * (3.0f - (2.0f * uDist_1));
                bool _1660 = here.cls == 0;
                bool _1666;
                if (_1660)
                {
                    _1666 = tap.cls == 0;
                }
                else
                {
                    _1666 = _1660;
                }
                if (_1666)
                {
                    _1667 = (0.2800000011920928955078125f * smoothstep(0.60000002384185791015625f, 0.89999997615814208984375f, uDist_1)) * (1.0f - smoothstep(5.0f, 18.0f, dz));
                }
                else
                {
                    _1667 = 0.0f;
                }
                float creaseAA = _1667;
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
                int2 ambTap_2 = clamp(baseAmb + _1736[i], int2(0, 0), ambLimit);
                float2 param_38 = float2(ambTap_2);
                float param_39 = ambScale;
                int2 fullTap_2 = clamp(int2(termPixel(param_38, param_39)), int2(0, 0), limit);
                float2 fullCenter_1 = float2(fullTap_2) + 0.5f.xx;
                float2 delta_1 = fullCenter_1 - pCenter;
                float uDist_2 = clamp(1.0f - (length(delta_1) / rOuter), 0.0f, 1.0f);
                if (uDist_2 <= 0.0f)
                {
                    continue;
                }
                int2 param_40 = fullTap_2;
                bool param_41 = hasLift;
                bool param_42 = hasSimMask;
                SurfaceSample tap_1 = surfaceSampleAt(param_40, param_41, param_42);
                if (tap_1.cls < 0)
                {
                    continue;
                }
                float localTol_1 = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap_1.soft)));
                SurfaceSample param_43 = here;
                SurfaceSample param_44 = tap_1;
                bool param_45 = isPlanar;
                float3 param_46 = nLot;
                float2 param_47 = delta_1;
                float param_48 = scale;
                float param_49 = localTol_1;
                float dz_1 = effectiveDepthDelta(param_43, param_44, param_45, param_46, param_47, param_48, param_49);
                float3 tapCol_1 = ambientMap.Load(int3(ambTap_2, 0)).xyz;
                maxTapZ = max(maxTapZ, tap_1.z);
                if (dz_1 < bestDz)
                {
                    bestDz = dz_1;
                    bestColor = tapCol_1;
                }
                float w_1 = exp((-dz_1) / localTol_1) * ((uDist_2 * uDist_2) * (3.0f - (2.0f * uDist_2)));
                total += (tapCol_1 * w_1);
                weight += w_1;
            }
        }
        bool3 _1869 = ((here.z - maxTapZ) > (2.5f * tolerance)).xxx;
        float3 fallbackCol = float3(_1869.x ? brightColor.x : bestColor.x, _1869.y ? brightColor.y : bestColor.y, _1869.z ? brightColor.z : bestColor.z);
        float3 _1874;
        if (weight > 9.9999997473787516355514526367188e-05f)
        {
            _1874 = total / weight.xxx;
        }
        else
        {
            _1874 = fallbackCol;
        }
        float3 resolved = _1874;
        return float4(resolved, float(here.cls));
    }
    int2 param_50 = pixel;
    bool param_51 = hasLift;
    bool param_52 = hasSimMask;
    SurfaceSample here_1 = surfaceSampleAt(param_50, param_51, param_52);
    if (here_1.cls < 0)
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    int gIdx = 0;
    SurfaceSample grid[9];
    SurfaceSample _1935;
    for (int y_2 = -1; y_2 <= 1; y_2++)
    {
        for (int x_2 = -1; x_2 <= 1; x_2++)
        {
            int _1928 = gIdx;
            gIdx = _1928 + 1;
            if ((x_2 == 0) && (y_2 == 0))
            {
                _1935 = here_1;
            }
            else
            {
                int2 param_53 = clamp(pixel + int2(x_2, y_2), int2(0, 0), limit);
                bool param_54 = hasLift;
                bool param_55 = hasSimMask;
                _1935 = surfaceSampleAt(param_53, param_54, param_55);
            }
            grid[_1928] = _1935;
        }
    }
    int _1963;
    if (here_1.cls == 0)
    {
        _1963 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
    }
    else
    {
        _1963 = 1;
    }
    int pStep1 = _1963;
    bool _1976;
    float3 nLot_1;
    if (pStep1 == 1)
    {
        SurfaceSample param_56 = here_1;
        SurfaceSample param_57 = grid[3];
        SurfaceSample param_58 = grid[5];
        SurfaceSample param_59 = grid[1];
        SurfaceSample param_60 = grid[7];
        float param_61 = scale;
        float param_62 = 1.0f;
        float3 param_63;
        bool _2000 = reconstructPlane(param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63);
        nLot_1 = param_63;
        _1976 = _2000;
    }
    else
    {
        int2 param_64 = clamp(pixel + int2(-pStep1, 0), int2(0, 0), limit);
        bool param_65 = hasLift;
        bool param_66 = hasSimMask;
        int2 param_67 = clamp(pixel + int2(pStep1, 0), int2(0, 0), limit);
        bool param_68 = hasLift;
        bool param_69 = hasSimMask;
        int2 param_70 = clamp(pixel + int2(0, -pStep1), int2(0, 0), limit);
        bool param_71 = hasLift;
        bool param_72 = hasSimMask;
        int2 param_73 = clamp(pixel + int2(0, pStep1), int2(0, 0), limit);
        bool param_74 = hasLift;
        bool param_75 = hasSimMask;
        SurfaceSample param_76 = here_1;
        SurfaceSample param_77 = surfaceSampleAt(param_64, param_65, param_66);
        SurfaceSample param_78 = surfaceSampleAt(param_67, param_68, param_69);
        SurfaceSample param_79 = surfaceSampleAt(param_70, param_71, param_72);
        SurfaceSample param_80 = surfaceSampleAt(param_73, param_74, param_75);
        float param_81 = scale;
        float param_82 = float(pStep1);
        float3 param_83;
        bool _2065 = reconstructPlane(param_76, param_77, param_78, param_79, param_80, param_81, param_82, param_83);
        nLot_1 = param_83;
        _1976 = _2065;
    }
    bool isPlanar_1 = _1976;
    float _2072;
    if (here_1.cls == 0)
    {
        _2072 = max(tolerance * 2.099999904632568359375f, 9.5f);
    }
    else
    {
        _2072 = tolerance;
    }
    float baseTol1 = _2072;
    gIdx = 0;
    for (int y_3 = -1; y_3 <= 1; y_3++)
    {
        for (int x_3 = -1; x_3 <= 1; x_3++)
        {
            int2 tapPx = clamp(pixel + int2(x_3, y_3), int2(0, 0), limit);
            int _2108 = gIdx;
            gIdx = _2108 + 1;
            SurfaceSample tap_2 = grid[_2108];
            if (tap_2.cls < 0)
            {
                continue;
            }
            float localTol_2 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_2.soft)));
            SurfaceSample param_84 = here_1;
            SurfaceSample param_85 = tap_2;
            bool param_86 = isPlanar_1;
            float3 param_87 = nLot_1;
            float2 param_88 = float2(float(x_3), float(y_3));
            float param_89 = scale;
            float param_90 = localTol_2;
            float dz_2 = effectiveDepthDelta(param_84, param_85, param_86, param_87, param_88, param_89, param_90);
            float w_2 = exp((-dz_2) / localTol_2) * exp((-float((x_3 * x_3) + (y_3 * y_3))) / 2.599999904632568359375f);
            total += (ambientMap.Load(int3(tapPx, 0)).xyz * w_2);
            weight += w_2;
        }
    }
    float outerFade = smoothstep(1.14999997615814208984375f, 1.64999997615814208984375f, ambient_view.z);
    if (outerFade > 0.001000000047497451305389404296875f)
    {
        for (int i_1 = 0; i_1 < 8; i_1++)
        {
            float d2 = float((_2210[i_1].x * _2210[i_1].x) + (_2210[i_1].y * _2210[i_1].y));
            float outerSpatial = outerFade * exp((-d2) / 3.400000095367431640625f);
            int2 tapPx_1 = clamp(pixel + _2210[i_1], int2(0, 0), limit);
            int2 param_91 = tapPx_1;
            bool param_92 = hasLift;
            bool param_93 = hasSimMask;
            SurfaceSample tap_3 = surfaceSampleAt(param_91, param_92, param_93);
            if (tap_3.cls < 0)
            {
                continue;
            }
            float localTol_3 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_3.soft)));
            SurfaceSample param_94 = here_1;
            SurfaceSample param_95 = tap_3;
            bool param_96 = isPlanar_1;
            float3 param_97 = nLot_1;
            float2 param_98 = float2(_2210[i_1]);
            float param_99 = scale;
            float param_100 = localTol_3;
            float dz_3 = effectiveDepthDelta(param_94, param_95, param_96, param_97, param_98, param_99, param_100);
            float w_3 = exp((-dz_3) / localTol_3) * outerSpatial;
            total += (ambientMap.Load(int3(tapPx_1, 0)).xyz * w_3);
            weight += w_3;
        }
    }
    float3 _2317;
    if (weight > 9.9999997473787516355514526367188e-05f)
    {
        _2317 = total / weight.xxx;
    }
    else
    {
        _2317 = ambientMap.Load(int3(pixel, 0)).xyz;
    }
    float3 outCol = _2317;
    return float4(outCol, float(here_1.cls));
}

void frag_main()
{
    int2 param = int2(gl_FragCoord.xy);
    color = resolveLight(param);
    bool _2353 = ambient_previousView.z <= 0.0f;
    bool _2361;
    if (!_2353)
    {
        _2361 = color.w < 0.0f;
    }
    else
    {
        _2361 = _2353;
    }
    bool _2368;
    if (!_2361)
    {
        _2368 = color.w > 1.0f;
    }
    else
    {
        _2368 = _2361;
    }
    if (_2368)
    {
        return;
    }
    float2 scene = (gl_FragCoord.xy - ambient_view.xy) / ambient_view.z.xx;
    float2 previousPx = (scene * ambient_previousView.z) + ambient_previousView.xy;
    bool _2395 = any(bool2(previousPx.x < 0.5f.xx.x, previousPx.y < 0.5f.xx.y));
    bool _2407;
    if (!_2395)
    {
        float2 _2404 = ambient_extent.xy - 0.5f.xx;
        _2407 = any(bool2(previousPx.x > _2404.x, previousPx.y > _2404.y));
    }
    else
    {
        _2407 = _2395;
    }
    if (_2407)
    {
        return;
    }
    uint _2413_dummy_parameter;
    bool _2415 = int2(spvTextureSize(simMaskMap, uint(0), _2413_dummy_parameter)).x > 1;
    bool _2426;
    if (_2415)
    {
        _2426 = simMaskMap.Load(int3(int2(gl_FragCoord.xy), 0)).x > 0.0f;
    }
    else
    {
        _2426 = _2415;
    }
    if (_2426)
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
    float4 _2474 = color;
    float3 _2476 = _2474.xyz + (delta * (0.64999997615814208984375f * (1.0f - smoothstep(0.02500000037252902984619140625f, 0.100000001490116119384765625f, difference))));
    color.x = _2476.x;
    color.y = _2476.y;
    color.z = _2476.z;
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
