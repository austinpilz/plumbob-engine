Texture2D<float4> art : register(t0, space2);
SamplerState _art_sampler : register(s0, space2);
Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);

static float4 gl_FragCoord;
static float gl_FragDepth;
static float4 inDepthInterval;
static float inUseScreenRect;
static float4 inSurfaceRect;
static float2 interpolatedUV;
static float4 color;
static float4 inTint;

struct SPIRV_Cross_Input
{
    float2 interpolatedUV : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    nointerpolation float4 inDepthInterval : TEXCOORD2;
    nointerpolation float inUseScreenRect : TEXCOORD3;
    nointerpolation float4 inSurfaceRect : TEXCOORD4;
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
    return art.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0));
}

float fetchDepth(int2 dims, int2 c)
{
    return depthMap.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0)).x;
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
    bool _259 = dAB >= 0.2199999988079071044921875f;
    bool _268;
    if (!_259)
    {
        _268 = (dAB * 2.0f) >= minDK;
    }
    else
    {
        _268 = _259;
    }
    if (_268 || (minDK <= 0.07999999821186065673828125f))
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
    bool _303 = M.w > (K.w + 0.25f);
    bool _312;
    if (_303)
    {
        _312 = O.w < (M.w - 0.25f);
    }
    else
    {
        _312 = _303;
    }
    if (_312)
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
        bool _350 = dKS < 0.23999999463558197021484375f;
        bool _358;
        if (_350)
        {
            _358 = (dKS * 1.7999999523162841796875f) < minDK;
        }
        else
        {
            _358 = _350;
        }
        return _358;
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
    float4 _817;
    if (shaped.w > 0.0199999995529651641845703125f)
    {
        _817 = shaped;
    }
    else
    {
        bool4 _828 = (bilinear.w > 0.0199999995529651641845703125f).xxxx;
        _817 = float4(_828.x ? bilinear.x : spread.x, _828.y ? bilinear.y : spread.y, _828.z ? bilinear.z : spread.z, _828.w ? bilinear.w : spread.w);
    }
    float4 source = _817;
    float4 _835;
    if (source.w > 9.9999997473787516355514526367188e-05f)
    {
        _835 = float4((source.xyz / source.w.xxx) * coverage, coverage);
    }
    else
    {
        _835 = 0.0f.xxxx;
    }
    float4 rebuilt = _835;
    return lerp(shaped, rebuilt, magnify.xxxx);
}

void frag_main()
{
    uint _881_dummy_parameter;
    int2 artDims = int2(spvTextureSize(art, uint(0), _881_dummy_parameter));
    uint _885_dummy_parameter;
    int2 depthDims = int2(spvTextureSize(depthMap, uint(0), _885_dummy_parameter));
    float2 texSize = float2(artDims);
    float2 _893;
    if (inUseScreenRect > 0.5f)
    {
        float2 param = inSurfaceRect.xy;
        float2 param_1 = abs(inSurfaceRect.zw);
        bool param_2 = inSurfaceRect.z < 0.0f;
        _893 = spriteScreenUV(param, param_1, param_2);
    }
    else
    {
        _893 = interpolatedUV;
    }
    float2 inUV = _893;
    float2 halfTexel = 0.5f.xx / texSize;
    float2 clampedUV = clamp(inUV, halfTexel, 1.0f.xx - halfTexel);
    float2 texel = clampedUV * texSize;
    float2 dx = ddx(inUV);
    float2 dy = ddy(inUV);
    float2 fw = max((abs(dx) + abs(dy)) * texSize, 9.9999997473787516355514526367188e-05f.xx);
    if (inUseScreenRect > 0.5f)
    {
        fw = max(texSize * abs(inSurfaceRect.zw), 9.9999997473787516355514526367188e-05f.xx);
    }
    float _959;
    if (inDepthInterval.z < 0.0f)
    {
        _959 = -inDepthInterval.z;
    }
    else
    {
        float _969;
        if (inDepthInterval.z > 1.0f)
        {
            _969 = inDepthInterval.z - 1.0f;
        }
        else
        {
            _969 = inDepthInterval.z;
        }
        _959 = _969;
    }
    float cutoff = _959;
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
            float _1036;
            if (inDepthInterval.z < 0.0f)
            {
                _1036 = min(0.5f, cutoff);
            }
            else
            {
                _1036 = 0.0039215688593685626983642578125f;
            }
            float rawLow = _1036;
            float _1048;
            if (inDepthInterval.z > 1.0f)
            {
                _1048 = min(0.5f, cutoff);
            }
            else
            {
                _1048 = cutoff;
            }
            float rawHigh = _1048;
            bool _1059 = raw.w >= rawHigh;
            bool _1067;
            if (!_1059)
            {
                _1067 = raw.w < rawLow;
            }
            else
            {
                _1067 = _1059;
            }
            if (_1067)
            {
                discard;
            }
            float stepBias = max(1.9999999949504854157567024230957e-06f, (0.25f * abs(inDepthInterval.y - inDepthInterval.x)) / 254.0f);
            color = inTint;
            gl_FragDepth = max(0.0f, max(0.0f, lerp(inDepthInterval.x, inDepthInterval.y, (d * 255.0f) / 254.0f) - stepBias) - 9.9999997473787516355514526367188e-06f);
            return;
        }
        if (raw.w < cutoff)
        {
            discard;
        }
        float _1113 = raw.w;
        float4 _1115 = raw;
        float3 _1118 = _1115.xyz / max(_1113, 9.9999997473787516355514526367188e-05f).xxx;
        raw.x = _1118.x;
        raw.y = _1118.y;
        raw.z = _1118.z;
        raw.w = 1.0f;
        color = inTint;
        gl_FragDepth = max(0.0f, lerp(inDepthInterval.x, inDepthInterval.y, (d * 255.0f) / 254.0f) - 9.9999997473787516355514526367188e-06f);
        return;
    }
    float2 p = texel - 0.5f.xx;
    int2 i0 = int2(floor(p));
    float2 f = p - float2(i0);
    bool minified = max(fw.x, fw.y) > 1.0499999523162841796875f;
    bool isEdgePass = inDepthInterval.w > 1.5f;
    bool _1170;
    if (isEdgePass)
    {
        _1170 = inDepthInterval.z < 0.0f;
    }
    else
    {
        _1170 = isEdgePass;
    }
    bool depthFringe = _1170;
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
        bool _1307 = isEdgePass && (maxTapA >= cutoff);
        bool _1313;
        if (_1307)
        {
            _1313 = depthFringe || opaque;
        }
        else
        {
            _1313 = _1307;
        }
        if (_1313)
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
        bool _1681;
        if (opaque)
        {
            _1681 = max(fw.x, fw.y) < 1.0f;
        }
        else
        {
            _1681 = opaque;
        }
        float4 _1682;
        if (_1681)
        {
            float2 param_67 = f;
            float2 param_68 = fw;
            float4 param_69 = c00;
            float4 param_70 = c10;
            float4 param_71 = c01;
            float4 param_72 = c11;
            _1682 = magnifiedSpriteColor(param_67, param_68, param_69, param_70, param_71, param_72);
        }
        else
        {
            _1682 = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        }
        sampled = _1682;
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
    float _1744;
    if (minified || (maxTapA >= cutoff))
    {
        _1744 = min(cutoff, 0.4900000095367431640625f);
    }
    else
    {
        _1744 = cutoff;
    }
    float coreCutoff = _1744;
    bool _1760;
    if (minified)
    {
        _1760 = sampled.w < coreCutoff;
    }
    else
    {
        _1760 = minified;
    }
    if (_1760)
    {
        float4 centre = (((c00 * w00) + (c10 * w10)) + (c01 * w01)) + (c11 * w11);
        if (centre.w >= coreCutoff)
        {
            sampled = centre;
        }
    }
    if (isEdgePass)
    {
        float _1791;
        if (depthFringe)
        {
            _1791 = min(0.5f, coreCutoff);
        }
        else
        {
            _1791 = 0.0039215688593685626983642578125f;
        }
        float bandLow = _1791;
        float _1802;
        if (inDepthInterval.z > 1.0f)
        {
            _1802 = min(0.5f, coreCutoff);
        }
        else
        {
            _1802 = coreCutoff;
        }
        float bandHigh = _1802;
        bool _1813 = sampled.w >= bandHigh;
        bool _1821;
        if (!_1813)
        {
            _1821 = sampled.w < bandLow;
        }
        else
        {
            _1821 = _1813;
        }
        if (_1821)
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
    bool _1876 = d00 < 1.0f;
    bool _1882;
    if (_1876)
    {
        _1882 = c00.w > 0.0f;
    }
    else
    {
        _1882 = _1876;
    }
    if (_1882)
    {
        minValidD = min(minValidD, d00);
        maxValidD = max(maxValidD, d00);
        if (c00.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d00);
        }
    }
    bool _1900 = d10 < 1.0f;
    bool _1906;
    if (_1900)
    {
        _1906 = c10.w > 0.0f;
    }
    else
    {
        _1906 = _1900;
    }
    if (_1906)
    {
        minValidD = min(minValidD, d10);
        maxValidD = max(maxValidD, d10);
        if (c10.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d10);
        }
    }
    bool _1924 = d01 < 1.0f;
    bool _1930;
    if (_1924)
    {
        _1930 = c01.w > 0.0f;
    }
    else
    {
        _1930 = _1924;
    }
    if (_1930)
    {
        minValidD = min(minValidD, d01);
        maxValidD = max(maxValidD, d01);
        if (c01.w >= 0.5f)
        {
            minCoreD = min(minCoreD, d01);
        }
    }
    bool _1948 = d11 < 1.0f;
    bool _1954;
    if (_1948)
    {
        _1954 = c11.w > 0.0f;
    }
    else
    {
        _1954 = _1948;
    }
    if (_1954)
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
            bool _2090 = d00 < 1.0f;
            bool _2096;
            if (_2090)
            {
                _2096 = c00.w > 0.0f;
            }
            else
            {
                _2096 = _2090;
            }
            float _2097;
            if (_2096)
            {
                _2097 = w00 * c00.w;
            }
            else
            {
                _2097 = 0.0f;
            }
            float dw00 = _2097;
            bool _2108 = d10 < 1.0f;
            bool _2114;
            if (_2108)
            {
                _2114 = c10.w > 0.0f;
            }
            else
            {
                _2114 = _2108;
            }
            float _2115;
            if (_2114)
            {
                _2115 = w10 * c10.w;
            }
            else
            {
                _2115 = 0.0f;
            }
            float dw10 = _2115;
            bool _2126 = d01 < 1.0f;
            bool _2132;
            if (_2126)
            {
                _2132 = c01.w > 0.0f;
            }
            else
            {
                _2132 = _2126;
            }
            float _2133;
            if (_2132)
            {
                _2133 = w01 * c01.w;
            }
            else
            {
                _2133 = 0.0f;
            }
            float dw01 = _2133;
            bool _2144 = d11 < 1.0f;
            bool _2150;
            if (_2144)
            {
                _2150 = c11.w > 0.0f;
            }
            else
            {
                _2150 = _2144;
            }
            float _2151;
            if (_2150)
            {
                _2151 = w11 * c11.w;
            }
            else
            {
                _2151 = 0.0f;
            }
            float dw11 = _2151;
            float dwSum = ((dw00 + dw10) + dw01) + dw11;
            float _2170;
            if (dwSum > 9.9999997473787516355514526367188e-06f)
            {
                _2170 = ((((d00 * dw00) + (d10 * dw10)) + (d01 * dw01)) + (d11 * dw11)) / dwSum;
            }
            else
            {
                _2170 = minValidD;
            }
            resolvedDepth = _2170;
        }
        else
        {
            float frontCut = minValidD + 0.01568627543747425079345703125f;
            float fW = 0.0f;
            float fD = 0.0f;
            float bW = 0.0f;
            float bD = 0.0f;
            bool _2202 = d00 < 1.0f;
            bool _2208;
            if (_2202)
            {
                _2208 = c00.w > 0.0f;
            }
            else
            {
                _2208 = _2202;
            }
            if (_2208)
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
            bool _2239 = d10 < 1.0f;
            bool _2245;
            if (_2239)
            {
                _2245 = c10.w > 0.0f;
            }
            else
            {
                _2245 = _2239;
            }
            if (_2245)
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
            bool _2276 = d01 < 1.0f;
            bool _2282;
            if (_2276)
            {
                _2282 = c01.w > 0.0f;
            }
            else
            {
                _2282 = _2276;
            }
            if (_2282)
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
            bool _2313 = d11 < 1.0f;
            bool _2319;
            if (_2313)
            {
                _2319 = c11.w > 0.0f;
            }
            else
            {
                _2319 = _2313;
            }
            if (_2319)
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
            float _2355;
            if ((fW >= bW) && (fW > 9.9999997473787516355514526367188e-06f))
            {
                _2355 = fD / fW;
            }
            else
            {
                float _2364;
                if (bW > 9.9999997473787516355514526367188e-06f)
                {
                    _2364 = bD / bW;
                }
                else
                {
                    _2364 = (minCoreD < 1.0f) ? minCoreD : minValidD;
                }
                _2355 = _2364;
            }
            resolvedDepth = _2355;
        }
    }
    float fragZ = lerp(inDepthInterval.x, inDepthInterval.y, (resolvedDepth * 255.0f) / 254.0f);
    if (isEdgePass)
    {
        float stepBias_1 = max(1.9999999949504854157567024230957e-06f, (0.25f * abs(inDepthInterval.y - inDepthInterval.x)) / 254.0f);
        fragZ = max(0.0f, fragZ - stepBias_1);
    }
    color = inTint;
    gl_FragDepth = max(0.0f, fragZ - 9.9999997473787516355514526367188e-06f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inDepthInterval = stage_input.inDepthInterval;
    inUseScreenRect = stage_input.inUseScreenRect;
    inSurfaceRect = stage_input.inSurfaceRect;
    interpolatedUV = stage_input.interpolatedUV;
    inTint = stage_input.inTint;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    stage_output.color = color;
    return stage_output;
}
