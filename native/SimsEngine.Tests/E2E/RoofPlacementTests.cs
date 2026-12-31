using System.Numerics;
using System.Text.Json;
using SimsEngine.World;
using SimsSDL.Core;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class RoofPlacementTests
{
    private static JsonElement Run(ServerSession session, string op, object? args = null)
    {
        var response = session.HandleJson(op, args);
        Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        return response.GetProperty("result");
    }

    private static void BuildWing(ServerSession session, bool raised)
    {
        session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
        Run(session, "mode", new { mode = "build" });
        Run(session, "view", new { editing = true });
        var room = new { command = "WALL_RECT", x = 20, y = 33, x2 = 8, y2 = 7, level = 1, style = 1, pattern = 0 };
        Assert.True(Run(session, "architecture", room).GetProperty("applied").GetBoolean());
        if (raised)
            Assert.True(Run(session, "architecture", new
            {
                command = "FOUNDATION_HOUSE", x = 22, y = 36, x2 = 0, y2 = 0, level = 1, height = 4, pattern = 21
            }).GetProperty("applied").GetBoolean());
        Run(session, "level", new { value = 2 });
        var upper = room with { level = 2, x = 21, y = 34, x2 = 6, y2 = 4 };
        Assert.True(Run(session, "architecture", upper).GetProperty("applied").GetBoolean());
        Run(session, "roofs", new { visible = true, level = 2 });
        Run(session, "roof", new { auto = (int)AutoRoofStyle.None, pitch = 0.6f, trim = 2, trimColor = 1 });
    }

    private static readonly object Hip = new { x = 20, y = 36, width = 8, depth = 4, level = 1, shape = (int)RoofShape.Hip };

    [InstalledFact]
    public void PreviewShowsTheFinishedSlopesTrimAndIntersectionsAndDoesNotTouchHistory()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var session = new ServerSession(profile, 5);
        BuildWing(session, false);
        LotScene.Mesh[] Roofs() => LotScene.Load(session.LatestScenePath()).Scene.Meshes!.Where(m => m.Roof is not null).ToArray();
        JsonElement Roof(object args) => Run(session, "roof", args);
        var empty = new { preview = (object?)null };
        var covered = new { x = 22, y = 35, width = 2, depth = 2, level = 1, shape = (int)RoofShape.Hip };
        var budget = session.State().GetProperty("budget").GetInt32();
        var preview = Roof(new { preview = Hip });
        Assert.True(preview.GetProperty("previewChanged").GetBoolean());
        Assert.False(preview.GetProperty("changed").GetBoolean());
        Assert.Equal(budget, preview.GetProperty("budget").GetInt32());
        Assert.Contains(Roofs(), m => m.Roof!.Part == "shingle");
        Assert.False(Roof(new { preview = Hip }).GetProperty("previewChanged").GetBoolean());
        Assert.NotEmpty(Roof(new { preview = covered }).GetProperty("refusal").GetString()!);
        Assert.Empty(Roofs());
        Assert.False(Roof(new { draw = covered }).GetProperty("changed").GetBoolean());
        Roof(new { preview = Hip });
        Roof(empty);
        Assert.Empty(Roofs());
        Assert.True(Roof(new { draw = Hip }).GetProperty("changed").GetBoolean());
        Run(session, "undo");
        Assert.Empty(Roofs());
        Assert.True(Roof(new { preview = Hip }).GetProperty("canRedo").GetBoolean());
        var shown = Roofs();
        Run(session, "redo");
        SameGeometry(shown, Roofs());
        var gable = new { x = 20, y = 33, width = 2, depth = 7, level = 1, shape = (int)RoofShape.Gable };
        Roof(new { preview = gable });
        var joined = Roofs();
        Assert.True(Roof(new { draw = gable, preview = (object?)null }).GetProperty("changed").GetBoolean());
        SameGeometry(joined, Roofs());
        Roof(new { preview = new { x = 25, y = 39, width = 1, depth = 1, level = 1, erase = true } });
        Assert.Contains(Roofs(), m => m.Roof!.Part == "edge" && m.Tint is not null);
        Roof(empty);
        SameGeometry(joined, Roofs());
        var target = joined.SelectMany(m => m.RoofPieces ?? []).First(range => range.Piece.Shape == RoofShape.Gable).Piece;
        var picked = Roof(new { pick = target, draw = Hip });
        Assert.False(picked.GetProperty("changed").GetBoolean());
        Assert.Equal((int)RoofShape.Gable, picked.GetProperty("roofSelected").GetProperty("shape").GetInt32());
        var eraser = new { x = 20, y = 39, width = 1, depth = 1, level = 1, erase = true, hover = true, target };
        Roof(new { preview = eraser });
        Assert.Contains(Roofs(), m => m.Roof!.Part == "edge" && m.Tint is not null);
        var removed = Roof(new { erase = eraser, preview = (object?)null });
        Assert.Equal(1, removed.GetProperty("erased").GetInt32());
        Assert.Equal(JsonValueKind.Null, removed.GetProperty("roofSelected").ValueKind);
        SameGeometry(shown, Roofs());
        Run(session, "undo");
        SameGeometry(joined, Roofs());
        Run(session, "undo");
        SameGeometry(shown, Roofs());
    }

    private static void SameGeometry(LotScene.Mesh[] expected, LotScene.Mesh[] actual)
    {
        Assert.NotEmpty(expected);
        Assert.Equal(expected.Length, actual.Length);
        foreach (var (a, b) in expected.Zip(actual))
        {
            Assert.Equal(a.Level, b.Level);
            Assert.Equal(a.Roof, b.Roof);
            Assert.Equal(a.RoofPieces, b.RoofPieces);
            Assert.Equal(a.RoofHeights, b.RoofHeights);
            Assert.Equal(a.Tint, b.Tint);
            Assert.Equal(a.Vertices, b.Vertices);
        }
    }

    [InstalledTheory]
    [InlineData(0, 36)]
    [InlineData(2, 35)]
    public void DormerFollowsTheVisibleFaceOfTheRidge(int rotation, int y)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var session = new ServerSession(profile, 5);
        BuildWing(session, true);
        var host = new DrawnRoof(2, 21, 34, 6, 4, RoofShape.Gable, 0);
        Run(session, "roof", new { draw = host });
        Run(session, "cameraOrientation", new { value = rotation });
        var (scene, pixels) = LotScene.Load(session.LatestScenePath());
        var ground = scene.ConstructionVertices!.Skip((y * scene.LotWidth!.Value + 24) * 6).Take(6).ToArray();
        var rise = (1.5f + RoofShapeMesh.Eave) * 0.6f;
        var onRoof = new Vector2((ground.Min(v => v.X) + ground.Max(v => v.X)) / 2,
            (ground.Min(v => v.Y) + ground.Max(v => v.Y)) / 2 - PlacementPreview.StoryLiftPerLevel - rise * 40);
        var hit = new ScenePicker(scene, pixels).Hit(onRoof, LotZoom.Near);
        Assert.Equal(2, hit?.RoofLevel);
        Assert.Equal(new GroundTile(24, y), hit?.RoofTile);
        var place = new DrawnRoof(2, 24, y, 1, 1, RoofShape.Dormer, 0);
        Run(session, "roof", new { preview = place });
        LotScene.Mesh[] Roofs() => LotScene.Load(session.LatestScenePath()).Scene.Meshes!.Where(m => m.Roof is not null).ToArray();
        var shown = Roofs();
        var surface = Assert.Single(shown, m => m.Roof?.Part == "surface");
        var dormer = Assert.Single(surface.RoofPieces!, r => r.Piece.Shape == RoofShape.Dormer).Piece;
        Assert.Equal((24, rotation == 0 ? 36 : 34, 1, 2), (dormer.X, dormer.Y, dormer.Width, dormer.Depth));
        Assert.True(Run(session, "roof", new { draw = place }).GetProperty("changed").GetBoolean());
        SameGeometry(shown, Roofs());
        Assert.False(Run(session, "roof", new { draw = place }).GetProperty("changed").GetBoolean());
    }

    [InstalledTheory]
    [InlineData(false)]
    [InlineData(true)]
    public void ShinglesStopAtTheUpstairsWallViewedFromEitherSide(bool raised)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var session = new ServerSession(profile, 5);
        BuildWing(session, raised);
        Assert.True(Run(session, "roof", new { draw = Hip }).GetProperty("changed").GetBoolean());
        for (int rotation = 0; rotation < 4; rotation++)
        {
            Run(session, "cameraOrientation", new { value = rotation });
            var (scene, pixels) = LotScene.Load(session.LatestScenePath());
            var slope = Assert.Single(scene.Meshes!, mesh => mesh.Roof?.Part == "surface");
            Assert.Equal(RoofShape.Hip, Assert.Single(slope.RoofPieces!).Piece.Shape);
            var picker = new ScenePicker(scene, pixels);
            int width = scene.LotWidth!.Value;
            var camera = new SimsSimulation.LotCamera(rotation, width, width);
            Vector2 Center(int x, int y)
            {
                var tile = scene.ConstructionVertices!.Skip((y * width + x) * 6).Take(6).ToArray();
                return new Vector2((tile.Min(v => v.X) + tile.Max(v => v.X)) / 2, (tile.Min(v => v.Y) + tile.Max(v => v.Y)) / 2);
            }
            var ground = GroundTilePicker.Create(scene)!;
            var corner = new GroundTile(rotation is 0 or 1 ? 27 : 20, rotation is 0 or 3 ? 39 : 33);
            Assert.Equal((corner, 1), ground.RoofAt(Center(corner.X, corner.Y)));
            Assert.Equal((new GroundTile(24, 36), 2), ground.RoofAt(Center(24, 36) - new Vector2(0, PlacementPreview.StoryLiftPerLevel)));
            var center = Center(24, 38);
            foreach (var x in new[] { 24.25f, 24.5f, 24.75f })
            foreach (var distance in new[] { 0.1f, 0.2f })
            {
                var height = (2 + RoofShapeMesh.Eave - distance) * 0.6f;
                var sample = center + camera.Project(x, 38 + distance, height * 40) - camera.Project(24.5f, 38.5f);
                foreach (var zoom in new[] { LotZoom.Far, LotZoom.Medium, LotZoom.Near })
                {
                    var hit = picker.Hit(sample, zoom);
                    var wall = hit?.Style == 1 || hit?.Wall is not null;
                    Assert.True(wall == (rotation is 1 or 2), $"Camera {rotation}, {zoom}, x={x}, offset={distance}, hit={hit}");
                    if (!wall)
                    {
                        Assert.True(hit?.RoofPiece?.Shape == RoofShape.Hip,
                            $"Expected roof at camera {rotation}, {zoom}, x={x}, offset={distance}, hit={hit}");
                        Assert.Equal(new GroundTile(24, 38), hit?.RoofTile);
                    }
                }
            }
        }
    }

    [InstalledFact]
    public void DormerWindowShowsItsPriceAndChargesOnlyOnPlacement()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var session = new ServerSession(profile, 5);
        BuildWing(session, false);
        var host = new DrawnRoof(2, 21, 34, 6, 4, RoofShape.Gable, 1);
        Run(session, "roof", new { pitch = 1.2f, draw = host });
        var budget = session.State().GetProperty("budget").GetInt32();
        var windows = Run(session, "catalogPage", new { category = 9, offset = 0, count = 12 }).GetProperty("items");
        foreach (var item in windows.EnumerateArray())
        {
            var price = item.GetProperty("price").GetInt32();
            if (price <= 0) continue;
            var place = new DrawnRoof(2, 25, 36, 1, 1, RoofShape.Dormer, 0, Window: item.GetProperty("guid").GetUInt32());
            var preview = Run(session, "roof", new { preview = place });
            Assert.False(preview.GetProperty("changed").GetBoolean());
            Assert.Equal(budget, preview.GetProperty("budget").GetInt32());
            if (preview.GetProperty("refusal").ValueKind == JsonValueKind.String) continue;
            Assert.Equal(price, preview.GetProperty("previewCost").GetInt32());
            var paid = Run(session, "roof", new { draw = place, preview = (object?)null });
            Assert.Equal(price, paid.GetProperty("charge").GetInt32());
            Assert.Equal(budget - price, paid.GetProperty("budget").GetInt32());
            Assert.Equal(budget, Run(session, "undo").GetProperty("budget").GetInt32());
            Assert.Equal(budget - price, Run(session, "redo").GetProperty("budget").GetInt32());
            return;
        }
        Assert.Fail("No catalog window fit the dormer.");
    }
}
