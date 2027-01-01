using SimsEngine.Simulation;
using static SimsEngine.Tests.E2E.GenerationsE2ETests;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class LeftoversTests
{
    [Fact]
    public void RefrigerateAndServe()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var world = server.World!;
        var cook = world.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.FamilyNumber] > 0 && !PersonAgeCategory.IsChild(p)).Skip(1).First();
        var fridge = world.WalkOrder.First(o => o.TypeRecord?.Key == 0x675c18af);
        Answer(server, world, []);
        world[SimulationGlobal.FreeWill] = 0;
        cook[PersonData.CookingHouseBrokenSkill] = 900;
        cook.Motives[(int)Motive.Hunger] = -60;
        void Choose(XObject target, string name)
        {
            var menu = InteractionMenus.Read(world, cook, target);
            var choice = menu.FirstOrDefault(c => c.ActionText!.Contains(name, StringComparison.OrdinalIgnoreCase));
            Assert.True(choice != null, string.Join(",", menu.Select(c => c.ActionText)));
            Assert.True(world.EnqueueInteractionAction(cook, choice));
        }
        void Finish()
        {
            for (int i = 0; i < 6000; i++)
            {
                server.BatchRun(1);
                Answer(server, world, []);
                if (i > 30 && cook.CurrentActionRecord?.Owner == null && cook.ActionQueueCurrent == cook.ActionQueueEnd) return;
            }
            Assert.Fail("Action did not end");
        }
        Choose(fridge, "Serve");
        Finish();
        var food = world.WalkOrder.Single(o => o.TypeRecord?.Key == 0x15866694);
        Choose(food, "Grab a Plate");
        Finish();
        Assert.Equal(5, food.Attributes[2]);
        Choose(food, "Put Away Leftovers");
        Finish();
        string State() => $"{food.Position} cold={food.ColdTicks} hidden={food[ObjectData.Hidden]} hand={cook.Slots[1]} food={string.Join(",",food.Attributes)}";
        Assert.True(food.ColdTicks > 0, State());
        Assert.Equal(0, cook.Slots[1]);
        var phase = food.ColdTicks;
        var quality = food.Attributes[0];
        void Run(string operation, object args)
        {
            var result = server.HandleJson(operation, args);
            Assert.True(result.GetProperty("ok").GetBoolean(), result.ToString());
        }
        Run("save", new { slot = "leftovers", lot = true });
        Run("closeLot", new { save = false });
        Run("load", new { slot = "leftovers" });
        world = server.World!;
        cook = (XPerson)world.ObjectById(cook.Id)!;
        fridge = world.ObjectById(fridge.Id)!;
        food = world.ObjectById(food.Id)!;
        Assert.Equal(phase, food.ColdTicks);
        Assert.Equal(quality, food.Attributes[0]);
        Assert.Empty(InteractionMenus.Read(world, cook, food));
        Choose(fridge, "Get Leftovers");
        Finish();
        Assert.True(food.ColdTicks == 0 && food[ObjectData.ContainerId] > 0 && cook.Slots[1] == 0, State());
        Assert.Equal(5, food.Attributes[2]);
        Choose(food, "Grab a Plate");
        Finish();
        Assert.Equal(4, food.Attributes[2]);
        Choose(food, "Put Away Leftovers");
        Finish();
        Assert.True(food.ColdTicks > 0, State());
        var main = world.SavedExecutionStacks[food.Id].Frames.Single(f => f.TreeId == 4209);
        main.Locals[0] = (short)(main.Locals[1] - 1);
        var idle = world.SavedExecutionStacks[food.Id].Top!;
        Assert.Equal(280, idle.TreeId);
        idle.Parameters[0] = 30;
        world.ClockManager.SetWaitTicksAt(food.ClockManagerIndex, 30);
        server.BatchRun(100);
        Assert.True(Leftovers.Fresh(food), State());
        server.BatchRun(500);
        Assert.DoesNotContain(InteractionMenus.Read(world, cook, fridge), c => c.ActionText == "Get Leftovers");
        Assert.Null(world.ObjectById(food.Id));
    }
}
