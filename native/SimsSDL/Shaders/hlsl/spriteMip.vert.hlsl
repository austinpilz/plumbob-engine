struct MipSprite
{
    float4 rect;
    float4 dimensions;
    float4 depthInterval;
    float4 tint;
};

static const float2 _156[6] = { 0.0f.xx, float2(1.0f, 0.0f), float2(0.0f, 1.0f), float2(0.0f, 1.0f), float2(1.0f, 0.0f), 1.0f.xx };

cbuffer SpriteMipBatch : register(b0, space1)
{
    float4 batch_canvas : packoffset(c0);
    MipSprite batch_sprites[4] : packoffset(c1);
};


static float4 gl_Position;
static int gl_VertexIndex;
static uint outSlot;
static float4 outRect;
static float4 outTint;
static float4 outDepthInterval;
static float4 outDimensions;

struct SPIRV_Cross_Input
{
    uint gl_VertexIndex : SV_VertexID;
};

struct SPIRV_Cross_Output
{
    float4 outRect : TEXCOORD0;
    nointerpolation float4 outTint : TEXCOORD1;
    nointerpolation float4 outDepthInterval : TEXCOORD2;
    nointerpolation uint outSlot : TEXCOORD3;
    nointerpolation float4 outDimensions : TEXCOORD4;
    float4 gl_Position : SV_Position;
};

float2 spriteRowOrigin(inout float4 rect, float alpha, float row)
{
    if (alpha < 0.0f)
    {
        rect.x += (((1.0f + alpha) * rect.w) * (1.0f - row));
    }
    return rect.xy;
}

float2 spritePosition(float4 rect, float alpha, float4 depthInterval, inout float2 uv)
{
    float4 param = rect;
    float param_1 = alpha;
    float param_2 = uv.y;
    float2 _60 = spriteRowOrigin(param, param_1, param_2);
    float2 pixel = _60 + (uv * rect.zw);
    bool _67 = alpha >= 0.0f;
    bool _75;
    if (_67)
    {
        _75 = depthInterval.x < depthInterval.y;
    }
    else
    {
        _75 = _67;
    }
    bool _82;
    if (_75)
    {
        _82 = depthInterval.z != 0.0f;
    }
    else
    {
        _82 = _75;
    }
    bool _88;
    if (_82)
    {
        _88 = rect.z > 0.0f;
    }
    else
    {
        _88 = _82;
    }
    if (_88)
    {
        float edge = ceil(pixel.x - 0.5f);
        uv.x += ((edge - pixel.x) / rect.z);
        pixel.x = edge;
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
    float2 uv = _156[index % 6u];
    float4 param = sprite.rect;
    float param_1 = sprite.tint.w;
    float4 param_2 = sprite.depthInterval;
    float2 param_3 = uv;
    float2 _175 = spritePosition(param, param_1, param_2, param_3);
    uv = param_3;
    float2 pixel = _175;
    gl_Position = float4(((pixel.x / batch_canvas.x) * 2.0f) - 1.0f, 1.0f - ((pixel.y / batch_canvas.y) * 2.0f), 0.0f, 1.0f);
    float4 param_4 = sprite.rect;
    float param_5 = sprite.tint.w;
    float param_6 = uv.y;
    float2 _210 = spriteRowOrigin(param_4, param_5, param_6);
    outRect = float4(_210, 1.0f.xx / sprite.rect.zw);
    float4 _225;
    if (sprite.tint.w < 0.0f)
    {
        _225 = float4(sprite.tint.xyz, 1.0f);
    }
    else
    {
        _225 = sprite.tint;
    }
    outTint = _225;
    outDepthInterval = sprite.depthInterval;
    outDimensions = sprite.dimensions;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_VertexIndex = int(stage_input.gl_VertexIndex);
    vert_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_Position = gl_Position;
    stage_output.outSlot = outSlot;
    stage_output.outRect = outRect;
    stage_output.outTint = outTint;
    stage_output.outDepthInterval = outDepthInterval;
    stage_output.outDimensions = outDimensions;
    return stage_output;
}
