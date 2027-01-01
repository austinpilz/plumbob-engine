using static System.Math;
namespace SimsSDL.Client;
internal static partial class DowntownMap
{
    readonly record struct Point(double x, double y);
    sealed class Road
    {
        public List<Point> points = [];
        public void bend(Point a, Point b, Point c)
        {
            for (int i = 0; i <= 40; i++)
            {
                double t = i / 40.0, s = 1 - t;
                points.Add(new Point(s * s * a.x + 2 * t * s * b.x + t * t * c.x, s * s * a.y + 2 * t * s * b.y + t * t * c.y));
            }
        }
        public double distance(double x, double y)
        {
            double d = 1e9;
            for (int i = 1; i < points.Count; i++)
            {
                Point a = points[i - 1], b = points[i];
                double dx = b.x - a.x, dy = 2 * (b.y - a.y), u = x - a.x, v = 2 * (y - a.y);
                double t = Clamp((u * dx + v * dy) / (dx * dx + dy * dy), 0.0, 1.0);
                d = Min(d, (u - dx * t) * (u - dx * t) + (v - dy * t) * (v - dy * t));
            }
            return Sqrt(d * .5);
        }
    }

    static Img Ground(Img m, Img st)
    {
        const int W = 496;
        Img o = new(W + 800, 600);
        void put(int x, int y, P p, double t = 1.0)
        {
            if (x >= -W && x < 0 && y >= 0 && y < 600)
                o[x + W, y] = mix(o[x + W, y], p, t);
        }
        var gen = new Twister(504);
        int roll(int n)
        {
            return (int)(gen.Next() % n);
        }
        P grass(int x, int y)
        {
            int a = Abs((x + 760) % 320 - 160), b = Abs((y + 80) % 112 - 56);
            return m[393 + a, 97 + b];
        }
        for (int y = 0; y < 600; y++)
            for (int x = -W; x < 800; x++)
                o[x + W, y] = x >= 0 ? m[x, y] : grass(x, y);
        void paint(int x, int y, P p, double t = 1.0)
        {
            put(x - 360, y, p, t);
        }
        void line(int x, int y, int u, int v, P p, double t = 1.0)
        {
            int l = Max(Abs(u - x), Abs(v - y));
            for (int i = 0; i <= l; i++)
                paint(x + round((u - x) * i / (double)(l)), y + round((v - y) * i / (double)(l)), p, t);
        }
        const int left = 360 - W;
        Road upper = new(), coast = new();
        upper.points.Add(new Point(410, 83));
        upper.bend(new Point(320, 38), new Point(266, 11), new Point(212, 38));
        upper.bend(new Point(-61, 174.5), new Point(-101, 194.5), new Point(-61, 214.5));
        upper.points.Add(new Point(180, 335));
        coast.points.Add(new Point(410, 220));
        coast.bend(new Point(79, 385.5), new Point(17, 416.5), new Point(79, 447.5));
        coast.bend(new Point(296, 556), new Point(326, 571), new Point(356, 556));
        coast.points.Add(new Point(410, 529));
        double[] highway = new double[W * 600], access = new double[W * 600];
        int index(int x, int y)
        {
            return y * W + x - left;
        }
        for (int y = 0; y < 600; y++)
            for (int x = left; x < 360; x++)
            {
                int i = index(x, y);
                highway[i] = coast.distance(x, y);
                access[i] = upper.distance(x, y);
            }
        double gap(int x, int y)
        {
            if (x < left || x >= 360 || y < 0 || y >= 600)
                return 100.0;
            int i = index(x, y);
            return Min(highway[i], access[i]);
        }
        bool clear(int x, int y, int radius, int height)
        {
            if (x + radius >= 360 || x - radius < left)
                return false;
            for (int j = 0; j <= height; j += 3)
                for (int i = -radius; i <= radius; i += 3)
                    if (gap(x + i, y - j) < 19)
                        return false;
            return true;
        }
        void tree(int x, int y)
        {
            if (!clear(x, y, 12, 35))
                return;
            foreach (var (cx, cy) in new[] { (-16, 300), (200, 443) })
                if (Abs(x - cx) + 2 * Abs(y - 14 - cy) < 150)
                    return;
            roll(1);
            const int a = 149, b = 322;
            double scale = .85 + roll(31) * .01;
            int flip = roll(2) != 0 ? -1 : 1;
            for (int j = -34; j < 5; j++)
                for (int i = -12; i <= 12; i++)
                {
                    int u = round(i / scale), v = round(j / scale);
                    if (Abs(u) > 9 || v < -28)
                        continue;
                    var p = m[a + u * flip, b + v];
                    double t = Clamp((89.0 - p.g) / 36.0, 0.0, 1.0) * Clamp((9.0 - Abs(u)) / 2.0, 0.0, 1.0) * Clamp((v + 28.0) / 6.0, 0.0, 1.0) * Clamp((4.0 - v) / 6.0, 0.0, 1.0);
                    t *= Clamp((10.0 + v * .30 - Abs(u)) / 2.0, 0.0, 1.0);
                    paint(x + i, y + j, p, t);
                }
        }

        P water(int x, int y)
        {
            int u = x - left;
            int sx = 262 + Abs(u - 262);
            int sy = 541 + Abs((y - 310) % 106 - 53);
            return m[sx, sy];
        }
        int sandline(int u)
        {
            int v = 684 - u / 2;
            while (v > 348 && m[u, v].b > m[u, v].r)
                v--;
            while (v < 562 && m[u, v].b <= m[u, v].r)
                v++;
            return v;
        }
        for (int x = left; x < 360; x++)
        {
            int sx = 535 - Abs((x - left) - 248);
            int dy = sandline(sx);
            double beach = beachAt(x);
            int bottom = 599;
            while (bottom > 0 && highway[index(x, bottom)] > 14)
                bottom--;
            for (int y = 0; y < 600; y++)
            {
                double d = y - beach;
                if (d > -43)
                {
                    if (d < 34)
                    {
                        int sy = dy + (int)Floor(d);
                        var c = mix(m[sx, sy], m[sx, sy + 1], d - (int)Floor(d));
                        if (Abs(d) < 2.2)
                        {
                            double u = Clamp((d + 1.6) / 2.6, 0.0, 1.0);
                            c = mix(m[sx, dy - 2], m[sx, dy + 1], u * u * (3 - 2 * u));
                        }
                        double k = Clamp((d + 42.0) / 26.0, 0.0, 1.0);
                        if (d < -1.5)
                        {
                            int v = roll(9) - 4;
                            P sand = new P((227 + v), (210 + v), (162 + v), 255);
                            c = mix(sand, c, Clamp((d + 9) / 8.0, 0.0, 1.0));
                        }
                        paint(x, y, c, k * k * (3 - 2 * k));
                    }
                    if (d > 10)
                        paint(x, y, water(x, y), Clamp((d - 10) / 22.0, 0.0, 1.0));
                }
                if (x < 233 || y <= bottom)
                    continue;
                int h = y - bottom;
                int depth = 359 - x;
                if (x < 254)
                    continue;
                int foot = Min(21, (int)((x - 254) * .37));
                if (depth <= 42 && h > 14)
                {
                    int t = Clamp(598 - (y - 590) / 2, 581, 599);
                    paint(x, y, m[(depth + 8) % 39, t], Clamp((h - 14) / 4.0, 0.0, 1.0));
                }
                if (depth <= 6)
                {
                    int v = 568 - depth / 2 + h;
                    var c = m[depth, Min(v, 599)];
                    paint(x, y, c);
                    continue;
                }
                int tex = 10 + (x * 7 + h * 3) % 28;
                var face = m[tex, 569 - tex / 2 + (h - 1) % 5];
                if (h <= foot)
                {
                    double shade = h < 3 ? 1.0 : .92 - .18 * h / 21.0;
                    if (h > 4 && (h % 4 == 0 || ((x + 4 * (h / 4)) % 9) == 0))
                        shade -= .06;
                    face = mix(new P(24, 23, 21, 255), face, shade);
                    if (h >= foot - 1)
                        face = mix(face, new P(43, 34, 32, 255), .42);
                    if (depth < 11)
                        face = mix(m[depth, 568 - depth / 2 + h], face, (depth - 6) / 5.0);
                    paint(x, y, face);
                }
                else if (h < foot + 5)
                {
                    paint(x, y, new P(35, 29, 25, 255), (foot + 5 - h) * .075);
                }
            }
        }

        for (int y = 0; y < 600; y++)
            for (int i = 0; i < 5; i++)
            {
                int x = roll(W) + left;
                double density = .36 + .23 * Cos(x * .055 + y * .026) + .19 * Sin(x * .046 - y * .031) + .13 * Sin(y * .107 - x * .053);
                if (roll(100) > 100 * density || y > beachAt(x) - 41)
                    continue;
                if (y < 147 - x * .5 || x < -70 || y > 271 + x * .5 || y > 451 - x * .5 ||
                    (x >= 195 && y > 238 - .5 * (x - 195)) || x > 326 || (y > 227 && x > 153))
                    tree(x, y);
            }
        for (int i = 0; i < 29; i++)
            tree(335 + roll(15), 95 + roll(107));
        for (int i = 0; i < 22; i++)
            tree(304 + roll(42), 261 + roll(82));
        for (int i = 0; i < 30; i++)
            tree(236 + roll(56), 472 + roll(40));
        for (int i = 0; i < 35; i++)
            tree(248 + roll(67), 74 + roll(22));
        for (int y = 0; y < 600; y++)
            for (int x = left; x < 360; x++)
            {
                double d = gap(x, y);
                if (d > 25 || (x > 265 && y > 535 && d > 14.5 && y > 556 - Abs(x - 326) * .5))
                    continue;
                int sx = 246 + roll(152);
                var p = m[sx, 245 - sx / 2 + 3 + roll(8)];
                var edge = m[sx, 245 - sx / 2 - 14];
                var stripe = m[sx, 245 - sx / 2];
                double stripeOpacity = Clamp(1.25 - d, 0.0, 1.0);
                if (Abs(x - 180) < 33 && Abs(y - 335) < 17 && y - x * .5 > 231 && y + x * .5 < 439)
                    stripeOpacity = 0;
                p = mix(p, stripe, stripeOpacity);
                p = mix(p, edge, Clamp(1.0 - Abs(d - 13.75), 0.0, 1.0));
                if (d > 14.5)
                    p = mix(p, m[414 + roll(80), 98 + roll(50)], Clamp((d - 14.5) / 3.0, 0.0, 1.0));
                if (x > 351 && y >= 59 && y < 75)
                {
                    int u = 359 - x;
                    var pine = m[u, y];
                    if (pine.g < 60 && pine.r < 57)
                        p = mix(p, pine, Clamp((8.0 - u) / 3.0, 0.0, 1.0));
                }
                paint(x, y, p, Clamp((25.0 - d) / 6.0, 0.0, 1.0));
            }
        Img paved = o.Copy();
        void edgeTree(int x, int y, int sx, int sy)
        {
            for (int j = -29; j <= 4; j++)
                for (int i = -10; i <= 10; i++)
                {
                    var p = m[sx + i, sy + j];
                    double a = Clamp((92.0 - p.g) / 42.0, 0.0, 1.0) * Clamp((10.0 + j * .3 - Abs(i)) / 2.0, 0.0, 1.0) * Clamp((4.0 - j) / 5.0, 0.0, 1.0);
                    paint(x + i, y + j, p, a);
                }
        }
        for (int d = 1; d < 32; d++)
        {
            int x = 360 - d;
            for (int y = 0; y < 540; y++)
            {
                if (gap(x, y) < 15)
                    continue;
                int sx = Min(24, d / 2);
                int sy = y + d / 3;
                double blend = Clamp((26.0 - d + 3 * Sin(.17 * y)) / 22.0, 0.0, 1.0);
                if (y < 43)
                    sy = Max(0, y - d / 3);
                if (y >= 65 && y < 220)
                    sy = y - (int)(d * .48);
                if (y > 335)
                    sy = y + (int)(d * .38);
                if (y > 188 && y < 244)
                    sy = y - (int)(.5 * d) - sx / 2;
                if (y >= 244 && y < 335)
                    blend = 0;
                if (y > 415)
                    sy = y + (int)(round(d * (.38 - 1.13 * Clamp((y - 415) / 82.0, 0.0, 1.0))));
                if (Abs(sy - 58 - sx * .5) < 15)
                    blend = 0;
                if (y >= 59 && y <= 84 && d <= 8)
                {
                    sx = d - 1;
                    sy = y;
                    blend = Clamp((9.0 - d) / 4.0, 0.0, 1.0);
                }
                if (y > 425)
                    blend *= Clamp((7.0 - d) / 4.0, 0.0, 1.0);
                paint(x, y, m[sx, sy], blend);
            }
        }
        for (int d = 1; d <= 38; d++)
        {
            int x = 360 - d;
            int top = 282 + d / 2, bottom = 351 - d / 2;
            for (int y = top; y <= bottom; y++)
            {
                var p = m[1 + (d * 3 + y * 7) % 8, 330 + (d * 7 + y * 5) % 5];
                if (y > bottom - 3)
                    p = mix(p, new P(36, 38, 33, 255), .55);
                if (y <= top + 1 || d > 36)
                    p = mix(p, new P(44, 46, 39, 255), .66);
                paint(x, y, p);
            }
            if (d <= 21)
            {
                for (int y = 263 + d / 2; y <= 309 - d / 2; y++)
                {
                    int offset = y + d / 2;
                    int sx = 54 + d;
                    var p = m[sx, y + 11];
                    if (offset >= 300)
                        p = m[0, offset];
                    if (y < 286 + d / 2)
                        continue;
                    paint(x, y, p);
                }
            }
            if (d <= 12)
            {
                for (int r = 0; r <= 11; r++)
                {
                    int y = 313 - d / 2 + r;
                    if (r < Min(5, (d - 1) / 2) || r > 10 - Max(0, d - 8))
                        continue;
                    var p = m[0, 313 + r];
                    if (r == 9 || r == 10)
                        p = new P(41, 39, 36, 255);
                    if (d >= 9)
                        p = mix(p, new P(57, 42, 30, 255), .51);
                    paint(x, y, p);
                }
            }
        }
        line(323, 300, 359, 282, new P(56, 55, 49, 255));
        line(323, 302, 359, 284, new P(62, 62, 54, 255));
        line(323, 300, 323, 330, new P(39, 38, 35, 255));
        line(325, 300, 325, 331, new P(53, 48, 42, 255));
        for (int j = 0; j < 3; j++)
            line(325, 323 + j, 359, 340 + j, new P(60, 58, 50, 255), .66);
        for (int i = 0; i < 5; i++)
            line(325 + i * 8, 318 + 4 * i, 325 + i * 8, 330 + 4 * i, new P(41, 43, 33, 255));
        foreach (var (x, y) in new[] { (340, 112), (352, 102), (357, 102), (354, 120), (344, 135), (332, 163), (350, 190), (354, 208), (352, 293), (341, 301), (325, 323), (312, 335), (326, 343), (335, 353), (349, 359), (356, 370), (350, 412), (354, 435), (351, 455), (353, 467), (350, 492), (345, 502), (357, 451), (349, 482) })
            edgeTree(x, y, 149, 322);

        P asphalt()
        {
            int v = 61 + roll(8);
            return new P(v, (v - 1), (v - 4), 255);
        }
        const int gate = 254;
        double mouth(double a)
        {
            return 11.0 + Max(0.0, a - 224.0) * .62;
        }
        for (int x = -56; x < 167; x++)
            for (int y = 120; y < 275; y++)
            {
                double a = y - .5 * x, b = y + .5 * x;
                double edge = Min(Min(a - 137, 228 - a), Min(290 - b, b - 175));
                if (a < 138 && b >= 159 && b < 301 && (a > 128 || ((b > 174 && b < 188 || b > 288) && a > 104)))
                {
                    int v = 144 + roll(8);
                    if ((int)(a * 2) % 19 == 0 || (int)(b * 2) % 19 == 0)
                        v -= 19;
                    paint(x, y, new P(v, (v - 1), (v - 5), 255));
                }
                double k = Abs(b - gate) - mouth(a);
                bool cut = a >= 205 && a <= 233 && k < 3;
                if (edge < 0 && !cut)
                    continue;
                var p = asphalt();
                double rim = edge;
                if (a >= 222 && Abs(b - gate) < 19)
                    rim = double.Hypot(Max(0.0, 228.0 - a), Max(0.0, 15.0 - Abs(b - gate)));
                if (!cut || a >= 222)
                {
                    if (rim >= 0 && rim < 1.6 && a <= 228)
                        p = new P(136, 132, 121, 255);
                    if (rim >= 1.6 && rim < 3.6)
                        p = new P(47, 47, 44, 255);
                }
                if ((a < 161 || a > 205) && edge > 4 && (a < 161 || b < 242 || b > 266))
                {
                    double stripe = Abs(IEEERemainder(b - 181.0, 12.0));
                    p = mix(p, new P(195, 190, 165, 255), .69 * Clamp(1.05 - stripe, 0.0, 1.0));
                }
                if (cut && a > 227)
                    p = mix(p, paved[x - left, y], Clamp((a - 229) / 4.0, 0.0, 1.0));
                paint(x, y, p);
            }

        void car(int x, int y, int hue)
        {
            for (int v = -7; v <= 6; v++)
                for (int u = -12; u <= 12; u++)
                {
                    var p = m[731 + u, 51 + v];
                    double t = Clamp((7.0 - Abs(v + u * .44) - Abs(u) * .18) / 1.8, 0.0, 1.0) * Clamp((12.0 - Abs(u)) / 2.0, 0.0, 1.0);
                    if (p.r > 95 && hue == 1)
                        p = mix(p, new P(147, 38, 27, 255), .68);
                    if (p.r > 90 && hue == 2)
                        p = mix(p, new P(45, 72, 109, 255), .75);
                    paint(x + u, y + v, p, t);
                }
        }
        car(37, 167, 1);
        car(62, 180, 0);
        car(75, 186, 2);
        car(112, 204, 0);
        car(7, 219, 2);
        car(65, 250, 1);
        void palm(int x, int y)
        {
            for (int v = -50; v < 4; v++)
                for (int u = -13; u < 13; u++)
                {
                    var p = st[159 + u, 96 + v];
                    double t = v < -25 ? Clamp((174.0 - p.r) / 89.0, 0.0, 1.0) * Clamp((13.0 - Abs(u)) / 4.0, 0.0, 1.0) : Clamp(2.0 - Abs(u), 0.0, 1.0);
                    if (v >= -25 && v <= -6)
                        p = u == -1 ? new P(112, 86, 57, 255) : new P(75, 51, 32, 255);
                    if (v > -6)
                        t = Clamp((141.0 - p.r) / 76.0, 0.0, 1.0) * Clamp((9.0 - Abs(u)) / 3.0, 0.0, 1.0);
                    paint(x + u, y + v, p, t);
                }
        }
        for (int i = 0; i < 7; i++)
            tree(150 + roll(33), 225 + roll(57));
        for (int i = 0; i < 11; i++)
            tree(52 + roll(28), 450 + roll(39));
        for (int i = 0; i < 14; i++)
            tree(11 + roll(43), 65 + roll(56));
        for (int i = 0; i < 14; i++)
            tree(124 + roll(26), 266 + roll(21));
        for (int i = 0; i < 10; i++)
            tree(85 + roll(28), 246 + roll(26));
        for (int i = 0; i < 6; i++)
            tree(78 + roll(24), 248 + roll(11));
        for (int i = 0; i < 12; i++)
            tree(226 + roll(26), 372 + roll(42));
        for (int i = 0; i < 19; i++)
            tree(240 + roll(45), 467 + roll(51));

        for (int y = 0; y < 58; y++)
            for (int x = 0; x < 40; x++)
            {
                if (x < 8 || x > 36)
                    continue;
                if (y < 8 + .5 * (x - 8) || y > 36 + .5 * (x - 8))
                    continue;
                if (y > 32 + .5 * (x - 8) && x > 12 && x < 32)
                    continue;
                paint(x + 94, y + 239, m[163 + x, 457 + y]);
            }
        for (int i = 0; i < 3; i++)
            palm(75 + i * 29, 175 + i * 15);
        for (int i = 0; i < 3; i++)
            palm(95 + i * 20, 245 - i * 10);
        foreach (var (cx, cy) in new[] { (-16, 300), (200, 443) })
        {
            int dir = cy == 300 ? -1 : 1;
            for (int j = -56; j <= 56; j++)
                for (int i = -108; i <= 108; i++)
                {
                    double a = dir * (j - i * .5), b = j + i * .5;
                    void pos(P p, double blend = 1.0)
                    {
                        if (gap(cx + i, cy + j) > 14.7)
                            paint(cx + i, cy + j, p, blend);
                    }
                    int v = roll(8) - 4 + (int)(2.5 * Cos(b * .19) + 2 * Sin(a * .11));
                    double r = Max(Abs(a), Abs(b));
                    if (r <= 49)
                    {
                        P lawn = new P((85 + v), (102 + v), (42 + v), 255);
                        pos(lawn, Clamp(49.0 - r, 0.0, 1.0));
                        if (r >= 46 && a < 46)
                            pos(new P(178, 168, 139, 255), .54 * Clamp(1.2 - Abs(r - 47), 0.0, 1.0));
                    }
                    if (a > 45 && a < 52 && Abs(b) < 48)
                    {
                        int c = 147 + roll(7) - (Abs(IEEERemainder(b, 9.0)) < .55 ? 17 : 0) - (a < 46 || a > 51 ? 22 : 0);
                        pos(new P(c, (c - 1), (c - 7), 255));
                    }
                    if (a >= 51 && a <= 57 && Abs(b) < 7)
                        pos(new P(123, 123, 117, 255));
                }
            foreach (int side in new[] { -1, 1 })
            {
                int x1 = cx + side * 44 - dir * 35, y1 = cy + (side * 44 + dir * 35) / 2;
                line(x1 - 4, y1 + 2, x1 + 2, y1, new P(43, 51, 24, 255), .7);
                line(x1, y1, x1, y1 - 6, new P(64, 49, 32, 255));
                line(x1 + 1, y1, x1 + 1, y1 - 6, new P(162, 140, 99, 255));
                line(x1, y1 - 6, x1 + 1, y1 - 6, new P(223, 217, 177, 255));
            }
            int x = cx - 25 - dir * 28, y = cy + (-25 + dir * 28) / 2;
            foreach (int a in new[] { 0, 9 })
                line(x + a, y + a / 2, x + a, y + a / 2 - 13, new P(62, 51, 39, 255));
            for (int a = -1; a <= 10; a++)
                for (int b = 0; b < 8; b++)
                    paint(x + a, y - 13 + a / 2 + b, b < 2 ? new P(157, 60, 37, 255) : b == 7 ? new P(87, 71, 55, 255) : b == 4 && a > 0 && a < 9 ? new P(88, 78, 66, 255) : new P(213, 208, 182, 255));
        }

        return o;
    }
}
