using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsEngine.Tests;

public sealed class TerrainToolTests
{
    private sealed class Budget(int funds) : IFamilyBudget
    {
        public int Funds { get; private set; } = funds;
        public int ReadFamilyBudget() => Funds;
        public void AlterFamilyBudget(int expenseType, int amount) => Funds -= amount;
    }

    private static LotTerrain FlatTerrain(byte height = 0)
    {
        var data = new ChunkBuilder().S16(0).S16(0).S32(64).S32(64).S32(4).U32(0);
        for (var index = 0; index < 64 * 64; index++) data.Raw([height, height, height, height]);
        return LotTerrain.Read(new IffFile(ChunkBuilder.File(("Arry", 0, data.ToArray())), "lot.iff"));
    }

    [Fact]
    public void LevelingASlopeRestoresBuildingWithoutUnlockingFlatRestrictedTiles()
    {
        var terrainData = LotArray.CreateEmpty(64, 64, 4);
        terrainData.Data[(10 * 64 + 10) * 4 + 1] = 1;
        var flags = LotArray.CreateEmpty(64, 64, 1);
        flags.Data[10 * 64 + 10] = 6;
        flags.Data[10 * 64 + 11] = 6;
        flags.Data[11 * 64 + 10] = 0x27;
        var lot = new IffFile(ChunkBuilder.File(
            ("Arry", 0, terrainData.ToChunkData(terrainData.Data)),
            ("Arry", 8, flags.ToChunkData(flags.Data))), "lot.iff");
        var terrain = LotTerrain.Read(lot);
        terrain.SetHeight(10, 10, 0);

        var tiles = LotTiles.Read(terrain.WriteTo(lot));
        Assert.True(tiles.Buildable(10, 10, 1));
        Assert.False(tiles.Buildable(10, 11, 1));
        Assert.False(tiles.InsideLot(11, 10));
    }

    [InstalledFact]
    public void ClearingAndLevelingTheHicksSlopeAllowsFlooring()
    {
        const short house = 76;
        var game = E2E.E2EHarness.RequireGameDir(house);
        var lot = IffFile.Open(E2E.E2EHarness.FindHouseSource(game, 1, house)!);
        const int x = 30, y = 28;
        var tiles = LotTiles.Read(lot);
        var terrain = LotTerrain.Read(lot);
        var world = new SimulationWorld();
        var budget = new Budget(1000);
        var catalog = FloorCatalog.Open(game);
        Assert.True(tiles.InsideLot(x, y));
        Assert.False(tiles.Buildable(x, y, 1));

        var level = new TerrainTool(world, terrain, budget, 1, tiles);
        Assert.True(level.Level(x, y, x + 1, y + 1, 0) > 0);
        var leveled = terrain.WriteTo(lot);
        var floor = new FloorTool(world, LotFloors.Read(leveled, 1), catalog, budget, terrain,
            tiles: LotTiles.Read(leveled));
        Assert.Equal(1, floor.Rectangle(x, y, x, y, 1));
    }

    [Fact]
    public void RaisingAVertexChargesPerUnitAndKeepsTheTilesCornersInAgreement()
    {
        var terrain = FlatTerrain();
        var tool = new TerrainTool(new SimulationWorld(), terrain, new Budget(1000), 2);
        Assert.Equal(1, tool.Raise(10, 10, 3));
        Assert.Equal(6, tool.Pending);
        Assert.Equal(3, terrain.Height(10, 10));
        Assert.Equal(3, terrain.Corners(9, 10)[2]);
        Assert.Equal(3, terrain.Corners(10, 9)[0]);
        Assert.Equal(3, terrain.Corners(9, 9)[3]);
    }

    [Fact]
    public void ASteepChangePullsNeighboursToWithinFiveAndChargesTheExtra()
    {
        var terrain = FlatTerrain();
        var tool = new TerrainTool(new SimulationWorld(), terrain, new Budget(1000), 1);
        Assert.Equal(5, tool.Raise(10, 10, 10));
        Assert.Equal(5, terrain.Height(9, 10));
        Assert.Equal(5, terrain.Height(11, 10));
        Assert.Equal(5, terrain.Height(10, 9));
        Assert.Equal(5, terrain.Height(10, 11));
        Assert.Equal(10 + 4 * 5, tool.Pending);
    }

    [Fact]
    public void HeightsAreClampedToTheMaximum()
    {
        var terrain = FlatTerrain(0x3d);
        var tool = new TerrainTool(new SimulationWorld(), terrain, new Budget(1000), 1);
        tool.Raise(10, 10, 200);
        Assert.Equal(TerrainTool.MaximumHeight, terrain.Height(10, 10));

        var lowTerrain = FlatTerrain(3);
        var lowTool = new TerrainTool(new SimulationWorld(), lowTerrain, new Budget(1000), 1);
        lowTool.Raise(10, 10, -50);
        Assert.Equal(0, lowTerrain.Height(10, 10));
    }

    [Fact]
    public void AnUnaffordableEditChangesNothingAndSetsInsufficientFunds()
    {
        var terrain = FlatTerrain();
        var tool = new TerrainTool(new SimulationWorld(), terrain, new Budget(5), 2);
        Assert.Equal(0, tool.Raise(10, 10, 3));
        Assert.True(tool.InsufficientFunds);
        Assert.Equal(0, terrain.Height(10, 10));
        Assert.Equal(0, tool.Pending);
    }

    [Fact]
    public void VerticesOutsideTheEditableBorderAreRefused()
    {
        var terrain = FlatTerrain();
        var tool = new TerrainTool(new SimulationWorld(), terrain, new Budget(1000), 1);
        Assert.Equal(0, tool.Raise(1, 10, 3));
        Assert.True(tool.Refused);
        Assert.Equal(0, terrain.Height(1, 10));
    }

    [Fact]
    public void LevelBringsTheRectangleToTheHeightAndCommitChargesIt()
    {
        var terrain = FlatTerrain();
        var budget = new Budget(1000);
        var tool = new TerrainTool(new SimulationWorld(), terrain, budget, 1);
        Assert.Equal(4, tool.Level(10, 10, 11, 11, 4));
        Assert.All(new[] { (10, 10), (11, 10), (10, 11), (11, 11) }, vertex => Assert.Equal(4, terrain.Height(vertex.Item1, vertex.Item2)));
        Assert.Equal(16, tool.Commit());
        Assert.Equal(984, budget.Funds);
        Assert.Equal(0, tool.Pending);
    }
}
