using SimsNative.Plugins;
using Image = SimsSDL.UI.OriginalGameplayOverlay.Image;

namespace SimsSDL.UI;

public static partial class SimsVectorUiKit
{
    internal static Image AppearanceArrow(GameContent content, UIDevice device, string direction, bool sharp)
    {
        const int scale = 4, width = PlumbobUI.ArrowWidth, height = PlumbobUI.ArrowHeight;
        string resource = PlumbobUI.ArrowResource(direction);
        if (!sharp)
        {
            var bitmap = new SimsBitmap(content.Read(resource));
            if (bitmap.Width != width * 4 || bitmap.Height != height)
                throw new ContentError($"Expected four {width} by {height} frames in {resource}");
            return OriginalGameplayOverlay.CreateImage(device, bitmap.Width, bitmap.Height, bitmap.Rgba, magenta: true);
        }

        string key = $"appearance-arrow:{direction}";
        if (Cache.TryGetValue(key, out var saved)) return ToOverlayImage(saved);
        bool right = direction == "right";
        float Coverage(float x, float y)
        {
            if (right) x = 16 - x;
            float dy = Math.Abs(y - 16);
            float front = (1.746f + .8154f * dy - x) * .775f;
            float back = (x - 10.84f - .239f * dy) * .973f;
            return 1 - SmoothStep(-.65f / scale, .65f / scale, Math.Max(front, back));
        }

        return AppearanceStrip(key, width, height, scale, Coverage);
    }

    internal const int AppearanceIconSize = 30;

    private static readonly SelectorFace AppearanceFace = new(AppearanceIconSize, AppearanceIconSize, default,
        default, 0, 0, new(AppearanceIconSize / 2f - 2), default, new(2));
    private static readonly Lazy<Image> RoundRecess = new(() =>
        ToOverlayImage(RenderDeboss(AppearanceIconSize, AppearanceIconSize, AppearanceFace.Distance)));
    internal static Image AppearanceRecess => RoundRecess.Value;

    internal static Image AppearanceButton(string glyph, bool sharp)
    {
        int scale = sharp ? 4 : 1;
        string key = $"appearance-button:{glyph}:{scale}";
        if (Cache.TryGetValue(key, out var saved)) return ToOverlayImage(saved);
        int size = glyph == "Nbhd.hanger" ? 22 : 24;
        var icon = SvgIconRenderer.RenderSingle(glyph, size, size, scale);
        int inset = (AppearanceIconSize - size) * scale / 2;
        Vector2 Sample(int x, int y, bool _)
        {
            x -= inset;
            y -= inset;
            if ((uint)x >= icon.PixelWidth || (uint)y >= icon.PixelHeight) return default;
            return new(icon.Rgba[(y * icon.PixelWidth + x) * 4 + 3] / 255f, 0);
        }

        var result = RenderSelector("round", AppearanceFace, glyph, scale, Sample);
        Cache[key] = result;
        return ToOverlayImage(result);
    }

    internal static Image AppearanceIcon(string glyph, bool sharp)
    {
        int scale = sharp ? 4 : 1;
        string key = $"appearance-icon:{glyph}:{scale}";
        if (Cache.TryGetValue(key, out var saved)) return ToOverlayImage(saved);
        const int size = AppearanceIconSize;
        var icon = SvgIconRenderer.RenderSingle(glyph, size, size, scale);
        float Coverage(float x, float y) => x < 0 || y < 0 ? 0
            : icon.Rgba[((int)(y * scale) * icon.PixelWidth + (int)(x * scale)) * 4 + 3] / 255f;
        return AppearanceStrip(key, size, size, scale, Coverage);
    }

    private static Image AppearanceStrip(string key, int width, int height, int scale, Func<float, float, float> coverage)
    {
        int stride = width * scale * 4;
        var pixels = new byte[stride * height * scale * 4];
        ReadOnlySpan<Vector3> colors = [new(204, 211, 216), new(0, 255, 255), new(255), new(118, 124, 161)];
        for (int py = 0; py < height * scale; py++)
        for (int px = 0; px < width * scale; px++)
        {
            float x = (px + .5f) / scale, y = (py + .5f) / scale;
            float face = coverage(x, y), shifted = coverage(x - 1, y - 1);
            for (int state = 0; state < 4; state++)
            {
                float ink = state == 1 ? shifted : face;
                float alpha = state is 0 or 2 ? ink + shifted * (1 - ink) : ink;
                if (alpha <= 0) continue;
                var rgb = colors[state] * MathF.Sqrt(ink / alpha);
                int i = (py * stride + state * width * scale + px) * 4;
                pixels[i] = Byte(rgb.X);
                pixels[i + 1] = Byte(rgb.Y);
                pixels[i + 2] = Byte(rgb.Z);
                pixels[i + 3] = Byte(255 * alpha);
            }
        }
        var result = new VectorBannerRenderer.RasterImage(stride, height * scale, pixels, new(width * 4, height));
        Cache[key] = result;
        return ToOverlayImage(result);
    }
}
