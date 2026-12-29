namespace SimsSimulation;

internal static class PacifierIcon
{
    public const ushort Id = 16877;
    public static readonly byte[] Sprite = BalloonIcon.Encode(3, -10, Pixel);

    private static int Pixel(int column, int row, int scale, int frame)
    {
        var x = column + scale * .5f - 25;
        var y = row + scale * .5f - 13;
        var u = .866f * x + .5f * y;
        var v = .866f * y - .5f * x;
        var stroke = Math.Max(1, .68f * scale);
        const int ink = 0xd9, white = 0x00, cream = 0x59, peach = 0x2d, amber = 0x38, gold = 0x65, lemon = 0x70;
        const int navy = 0xbb, blue = 0xaa, aqua = 0xac, sky = 0xb8;
        static float Radius(float x, float y) => MathF.Sqrt(x * x + y * y);
        var color = -1;
        var tip = Math.Min(Radius(u, v + 9.2f) - 4.4f, Math.Max(Math.Abs(u) - 3.2f, Math.Abs(v + 5.5f) - 4));
        if (tip <= 0) color = tip > -stroke ? ink : u > 1 ? peach : v < -10 && u < 0 ? white : cream;
        var shield = Radius(u / 16, v / 6.2f);
        if (shield <= 1)
        {
            color = shield > 1 - stroke / 6.5f ? ink : v > 2.3f ? navy : v > .6f ? blue :
                shield > .67f && v < -.8f ? white : v < -1.6f ? sky : aqua;
            if (Radius(Math.Abs(u) - 10, v + .6f) < 1.4f) color = ink;
        }
        var ring = Radius(x + 6.2f, y - 9.4f);
        if (ring is >= 4.4f and <= 9.4f)
            color = ring < 4.4f + stroke || ring > 9.4f - stroke ? ink :
                x + y > 6 ? amber : x + y < 0 ? lemon : gold;
        var button = Radius(u, v - 3.5f);
        if (button < 4.9f)
            color = button > 4.9f - stroke ? ink : v > 5 ? navy : u < -.5f && v < 3.5f ? white : sky;
        return color;
    }
}
