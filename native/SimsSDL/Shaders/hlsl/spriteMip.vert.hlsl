struct MipSprite
{
    float4 rect;
    float4 dimensions;
    float4 depthInterval;
    float4 tint;
};

static const float2 _137[6] = { 0.0f.xx, float2(1.0f, 0.0f), float2(0.0f, 1.0f), float2(0.0f, 1.0f), float2(1.0f, 0.0f), 1.0f.xx };

cbuffer SpriteMipBatch : register(b0, space1)
{
    float4 batch_canvas : packoffset(c0);
    MipSprite batch_sprites[4] : packoffset(c1);
};


static float4 gl_Position;
static int gl_VertexIndex;
static uint outSlot;
static float2 outUV;
static float4 outTint;
static float4 outDepthInterval;
static float4 outDimensions;

struct SPIRV_Cross_Input
{
    uint gl_VertexIndex : SV_VertexID;
};

struct SPIRV_Cross_Output
{
    float2 outUV : TEXCOORD0;
    nointerpolation float4 outTint : TEXCOORD1;
    nointerpolation float4 outDepthInterval : TEXCOORD2;
    nointerpolation uint outSlot : TEXCOORD3;
    nointerpolation float4 outDimensions : TEXCOORD4;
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
        bool _56 = depthInterval.x < depthInterval.y;
        bool _63;
        if (_56)
        {
            _63 = depthInterval.z != 0.0f;
        }
        else
        {
            _63 = _56;
        }
        bool _69;
        if (_63)
        {
            _69 = rect.z > 0.0f;
        }
        else
        {
            _69 = _63;
        }
        if (_69)
        {
            float edge = ceil(pixel.x - 0.5f);
            uv.x += ((edge - pixel.x) / rect.z);
            pixel.x = edge;
        }
    }
    return pixel;
}

void vert_main()
{
    uint index = uint(gl_VertexIndex);
    outSlot = index / 6u;
    MipSprite sprite;
    sprite.rect = batch_sprites[outSlot].rect;
    sprite.dimensions = batch_sprites[outSlot].dimensions;
    sprite.depthInterval = batch_sprites[outSlot].depthInterval;
    sprite.tint = batch_sprites[outSlot].tint;
    float2 uv = _137[index % 6u];
    float4 param = sprite.rect;
    float param_1 = sprite.tint.w;
    float4 param_2 = sprite.depthInterval;
    float2 param_3 = uv;
    float2 _156 = spritePosition(param, param_1, param_2, param_3);
    uv = param_3;
    float2 pixel = _156;
    gl_Position = float4(((pixel.x / batch_canvas.x) * 2.0f) - 1.0f, 1.0f - ((pixel.y / batch_canvas.y) * 2.0f), 0.0f, 1.0f);
    float _186;
    if (sprite.dimensions.x < 0.0f)
    {
        _186 = 1.0f - uv.x;
    }
    else
    {
        _186 = uv.x;
    }
    outUV = float2(_186, uv.y);
    float4 _203;
    if (sprite.tint.w < 0.0f)
    {
        _203 = float4(sprite.tint.xyz, 1.0f);
    }
    else
    {
        _203 = sprite.tint;
    }
    outTint = _203;
    outDepthInterval = sprite.depthInterval;
    outDimensions = abs(sprite.dimensions);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_VertexIndex = int(stage_input.gl_VertexIndex);
    vert_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_Position = gl_Position;
    stage_output.outSlot = outSlot;
    stage_output.outUV = outUV;
    stage_output.outTint = outTint;
    stage_output.outDepthInterval = outDepthInterval;
    stage_output.outDimensions = outDimensions;
    return stage_output;
}
