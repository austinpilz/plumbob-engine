using System.Text;
using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL.Online;
using SimsTown;
using static SimsEngine.Tests.WorldBootstrapFamilySelectionTests;

namespace SimsEngine.Tests.Online;

/// <summary>The real simulation, on made-up game files, opening and saving lots in a town that lives on a server.</summary>
[Collection("Neighborhoods")]
public class TownEngineTests
{
    private const ushort Owners = 13, Visitors = 6;

    private sealed class Computer(TownClient client, string game, string session)
    {
        private readonly MemoryStream output = new();
        internal TownClient Client => client;
        internal SimulationServer Engine { get; private set; } = null!;

        internal void Start()
        {
            Neighborhoods.Current = 1;
            Engine = SimulationServer.Load(game, session, client.Folder.Profile, 0, new StreamWriter(output, new UTF8Encoding(false)) { AutoFlush = true });
        }

        internal JsonElement Do(object command)
        {
            output.SetLength(0);
            Neighborhoods.Current = 1;
            Engine.Handle(JsonSerializer.Serialize(command));
            return Encoding.UTF8.GetString(output.ToArray()).Split('\n', StringSplitOptions.RemoveEmptyEntries)
                .Select(line => JsonDocument.Parse(line).RootElement.Clone()).Single(line => line.GetProperty("type").GetString() == "response");
        }

        internal void Must(object command)
        {
            var response = Do(command);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        }
    }

    [Fact]
    public async Task TwoRealSimulationsShareOneTown()
    {
        using var game = SyntheticNeighborhoodScope.Create();
        foreach (var (house, guid) in new[] { (69, OwnerGuid), (56, VisitorGuid) })
        {
            var path = game.WriteHouse(house, [guid]);
            var simi = new ChunkBuilder().U8(0).U8(0).U8(0).U8(0).S32(0x0e).Tag("IMIS");
            for (var index = 0; index < 0x10; index++) simi.S16(0);
            simi.U32(0).S32(0).S16(0).S32(0).S32(7).S32(0);
            var lot = new IffFile(File.ReadAllBytes(path), path).WithAddedChunk(ResourceType.Parse("SIMI"), 1, simi.ToArray());
            // An empty lot: no walls, no floors, every tile inside the boundary.
            foreach (var (id, size, fill) in new (ushort, int, byte)[] { (1, 1, 0), (2, 8, 0), (8, 1, 1), (11, 2, 0) })
                lot = lot.WithAddedChunk(ResourceType.Parse("Arry"), id, new ChunkBuilder().S16(0).S16(0).S32(64).S32(64).S32(size).U32(0).Raw(Enumerable.Repeat(fill, 64 * 64 * size).ToArray()).ToArray());
            File.WriteAllBytes(path, lot.Bytes.ToArray());
        }
        await using var world = await TownWorld.Start(from: game.UserData);
        var alice = new Computer(await world.Join("Alice"), game.GameDir, Path.Combine(world.Computer("Alice"), "session"));
        var bob = new Computer(await world.Join("Bob"), game.GameDir, Path.Combine(world.Computer("Bob"), "session"));
        alice.Start();
        bob.Start();

        Assert.False(alice.Do(new { id = "1", op = "openLot", house = 69 }).GetProperty("ok").GetBoolean());
        Assert.True((await alice.Client.TakeHousehold(Owners)).Ok);
        Assert.True((await bob.Client.TakeHousehold(Visitors)).Ok);
        await TownWorld.Until(() => alice.Client.Rules.IsFamilyBusy((short)Visitors) && bob.Client.Rules.IsFamilyBusy((short)Owners), "both claims are known");
        Assert.False(alice.Do(new { id = "2", op = "openLot", house = 56 }).GetProperty("ok").GetBoolean());
        alice.Must(new { id = "3", op = "openLot", house = 69 });
        bob.Must(new { id = "3", op = "openLot", house = 56 });

        // Neither simulation may pull the other's Sims in as visitors, and both number new Sims from their own slots.
        Assert.True(alice.Engine.World!.IsInUseElsewhere(alice.Engine.World.Neighbors[1]));
        Assert.False(alice.Engine.World.IsInUseElsewhere(alice.Engine.World.Neighbors[2]));
        var slots = new[] { alice, bob }.Select(computer => computer.Engine.World!.AllocateNeighborSlot()).ToArray();
        Assert.True(slots[0] > 3 && slots[1] > 3 && slots[0] != slots[1], string.Join(" ", slots));

        foreach (var command in new object[]
        {
            new { id = "4", op = "createHousehold", familyName = "New" }, new { id = "4", op = "load", slot = "manual" }, new { id = "4", op = "restoreBackup", backup = "x" },
            new { id = "4", op = "cheat", code = "rosebud" }, new { id = "4", op = "neighborhood", mode = 1, edit = "evict:69" }, new { id = "4", op = "neighborhood", mode = 1, neighborhood = 2 },
        })
            Assert.False(alice.Do(command).GetProperty("ok").GetBoolean(), command.ToString());

        Spend(alice, 100);
        Befriend(alice.Engine.World, 2, 1, 65);
        Spend(bob, 200);
        alice.Must(new { id = "5", op = "save", slot = "manual", lot = true });
        bob.Must(new { id = "5", op = "save", slot = "manual", lot = true });
        alice.Must(new { id = "6", op = "closeLot", save = false });
        bob.Must(new { id = "6", op = "closeLot", save = false });
        Assert.Null(await alice.Client.ReturnHousehold());
        Assert.Null(await bob.Client.ReturnHousehold());

        var town = world.Town;
        Assert.Equal(1373 - 100, town.Household(Owners).Budget);
        Assert.Equal(1529 - 200, town.Household(Visitors).Budget);
        Assert.Equal(65, town.Feels(OwnerGuid, VisitorGuid)![0]);
        Assert.Equal(65, town.Feels(VisitorGuid, OwnerGuid)![0]);

        // And the other way round: each opens what the other left.
        await alice.Client.RefreshMap();
        Assert.True((await alice.Client.TakeHousehold(Visitors)).Ok);
        alice.Must(new { id = "7", op = "openLot", house = 56 });
        Assert.Equal(1529 - 200, ((FamilyBudget)alice.Engine.World!.FamilyBudget!).ActiveFamily!.Budget);

        static void Spend(Computer computer, int amount)
        {
            var budget = (FamilyBudget)computer.Engine.World!.FamilyBudget!;
            budget.ActiveFamily = budget.ActiveFamily!.WithBudget(budget.ActiveFamily.Budget - amount);
        }

        static void Befriend(SimulationWorld world, short a, short b, int score)
        {
            foreach (var (from, to) in new[] { (a, b), (b, a) })
            {
                world.Neighbors[from].Relationships.Resize(to, 4);
                world.Neighbors[from].Relationships.Set(to, 0, score);
                world.MarkRelationshipsChanged(world.Neighbors[from], world.Neighbors[to]);
            }
        }
    }
}
