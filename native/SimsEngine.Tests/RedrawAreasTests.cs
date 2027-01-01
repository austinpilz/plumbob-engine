using System.Numerics;
using SimsSDL;
using static SimsSDL.Interop.Sdl3Native;

namespace SimsEngine.Tests;

public sealed class RedrawAreasTests
{
    [Fact]
    public void NearbyAreasJoinAndDistantOnesStayApart()
    {
        List<SDL_Rect> areas = [Area(0, 0, 100, 100), Area(50, 50, 100, 100), Area(1500, 900, 100, 100)];

        RedrawAreas.Fit(areas, most: 8);

        Assert.Equal(2, areas.Count);
        Assert.Contains(areas, a => (a.x, a.y, a.w, a.h) == (0, 0, 150, 150));
        Assert.Contains(areas, a => (a.x, a.y, a.w, a.h) == (1500, 900, 100, 100));
        Assert.Equal(150 * 150 + 100 * 100, RedrawAreas.Total(areas));
    }

    [Fact]
    public void TooManyAreasAreJoinedWithoutLosingAnyOfThem()
    {
        List<SDL_Rect> moved = [.. Enumerable.Range(0, 12).Select(i => Area(i * 400, i % 3 * 500, 60, 90))];
        List<SDL_Rect> areas = [.. moved];

        RedrawAreas.Fit(areas, most: 4);

        Assert.InRange(areas.Count, 1, 4);
        Assert.All(moved, m => Assert.Contains(areas, a =>
            a.x <= m.x && a.y <= m.y && a.x + a.w >= m.x + m.w && a.y + a.h >= m.y + m.h));
    }

    [Fact]
    public void CrowdedLotsKeepEveryChangedPixelInItsOwnCluster()
    {
        var moved = Enumerable.Range(0, 3600)
            .Select(i => Area(500 * (i % 6) + i % 23, 12 + i % 17, 18, 30))
            .ToList();
        List<SDL_Rect> areas = [.. moved];

        RedrawAreas.Fit(areas, most: 8);

        Assert.Equal(6, areas.Count);
        Assert.All(moved, m => Assert.Contains(areas, a =>
            a.x <= m.x && a.y <= m.y && a.x + a.w >= m.x + m.w && a.y + a.h >= m.y + m.h));
    }

    [Fact]
    public void LightingKeepsFractionalBoundsAcrossBatchesAndOffscreenMoves()
    {
        var moved = Enumerable.Range(0, 513).Select(i =>
        {
            float x = 340f * (i % 9 - 5) + i % 3 + 0.125f;
            float y = 131f * (i % 7 - 3) - 0.75f;
            return new Vector4(x, y, x + 17.5f, y + 38.25f);
        }).ToList();
        List<Vector4> boxes = [.. moved];

        RedrawAreas.Fit(boxes, most: 6, slack: 1600f);

        Assert.InRange(boxes.Count, 1, 6);
        Assert.All(moved, m => Assert.Contains(boxes, b =>
            b.X <= m.X && b.Y <= m.Y && b.Z >= m.Z && b.W >= m.W));
    }

    private static SDL_Rect Area(int x, int y, int w, int h) => new() { x = x, y = y, w = w, h = h };
}
