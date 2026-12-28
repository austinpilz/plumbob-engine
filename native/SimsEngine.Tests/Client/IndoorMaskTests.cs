using SimsSDL;
using SimsSDL.Core;
using Ground = SimsSimulation.SceneExporter.IndoorGround;

namespace SimsEngine.Tests.Client;

public sealed class IndoorMaskTests
{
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
