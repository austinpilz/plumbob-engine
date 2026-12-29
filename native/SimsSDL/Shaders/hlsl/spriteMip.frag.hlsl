Texture2D<float4> art0 : register(t0, space2);
SamplerState _art0_sampler : register(s0, space2);
Texture2D<float4> art1 : register(t2, space2);
SamplerState _art1_sampler : register(s2, space2);
Texture2D<float4> art2 : register(t4, space2);
SamplerState _art2_sampler : register(s4, space2);
Texture2D<float4> art3 : register(t6, space2);
SamplerState _art3_sampler : register(s6, space2);
Texture2D<float4> depth0 : register(t1, space2);
SamplerState _depth0_sampler : register(s1, space2);
Texture2D<float4> depth1 : register(t3, space2);
SamplerState _depth1_sampler : register(s3, space2);
Texture2D<float4> depth2 : register(t5, space2);
SamplerState _depth2_sampler : register(s5, space2);
Texture2D<float4> depth3 : register(t7, space2);
SamplerState _depth3_sampler : register(s7, space2);

static float gl_FragDepth;
static uint inSlot;
static float4 inDepthInterval;
static float4 inDimensions;
static float2 inUV;
static float4 color;
static float4 inTint;

struct SPIRV_Cross_Input
{
    float2 inUV : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    nointerpolation float4 inDepthInterval : TEXCOORD2;
    nointerpolation uint inSlot : TEXCOORD3;
    nointerpolation float4 inDimensions : TEXCOORD4;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
    float gl_FragDepth : SV_Depth;
};

float4 fetchArt(int2 dims, int2 c)
{
    int2 p = clamp(c, int2(0, 0), dims - int2(1, 1));
    switch (inSlot)
    {
        case 0u:
        {
            return art0.Load(int3(p, 0));
        }
        case 1u:
        {
            return art1.Load(int3(p, 0));
        }
        case 2u:
        {
            return art2.Load(int3(p, 0));
        }
        default:
        {
            return art3.Load(int3(p, 0));
        }
    }
}

float fetchDepth(int2 dims, int2 c)
{
    int2 p = clamp(c, int2(0, 0), dims - int2(1, 1));
    switch (inSlot)
    {
        case 0u:
        {
            return depth0.Load(int3(p, 0)).x;
        }
        case 1u:
        {
            return depth1.Load(int3(p, 0)).x;
        }
        case 2u:
        {
            return depth2.Load(int3(p, 0)).x;
        }
        default:
        {
            return depth3.Load(int3(p, 0)).x;
        }
    }
}

float4 sampleArt(float2 uv, float2 dx, float2 dy)
{
    switch (inSlot)
    {
        case 0u:
        {
            return art0.SampleGrad(_art0_sampler, uv, dx, dy);
        }
        case 1u:
        {
            return art1.SampleGrad(_art1_sampler, uv, dx, dy);
        }
        case 2u:
        {
            return art2.SampleGrad(_art2_sampler, uv, dx, dy);
        }
        default:
        {
            return art3.SampleGrad(_art3_sampler, uv, dx, dy);
        }
    }
}

bool opaqueFootprint(float4 c00, float4 c10, float4 c01, float4 c11)
{
    return min(min(c00.w, c10.w), min(c01.w, c11.w)) >= 0.9900000095367431640625f;
}

float semiTap(float a)
{
    return float((a > 0.02999999932944774627685546875f) && (a < 0.949999988079071044921875f));
}

float colorDist(float4 a, float4 b)
{
    float3 pa = sqrt(max(a.xyz, 0.0f.xxx));
    float3 pb = sqrt(max(b.xyz, 0.0f.xxx));
    float3 d = pa - pb;
    float da = a.w - b.w;
    return sqrt((dot(d, d) * 0.64999997615814208984375f) + ((da * da) * 1.35000002384185791015625f));
}

bool shouldBevelCorner(float4 K, float4 A, float4 B, float4 O, int2 dims, int2 i0, int2 s1Off, int2 s2Off)
{
    float4 M = (A + B) * 0.5f;
    float4 param = A;
    float4 param_1 = B;
    float dAB = colorDist(param, param_1);
    float4 param_2 = K;
    float4 param_3 = A;
    float dKA = colorDist(param_2, param_3);
    float4 param_4 = K;
    float4 param_5 = B;
    float dKB = colorDist(param_4, param_5);
    float minDK = min(dKA, dKB);
    bool _344 = dAB >= 0.2199999988079071044921875f;
    bool _353;
    if (!_344)
    {
        _353 = (dAB * 2.0f) >= minDK;
    }
    else
    {
        _353 = _344;
    }
    if (_353 || (minDK <= 0.07999999821186065673828125f))
    {
        return false;
    }
    float4 param_6 = O;
    float4 param_7 = M;
    float dOM = colorDist(param_6, param_7);
    float4 param_8 = K;
    float4 param_9 = M;
    float dKM = colorDist(param_8, param_9);
    if (dOM < (dKM * 0.64999997615814208984375f))
    {
        return true;
    }
    bool _388 = M.w > (K.w + 0.25f);
    bool _397;
    if (_388)
    {
        _397 = O.w < (M.w - 0.25f);
    }
    else
    {
        _397 = _388;
    }
    if (_397)
    {
        return true;
    }
    if (dOM < 0.2199999988079071044921875f)
    {
        int2 param_10 = dims;
        int2 param_11 = i0 + s1Off;
        float4 S1 = fetchArt(param_10, param_11);
        int2 param_12 = dims;
        int2 param_13 = i0 + s2Off;
        float4 S2 = fetchArt(param_12, param_13);
        float4 param_14 = K;
        float4 param_15 = S1;
        float4 param_16 = K;
        float4 param_17 = S2;
        float dKS = min(colorDist(param_14, param_15), colorDist(param_16, param_17));
        bool _435 = dKS < 0.23999999463558197021484375f;
        bool _443;
        if (_435)
        {
            _443 = (dKS * 1.7999999523162841796875f) < minDK;
        }
        else
        {
            _443 = _435;
        }
        return _443;
    }
    return false;
}

float4 nearestSpriteColor(float2 f, float4 c00, float4 c10, float4 c01, float4 c11)
{
    float4 _244;
    if (f.y < 0.5f)
    {
        bool4 _253 = (f.x < 0.5f).xxxx;
        _244 = float4(_253.x ? c00.x : c10.x, _253.y ? c00.y : c10.y, _253.z ? c00.z : c10.z, _253.w ? c00.w : c10.w);
    }
    else
    {
        bool4 _261 = (f.x < 0.5f).xxxx;
        _244 = float4(_261.x ? c01.x : c11.x, _261.y ? c01.y : c11.y, _261.z ? c01.z : c11.z, _261.w ? c01.w : c11.w);
    }
    return _244;
}

int spriteQualityBits()
{
    return int(round(frac(inDepthInterval.w) * 8.0f));
}

bool smoothEdgesRequested()
{
    return (spriteQualityBits() & 2) != 0;
}

float magnification(float2 fw)
{
    return smoothstep(0.949999988079071044921875f, 0.699999988079071044921875f, max(fw.x, fw.y));
}

float4 catmullRomWeights(float t)
{
    float t2 = t * t;
    float t3 = t2 * t;
    return float4((((-0.5f) * t) + t2) - (0.5f * t3), (1.0f - (2.5f * t2)) + (1.5f * t3), ((0.5f * t) + (2.0f * t2)) - (1.5f * t3), ((-0.5f) * t2) + (0.5f * t3));
}

float4 catmullRomSlopes(float t)
{
    return float4(((-0.5f) + (2.0f * t)) - ((1.5f * t) * t), ((-5.0f) * t) + ((4.5f * t) * t), (0.5f + (4.0f * t)) - ((4.5f * t) * t), (-t) + ((1.5f * t) * t));
}

float4 bSplineWeights(float t)
{
    float u = 1.0f - t;
    float t2 = t * t;
    float t3 = t2 * t;
    return float4((u * u) * u, ((3.0f * t3) - (6.0f * t2)) + 4.0f, ((((-3.0f) * t3) + (3.0f * t2)) + (3.0f * t)) + 1.0f, t3) / 6.0f.xxxx;
}

float4 bSplineSlopes(float t)
{
    float u = 1.0f - t;
    return float4(((-0.5f) * u) * u, ((1.5f * t) * t) - (2.0f * t), ((((-1.5f) * t) * t) + t) + 0.5f, (0.5f * t) * t);
}

float4 reshapeEdge(float4 shaped, float4 c00, float4 c10, float4 c01, float4 c11, float2 texel, float2 fw, int2 dims)
{
    float2 param = fw;
    float magnify = magnification(param);
    float param_1 = c00.w;
    float param_2 = c10.w;
    float param_3 = c01.w;
    float param_4 = c11.w;
    float semiCount = ((semiTap(param_1) + semiTap(param_2)) + semiTap(param_3)) + semiTap(param_4);
    if ((magnify <= 0.0f) || (semiCount > 2.5f))
    {
        return shaped;
    }
    float2 p = texel - 0.5f.xx;
    int2 i0 = int2(floor(p));
    float2 f = p - float2(i0);
    float param_5 = f.x;
    float4 cx = catmullRomWeights(param_5);
    float param_6 = f.y;
    float4 cy = catmullRomWeights(param_6);
    float param_7 = f.x;
    float4 cdx = catmullRomSlopes(param_7);
    float param_8 = f.y;
    float4 cdy = catmullRomSlopes(param_8);
    float param_9 = f.x;
    float4 bx = bSplineWeights(param_9);
    float param_10 = f.y;
    float4 by = bSplineWeights(param_10);
    float param_11 = f.x;
    float4 bdx = bSplineSlopes(param_11);
    float param_12 = f.y;
    float4 bdy = bSplineSlopes(param_12);
    float3 crField = 0.0f.xxx;
    float3 bsField = 0.0f.xxx;
    float4 spread = 0.0f.xxxx;
    for (int dy = 0; dy < 4; dy++)
    {
        int2 param_13 = dims;
        int2 param_14 = i0 + int2(-1, dy - 1);
        float4 t0 = fetchArt(param_13, param_14);
        int2 param_15 = dims;
        int2 param_16 = i0 + int2(0, dy - 1);
        float4 t1 = fetchArt(param_15, param_16);
        int2 param_17 = dims;
        int2 param_18 = i0 + int2(1, dy - 1);
        float4 t2 = fetchArt(param_17, param_18);
        int2 param_19 = dims;
        int2 param_20 = i0 + int2(2, dy - 1);
        float4 t3 = fetchArt(param_19, param_20);
        float4 row = float4(t0.w, t1.w, t2.w, t3.w);
        crField += float3(dot(row, cx) * cy[dy], dot(row, cdx) * cy[dy], dot(row, cx) * cdy[dy]);
        bsField += float3(dot(row, bx) * by[dy], dot(row, bdx) * by[dy], dot(row, bx) * bdy[dy]);
        spread += (((((t0 * bx.x) + (t1 * bx.y)) + (t2 * bx.z)) + (t3 * bx.w)) * by[dy]);
    }
    float3 field = lerp(crField, bsField, 0.75f.xxx);
    float2 edgeFw = max(fw, 1.0f.xx);
    float screenSlope = (abs(field.y) * edgeFw.x) + (abs(field.z) * edgeFw.y);
    float coverage = clamp(((field.x - 0.5f) / max(screenSlope, 9.9999997473787516355514526367188e-05f)) + 0.5f, 0.0f, 1.0f);
    float4 bilinear = lerp(lerp(c00, c10, f.x.xxxx), lerp(c01, c11, f.x.xxxx), f.y.xxxx);
    float4 _902;
    if (shaped.w > 0.0199999995529651641845703125f)
    {
        _902 = shaped;
    }
    else
    {
        bool4 _912 = (bilinear.w > 0.0199999995529651641845703125f).xxxx;
        _902 = float4(_912.x ? bilinear.x : spread.x, _912.y ? bilinear.y : spread.y, _912.z ? bilinear.z : spread.z, _912.w ? bilinear.w : spread.w);
    }
    float4 source = _902;
    float4 _919;
    if (source.w > 9.9999997473787516355514526367188e-05f)
    {
        _919 = float4((source.xyz / source.w.xxx) * coverage, coverage);
    }
    else
    {
        _919 = 0.0f.xxxx;
    }
    float4 rebuilt = _919;
    return lerp(shaped, rebuilt, magnify.xxxx);
}

void frag_main()
{
    int2 artDims = int2(inDimensions.xy);
    int2 depthDims = int2(inDimensions.zw);
    float2 texSize = float2(artDims);
    float2 halfTexel = 0.5f.xx / texSize;
    float2 clampedUV = clamp(inUV, halfTexel, 1.0f.xx - halfTexel);
    float2 texel = clampedUV * texSize;
    float2 dx = ddx(clampedUV);
    float2 dy = ddy(clampedUV);
    float2 fw = max(fwidth(texel), 9.9999997473787516355514526367188e-05f.xx);
    float _988;
    if (inDepthInterval.z < 0.0f)
    {
        _988 = -inDepthInterval.z;
    }
    else
    {
        float _998;
        if (inDepthInterval.z > 1.0f)
        {
            _998 = inDepthInterval.z - 1.0f;
        }
        else
        {
            _998 = inDepthInterval.z;
        }
        _988 = _998;
    }
    float cutoff = _988;
    if (inDepthInterval.w < 0.5f)
    {
        int2 nearest = clamp(int2(clamp(inUV, 0.0f.xx, 1.0f.xx) * texSize), int2(0, 0), artDims - int2(1, 1));
        int2 param = artDims;
        int2 param_1 = nearest;
        float4 raw = fetchArt(param, param_1);
        int2 depthCoord = clamp(int2(clamp(inUV, 0.0f.xx, 1.0f.xx) * float2(depthDims)), int2(0, 0), depthDims - int2(1, 1));
        int2 param_2 = depthDims;
        int2 param_3 = depthCoord;
        float d = fetchDepth(param_2, param_3);
        if (d >= 1.0f)
        {
            discard;
        }
        if (inDepthInterval.w < (-0.5f))
        {
            float _1065;
            if (inDepthInterval.z < 0.0f)
            {
                _1065 = min(0.5f, cutoff);
            }
            else
            {
                _1065 = 0.0039215688593685626983642578125f;
            }
            float rawLow = _1065;
            float _1077;
            if (inDepthInterval.z > 1.0f)
            {
                _1077 = min(0.5f, cutoff);
            }
            else
            {
                _1077 = cutoff;
            }
            float rawHigh = _1077;
            bool _1088 = raw.w >= rawHigh;
            bool _1096;
            if (!_1088)
            {
                _1096 = raw.w < rawLow;
            }
            else
            {
                _1096 = _1088;
            }
            if (_1096)
            {
                discard;
            }
            float stepBias = max(1.9999999949504854157567024230957e-06f, (0.25f * abs(inDepthInterval.y - inDepthInterval.x)) / 254.0f);
            color = raw * inTint;
            gl_FragDepth = max(0.0f, lerp(inDepthInterval.x, inDepthInterval.y, (d * 255.0f) / 254.0f) - stepBias);
            return;
        }
        if (raw.w < cutoff)
        {
            discard;
        }
        float _1141 = raw.w;
        float4 _1143 = raw;
        float3 _1146 = _1143.xyz / max(_1141, 9.9999997473787516355514526367188e-05f).xxx;
        raw.x = _1146.x;
        raw.y = _1146.y;
        raw.z = _1146.z;
        raw.w = 1.0f;
        color = raw * inTint;
        gl_FragDepth = lerp(inDepthInterval.x, inDepthInterval.y, (d * 255.0f) / 254.0f);
        return;
    }
    float2 p = texel - 0.5f.xx;
    int2 i0 = int2(floor(p));
    float2 f = p - float2(i0);
    bool minified = max(fw.x, fw.y) > 1.0499999523162841796875f;
    bool isEdgePass = inDepthInterval.w > 1.5f;
    bool _1199;
    if (isEdgePass)
    {
        _1199 = inDepthInterval.z < 0.0f;
    }
    else
    {
        _1199 = isEdgePass;
    }
    bool depthFringe = _1199;
    if (depthFringe && minified)
    {
        discard;
    }
    float4 c00 = 0.0f.xxxx;
    float4 c10 = 0.0f.xxxx;
    float4 c01 = 0.0f.xxxx;
    float4 c11 = 0.0f.xxxx;
    float w00 = (1.0f - f.x) * (1.0f - f.y);
    float w10 = f.x * (1.0f - f.y);
    float w01 = (1.0f - f.x) * f.y;
    float w11 = f.x * f.y;
    float4 sampled;
    float maxTapA;
    if (minified)
    {
        float2 param_4 = clampedUV;
        float2 param_5 = dx;
        float2 param_6 = dy;
        sampled = sampleArt(param_4, param_5, param_6);
        if (sampled.w < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        maxTapA = sampled.w;
        int2 param_7 = artDims;
        int2 param_8 = i0;
        c00 = fetchArt(param_7, param_8);
        int2 param_9 = artDims;
        int2 param_10 = i0 + int2(1, 0);
        c10 = fetchArt(param_9, param_10);
        int2 param_11 = artDims;
        int2 param_12 = i0 + int2(0, 1);
        c01 = fetchArt(param_11, param_12);
        int2 param_13 = artDims;
        int2 param_14 = i0 + int2(1, 1);
        c11 = fetchArt(param_13, param_14);
    }
    else
    {
        int2 param_15 = artDims;
        int2 param_16 = i0;
        c00 = fetchArt(param_15, param_16);
        int2 param_17 = artDims;
        int2 param_18 = i0 + int2(1, 0);
        c10 = fetchArt(param_17, param_18);
        int2 param_19 = artDims;
        int2 param_20 = i0 + int2(0, 1);
        c01 = fetchArt(param_19, param_20);
        int2 param_21 = artDims;
        int2 param_22 = i0 + int2(1, 1);
        c11 = fetchArt(param_21, param_22);
        maxTapA = max(max(c00.w, c10.w), max(c01.w, c11.w));
        if (maxTapA < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        float4 param_23 = c00;
        float4 param_24 = c10;
        float4 param_25 = c01;
        float4 param_26 = c11;
        bool opaque = opaqueFootprint(param_23, param_24, param_25, param_26);
        bool _1338 = isEdgePass && (maxTapA >= cutoff);
        bool _1344;
        if (_1338)
        {
            _1344 = depthFringe || opaque;
        }
        else
        {
            _1344 = _1338;
        }
        if (_1344)
        {
            discard;
        }
        float param_27 = c00.w;
        float param_28 = c10.w;
        float param_29 = c01.w;
        float param_30 = c11.w;
        float semiX = lerp(max(semiTap(param_27), semiTap(param_28)), max(semiTap(param_29), semiTap(param_30)), f.y);
        float param_31 = c00.w;
        float param_32 = c01.w;
        float param_33 = c10.w;
        float param_34 = c11.w;
        float semiY = lerp(max(semiTap(param_31), semiTap(param_32)), max(semiTap(param_33), semiTap(param_34)), f.x);
        float2 baseFw = min(fw, 1.0f.xx);
        float2 effFw = float2(lerp(baseFw.x, max(baseFw.x, 0.85000002384185791015625f), semiX), lerp(baseFw.y, max(baseFw.y, 0.85000002384185791015625f), semiY));
        float2 ws = clamp(((f - 0.5f.xx) / effFw) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
        ws = (ws * ws) * (3.0f.xx - (ws * 2.0f));
        w00 = (1.0f - ws.x) * (1.0f - ws.y);
        w10 = ws.x * (1.0f - ws.y);
        w01 = (1.0f - ws.x) * ws.y;
        w11 = ws.x * ws.y;
        float aaWidth = clamp(0.5f * max(effFw.x, effFw.y), 0.0599999986588954925537109375f, 0.5f);
        if ((f.x + f.y) < (0.5f + aaWidth))
        {
            float4 param_35 = c00;
            float4 param_36 = c10;
            float4 param_37 = c01;
            float4 param_38 = c11;
            int2 param_39 = artDims;
            int2 param_40 = i0;
            int2 param_41 = int2(-1, 1);
            int2 param_42 = int2(1, -1);
            if (shouldBevelCorner(param_35, param_36, param_37, param_38, param_39, param_40, param_41, param_42))
            {
                float bevel = 1.0f - smoothstep(0.5f - aaWidth, 0.5f + aaWidth, f.x + f.y);
                float cut = max(0.0f, w00 - bevel);
                w00 -= cut;
                w10 += (0.5f * cut);
                w01 += (0.5f * cut);
            }
        }
        else
        {
            if (((1.0f - f.x) + (1.0f - f.y)) < (0.5f + aaWidth))
            {
                float4 param_43 = c11;
                float4 param_44 = c10;
                float4 param_45 = c01;
                float4 param_46 = c00;
                int2 param_47 = artDims;
                int2 param_48 = i0;
                int2 param_49 = int2(2, 0);
                int2 param_50 = int2(0, 2);
                if (shouldBevelCorner(param_43, param_44, param_45, param_46, param_47, param_48, param_49, param_50))
                {
                    float bevel_1 = 1.0f - smoothstep(0.5f - aaWidth, 0.5f + aaWidth, (1.0f - f.x) + (1.0f - f.y));
                    float cut_1 = max(0.0f, w11 - bevel_1);
                    w11 -= cut_1;
                    w10 += (0.5f * cut_1);
                    w01 += (0.5f * cut_1);
                }
            }
            else
            {
                if (((1.0f - f.x) + f.y) < (0.5f + aaWidth))
                {
                    float4 param_51 = c10;
                    float4 param_52 = c00;
                    float4 param_53 = c11;
                    float4 param_54 = c01;
                    int2 param_55 = artDims;
                    int2 param_56 = i0;
                    int2 param_57 = int2(2, 1);
                    int2 param_58 = int2(0, -1);
                    if (shouldBevelCorner(param_51, param_52, param_53, param_54, param_55, param_56, param_57, param_58))
                    {
                        float bevel_2 = 1.0f - smoothstep(0.5f - aaWidth, 0.5f + aaWidth, (1.0f - f.x) + f.y);
                        float cut_2 = max(0.0f, w10 - bevel_2);
                        w10 -= cut_2;
                        w00 += (0.5f * cut_2);
                        w11 += (0.5f * cut_2);
                    }
                }
                else
                {
                    if ((f.x + (1.0f - f.y)) < (0.5f + aaWidth))
                    {
                        float4 param_59 = c01;
                        float4 param_60 = c00;
                        float4 param_61 = c11;
                        float4 param_62 = c10;
                        int2 param_63 = artDims;
                        int2 param_64 = i0;
                        int2 param_65 = int2(-1, 0);
                        int2 param_66 = int2(1, 2);
                        if (shouldBevelCorner(param_59, param_60, param_61, param_62, param_63, param_64, param_65, param_66))
                        {
                            float bevel_3 = 1.0f - smoothstep(0.5f - aaWidth, 0.5f + aaWidth, f.x + (1.0f - f.y));
                            float cut_3 = max(0.0f, w01 - bevel_3);
                            w01 -= cut_3;
                            w00 += (0.5f * cut_3);
                            w11 += (0.5f * cut_3);
                        }
                    }
                }
            }
        }
        bool _1712;
        if (opaque)
        {
            _1712 = max(fw.x, fw.y) < 1.0f;
        }
        else
        {
            _1712 = opaque;
        }
        float4 _1713;
        if (_1712)
        {
            float2 param_67 = f;
            float4 param_68 = c00;
            float4 param_69 = c10;
            float4 param_70 = c01;
            float4 param_71 = c11;
            _1713 = nearestSpriteColor(param_67, param_68, param_69, param_70, param_71);
        }
        else
        {
            _1713 = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        }
        sampled = _1713;
        if (smoothEdgesRequested() && (!opaque))
        {
            float4 param_72 = sampled;
            float4 param_73 = c00;
            float4 param_74 = c10;
            float4 param_75 = c01;
            float4 param_76 = c11;
            float2 param_77 = texel;
            float2 param_78 = fw;
            int2 param_79 = artDims;
            sampled = reshapeEdge(param_72, param_73, param_74, param_75, param_76, param_77, param_78, param_79);
        }
    }
    float _1773;
    if (minified || (maxTapA >= cutoff))
    {
        _1773 = min(cutoff, 0.4900000095367431640625f);
    }
    else
    {
        _1773 = cutoff;
    }
    float coreCutoff = _1773;
    if (isEdgePass)
    {
        float _1787;
        if (depthFringe)
        {
            _1787 = min(0.5f, coreCutoff);
        }
        else
        {
            _1787 = 0.0039215688593685626983642578125f;
        }
        float bandLow = _1787;
        float _1798;
        if (inDepthInterval.z > 1.0f)
        {
            _1798 = min(0.5f, coreCutoff);
        }
        else
        {
            _1798 = coreCutoff;
        }
        float bandHigh = _1798;
        bool _1809 = sampled.w >= bandHigh;
        bool _1817;
        if (!_1809)
        {
            _1817 = sampled.w < bandLow;
        }
        else
        {
            _1817 = _1809;
        }
        if (_1817)
        {
            discard;
        }
    }
    else
    {
        if (sampled.w < coreCutoff)
        {
            discard;
        }
        sampled = float4(sampled.xyz / max(sampled.w, 9.9999997473787516355514526367188e-05f).xxx, 1.0f);
    }
    int2 param_80 = depthDims;
    int2 param_81 = i0;
    float d00 = fetchDepth(param_80, param_81);
    int2 param_82 = depthDims;
    int2 param_83 = i0 + int2(1, 0);
    float d10 = fetchDepth(param_82, param_83);
    int2 param_84 = depthDims;
    int2 param_85 = i0 + int2(0, 1);
    float d01 = fetchDepth(param_84, param_85);
    int2 param_86 = depthDims;
    int2 param_87 = i0 + int2(1, 1);
    float d11 = fetchDepth(param_86, param_87);
    float minValidD = 2.0f;
    float maxValidD = -1.0f;
    float minCoreD = 2.0f;
    bool _1872 = d00 < 1.0f;
    bool _1878;
    if (_1872)
    {
        _1878 = c00.w > 0.0f;
    }
    else
    {
        _1878 = _1872;
    }
    if (_1878)
    {
        minValidD = min(minValidD, d00);
        maxValidD = max(maxValidD, d00);
        if (c00.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d00);
        }
    }
    bool _1896 = d10 < 1.0f;
    bool _1902;
    if (_1896)
    {
        _1902 = c10.w > 0.0f;
    }
    else
    {
        _1902 = _1896;
    }
    if (_1902)
    {
        minValidD = min(minValidD, d10);
        maxValidD = max(maxValidD, d10);
        if (c10.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d10);
        }
    }
    bool _1920 = d01 < 1.0f;
    bool _1926;
    if (_1920)
    {
        _1926 = c01.w > 0.0f;
    }
    else
    {
        _1926 = _1920;
    }
    if (_1926)
    {
        minValidD = min(minValidD, d01);
        maxValidD = max(maxValidD, d01);
        if (c01.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d01);
        }
    }
    bool _1944 = d11 < 1.0f;
    bool _1950;
    if (_1944)
    {
        _1950 = c11.w > 0.0f;
    }
    else
    {
        _1950 = _1944;
    }
    if (_1950)
    {
        minValidD = min(minValidD, d11);
        maxValidD = max(maxValidD, d11);
        if (c11.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d11);
        }
    }
    if ((minValidD >= 1.0f) && minified)
    {
        int r = max(1, int(round(0.5f * max(fw.x, fw.y))));
        int2 center = clamp(int2(texel), int2(0, 0), depthDims - int2(1, 1));
        int2 param_88 = depthDims;
        int2 param_89 = center + int2(-r, -r);
        float n0 = fetchDepth(param_88, param_89);
        int2 param_90 = depthDims;
        int2 param_91 = center + int2(r, -r);
        float n1 = fetchDepth(param_90, param_91);
        int2 param_92 = depthDims;
        int2 param_93 = center + int2(-r, r);
        float n2 = fetchDepth(param_92, param_93);
        int2 param_94 = depthDims;
        int2 param_95 = center + r.xx;
        float n3 = fetchDepth(param_94, param_95);
        if (n0 < 1.0f)
        {
            minValidD = min(minValidD, n0);
        }
        if (n1 < 1.0f)
        {
            minValidD = min(minValidD, n1);
        }
        if (n2 < 1.0f)
        {
            minValidD = min(minValidD, n2);
        }
        if (n3 < 1.0f)
        {
            minValidD = min(minValidD, n3);
        }
        maxValidD = minValidD;
    }
    if (minValidD >= 1.0f)
    {
        discard;
    }
    float resolvedDepth;
    if (isEdgePass)
    {
        resolvedDepth = (minCoreD < 1.0f) ? minCoreD : minValidD;
    }
    else
    {
        if ((maxValidD - minValidD) <= 0.01568627543747425079345703125f)
        {
            bool _2086 = d00 < 1.0f;
            bool _2092;
            if (_2086)
            {
                _2092 = c00.w > 0.0f;
            }
            else
            {
                _2092 = _2086;
            }
            float _2093;
            if (_2092)
            {
                _2093 = w00 * c00.w;
            }
            else
            {
                _2093 = 0.0f;
            }
            float dw00 = _2093;
            bool _2104 = d10 < 1.0f;
            bool _2110;
            if (_2104)
            {
                _2110 = c10.w > 0.0f;
            }
            else
            {
                _2110 = _2104;
            }
            float _2111;
            if (_2110)
            {
                _2111 = w10 * c10.w;
            }
            else
            {
                _2111 = 0.0f;
            }
            float dw10 = _2111;
            bool _2122 = d01 < 1.0f;
            bool _2128;
            if (_2122)
            {
                _2128 = c01.w > 0.0f;
            }
            else
            {
                _2128 = _2122;
            }
            float _2129;
            if (_2128)
            {
                _2129 = w01 * c01.w;
            }
            else
            {
                _2129 = 0.0f;
            }
            float dw01 = _2129;
            bool _2140 = d11 < 1.0f;
            bool _2146;
            if (_2140)
            {
                _2146 = c11.w > 0.0f;
            }
            else
            {
                _2146 = _2140;
            }
            float _2147;
            if (_2146)
            {
                _2147 = w11 * c11.w;
            }
            else
            {
                _2147 = 0.0f;
            }
            float dw11 = _2147;
            float dwSum = ((dw00 + dw10) + dw01) + dw11;
            float _2167;
            if (dwSum > 9.9999997473787516355514526367188e-06f)
            {
                _2167 = ((((d00 * dw00) + (d10 * dw10)) + (d01 * dw01)) + (d11 * dw11)) / dwSum;
            }
            else
            {
                _2167 = minValidD;
            }
            resolvedDepth = _2167;
        }
        else
        {
            float frontCut = minValidD + 0.01568627543747425079345703125f;
            float fW = 0.0f;
            float fD = 0.0f;
            float bW = 0.0f;
            float bD = 0.0f;
            bool _2199 = d00 < 1.0f;
            bool _2205;
            if (_2199)
            {
                _2205 = c00.w > 0.0f;
            }
            else
            {
                _2205 = _2199;
            }
            if (_2205)
            {
                float tw = w00 * c00.w;
                if (d00 <= frontCut)
                {
                    fW += tw;
                    fD += (d00 * tw);
                }
                else
                {
                    bW += tw;
                    bD += (d00 * tw);
                }
            }
            bool _2236 = d10 < 1.0f;
            bool _2242;
            if (_2236)
            {
                _2242 = c10.w > 0.0f;
            }
            else
            {
                _2242 = _2236;
            }
            if (_2242)
            {
                float tw_1 = w10 * c10.w;
                if (d10 <= frontCut)
                {
                    fW += tw_1;
                    fD += (d10 * tw_1);
                }
                else
                {
                    bW += tw_1;
                    bD += (d10 * tw_1);
                }
            }
            bool _2273 = d01 < 1.0f;
            bool _2279;
            if (_2273)
            {
                _2279 = c01.w > 0.0f;
            }
            else
            {
                _2279 = _2273;
            }
            if (_2279)
            {
                float tw_2 = w01 * c01.w;
                if (d01 <= frontCut)
                {
                    fW += tw_2;
                    fD += (d01 * tw_2);
                }
                else
                {
                    bW += tw_2;
                    bD += (d01 * tw_2);
                }
            }
            bool _2310 = d11 < 1.0f;
            bool _2316;
            if (_2310)
            {
                _2316 = c11.w > 0.0f;
            }
            else
            {
                _2316 = _2310;
            }
            if (_2316)
            {
                float tw_3 = w11 * c11.w;
                if (d11 <= frontCut)
                {
                    fW += tw_3;
                    fD += (d11 * tw_3);
                }
                else
                {
                    bW += tw_3;
                    bD += (d11 * tw_3);
                }
            }
            float _2352;
            if ((fW >= bW) && (fW > 9.9999997473787516355514526367188e-06f))
            {
                _2352 = fD / fW;
            }
            else
            {
                float _2361;
                if (bW > 9.9999997473787516355514526367188e-06f)
                {
                    _2361 = bD / bW;
                }
                else
                {
                    _2361 = (minCoreD < 1.0f) ? minCoreD : minValidD;
                }
                _2352 = _2361;
            }
            resolvedDepth = _2352;
        }
    }
    float fragZ = lerp(inDepthInterval.x, inDepthInterval.y, (resolvedDepth * 255.0f) / 254.0f);
    if (isEdgePass)
    {
        float stepBias_1 = max(1.9999999949504854157567024230957e-06f, (0.25f * abs(inDepthInterval.y - inDepthInterval.x)) / 254.0f);
        fragZ = max(0.0f, fragZ - stepBias_1);
    }
    color = sampled * inTint;
    gl_FragDepth = fragZ;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    inSlot = stage_input.inSlot;
    inDepthInterval = stage_input.inDepthInterval;
    inDimensions = stage_input.inDimensions;
    inUV = stage_input.inUV;
    inTint = stage_input.inTint;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    stage_output.color = color;
    return stage_output;
}
