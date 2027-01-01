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
    float4 ambient_lampAtlas : packoffset(c83);
};

Texture2D<float4> contactMap : register(t1, space2);
SamplerState _contactMap_sampler : register(s1, space2);
Texture2D<float4> voxelMap : register(t0, space2);
SamplerState _voxelMap_sampler : register(s0, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);

static float4 gl_FragCoord;
static float4 depths;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 depths : SV_Target0;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _94;
    if (terrain)
    {
        _94 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _94 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _94;
    float _118;
    if (terrain)
    {
        _118 = key;
    }
    else
    {
        _118 = key - (0.800000011920928955078125f * h);
    }
    float s = _118;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float3 lampDirection(inout float2 p)
{
    if (abs(p.x) > 1.0f)
    {
        p = float2((2.0f * sign(p.x)) - p.x, -p.y);
    }
    if (abs(p.y) > 1.0f)
    {
        p = float2(-p.x, (2.0f * sign(p.y)) - p.y);
    }
    float3 n = float3(p, (abs(p.x) + abs(p.y)) - 1.0f);
    float _905 = n.z;
    float3 _907 = n;
    float3 _914 = n;
    float2 _916 = _914.xy - (((step(0.0f.xx, _907.xy) * 2.0f) - 1.0f.xx) * clamp(_905, 0.0f, 1.0f));
    n.x = _916.x;
    n.y = _916.y;
    return normalize(n);
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

int2 voxelCell(float2 xy, int size)
{
    return clamp(int2(floor(xy * 8.0f)), int2(0, 0), (size - 1).xx);
}

int4 voxelColumn(int2 cell, inout int2 cachedCell, inout int4 cachedBounds)
{
    if (any(bool2(cell.x != cachedCell.x, cell.y != cachedCell.y)))
    {
        cachedBounds = int4((contactMap.Load(int3(cell, 0)) * 255.0f) + 0.5f.xxxx);
        cachedCell = cell;
    }
    return cachedBounds;
}

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int size, float2 lotSz, inout int2 cachedCell, inout int4 cachedBounds)
{
    bool _209 = xy.x < (-0.449999988079071044921875f);
    bool _216;
    if (!_209)
    {
        _216 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _216 = _209;
    }
    bool _227;
    if (!_216)
    {
        _227 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _227 = _216;
    }
    bool _237;
    if (!_227)
    {
        _237 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _237 = _227;
    }
    if (_237)
    {
        return false;
    }
    float2 param = xy;
    int param_1 = size;
    int2 cell = voxelCell(param, param_1);
    int2 delta = abs(cell - cachedCell);
    bool _255 = cachedBounds.x == 0;
    bool _266;
    if (_255)
    {
        _266 = max(delta.x, delta.y) < cachedBounds.y;
    }
    else
    {
        _266 = _255;
    }
    if (_266)
    {
        return false;
    }
    int2 param_2 = cell;
    int2 param_3 = cachedCell;
    int4 param_4 = cachedBounds;
    int4 _277 = voxelColumn(param_2, param_3, param_4);
    cachedCell = param_3;
    cachedBounds = param_4;
    int4 bounds = _277;
    bool _282 = bounds.x == 0;
    bool _296;
    if (!_282)
    {
        _296 = qMinZ > ((float(bounds.x - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _296 = _282;
    }
    if (_296)
    {
        return false;
    }
    bool _302 = bounds.y > 0;
    bool _314;
    if (_302)
    {
        _314 = qMaxZ < ((float(bounds.y - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _314 = _302;
    }
    if (_314)
    {
        return false;
    }
    bool _321 = bounds.z == 0;
    bool _333;
    if (!_321)
    {
        _333 = qMinZ > ((float(bounds.z - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _333 = _321;
    }
    if (_333)
    {
        bool _339 = bounds.w == 0;
        bool _351;
        if (!_339)
        {
            _351 = qMaxZ < ((float(bounds.w - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _351 = _339;
        }
        if (_351)
        {
            return false;
        }
    }
    return true;
}

bool hullNeedsFraction(float4 whole, float lower, float upper)
{
    float4 gap = max(lower.xxxx - (whole + 1.0f.xxxx), whole - upper.xxxx);
    return any(bool4(gap.x <= 0.00390625f.xxxx.x, gap.y <= 0.00390625f.xxxx.y, gap.z <= 0.00390625f.xxxx.z, gap.w <= 0.00390625f.xxxx.w));
}

float sampleHullIntervalSlice(float2 op, float kMin, float kMax, float pad, float kTop, int yOffset, int2 sliceMax, float2 invVSize)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    int2 gi = clamp(i0, int2(0, 0), max((sliceMax - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + float2(1.0f, float(yOffset) + 1.0f)) * invVSize;
    float4 gR = voxelMap.GatherRed(_voxelMap_sampler, gUv) * 255.0f;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    bool _423 = maxR < 0.5f;
    bool _434;
    if (!_423)
    {
        _434 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _434 = _423;
    }
    if (_434)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _445 = (kMin - pad) < (-15.0f);
    bool _465;
    if (!_445)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _465 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _465 = _445;
    }
    if (_465)
    {
        gG = voxelMap.GatherGreen(_voxelMap_sampler, gUv) * 255.0f;
    }
    float4 fCode = (floor(gR + 0.5f.xxxx) * 256.0f) + floor(gG + 0.5f.xxxx);
    float maxFrontCode = max(max(fCode.x, fCode.y), max(fCode.z, fCode.w));
    if (maxFrontCode < ((((kMin - pad) + 16.0f) * 256.0f) - 1.0f))
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    float4 gap = max(max(0.5f.xxxx - gR, (kMin - pad).xxxx - (gR - 14.8999996185302734375f.xxxx)), (gB - 16.1000003814697265625f.xxxx) - (kMax + pad).xxxx);
    if (min(min(gap.x, gap.y), min(gap.z, gap.w)) > 0.0f)
    {
        return 0.0f;
    }
    float2 f = clamp(p - float2(gi), 0.0f.xx, 1.0f.xx);
    float4 gA = 0.0f.xxxx;
    float4 param_3 = floor(gB + 0.5f.xxxx) - 16.0f.xxxx;
    float param_4 = kMax - kTop;
    float param_5 = kMax + pad;
    if (hullNeedsFraction(param_3, param_4, param_5))
    {
        gA = voxelMap.GatherAlpha(_voxelMap_sampler, gUv) * 255.0f;
    }
    float4 bCode = (floor(gB + 0.5f.xxxx) * 256.0f) + floor(gA + 0.5f.xxxx);
    float4 fk = (fCode * 0.00390625f) - 16.0f.xxxx;
    float4 bk = (bCode * 0.00390625f) - 16.0f.xxxx;
    float4 nz = step(0.5f.xxxx, fCode);
    float4 vv = (nz * smoothstep((-pad).xxxx, kTop.xxxx, fk - kMin.xxxx)) * smoothstep((-pad).xxxx, kTop.xxxx, kMax.xxxx - bk);
    return lerp(lerp(vv.w, vv.z, f.x), lerp(vv.x, vv.y, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _677 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _687;
    if (!_677)
    {
        _687 = op0.x >= float(oSize.x);
    }
    else
    {
        _687 = _677;
    }
    bool _696;
    if (!_687)
    {
        _696 = op0.y >= float(halfH);
    }
    else
    {
        _696 = _687;
    }
    if (_696)
    {
        return 0.0f;
    }
    float k0Mid = (qSub.x + qSub.y) + (0.800000011920928955078125f * qSub.z);
    float dk0 = abs((halfStepQ.x + halfStepQ.y) + (0.800000011920928955078125f * halfStepQ.z));
    float2 param = op0;
    float param_1 = k0Mid - dk0;
    float param_2 = k0Mid + dk0;
    float param_3 = pad;
    float param_4 = kTop;
    int param_5 = 0;
    int2 param_6 = sliceMax;
    float2 param_7 = invVSize;
    float in0 = sampleHullIntervalSlice(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
    if (in0 <= 0.004999999888241291046142578125f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - qSub.y, qSub.x, qSub.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _784 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _794;
    if (!_784)
    {
        _794 = op1.x >= float(oSize.x);
    }
    else
    {
        _794 = _784;
    }
    bool _803;
    if (!_794)
    {
        _803 = op1.y >= float(halfH);
    }
    else
    {
        _803 = _794;
    }
    if (_803)
    {
        return 0.0f;
    }
    float k1Mid = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    float dk1 = abs(((-halfStepQ.y) + halfStepQ.x) + (0.800000011920928955078125f * halfStepQ.z));
    float2 param_8 = op1;
    float param_9 = k1Mid - dk1;
    float param_10 = k1Mid + dk1;
    float param_11 = pad;
    float param_12 = kTop;
    int param_13 = halfH;
    int2 param_14 = sliceMax;
    float2 param_15 = invVSize;
    float in1 = sampleHullIntervalSlice(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    return min(in0, in1);
}

void frag_main()
{
    depths = 1000.0f.xxxx;
    float size = ambient_lampAtlas.x;
    int2 cell = int2(gl_FragCoord.xy / size.xx);
    int index = (cell.y * 8) + cell.x;
    float4 lamp = ambient_lamps[index];
    if (lamp.w == 0.0f)
    {
        return;
    }
    float2 param = lamp.xy;
    float param_1 = lamp.z;
    bool param_2 = false;
    float2 param_3 = ambient_frame.xy;
    float3 origin = lotPoint(param, param_1, param_2, param_3);
    bool fire = lamp.w < 0.0f;
    float2 p = ((gl_FragCoord.xy - (float2(cell) * size)) - 1.0f.xx) / (size - 2.0f).xx;
    float2 param_4 = (p * 2.0f) - 1.0f.xx;
    float3 _1006 = lampDirection(param_4);
    float3 dir = _1006;
    float span = ((ambient_lamp.y * (fire ? 1.5f : 1.35000002384185791015625f)) / 44.0f) + 0.300000011920928955078125f;
    uint _1023_dummy_parameter;
    float2 grid = float2(int2(spvTextureSize(heightMap, uint(0), _1023_dummy_parameter)));
    uint _1028_dummy_parameter;
    int2 vs = int2(spvTextureSize(voxelMap, uint(0), _1028_dummy_parameter));
    int2 param_5 = vs;
    int rows = voxelAoRows(param_5);
    int halfH = ((vs.x / 2) + 128) + (256 * rows);
    float margin = float(64 + (256 * rows));
    int2 sliceMax = int2(vs.x - 1, halfH - 1);
    float2 invVS = 1.0f.xx / float2(vs);
    float2 lot = max(ambient_drift.zw, 1.0f.xx);
    uint _1070_dummy_parameter;
    int columns = int2(spvTextureSize(contactMap, uint(0), _1070_dummy_parameter)).x;
    int2 cachedCell = int2(-1, -1);
    int4 bounds = int4(0, 0, 0, 0);
    float rate = max(max(abs(dir.x), abs(dir.y)), 9.9999997473787516355514526367188e-05f);
    float horizontal = length(dir.xy);
    float2 _1094;
    if (horizontal > 9.9999997473787516355514526367188e-05f)
    {
        _1094 = dir.xy * (0.4199999868869781494140625f / horizontal);
    }
    else
    {
        _1094 = float2(0.4199999868869781494140625f, 0.0f);
    }
    float2 radial = _1094;
    float start = fire ? 0.519999980926513671875f : 0.4600000083446502685546875f;
    float r = start;
    float baseStep = max(max(span / 125.0f, 0.0599999986588954925537109375f), ((span - start) / 96.0f) - 0.0456000007688999176025390625f);
    float _1225;
    float3 _1263;
    for (int i = 0; (i < 96) && (r < span); i++)
    {
        float dr = baseStep + (float(i) * 0.000959999975748360157012939453125f);
        float mid = r + (0.5f * dr);
        float3 q = origin + (dir * mid);
        r += dr;
        float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
        bool _1173 = any(bool2(texel.x < 1.0f.xx.x, texel.y < 1.0f.xx.y));
        bool _1183;
        if (!_1173)
        {
            float2 _1180 = grid - 1.0f.xx;
            _1183 = any(bool2(texel.x > _1180.x, texel.y > _1180.y));
        }
        else
        {
            _1183 = _1173;
        }
        if (_1183)
        {
            continue;
        }
        float xy = mid * horizontal;
        bool under = xy < (fire ? 0.449999988079071044921875f : 0.4199999868869781494140625f);
        bool _1210;
        if (under)
        {
            bool _1209;
            if (!fire)
            {
                _1209 = q.z > (origin.z - 0.5f);
            }
            else
            {
                _1209 = fire;
            }
            _1210 = _1209;
        }
        else
        {
            _1210 = under;
        }
        if (_1210)
        {
            continue;
        }
        float fade = smoothstep(0.0f, 0.180000007152557373046875f, mid - start);
        if (!fire)
        {
            if (under)
            {
                _1225 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, xy)) * smoothstep(0.5f, 0.680000007152557373046875f, origin.z - q.z);
            }
            else
            {
                _1225 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, xy);
            }
            fade *= _1225;
        }
        if (fade < 0.125f)
        {
            continue;
        }
        float3 halfQ = dir * (0.5f * dr);
        float dz = abs(halfQ.z);
        if (under)
        {
            _1263 = float3(origin.xy + radial, q.z);
        }
        else
        {
            _1263 = q;
        }
        float3 a = _1263;
        bool _1279 = columns > 1;
        bool _1307;
        if (_1279)
        {
            float2 param_6 = a.xy;
            float param_7 = q.z - dz;
            float param_8 = q.z + dz;
            int param_9 = columns;
            float2 param_10 = lot;
            int2 param_11 = cachedCell;
            int4 param_12 = bounds;
            bool _1303 = voxelColumnOverlap(param_6, param_7, param_8, param_9, param_10, param_11, param_12);
            cachedCell = param_11;
            bounds = param_12;
            _1307 = !_1303;
        }
        else
        {
            _1307 = _1279;
        }
        if (_1307)
        {
            bool _1311 = !under;
            bool _1317;
            if (_1311)
            {
                _1317 = bounds.x == 0;
            }
            else
            {
                _1317 = _1311;
            }
            bool _1329;
            if (_1317)
            {
                float2 param_13 = q.xy;
                int param_14 = columns;
                int2 _1326 = voxelCell(param_13, param_14);
                _1329 = all(bool2(cachedCell.x == _1326.x, cachedCell.y == _1326.y));
            }
            else
            {
                _1329 = _1317;
            }
            bool _1335;
            if (_1329)
            {
                _1335 = bounds.y > 1;
            }
            else
            {
                _1335 = _1329;
            }
            if (_1335)
            {
                r = max(r, mid + ((float(bounds.y - 1) * 0.125f) / rate));
            }
            continue;
        }
        float3 param_15 = a;
        float3 param_16 = halfQ;
        float param_17 = 0.2700000107288360595703125f;
        float param_18 = 0.079000003635883331298828125f;
        int2 param_19 = vs;
        int param_20 = halfH;
        float param_21 = margin;
        int2 param_22 = sliceMax;
        float2 param_23 = lot;
        float2 param_24 = invVS;
        float occ = evalHullInterval3D(param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23, param_24);
        if (occ < 0.125f)
        {
            continue;
        }
        if (under)
        {
            float3 b = float3(origin.xy - radial, q.z);
            bool _1391 = columns > 1;
            bool _1419;
            if (_1391)
            {
                float2 param_25 = b.xy;
                float param_26 = q.z - dz;
                float param_27 = q.z + dz;
                int param_28 = columns;
                float2 param_29 = lot;
                int2 param_30 = cachedCell;
                int4 param_31 = bounds;
                bool _1415 = voxelColumnOverlap(param_25, param_26, param_27, param_28, param_29, param_30, param_31);
                cachedCell = param_30;
                bounds = param_31;
                _1419 = !_1415;
            }
            else
            {
                _1419 = _1391;
            }
            if (_1419)
            {
                continue;
            }
            float3 param_32 = b;
            float3 param_33 = halfQ;
            float param_34 = 0.2700000107288360595703125f;
            float param_35 = 0.079000003635883331298828125f;
            int2 param_36 = vs;
            int param_37 = halfH;
            float param_38 = margin;
            int2 param_39 = sliceMax;
            float2 param_40 = lot;
            float2 param_41 = invVS;
            occ = min(occ, evalHullInterval3D(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39, param_40, param_41));
        }
        float4 thresholds = float4(0.125f, 0.375f, 0.625f, 0.875f);
        depths = min(depths, lerp(1000.0f.xxxx, mid.xxxx, step(thresholds, (fade * occ).xxxx)));
        if (depths.w < 1000.0f)
        {
            break;
        }
    }
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.depths = depths;
    return stage_output;
}
