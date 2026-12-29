Texture2D<float4> surfaceMask : register(t3, space2);
SamplerState _surfaceMask_sampler : register(s3, space2);
Texture2D<float4> surfaceColor : register(t2, space2);
SamplerState _surfaceColor_sampler : register(s2, space2);
Texture2D<float4> art : register(t0, space2);
SamplerState _art_sampler : register(s0, space2);
Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);

static float4 gl_FragCoord;
static float gl_FragDepth;
static float4 inDepthInterval;
static float2 inUV;
static float4 color;
static float4 inTint;
static float inOpacity;
static float4 inUVRect;

struct SPIRV_Cross_Input
{
    float2 inUV : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    nointerpolation float4 inDepthInterval : TEXCOORD2;
    nointerpolation float inOpacity : TEXCOORD3;
    nointerpolation float4 inUVRect : TEXCOORD4;
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
    float gl_FragDepth : SV_Depth;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float4 fetchArt(int2 dims, int2 c)
{
    return art.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0));
}

float fetchDepth(int2 dims, int2 c)
{
    return depthMap.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0)).x;
}

float4 highlighted(float4 c)
{
    float3 lit = c.xyz / max(c.w, 9.9999997473787516355514526367188e-05f).xxx;
    float alpha = c.w;
    uint _170_dummy_parameter;
    if (int2(spvTextureSize(surfaceMask, uint(0), _170_dummy_parameter)).x > 1)
    {
        int2 pixel = int2(gl_FragCoord.xy);
        float4 mask = surfaceMask.Load(int3(pixel, 0));
        if (mask.z > 0.5f)
        {
            discard;
        }
        bool _197 = mask.z < 0.0f;
        bool _204;
        if (!_197)
        {
            _204 = mask.x > 0.5f;
        }
        else
        {
            _204 = _197;
        }
        if (_204)
        {
            lit = surfaceColor.Load(int3(pixel, 0)).xyz;
            alpha *= lerp(0.119999997317790985107421875f, 1.0f, smoothstep(0.0199999995529651641845703125f, 0.180000007152557373046875f, mask.y));
            alpha *= (1.0f - (0.62000000476837158203125f * smoothstep(0.0500000007450580596923828125f, 0.800000011920928955078125f, -mask.z)));
        }
    }
    float3 srgb = lerp(lit * 12.9200000762939453125f, (pow(max(lit, 0.0f.xxx), 0.4166666567325592041015625f.xxx) * 1.05499994754791259765625f) - 0.054999999701976776123046875f.xxx, step(0.003130800090730190277099609375f.xxx, lit));
    srgb = clamp(srgb + 0.0900000035762786865234375f.xxx, 0.0f.xxx, 1.0f.xxx);
    return float4(pow((srgb + 0.054999999701976776123046875f.xxx) / 1.05499994754791259765625f.xxx, 2.400000095367431640625f.xxx) * alpha, alpha);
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
    bool _375 = dAB >= 0.2199999988079071044921875f;
    bool _384;
    if (!_375)
    {
        _384 = (dAB * 2.0f) >= minDK;
    }
    else
    {
        _384 = _375;
    }
    if (_384 || (minDK <= 0.07999999821186065673828125f))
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
    bool _419 = M.w > (K.w + 0.25f);
    bool _428;
    if (_419)
    {
        _428 = O.w < (M.w - 0.25f);
    }
    else
    {
        _428 = _419;
    }
    if (_428)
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
        bool _466 = dKS < 0.23999999463558197021484375f;
        bool _474;
        if (_466)
        {
            _474 = (dKS * 1.7999999523162841796875f) < minDK;
        }
        else
        {
            _474 = _466;
        }
        return _474;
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
    float4 _929;
    if (shaped.w > 0.0199999995529651641845703125f)
    {
        _929 = shaped;
    }
    else
    {
        bool4 _940 = (bilinear.w > 0.0199999995529651641845703125f).xxxx;
        _929 = float4(_940.x ? bilinear.x : spread.x, _940.y ? bilinear.y : spread.y, _940.z ? bilinear.z : spread.z, _940.w ? bilinear.w : spread.w);
    }
    float4 source = _929;
    float4 _947;
    if (source.w > 9.9999997473787516355514526367188e-05f)
    {
        _947 = float4((source.xyz / source.w.xxx) * coverage, coverage);
    }
    else
    {
        _947 = 0.0f.xxxx;
    }
    float4 rebuilt = _947;
    return lerp(shaped, rebuilt, magnify.xxxx);
}

void frag_main()
{
    uint _975_dummy_parameter;
    int2 artDims = int2(spvTextureSize(art, uint(0), _975_dummy_parameter));
    uint _979_dummy_parameter;
    int2 depthDims = int2(spvTextureSize(depthMap, uint(0), _979_dummy_parameter));
    float2 texSize = float2(artDims);
    float2 halfTexel = 0.5f.xx / texSize;
    float2 clampedUV = clamp(inUV, halfTexel, 1.0f.xx - halfTexel);
    float2 texel = clampedUV * texSize;
    float2 dx = ddx(inUV);
    float2 dy = ddy(inUV);
    float2 fw = max((abs(dx) + abs(dy)) * texSize, 9.9999997473787516355514526367188e-05f.xx);
    float _1020;
    if (inDepthInterval.z < 0.0f)
    {
        _1020 = -inDepthInterval.z;
    }
    else
    {
        float _1030;
        if (inDepthInterval.z > 1.0f)
        {
            _1030 = inDepthInterval.z - 1.0f;
        }
        else
        {
            _1030 = inDepthInterval.z;
        }
        _1020 = _1030;
    }
    float cutoff = _1020;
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
            float _1097;
            if (inDepthInterval.z < 0.0f)
            {
                _1097 = min(0.5f, cutoff);
            }
            else
            {
                _1097 = 0.0039215688593685626983642578125f;
            }
            float rawLow = _1097;
            float _1109;
            if (inDepthInterval.z > 1.0f)
            {
                _1109 = min(0.5f, cutoff);
            }
            else
            {
                _1109 = cutoff;
            }
            float rawHigh = _1109;
            bool _1120 = raw.w >= rawHigh;
            bool _1128;
            if (!_1120)
            {
                _1128 = raw.w < rawLow;
            }
            else
            {
                _1128 = _1120;
            }
            if (_1128)
            {
                discard;
            }
            float stepBias = max(1.9999999949504854157567024230957e-06f, (0.25f * abs(inDepthInterval.y - inDepthInterval.x)) / 254.0f);
            float4 param_4 = raw * inTint;
            float4 _1151 = highlighted(param_4);
            color = _1151;
            gl_FragDepth = max(0.0f, max(0.0f, lerp(inDepthInterval.x, inDepthInterval.y, (d * 255.0f) / 254.0f) - stepBias) - 9.9999997473787516355514526367188e-06f);
            return;
        }
        if (raw.w < cutoff)
        {
            discard;
        }
        float _1178 = raw.w;
        float4 _1180 = raw;
        float3 _1183 = _1180.xyz / max(_1178, 9.9999997473787516355514526367188e-05f).xxx;
        raw.x = _1183.x;
        raw.y = _1183.y;
        raw.z = _1183.z;
        raw.w = 1.0f;
        float4 param_5 = raw * inTint;
        float4 _1195 = highlighted(param_5);
        color = _1195;
        gl_FragDepth = max(0.0f, lerp(inDepthInterval.x, inDepthInterval.y, (d * 255.0f) / 254.0f) - 9.9999997473787516355514526367188e-06f);
        return;
    }
    float2 p = texel - 0.5f.xx;
    int2 i0 = int2(floor(p));
    float2 f = p - float2(i0);
    bool minified = max(fw.x, fw.y) > 1.0499999523162841796875f;
    bool isEdgePass = inDepthInterval.w > 1.5f;
    bool _1240;
    if (isEdgePass)
    {
        _1240 = inDepthInterval.z < 0.0f;
    }
    else
    {
        _1240 = isEdgePass;
    }
    bool depthFringe = _1240;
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
        sampled = art.SampleGrad(_art_sampler, clampedUV, dx, dy);
        if (sampled.w < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        maxTapA = sampled.w;
        int2 param_6 = artDims;
        int2 param_7 = i0;
        c00 = fetchArt(param_6, param_7);
        int2 param_8 = artDims;
        int2 param_9 = i0 + int2(1, 0);
        c10 = fetchArt(param_8, param_9);
        int2 param_10 = artDims;
        int2 param_11 = i0 + int2(0, 1);
        c01 = fetchArt(param_10, param_11);
        int2 param_12 = artDims;
        int2 param_13 = i0 + int2(1, 1);
        c11 = fetchArt(param_12, param_13);
    }
    else
    {
        int2 param_14 = artDims;
        int2 param_15 = i0;
        c00 = fetchArt(param_14, param_15);
        int2 param_16 = artDims;
        int2 param_17 = i0 + int2(1, 0);
        c10 = fetchArt(param_16, param_17);
        int2 param_18 = artDims;
        int2 param_19 = i0 + int2(0, 1);
        c01 = fetchArt(param_18, param_19);
        int2 param_20 = artDims;
        int2 param_21 = i0 + int2(1, 1);
        c11 = fetchArt(param_20, param_21);
        maxTapA = max(max(c00.w, c10.w), max(c01.w, c11.w));
        if (maxTapA < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        float4 param_22 = c00;
        float4 param_23 = c10;
        float4 param_24 = c01;
        float4 param_25 = c11;
        bool opaque = opaqueFootprint(param_22, param_23, param_24, param_25);
        bool _1377 = isEdgePass && (maxTapA >= cutoff);
        bool _1383;
        if (_1377)
        {
            _1383 = depthFringe || opaque;
        }
        else
        {
            _1383 = _1377;
        }
        if (_1383)
        {
            discard;
        }
        float param_26 = c00.w;
        float param_27 = c10.w;
        float param_28 = c01.w;
        float param_29 = c11.w;
        float semiX = lerp(max(semiTap(param_26), semiTap(param_27)), max(semiTap(param_28), semiTap(param_29)), f.y);
        float param_30 = c00.w;
        float param_31 = c01.w;
        float param_32 = c10.w;
        float param_33 = c11.w;
        float semiY = lerp(max(semiTap(param_30), semiTap(param_31)), max(semiTap(param_32), semiTap(param_33)), f.x);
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
            float4 param_34 = c00;
            float4 param_35 = c10;
            float4 param_36 = c01;
            float4 param_37 = c11;
            int2 param_38 = artDims;
            int2 param_39 = i0;
            int2 param_40 = int2(-1, 1);
            int2 param_41 = int2(1, -1);
            if (shouldBevelCorner(param_34, param_35, param_36, param_37, param_38, param_39, param_40, param_41))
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
                float4 param_42 = c11;
                float4 param_43 = c10;
                float4 param_44 = c01;
                float4 param_45 = c00;
                int2 param_46 = artDims;
                int2 param_47 = i0;
                int2 param_48 = int2(2, 0);
                int2 param_49 = int2(0, 2);
                if (shouldBevelCorner(param_42, param_43, param_44, param_45, param_46, param_47, param_48, param_49))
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
                    float4 param_50 = c10;
                    float4 param_51 = c00;
                    float4 param_52 = c11;
                    float4 param_53 = c01;
                    int2 param_54 = artDims;
                    int2 param_55 = i0;
                    int2 param_56 = int2(2, 1);
                    int2 param_57 = int2(0, -1);
                    if (shouldBevelCorner(param_50, param_51, param_52, param_53, param_54, param_55, param_56, param_57))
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
                        float4 param_58 = c01;
                        float4 param_59 = c00;
                        float4 param_60 = c11;
                        float4 param_61 = c10;
                        int2 param_62 = artDims;
                        int2 param_63 = i0;
                        int2 param_64 = int2(-1, 0);
                        int2 param_65 = int2(1, 2);
                        if (shouldBevelCorner(param_58, param_59, param_60, param_61, param_62, param_63, param_64, param_65))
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
        bool _1751;
        if (opaque)
        {
            _1751 = max(fw.x, fw.y) < 1.0f;
        }
        else
        {
            _1751 = opaque;
        }
        float4 _1752;
        if (_1751)
        {
            float2 param_66 = f;
            float2 param_67 = fw;
            float4 param_68 = c00;
            float4 param_69 = c10;
            float4 param_70 = c01;
            float4 param_71 = c11;
            _1752 = magnifiedSpriteColor(param_66, param_67, param_68, param_69, param_70, param_71);
        }
        else
        {
            _1752 = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        }
        sampled = _1752;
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
    float _1814;
    if (minified || (maxTapA >= cutoff))
    {
        _1814 = min(cutoff, 0.4900000095367431640625f);
    }
    else
    {
        _1814 = cutoff;
    }
    float coreCutoff = _1814;
    bool _1830;
    if (minified)
    {
        _1830 = sampled.w < coreCutoff;
    }
    else
    {
        _1830 = minified;
    }
    if (_1830)
    {
        float4 centre = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        if (centre.w >= coreCutoff)
        {
            sampled = centre;
        }
    }
    if (isEdgePass)
    {
        float _1861;
        if (depthFringe)
        {
            _1861 = min(0.5f, coreCutoff);
        }
        else
        {
            _1861 = 0.0039215688593685626983642578125f;
        }
        float bandLow = _1861;
        float _1872;
        if (inDepthInterval.z > 1.0f)
        {
            _1872 = min(0.5f, coreCutoff);
        }
        else
        {
            _1872 = coreCutoff;
        }
        float bandHigh = _1872;
        bool _1883 = sampled.w >= bandHigh;
        bool _1891;
        if (!_1883)
        {
            _1891 = sampled.w < bandLow;
        }
        else
        {
            _1891 = _1883;
        }
        if (_1891)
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
    bool _1946 = d00 < 1.0f;
    bool _1952;
    if (_1946)
    {
        _1952 = c00.w > 0.0f;
    }
    else
    {
        _1952 = _1946;
    }
    if (_1952)
    {
        minValidD = min(minValidD, d00);
        maxValidD = max(maxValidD, d00);
        if (c00.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d00);
        }
    }
    bool _1970 = d10 < 1.0f;
    bool _1976;
    if (_1970)
    {
        _1976 = c10.w > 0.0f;
    }
    else
    {
        _1976 = _1970;
    }
    if (_1976)
    {
        minValidD = min(minValidD, d10);
        maxValidD = max(maxValidD, d10);
        if (c10.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d10);
        }
    }
    bool _1994 = d01 < 1.0f;
    bool _2000;
    if (_1994)
    {
        _2000 = c01.w > 0.0f;
    }
    else
    {
        _2000 = _1994;
    }
    if (_2000)
    {
        minValidD = min(minValidD, d01);
        maxValidD = max(maxValidD, d01);
        if (c01.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d01);
        }
    }
    bool _2018 = d11 < 1.0f;
    bool _2024;
    if (_2018)
    {
        _2024 = c11.w > 0.0f;
    }
    else
    {
        _2024 = _2018;
    }
    if (_2024)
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
            bool _2160 = d00 < 1.0f;
            bool _2166;
            if (_2160)
            {
                _2166 = c00.w > 0.0f;
            }
            else
            {
                _2166 = _2160;
            }
            float _2167;
            if (_2166)
            {
                _2167 = w00 * c00.w;
            }
            else
            {
                _2167 = 0.0f;
            }
            float dw00 = _2167;
            bool _2178 = d10 < 1.0f;
            bool _2184;
            if (_2178)
            {
                _2184 = c10.w > 0.0f;
            }
            else
            {
                _2184 = _2178;
            }
            float _2185;
            if (_2184)
            {
                _2185 = w10 * c10.w;
            }
            else
            {
                _2185 = 0.0f;
            }
            float dw10 = _2185;
            bool _2196 = d01 < 1.0f;
            bool _2202;
            if (_2196)
            {
                _2202 = c01.w > 0.0f;
            }
            else
            {
                _2202 = _2196;
            }
            float _2203;
            if (_2202)
            {
                _2203 = w01 * c01.w;
            }
            else
            {
                _2203 = 0.0f;
            }
            float dw01 = _2203;
            bool _2214 = d11 < 1.0f;
            bool _2220;
            if (_2214)
            {
                _2220 = c11.w > 0.0f;
            }
            else
            {
                _2220 = _2214;
            }
            float _2221;
            if (_2220)
            {
                _2221 = w11 * c11.w;
            }
            else
            {
                _2221 = 0.0f;
            }
            float dw11 = _2221;
            float dwSum = ((dw00 + dw10) + dw01) + dw11;
            float _2240;
            if (dwSum > 9.9999997473787516355514526367188e-06f)
            {
                _2240 = ((((d00 * dw00) + (d10 * dw10)) + (d01 * dw01)) + (d11 * dw11)) / dwSum;
            }
            else
            {
                _2240 = minValidD;
            }
            resolvedDepth = _2240;
        }
        else
        {
            float frontCut = minValidD + 0.01568627543747425079345703125f;
            float fW = 0.0f;
            float fD = 0.0f;
            float bW = 0.0f;
            float bD = 0.0f;
            bool _2272 = d00 < 1.0f;
            bool _2278;
            if (_2272)
            {
                _2278 = c00.w > 0.0f;
            }
            else
            {
                _2278 = _2272;
            }
            if (_2278)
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
            bool _2309 = d10 < 1.0f;
            bool _2315;
            if (_2309)
            {
                _2315 = c10.w > 0.0f;
            }
            else
            {
                _2315 = _2309;
            }
            if (_2315)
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
            bool _2346 = d01 < 1.0f;
            bool _2352;
            if (_2346)
            {
                _2352 = c01.w > 0.0f;
            }
            else
            {
                _2352 = _2346;
            }
            if (_2352)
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
            bool _2383 = d11 < 1.0f;
            bool _2389;
            if (_2383)
            {
                _2389 = c11.w > 0.0f;
            }
            else
            {
                _2389 = _2383;
            }
            if (_2389)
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
            float _2425;
            if ((fW >= bW) && (fW > 9.9999997473787516355514526367188e-06f))
            {
                _2425 = fD / fW;
            }
            else
            {
                float _2434;
                if (bW > 9.9999997473787516355514526367188e-06f)
                {
                    _2434 = bD / bW;
                }
                else
                {
                    _2434 = (minCoreD < 1.0f) ? minCoreD : minValidD;
                }
                _2425 = _2434;
            }
            resolvedDepth = _2425;
        }
    }
    float fragZ = lerp(inDepthInterval.x, inDepthInterval.y, (resolvedDepth * 255.0f) / 254.0f);
    if (isEdgePass)
    {
        float stepBias_1 = max(1.9999999949504854157567024230957e-06f, (0.25f * abs(inDepthInterval.y - inDepthInterval.x)) / 254.0f);
        fragZ = max(0.0f, fragZ - stepBias_1);
    }
    float4 param_96 = sampled * inTint;
    float4 _2478 = highlighted(param_96);
    color = _2478;
    gl_FragDepth = max(0.0f, fragZ - 9.9999997473787516355514526367188e-06f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inDepthInterval = stage_input.inDepthInterval;
    inUV = stage_input.inUV;
    inTint = stage_input.inTint;
    inOpacity = stage_input.inOpacity;
    inUVRect = stage_input.inUVRect;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    stage_output.color = color;
    return stage_output;
}
