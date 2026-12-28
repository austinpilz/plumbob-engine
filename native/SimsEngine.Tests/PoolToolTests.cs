using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsEngine.Tests;

public sealed class PoolToolTests
{
    private sealed class Budget(int funds) : IFamilyBudget
    {
        public int Funds { get; private set; } = funds;
        public int ReadFamilyBudget() => Funds;
        public void AlterFamilyBudget(int expenseType, int amount) => Funds -= amount;
    }

    private static (IffFile Lot, FloorCatalog Catalog) CreateSetup()
    {
        byte[] BuildArry(int elementSize, byte[] rawData) => new ChunkBuilder()
            .S16(0).S16(0).S32(64).S32(64).S32(elementSize).S32(0).Raw(rawData).ToArray();

        var terrainData = new byte[64 * 64 * 4];
        var wallData = new byte[64 * 64 * 8];
        var floorData = new byte[64 * 64 * 2];
        var tileFlags = Enumerable.Repeat((byte)1, 64 * 64).ToArray();

        var lot = new IffFile(ChunkBuilder.File(
            ("Arry", 0, BuildArry(4, terrainData)),
            ("Arry", 2, BuildArry(8, wallData)),
            ("Arry", 8, BuildArry(1, tileFlags)),
            ("Arry", 11, BuildArry(2, floorData))
        ), "lot.iff");

        var floorStrings = new ChunkBuilder().S16(-3).S16(3)
            .U8(1).CString("10").CString("")
            .U8(1).CString("Tile").CString("")
            .U8(1).CString("Floor").CString("");
        var waterStrings = new ChunkBuilder().S16(-3).S16(6)
            .U8(1).CString("50").CString("")
            .U8(1).CString("Pool").CString("")
            .U8(1).CString("Pool desc").CString("")
            .U8(1).CString("15").CString("")
            .U8(1).CString("Water").CString("")
            .U8(1).CString("Water desc").CString("");
        var build = new IffFile(ChunkBuilder.File(
            ("STR#", 0x82, floorStrings.ToArray()),
            ("STR#", 0x85, waterStrings.ToArray())
        ), "Build.iff");
        return (lot, FloorCatalog.Read(build));
    }

    [Fact]
    public void RaisedPoolStaysAtOneHeightAndLeavesItsSupportWhenErased()
    {
        var (lot, catalog) = CreateSetup();
        var foundation = LotFoundation.Empty();
        var world = new SimulationWorld { LotFoundation = foundation };
        var pools = LotPool.Read(lot);
        var floors = LotFloors.Read(lot, 1);
        var tiles = LotTiles.Read(lot);
        var terrain = LotTerrain.Read(lot);
        var walls = LotWalls.Read(lot, 1);
        var budget = new Budget(5000);
        var tool = new PoolTool(world, floors, pools, tiles, terrain, walls, catalog, budget);
        var slabs = new FoundationTool(world, foundation, tiles, terrain, walls, pools, LotWater.Read(lot), budget);
        for (var x = 10; x <= 13; x++)
        for (var y = 10; y <= 13; y++) foundation.SetFoundation(x, y, true, 6);
        foundation.SetFoundation(14, 11, true, 2);
        foundation.SetHalfFoundation(11, 10, 2, 6);
        foundation.SetSteps(9, 11, 2);
        Assert.Equal("foundation", tool.Rectangle(11, 10, 11, 10, false).Refused);
        Assert.Equal("foundation", tool.Rectangle(9, 11, 9, 11, false).Refused);
        Assert.Equal("uneven", tool.Rectangle(12, 11, 14, 11, false).Refused);
        Assert.Equal(5000, budget.Funds);
        Assert.Equal(200, tool.Rectangle(12, 11, 13, 12, false).Charge);
        Assert.True(pools.IsDeck(11, 11, 1));
        Assert.False(pools.Occupies(14, 11, 1));
        Assert.False(pools.Occupies(11, 10, 1));
        Assert.Equal("uneven", tool.Rectangle(14, 11, 14, 11, false).Refused);
        Assert.Equal("uneven", tool.Rectangle(14, 12, 14, 12, false).Refused);
        Assert.Equal("pool", slabs.Rectangle(12, 11, 13, 12, true).Refused);
        var saved = foundation.WriteTo(pools.WriteTo(floors.WriteTo(lot)));
        Assert.True(LotPool.Read(saved).IsPool(13, 12, 1));
        Assert.Equal(6, LotFoundation.Read(saved).Units(13, 12));
        Assert.True(tool.Rectangle(12, 11, 13, 12, true).Applied);
        Assert.Equal(6, foundation.Units(13, 12));
        Assert.True(slabs.Rectangle(12, 11, 13, 12, true).Applied);
    }

    [Fact]
    public void PoolEraseChecksOccupantsOnTheSelectedTilesOnly()
    {
        var (lot, catalog) = CreateSetup();
        var world = new SimulationWorld();
        var rooms = RoomMap.Build(lot, 1, 64, 64);
        world.LotRoomMaps[1] = rooms;
        var pools = LotPool.Read(lot);
        var tool = new PoolTool(world, LotFloors.Read(lot, 1), pools, LotTiles.Read(lot),
            LotTerrain.Read(lot), LotWalls.Read(lot, 1), catalog, new Budget(5000));
        Assert.True(tool.Rectangle(10, 10, 11, 10, false).Applied);
        var occupant = world.Add(new XObject(10, new short[XObject.DefinitionCount])
        {
            Position = new ObjectPosition(11 * 16 + 8, 10 * 16 + 8, 1)
        });
        occupant[ObjectData.Room] = (short)rooms.RoomAt(10, 10);
        Assert.False(tool.Rectangle(11, 10, 10, 10, true).Applied);
        Assert.True(pools.IsPool(10, 10, 1));
        Assert.True(tool.Rectangle(10, 10, 10, 10, true).Applied);
        Assert.True(pools.IsPool(11, 10, 1));
    }

    [Fact]
    public void PoolAllowsExistingFloorTilesAndPerimeterWallsButRejectsInteriorOrPoolSeparatingWalls()
    {
        var (lot, catalog) = CreateSetup();
        var floors = LotFloors.Read(lot, 1);
        var pools = LotPool.Read(lot);
        var tiles = LotTiles.Read(lot);
        var terrain = LotTerrain.Read(lot);
        var walls = LotWalls.Read(lot, 1);
        var budget = new Budget(5000);
        var tool = new PoolTool(new SimulationWorld(), floors, pools, tiles, terrain, walls, catalog, budget);

        floors[10, 10] = 1;
        walls[10, 10][0] = 1;
        walls[9, 10][0] = 4;

        var added = tool.Rectangle(10, 10, 10, 11, erase: false);
        Assert.True(added.Applied);
        Assert.Equal(2, added.Changed);
        Assert.Equal(65535, floors[10, 10]);
        Assert.True(pools.IsPool(10, 10, 1));

        var blockedAcrossExisting = tool.Rectangle(9, 10, 9, 10, erase: false);
        Assert.False(blockedAcrossExisting.Applied);
        Assert.Equal("blocked-by-wall", blockedAcrossExisting.Refused);

        walls[20, 20][0] = 1;
        walls[19, 20][0] = 4;
        var blockedInterior = tool.Rectangle(19, 20, 20, 20, erase: false);
        Assert.False(blockedInterior.Applied);
        Assert.Equal("blocked-by-wall", blockedInterior.Refused);
    }

    [Fact]
    public void PoolAndWaterAllowMixedEraseRectangleWhenAtLeastOneTileMatches()
    {
        var (lot, catalog) = CreateSetup();
        var floors = LotFloors.Read(lot, 1);
        var pools = LotPool.Read(lot);
        var water = LotWater.Read(lot);
        var tiles = LotTiles.Read(lot);
        var terrain = LotTerrain.Read(lot);
        var walls = LotWalls.Read(lot, 1);
        var budget = new Budget(5000);
        var world = new SimulationWorld();

        var poolTool = new PoolTool(world, floors, pools, tiles, terrain, walls, catalog, budget, water: water);
        Assert.True(poolTool.Rectangle(10, 10, 10, 10, erase: false).Applied);

        terrain.SetHeight(9, 10, 4);
        var erasedPool = poolTool.Rectangle(9, 10, 10, 10, erase: true);
        Assert.True(erasedPool.Applied);
        Assert.Equal(1, erasedPool.Changed);
        Assert.False(pools.IsPool(10, 10, 1));
        Assert.Equal(0, floors[10, 10]);

        var waterTool = new WaterTool(world, water, floors, pools, tiles, terrain, walls, catalog, budget);
        Assert.True(waterTool.Rectangle(15, 15, 15, 15, erase: false).Applied);
        var erasedWater = waterTool.Rectangle(14, 15, 16, 15, erase: true);
        Assert.True(erasedWater.Applied);
        Assert.Equal(1, erasedWater.Changed);
        Assert.False(water.IsWater(15, 15, 1));
    }
}

[Collection("Neighborhoods")]
public sealed class PoolPreviewTests
{
    [InstalledFact]
    public void PoolPreviewShowsConnectedWaterAndDeckWithoutChargingOrChangingTheLot()
    {
        using var profile = E2E.E2EHarness.CreateIsolatedProfile(E2E.E2EHarness.RequireGameDir(5), 5);
        using var session = new E2E.ServerSession(profile, 5);
        System.Text.Json.JsonElement Run(string op, object? args = null)
        {
            var response = session.HandleJson(op, args);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
            return response.GetProperty("result");
        }

        int Floor(int x, int y)
        {
            using var scene = session.ReadLatestScene();
            foreach (var mesh in scene.RootElement.GetProperty("meshes").EnumerateArray())
                if (mesh.TryGetProperty("floor", out var floor) && floor.GetProperty("x").GetInt32() == x &&
                    floor.GetProperty("y").GetInt32() == y && floor.GetProperty("level").GetInt32() == 1)
                    return floor.GetProperty("pattern").GetInt32();
            return 0;
        }

        Run("mode", new { mode = "build" });
        Run("view", new { editing = true });
        var start = session.State();
        var tile = new { command = "POOL_RECT", level = 1, x = 22, y = 36, x2 = 0, y2 = 0 };
        var price = Run("poolPreview", tile).GetProperty("charge").GetInt32();
        Assert.True(price > 0);
        Assert.Equal(65535, Floor(22, 36));
        Assert.Equal(12, Floor(23, 37));
        Assert.Equal(price * 2, Run("poolPreview", tile with { x2 = 1 }).GetProperty("charge").GetInt32());
        Assert.Equal(65535, Floor(23, 36));
        Assert.Equal("outside-lot", Run("poolPreview", tile with { x = 0 }).GetProperty("refused").GetString());
        Assert.Equal(0, Floor(23, 36));
        Run("poolPreview", tile);
        Run("poolPreview");
        Assert.Equal(0, Floor(22, 36));
        Assert.Equal(0, Floor(23, 37));
        var end = session.State();
        Assert.Equal(start.GetProperty("budget").GetInt32(), end.GetProperty("budget").GetInt32());
        Assert.Equal(start.GetProperty("canUndo").GetBoolean(), end.GetProperty("canUndo").GetBoolean());
        Assert.True(Run("architecture", tile).GetProperty("applied").GetBoolean());
        Assert.Equal(price, Run("poolPreview", tile with { x2 = 1 }).GetProperty("charge").GetInt32());
        Assert.Equal(65535, Floor(23, 36));
        Run("poolPreview", tile with { command = "POOL_ERASE" });
        Assert.Equal(0, Floor(22, 36));
        Run("poolPreview");
        Assert.Equal(65535, Floor(22, 36));
        Assert.Equal(12, Floor(23, 36));
        Run("poolPreview", tile with { x2 = 1 });
        Run("mode", new { mode = "buy" });
        Assert.Equal(12, Floor(23, 36));
    }
}

[Collection("Neighborhoods")]
public sealed class RaisedPoolAccessoryTests
{
    [InstalledTheory]
    [InlineData(true)]
    [InlineData(false)]
    public void LadderAndDivingBoardNeedADeckAtWaterLevel(bool divingBoard)
    {
        using var profile = E2E.E2EHarness.CreateIsolatedProfile(E2E.E2EHarness.RequireGameDir(5), 5);
        using var session = new E2E.ServerSession(profile, 5);
        System.Text.Json.JsonElement Run(string op, object args)
        {
            var response = session.HandleJson(op, args);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
            return response.GetProperty("result");
        }

        session.World!.FamilyBudget!.AlterFamilyBudget(0, -50000);
        Run("mode", new { mode = "build" });
        Run("view", new { editing = true });
        var slab = new { command = "FOUNDATION_RECT", x = 19, y = 33, x2 = 6, y2 = 6, height = 2, level = 1 };
        Assert.True(Run("architecture", slab).GetProperty("applied").GetBoolean());
        var pool = slab with { x = 21, y = 35, x2 = 2, y2 = 2, height = 4 };
        Assert.True(Run("architecture", pool).GetProperty("applied").GetBoolean());
        Assert.True(Run("architecture", pool with { command = "POOL_RECT" }).GetProperty("applied").GetBoolean());
        var ladder = new { guid = 0x4208b8e3u, x = 22 * 16 + 8, y = 38 * 16 + 8, direction = 1, level = 1 };
        var board = ladder with { guid = 0x31a0e42cu };
        Assert.False(Run("previewObject", ladder).GetProperty("valid").GetBoolean());
        Assert.False(Run("previewObject", board).GetProperty("valid").GetBoolean());
        var deck = pool with { y = 38, y2 = 0 };
        Assert.True(Run("architecture", deck).GetProperty("applied").GetBoolean());
        Assert.True(Run("previewObject", ladder).GetProperty("valid").GetBoolean());
        Assert.False(Run("previewObject", board).GetProperty("valid").GetBoolean());
        var landing = deck with { x = 22, x2 = 0, y = 39 };
        Assert.True(Run("architecture", landing).GetProperty("applied").GetBoolean());
        Assert.True(Run("previewObject", board).GetProperty("valid").GetBoolean());
        Run("buyObject", divingBoard ? board : ladder);
        for (var i = 0; i < 16 && session.World.HasVisibleBlockingDialog; i++)
        {
            var dialog = session.World.DialogRecords.First(d => d.Visible && d.Blocking && d.State < 2);
            Run("dialogResponse", new { token = dialog.Token, code = 0 });
        }
        Assert.Equal("straddles-edge", Run("architecture", deck with { height = 2 }).GetProperty("refused").GetString());
        Assert.Equal(4, session.World.LotFoundation!.Units(22, 38));
        Assert.Equal(!divingBoard, Run("architecture", landing with { height = 2 }).GetProperty("applied").GetBoolean());
    }
}
