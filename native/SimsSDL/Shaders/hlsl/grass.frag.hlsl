Texture2D<float4> lightMap : register(t0, space2);
SamplerState _lightMap_sampler : register(s0, space2);

static float4 gl_FragCoord;
static float4 inProfile;
static float4 inColor;
static float2 inRoot;
static float4 color;

struct SPIRV_Cross_Input
{
    float4 inColor : TEXCOORD0;
    float4 inProfile : TEXCOORD1;
    nointerpolation float2 inRoot : TEXCOORD2;
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

void frag_main()
{
    float t = inProfile.y;
    if (t >= 1.0f)
    {
        discard;
    }
    float x = abs(inProfile.x + ((inProfile.z * t) * (1.0f - t)));
    float scale = abs(inProfile.w);
    float aa = max(0.4799999892711639404296875f / scale, 0.070000000298023223876953125f);
    float _54;
    if (inProfile.w > 0.0f)
    {
        _54 = lerp(0.3400000035762786865234375f, 0.100000001490116119384765625f, t * t);
    }
    else
    {
        _54 = 0.25f;
    }
    float width = _54;
    width *= inColor.w;
    float coverage = 1.0f - smoothstep(width - aa, width + aa, x);
    coverage *= clamp((1.0f - t) * 32.0f, 0.0f, 1.0f);
    if (coverage <= 0.004999999888241291046142578125f)
    {
        discard;
    }
    float3 light = 1.0f.xxx;
    uint _109_dummy_parameter;
    int2 size = int2(spvTextureSize(lightMap, uint(0), _109_dummy_parameter));
    if (size.x > 1)
    {
        int2 root = clamp(int2(inRoot * float2(size)), int2(0, 0), size - int2(1, 1));
        float4 sampleLight = lightMap.Load(int3(root, 0));
        if (sampleLight.w != 1.0f)
        {
            sampleLight = lightMap.Load(int3(int2(gl_FragCoord.xy), 0));
            if (sampleLight.w != 1.0f)
            {
                discard;
            }
        }
        light = sampleLight.xyz * 2.0f;
    }
    color = float4(inColor.xyz * light, 1.0f) * coverage;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inProfile = stage_input.inProfile;
    inColor = stage_input.inColor;
    inRoot = stage_input.inRoot;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.color = color;
    return stage_output;
}
