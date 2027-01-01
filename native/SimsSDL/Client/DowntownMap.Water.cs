using static System.Math;
namespace SimsSDL.Client;
internal static partial class DowntownMap
{
    static Img Wave(Img ground, Img old, Img layer)
    {
        bool sea(P p)
        {
            return p.b > p.r + 19 && p.b > p.g + 9;
        }
        Img frame = ground.Copy();
        for (int x = 0; x < 1296; x++)
            for (int y = 320; y < 600; y++)
            {
                int u = x - 496, v = y;
                if (x < 496)
                {
                    if (!sea(ground[x, y]))
                        continue;
                    int a = 535 - Abs(x - 248);
                    int b = 684 - a / 2;
                    while (b > 348 && old[a, b].b > old[a, b].r)
                        b--;
                    while (b < 562 && old[a, b].b <= old[a, b].r)
                        b++;
                    int z = x - 136;
                    int d = y - round(beachAt(z));
                    u = 262 + Abs(x - 262);
                    v = 541 + Abs((y - 310) % 106 - 53);
                    if (d >= 0 && d <= 21 && x < 449)
                    {
                        u = a;
                        v = b + d;
                    }
                    if (x >= 472)
                    {
                        u = 495 - x;
                        v = y;
                    }
                }
                else if (!ground[x, y].Same(old[u, v]))
                    continue;
                var c = layer[u, v];
                if (c.r > 245 && c.b > 245 && c.g < 10)
                    continue;
                if (!sea(c))
                    continue;
                if (x < 496)
                {
                    P src = old[u, v], dst = ground[x, y];
                    if (!sea(src))
                        continue;
                    int channel(int start, int from, int to)
                    {
                        return Clamp(start + Clamp(to - from, -24, 24), 0, 255);
                    }
                    c = new P(channel(dst.r, src.r, c.r), channel(dst.g, src.g, c.g), channel(dst.b, src.b, c.b), 255);
                }
                frame[x, y] = c;
            }
        return frame;
    }
    static Img Ocean(Img g, Img[] t, string folder)
    {
        Img sign = new(40, 48);
        for (int j = 0; j < 48; j++)
            for (int i = 0; i < 40; i++)
            {
                bool visible = (i >= 7 && i <= 34 && j >= 10 + (i - 7) * .5 && j <= 30 + (i - 7) * .5) ||
                  (i >= 8 && i <= 11 && j >= 6 && j <= 38) || (i >= 31 && i <= 33 && j >= 17 && j <= 47) ||
                  (i >= 7 && i <= 12 && j >= 7 && j <= 10) || (i >= 29 && i <= 34 && j >= 18 && j <= 21) ||
                  (i >= 12 && i <= 29 && Abs(j - (9 + .48 * (i - 12) - 2.4 * Sin((i - 12) * .18))) <= 1.05) ||
                  (i >= 18 && i <= 21 && j >= 11 && j <= 17);
                sign[i, j] = visible ? g[660 + i, 460 + j] : new P(255, 0, 255, 255);
            }
        sign.Save(folder, "sign");
        bool sea(P p)
        {
            return p.b > p.r + 15 && p.b > p.g + 6;
        }
        double smooth(double t)
        {
            t = Clamp(t, 0.0, 1.0);
            return t * t * (3.0 - 2.0 * t);
        }
        double tip(int x)
        {
            return 599 + Min(5.5 + (x - 1089) * 1.45, Min(16.0 - (x - 1105) * .29, 16.0 + (x - 1105) * .27)) + 1.1 * Cos(x * .21) + .53 * Sin(x * .69);
        }
        int[] coast = new int[1296];
        for (int x = 1070; x < 1270; x++)
        {
            for (int y = 548; y < 600; y++)
                if (!sea(g[x, y]))
                    coast[x] = y;
            if (x >= 1089 && x <= 1160)
                coast[x] = Max(coast[x], (int)(round(tip(x))));
        }
        var depth = Enumerable.Repeat(48.0, 1296 * 100).ToArray();
        for (int x = 1036; x < 1296; x++)
            for (int y = 564; y < 664; y++)
            {
                ref double h = ref depth[x + 1296 * (y - 564)];
                for (int i = Max(1070, x - 58); i <= Min(1269, x + 58); i++)
                {
                    if (coast[i] == 0)
                        continue;
                    h = Min(h, double.Hypot((x - i) * .76, (double)(Max(0, y - coast[i]))));
                }
            }

        Img extend(Img src)
        {
            Img result = new(1296, 1600);
            var grain = new Twister(471);
            P openWater(int x, int y)
            {
                P band(int row, int j)
                {
                    int u = x + row * 71 + (int)(4 * Sin(y * .08));
                    P patch(int col, int i)
                    {
                        uint seed = ((uint)row * 71u + (uint)col * 13u) * 2654435761u;
                        seed = (seed ^ (seed >> 16)) * 0x7feb352du;
                        seed ^= seed >> 15;
                        int sx = 757 + ((int)(seed >> 16)) % 131 + i, sy = 549 + ((int)(seed >> 8)) % 18 + j;
                        return src[sx, sy];
                    }
                    if (u % 88 >= 19)
                        return patch(u / 88, u % 88);
                    return mix(patch(u / 88, u % 88), patch(u / 88 - 1, u % 88 + 88), 1.0 - smooth(u % 88 / 19.0));
                }
                int v = y + (int)(2 * Cos(.04 * x));
                P p = band(v / 23, v % 23);
                if (v % 23 < 9)
                    p = mix(p, band(v / 23 - 1, v % 23 + 23), 1.0 - smooth(v % 23 / 9.0));
                double shelf = smooth((y - 611.0) / 300.0);
                double variation = .026 * Sin(x * .031 + y * .049) + .035 * Sin(x * .011 - y * .021) + .023 * Cos(x * .004 + y * .05);
                return mix(p, new P(21, 39, 73, 255), shelf * (.23 + variation));
            }

            src.p.CopyTo(result.p, 0);
            for (int x = 0; x < 1296; x++)
                for (int y = 600; y < 1600; y++)
                {
                    int d = y - 599;
                    var p = openWater(x, y);
                    if (d < 18 && x < 1080)
                    {
                        var c = src[x, 599 - d];
                        if (sea(c) && sea(g[x, 599]))
                            p = mix(c, p, smooth(d / 17.0) + (1.0 - smooth(d / 17.0)) * smooth((x - 1036) / 44.0));
                    }
                    result[x, y] = p;
                }
            for (int x = 1036; x < 1296; x++)
                for (int y = 565; y < 664; y++)
                {
                    if (y < 600 && !sea(g[x, y]))
                        continue;
                    double h = depth[x + 1296 * (y - 564)];
                    double k = smooth((x - 1036) / 40.0) * smooth((y - 565) / 31.0);
                    if (y < 600 && coast[x] >= y)
                        k *= smooth(1.0 - (coast[x] - y) / 9.0);
                    if (y >= 600 && y <= coast[x])
                    {
                        int rx = 1162 + Abs((x + 5) % 72 - 36);
                        int ry = coast[rx] + y - coast[x];
                        result[x, y] = mix(g[x, 599], g[rx, ry], smooth((y - 599) / 5.0));
                        continue;
                    }
                    P p = openWater(x, y);
                    double noise = ((int)(grain.Next() % 201) - 100) * .01;
                    double foam = .52 * (1.0 - smooth((h + 2.2 * Sin(x * .088 + y * .12) + 1.4 * Cos(x * .203 - y * .13)) / 29.0));
                    var surf = mix(p, new P(163, 174, 197, 255), foam * (1.0 + .14 * noise + .08 * Sin(.17 * x + .32 * y)));
                    result[x, y] = mix(result[x, y], surf, k);
                }
            var salt = new Twister(918);
            for (int x = 0; x < 419; x++)
                for (int y = 330; y < 660; y++)
                {
                    double d = y - beachAt(x - 136);
                    if (d < 1.0 || !sea(result[x, y]))
                        continue;
                    P p = openWater(x, y);
                    double noise = ((int)(salt.Next() % 101) - 50) / 50.0;
                    double swell = 1.5 * Sin(x * .11 + y * .28) + 1.2 * Cos(x * .051 + y * .13);
                    double foam = .54 * (1.0 - smooth((d + swell) / 28.0)) * (1.0 + .17 * noise);
                    var fresh = mix(p, new P(166, 177, 200, 255), foam);
                    result[x, y] = mix(result[x, y], fresh, smooth((d - 1) / 7.0) * (1.0 - smooth((x - 378.0) / 41.0)) * (1.0 - smooth((y - 611.0) / 49.0)));
                }



            return result;
        }
        for (int i = 0; i < 5; i++)
            t[i] = extend(t[i]);
        g = extend(g);
        return g;
    }
}
