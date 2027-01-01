namespace SimsSDL;

internal static class RedrawAreas
{
    private const int DrawCost = 128 * 128;
    private const int BatchSize = 32;

    public static void Fit(List<SDL_Rect> areas, int most) =>
        Fit(areas, most, DrawCost,
            static a => new Vector4(a.x, a.y, a.x + a.w, a.y + a.h),
            static b => new SDL_Rect { x = (int)b.X, y = (int)b.Y, w = (int)(b.Z - b.X), h = (int)(b.W - b.Y) });

    public static void Fit(List<Vector4> boxes, int most, float slack) =>
        Fit(boxes, most, slack, static box => box, static box => box);

    private static void Fit<T>(List<T> areas, int most, float slack, Func<T, Vector4> bounds, Func<Vector4, T> convert)
    {
        if (areas.Count <= 1)
            return;

        Span<Vector4> batch = stackalloc Vector4[BatchSize];
        int count = 0;
        foreach (T area in areas)
        {
            if (count == BatchSize)
                count = Merge(batch, BatchSize / 2, 0f);
            batch[count++] = bounds(area);
        }

        count = Merge(batch[..count], most, slack);
        for (int i = 0; i < count; i++)
            areas[i] = convert(batch[i]);
        areas.RemoveRange(count, areas.Count - count);
    }

    private static int Merge(Span<Vector4> boxes, int most, float slack)
    {
        Span<float> sizes = stackalloc float[BatchSize];
        int count = boxes.Length;
        for (int i = 0; i < count; i++)
            sizes[i] = Size(boxes[i]);

        while (count > 1)
        {
            int first = 0, second = 1;
            float best = float.PositiveInfinity;
            for (int i = 0; i < count - 1; i++)
            {
                for (int j = i + 1; j < count; j++)
                {
                    float added = Size(Union(boxes[i], boxes[j])) - sizes[i] - sizes[j];
                    if (added < best)
                        (best, first, second) = (added, i, j);
                }
            }
            if (best > slack && count <= most)
                break;

            boxes[first] = Union(boxes[first], boxes[second]);
            sizes[first] = Size(boxes[first]);
            count--;
            boxes[second] = boxes[count];
            sizes[second] = sizes[count];
        }
        return count;

        static float Size(Vector4 b) => MathF.Max(0, b.Z - b.X) * MathF.Max(0, b.W - b.Y);

        static Vector4 Union(Vector4 a, Vector4 b) => new(
            MathF.Min(a.X, b.X), MathF.Min(a.Y, b.Y), MathF.Max(a.Z, b.Z), MathF.Max(a.W, b.W));
    }

    public static long Total(List<SDL_Rect> areas)
    {
        long total = 0;
        foreach (SDL_Rect area in areas)
            total += (long)area.w * area.h;
        return total;
    }
}
