using SimsEngine.Formats;
using SimsSDL.Core;
using static System.Math;

namespace SimsSDL.Client;

internal static partial class DowntownMap
{
    private struct P(int red, int green, int blue, int alpha)
    {
        public byte r = (byte)red, g = (byte)green, b = (byte)blue, a = (byte)alpha;
        public readonly bool Same(P other) => r == other.r && g == other.g && b == other.b;
    }

    private sealed class Img(int width, int height)
    {
        public int h = height;
        public readonly P[] p = new P[width * height];
        public ref P this[int x, int y] => ref p[y * width + x];

        public Img Copy()
        {
            var copy = new Img(width, h);
            p.CopyTo(copy.p, 0);
            return copy;
        }

        public void Save(string folder, string name)
        {
            using var output = new BinaryWriter(File.Create(Path.Combine(folder, name + ".bmp")));
            int size = width * h * 3;
            output.Write((ushort)0x4d42);
            foreach (int field in new[] { 54 + size, 0, 54, 40, width, h, 1 | (24 << 16), 0, size, 0, 0, 0, 0 })
                output.Write(field);
            var row = new byte[width * 3];
            for (int y = h - 1; y >= 0; y--)
            {
                for (int x = 0; x < width; x++)
                {
                    var color = this[x, y];
                    row[3 * x] = color.b;
                    row[3 * x + 1] = color.g;
                    row[3 * x + 2] = color.r;
                }
                output.Write(row);
            }
        }
    }

    private sealed class Twister
    {
        private readonly uint[] state = new uint[624];
        private int index = 624;
        public Twister(uint seed)
        {
            state[0] = seed;
            for (uint i = 1; i < 624; i++)
                state[i] = 1812433253u * (state[i - 1] ^ (state[i - 1] >> 30)) + i;
        }
        public uint Next()
        {
            if (index == 624)
            {
                for (int i = 0; i < 624; i++)
                {
                    uint word = (state[i] & 0x80000000u) | (state[(i + 1) % 624] & 0x7fffffffu);
                    state[i] = state[(i + 397) % 624] ^ (word >> 1) ^ ((word & 1) == 0 ? 0 : 0x9908b0dfu);
                }
                index = 0;
            }
            uint value = state[index++];
            value ^= value >> 11;
            value ^= (value << 7) & 0x9d2c5680u;
            value ^= (value << 15) & 0xefc60000u;
            return value ^ (value >> 18);
        }
    }

    static int round(double x) => (int)Round(x, MidpointRounding.AwayFromZero);
    static P mix(P a, P b, double t)
    {
        if (t <= 0)
            return a;
        if (t >= 1)
            return b;
        return new(round(a.r + (b.r - a.r) * t), round(a.g + (b.g - a.g) * t), round(a.b + (b.b - a.b) * t), 255);
    }

    static double beachAt(double x)
    {
        double t = Clamp((x - 180) / 92, 0, 1);
        double y = 470 + x * .5 + 12 * Sin(x * .023) + .62 * Cos(x * .094);
        return y + (585 + .16 * (x - 286) + 1.4 * Cos(x * .14) - y) * t * t * (3 - 2 * t);
    }

    internal static void Generate(string game, string folder)
    {
        var archive = FarArchive.Open(Path.Combine(game, "UIGraphics", "UIGraphics.far"));
        Img Read(string name)
        {
            var entry = archive.Find(name) ?? throw new FileNotFoundException(name);
            var bmp = new SimsBitmap(archive.Read(entry).ToArray());
            if (bmp.Width != 800 || bmp.Height != 600)
                throw new InvalidDataException(name);
            var img = new Img(800, 600);
            var bytes = bmp.Rgba;
            for (int i = 0; i < img.p.Length; i++)
                img.p[i] = new(bytes[i * 4], bytes[i * 4 + 1], bytes[i * 4 + 2], 255);
            return img;
        }

        Directory.CreateDirectory(folder);
        var original = Read("Downtown/DScreen.bmp");
        var ground = Ground(original, Read("Studiotown/DScreen.bmp"));
        var frames = Enumerable.Range(0, 5).Select(i => Wave(ground, original, Read($"Downtown/dscreen{i:D2}.bmp"))).ToArray();
        var south = Ocean(ground, frames, folder);
        var key = new P(255, 0, 255, 255);
        for (int i = 0; i < south.p.Length; i++)
        {
            bool animated = false;
            if (i >= 320 * 1296)
                foreach (var frame in frames)
                    if (!frame.p[i].Same(south.p[i]))
                    {
                        animated = true;
                        break;
                    }
            if (!animated)
                foreach (var frame in frames)
                    frame.p[i] = key;
        }
        for (int i = 0; i < frames.Length; i++)
            frames[i].Save(folder, $"dscreen{i:D2}");
        North(ground).Save(folder, "north");
        Array.Copy(ground.p, south.p, 1296 * 40);
        south.Save(folder, "DScreen");
    }
}
