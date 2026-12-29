using System.Numerics;
using System.Text;
using System.Text.Json;
using SimsSDL;
using SimsSDL.Core;
using SimsSDL.UI;

namespace SimsEngine.Tests.Client;

[Collection("UI rendering")]
public sealed class ClientCoreLayoutAndSceneTests
{
    [Fact]
    public void PieHeadTurnsInRealTimeAndSettlesAtTheCenter()
    {
        var rest = new Vector2(0, 8);
        var right = new Vector2(45, 16);
        var first = OriginalPieOverlay.TurnTowards(rest, right, 1.0 / 60);
        Assert.InRange(first.X, 1, 44);
        var second = OriginalPieOverlay.TurnTowards(first, right, 1.0 / 60);
        var slower = OriginalPieOverlay.TurnTowards(rest, right, 1.0 / 30);
        Assert.InRange(Vector2.Distance(slower, second), 0, 0.0001f);
        var reverse = OriginalPieOverlay.TurnTowards(second, rest, 1.0 / 60);
        Assert.InRange(reverse.X, 1f, second.X - 1f);
        Assert.Equal(rest, OriginalPieOverlay.TurnTowards(reverse, rest, 0.3));
    }

    [InstalledTheory]
    [InlineData(1.0)]
    [InlineData(1.65)]
    [InlineData(4.0)]
    public void PieChoiceRemainsImmediateWhileTheHeadTurns(double scale)
    {
        var content = new GameContent(TestGameLocator.Locate()!);
        var font = new SimsBitmapFont(content.Read("UIGraphics/Fonts/variablesans_12.ffn"));
        var entry = new SimInteraction(1, 0, false, "Serve Breakfast");
        var menu = new OriginalPieOverlay([entry, new SimInteraction(2, 0, false, "Talk.../Chat")],
            2, 1, new CGPoint(400, 180), font, new UIDevice());
        var canvas = new CGSize(800 * scale, 600 * scale);
        menu.Prepare(canvas, scale);
        var point = menu.Point("Serve Breakfast", scale)!.Value;
        menu.Hover(point, scale);
        Assert.Equal(0, menu.Highlighted);
        Assert.Same(entry, menu.Choose(point, scale).Action);
        Assert.True(menu.Choose(menu.Point("Talk...", scale)!.Value, scale).KeepOpen);
        menu.Prepare(canvas, scale);
        Assert.NotNull(menu.CenterLabel);
        Assert.NotNull(menu.Point("Chat", scale));
        var center = menu.Layout!.Center;
        Assert.True(menu.Choose(new CGPoint(center.X * scale, center.Y * scale), scale).KeepOpen);
        menu.Prepare(canvas, scale);
        Assert.Null(menu.CenterLabel);
        Assert.Equal(point, menu.Point("Serve Breakfast", scale));
    }

    [Fact]
    public void GrassThinsInTwoStepsBeyondMedium()
    {
        foreach (var zoom in new[] { LotZoom.Closest, LotZoom.Closer, LotZoom.Near, LotZoom.Medium })
            Assert.Equal((1u, 0f), LotRenderer.GrassDetail(zoom.Factor()));
        Assert.InRange(LotRenderer.GrassDetail(0.60f).Lod, 0.5f, 0.55f);
        Assert.Equal(2u, LotRenderer.GrassDetail(0.53f).Stride);
        Assert.Equal(4u, LotRenderer.GrassDetail(0.36f).Stride);
        Assert.Equal((2u, 1f), LotRenderer.GrassDetail(LotZoom.Far.Factor()));
        Assert.InRange(LotRenderer.GrassDetail(0.415f).Lod, 1.49f, 1.51f);
        Assert.Equal((4u, 2f), LotRenderer.GrassDetail(LotZoom.Farthest.Factor()));
    }

    [Theory]
    [InlineData(161, 182, 80.5)]
    [InlineData(190, 200, 95)]
    [InlineData(161, 14, 63.5)]
    [InlineData(161, 150, 63.5)]
    [InlineData(127, null, 63.5)]
    public void CatalogPreviewCentersInTheAvailableColumn(int height, int? footerOffset, double centerY)
    {
        var panel = new CGRect(220, 500 - height, 559, height);
        var box = OriginalCatalogPopup.PreviewBounds(panel, panel.X + footerOffset);
        Assert.Equal(panel.X + 89, box.MidX);
        Assert.Equal(panel.Y + centerY, box.MidY);
        Assert.Equal(new CGSize(160, 119), box.Size);
    }

    [Theory]
    [InlineData(100f, 0.05f, 10f, 65f)]
    [InlineData(100f, -0.05f, 5f, 60f)]
    [InlineData(40f, 0.05f, 8f, 62f)]
    [InlineData(100f, 0f, 10f, 60f)]
    public void FoliageBoundsIncludeStationaryAndBentEdges(float rootY, float slope, float left, float right)
    {
        var bounds = LotRenderer.FoliageBounds(new Vector4(10, 20, 50, 80), rootY, slope);
        Assert.Equal(new Vector4(left, 20, right, 100), bounds);
    }

    [Fact]
    public void FoliagePartsShareAPlantedRootAndWindPhase()
    {
        var crown = new SimsSimulation.SceneExporter.SceneSprite(0, 0, 10, 48, 70, false, 1, 0, 1,
            Foliage: new(100, 0, 0));
        var trunk = crown with { Y = 80, Height = 30, Foliage = new(30, 0, 0) };
        var sprites = LotScene.ToSprites([crown, trunk, crown with { Foliage = null }]);
        var top = Assert.IsType<LotScene.FoliageAnchor>(sprites[0].Foliage);
        var bottom = Assert.IsType<LotScene.FoliageAnchor>(sprites[1].Foliage);
        Assert.Null(sprites[2].Foliage);
        Assert.Equal(sprites[0].Y + top.RootY, sprites[1].Y + bottom.RootY);
        var wind = LotRenderer.LotWind.Sample(Vector2.UnitX, 0, 0, 0);
        float lean = wind.FoliageSlope(top, 0);
        Assert.True(lean > 0);
        Assert.Equal(lean, wind.FoliageSlope(bottom, 0));
        Assert.Equal(-lean, wind.FoliageSlope(top, 2));
        Assert.Equal(0f, wind.FoliageSlope(top with { LotX = 2f }, 0));
        Assert.True(LotRenderer.LotWind.Sample(Vector2.UnitX, 0, 0, 1f).FoliageSlope(top with { LotX = 2f }, 0) > 0);
    }

    [Fact]
    public void FoliageIsStillWithoutWindAndBendsMoreInRainAndThunder()
    {
        var tree = new LotScene.FoliageAnchor(100, 18, 40);
        Vector2 direction = new(0.3f, 0.12f);
        float clear = 0, rain = 0, storm = 0;
        for (int i = 0; i < 180; i++)
        {
            float t = i / 30f;
            float Lean(Vector2 wind, float wet, float thunder) =>
                MathF.Abs(LotRenderer.LotWind.Sample(wind, wet, thunder, t).FoliageSlope(tree, 0));
            Assert.Equal(0f, Lean(Vector2.Zero, 1, 1));
            clear += Lean(direction, 0, 0);
            rain += Lean(direction, 0.56f, 0);
            storm += Lean(direction, 0.89f, 1);
        }
        Assert.True(clear > 0 && clear < rain && rain < storm);
    }

    [Theory]
    [InlineData(TerrainBrushMode.Raise, 85, false, 2)]
    [InlineData(TerrainBrushMode.Lower, 115, false, -2)]
    [InlineData(TerrainBrushMode.Lower, 85, true, 2)]
    [InlineData(TerrainBrushMode.Raise, 115, true, -2)]
    public void TerrainDragUsesProjectedHeightAndToolDirection(TerrainBrushMode mode, int end, bool shift, int expected)
    {
        Assert.Equal(expected, TerrainHeightDrag.Delta(100, end, 1, mode, shift));
        Assert.Equal(expected, TerrainHeightDrag.Delta(200, 2 * end, 2, mode, shift));
    }

    [Fact]
    public void GrassBrushPaintsEachPassWithoutRepeatingStationarySamples()
    {
        var brush = new TerrainBrushGesture();
        brush.Begin(new(3, 5));
        brush.Move(new(5, 5));
        Assert.Equal([new GroundTile(3, 5), new(4, 5), new(5, 5)], brush.DrainPendingGrassSamples());
        brush.Move(new(5, 5));
        Assert.Empty(brush.DrainPendingGrassSamples());
        brush.Move(new(3, 5));
        brush.Move(new(3, 6));
        Assert.Equal([new GroundTile(4, 5), new(3, 5), new(3, 6)], brush.DrainPendingGrassSamples());
    }

    [Fact]
    public void AwayBadgeMeasuresOnlyVisiblePixelsInTheSelectedFrame()
    {
        var strip = new UITexture(40, 8);
        void Pixel(int x, int y, byte alpha) => strip.Pixels[(y * strip.Width + x) * 4 + 3] = alpha;
        Pixel(29, 0, 255);
        Pixel(25, 7, 255);
        Pixel(29, 6, 32);
        Pixel(30, 7, 255);
        Assert.Equal(0, OriginalGameplayOverlay.BadgeRightMargin(strip, 2, 0));
        Assert.Equal(0.4, OriginalGameplayOverlay.BadgeRightMargin(strip, 2, 1));
    }

    [Fact]
    public void OriginalGameplayAndScalingLayouts_MatchExactBinaryMetrics()
    {
        var need = new CGRect(100, 200, 120, 16);
        Assert.Equal(new CGPoint(181, 212), OriginalGameplayLayout.MotiveArrowOrigin(need, rising: true, index: 0));
        Assert.Equal(new CGPoint(197, 212), OriginalGameplayLayout.MotiveArrowOrigin(need, rising: true, index: 4));
        Assert.Equal(new CGPoint(116, 212), OriginalGameplayLayout.MotiveArrowOrigin(need, rising: false, index: 0));
        Assert.Equal(new CGPoint(100, 212), OriginalGameplayLayout.MotiveArrowOrigin(need, rising: false, index: 4));

        Assert.True(OriginalGameplayLayout.MotiveArrowMaskPixel(rising: true, x: 0, y: 0));
        Assert.False(OriginalGameplayLayout.MotiveArrowMaskPixel(rising: true, x: 1, y: 0));
        Assert.True(OriginalGameplayLayout.MotiveArrowMaskPixel(rising: true, x: 2, y: 2));
        Assert.True(OriginalGameplayLayout.MotiveArrowMaskPixel(rising: false, x: 2, y: 0));
        Assert.False(OriginalGameplayLayout.MotiveArrowMaskPixel(rising: false, x: 1, y: 0));

        Assert.Equal(2.0f, OriginalUIScalingLayout.AutomaticUIScale(1600, 1200, 2.0f));
        Assert.Equal(1.15f, OriginalUIScalingLayout.AutomaticUIScale(1280, 960, 1.0f));
        Assert.Equal(0.5, OriginalUIScalingLayout.FullscreenOverlayScale(new CGSize(400, 300), 1.0f), 3);

        var popupOrigin = OriginalUIScalingLayout.LivePopupOriginX(anchorMidX: 300, canvasWidth: 1280);
        Assert.InRange(popupOrigin, 220, 1280 - 559 - 8);

        Assert.Equal(220, OriginalUIScalingLayout.CatalogPopupOriginX(1600, anchorMidX: 437.5));
        Assert.Equal(620, OriginalUIScalingLayout.CatalogPopupOriginX(1600, anchorMidX: 900.0));
        Assert.Equal(1600 - 559 - 8, OriginalUIScalingLayout.CatalogPopupOriginX(1600, anchorMidX: 1550.0));
        Assert.Equal(220, OriginalUIScalingLayout.CatalogPopupOriginX(800, anchorMidX: 437.5));
        Assert.Equal(233, OriginalUIScalingLayout.CatalogPopupOriginX(800, anchorMidX: 780.0));

        var liveBtn = OriginalUniversalControl.All.First(c => c.Kind == OriginalUniversalControl.Action.Live);
        var center = new CGPoint(
            liveBtn.Position.X + liveBtn.Size.Width / 2,
            600 - OriginalSpeedControl.PanelHeight + liveBtn.Position.Y + liveBtn.Size.Height / 2);
        var hit = OriginalUniversalControl.Hit(center, new CGSize(800, 600), scale: 1.0);
        Assert.NotNull(hit);
        Assert.Equal(OriginalUniversalControl.Action.Live, hit!.Kind);
    }

    [Fact]
    public void MessageDialogLayout_NearestExclusionLines_AndFontMetricsWhenGamePresent()
    {
        Assert.Equal(0, OriginalMessageDialogLayout.NearestExclusionLines(0, 16));
        Assert.Equal(3, OriginalMessageDialogLayout.NearestExclusionLines(45, 16));

        var gameDir = TestGameLocator.Locate();
        if (gameDir is null)
        {
            return;
        }

        var content = new GameContent(gameDir);
        Assert.False(string.IsNullOrWhiteSpace(content.Language.Name));

        var fontBytes = content.Read("UIGraphics/Fonts/variablesans_12.ffn");
        var font = new SimsBitmapFont(fontBytes);
        var result = OriginalMessageDialogLayout.Solve(new OriginalMessageDialogLayout.Input(
            viewport: new CGSize(800, 600),
            titleText: "Test Dialog",
            titleSize: new CGSize(100, font.LineHeight),
            titleLineHeight: font.LineHeight,
            messageText: "Hello from The Sims Native C# test suite.",
            bodyFont: font,
            buttonLabelWidths: [40, 50]));

        Assert.Equal(2, result.ButtonRects.Count);
        Assert.True(result.Rect.Width >= 200);
        Assert.True(result.Rect.Height >= 80);
    }

    [Fact]
    public void PngCodec_And_Sha256_RoundTripCorrectly()
    {
        byte[] pixels =
        [
            255, 0, 0, 255,   0, 255, 0, 128,
            0, 0, 255, 255,   255, 255, 255, 0,
        ];
        byte[] encoded = PNGEncoder.Encode(pixels, 2, 2);
        var decoded = new PNGImage(encoded, 2, 2);
        Assert.Equal(2, decoded.Width);
        Assert.Equal(2, decoded.Height);
        Assert.Equal(pixels, decoded.Rgba);

        Assert.Equal(
            "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824",
            SHA256Digest.Hex(Encoding.UTF8.GetBytes("hello")));
    }

    [Fact]
    public void BuildBrushes_HouseholdCreation_And_SceneOrdering_BehaveDeterministically()
    {
        var rect = FloorBrushRectangle.Create(2, 5, 4, 3);
        Assert.NotNull(rect);
        Assert.Equal(2, rect!.X);
        Assert.Equal(3, rect.Y);
        Assert.Equal(2, rect.Width);
        Assert.Equal(2, rect.Height);
        Assert.Equal(9, rect.TileCount);
        Assert.Equal(new Vector2(0.5f, 0.0f), FloorBrushRectangle.CornerUV(0, 0));

        var buildableJson = JsonDocument.Parse("""{"width":2,"height":2,"buildable":[true,false,false,true],"buildableLevel2":[false,true,true,false]}""").RootElement;
        var map = new Dictionary<string, JsonElement>(StringComparer.Ordinal);
        foreach (var p in buildableJson.EnumerateObject())
            map[p.Name] = p.Value.Clone();
        var area = BuildableArea.Create(map);
        Assert.NotNull(area);
        Assert.True(area!.Contains(new GroundTile(0, 0)));
        Assert.False(area.Contains(new GroundTile(1, 0)));
        var area2 = BuildableArea.Create(map, "buildableLevel2");
        Assert.NotNull(area2);
        Assert.False(area2!.Contains(new GroundTile(0, 0)));
        Assert.True(area2.Contains(new GroundTile(1, 0)));

        var terrainVerts = new[]
        {
            new LotScene.TerrainVertex(100, 100, 0, 0, 0, 0, 0, 0, 0),
            new LotScene.TerrainVertex(132, 116, 0, 0, 0, 0, 0, 0, 0),
            new LotScene.TerrainVertex(100, 132, 0, 0, 0, 0, 0, 0, 0),
            new LotScene.TerrainVertex(100, 132, 0, 0, 0, 0, 0, 0, 0),
            new LotScene.TerrainVertex(68, 116, 0, 0, 0, 0, 0, 0, 0),
            new LotScene.TerrainVertex(100, 100, 0, 0, 0, 0, 0, 0, 0),
        };
        var placementScene = new LotScene
        {
            SchemaVersion = 1,
            House = 1,
            Width = 640,
            Height = 480,
            LotWidth = 1,
            LotHeight = 1,
            ViewLevel = 1,
            Textures = [],
            Sprites = [],
            Limitations = [],
            TerrainVertices = terrainVerts,
        };
        var multiLevelPreview = new PlacementPreview
        {
            SchemaVersion = 1,
            Valid = true,
            Status = "Success",
            Tiles = [new PlacementPreview.Tile(0, 0, 1), new PlacementPreview.Tile(0, 0, 2)],
        };
        var diamonds = multiLevelPreview.TileDiamonds(placementScene);
        Assert.Equal(2, diamonds.Count);
        Assert.Equal(1, diamonds[0].Level);
        Assert.Equal(100f, diamonds[0].Top.Y);
        Assert.Equal(2, diamonds[1].Level);
        Assert.Equal(100f - PlacementPreview.StoryLiftPerLevel, diamonds[1].Top.Y);

        var shiftedDiamonds = multiLevelPreview.TileDiamonds(placementScene, new Vector2(0.25f, -0.25f));
        Assert.Equal(116f, shiftedDiamonds[0].Top.X, 3);
        Assert.Equal(100f, shiftedDiamonds[0].Top.Y, 3);

        var picker = GroundTilePicker.Create(placementScene)!;
        var hitTri1 = picker.Hit(new Vector2(116f, 116f));
        Assert.NotNull(hitTri1);
        Assert.Equal(12, hitTri1!.Value.SubX);
        Assert.Equal(4, hitTri1.Value.SubY);
        Assert.Equal(12, hitTri1.Value.PlacementX);
        Assert.Equal(4, hitTri1.Value.PlacementY);

        var hitTri2 = picker.Hit(new Vector2(84f, 116f));
        Assert.NotNull(hitTri2);
        Assert.Equal(4, hitTri2!.Value.SubX);
        Assert.Equal(12, hitTri2.Value.SubY);

        Assert.True(HouseholdCreationRequest.AllowsFamilyNameInput("Goth"));
        Assert.False(HouseholdCreationRequest.AllowsFamilyNameInput("Bad/Name"));
        Assert.True(HouseholdCreationRequest.CanInsert("Bella", "", HouseholdCreationRequest.TextField.FirstName));
        Assert.False(HouseholdCreationRequest.CanInsert("X", new string('A', 25), HouseholdCreationRequest.TextField.FirstName));

        var sceneJson = """
        {
          "schemaVersion": 1,
          "house": 5,
          "width": 640,
          "height": 480,
          "textures": [{"file": "t.rgba", "width": 64, "height": 64}],
          "sprites": [
            {"objectID": 10, "level": 1, "layer": 0, "depth": 5.0, "texture": 0, "x": 0, "y": 0, "width": 64, "height": 64, "flip": false},
            {"objectID": 11, "level": 1, "layer": 0, "depth": 2.0, "texture": 0, "x": 0, "y": 0, "width": 64, "height": 64, "flip": false}
          ],
          "limitations": []
        }
        """;
        var scene = JsonSerializer.Deserialize<LotScene>(sceneJson);
        Assert.NotNull(scene);
        var order = SceneDrawItem.Ordered(scene!);
        Assert.Equal(2, order.Count);
        Assert.Equal(1, order[0].Index);
        Assert.Equal(0, order[1].Index);

        Assert.True(PluginDeclaration.IsSupportedAPIVersion(1));
        Assert.False(PluginDeclaration.IsSupportedAPIVersion(99));
        Assert.Equal(1, InstalledGameLanguage.EnglishUS.Code);
    }

    [Fact]
    public void PhotoAlbum_HandlesMissingDirectorySafely()
    {
        var temp = Path.Combine(Path.GetTempPath(), "sims-album-test-" + Guid.NewGuid().ToString("N"));
        try
        {
            var album = new PhotoAlbum(temp);
            Assert.Empty(album.Photos);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [InstalledFact]
    public void NeighborhoodReturnKeepsTheLotBehindTheBusyCursorUntilTheMapIsReady()
    {
        var ui = new LiveUI(new GameContent(E2E.E2EHarness.RequireGameDir()));
        var canvas = new Vector2(1024, 768);
        ui.BeginNeighborhoodReturn();
        Assert.True(ui.Loading);
        Assert.False(ui.ShowsLot);
        Assert.True(ui.DrawsLot);
        Assert.Empty(ui.Draws(canvas, 1, speed: 0));

        ui.Loading = false;
        Assert.False(ui.ReturningToNeighborhood);
        ui.Loading = true;
        Assert.False(ui.DrawsLot);
        Assert.NotEmpty(ui.Draws(canvas, 1, speed: 0));
    }

    [InstalledFact]
    public void LiveUI_LiveModeLocked_DisablesLiveControlWhileKeepingBuyAndBuildEnabled()
    {
        var gameDir = SimsEngine.Tests.E2E.E2EHarness.RequireGameDir();

        var ui = new LiveUI(new GameContent(gameDir));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Live));
        Assert.True(ui.IsSelected(OriginalUniversalControl.Action.Live));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Buy));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Build));

        ui.LiveModeLocked = true;
        Assert.False(ui.IsControlEnabled(OriginalUniversalControl.Action.Live));
        Assert.False(ui.IsSelected(OriginalUniversalControl.Action.Live));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Buy));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Build));

        ui.LiveModeLocked = false;
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Live));
        Assert.True(ui.IsSelected(OriginalUniversalControl.Action.Live));
    }

    [InstalledFact]
    public void LiveUI_EmergencyBuyBuildLocked_DisablesBuyAndBuildIndependentlyOfAwayLock()
    {
        var gameDir = SimsEngine.Tests.E2E.E2EHarness.RequireGameDir();

        var ui = new LiveUI(new GameContent(gameDir));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Buy));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Build));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Live));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Options));

        ui.EmergencyBuyBuildLocked = true;
        Assert.False(ui.IsControlEnabled(OriginalUniversalControl.Action.Buy));
        Assert.False(ui.IsControlEnabled(OriginalUniversalControl.Action.Build));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Live));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Options));

        ui.AwayBuyBuildLocked = true;
        ui.EmergencyBuyBuildLocked = false;
        Assert.False(ui.IsControlEnabled(OriginalUniversalControl.Action.Buy));
        Assert.False(ui.IsControlEnabled(OriginalUniversalControl.Action.Build));

        ui.AwayBuyBuildLocked = false;
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Buy));
        Assert.True(ui.IsControlEnabled(OriginalUniversalControl.Action.Build));
    }

    [Fact]
    public void FloorBrushSelection_RoomFill_RejectsExteriorAndWaterWhilePreservingIndoorRooms()
    {
        static LotScene CreateScene(
            int level = 1,
            IReadOnlyList<LotScene.Mesh>? meshes = null,
            int[]? rooms = null,
            byte[]? diagonals = null,
            float[]? lifts = null)
        {
            const int width = 8;
            const int height = 8;
            var verts = new LotScene.TerrainVertex[width * height * 6];
            for (int y = 0; y < height; y++)
            {
                for (int x = 0; x < width; x++)
                {
                    int start = (y * width + x) * 6;
                    for (int c = 0; c < 6; c++)
                    {
                        verts[start + c] = new LotScene.TerrainVertex(x * 100 + c, y * 100 + c, 0, 0, 0, 0, 0, 0, 0);
                    }
                }
            }

            return new LotScene
            {
                SchemaVersion = 1,
                House = 1,
                Width = 640,
                Height = 480,
                LotWidth = width,
                LotHeight = height,
                ViewLevel = level,
                Textures = [],
                Sprites = [],
                FloorRooms = rooms,
                FloorDiagonals = diagonals,
                FloorLifts = lifts,
                Meshes = meshes ?? [],
                PlacementVertices = verts,
                Limitations = [],
            };
        }

        static LotScene.Mesh MakeFloorMesh(int x, int y, int level, int? room, ushort pattern = 1, bool water = false) => new()
        {
            Texture = 0,
            ObjectID = 0,
            Depth = 0,
            Vertices = [],
            Level = level,
            Room = room,
            Floor = new LotScene.FloorSurface(
                x,
                y,
                pattern,
                half: 0,
                water: water ? new LotScene.WaterSurface(0, 0x410, []) : null,
                level: level),
        };

        static int[] Rooms(int outside, params (int X, int Y, int First, int Second)[] tiles)
        {
            var rooms = new int[8 * 8 * 2];
            Array.Fill(rooms, outside);
            foreach (var (x, y, first, second) in tiles)
            {
                rooms[(y * 8 + x) * 2] = first;
                rooms[(y * 8 + x) * 2 + 1] = second;
            }

            return rooms;
        }

        var bareGroundScene = CreateScene();
        var bareTile = FloorBrushRectangle.Create(2, 2, 2, 2)!;
        var bareShift = FloorBrushSelection.Create(bareTile, half: 0, roomFill: true)!;
        Assert.Empty(bareShift.TexturedGeometry(bareGroundScene));
        Assert.Empty(bareShift.Geometry(bareGroundScene));
        Assert.Equal(6, FloorBrushSelection.Create(bareTile, half: 0, roomFill: false)!.TexturedGeometry(bareGroundScene).Count);

        var perimeterTile = FloorBrushRectangle.Create(0, 0, 0, 0)!;
        Assert.Empty(FloorBrushSelection.Create(perimeterTile, half: 0, roomFill: true)!.TexturedGeometry(bareGroundScene));

        Assert.Empty(bareShift.TexturedGeometry(CreateScene(rooms: Rooms(0))));
        Assert.Empty(bareShift.TexturedGeometry(CreateScene(level: 2, rooms: Rooms(0x400))));
        Assert.Empty(bareShift.TexturedGeometry(CreateScene(rooms: Rooms(0xFF))));

        var poolScene = CreateScene(
            meshes: [MakeFloorMesh(2, 2, level: 1, room: 1, pattern: 65535, water: true)],
            rooms: Rooms(0, (2, 2, 1, 1)));
        Assert.Empty(bareShift.TexturedGeometry(poolScene));

        const int kitchen = 1;
        const int hall = 2;
        var diagonals = new byte[64];
        diagonals[4 * 8 + 3] = 32;
        var lifts = new float[128];
        lifts[(4 * 8 + 3) * 2] = 30f;
        var house = CreateScene(
            rooms: Rooms(0, (2, 2, hall, hall), (3, 3, kitchen, kitchen), (4, 3, kitchen, kitchen), (3, 4, kitchen, hall)),
            diagonals: diagonals,
            lifts: lifts);
        var indoorShift = FloorBrushSelection.Create(FloorBrushRectangle.Create(3, 3, 3, 3)!, half: 0, roomFill: true)!;
        var kitchenFill = indoorShift.TexturedGeometry(house);
        Assert.Equal(15, kitchenFill.Count);
        Assert.Contains(kitchenFill, item => item.Vertex.X == 300 && item.Vertex.Y == 370);
        Assert.Equal(9, bareShift.TexturedGeometry(house).Count);
        var hallHalf = FloorBrushSelection.Create(FloorBrushRectangle.Create(3, 4, 3, 4)!, half: 2, roomFill: true)!;
        Assert.Equal(9, hallHalf.TexturedGeometry(house).Count);

        var stairwell = CreateScene(
            rooms: Rooms(0, (2, 2, hall | 0x10000, hall | 0x10000), (3, 2, hall, hall)));
        Assert.Equal(6, bareShift.TexturedGeometry(stairwell).Count);
    }

    [InstalledFact]
    public void LiveUI_PausedBanner_MatchesOriginalVisibilityTimingAndFontMetrics()
    {
        var gameDir = SimsEngine.Tests.E2E.E2EHarness.RequireGameDir();

        bool priorSharp = SimsBitmapFont.SharpTextEnabled;
        try
        {
            var content = new GameContent(gameDir);
            var ui = new LiveUI(content);
            double clock = 100.0;
            ui.Clock = () => clock;

            Assert.False(string.IsNullOrWhiteSpace(ui.Strings.PausedText()));
            Assert.Equal(3.0, ui.Strings.PausedTimeoutSeconds());

            if (content.Language.Code == 1)
            {
                Assert.Equal("Paused", ui.Strings.PausedText());
                Assert.Equal(56, ui.PauseFont.LineHeight);
                Assert.InRange(ui.PauseFont.CapInkSpanPx, 46f, 51f);
                Assert.InRange(ui.PauseFont.CapTopPx, 2f, 8f);
                Assert.True(ui.PauseFont.CanRenderText("Paused"));
                Assert.False(ui.PauseFont.CanRenderText("Pysäytetty"));
            }

            var canvas = new Vector2(800f, 600f);

            ui.ApplySharpText(false);
            _ = ui.Draws(canvas, 1.0f, speed: 1);
            Assert.False(ui.IsPausedBannerVisible);

            var pausedDraws = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            var classicRect = Assert.NotNull(ui.PausedBannerRect(new CGSize(800, 600)));
            Assert.Equal(16.0, classicRect.MinY);
            if (content.Language.Code == 1)
                Assert.Equal(298.0, classicRect.MinX);
            Assert.Contains(pausedDraws, d =>
                Math.Abs(d.Rect.X - (float)classicRect.MinX) < 0.01f &&
                Math.Abs(d.Rect.Y - (float)classicRect.MinY) < 0.01f);

            clock += 10.0;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);

            _ = ui.Draws(canvas, 1.0f, speed: 3);
            Assert.False(ui.IsPausedBannerVisible);

            ui.BuyMode = true;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            clock += 2.9;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            clock += 0.2;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.False(ui.IsPausedBannerVisible);

            ui.BuyMode = false;
            ui.BuildMode = true;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            clock += 3.1;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.False(ui.IsPausedBannerVisible);

            ui.BuildMode = false;
            ui.Camera.Visible = true;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            clock += 3.1;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.False(ui.IsPausedBannerVisible);

            ui.Camera.Visible = false;
            ui.OptionsMode = true;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            clock += 15.0;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);

            ui.OptionsMode = false;
            _ = ui.Draws(canvas, 1.0f, speed: 1);
            Assert.False(ui.IsPausedBannerVisible);

            ui.ApplySharpText(true);
            var sharpPausedDraws = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.True(ui.IsPausedBannerVisible);
            var sharpRect = Assert.NotNull(ui.PausedBannerRect(new CGSize(800, 600)));
            Assert.Equal(16.0, sharpRect.MinY);
            Assert.Contains(sharpPausedDraws, d =>
                Math.Abs(d.Rect.X - (float)sharpRect.MinX) < 0.01f &&
                Math.Abs(d.Rect.Y - (float)sharpRect.MinY) < 0.01f);

            ui.Loading = true;
            _ = ui.Draws(canvas, 1.0f, speed: 0);
            Assert.False(ui.IsPausedBannerVisible);
        }
        finally
        {
            SimsBitmapFont.SharpTextEnabled = priorSharp;
        }
    }
}
