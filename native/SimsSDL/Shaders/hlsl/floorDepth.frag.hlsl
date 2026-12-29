Texture2D<float4> drawnDepth : register(t0, space2);
SamplerState _drawnDepth_sampler : register(s0, space2);

static float4 gl_FragCoord;
static float3 inNormal;
static float2 inUV;
static float4 inTint;
static float inTextureOnly;
static float3 inSunDir;

struct SPIRV_Cross_Input
{
    float2 inUV : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    float3 inNormal : TEXCOORD2;
    nointerpolation float inTextureOnly : TEXCOORD3;
    nointerpolation float3 inSunDir : TEXCOORD4;
    float4 gl_FragCoord : SV_Position;
};

void frag_main()
{
    float floorBias = inNormal.x;
    if (abs((drawnDepth.Load(int3(int2(gl_FragCoord.xy), 0)).x - gl_FragCoord.z) - floorBias) > 9.9999997473787516355514526367188e-06f)
    {
        discard;
    }
}

void main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inNormal = stage_input.inNormal;
    inUV = stage_input.inUV;
    inTint = stage_input.inTint;
    inTextureOnly = stage_input.inTextureOnly;
    inSunDir = stage_input.inSunDir;
    frag_main();
}
