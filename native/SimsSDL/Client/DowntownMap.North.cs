using static System.Math;
namespace SimsSDL.Client;
internal static partial class DowntownMap
{
    static Img North(Img m)
    {
        const int W = 1296, H = 1024;
        Img result = new(W, H + 600);
        m.p.CopyTo(result.p, W * H);
        var gen = new Twister(2135);
        int rnd(int n)
        {
            return (int)(gen.Next() % n);
        }
        void put(int x, int y, P p, double a = 1.0)
        {
            if (x >= 0 && x < W && y >= -H && (y < 0 || (y < 30 && x >= 467 && x < 504) || (y < 22 && (x < 935 || x > 1100 && x < 1180))))
                result[x, H + y] = mix(result[x, H + y], p, a);
        }
        P shade(P p, double v)
        {
            return mix(p, v > 0 ? new P(233, 205, 125, 255) : new P(5, 17, 9, 255), Abs(v));
        }
        double s(double t)
        {
            t = Clamp(t, 0.0, 1.0);
            return t * t * (3 - 2 * t);
        }
        double ridge(int x)
        {
            return -123 + 39 * Cos(.009 * x) + 22 * Sin(.017 * x) + 7 * Cos(.043 * x);
        }
        double road(int x, int y)
        {
            return Abs(Abs(x - 1016) * .5 - 15.5 - y);
        }
        for (int y = -H; y < 0; y++)
            for (int x = 0; x < W; x++)
            {
                double r = y - ridge(x);
                double h = .09 * Sin(x * .016 + y * .021) + .056 * Cos(x * .029 - y * .038) + .05 * Sin(y * .039 - x * .004) + .035 * Cos(y * .061 + x * .051);
                h += .052 * Exp(-Pow((r + 19) / 16.0, 2)) - .2 * Exp(-Pow((r - 12) / 17.0, 2));
                P p = m[885 + rnd(120), 102 + rnd(36)];
                p = shade(p, h);
                if (x > 446 && x < 939)
                {
                    double spread = 68 + 16 * Sin(x * .032) + 10 * Cos(x * .069);
                    double patch = s((x - 446.0) / 94) * s((939.0 - x) / 131.0) * s((y + spread) / spread);
                    int v = ((int)(((uint)(x) * 18943u + (uint)(y) * 971u + (uint)(x * y) * 67u) % 9) - 4);
                    P turf = new P((63 + v), (91 + v), (39 + v), 255);
                    p = mix(p, turf, patch);
                    if (y >= -2 && m[x, 0].g >= 58)
                        p = mix(p, m[x, 0], .24 * (3 + y));
                }
                else if (y > -4)
                    p = mix(p, m[x, 0], s((y + 4.0) / 4) * .84);
                put(x, y, p);
            }
        var field = new Twister(842);
        for (int x = 442; x < 534; x++)
        {
            double limit = Min(40.0, .5 * (x - 496) + 42);
            for (int y = -19; y < limit; y++)
            {
                ref var pixel = ref result[x, H + y];
                int v = (int)(field.Next() % 9) - 4;
                P turf = new P((86 + v), (96 + v), (43 + v), 255);
                double green = s((x - 464.0) / 65.0) * (1.0 - s((y - 10.0) / 26.0));
                turf = mix(turf, new P((59 + v), (88 + v), (39 + v), 255), green);
                double rim = 3 + .38 * (x - 511) + 1.2 * Sin(x * .28);
                double amount = s((x - 442.0) / 10.0) * s((y + 19.0) / 13.0) * s((limit - y) / 3.0);
                if (x >= 501)
                    amount *= 1.0 - s((x - 501.0) / 7.0) * s((y - Max(1.0, rim) + 1) / 2.0);
                amount *= 1.0 - s((x - 521.0) / 13.0);
                pixel = mix(pixel, turf, amount);
            }
        }

        void pine(int x, int y, double size)
        {
            int flip = rnd(2) != 0 ? -1 : 1;
            double light = (rnd(19) - 10) * .005;
            for (int j = -39; j <= 5; j++)
                for (int i = -14; i <= 14; i++)
                {
                    int u = round(i / size), v = round(j / size);
                    if (Abs(u) > 9 || v < -28 || v > 4)
                        continue;
                    var p = m[645 + u * flip, 322 + v];
                    double a = Clamp((89.0 - p.g) / 36.0, 0.0, 1.0) * Clamp((9.0 - Abs(u)) / 2.0, 0.0, 1.0) * Clamp((v + 28.0) / 4.0, 0.0, 1.0) * Clamp((4.0 - v) / 6.0, 0.0, 1.0);
                    a *= Clamp((10.0 + v * .30 - Abs(u)) / 2.0, 0.0, 1.0);
                    put(x + i, y + j, shade(p, light), a);
                }
        }
        double[] cliffTop = new double[W], cliffFoot = new double[W];
        var stone = new Twister(3025);
        for (int x = 0; x < W; x++)
        {
            double span = Sin(x * .012 + .8);
            double relief = s((span + .32) / .93);
            double height = relief * (18 + 3.1 * Sin(x * .073) + 1.1 * Cos(x * .18) + .24 * Sin(x * .31));

            double crest = ridge(x) - height * .36 + Sin(x * .145) * 1.28 + Cos(x * .265) * .31;
            for (int y = (int)(crest) - 120; y <= crest + 1.5; y++)
            {
                double d = crest - y;
                double meadow = s((span + .53) / .78) * s((104.0 + 12 * Sin(.035 * x) + 7 * Cos(.071 * x) - d) / 69.0);
                double rim = relief * s((6.0 + 1.8 * Cos(.225 * x) - d) / 6.0);
                var turf = result[x, H + y];
                double sun = meadow * (.88 + .12 * Sin(.024 * x + .091 * y)) + .34 * rim;
                turf.r += (byte)round(sun * 25);
                turf.g += (byte)round(sun * 26);
                turf.b += (byte)round(sun * 6);
                put(x, y, turf, s((d + 1.5) / 1.5));
            }
            if (height < .4)
                continue;
            double foot = crest + height + relief * (1.25 * Cos(.15 * x) + .38 * Sin(x * .253));
            cliffTop[x] = crest;
            cliffFoot[x] = foot;
            for (int y = (int)Floor(crest) - 1; y < Ceiling(foot) + 7; y++)
            {
                double t = Clamp((y - crest) / height, 0.0, 1.0);
                double n = ((int)(stone.Next() % 51) - 25) * .0015;
                if (y > foot - 1.5)
                {
                    put(x, y, new P(23, 32, 14, 255), .46 * relief * s((foot + 6 - y) / 5.5) * s((y - foot + 1.5) / 1.5));
                    if (y > foot + 1.5)
                        continue;
                }
                double slab = x + 1.6 * Sin(.16 * x) + 3.2 * t * Cos(x * .08);
                int u = 677 + Abs((int)(slab + 19) % 96 - 48);
                int v = 46 + (int)(t * 11);
                var p = m[u, v];
                double facet = .042 * Sin(slab * .41) + .028 * Cos(slab * .142) - .048 * Cos(x * .032);
                double recess = .12 * Pow(Max(0.0, Cos(slab * .31 + .43 * Sin(t * 5))), 9.0);
                p = shade(p, n + facet - recess + .04 - .16 * t);
                p = shade(p, .105 * s((crest + 2.6 - y) / 2.3));
                p = shade(p, -.16 * s((y - foot + 2.4) / 2.2));
                put(x, y, p, s(.5 + (y - crest) / 2.45) * s(.5 + (foot - y) / 2.6) * s(height / 2.5));
            }
        }

        for (int y = -H; y < 7; y++)
            for (int i = 0; i < 15; i++)
            {
                int x = rnd(W);
                double d = .36 + .24 * Cos(x * .029 + y * .033) + .24 * Sin(x * .011 - y * .024) + .2 * Sin(x * .073 - y * .044) + .09 * Cos(y * .091 + x * .046);
                if (y < -155)
                    d += .08;
                if (y < -167)
                    d *= .67 + .34 * Sin(x * .018 + y * .012) + .23 * Cos(x * .006 - y * .037);
                if (y > -25 && x > 941 && x < 1092)
                    continue;
                if (x > 1170 && y > -113)
                    continue;
                if (y > -5 && m[x, 0].g > 65)
                    continue;
                if (Abs(y - ridge(x)) < 16 && Sin(x * .012 + .8) > .12)
                    d *= .22;
                if (rnd(100) < 100 * d)
                {
                    int ground = y;
                    if (cliffTop[x] < 0 && y >= cliffTop[x] - 1 && y < cliffFoot[x] + 2)
                        ground = round(cliffFoot[x]) + 4;
                    pine(x, ground, .75 + rnd(45) * .01);
                }
            }
        for (int x = 1; x < W - 1; x++)
        {
            if (x < 935 || x > 1100 && x < 1172)
            {
                if (m[x, 0].g < 60 && m[x - 1, 0].g >= 60)
                    pine(x + 2, 9 + rnd(9), .77 + rnd(35) * .01);
                if (x % 11 == 1 && m[x, 0].g < 53)
                    pine(x, 8 + rnd(8), .9 + rnd(15) * .01);
            }
        }
        for (int i = 0; i < 17; i++)
            pine(478 + rnd(82), 4 + rnd(10), .8 + rnd(28) * .01);
        for (int y = -38; y < 0; y++)
            for (int x = 935; x < 1094; x++)
            {
                var d = road(x, y);
                if (d > 18)
                    continue;
                put(x, y, m[890 + rnd(44), 97 + rnd(25)], s((d - 14.0) / 2));
                int a = 77 + rnd(9);
                P p = new P(a, (a + 1), (a - 2), 255);
                p = mix(p, new P(117, 107, 75, 255), Clamp(1.3 - d, 0.0, 1.0));
                p = mix(p, new P(117, 118, 104, 255), Clamp(1.2 - Abs(d - 15), 0.0, 1.0));
                put(x, y, p, s((16.1 - d) / 1.2));
            }
        for (int x = 1174; x < W; x++)
            for (int y = -112; y < 0; y++)
            {
                double a = (x - 1188) * .5 + y, b = (x - 1188) * .5 - y;
                if (a > 0 && b < 96)
                    put(x, y, shade(new P(86, 86, 80, 255), -.001 * rnd(145)));
                if (x >= 1226 && a <= 0 && b < 155)
                {
                    double roof = (x - 1226) * .5 - 45;
                    if (y >= roof && x < 1296)
                    {
                        P c = x % 24 < 3 ? new P(102, 86, 73, 255) : new P(134, 78, 59, 255);
                        if (y - roof < 3)
                            c = new P(65, 54, 46, 255);
                        put(x, y, shade(c, -rnd(16) * .01));
                    }
                    else if (y < roof && y >= -45 - (x - 1226) * .5)
                    {
                        int t = rnd(11);
                        put(x, y, shade(new P(72, 70, 69, 255), Abs(IEEERemainder(y + (x - 1226) * .5, 11.0)) < 1 ? -.22 : -t * .012));
                        if (-45 - (x - 1226) * .5 > y - 2 || y > roof - 2)
                            put(x, y, new P(107, 99, 86, 255));
                    }
                }
                if (x >= 1226 && y >= (x - 1226) * .5 - 45)
                    put(x, y, shade(m[x, 0], -rnd(10) * .009));
            }
        for (int y = -5; y < 0; y++)
            for (int x = 1180; x < W; x++)
                put(x, y, m[x, 0], s((y + 5.0) / 5));
        for (int v = 0; v < 2; v++)
            for (int u = 0; u < 2; u++)
            {
                int cx = 1263 + u * 19 - v * 15, cy = -47 + u * 9 + v * 7;
                for (int i = -7; i <= 7; i++)
                    for (int j = -7; j <= 4; j++)
                    {
                        double top = Abs(i) * .5 - 6.0;
                        if (j < top || j > 4 - Abs(i) * .5)
                            continue;
                        put(cx + i, cy + j, j <= 1 - Abs(i) * .5 ? new P(102, 105, 98, 255) : i < 0 ? new P(71, 66, 59, 255) : new P(43, 41, 38, 255));
                    }
            }
        for (int i = 0; i < 27; i++)
            pine(1155 + rnd(66), -7 - rnd(36), .79 + rnd(30) * .01);
        foreach (int x in new[] { 188, 194, 449, 454, 705, 709, 975, 980, 1242, 1249 })
            pine(x, (int)(ridge(x)) + 6, .7 + rnd(25) * .01);
        pine(462, 14, 1.03);
        pine(486, -6, .90);
        pine(509, 6, .83);
        pine(478, 22, .80);
        pine(501, 33, 1.08);
        for (int x = 812; x < 898; x++)
        {
            double a = s((x - 812.0) / 13) * (1 - s((x - 834.0) / 15));
            double b = s((x - 863.0) / 12) * (1 - s((x - 883.0) / 14));
            double edge = -7 * a - 5 * b + 1.6 * Sin(.23 * x);
            for (int y = -11; y < 4; y++)
            {
                var p = m[682 + (x % 38), 46 + (int)(Clamp(y - edge, 0.0, 10.0))];
                put(x, y, p, Max(a, b) * s((y - edge + 1.0) / 2.0) * (1.0 - s((y + 1.0) / 5.0)));
            }
        }
        pine(824, 5, .80);
        pine(878, 3, .84);
        for (int x = 542; x < 805; x++)
        {
            var low = m[x, 3];
            if (low.g < 65 || m[x, 0].g < 57)
                continue;
            for (int y = -10; y < 4; y++)
            {
                ref var p = ref result[x, H + y];
                if (p.g < 58)
                    continue;
                double weight = s((y + 10.0) / 10.0);
                if (y >= 0)
                    weight = 1.0 - s(y / 4.0);
                p = mix(p, low, weight * .83);
            }
        }

        Array.Copy(result.p, H * W, m.p, 0, 40 * W);
        result.h = H;
        return result;
    }
}
