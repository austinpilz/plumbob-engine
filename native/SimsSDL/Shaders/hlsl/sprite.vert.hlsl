static const float2 _135[6] = { 0.0f.xx, float2(1.0f, 0.0f), float2(0.0f, 1.0f), float2(0.0f, 1.0f), float2(1.0f, 0.0f), 1.0f.xx };

cbuffer Quad : register(b0, space1)
{
    float4 quad_rect : packoffset(c0);
    float4 quad_canvasPadding : packoffset(c1);
    float4 quad_uvRect : packoffset(c2);
    float4 quad_depthInterval : packoffset(c3);
    float4 quad_tint : packoffset(c4);
};


static float4 gl_Position;
static int gl_VertexIndex;
static float2 outUV;
static float4 outTint;
static float4 outDepthInterval;
static float outOpacity;
static float4 outUVRect;

struct SPIRV_Cross_Input
{
    uint gl_VertexIndex : SV_VertexID;
};

struct SPIRV_Cross_Output
{
    float2 outUV : TEXCOORD0;
    nointerpolation float4 outTint : TEXCOORD1;
    nointerpolation float4 outDepthInterval : TEXCOORD2;
    nointerpolation float outOpacity : TEXCOORD3;
    nointerpolation float4 outUVRect : TEXCOORD4;
    float4 gl_Position : SV_Position;
};

float2 spritePosition(float4 rect, float alpha, float4 depthInterval, inout float2 uv)
{
    float2 pixel = rect.xy + (uv * rect.zw);
    if (alpha < 0.0f)
    {
        pixel.x += (((1.0f + alpha) * rect.w) * (1.0f - uv.y));
    }
    else
    {
        bool _90 = depthInterval.x < depthInterval.y;
        bool _97;
        if (_90)
        {
            _97 = depthInterval.z != 0.0f;
        }
        else
        {
            _97 = _90;
        }
        bool _103;
        if (_97)
        {
            _103 = rect.z > 0.0f;
        }
        else
        {
            _103 = _97;
        }
        if (_103)
        {
            float edge = ceil(pixel.x - 0.5f);
            uv.x += ((edge - pixel.x) / rect.z);
            pixel.x = edge;
        }
    }
    return pixel;
}

float4 canvasPosition(float2 pixel, float z)
{
    float2 canvas = quad_canvasPadding.xy;
    return float4(((pixel.x / canvas.x) * 2.0f) - 1.0f, 1.0f - ((pixel.y / canvas.y) * 2.0f), z, 1.0f);
}

void vert_main()
{
    float2 uv = _135[gl_VertexIndex];
    float4 param = quad_rect;
    float param_1 = quad_tint.w;
    float4 param_2 = quad_depthInterval;
    float2 param_3 = uv;
    float2 _159 = spritePosition(param, param_1, param_2, param_3);
    uv = param_3;
    float2 pixel = _159;
    float2 param_4 = pixel;
    float param_5 = 0.0f;
    gl_Position = canvasPosition(param_4, param_5);
    float _175;
    if (quad_canvasPadding.z > 0.0f)
    {
        _175 = 1.0f - uv.x;
    }
    else
    {
        _175 = uv.x;
    }
    float2 source = float2(_175, uv.y);
    outUV = quad_uvRect.xy + (source * quad_uvRect.zw);
    float4 _204;
    if (quad_tint.w < 0.0f)
    {
        _204 = float4(quad_tint.xyz, 1.0f);
    }
    else
    {
        _204 = quad_tint;
    }
    outTint = _204;
    outDepthInterval = quad_depthInterval;
    outOpacity = quad_canvasPadding.w;
    outUVRect = quad_uvRect;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_VertexIndex = int(stage_input.gl_VertexIndex);
    vert_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_Position = gl_Position;
    stage_output.outUV = outUV;
    stage_output.outTint = outTint;
    stage_output.outDepthInterval = outDepthInterval;
    stage_output.outOpacity = outOpacity;
    stage_output.outUVRect = outUVRect;
    return stage_output;
}
