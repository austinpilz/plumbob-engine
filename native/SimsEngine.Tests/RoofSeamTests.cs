using System.Numerics;
using SimsSimulation;

namespace SimsEngine.Tests;

public sealed class RoofSeamTests
{
    [Theory]
    [InlineData(true, 27)]
    [InlineData(false, 11)]
    public void GableContinuesThePatternAlongBothWallSlopes(bool descending, int firstRow)
    {
        const int width = 64, rows = 32;
        var siding = new byte[width * rows * 4];
        var wall = new byte[width * 64 * 4];
        for (var y = 0; y < rows; y++)
        for (var x = 0; x < width; x++)
        {
            var start = (y * width + x) * 4;
            siding[start] = (byte)(y * 7);
            siding[start + 1] = (byte)((x + y * 4) % 16 * 10);
            siding[start + 3] = 255;
        }
        for (var x = 0; x < width; x++)
        for (var y = 0; y < rows; y++)
        {
            var top = (descending ? x : width - 1 - x) / 2;
            Array.Copy(siding, (((firstRow + y) % rows) * width + x) * 4, wall, ((top + y) * width + x) * 4, 4);
        }
        var flat = SceneExporter.FlattenWallFace(wall, width, 64, descending);
        Assert.True(flat.HasValue);
        Assert.Equal(firstRow, SceneExporter.MatchWallBand(wall, flat.Value.Top, siding));
    }

    [Fact]
    public void UnmatchedSidingKeepsTheOriginalSkirt()
    {
        var wall = new byte[64 * 32 * 4];
        var siding = new byte[wall.Length];
        Array.Fill(siding, (byte)90);
        Assert.Equal(-1, SceneExporter.MatchWallBand(wall, new int[64], siding));
        Assert.Equal(-1, SceneExporter.MatchWallBand(new byte[64 * 112 * 4], new int[64]));
    }

    [Fact]
    public void StackedWallsContinueTheNearestRepeatAcrossWindowMasks()
    {
        var top = Enumerable.Range(0, 64).Select(x => 8 + x / 2).ToArray();
        var wall = new byte[64 * 128 * 4];
        for (int x = 0; x < 64; x++)
        for (int y = 0; y < 128 - top[x]; y++)
        {
            int offset = ((top[x] + y) * 64 + x) * 4;
            wall[offset] = (byte)(y % 15 * 16);
            wall[offset + 3] = y > 12 && x is > 8 and < 56 ? (byte)0 : (byte)255;
        }
        Assert.Equal(15, SceneExporter.MatchWallBand(wall, top));
    }

    [Theory]
    [InlineData(0, 271)]
    [InlineData(1, 272)]
    public void WallSealKeepsTheCeilingDepthUnderTheNextFloor(int face, int height)
    {
        const int width = 64;
        var depth = SceneExporter.BuildArchitectureDepthTexture(face, width, height);
        for (int x = 0; x < width; x++)
        {
            int top = face == 0 ? 39 - x / 2 : 8 + (x + 1) / 2;
            int ceiling = top * width + x;
            for (int i = 1; i <= 5; i++)
                Assert.Equal(depth[ceiling], depth[ceiling - i * width]);
            Assert.True(depth[ceiling + 4 * width] > depth[ceiling]);
        }
    }

    [Theory]
    [InlineData(0, 0, 0f)]
    [InlineData(22, 23, 2.95f)]
    [InlineData(55, 55, 6.3f)]
    public void PerpendicularWallsKeepTheNearWallpaperInFront(int x, int y, float height)
    {
        var back = SceneDepth.Wall(x, y, height, false);
        var front = SceneDepth.Wall(x, y + 1, height, false);
        for (var code = 0; code <= 205; code++)
        {
            var rearDepth = float.Lerp(back.Near, back.Far, code / 254f);
            var frontDepth = float.Lerp(front.Near, front.Far, (code + 49) / 254f);
            Assert.True(frontDepth < rearDepth);
        }
        Assert.Equal(SceneDepth.Sprite(x, y, height), SceneDepth.Wall(x, y, height, true));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public void FrontSlopeWinsTheRidgeWithoutExposingTheTrim(int orientation)
    {
        var camera = new LotCamera(orientation, 64, 64);
        var ridge = camera.Depth(22, 21, 6);
        var slope = camera.CameraNormal(Vector3.UnitX);
        var toward = slope.X + slope.Z > 0 ? slope : -slope;
        float Depth(Vector3 normal) => ridge - (0.0045f + SceneExporter.RoofSlopeBias(normal));
        var front = Depth(Vector3.UnitY + toward);
        var back = Depth(Vector3.UnitY - toward);
        Assert.True(back > MathF.BitIncrement(front));
        Assert.True(back < front + 1e-6f);
        Assert.Equal(front, Depth(-toward));
        Assert.Equal(front, Depth(Vector3.UnitY));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    public void SingleCutReusesTheOppositeCornerAndWeldsRoundingDifferences(int edge)
    {
        var a = new Vector3(20, 3, 10);
        var b = new Vector3(20, 5, 14);
        var c = new Vector3(22, 3, 10);
        var p = Vector3.Lerp(a, b, 0.5f);
        List<(Vector3 Position, float U, float V)> triangle = [(a, 0, 0), (b, 0, 4), (c, 2, 0)];
        var slope = triangle.Skip(3 - edge).Concat(triangle.Take(3 - edge)).ToList();
        List<(Vector3 Position, float U, float V)> trim =
            [(p, 1, 0), (a - new Vector3(0.00001f, 0, 0), 0, 0), (new(18, 3, 10), 0, 1)];
        SceneExporter.StitchRoofEdges(slope, trim);
        Assert.Equal(a, trim[1].Position);
        Assert.Equal(new[] { c, a, p, c, p, b }, slope.Select(v => v.Position));
        Assert.Contains((p, 0f, 2f), slope);
    }

    [Fact]
    public void ClippedSlopesShareEdgeSegmentsWithoutSharingTextureCoordinates()
    {
        var a = new Vector3(20, 3, 10);
        var b = new Vector3(20, 5, 14);
        var c = new Vector3(22, 3, 10);
        var d = new Vector3(18, 3, 10);
        var p = Vector3.Lerp(a, b, 0.25f);
        var q = Vector3.Lerp(a, b, 0.75f);
        var r = Vector3.Lerp(a, c, 0.5f);
        List<(Vector3 Position, float U, float V)> slope = [(a, 0, 0), (b, 0, 4), (c, 2, 0)];
        List<(Vector3 Position, float U, float V)> trim =
        [
            (p, 1, 0), (a, 0, 0), (d, 0, 1),
            (q, 3, 0), (p, 1, 0), (d, 0, 1),
            (b, 4, 0), (q, 3, 0), (d, 0, 1),
            (r, 1, 0), (c, 0, 0), (new Vector3(22, 2, 8), 0, 1)
        ];
        SceneExporter.StitchRoofEdges(slope, trim);
        var result = slope.Concat(trim).ToArray();
        var edges = new List<(Vector3 Start, Vector3 End)>();
        float area = 0;
        foreach (var t in result.Chunk(3))
        {
            for (int j = 0; j < 3; j++) edges.Add((t[j].Position, t[(j + 1) % 3].Position));
            var n = Vector3.Cross(t[1].Position - t[0].Position, t[2].Position - t[0].Position);
            Assert.True(n.Y > 0);
            area += n.Y / 2f;
        }
        Assert.Equal(9f, area, 4);
        foreach (var (start, end) in new[] { (a, p), (p, q), (q, b), (r, c) })
        {
            Assert.Single(edges, e => e == (start, end));
            Assert.Single(edges, e => e == (end, start));
        }
        Assert.Contains((p, 0f, 1f), result);
        Assert.Contains((p, 1f, 0f), result);
        Assert.Contains((q, 0f, 3f), result);
        Assert.Contains((r, 1f, 0f), result);
    }

    [Fact]
    public void DifferentElevationsStaySeparate()
    {
        List<(Vector3 Position, float U, float V)> surface =
        [
            (new(2, 2, 2), 0, 0), (new(2, 2, 4), 0, 1), (new(4, 2, 2), 1, 0),
            (new(2, 3, 3), 0, 0), (new(2, 3, 2), 0, 1), (new(1, 3, 2), 1, 0)
        ];
        var expected = surface.ToArray();
        SceneExporter.StitchRoofEdges(surface);
        Assert.Equal(expected, surface);
    }
}
