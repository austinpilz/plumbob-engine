using SimsSimulation;

namespace SimsSDL.UI;

public static partial class SimsVectorUiKit
{
    private static readonly Dictionary<string, Lazy<UITexture>> OverheadFrames = BuildOverheadFrames();

    internal static UITexture? OverheadIcon(string file) => OverheadFrames.GetValueOrDefault(file)?.Value;

    private static Dictionary<string, Lazy<UITexture>> BuildOverheadFrames()
    {
        var frames = new Dictionary<string, Lazy<UITexture>>(StringComparer.Ordinal);
        void Register(int id, int step, Lazy<UITexture> image)
        {
            for (int scale = 2; scale <= 3; scale++)
                frames[$"runtime-slot-{id}-{SceneExporter.RuntimeSlotSpriteFrame(scale, step)}.rgba"] = image;
        }

        Register(100, 0, new(() => ToTexture(SvgIconRenderer.RenderSingle("Overhead.thought", 64, 64))));
        Register(102, 0, new(() => ToTexture(SvgIconRenderer.RenderSingle("Overhead.speech", 64, 61))));
        foreach (bool gain in new[] { true, false })
        foreach (int phase in new[] { 0, 1, 2 })
        {
            var single = new Lazy<UITexture>(() => Friendship(gain, false, phase));
            int twice = gain ? 615 : 618;
            Register(gain ? 616 : 617, phase, single);
            Register(twice, phase, single);
            Register(twice, phase + 3, new(() => Friendship(gain, true, phase)));
        }
        return frames;
    }

    private static UITexture Friendship(bool gain, bool twice, int phase)
    {
        const int scale = 4, width = 64 * scale, height = 42 * scale;
        var pixels = new byte[width * height * 4];
        var people = SvgIconRenderer.RenderSingle("CPanel.relationship", 26, 28, scale);
        ReadOnlySpan<int> colors = gain ? [0x005229, 0x00bd21, 0x21ff00] : [0x940000, 0xc60000, 0xff0000];
        const int navy = 0x000052;
        for (int row = 0; row < people.PixelHeight; row++)
        for (int col = 0; col < width; col++)
        {
            float x = (col + .5f) / scale, y = (row + .5f) / scale;
            int dest = (row * width + (gain ? col : width - 1 - col)) * 4;
            if (x >= 7 && x < 33)
            {
                float edge = SdRoundedBox4(x, y, 20, 14, 13, 14, 2, 2, 2, 2);
                if (edge >= 0) continue;
                int source = (row * people.PixelWidth + col - 7 * scale) * 4;
                byte ink = people.Rgba[source + 3];
                pixels[dest + 1] = edge > -1 ? (byte)204 : edge > -1.8f ? (byte)112 : ink;
                pixels[dest + 2] = edge > -1 ? (byte)225 : edge > -1.8f ? (byte)154 : (byte)(82 + ink * 173 / 255);
                pixels[dest + 3] = 255;
                continue;
            }

            float dx = MathF.Abs(x - (twice && x >= 48.5f ? 55.5f : 41.5f));
            float dy = MathF.Abs(y - 13.5f);
            float edgeSign = MathF.Max(dx - 6.5f, dy - 2.5f);
            if (gain) edgeSign = MathF.Min(edgeSign, MathF.Max(dy - 6.5f, dx - 2.5f));
            if (edgeSign >= 0) continue;
            int color = edgeSign > -1 ? navy : colors[phase];
            pixels[dest] = (byte)(color >> 16);
            pixels[dest + 1] = (byte)(color >> 8);
            pixels[dest + 2] = (byte)color;
            pixels[dest + 3] = 255;
        }
        return ToTexture(new(width, height, pixels, new(64, 42)));
    }
}
