namespace SimsSimulation;

internal static class SceneDepth
{
    private const float HalfStep = 1f / 97.97959f;
    // Perpendicular walls meet 49 depth codes apart. Leave room for float interpolation so the front wall wins the tie.
    private const float WallHalfStep = 0.9999f / (2f * 49f);

    // Upper floors must hide the story below. Raised ground floors can clear the full near-zoom wall depth ramp.
    public const float FloorBias = 0.0005f;
    public const float RaisedFloorBias = 0.00065f;

    // At a shared edge the wall ramp trails the plane by up to eight codes. Allow for depth quantization at far zoom.
    public const float UpperWallInset = 10f * (2f * WallHalfStep) * 0.003f;

    public static float Project(float x, float y, float height) =>
        Math.Clamp(0.62f - (x + y + height * 0.81649658f) * 0.003f, 0.001f, 0.999f);

    public static (float Near, float Far) Sprite(float x, float y, float height) =>
        SpriteRange(x, y, height, HalfStep);

    public static (float Near, float Far) Wall(float x, float y, float height, bool lowered) =>
        SpriteRange(x, y, height, lowered ? HalfStep : WallHalfStep);

    private static (float Near, float Far) SpriteRange(float x, float y, float height, float step) =>
        (Project(x + 0.5f + 200.5f * step, y + 0.5f + 200.5f * step, height),
         Project(x + 0.5f - 53.5f * step, y + 0.5f - 53.5f * step, height));
}
