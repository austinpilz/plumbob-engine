Texture2D<float4> art : register(t0, space2);
SamplerState _art_sampler : register(s0, space2);

static float2 inUV;
static float3 inNormal;
static float4 color;
static float4 inTint;

struct SPIRV_Cross_Input
{
    float2 inUV : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    float3 inNormal : TEXCOORD2;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
};

void frag_main()
{
    if (art.Sample(_art_sampler, inUV).w < 0.00999999977648258209228515625f)
    {
        discard;
    }
    float3 _37;
    if (dot(inNormal, inNormal) > 9.9999999747524270787835121154785e-07f)
    {
        _37 = normalize(inNormal.xzy);
    }
    else
    {
        _37 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _37;
    color = float4(1.0f, (n * 0.5f) + 0.5f.xxx);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    inUV = stage_input.inUV;
    inNormal = stage_input.inNormal;
    inTint = stage_input.inTint;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.color = color;
    return stage_output;
}
