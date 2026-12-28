using SimsEngine.Simulation;
using SimsSimulation;

namespace SimsEngine.Tests;

public sealed class NpcNameTests
{
    [InstalledFact]
    public void SpanishNpcNamesReplaceFileLabelsOnAndOffTheLot()
    {
        var game = TestGameLocator.Locate()!;
        var world = WorldBootstrap.Load(game, Path.Combine(game, "UserData", "Houses", "House05.iff"), 6).World;
        foreach (var (guid, file, expected) in new[]
        {
            (0x3396aa53u, "npc_superstar_monroe", "Marilyn Monroe"),
            (0x8c1bea25u, "NPC_Superstar_Butler", "Ambrosio"),
            (0xc61931dcu, "maid", "Brigita la Doncella")
        })
        {
            var sim = Assert.IsType<XPerson>(world.ObjectFactory!(unchecked((int)guid)));
            world.Add(sim);
            var neighbor = world.BindPersonToNeighborRecord(sim)!;
            neighbor.Name = file;
            Assert.Equal(expected, world.NeighborDisplayName(neighbor));
            Assert.Equal(expected, world.SimDisplayName(sim));
            sim.Name = file.ToUpperInvariant() + ".iff";
            Assert.Equal(expected, world.SimDisplayName(sim));
            var menu = new InteractionMenuContext(world);
            Assert.Equal(expected, menu.Expand("$Me", sim, new StackFrame(sim.Id, [], [])));
            Assert.Equal(file, neighbor.Name);
            neighbor.Name = "Ruby";
            Assert.Equal("Ruby", world.SimDisplayName(sim));
            sim.Name = "NPC_Fan";
            Assert.Equal("NPC_Fan", world.SimDisplayName(sim));
        }
    }
}
