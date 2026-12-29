using System.Numerics;
using SimsSDL;
using SimsSDL.Core;
using static SimsSDL.LotRenderer.LotPassAction;

namespace SimsEngine.Tests.Client;

public sealed class PausedLotTests
{
    private static readonly LotRenderer.PausedLotKey View = default(LotRenderer.PausedLotKey) with
    {
        Scene = new LotScene
        {
            SchemaVersion = 1, House = 5, Width = 2048, Height = 1024,
            Textures = [], Sprites = [], Limitations = [],
        },
        Canvas = new Vector2(2560, 1916),
        Zoom = LotZoom.Medium,
        Live = true,
    };

    [Fact]
    public void OnlyConsecutiveSettledFramesCanReuseTheLot()
    {
        var history = new LotRenderer.PausedLotHistory();
        Assert.Equal(Draw, history.Next(View));
        Assert.Equal(Save, history.Next(View));
        Assert.Equal(Save, history.Next(View));
        history.MarkSaved();
        Assert.Equal(Restore, history.Next(View));
        Assert.Equal(Restore, history.Next(View));
        Assert.Equal(Draw, history.Next(null));
        Assert.Equal(Draw, history.Next(View));
        Assert.Equal(Save, history.Next(View));
        Assert.Equal(Draw, history.Next(View with { Grid = true }));
        Assert.Equal(Draw, history.Next(View));
    }

    [Fact]
    public void ReplacingSceneBuffersOrChangingViewAndShadingRequiresFreshColorAndDepth()
    {
        LotRenderer.PausedLotKey[] changes =
        [
            View with { Scene = View.Scene with { } }, View with { Revision = 1 },
            View with { Animation = 1 }, View with { Surroundings = 1 },
            View with { View = new SceneViewport(View.Canvas, 2f, Vector2.One) },
            View with { Canvas = View.Canvas / 2 }, View with { Zoom = LotZoom.Near },
            View with { Live = false }, View with { Grid = true }, View with { Shadows = true },
            View with { AntiAlias = true }, View with { Smooth = true },
            View with { Terrain = 2 }, View with { Characters = 2 },
            View with { TerrainShader = "season" }, View with { Sun = Vector3.UnitX },
            View with { NightGlow = 1f }, View with { EnhancedShadows = true },
            View with { Breeze = LotRenderer.LotWind.Sample(Vector2.One, 0, 0, 1) }, View with { Grass = true },
            View with { Wetness = 1f }, View with { Turf = Vector2.One },
        ];
        foreach (var changed in changes)
        {
            var history = new LotRenderer.PausedLotHistory();
            history.Next(View);
            history.Next(View);
            history.MarkSaved();
            Assert.Equal(Restore, history.Next(View));
            Assert.Equal(Draw, history.Next(changed));
            Assert.Equal(Save, history.Next(changed));
            history.MarkSaved();
            Assert.Equal(Restore, history.Next(changed));
        }
    }
}
