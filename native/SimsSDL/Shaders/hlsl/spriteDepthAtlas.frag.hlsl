Texture2D<float4> art : register(t0, space2);
SamplerState _art_sampler : register(s0, space2);
Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);

static float4 gl_FragCoord;
static float gl_FragDepth;
static float4 inAtlas;
static float4 inDepthInterval;
static float4 inRect;
static float4 color;
static float4 inTint;

struct SPIRV_Cross_Input
{
    float4 inRect : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    nointerpolation float4 inDepthInterval : TEXCOORD2;
    nointerpolation float4 inAtlas : TEXCOORD3;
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
    return art.Load(int3(int2(inAtlas.xy) + clamp(c, int2(0, 0), dims - int2(1, 1)), 0));
}

float fetchDepth(int2 dims, int2 c)
{
    return depthMap.Load(int3(int2(inAtlas.xy) + clamp(c, int2(0, 0), dims - int2(1, 1)), 0)).x;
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
    bool _269 = dAB >= 0.2199999988079071044921875f;
    bool _278;
    if (!_269)
    {
        _278 = (dAB * 2.0f) >= minDK;
    }
    else
    {
        _278 = _269;
    }
    if (_278 || (minDK <= 0.07999999821186065673828125f))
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
    bool _313 = M.w > (K.w + 0.25f);
    bool _322;
    if (_313)
    {
        _322 = O.w < (M.w - 0.25f);
    }
    else
    {
        _322 = _313;
    }
    if (_322)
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
        bool _360 = dKS < 0.23999999463558197021484375f;
        bool _368;
        if (_360)
        {
            _368 = (dKS * 1.7999999523162841796875f) < minDK;
        }
        else
        {
            _368 = _360;
        }
        return _368;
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
    float4 _826;
    if (shaped.w > 0.0199999995529651641845703125f)
    {
        _826 = shaped;
    }
    else
    {
        bool4 _837 = (bilinear.w > 0.0199999995529651641845703125f).xxxx;
        _826 = float4(_837.x ? bilinear.x : spread.x, _837.y ? bilinear.y : spread.y, _837.z ? bilinear.z : spread.z, _837.w ? bilinear.w : spread.w);
    }
    float4 source = _826;
    float4 _844;
    if (source.w > 9.9999997473787516355514526367188e-05f)
    {
        _844 = float4((source.xyz / source.w.xxx) * coverage, coverage);
    }
    else
    {
        _844 = 0.0f.xxxx;
    }
    float4 rebuilt = _844;
    return lerp(shaped, rebuilt, magnify.xxxx);
}

void frag_main()
{
    int2 artDims = int2(abs(inAtlas.zw));
    int2 depthDims = artDims;
    float2 param = inRect.xy;
    float2 param_1 = inRect.zw;
    bool param_2 = inAtlas.z < 0.0f;
    float2 inUV = spriteScreenUV(param, param_1, param_2);
    float2 texSize = float2(artDims);
    float2 halfTexel = 0.5f.xx / texSize;
    float2 clampedUV = clamp(inUV, halfTexel, 1.0f.xx - halfTexel);
    float2 texel = clampedUV * texSize;
    float2 fw = max(texSize * inRect.zw, 9.9999997473787516355514526367188e-05f.xx);
    float _936;
    if (inDepthInterval.z < 0.0f)
    {
        _936 = -inDepthInterval.z;
    }
    else
    {
        float _946;
        if (inDepthInterval.z > 1.0f)
        {
            _946 = inDepthInterval.z - 1.0f;
        }
        else
        {
            _946 = inDepthInterval.z;
        }
        _936 = _946;
    }
    float cutoff = _936;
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
            float _1013;
            if (inDepthInterval.z < 0.0f)
            {
                _1013 = min(0.5f, cutoff);
            }
            else
            {
                _1013 = 0.0039215688593685626983642578125f;
            }
            float rawLow = _1013;
            float _1025;
            if (inDepthInterval.z > 1.0f)
            {
                _1025 = min(0.5f, cutoff);
            }
            else
            {
                _1025 = cutoff;
            }
            float rawHigh = _1025;
            bool _1036 = raw.w >= rawHigh;
            bool _1044;
            if (!_1036)
            {
                _1044 = raw.w < rawLow;
            }
            else
            {
                _1044 = _1036;
            }
            if (_1044)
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
        float _1089 = raw.w;
        float4 _1091 = raw;
        float3 _1094 = _1091.xyz / max(_1089, 9.9999997473787516355514526367188e-05f).xxx;
        raw.x = _1094.x;
        raw.y = _1094.y;
        raw.z = _1094.z;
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
    bool _1146;
    if (isEdgePass)
    {
        _1146 = inDepthInterval.z < 0.0f;
    }
    else
    {
        _1146 = isEdgePass;
    }
    bool depthFringe = _1146;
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
        uint _1198_dummy_parameter;
        sampled = art.Sample(_art_sampler, (inAtlas.xy + (clampedUV * texSize)) / float2(int2(spvTextureSize(art, uint(0), _1198_dummy_parameter))));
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
        bool _1291 = isEdgePass && (maxTapA >= cutoff);
        bool _1297;
        if (_1291)
        {
            _1297 = depthFringe || opaque;
        }
        else
        {
            _1297 = _1291;
        }
        if (_1297)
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
        bool _1665;
        if (opaque)
        {
            _1665 = max(fw.x, fw.y) < 1.0f;
        }
        else
        {
            _1665 = opaque;
        }
        float4 _1666;
        if (_1665)
        {
            float2 param_67 = f;
            float2 param_68 = fw;
            float4 param_69 = c00;
            float4 param_70 = c10;
            float4 param_71 = c01;
            float4 param_72 = c11;
            _1666 = magnifiedSpriteColor(param_67, param_68, param_69, param_70, param_71, param_72);
        }
        else
        {
            _1666 = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        }
        sampled = _1666;
        if (smoothEdgesRequested() && (!opaque))
        {
            float4 param_73 = sampled;
            float4 param_74 = c00;
            float4 param_75 = c10;
            float4 param_76 = c01;
            float4 param_77 = c11;
            float2 param_78 = texel;
            float2 param_79 = fw;
            int2 param_80 = artDims;
            sampled = reshapeEdge(param_73, param_74, param_75, param_76, param_77, param_78, param_79, param_80);
        }
    }
    float _1728;
    if (minified || (maxTapA >= cutoff))
    {
        _1728 = min(cutoff, 0.4900000095367431640625f);
    }
    else
    {
        _1728 = cutoff;
    }
    float coreCutoff = _1728;
    bool _1744;
    if (minified)
    {
        _1744 = sampled.w < coreCutoff;
    }
    else
    {
        _1744 = minified;
    }
    if (_1744)
    {
        float4 centre = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        if (centre.w >= coreCutoff)
        {
            sampled = centre;
        }
    }
    if (isEdgePass)
    {
        float _1775;
        if (depthFringe)
        {
            _1775 = min(0.5f, coreCutoff);
        }
        else
        {
            _1775 = 0.0039215688593685626983642578125f;
        }
        float bandLow = _1775;
        float _1786;
        if (inDepthInterval.z > 1.0f)
        {
            _1786 = min(0.5f, coreCutoff);
        }
        else
        {
            _1786 = coreCutoff;
        }
        float bandHigh = _1786;
        bool _1797 = sampled.w >= bandHigh;
        bool _1805;
        if (!_1797)
        {
            _1805 = sampled.w < bandLow;
        }
        else
        {
            _1805 = _1797;
        }
        if (_1805)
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
    int2 param_81 = depthDims;
    int2 param_82 = i0;
    float d00 = fetchDepth(param_81, param_82);
    int2 param_83 = depthDims;
    int2 param_84 = i0 + int2(1, 0);
    float d10 = fetchDepth(param_83, param_84);
    int2 param_85 = depthDims;
    int2 param_86 = i0 + int2(0, 1);
    float d01 = fetchDepth(param_85, param_86);
    int2 param_87 = depthDims;
    int2 param_88 = i0 + int2(1, 1);
    float d11 = fetchDepth(param_87, param_88);
    float minValidD = 2.0f;
    float maxValidD = -1.0f;
    float minCoreD = 2.0f;
    bool _1860 = d00 < 1.0f;
    bool _1866;
    if (_1860)
    {
        _1866 = c00.w > 0.0f;
    }
    else
    {
        _1866 = _1860;
    }
    if (_1866)
    {
        minValidD = min(minValidD, d00);
        maxValidD = max(maxValidD, d00);
        if (c00.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d00);
        }
    }
    bool _1884 = d10 < 1.0f;
    bool _1890;
    if (_1884)
    {
        _1890 = c10.w > 0.0f;
    }
    else
    {
        _1890 = _1884;
    }
    if (_1890)
    {
        minValidD = min(minValidD, d10);
        maxValidD = max(maxValidD, d10);
        if (c10.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d10);
        }
    }
    bool _1908 = d01 < 1.0f;
    bool _1914;
    if (_1908)
    {
        _1914 = c01.w > 0.0f;
    }
    else
    {
        _1914 = _1908;
    }
    if (_1914)
    {
        minValidD = min(minValidD, d01);
        maxValidD = max(maxValidD, d01);
        if (c01.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d01);
        }
    }
    bool _1932 = d11 < 1.0f;
    bool _1938;
    if (_1932)
    {
        _1938 = c11.w > 0.0f;
    }
    else
    {
        _1938 = _1932;
    }
    if (_1938)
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
        int2 param_89 = depthDims;
        int2 param_90 = center + int2(-r, -r);
        float n0 = fetchDepth(param_89, param_90);
        int2 param_91 = depthDims;
        int2 param_92 = center + int2(r, -r);
        float n1 = fetchDepth(param_91, param_92);
        int2 param_93 = depthDims;
        int2 param_94 = center + int2(-r, r);
        float n2 = fetchDepth(param_93, param_94);
        int2 param_95 = depthDims;
        int2 param_96 = center + r.xx;
        float n3 = fetchDepth(param_95, param_96);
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
            bool _2074 = d00 < 1.0f;
            bool _2080;
            if (_2074)
            {
                _2080 = c00.w > 0.0f;
            }
            else
            {
                _2080 = _2074;
            }
            float _2081;
            if (_2080)
            {
                _2081 = w00 * c00.w;
            }
            else
            {
                _2081 = 0.0f;
            }
            float dw00 = _2081;
            bool _2092 = d10 < 1.0f;
            bool _2098;
            if (_2092)
            {
                _2098 = c10.w > 0.0f;
            }
            else
            {
                _2098 = _2092;
            }
            float _2099;
            if (_2098)
            {
                _2099 = w10 * c10.w;
            }
            else
            {
                _2099 = 0.0f;
            }
            float dw10 = _2099;
            bool _2110 = d01 < 1.0f;
            bool _2116;
            if (_2110)
            {
                _2116 = c01.w > 0.0f;
            }
            else
            {
                _2116 = _2110;
            }
            float _2117;
            if (_2116)
            {
                _2117 = w01 * c01.w;
            }
            else
            {
                _2117 = 0.0f;
            }
            float dw01 = _2117;
            bool _2128 = d11 < 1.0f;
            bool _2134;
            if (_2128)
            {
                _2134 = c11.w > 0.0f;
            }
            else
            {
                _2134 = _2128;
            }
            float _2135;
            if (_2134)
            {
                _2135 = w11 * c11.w;
            }
            else
            {
                _2135 = 0.0f;
            }
            float dw11 = _2135;
            float dwSum = ((dw00 + dw10) + dw01) + dw11;
            float _2155;
            if (dwSum > 9.9999997473787516355514526367188e-06f)
            {
                _2155 = ((((d00 * dw00) + (d10 * dw10)) + (d01 * dw01)) + (d11 * dw11)) / dwSum;
            }
            else
            {
                _2155 = minValidD;
            }
            resolvedDepth = _2155;
        }
        else
        {
            float frontCut = minValidD + 0.01568627543747425079345703125f;
            float fW = 0.0f;
            float fD = 0.0f;
            float bW = 0.0f;
            float bD = 0.0f;
            bool _2187 = d00 < 1.0f;
            bool _2193;
            if (_2187)
            {
                _2193 = c00.w > 0.0f;
            }
            else
            {
                _2193 = _2187;
            }
            if (_2193)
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
            bool _2224 = d10 < 1.0f;
            bool _2230;
            if (_2224)
            {
                _2230 = c10.w > 0.0f;
            }
            else
            {
                _2230 = _2224;
            }
            if (_2230)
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
            bool _2261 = d01 < 1.0f;
            bool _2267;
            if (_2261)
            {
                _2267 = c01.w > 0.0f;
            }
            else
            {
                _2267 = _2261;
            }
            if (_2267)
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
            bool _2298 = d11 < 1.0f;
            bool _2304;
            if (_2298)
            {
                _2304 = c11.w > 0.0f;
            }
            else
            {
                _2304 = _2298;
            }
            if (_2304)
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
            float _2340;
            if ((fW >= bW) && (fW > 9.9999997473787516355514526367188e-06f))
            {
                _2340 = fD / fW;
            }
            else
            {
                float _2349;
                if (bW > 9.9999997473787516355514526367188e-06f)
                {
                    _2349 = bD / bW;
                }
                else
                {
                    _2349 = (minCoreD < 1.0f) ? minCoreD : minValidD;
                }
                _2340 = _2349;
            }
            resolvedDepth = _2340;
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
    inAtlas = stage_input.inAtlas;
    inDepthInterval = stage_input.inDepthInterval;
    inRect = stage_input.inRect;
    inTint = stage_input.inTint;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    stage_output.color = color;
    return stage_output;
}
