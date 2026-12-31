using System.Buffers.Binary;
using System.Numerics;
using SimsSDL;
using SimsSDL.Core;
using SimsSDL.UI;

namespace SimsEngine.Tests.Online;

/// <summary>Draws interface parts without a graphics card or the game's files, so layouts can be checked and looked at.</summary>
internal sealed class TestScreen(int width, int height, float scale)
{
    private readonly float[] pixels = Fill(width, height);
    internal static SimsBitmapFont Font { get; } = MakeFont();

    // A checkerboard of light and dark, the worst thing to read text on.
    private static float[] Fill(int width, int height)
    {
        var result = new float[width * height * 3];
        for (var y = 0; y < height; y++)
            for (var x = 0; x < width; x++)
            {
                var light = ((x / 40 + y / 40) & 1) == 0;
                (result[(y * width + x) * 3], result[(y * width + x) * 3 + 1], result[(y * width + x) * 3 + 2]) = light ? (235, 240, 245) : (70, 120, 60);
            }
        return result;
    }

    internal void Draw(IEnumerable<OriginalGameplayOverlay.Part> parts)
    {
        foreach (var part in parts)
        {
            var texture = part.Image.Texture;
            double left = part.Rect.X * scale, top = part.Rect.Y * scale, right = part.Rect.MaxX * scale, bottom = part.Rect.MaxY * scale;
            for (var y = Math.Max(0, (int)Math.Round(top)); y < Math.Min(height, (int)Math.Round(bottom)); y++)
                for (var x = Math.Max(0, (int)Math.Round(left)); x < Math.Min(width, (int)Math.Round(right)); x++)
                {
                    var u = (part.UV.X + part.UV.Z * (x + 0.5 - left) / (right - left)) * texture.Width - 0.5;
                    var v = (part.UV.Y + part.UV.W * (y + 0.5 - top) / (bottom - top)) * texture.Height - 0.5;
                    var color = Sample(texture, u, v) * part.Opacity;
                    var at = (y * width + x) * 3;
                    var keep = 1 - color.W / 255;
                    pixels[at] = pixels[at] * keep + color.X;
                    pixels[at + 1] = pixels[at + 1] * keep + color.Y;
                    pixels[at + 2] = pixels[at + 2] * keep + color.Z;
                }
        }
    }

    // Averages the texels behind one pixel. Text is drawn four times larger than it's shown.
    private static Vector4 Sample(UITexture texture, double u, double v)
    {
        Vector4 At(int x, int y)
        {
            var index = (Math.Clamp(y, 0, texture.Height - 1) * texture.Width + Math.Clamp(x, 0, texture.Width - 1)) * 4;
            return new(texture.Pixels[index], texture.Pixels[index + 1], texture.Pixels[index + 2], texture.Pixels[index + 3]);
        }
        var sum = Vector4.Zero;
        for (var dy = -1; dy <= 2; dy++)
            for (var dx = -1; dx <= 2; dx++) sum += At((int)Math.Floor(u) + dx, (int)Math.Floor(v) + dy);
        return sum / 16;
    }

    internal void Save(string name)
    {
        if (Environment.GetEnvironmentVariable("TOWN_UI_SHOTS") is not { Length: > 0 } folder) return;
        Directory.CreateDirectory(folder);
        using var file = File.Create(Path.Combine(folder, name + ".ppm"));
        file.Write(System.Text.Encoding.ASCII.GetBytes($"P6 {width} {height} 255\n"));
        file.Write(pixels.Select(value => (byte)Math.Clamp(value, 0, 255)).ToArray());
    }

    // The game's fonts can't be shipped with the tests. This one has plain blocks the size of letters.
    private static SimsBitmapFont MakeFont()
    {
        const string narrow = "iIl.,:;'!|()[]1 ", wide = "mwMW@%";
        var glyphs = Enumerable.Range(33, 94).Append(160).Concat(Enumerable.Range(161, 95)).Select(code => (Code: code,
            Width: narrow.Contains((char)code) ? 3 : wide.Contains((char)code) ? 9 : char.IsUpper((char)code) ? 7 : 6)).ToArray();
        const int glyphHeight = 11, atlasHeight = 12;
        var atlasWidth = glyphs.Sum(glyph => glyph.Width) + 1 & ~1;
        var table = 32;
        var atlas = table + glyphs.Length * 11;
        var data = new byte[atlas + 16 + atlasWidth * atlasHeight / 2];
        "FNTF"u8.CopyTo(data);
        BinaryPrimitives.WriteInt32LittleEndian(data.AsSpan(4), data.Length);
        BinaryPrimitives.WriteUInt16LittleEndian(data.AsSpan(8), 101);
        BinaryPrimitives.WriteUInt16LittleEndian(data.AsSpan(10), (ushort)glyphs.Length);
        BinaryPrimitives.WriteInt32LittleEndian(data.AsSpan(20), table);
        BinaryPrimitives.WriteInt32LittleEndian(data.AsSpan(28), atlas);
        BinaryPrimitives.WriteInt32LittleEndian(data.AsSpan(atlas), 0x7A);
        BinaryPrimitives.WriteUInt16LittleEndian(data.AsSpan(atlas + 4), (ushort)atlasWidth);
        BinaryPrimitives.WriteUInt16LittleEndian(data.AsSpan(atlas + 6), atlasHeight);
        var left = 0;
        for (var index = 0; index < glyphs.Length; index++)
        {
            var (code, glyphWidth) = glyphs[index];
            var record = data.AsSpan(table + index * 11);
            BinaryPrimitives.WriteUInt16LittleEndian(record, (ushort)code);
            record[2] = (byte)glyphWidth;
            record[3] = glyphHeight;
            BinaryPrimitives.WriteUInt16LittleEndian(record[4..], (ushort)left);
            record[9] = 0;
            for (var y = 1; y < 9; y++)
                for (var x = left; x < left + glyphWidth - 1; x++)
                {
                    var pixel = y * atlasWidth + x;
                    data[atlas + 16 + pixel / 2] |= (byte)((pixel & 1) == 0 ? 0xF0 : 0x0F);
                }
            left += glyphWidth;
        }
        return new SimsBitmapFont(data);
    }
}
