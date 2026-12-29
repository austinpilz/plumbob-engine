using SimsSDL;
using SimsSDL.Core;
using Ground = SimsSimulation.SceneExporter.IndoorGround;

namespace SimsEngine.Tests.Client;

public sealed class IndoorMaskTests
{
    [Theory]
    [InlineData(31, 7)]
    [InlineData(9, 36)]
    [InlineData(1, 17)]
    [InlineData(18, 1)]
    public void PackedStructureDistanceIncludesEveryFloorAndStopsAtLotEdges(int width, int height)
    {
        const int stories = 6;
        int area = width * height, plane = stories * area;
        var mask = new byte[plane * 5];
        for (int i = 0; i < plane; i++)
        {
            mask[plane + i] = 50;
            mask[2 * plane + i] = 0xF0;
        }
        Check([]);
        foreach (var (layer, value) in new[] { (0, 4), (0, 1), (2, 8), (2, 2), (3, 0x40), (4, 0x04) })
        {
            int at = layer * plane + 5 * area;
            mask[at] = (byte)value;
            Check([0]);
            mask[at] = 0;
        }
        mask[area - 1] = 2;
        mask[3 * plane + 2 * area + width - 1] = 0x20;
        mask[4 * plane + 5 * area + area / 2] = 0x80;
        Check([area - 1, width - 1, area / 2]);

        void Check(int[] occupied)
        {
            var cells = LotRenderer.PackIndoorCells(width, height, mask);
            for (int tile = 0; tile < area; tile++)
            {
                int expected = 15;
                foreach (int i in occupied)
                    expected = Math.Min(expected, Math.Max(Math.Abs(tile % width - i % width), Math.Abs(tile / width - i / width)));
                Assert.Equal(expected, cells[4 * tile + 3] >> 4);
            }
        }
    }

    [Theory]
    [InlineData(2)]
    [InlineData(6)]
    [InlineData(16)]
    public void PackedArchitecturePreservesAllFloorsAndIndexesWindowsInSearchOrder(int stories)
    {
        const int width = 12, height = 8, area = width * height;
        int plane = stories * area;
        int top = (stories - 1) * area;
        var mask = new byte[5 * plane];
        for (int i = 0; i < plane; i++)
        {
            mask[plane + i] = (byte)(i % 251);
            mask[2 * plane + i] = (byte)(0xF8 | (i % 5));
        }
        mask[0] = 5;
        mask[4 * plane + width - 1] = 0x40;
        mask[4 * plane + area - 1] = 0xC0;
        mask[4 * plane + 2 * width + 3] = 0x80;
        mask[4 * plane + 2 * width + 5] = 0x40;
        mask[4 * plane + 2 * width + 6] = 0x08;
        mask[3 * width + 4] = 7;
        mask[top + 2] = 254;
        mask[3 * plane + top + 2] = 0x84;
        mask[4 * plane + top + 2] = 0x40;
        var cells = LotRenderer.PackIndoorCells(width, height, mask);
        Assert.Equal(8 * plane, cells.Length);
        for (int i = 0; i < plane; i++)
        {
            Assert.Equal(mask[i], cells[4 * i]);
            Assert.Equal(mask[plane + i], cells[4 * i + 1]);
            Assert.Equal(mask[2 * plane + i], cells[4 * i + 2]);
            Assert.Equal(mask[3 * plane + i], cells[4 * (plane + i)]);
            Assert.Equal(mask[4 * plane + i], cells[4 * (plane + i) + 1]);
        }
        Assert.Equal(15, cells[4 * 2 + 3]);
        Assert.Equal(4, cells[4 * 1 + 3]);
        Assert.Equal(0, cells[4 * width + 3]);
        Assert.Equal(4, cells[4 * (width + 3) + 3]);
        Assert.Equal(4, cells[4 * (area - 2) + 3]);
        Assert.Equal(4, cells[4 * (area - 1 - width) + 3]);

        for (int y = -4; y < height + 4; y++)
        for (int x = -4; x < width + 4; x++)
        {
            int sx = Math.Clamp(x, 0, width - 1), sy = Math.Clamp(y, 0, height - 1);
            int rows = cells[4 * (plane + sy * width + sx) + 3];
            List<int> found = [];
            for (int v = -3; v <= 3; v++)
            {
                if ((rows & (1 << (v + 3))) == 0 || Math.Abs(sy + v - y) > 3) continue;
                int columns = cells[4 * (plane + (sy + v) * width + sx) + 2];
                for (int u = -3; u <= 3; u++)
                {
                    if ((columns & (1 << (u + 3))) == 0 || Math.Abs(sx + u - x) > 3) continue;
                    found.Add((sy + v) * width + sx + u);
                }
            }
            var expected = Enumerable.Range(0, area).Where(i =>
                Math.Abs(i % width - x) <= 3 && Math.Abs(i / width - y) <= 3 &&
                ((mask[i] & 1) != 0 || (mask[4 * plane + i] & 0xC0) != 0));
            Assert.Equal(expected, found);
        }
    }

    [Theory]
    [InlineData(2)]
    [InlineData(12)]
    [InlineData(13)]
    [InlineData(14)]
    public void FencePostsUseTheirOwnVerticalPlane(ushort style)
    {
        var sprite = new LotScene.Sprite { Texture = 0, X = 0, Y = 0, Width = 32, Height = 136, Flip = false };
        System.Numerics.Vector4? Surface(int configuration, ushort wallStyle) =>
            LotRenderer.WallSurfaceTint(sprite with
            {
                ArchitectureDepth = new LotScene.WallDepth(26, 20, 1, configuration) { Style = wallStyle }
            }, false);

        Assert.Equal(new System.Numerics.Vector4(1, 0.5f, 0.5f, 0.5f), Surface(4, style));
        Assert.Equal(new System.Numerics.Vector4(0.5f, 1, 0.5f, 0.5f), Surface(5, style));
        Assert.Null(Surface(4, 1));
    }

    [Theory]
    [InlineData(0, 1)]
    [InlineData(1, 4)]
    [InlineData(2, 2)]
    [InlineData(3, 3)]
    public void GroundAndFloorShareRoomAndAltitudeAcrossRotations(int orientation, int expectedHalf)
    {
        var scene = new LotScene
        {
            SchemaVersion = 1, House = 1, Width = 256, Height = 256, LotWidth = 3, LotHeight = 3,
            OriginX = 0, OriginY = 0, CameraOrientation = orientation, ViewLevel = 2,
            Textures = [], Sprites = [], Limitations = [],
            Lighting = new SimsSDL.Core.SceneLighting(new(255, 255, 255),
                [new(0, true, 0, 100, 255, 255, 255), new(1, false, 0, 0, 128, 128, 128)]),
            UnflooredGround = [new Ground(1, 1, 1, 1, 0.5f), new Ground(0, 0, 0, 1, 0f)]
        };
        var bare = LotRenderer.BuildIndoorMaskBytes(scene, 0, out var bareBase)!.Value.Bytes;
        Assert.Equal(0f, bareBase);
        Assert.Equal(4, bare[4]);
        Assert.Equal(5, bare[18 + 4]);
        Assert.Equal(expectedHalf, bare[36 + 4]);
        Assert.Equal(0, bare[9 + 4]);
        Assert.Equal(2, bare.Take(9).Count(value => value != 0));

        LotScene.Mesh Floor(int half) => new(0, 0, 0, [new(0, 170, 1, 0.5f, 0, 0, 1, 0)],
            room: 1, floor: new(1, 1, 1, half));
        var tiled = scene with { Meshes = [Floor(1)], UnflooredGround = [scene.UnflooredGround[1]] };
        Assert.Equal(bare, LotRenderer.BuildIndoorMaskBytes(tiled, 0, out var tiledBase)!.Value.Bytes);
        Assert.Equal(bareBase, tiledBase);

        var split = scene with { Meshes = [Floor(2)] };
        var whole = tiled with { Meshes = [Floor(0)] };
        Assert.Equal(LotRenderer.BuildIndoorMaskBytes(whole, 0, out _)!.Value.Bytes,
            LotRenderer.BuildIndoorMaskBytes(split, 0, out _)!.Value.Bytes);
    }
}
