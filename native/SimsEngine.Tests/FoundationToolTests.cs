using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.Tests.E2E;
using SimsEngine.World;
using SimsSimulation;

namespace SimsEngine.Tests;

[Collection("Neighborhoods")]
public sealed class FoundationPorchTests
{
    private static System.Text.Json.JsonElement Command(ServerSession session, string op, object? args = null)
    {
        for (var i = 0; i < 16 && session.World!.HasVisibleBlockingDialog; i++)
        {
            var dialog = session.World.DialogRecords.First(d => d.Visible && d.Blocking && d.State < 2);
            session.HandleJson("dialogResponse", new { token = dialog.Token, code = 0 });
        }
        var response = session.HandleJson(op, args);
        Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        return response.GetProperty("result");
    }

    [InstalledTheory]
    [InlineData(0xd5ca5425u, 4)]
    [InlineData(0x65274a4fu, 6)]
    [InlineData(0xbb83a08au, 0)]
    public void GardenPlantsShareTheGroundBelowAWindow(uint plant, int height)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var session = new ServerSession(profile, 5);
        System.Text.Json.JsonElement Run(string op, object? args = null) => Command(session, op, args);

        Run("mode", new { mode = "build" });
        Run("view", new { editing = true });
        session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
        Run("architecture", new { command = "WALL_RECT", x = 19, y = 33, x2 = 4, y2 = 4, level = 1, style = 1 });
        if (height > 0)
            Run("architecture", new { command = "FOUNDATION_HOUSE", x = 21, y = 35, x2 = 0, y2 = 0, level = 1, height, pattern = 21 });
        var window = new { guid = 0x2256ba70u, x = 21 * 16 + 8, y = 37 * 16 + 8, direction = 16, level = 1 };
        var garden = window with { guid = plant, direction = 1 };
        Run("buyObject", window);
        Assert.True(Run("previewObject", garden).GetProperty("valid").GetBoolean());
        Run("buyObject", garden);
        Assert.False(Run("previewObject", garden).GetProperty("valid").GetBoolean());
        Assert.False(Run("previewObject", window).GetProperty("valid").GetBoolean());
        Run("save", new { slot = "garden", lot = true });
        Run("load", new { slot = "garden" });
        var objects = session.World!.ObjectsAtTile(21, 37, 1).ToArray();
        Assert.Contains(objects, o => o.TypeRecord?.Key == unchecked((int)plant));
        Assert.Contains(objects, o => (o[ObjectData.FlagField2] & 0x4000) != 0);
    }

    [InstalledTheory]
    [InlineData(0x92c87dc0u, 16, true)]
    [InlineData(0x8dab571fu, 16, true)]
    [InlineData(0x88417facu, 16, true)]
    [InlineData(0x22dd513cu, 16, true)]
    [InlineData(0x84e0774cu, 16, false)]
    [InlineData(0xd5ca5425u, 1, false)]
    public void OutsideObjectsHangFromTheRaisedWallAndOthersStayOnTheGround(uint guid, int direction, bool hangs)
    {
        float[] Drops(int height)
        {
            using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
            InMemorySessionAssets.EnableRoot(profile.Session);
            try
            {
                using var session = new ServerSession(profile, 5);
                Command(session, "mode", new { mode = "build" });
                Command(session, "view", new { editing = true });
                Command(session, "walls", new { mode = "up" });
                session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
                Command(session, "architecture", new { command = "WALL_RECT", x = 19, y = 33, x2 = 4, y2 = 4, level = 1, style = 1 });
                if (height > 0)
                    Command(session, "architecture", new { command = "FOUNDATION_HOUSE", x = 21, y = 35, x2 = 0, y2 = 0, level = 1, height, pattern = 21 });
                var spots = from y in Enumerable.Range(37, 4)
                            from x in Enumerable.Range(20, 3)
                            select new { guid, x = x * 16 + 8, y = y * 16 + 8, direction, level = 1 };
                var at = spots.First(spot => Command(session, "previewObject", spot).GetProperty("valid").GetBoolean());
                var id = Command(session, "buyObject", at).GetProperty("objectID").GetInt16();
                var parts = session.World.MultiTileMembers(session.World.ObjectById(id)!).Select(part => part.Id).ToHashSet();
                Assert.True(InMemorySessionAssets.TryGetPayload<SceneExporter.ExportedLotScene>(session.LatestScenePath(), out var scene));
                var wall = scene!.Sprites.First(s => s.Wall is { X: 20, Y: 37, Direction: 1, Level: 1 });
                var drops = scene.Sprites.Where(s => parts.Contains(s.ObjectID)).Select(s => s.Y - wall.Y).Order().ToArray();
                Assert.NotEmpty(drops);
                return drops;
            }
            finally
            {
                InMemorySessionAssets.DisableAndClearRoot(profile.Session);
            }
        }

        var level = Drops(0);
        foreach (var height in LotFoundation.HeightChoices)
        {
            var raised = Drops(height);
            Assert.Equal(level.Length, raised.Length);
            Assert.All(level.Zip(raised), pair => Assert.InRange(pair.Second - pair.First,
                hangs ? -1f : height * 5f, hangs ? 1f : height * LotFoundation.UnitHeight + 1f));
        }
    }

    [InstalledFact]
    public void DiagonalFoundationLeavesGrassOnTheOutsideHalfBesideTheFlowers()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        InMemorySessionAssets.EnableRoot(profile.Session);
        try
        {
            using var session = new ServerSession(profile, 5);
            Command(session, "mode", new { mode = "build" });
            Command(session, "view", new { editing = true });
            session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
            Command(session, "architecture", new { command = "FOUNDATION_HOUSE", x = 25, y = 25, x2 = 0, y2 = 0, level = 1, height = 4, pattern = 21 });
            var foundation = session.World.LotFoundation!;
            var raised = foundation.RaisedHalf(26, 31);
            Assert.InRange(raised, 1, 4);
            Assert.True(InMemorySessionAssets.TryGetPayload<SceneExporter.ExportedLotScene>(session.LatestScenePath(), out var scene));
            int start = (31 * scene!.LotSize + 26) * 6;
            Assert.All(scene.Terrain[start..(start + 6)], vertex =>
            {
                Assert.InRange(vertex.GrassDepth, 0.001f, 0.999f);
                Assert.InRange((int)vertex.GrassHalf, 1, 4);
                Assert.Equal(0f, foundation.HalfLift(26, 31, vertex.GrassHalf));
            });
        }
        finally
        {
            InMemorySessionAssets.DisableAndClearRoot(profile.Session);
        }
    }

    [InstalledFact]
    public void RaisedBedroomFloorStaysBehindTheWallAtThePorch()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        InMemorySessionAssets.EnableRoot(profile.Session);
        try
        {
            using var session = new ServerSession(profile, 5);
            Command(session, "mode", new { mode = "build" });
            Command(session, "view", new { editing = true });
            Command(session, "walls", new { mode = "down" });
            session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
            Command(session, "architecture", new { command = "FOUNDATION_HOUSE", x = 25, y = 25, x2 = 0, y2 = 0, level = 1, height = 4, pattern = 21 });

            var path = session.LatestScenePath();
            Assert.True(InMemorySessionAssets.TryGetPayload<SceneExporter.ExportedLotScene>(path, out var scene));
            var floor = Assert.Single(scene!.Meshes, m => m.Floor is { X: 25, Y: 21, Level: 1 });
            var slab = Assert.Single(scene.Meshes, m => m.FoundationTop is [25, 21, 0]);
            var wall = Assert.Single(scene.Sprites, s => s.Wall is { X: 26, Y: 21, Direction: 0, Level: 1 });
            var map = scene.Textures[wall.Near!.DepthTexture!.Value];
            var depths = InMemorySessionAssets.ReadAllBytes(Path.Combine(Path.GetDirectoryName(path)!, map.File));
            var foot = depths[^map.Width];
            var wallDepth = float.Lerp(wall.DepthNear!.Value, wall.DepthFar!.Value, foot / 254f);
            var corner = floor.Vertices.MaxBy(v => v.Y);
            Assert.Equal(wall.X, corner.X);
            Assert.True(wallDepth < corner.Z);
            Assert.True(corner.Z < slab.Vertices.MaxBy(v => v.Y).Z);

            var side = Assert.Single(scene.Meshes, m => m.FoundationSide is [25, 20, 2]);
            var fence = Assert.Single(scene.Sprites, s => s.ArchitectureDepth is { X: 26, Y: 20, Style: 13, Level: 1 });
            var floorEdge = Assert.Single(scene.Meshes, m => m.Floor is { X: 25, Y: 20, Level: 1 }).Vertices.Max(v => v.X);
            var wallEdge = Assert.Single(scene.Sprites, s => s.Wall is { X: 26, Y: 20, Direction: 0, Level: 1 });
            Assert.Equal(floorEdge, wallEdge.X + wallEdge.Width);
            Assert.Equal(floorEdge, side.Vertices.Max(v => v.X));
            Assert.Equal(floorEdge, fence.X);
            var junction = Assert.Single(scene.Sprites, s => s.Junction is { X: 26, Y: 20, Level: 1 });
            Assert.Equal(floorEdge, junction.X + junction.Width);
            Assert.True(scene.Textures[junction.Near!.Texture].WallSection);
            var post = scene.Textures[fence.Near!.Texture];
            var pixels = InMemorySessionAssets.ReadAllBytes(Path.Combine(Path.GetDirectoryName(path)!, post.File));
            Assert.True(Enumerable.Range(0, post.Height).Count(y => pixels[y * post.Width * 4 + 3] != 0) > post.Height / 4);
            Assert.DoesNotContain(scene.Sprites, s => s.ArchitectureDepth is { X: 26, Y: 20, Style: 1, Level: 1 } && s.X >= floorEdge);
        }
        finally
        {
            InMemorySessionAssets.DisableAndClearRoot(profile.Session);
        }
    }

    [InstalledFact]
    public void FrontDoorConnectsAMediumHouseToALowPorchAfterReload()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var session = new ServerSession(profile, 5);
        System.Text.Json.JsonElement Run(string op, object? args = null) => Command(session, op, args);

        Run("mode", new { mode = "build" });
        Run("view", new { editing = true });
        session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
        var house = new { command = "FOUNDATION_HOUSE", x = 25, y = 25, x2 = 0, y2 = 0, level = 1, height = 4, pattern = 21 };
        Run("architecture", house);
        var porch = house with { command = "FOUNDATION_RECT", x = 26, x2 = 1, height = 2 };
        Run("architecture", porch);
        Assert.Equal(2, session.World.LotFoundation!.StepRiseUnits(26, 25));
        var steps = porch with { command = "FOUNDATION_STEPS_ERASE", x2 = 0 };
        Run("architecture", steps);
        Assert.True(session.World.LotFoundation!.EdgeBlocked(25, 25, 26, 25));
        var add = steps with { command = "FOUNDATION_STEPS" };
        Assert.Equal(FoundationTool.StepsPrice, Run("foundationPreview", add).GetProperty("charge").GetInt32());
        Run("architecture", add);
        Run("undo");
        Assert.False(session.World.LotFoundation!.IsSteps(26, 25));
        Run("redo");
        Run("save", new { slot = "porch", lot = true });
        Run("load", new { slot = "porch" });
        Run("view", new { editing = false });
        Run("mode", new { mode = "live" });
        var world = session.World!;
        world.AutonomyForced = false;
        Assert.Equal(2, world.LotFoundation!.StepRiseUnits(26, 25));
        var sim = Assert.IsType<XPerson>(world.ObjectById(Run("state").GetProperty("selectedSim").GetInt16()));
        world.PlaceObject(sim, new ObjectPosition(27 * 16 + 8, 25 * 16 + 8, 1));
        sim.CurrentActionRecord = null;
        sim.ActionQueueCurrent = sim.ActionQueueEnd = 0;
        foreach (var target in new[] { 24, 27 })
        {
            foreach (var other in world.ObjectsAtTile(25, 25, 1).OfType<XPerson>().ToArray())
                world.PlaceObject(other, new ObjectPosition(23 * 16 + 8, 25 * 16 + 8, 1));
            int x = target * 16 + 8, y = 25 * 16 + 8;
            var go = Run("groundMenu", new { x, y, level = 1 }).EnumerateArray().First();
            Run("groundInteract", new { x, y, level = 1, interaction = go.GetProperty("interaction").GetInt32(), param0 = go.GetProperty("param0").GetInt32() });
            var crossed = false;
            for (var i = 0; i < 400; i++)
            {
                if (world.HasVisibleBlockingDialog) Run("state");
                session.BatchRun(1);
                crossed |= sim.Position.X >> 4 == 26 && sim.Position.Y >> 4 == 25;
                if (sim.Position == new ObjectPosition(x, y, 1) && sim.NativeRoute == null && sim.CurrentActionRecord == null) break;
            }
            Assert.Equal(new ObjectPosition(x, y, 1), sim.Position);
            Assert.True(crossed);
        }
    }
}

public sealed class FoundationToolTests
{
    private sealed class Budget(int funds) : IFamilyBudget
    {
        public int Funds { get; private set; } = funds;
        public int ReadFamilyBudget() => Funds;
        public void AlterFamilyBudget(int expenseType, int amount) => Funds -= amount;
    }

    private static IffFile CreateLot()
    {
        byte[] BuildArry(int elementSize, byte[] rawData) => new ChunkBuilder()
            .S16(0).S16(0).S32(64).S32(64).S32(elementSize).S32(0).Raw(rawData).ToArray();

        return new IffFile(ChunkBuilder.File(
            ("Arry", 0, BuildArry(4, new byte[64 * 64 * 4])),
            ("Arry", 2, BuildArry(8, new byte[64 * 64 * 8])),
            ("Arry", 8, BuildArry(1, Enumerable.Repeat((byte)1, 64 * 64).ToArray())),
            ("Arry", 11, BuildArry(2, new byte[64 * 64 * 2]))
        ), "lot.iff");
    }

    private static (FoundationTool Tool, LotFoundation Foundation, LotFloors Floors, LotWalls Walls, Budget Budget) CreateTool(IffFile lot, int funds = 5000)
    {
        var foundation = LotFoundation.Read(lot);
        var floors = LotFloors.Read(lot, 1);
        var walls = LotWalls.Read(lot, 1);
        var budget = new Budget(funds);
        var tool = new FoundationTool(new SimulationWorld(), foundation, LotTiles.Read(lot), LotTerrain.Read(lot),
            walls, LotPool.Read(lot), LotWater.Read(lot), budget);
        return (tool, foundation, floors, walls, budget);
    }

    [Theory]
    [InlineData(1, 3)]
    [InlineData(2, 1)]
    [InlineData(3, 0)]
    [InlineData(4, 2)]
    public void DiagonalThresholdUsesIndoorLightAndMeetsTheOutdoorSteps(int half, int orientation)
    {
        var foundation = LotFoundation.Empty();
        foundation.SetHalfFoundation(1, 1, half);
        foundation.SetDiagonalSteps(1, 1, true);
        foundation.SetTreadCovering(1, 1, new(321));
        var camera = new LotCamera(orientation, 3, 3);
        var meshes = new List<SceneExporter.Mesh>();
        SceneExporter.EmitFoundations(foundation, camera, 3, (_, _) => 0,
            pattern => pattern == 321 ? new SceneExporter.FoundationTop(3, 4, 5) : new SceneExporter.FoundationTop(1, null, null), (_, _) => new SceneExporter.FoundationSide(2, 3),
            (_, _) => RoomMap.NoRoom,
            (x, y) => LotFoundation.InHalf(half, x % 16 / 16f, y % 16 / 16f) ? 7 : 0,
            (_, _) => true, (_, _, direction) => direction == -1 ? (ushort)1 : null, meshes, []);

        var slab = Assert.Single(meshes, mesh => mesh.FoundationTop != null);
        var treads = Assert.Single(meshes, mesh => mesh.Treads != null);
        Assert.Equal(1, slab.Texture);
        Assert.Equal(3, treads.Texture);
        Assert.Equal(4, treads.NearTexture);
        Assert.Equal(5, treads.FarTexture);
        Assert.Equal(321, treads.Treads!.Value.Pattern);
        var face = Assert.Single(meshes, mesh => mesh.FoundationSide is [1, 1, < LotFoundation.StepsSide]);
        Assert.Equal(7, slab.Room);
        Assert.Equal(0, treads.Room);
        Assert.Equal(0, face.Room);
        var lip = face.Vertices.MinBy(v => v.Y);
        var edge = treads.Vertices.Where(v => v.Y == lip.Y).ToArray();
        Assert.Equal(2, edge.Select(v => v.X).Distinct().Count());
        Assert.All(edge, v => Assert.Equal(lip.Z, v.Z, 6));

        foundation.SetTreadCovering(1, 1, new(321, true));
        meshes.Clear();
        SceneExporter.EmitFoundations(foundation, camera, 3, (_, _) => 0,
            _ => new SceneExporter.FoundationTop(1, null, null),
            (id, _) => new SceneExporter.FoundationSide(id == 321 ? 8 : 2, 2.6f),
            (_, _) => 0, (_, _) => 0, (_, _) => true, (_, _, _) => null, meshes, []);
        var paper = Assert.Single(meshes, mesh => mesh.Treads != null);
        Assert.Equal(8, paper.Texture);
        Assert.Null(paper.NearTexture);
        Assert.Equal(treads.Vertices.Length, paper.Vertices.Length);
        for (int i = 0; i < paper.Vertices.Length; i++)
        {
            var v = paper.Vertices[i];
            Assert.InRange(v.U, -0.00001f, 1.00001f);
            Assert.InRange(v.V, 0f, 1f);
            var original = paper.Treads!.Value.FloorUv(v.U, v.V);
            Assert.Equal(treads.Vertices[i].U, original.U, 5);
            Assert.Equal(treads.Vertices[i].V, original.V, 5);
        }
    }

    [Theory]
    [InlineData(1, -1, 1)]
    [InlineData(2, 1, -1)]
    [InlineData(3, 1, 1)]
    [InlineData(4, -1, -1)]
    public void DiagonalStepsFollowTheOutsideHalfAndKeepSeparateStonework(int half, int dx, int dy)
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, budget) = CreateTool(lot);
        foundation.SetHalfFoundation(10, 10, half);
        var built = tool.Steps(10, 10, 10, 10, false);
        Assert.True(built.Applied);
        Assert.Equal(FoundationTool.StepsPrice, built.Charge);
        Assert.False(tool.Steps(10, 10, 10, 10, false).Applied);
        Assert.True(tool.PaintSide(10, 10, LotFoundation.StepsSide, 7, false, 2).Applied);
        var saved = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.True(saved.HasDiagonalSteps(10, 10));
        Assert.Equal(half, saved.RaisedHalf(10, 10));
        Assert.Equal(7, saved.SidePattern(10, 10, LotFoundation.StepPatternSide(half)));
        Assert.Equal(LotFoundation.DefaultPattern, saved.SidePattern(10, 10, LotFoundation.DiagonalSide(half)));
        float Lift(float x, float y) => saved.PointLift(10.5f + dx * x, 10.5f + dy * y);
        Assert.Equal(LotFoundation.Height, Lift(-0.2f, -0.2f));
        Assert.Equal(LotFoundation.Height, Lift(0, 0));
        Assert.Equal(20f, Lift(0.25f, 0.25f), 3);
        Assert.Equal(10f, Lift(0.4f, 0.4f), 3);
        Assert.Equal(10f, Lift(0.6f, 0.2f), 3);
        Assert.Equal(0f, Lift(0.51f, 0.51f));
        Assert.Equal(0f, Lift(0.49f, -0.4f));
        Assert.True(tool.Steps(10, 10, 10, 10, true).Applied);
        Assert.Equal(half, foundation.RaisedHalf(10, 10));
        Assert.False(foundation.IsSteps(10, 10));
        Assert.Equal(5000 - FoundationTool.StepsPrice - 2 + FoundationTool.StepsRefund, budget.Funds);
    }

    [Fact]
    public void RectangleRaisesClearGroundChargesPerTileAndSurvivesSaving()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, budget) = CreateTool(lot);

        var result = tool.Rectangle(10, 10, 12, 11, erase: false);

        Assert.True(result.Applied);
        Assert.Equal(6, result.Changed);
        Assert.Equal(6 * FoundationTool.TilePrice, result.Charge);
        Assert.Equal(5000 - 6 * FoundationTool.TilePrice, budget.Funds);
        var reloaded = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.True(reloaded.IsFoundation(12, 11));
        Assert.False(reloaded.IsFoundation(13, 11));
        Assert.Equal(LotFoundation.Height, reloaded.PointLift(11.5f, 10.2f));
        Assert.Equal(0f, reloaded.PointLift(9.9f, 10.5f));
    }

    [Fact]
    public void HeightAndSideStyleAreKeptPerTileAndCanBeChangedInPlace()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);

        Assert.True(tool.Rectangle(10, 10, 11, 10, erase: false, height: 6, pattern: 7).Applied);
        Assert.True(tool.Rectangle(12, 10, 12, 10, erase: false, height: 2, pattern: 21).Applied);
        Assert.True(foundation.EdgeBlocked(11, 10, 12, 10));
        Assert.Equal("already-foundation", tool.Rectangle(10, 10, 11, 10, erase: false, height: 6, pattern: 7).Refused);

        var restyled = tool.Rectangle(11, 10, 11, 10, erase: false, height: 6, pattern: 9);
        Assert.True(restyled.Applied);
        Assert.Equal(1, restyled.Changed);

        var reloaded = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.Equal(6 * LotFoundation.UnitHeight, reloaded.PointLift(10.5f, 10.5f));
        Assert.Equal(2 * LotFoundation.UnitHeight, reloaded.PointLift(12.5f, 10.5f));
        Assert.Equal((ushort)7, reloaded.Pattern(10, 10));
        Assert.Equal((ushort)9, reloaded.Pattern(11, 10));
        Assert.Equal(5, LotFoundation.StepCount(6));
        Assert.Equal(1f / 5f, LotFoundation.StepFraction(0f, 6), 5);
        Assert.Equal(1f, LotFoundation.StepFraction(0.99f, 6), 5);
        Assert.Equal(0.5f, LotFoundation.StepFraction(0f, 1), 5);
    }

    [Fact]
    public void UpperFloorsBesideARaisedHouseTakeItsHeightAndCarryItThroughBuiltTiles()
    {
        var foundation = LotFoundation.Empty();
        foundation.SetFoundation(10, 10, true, 4, 7);
        foundation.SetFoundation(20, 20, true, 2, 7);
        foundation.SetSteps(10, 11, 1);

        var ring = foundation.WithOverhangs(null);
        Assert.Equal(4 * LotFoundation.UnitHeight, ring.TileTopLift(11, 10));
        Assert.Equal(4 * LotFoundation.UnitHeight, ring.TileTopLift(10, 11));
        Assert.Equal(4 * LotFoundation.UnitHeight, ring.TileTopLift(9, 9));
        Assert.Equal(0f, ring.TileTopLift(12, 10));
        Assert.Equal(2 * LotFoundation.UnitHeight, ring.TileTopLift(21, 20));
        Assert.Equal(0f, foundation.TileTopLift(11, 10));
        Assert.True(foundation.IsSteps(10, 11));

        var balcony = foundation.WithOverhangs(null, (x, y) => (x, y) == (11, 10));
        Assert.Equal(4 * LotFoundation.UnitHeight, balcony.TileTopLift(12, 10));
        Assert.Equal(0f, balcony.TileTopLift(13, 10));
        var bare = LotFoundation.Empty();
        Assert.Same(bare, bare.WithOverhangs(null));
    }

    [Fact]
    public void ARaisedHouseLeavesTheUpstairsWallsOfItsNeighbourAlone()
    {
        var walls = new byte[64 * 64 * 8];
        void Wall(int x, int y, int side)
        {
            walls[(x * 64 + y) * 8] |= (byte)(1 << side);
            walls[(x * 64 + y) * 8 + 2 + side] = 1;
            walls[(side == 0 ? (x - 1) * 64 + y : x * 64 + y - 1) * 8] |= (byte)(4 << side);
        }
        for (var i = 0; i < 3; i++)
        {
            Wall(12, 10 + i, 0);
            Wall(15, 10 + i, 0);
            Wall(12 + i, 10, 1);
            Wall(12 + i, 13, 1);
        }
        byte[] Arry(int elementSize, byte[] raw) => new ChunkBuilder()
            .S16(0).S16(0).S32(64).S32(64).S32(elementSize).S32(0).Raw(raw).ToArray();
        var lot = new IffFile(ChunkBuilder.File(("Arry", 0, Arry(4, new byte[64 * 64 * 4])), ("Arry", 2, Arry(8, walls)),
            ("Arry", 11, Arry(2, new byte[64 * 64 * 2]))), "lot.iff");
        var rooms = RoomMap.Build(lot, 1, 64, 64);
        Assert.True(FoundationTool.Indoor(rooms, 12, 11));
        Assert.False(FoundationTool.Indoor(rooms, 11, 11));
        var foundation = LotFoundation.Empty();
        for (var y = 8; y < 15; y++) foundation.SetFoundation(10, y, true, 4, 7);

        var upper = foundation.WithOverhangs(rooms);
        for (var y = 10; y < 13; y++) Assert.Equal(0f, upper.EdgeLift(11, y, 12, y));
        Assert.Equal(4 * LotFoundation.UnitHeight, upper.EdgeLift(10, 11, 11, 11));
        Assert.Equal(4 * LotFoundation.UnitHeight, upper.TileTopLift(9, 11));

        var balcony = foundation.WithOverhangs(rooms, (x, y) => (x, y) == (11, 11), (x, y) => (x, y) == (11, 11));
        Assert.Equal(4 * LotFoundation.UnitHeight, balcony.TileTopLift(11, 11));
    }

    [Fact]
    public void SlopedGroundIsLevelledToTheStartingCornerAndBlockedWhereItCannotBe()
    {
        var lot = CreateLot();
        var foundation = LotFoundation.Read(lot);
        var terrain = LotTerrain.Read(lot);
        var lotTiles = LotTiles.Read(lot);
        var budget = new Budget(5000);
        terrain.SetHeight(12, 11, 3);
        var leveller = new TerrainTool(new SimulationWorld(), terrain, budget, 1, lotTiles);
        var tool = new FoundationTool(new SimulationWorld(), foundation, lotTiles, terrain,
            LotWalls.Read(lot, 1), LotPool.Read(lot), LotWater.Read(lot), budget, leveller);

        var result = tool.Rectangle(10, 10, 11, 10, erase: false);

        Assert.True(result.Applied);
        Assert.Equal(0, terrain.Height(12, 11));
        Assert.True(result.Charge > 2 * FoundationTool.TilePrice);
        Assert.Equal(5000 - result.Charge, budget.Funds);

        var flatTool = CreateTool(CreateLot()).Tool;
        var slopedLot = CreateLot();
        var slopedTerrain = LotTerrain.Read(slopedLot);
        slopedTerrain.SetHeight(12, 11, 3);
        var (_, slopedFoundation, _, _, _) = CreateTool(slopedLot);
        var strict = new FoundationTool(new SimulationWorld(), slopedFoundation, LotTiles.Read(slopedLot), slopedTerrain,
            LotWalls.Read(slopedLot, 1), LotPool.Read(slopedLot), LotWater.Read(slopedLot), new Budget(5000));
        Assert.Equal("uneven", strict.Rectangle(10, 10, 11, 10, erase: false).Refused);
        Assert.True(flatTool.Rectangle(10, 10, 11, 10, erase: false).Applied);
    }

    [Fact]
    public void ErasingAndRebuildingGiveBackFourFifthsOfThePrice()
    {
        var lot = CreateLot();
        var (tool, _, _, _, budget) = CreateTool(lot);

        Assert.True(tool.Rectangle(10, 10, 12, 12, erase: false).Applied);
        Assert.True(tool.Steps(13, 11, 13, 11, erase: false).Applied);
        var built = budget.Funds;

        var restyled = tool.Rectangle(10, 10, 10, 10, erase: false, pattern: 7);
        Assert.Equal(FoundationTool.TilePrice - FoundationTool.TileRefund, restyled.Charge);

        var erased = tool.Rectangle(10, 10, 12, 12, erase: true);
        Assert.Equal(-(9 * FoundationTool.TileRefund + FoundationTool.StepsRefund), erased.Charge);
        Assert.Equal(built - restyled.Charge + 9 * 16 + 48, budget.Funds);
    }

    [Fact]
    public void WallpaperOnTreadsIsIndependentOfTheRisersAndOfFloorIds()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, budget) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 11, 10, false).Applied);
        Assert.True(tool.Steps(10, 11, 11, 11, false).Applied);
        foundation.SetTreadCovering(10, 11, new(321));
        Assert.False(tool.PaintSide(10, 11, LotFoundation.TreadsSide, 0, false, 0).Applied);
        Assert.Equal(321, foundation.TreadFloor(10, 11));
        var funds = budget.Funds;
        Assert.False(tool.PaintSide(10, 11, LotFoundation.TreadsSide, 321, true, funds).Applied);
        var painted = tool.PaintSide(10, 11, LotFoundation.TreadsSide, 321, true, 6);
        Assert.Equal(2, painted.Changed);
        Assert.Equal(12, painted.Charge);
        Assert.Equal(funds - 12, budget.Funds);
        Assert.False(tool.PaintSide(10, 11, LotFoundation.TreadsSide, 321, true, 6).Applied);
        Assert.True(tool.PaintSide(10, 11, LotFoundation.StepsSide + 3, 7, false, 2).Applied);
        var saved = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.Equal(7, saved.SidePattern(10, 11, LotFoundation.StepsSide + 3));
        Assert.Equal(new LotFoundation.TreadCovering(321, true), saved.Covering(10, 11));
        Assert.Equal(saved.Covering(10, 11), saved.Covering(11, 11));
        Assert.Equal(0, saved.TreadFloor(10, 11));
        Assert.True(tool.PaintSide(10, 11, LotFoundation.TreadsSide, 0, true, 0).Applied);
        Assert.Equal(default, foundation.Covering(10, 11));
        Assert.Equal(default, foundation.Covering(11, 11));
        Assert.Equal(7, foundation.Pattern(10, 11));
    }

    [Fact]
    public void WallpaperPaintsStepsFromAnyOfTheirFaces()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 12, 10, erase: false).Applied);
        Assert.True(tool.Steps(10, 11, 11, 11, erase: false).Applied);
        Assert.True(foundation.IsSteps(10, 11) && foundation.IsSteps(11, 11));

        var one = tool.PaintSide(10, 11, LotFoundation.StepsSide + 2, 7, wholeFoundation: false, sidePrice: 2);
        Assert.True(one.Applied);
        Assert.Equal(1, one.Changed);
        Assert.Equal((ushort)7, foundation.Pattern(10, 11));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.Pattern(11, 11));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 3));

        var flight = tool.PaintSide(11, 11, LotFoundation.StepsSide, 9, wholeFoundation: true, sidePrice: 2);
        Assert.Equal(2, flight.Changed);
        Assert.Equal((ushort)9, LotFoundation.Read(foundation.WriteTo(lot)).Pattern(10, 11));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 3));

        Assert.Equal("not-foundation", tool.PaintSide(10, 10, LotFoundation.StepsSide, 9, wholeFoundation: false, sidePrice: 2).Refused);
        Assert.Equal("not-foundation", tool.PaintSide(20, 20, 0, 9, wholeFoundation: false, sidePrice: 2).Refused);
    }

    [Fact]
    public void WallpaperPaintsOneSideOrEveryExposedSideOfTheFoundation()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, budget) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 11, 10, erase: false).Applied);

        var one = tool.PaintSide(10, 10, 3, 7, wholeFoundation: false, sidePrice: 2);
        Assert.True(one.Applied);
        Assert.Equal(2, one.Charge);
        Assert.Equal((ushort)7, foundation.SidePattern(10, 10, 3));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 0));

        var whole = tool.PaintSide(11, 10, 2, 9, wholeFoundation: true, sidePrice: 2);
        Assert.Equal(6, whole.Changed);
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 2));
        Assert.Equal((ushort)9, foundation.SidePattern(10, 10, 3));

        var reloaded = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.Equal((ushort)9, reloaded.SidePattern(11, 10, 1));
        Assert.Equal(LotFoundation.DefaultPattern, reloaded.SidePattern(11, 10, 0));
        Assert.Equal("already-painted", tool.PaintSide(11, 10, 2, 9, wholeFoundation: true, sidePrice: 2).Refused);
        Assert.Equal(5000 - 2 * FoundationTool.TilePrice - 2 - 12, budget.Funds);
    }

    [Fact]
    public void RectangleGoesUnderBuiltRoomsButRefusesPoolsAndShortFunds()
    {
        var lot = CreateLot();
        var (tool, foundation, floors, walls, _) = CreateTool(lot);
        floors[20, 20] = 5;
        walls[21, 20][0] = 1;

        Assert.True(tool.Rectangle(19, 19, 21, 21, erase: false).Applied);
        Assert.True(foundation.IsFoundation(20, 20));
        Assert.True(foundation.IsFoundation(21, 20));

        var (poorTool, _, _, _, _) = CreateTool(lot, funds: 10);
        var poor = poorTool.Rectangle(5, 5, 6, 6, erase: false);
        Assert.True(poor.InsufficientFunds);
        Assert.False(poor.Applied);
        Assert.Equal("already-foundation", tool.Rectangle(20, 20, 20, 20, erase: false).Refused);
    }

    [Fact]
    public void StepsFaceTheFoundationTurnOnRepeatClicksAndGoWithTheFoundation()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 12, 12, erase: false).Applied);

        Assert.Equal("no-foundation-edge", tool.Steps(20, 20, 20, 20, erase: false).Refused);

        var steps = tool.Steps(13, 11, 13, 11, erase: false);
        Assert.True(steps.Applied);
        Assert.Equal(FoundationTool.StepsPrice, steps.Charge);
        Assert.Equal(0, foundation.StepsDirection(13, 11));

        Assert.True(tool.Steps(9, 9, 9, 9, erase: false) is { Applied: false });

        Assert.True(tool.Rectangle(10, 10, 12, 12, erase: true).Applied);
        Assert.False(foundation.IsSteps(13, 11));
        Assert.False(foundation.Any);
    }

    [Fact]
    public void RaisedFlightsKeepThePorchAndItsFinishesThroughPaintSaveAndRemoval()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);
        tool.Rectangle(10, 10, 11, 10, false, 4, 7);
        tool.Rectangle(10, 11, 11, 12, false, 2, 9);
        Assert.True(foundation.EdgeBlocked(10, 10, 10, 11));
        var flight = tool.Steps(10, 11, 11, 11, false);
        Assert.Equal(2 * FoundationTool.StepsPrice, flight.Charge);
        Assert.Equal(7, foundation.SidePattern(10, 11, LotFoundation.StepsSide));
        Assert.Equal(2, tool.PaintSide(10, 11, LotFoundation.StepsSide, 8, true, 1).Changed);
        Assert.Equal(2, tool.PaintSide(10, 11, LotFoundation.TreadsSide, 321, true, 1).Changed);
        var (loadedTool, loaded, _, _, _) = CreateTool(foundation.Clone().WriteTo(lot));
        Assert.Equal(8, loaded.SidePattern(11, 11, LotFoundation.StepsSide));
        Assert.Equal(new LotFoundation.TreadCovering(321, true), loaded.Covering(11, 11));
        Assert.Equal(1, loaded.StepsDirection(10, 11));
        Assert.False(loaded.EdgeBlocked(10, 10, 10, 11));
        Assert.False(loaded.EdgeBlocked(10, 11, 10, 10));
        Assert.False(loaded.EdgeBlocked(10, 11, 10, 12));
        Assert.True(loaded.EdgeBlocked(10, 11, 11, 11));
        Assert.Equal(-FoundationTool.StepsRefund, loadedTool.Steps(10, 11, 10, 11, true).Charge);
        Assert.Equal(2, loaded.Units(10, 11));
        Assert.Equal(9, loaded.Pattern(10, 11));
        Assert.True(loaded.EdgeBlocked(10, 10, 10, 11));
        Assert.True(loaded.IsSteps(11, 11));
        Assert.True(foundation.IsSteps(10, 11));
    }

    [Theory]
    [InlineData(2, 4, 0)]
    [InlineData(2, 6, 1)]
    [InlineData(4, 6, 2)]
    [InlineData(2, 4, 3)]
    public void RaisedTreadsAndWalkersClimbOnlyTheDifference(int lower, int upper, int direction)
    {
        var (tool, foundation, _, _, _) = CreateTool(CreateLot());
        var (dx, dy) = LotFoundation.Directions[direction];
        foundation.SetFoundation(2, 2, true, lower);
        foundation.SetFoundation(2 + dx, 2 + dy, true, upper);
        Assert.True(tool.Steps(2, 2, 2, 2, false).Applied);
        Assert.True(tool.Steps(2 - dx, 2 - dy, 2 - dx, 2 - dy, false).Applied);
        Assert.False(foundation.EdgeBlocked(2 - dx, 2 - dy, 2, 2));
        Assert.Equal(lower * LotFoundation.UnitHeight, foundation.PointLift(2.5f - dx * 0.6f, 2.5f - dy * 0.6f));
        var count = LotFoundation.StepCount(upper - lower);
        var camera = new LotCamera(direction, 5, 5);
        var meshes = new List<SceneExporter.Mesh>();
        SceneExporter.EmitFoundations(foundation, camera, 5, (_, _) => 0,
            _ => new SceneExporter.FoundationTop(1, null, null), (_, _) => new SceneExporter.FoundationSide(2, 3),
            (_, _) => 0, (_, _) => 0, (_, _) => true, (_, _, _) => null, meshes, []);
        var treads = Assert.Single(meshes, mesh => mesh.Treads is { X: 2, Y: 2 });
        Assert.Equal(count * 6, treads.Vertices.Length);
        for (var i = 0; i < count; i++)
        {
            var along = (i + 0.5f) / count - 0.5f;
            var x = 2.5f + along * dx;
            var y = 2.5f + along * dy;
            var height = (lower + (upper - lower) * (i + 1f) / count) * LotFoundation.UnitHeight;
            Assert.Equal(height, foundation.PointLift(x, y), 4);
            Assert.Equal(camera.Project(x, y, height).Y, treads.Vertices.Skip(i * 6).Take(6).Average(v => v.Y), 3);
        }
    }

    [Fact]
    public void APorchCanGoUnderExistingStepsAndInvalidFlightsAreRefundedOnce()
    {
        var (tool, foundation, _, _, _) = CreateTool(CreateLot());
        foundation.SetFoundation(10, 10, true, 4);
        tool.Steps(11, 10, 11, 10, false);
        foundation.SetTreadCovering(11, 10, new(5));
        Assert.Equal(FoundationTool.TilePrice, tool.Rectangle(11, 10, 11, 10, false, 2).Charge);
        Assert.Equal(5, foundation.TreadFloor(11, 10));
        Assert.Equal(2, foundation.StepRiseUnits(11, 10));
        Assert.Equal(FoundationTool.TilePrice - FoundationTool.TileRefund - FoundationTool.StepsRefund,
            tool.Rectangle(10, 10, 10, 10, false, 2).Charge);
        Assert.False(foundation.IsSteps(11, 10));
        Assert.True(foundation.IsWholeFoundation(11, 10));
        Assert.False(tool.Steps(11, 10, 11, 10, false).Applied);
        tool.Rectangle(10, 10, 10, 10, false, 6);
        Assert.True(tool.Steps(11, 10, 11, 10, false).Applied);
        Assert.Equal(0, foundation.TreadFloor(11, 10));
        Assert.Equal(-FoundationTool.TileRefund - FoundationTool.StepsRefund, tool.Rectangle(11, 10, 11, 10, true).Charge);
        Assert.False(foundation.Occupies(11, 10));
    }

    [Fact]
    public void RaisedStepsOnlyTurnTowardHigherOpenEdges()
    {
        var (tool, foundation, _, walls, _) = CreateTool(CreateLot());
        foundation.SetFoundation(10, 10, true, 2);
        foundation.SetFoundation(9, 10, true, 2);
        foundation.SetFoundation(10, 9, true, 4);
        walls[10, 10][0] = 2;
        Assert.Equal("needs-door", tool.Steps(10, 10, 10, 10, false).Refused);
        Assert.False(tool.Steps(10, 9, 10, 9, false).Applied);
        walls[10, 10][0] = 0;
        foundation.SetFoundation(11, 10, true, 6);
        Assert.True(tool.Steps(10, 10, 10, 10, false).Applied);
        Assert.Equal(1, foundation.StepsDirection(10, 10));
        Assert.Equal(0, tool.Steps(10, 10, 10, 10, false).Charge);
        Assert.Equal(2, foundation.StepsDirection(10, 10));
        Assert.True(foundation.EdgeBlocked(10, 10, 10, 9));
        Assert.False(foundation.EdgeBlocked(10, 10, 11, 10));
    }

    [Fact]
    public void AdjacentStepsShareAFlightOnlyWhenTheirTreadsLineUp()
    {
        var slab = LotFoundation.Empty();
        for (int y = 21; y <= 24; y++)
        {
            slab.SetFoundation(11, y, true, 4);
            slab.SetSteps(10, y, 2);
        }
        Assert.True(slab.EdgeBlocked(10, 21, 10, 20, walking: true));
        Assert.True(slab.EdgeBlocked(10, 21, 10, 22));
        for (int y = 21; y < 24; y++)
        {
            Assert.False(slab.EdgeBlocked(10, y, 10, y + 1, walking: true));
            Assert.False(slab.EdgeBlocked(10, y + 1, 10, y, walking: true));
        }
        slab.SetFoundation(11, 22, true, 6);
        Assert.True(slab.EdgeBlocked(10, 21, 10, 22, walking: true));
        slab.SetFoundation(10, 22, true, 2);
        slab.SetSteps(10, 22, 2);
        Assert.True(slab.EdgeBlocked(10, 21, 10, 22, walking: true));
        slab.SetFoundation(9, 24, true, 4);
        slab.SetSteps(10, 24, 0);
        Assert.True(slab.EdgeBlocked(10, 23, 10, 24, walking: true));
    }

    [Fact]
    public void EdgesOnlyOpenWhereStepsLeadUp()
    {
        var foundation = LotFoundation.Empty();
        foundation.SetFoundation(10, 10, true);
        foundation.SetFoundation(11, 10, true);
        foundation.SetSteps(12, 10, 0);

        Assert.False(foundation.EdgeBlocked(10, 10, 11, 10));
        Assert.False(foundation.EdgeBlocked(11, 10, 12, 10));
        Assert.True(foundation.EdgeBlocked(10, 10, 10, 11));
        Assert.True(foundation.EdgeBlocked(12, 10, 12, 11));
        Assert.False(foundation.EdgeBlocked(12, 10, 13, 10));
        Assert.False(foundation.EdgeBlocked(20, 20, 21, 20));
    }

    [Fact]
    public void TreadCoveringsSurviveTurnsAndSavesAndDisappearWithTheSteps()
    {
        var lot = CreateLot();
        var foundation = LotFoundation.Empty();
        foundation.SetSteps(10, 11, 1);
        foundation.SetHalfFoundation(20, 20, 2);
        foundation.SetDiagonalSteps(20, 20, true);
        var original = foundation.WriteTo(lot);
        foundation = LotFoundation.Read(original);
        Assert.Equal(0, foundation.TreadFloor(10, 11));
        foundation.SetTreadCovering(10, 11, new(23));
        foundation.SetTreadCovering(20, 20, new(512));
        foundation.SetSteps(10, 11, 2);
        var saved = LotFoundation.Read(foundation.Clone().WriteTo(lot));
        Assert.Equal(23, saved.TreadFloor(10, 11));
        Assert.Equal(512, saved.TreadFloor(20, 20));
        saved.SetSteps(10, 11, -1);
        saved.SetDiagonalSteps(20, 20, false);
        saved.SetSteps(10, 11, 1);
        saved.SetDiagonalSteps(20, 20, true);
        Assert.Equal(0, saved.TreadFloor(10, 11));
        Assert.Equal(0, saved.TreadFloor(20, 20));
        Assert.Equal(512, foundation.TreadFloor(20, 20));
    }

    [Fact]
    public void StepsClimbInEvenTreadsTowardTheFoundation()
    {
        var foundation = LotFoundation.Empty();
        foundation.SetFoundation(10, 10, true);
        foundation.SetSteps(11, 10, 0);

        Assert.Equal(LotFoundation.Height / 3f, foundation.PointLift(11.9f, 10.5f), 4);
        Assert.Equal(LotFoundation.Height * 2f / 3f, foundation.PointLift(11.5f, 10.5f), 4);
        Assert.Equal(LotFoundation.Height, foundation.PointLift(11.1f, 10.5f), 4);
        Assert.Equal(LotFoundation.Height, foundation.PointLift(10.5f, 10.5f));
    }
}
