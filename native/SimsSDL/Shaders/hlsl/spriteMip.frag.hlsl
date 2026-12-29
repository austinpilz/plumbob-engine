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

static float4 gl_FragCoord;
static float gl_FragDepth;
static uint inSlot;
static float4 inDepthInterval;
static float4 inDimensions;
static float4 inRect;
static float4 color;
static float4 inTint;

struct SPIRV_Cross_Input
{
    float4 inRect : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    nointerpolation float4 inDepthInterval : TEXCOORD2;
    nointerpolation uint inSlot : TEXCOORD3;
    nointerpolation float4 inDimensions : TEXCOORD4;
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
    float gl_FragDepth : SV_Depth;
};

float2 spriteScreenUV(float2 origin, float2 reciprocalSize, bool flip)
{
    float2 uv = (gl_FragCoord.xy - origin) * reciprocalSize;
    if (flip)
    {
        uv.x = 1.0f - uv.x;
    }
    return uv;
}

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
    bool _356 = dAB >= 0.2199999988079071044921875f;
    bool _365;
    if (!_356)
    {
        _365 = (dAB * 2.0f) >= minDK;
    }
    else
    {
        _365 = _356;
    }
    if (_365 || (minDK <= 0.07999999821186065673828125f))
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
    bool _400 = M.w > (K.w + 0.25f);
    bool _409;
    if (_400)
    {
        _409 = O.w < (M.w - 0.25f);
    }
    else
    {
        _409 = _400;
    }
    if (_409)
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
        bool _447 = dKS < 0.23999999463558197021484375f;
        bool _455;
        if (_447)
        {
            _455 = (dKS * 1.7999999523162841796875f) < minDK;
        }
        else
        {
            _455 = _447;
        }
        return _455;
    }
    return false;
}

float4 magnifiedSpriteColor(float2 f, float2 fw, float4 c00, float4 c10, float4 c01, float4 c11)
{
    float2 w = smoothstep(0.5f.xx - (fw * 0.5f), 0.5f.xx + (fw * 0.5f), f);
    return lerp(lerp(c00, c10, w.x.xxxx), lerp(c01, c11, w.x.xxxx), w.y.xxxx);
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
    float4 _914;
    if (shaped.w > 0.0199999995529651641845703125f)
    {
        _914 = shaped;
    }
    else
    {
        bool4 _925 = (bilinear.w > 0.0199999995529651641845703125f).xxxx;
        _914 = float4(_925.x ? bilinear.x : spread.x, _925.y ? bilinear.y : spread.y, _925.z ? bilinear.z : spread.z, _925.w ? bilinear.w : spread.w);
    }
    float4 source = _914;
    float4 _932;
    if (source.w > 9.9999997473787516355514526367188e-05f)
    {
        _932 = float4((source.xyz / source.w.xxx) * coverage, coverage);
    }
    else
    {
        _932 = 0.0f.xxxx;
    }
    float4 rebuilt = _932;
    return lerp(shaped, rebuilt, magnify.xxxx);
}

void frag_main()
{
    int2 artDims = int2(abs(inDimensions.xy));
    int2 depthDims = int2(inDimensions.zw);
    float2 param = inRect.xy;
    float2 param_1 = inRect.zw;
    bool param_2 = inDimensions.x < 0.0f;
    float2 inUV = spriteScreenUV(param, param_1, param_2);
    float2 texSize = float2(artDims);
    float2 halfTexel = 0.5f.xx / texSize;
    float2 clampedUV = clamp(inUV, halfTexel, 1.0f.xx - halfTexel);
    float2 texel = clampedUV * texSize;
    float2 dx = ddx(inUV);
    float2 dy = ddy(inUV);
    float2 fw = max((abs(dx) + abs(dy)) * texSize, 9.9999997473787516355514526367188e-05f.xx);
    float _1036;
    if (inDepthInterval.z < 0.0f)
    {
        _1036 = -inDepthInterval.z;
    }
    else
    {
        float _1046;
        if (inDepthInterval.z > 1.0f)
        {
            _1046 = inDepthInterval.z - 1.0f;
        }
        else
        {
            _1046 = inDepthInterval.z;
        }
        _1036 = _1046;
    }
    float cutoff = _1036;
    if (inDepthInterval.w < 0.5f)
    {
        int2 nearest = clamp(int2(clamp(inUV, 0.0f.xx, 1.0f.xx) * texSize), int2(0, 0), artDims - int2(1, 1));
        int2 param_3 = artDims;
        int2 param_4 = nearest;
        float4 raw = fetchArt(param_3, param_4);
        int2 depthCoord = clamp(int2(clamp(inUV, 0.0f.xx, 1.0f.xx) * float2(depthDims)), int2(0, 0), depthDims - int2(1, 1));
        int2 param_5 = depthDims;
        int2 param_6 = depthCoord;
        float d = fetchDepth(param_5, param_6);
        if (d >= 1.0f)
        {
            discard;
        }
        if (inDepthInterval.w < (-0.5f))
        {
            float _1113;
            if (inDepthInterval.z < 0.0f)
            {
                _1113 = min(0.5f, cutoff);
            }
            else
            {
                _1113 = 0.0039215688593685626983642578125f;
            }
            float rawLow = _1113;
            float _1125;
            if (inDepthInterval.z > 1.0f)
            {
                _1125 = min(0.5f, cutoff);
            }
            else
            {
                _1125 = cutoff;
            }
            float rawHigh = _1125;
            bool _1136 = raw.w >= rawHigh;
            bool _1144;
            if (!_1136)
            {
                _1144 = raw.w < rawLow;
            }
            else
            {
                _1144 = _1136;
            }
            if (_1144)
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
        float _1189 = raw.w;
        float4 _1191 = raw;
        float3 _1194 = _1191.xyz / max(_1189, 9.9999997473787516355514526367188e-05f).xxx;
        raw.x = _1194.x;
        raw.y = _1194.y;
        raw.z = _1194.z;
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
    bool _1246;
    if (isEdgePass)
    {
        _1246 = inDepthInterval.z < 0.0f;
    }
    else
    {
        _1246 = isEdgePass;
    }
    bool depthFringe = _1246;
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
        float2 param_7 = clampedUV;
        float2 param_8 = dx;
        float2 param_9 = dy;
        sampled = sampleArt(param_7, param_8, param_9);
        if (sampled.w < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        maxTapA = sampled.w;
        int2 param_10 = artDims;
        int2 param_11 = i0;
        c00 = fetchArt(param_10, param_11);
        int2 param_12 = artDims;
        int2 param_13 = i0 + int2(1, 0);
        c10 = fetchArt(param_12, param_13);
        int2 param_14 = artDims;
        int2 param_15 = i0 + int2(0, 1);
        c01 = fetchArt(param_14, param_15);
        int2 param_16 = artDims;
        int2 param_17 = i0 + int2(1, 1);
        c11 = fetchArt(param_16, param_17);
    }
    else
    {
        int2 param_18 = artDims;
        int2 param_19 = i0;
        c00 = fetchArt(param_18, param_19);
        int2 param_20 = artDims;
        int2 param_21 = i0 + int2(1, 0);
        c10 = fetchArt(param_20, param_21);
        int2 param_22 = artDims;
        int2 param_23 = i0 + int2(0, 1);
        c01 = fetchArt(param_22, param_23);
        int2 param_24 = artDims;
        int2 param_25 = i0 + int2(1, 1);
        c11 = fetchArt(param_24, param_25);
        maxTapA = max(max(c00.w, c10.w), max(c01.w, c11.w));
        if (maxTapA < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        float4 param_26 = c00;
        float4 param_27 = c10;
        float4 param_28 = c01;
        float4 param_29 = c11;
        bool opaque = opaqueFootprint(param_26, param_27, param_28, param_29);
        bool _1385 = isEdgePass && (maxTapA >= cutoff);
        bool _1391;
        if (_1385)
        {
            _1391 = depthFringe || opaque;
        }
        else
        {
            _1391 = _1385;
        }
        if (_1391)
        {
            discard;
        }
        float param_30 = c00.w;
        float param_31 = c10.w;
        float param_32 = c01.w;
        float param_33 = c11.w;
        float semiX = lerp(max(semiTap(param_30), semiTap(param_31)), max(semiTap(param_32), semiTap(param_33)), f.y);
        float param_34 = c00.w;
        float param_35 = c01.w;
        float param_36 = c10.w;
        float param_37 = c11.w;
        float semiY = lerp(max(semiTap(param_34), semiTap(param_35)), max(semiTap(param_36), semiTap(param_37)), f.x);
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
            float4 param_38 = c00;
            float4 param_39 = c10;
            float4 param_40 = c01;
            float4 param_41 = c11;
            int2 param_42 = artDims;
            int2 param_43 = i0;
            int2 param_44 = int2(-1, 1);
            int2 param_45 = int2(1, -1);
            if (shouldBevelCorner(param_38, param_39, param_40, param_41, param_42, param_43, param_44, param_45))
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
                float4 param_46 = c11;
                float4 param_47 = c10;
                float4 param_48 = c01;
                float4 param_49 = c00;
                int2 param_50 = artDims;
                int2 param_51 = i0;
                int2 param_52 = int2(2, 0);
                int2 param_53 = int2(0, 2);
                if (shouldBevelCorner(param_46, param_47, param_48, param_49, param_50, param_51, param_52, param_53))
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
                    float4 param_54 = c10;
                    float4 param_55 = c00;
                    float4 param_56 = c11;
                    float4 param_57 = c01;
                    int2 param_58 = artDims;
                    int2 param_59 = i0;
                    int2 param_60 = int2(2, 1);
                    int2 param_61 = int2(0, -1);
                    if (shouldBevelCorner(param_54, param_55, param_56, param_57, param_58, param_59, param_60, param_61))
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
                        float4 param_62 = c01;
                        float4 param_63 = c00;
                        float4 param_64 = c11;
                        float4 param_65 = c10;
                        int2 param_66 = artDims;
                        int2 param_67 = i0;
                        int2 param_68 = int2(-1, 0);
                        int2 param_69 = int2(1, 2);
                        if (shouldBevelCorner(param_62, param_63, param_64, param_65, param_66, param_67, param_68, param_69))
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
        bool _1759;
        if (opaque)
        {
            _1759 = max(fw.x, fw.y) < 1.0f;
        }
        else
        {
            _1759 = opaque;
        }
        float4 _1760;
        if (_1759)
        {
            float2 param_70 = f;
            float2 param_71 = fw;
            float4 param_72 = c00;
            float4 param_73 = c10;
            float4 param_74 = c01;
            float4 param_75 = c11;
            _1760 = magnifiedSpriteColor(param_70, param_71, param_72, param_73, param_74, param_75);
        }
        else
        {
            _1760 = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        }
        sampled = _1760;
        if (smoothEdgesRequested() && (!opaque))
        {
            float4 param_76 = sampled;
            float4 param_77 = c00;
            float4 param_78 = c10;
            float4 param_79 = c01;
            float4 param_80 = c11;
            float2 param_81 = texel;
            float2 param_82 = fw;
            int2 param_83 = artDims;
            sampled = reshapeEdge(param_76, param_77, param_78, param_79, param_80, param_81, param_82, param_83);
        }
    }
    float _1822;
    if (minified || (maxTapA >= cutoff))
    {
        _1822 = min(cutoff, 0.4900000095367431640625f);
    }
    else
    {
        _1822 = cutoff;
    }
    float coreCutoff = _1822;
    bool _1838;
    if (minified)
    {
        _1838 = sampled.w < coreCutoff;
    }
    else
    {
        _1838 = minified;
    }
    if (_1838)
    {
        float4 centre = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        if (centre.w >= coreCutoff)
        {
            sampled = centre;
        }
    }
    if (isEdgePass)
    {
        float _1869;
        if (depthFringe)
        {
            _1869 = min(0.5f, coreCutoff);
        }
        else
        {
            _1869 = 0.0039215688593685626983642578125f;
        }
        float bandLow = _1869;
        float _1880;
        if (inDepthInterval.z > 1.0f)
        {
            _1880 = min(0.5f, coreCutoff);
        }
        else
        {
            _1880 = coreCutoff;
        }
        float bandHigh = _1880;
        bool _1891 = sampled.w >= bandHigh;
        bool _1899;
        if (!_1891)
        {
            _1899 = sampled.w < bandLow;
        }
        else
        {
            _1899 = _1891;
        }
        if (_1899)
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
    int2 param_84 = depthDims;
    int2 param_85 = i0;
    float d00 = fetchDepth(param_84, param_85);
    int2 param_86 = depthDims;
    int2 param_87 = i0 + int2(1, 0);
    float d10 = fetchDepth(param_86, param_87);
    int2 param_88 = depthDims;
    int2 param_89 = i0 + int2(0, 1);
    float d01 = fetchDepth(param_88, param_89);
    int2 param_90 = depthDims;
    int2 param_91 = i0 + int2(1, 1);
    float d11 = fetchDepth(param_90, param_91);
    float minValidD = 2.0f;
    float maxValidD = -1.0f;
    float minCoreD = 2.0f;
    bool _1954 = d00 < 1.0f;
    bool _1960;
    if (_1954)
    {
        _1960 = c00.w > 0.0f;
    }
    else
    {
        _1960 = _1954;
    }
    if (_1960)
    {
        minValidD = min(minValidD, d00);
        maxValidD = max(maxValidD, d00);
        if (c00.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d00);
        }
    }
    bool _1978 = d10 < 1.0f;
    bool _1984;
    if (_1978)
    {
        _1984 = c10.w > 0.0f;
    }
    else
    {
        _1984 = _1978;
    }
    if (_1984)
    {
        minValidD = min(minValidD, d10);
        maxValidD = max(maxValidD, d10);
        if (c10.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d10);
        }
    }
    bool _2002 = d01 < 1.0f;
    bool _2008;
    if (_2002)
    {
        _2008 = c01.w > 0.0f;
    }
    else
    {
        _2008 = _2002;
    }
    if (_2008)
    {
        minValidD = min(minValidD, d01);
        maxValidD = max(maxValidD, d01);
        if (c01.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d01);
        }
    }
    bool _2026 = d11 < 1.0f;
    bool _2032;
    if (_2026)
    {
        _2032 = c11.w > 0.0f;
    }
    else
    {
        _2032 = _2026;
    }
    if (_2032)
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
        int2 param_92 = depthDims;
        int2 param_93 = center + int2(-r, -r);
        float n0 = fetchDepth(param_92, param_93);
        int2 param_94 = depthDims;
        int2 param_95 = center + int2(r, -r);
        float n1 = fetchDepth(param_94, param_95);
        int2 param_96 = depthDims;
        int2 param_97 = center + int2(-r, r);
        float n2 = fetchDepth(param_96, param_97);
        int2 param_98 = depthDims;
        int2 param_99 = center + r.xx;
        float n3 = fetchDepth(param_98, param_99);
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
            bool _2168 = d00 < 1.0f;
            bool _2174;
            if (_2168)
            {
                _2174 = c00.w > 0.0f;
            }
            else
            {
                _2174 = _2168;
            }
            float _2175;
            if (_2174)
            {
                _2175 = w00 * c00.w;
            }
            else
            {
                _2175 = 0.0f;
            }
            float dw00 = _2175;
            bool _2186 = d10 < 1.0f;
            bool _2192;
            if (_2186)
            {
                _2192 = c10.w > 0.0f;
            }
            else
            {
                _2192 = _2186;
            }
            float _2193;
            if (_2192)
            {
                _2193 = w10 * c10.w;
            }
            else
            {
                _2193 = 0.0f;
            }
            float dw10 = _2193;
            bool _2204 = d01 < 1.0f;
            bool _2210;
            if (_2204)
            {
                _2210 = c01.w > 0.0f;
            }
            else
            {
                _2210 = _2204;
            }
            float _2211;
            if (_2210)
            {
                _2211 = w01 * c01.w;
            }
            else
            {
                _2211 = 0.0f;
            }
            float dw01 = _2211;
            bool _2222 = d11 < 1.0f;
            bool _2228;
            if (_2222)
            {
                _2228 = c11.w > 0.0f;
            }
            else
            {
                _2228 = _2222;
            }
            float _2229;
            if (_2228)
            {
                _2229 = w11 * c11.w;
            }
            else
            {
                _2229 = 0.0f;
            }
            float dw11 = _2229;
            float dwSum = ((dw00 + dw10) + dw01) + dw11;
            float _2249;
            if (dwSum > 9.9999997473787516355514526367188e-06f)
            {
                _2249 = ((((d00 * dw00) + (d10 * dw10)) + (d01 * dw01)) + (d11 * dw11)) / dwSum;
            }
            else
            {
                _2249 = minValidD;
            }
            resolvedDepth = _2249;
        }
        else
        {
            float frontCut = minValidD + 0.01568627543747425079345703125f;
            float fW = 0.0f;
            float fD = 0.0f;
            float bW = 0.0f;
            float bD = 0.0f;
            bool _2281 = d00 < 1.0f;
            bool _2287;
            if (_2281)
            {
                _2287 = c00.w > 0.0f;
            }
            else
            {
                _2287 = _2281;
            }
            if (_2287)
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
            bool _2318 = d10 < 1.0f;
            bool _2324;
            if (_2318)
            {
                _2324 = c10.w > 0.0f;
            }
            else
            {
                _2324 = _2318;
            }
            if (_2324)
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
            bool _2355 = d01 < 1.0f;
            bool _2361;
            if (_2355)
            {
                _2361 = c01.w > 0.0f;
            }
            else
            {
                _2361 = _2355;
            }
            if (_2361)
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
            bool _2392 = d11 < 1.0f;
            bool _2398;
            if (_2392)
            {
                _2398 = c11.w > 0.0f;
            }
            else
            {
                _2398 = _2392;
            }
            if (_2398)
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
            float _2434;
            if ((fW >= bW) && (fW > 9.9999997473787516355514526367188e-06f))
            {
                _2434 = fD / fW;
            }
            else
            {
                float _2443;
                if (bW > 9.9999997473787516355514526367188e-06f)
                {
                    _2443 = bD / bW;
                }
                else
                {
                    _2443 = (minCoreD < 1.0f) ? minCoreD : minValidD;
                }
                _2434 = _2443;
            }
            resolvedDepth = _2434;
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
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inSlot = stage_input.inSlot;
    inDepthInterval = stage_input.inDepthInterval;
    inDimensions = stage_input.inDimensions;
    inRect = stage_input.inRect;
    inTint = stage_input.inTint;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    stage_output.color = color;
    return stage_output;
}
