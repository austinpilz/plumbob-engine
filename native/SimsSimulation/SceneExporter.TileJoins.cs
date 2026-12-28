using System.Runtime.CompilerServices;
using SimsEngine.Formats;

namespace SimsSimulation;

internal static partial class SceneExporter
{
    private readonly record struct TileJoin(DrawGroupSprite Part, DrawGroupSprite Other, int X, int Y, bool Right);
    private static readonly ConditionalWeakTable<IffFile, List<TileJoin>> TileJoins = new();

    private static List<TileJoin> FindTileJoins(IffFile file)
    {
        var tiles = new Dictionary<(int Master, int X, int Y), DrawGroup>();
        foreach (var chunk in file.OfType(ResourceType.Objd))
        {
            try
            {
                var obj = Objd.Read(file, chunk);
                int master = obj[ObjdField.MasterId], sub = obj[ObjdField.SubIndex];
                if (master == 0 || sub == ushort.MaxValue || obj[ObjdField.LevelOffset] != 0 ||
                    obj[ObjdField.NumGraphics] != 1 || obj[ObjdField.NumDynamicSprites] != 0 ||
                    file.Find(ResourceType.Dgrp, obj[ObjdField.BaseGraphic]) is not { } group) continue;
                tiles[(master, (short)sub >> 8, sub & 255)] = CachedGroup(file, group);
            }
            catch (ResourceFormatException) { }
        }

        var joins = new List<TileJoin>();
        foreach (var ((master, x, y), group) in tiles)
        foreach (var image in group.Images)
        {
            if (image.Sprites is not [var a] || image.Zoom is < 1 or > 3) continue;
            AddNeighbor(1, 0);
            AddNeighbor(0, 1);

            void AddNeighbor(int dx, int dy)
            {
                if (!tiles.TryGetValue((master, x + dx, y + dy), out var other)) return;
                var match = other.Images.FirstOrDefault(i => i.Direction == image.Direction && i.Zoom == image.Zoom);
                if (match?.Sprites is not [var b] || ((a.Flags | b.Flags) & 0x10) != 0 ||
                    a.Offset1 != b.Offset1 || a.Offset2 != b.Offset2 || a.Offset3 != b.Offset3) return;
                (int u, int v) = image.Direction switch
                {
                    1 => (dx, dy), 4 => (-dy, dx), 16 => (-dx, -dy), 64 => (dy, -dx), _ => (0, 0)
                };
                if (u == v) return;
                int left = (u - v) * (8 << image.Zoom) + b.X - a.X;
                int bottom = (u + v) * (4 << image.Zoom) + b.Y - a.Y;
                joins.Add(new(a, b, left, bottom, u > v));
                joins.Add(new(b, a, -left, -bottom, u < v));
            }
        }
        return joins;
    }

    private static void SealTileJoins(IffFile file, DrawGroupSprite part, DepthFrame frame, byte[] rgba)
    {
        foreach (var join in TileJoins.GetValue(file, FindTileJoins))
        {
            if (join.Part.SpriteId != part.SpriteId || join.Part.Frame != part.Frame ||
                file.Find(ResourceType.Spr2, (ushort)join.Other.SpriteId) is not { } chunk) continue;
            DepthSprite sprite;
            try { sprite = CachedDepthSprite(file, chunk); }
            catch (ResourceFormatException) { continue; }
            if ((uint)join.Other.Frame >= sprite.Frames.Count) continue;
            var other = sprite.Frames[join.Other.Frame];
            int top = join.Y + frame.Height - other.Height;
            int end = Math.Min(frame.Height, top + other.Height);
            bool flip = (join.Part.Flags & 1) != 0, otherFlip = (join.Other.Flags & 1) != 0;
            int previous = -1, run = 0;
            for (int y = Math.Max(0, top); y < end; y++)
            {
                int x = SolidEdge(frame, y, join.Right != flip);
                int ox = SolidEdge(other, y - top, join.Right == otherFlip);
                int screenX = flip ? frame.Width - 1 - x : x;
                int neighborX = join.X + (otherFlip ? other.Width - 1 - ox : ox);
                if (x < 0 || ox < 0 || neighborX - screenX != (join.Right ? 1 : -1))
                {
                    run = 0;
                    continue;
                }

                run = x == previous ? run + 1 : 1;
                previous = x;
                const int minimumRun = 4;
                if (run < minimumRun) continue;
                int first = run == minimumRun ? y - minimumRun + 1 : y;
                for (int row = first; row <= y; row++)
                    rgba[(row * frame.Width + x) * 4 + 3] = 255;
            }
        }
    }

    private static int SolidEdge(DepthFrame frame, int y, bool right)
    {
        int start = y * frame.Width;
        var row = frame.Alpha.AsSpan(start, frame.Width);
        int x = right ? row.LastIndexOfAnyInRange((byte)8, byte.MaxValue) : row.IndexOfAnyInRange((byte)8, byte.MaxValue);
        int inside = x + (right ? -1 : 1);
        return x >= 0 && (uint)inside < row.Length && row[inside] == 31 && frame.Depth[start + x] != 255 ? x : -1;
    }
}
