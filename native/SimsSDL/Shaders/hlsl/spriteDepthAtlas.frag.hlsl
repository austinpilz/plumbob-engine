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
    bool _257 = dAB >= 0.2199999988079071044921875f;
    bool _266;
    if (!_257)
    {
        _266 = (dAB * 2.0f) >= minDK;
    }
    else
    {
        _266 = _257;
    }
    if (_266 || (minDK <= 0.07999999821186065673828125f))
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
    bool _301 = M.w > (K.w + 0.25f);
    bool _310;
    if (_301)
    {
        _310 = O.w < (M.w - 0.25f);
    }
    else
    {
        _310 = _301;
    }
    if (_310)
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
        bool _348 = dKS < 0.23999999463558197021484375f;
        bool _356;
        if (_348)
        {
            _356 = (dKS * 1.7999999523162841796875f) < minDK;
        }
        else
        {
            _356 = _348;
        }
        return _356;
    }
    return false;
}

float4 nearestSpriteColor(float2 f, float4 c00, float4 c10, float4 c01, float4 c11)
{
    float4 _117;
    if (f.y < 0.5f)
    {
        bool4 _127 = (f.x < 0.5f).xxxx;
        _117 = float4(_127.x ? c00.x : c10.x, _127.y ? c00.y : c10.y, _127.z ? c00.z : c10.z, _127.w ? c00.w : c10.w);
    }
    else
    {
        bool4 _135 = (f.x < 0.5f).xxxx;
        _117 = float4(_135.x ? c01.x : c11.x, _135.y ? c01.y : c11.y, _135.z ? c01.z : c11.z, _135.w ? c01.w : c11.w);
    }
    return _117;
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
    float4 _814;
    if (shaped.w > 0.0199999995529651641845703125f)
    {
        _814 = shaped;
    }
    else
    {
        bool4 _824 = (bilinear.w > 0.0199999995529651641845703125f).xxxx;
        _814 = float4(_824.x ? bilinear.x : spread.x, _824.y ? bilinear.y : spread.y, _824.z ? bilinear.z : spread.z, _824.w ? bilinear.w : spread.w);
    }
    float4 source = _814;
    float4 _831;
    if (source.w > 9.9999997473787516355514526367188e-05f)
    {
        _831 = float4((source.xyz / source.w.xxx) * coverage, coverage);
    }
    else
    {
        _831 = 0.0f.xxxx;
    }
    float4 rebuilt = _831;
    return lerp(shaped, rebuilt, magnify.xxxx);
}

void frag_main()
{
    int2 artDims = int2(abs(inAtlas.zw));
    int2 depthDims = artDims;
    float2 inUV = (gl_FragCoord.xy - inRect.xy) * inRect.zw;
    if (inAtlas.z < 0.0f)
    {
        inUV.x = 1.0f - inUV.x;
    }
    float2 texSize = float2(artDims);
    float2 halfTexel = 0.5f.xx / texSize;
    float2 clampedUV = clamp(inUV, halfTexel, 1.0f.xx - halfTexel);
    float2 texel = clampedUV * texSize;
    float2 fw = max(texSize * inRect.zw, 9.9999997473787516355514526367188e-05f.xx);
    float _912;
    if (inDepthInterval.z < 0.0f)
    {
        _912 = -inDepthInterval.z;
    }
    else
    {
        float _922;
        if (inDepthInterval.z > 1.0f)
        {
            _922 = inDepthInterval.z - 1.0f;
        }
        else
        {
            _922 = inDepthInterval.z;
        }
        _912 = _922;
    }
    float cutoff = _912;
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
            float _989;
            if (inDepthInterval.z < 0.0f)
            {
                _989 = min(0.5f, cutoff);
            }
            else
            {
                _989 = 0.0039215688593685626983642578125f;
            }
            float rawLow = _989;
            float _1001;
            if (inDepthInterval.z > 1.0f)
            {
                _1001 = min(0.5f, cutoff);
            }
            else
            {
                _1001 = cutoff;
            }
            float rawHigh = _1001;
            bool _1012 = raw.w >= rawHigh;
            bool _1020;
            if (!_1012)
            {
                _1020 = raw.w < rawLow;
            }
            else
            {
                _1020 = _1012;
            }
            if (_1020)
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
        float _1065 = raw.w;
        float4 _1067 = raw;
        float3 _1070 = _1067.xyz / max(_1065, 9.9999997473787516355514526367188e-05f).xxx;
        raw.x = _1070.x;
        raw.y = _1070.y;
        raw.z = _1070.z;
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
    bool _1123;
    if (isEdgePass)
    {
        _1123 = inDepthInterval.z < 0.0f;
    }
    else
    {
        _1123 = isEdgePass;
    }
    bool depthFringe = _1123;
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
        uint _1175_dummy_parameter;
        sampled = art.Sample(_art_sampler, (inAtlas.xy + (clampedUV * texSize)) / float2(int2(spvTextureSize(art, uint(0), _1175_dummy_parameter))));
        if (sampled.w < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        maxTapA = sampled.w;
        int2 param_4 = artDims;
        int2 param_5 = i0;
        c00 = fetchArt(param_4, param_5);
        int2 param_6 = artDims;
        int2 param_7 = i0 + int2(1, 0);
        c10 = fetchArt(param_6, param_7);
        int2 param_8 = artDims;
        int2 param_9 = i0 + int2(0, 1);
        c01 = fetchArt(param_8, param_9);
        int2 param_10 = artDims;
        int2 param_11 = i0 + int2(1, 1);
        c11 = fetchArt(param_10, param_11);
    }
    else
    {
        int2 param_12 = artDims;
        int2 param_13 = i0;
        c00 = fetchArt(param_12, param_13);
        int2 param_14 = artDims;
        int2 param_15 = i0 + int2(1, 0);
        c10 = fetchArt(param_14, param_15);
        int2 param_16 = artDims;
        int2 param_17 = i0 + int2(0, 1);
        c01 = fetchArt(param_16, param_17);
        int2 param_18 = artDims;
        int2 param_19 = i0 + int2(1, 1);
        c11 = fetchArt(param_18, param_19);
        maxTapA = max(max(c00.w, c10.w), max(c01.w, c11.w));
        if (maxTapA < 0.0039215688593685626983642578125f)
        {
            discard;
        }
        float4 param_20 = c00;
        float4 param_21 = c10;
        float4 param_22 = c01;
        float4 param_23 = c11;
        bool opaque = opaqueFootprint(param_20, param_21, param_22, param_23);
        bool _1268 = isEdgePass && (maxTapA >= cutoff);
        bool _1274;
        if (_1268)
        {
            _1274 = depthFringe || opaque;
        }
        else
        {
            _1274 = _1268;
        }
        if (_1274)
        {
            discard;
        }
        float param_24 = c00.w;
        float param_25 = c10.w;
        float param_26 = c01.w;
        float param_27 = c11.w;
        float semiX = lerp(max(semiTap(param_24), semiTap(param_25)), max(semiTap(param_26), semiTap(param_27)), f.y);
        float param_28 = c00.w;
        float param_29 = c01.w;
        float param_30 = c10.w;
        float param_31 = c11.w;
        float semiY = lerp(max(semiTap(param_28), semiTap(param_29)), max(semiTap(param_30), semiTap(param_31)), f.x);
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
            float4 param_32 = c00;
            float4 param_33 = c10;
            float4 param_34 = c01;
            float4 param_35 = c11;
            int2 param_36 = artDims;
            int2 param_37 = i0;
            int2 param_38 = int2(-1, 1);
            int2 param_39 = int2(1, -1);
            if (shouldBevelCorner(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39))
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
                float4 param_40 = c11;
                float4 param_41 = c10;
                float4 param_42 = c01;
                float4 param_43 = c00;
                int2 param_44 = artDims;
                int2 param_45 = i0;
                int2 param_46 = int2(2, 0);
                int2 param_47 = int2(0, 2);
                if (shouldBevelCorner(param_40, param_41, param_42, param_43, param_44, param_45, param_46, param_47))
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
                    float4 param_48 = c10;
                    float4 param_49 = c00;
                    float4 param_50 = c11;
                    float4 param_51 = c01;
                    int2 param_52 = artDims;
                    int2 param_53 = i0;
                    int2 param_54 = int2(2, 1);
                    int2 param_55 = int2(0, -1);
                    if (shouldBevelCorner(param_48, param_49, param_50, param_51, param_52, param_53, param_54, param_55))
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
                        float4 param_56 = c01;
                        float4 param_57 = c00;
                        float4 param_58 = c11;
                        float4 param_59 = c10;
                        int2 param_60 = artDims;
                        int2 param_61 = i0;
                        int2 param_62 = int2(-1, 0);
                        int2 param_63 = int2(1, 2);
                        if (shouldBevelCorner(param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63))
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
        bool _1642;
        if (opaque)
        {
            _1642 = max(fw.x, fw.y) < 1.0f;
        }
        else
        {
            _1642 = opaque;
        }
        float4 _1643;
        if (_1642)
        {
            float2 param_64 = f;
            float4 param_65 = c00;
            float4 param_66 = c10;
            float4 param_67 = c01;
            float4 param_68 = c11;
            _1643 = nearestSpriteColor(param_64, param_65, param_66, param_67, param_68);
        }
        else
        {
            _1643 = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        }
        sampled = _1643;
        if (smoothEdgesRequested() && (!opaque))
        {
            float4 param_69 = sampled;
            float4 param_70 = c00;
            float4 param_71 = c10;
            float4 param_72 = c01;
            float4 param_73 = c11;
            float2 param_74 = texel;
            float2 param_75 = fw;
            int2 param_76 = artDims;
            sampled = reshapeEdge(param_69, param_70, param_71, param_72, param_73, param_74, param_75, param_76);
        }
    }
    float _1703;
    if (minified || (maxTapA >= cutoff))
    {
        _1703 = min(cutoff, 0.4900000095367431640625f);
    }
    else
    {
        _1703 = cutoff;
    }
    float coreCutoff = _1703;
    if (isEdgePass)
    {
        float _1717;
        if (depthFringe)
        {
            _1717 = min(0.5f, coreCutoff);
        }
        else
        {
            _1717 = 0.0039215688593685626983642578125f;
        }
        float bandLow = _1717;
        float _1728;
        if (inDepthInterval.z > 1.0f)
        {
            _1728 = min(0.5f, coreCutoff);
        }
        else
        {
            _1728 = coreCutoff;
        }
        float bandHigh = _1728;
        bool _1739 = sampled.w >= bandHigh;
        bool _1747;
        if (!_1739)
        {
            _1747 = sampled.w < bandLow;
        }
        else
        {
            _1747 = _1739;
        }
        if (_1747)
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
    int2 param_77 = depthDims;
    int2 param_78 = i0;
    float d00 = fetchDepth(param_77, param_78);
    int2 param_79 = depthDims;
    int2 param_80 = i0 + int2(1, 0);
    float d10 = fetchDepth(param_79, param_80);
    int2 param_81 = depthDims;
    int2 param_82 = i0 + int2(0, 1);
    float d01 = fetchDepth(param_81, param_82);
    int2 param_83 = depthDims;
    int2 param_84 = i0 + int2(1, 1);
    float d11 = fetchDepth(param_83, param_84);
    float minValidD = 2.0f;
    float maxValidD = -1.0f;
    float minCoreD = 2.0f;
    bool _1802 = d00 < 1.0f;
    bool _1808;
    if (_1802)
    {
        _1808 = c00.w > 0.0f;
    }
    else
    {
        _1808 = _1802;
    }
    if (_1808)
    {
        minValidD = min(minValidD, d00);
        maxValidD = max(maxValidD, d00);
        if (c00.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d00);
        }
    }
    bool _1826 = d10 < 1.0f;
    bool _1832;
    if (_1826)
    {
        _1832 = c10.w > 0.0f;
    }
    else
    {
        _1832 = _1826;
    }
    if (_1832)
    {
        minValidD = min(minValidD, d10);
        maxValidD = max(maxValidD, d10);
        if (c10.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d10);
        }
    }
    bool _1850 = d01 < 1.0f;
    bool _1856;
    if (_1850)
    {
        _1856 = c01.w > 0.0f;
    }
    else
    {
        _1856 = _1850;
    }
    if (_1856)
    {
        minValidD = min(minValidD, d01);
        maxValidD = max(maxValidD, d01);
        if (c01.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d01);
        }
    }
    bool _1874 = d11 < 1.0f;
    bool _1880;
    if (_1874)
    {
        _1880 = c11.w > 0.0f;
    }
    else
    {
        _1880 = _1874;
    }
    if (_1880)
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
        int2 param_85 = depthDims;
        int2 param_86 = center + int2(-r, -r);
        float n0 = fetchDepth(param_85, param_86);
        int2 param_87 = depthDims;
        int2 param_88 = center + int2(r, -r);
        float n1 = fetchDepth(param_87, param_88);
        int2 param_89 = depthDims;
        int2 param_90 = center + int2(-r, r);
        float n2 = fetchDepth(param_89, param_90);
        int2 param_91 = depthDims;
        int2 param_92 = center + r.xx;
        float n3 = fetchDepth(param_91, param_92);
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
            bool _2016 = d00 < 1.0f;
            bool _2022;
            if (_2016)
            {
                _2022 = c00.w > 0.0f;
            }
            else
            {
                _2022 = _2016;
            }
            float _2023;
            if (_2022)
            {
                _2023 = w00 * c00.w;
            }
            else
            {
                _2023 = 0.0f;
            }
            float dw00 = _2023;
            bool _2034 = d10 < 1.0f;
            bool _2040;
            if (_2034)
            {
                _2040 = c10.w > 0.0f;
            }
            else
            {
                _2040 = _2034;
            }
            float _2041;
            if (_2040)
            {
                _2041 = w10 * c10.w;
            }
            else
            {
                _2041 = 0.0f;
            }
            float dw10 = _2041;
            bool _2052 = d01 < 1.0f;
            bool _2058;
            if (_2052)
            {
                _2058 = c01.w > 0.0f;
            }
            else
            {
                _2058 = _2052;
            }
            float _2059;
            if (_2058)
            {
                _2059 = w01 * c01.w;
            }
            else
            {
                _2059 = 0.0f;
            }
            float dw01 = _2059;
            bool _2070 = d11 < 1.0f;
            bool _2076;
            if (_2070)
            {
                _2076 = c11.w > 0.0f;
            }
            else
            {
                _2076 = _2070;
            }
            float _2077;
            if (_2076)
            {
                _2077 = w11 * c11.w;
            }
            else
            {
                _2077 = 0.0f;
            }
            float dw11 = _2077;
            float dwSum = ((dw00 + dw10) + dw01) + dw11;
            float _2097;
            if (dwSum > 9.9999997473787516355514526367188e-06f)
            {
                _2097 = ((((d00 * dw00) + (d10 * dw10)) + (d01 * dw01)) + (d11 * dw11)) / dwSum;
            }
            else
            {
                _2097 = minValidD;
            }
            resolvedDepth = _2097;
        }
        else
        {
            float frontCut = minValidD + 0.01568627543747425079345703125f;
            float fW = 0.0f;
            float fD = 0.0f;
            float bW = 0.0f;
            float bD = 0.0f;
            bool _2129 = d00 < 1.0f;
            bool _2135;
            if (_2129)
            {
                _2135 = c00.w > 0.0f;
            }
            else
            {
                _2135 = _2129;
            }
            if (_2135)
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
            bool _2166 = d10 < 1.0f;
            bool _2172;
            if (_2166)
            {
                _2172 = c10.w > 0.0f;
            }
            else
            {
                _2172 = _2166;
            }
            if (_2172)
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
            bool _2203 = d01 < 1.0f;
            bool _2209;
            if (_2203)
            {
                _2209 = c01.w > 0.0f;
            }
            else
            {
                _2209 = _2203;
            }
            if (_2209)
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
            bool _2240 = d11 < 1.0f;
            bool _2246;
            if (_2240)
            {
                _2246 = c11.w > 0.0f;
            }
            else
            {
                _2246 = _2240;
            }
            if (_2246)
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
            float _2282;
            if ((fW >= bW) && (fW > 9.9999997473787516355514526367188e-06f))
            {
                _2282 = fD / fW;
            }
            else
            {
                float _2291;
                if (bW > 9.9999997473787516355514526367188e-06f)
                {
                    _2291 = bD / bW;
                }
                else
                {
                    _2291 = (minCoreD < 1.0f) ? minCoreD : minValidD;
                }
                _2282 = _2291;
            }
            resolvedDepth = _2282;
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
