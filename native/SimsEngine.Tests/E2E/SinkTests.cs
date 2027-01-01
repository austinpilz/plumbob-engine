using SimsEngine.Content;
using SimsEngine.Simulation;
using Xunit;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
public sealed class SinkTests
{
    [Fact]
    public void BrokenSinkFinishesDishWashing()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var world = server.World!;
        var sim = world.WalkOrder.OfType<XPerson>().First(p => p[PersonData.FamilyNumber] > 0);
        var sink = world.WalkOrder.First(o => o.TypeRecord?.BehaviorScope is BehaviorScope s && s.FindNamedTree("wash dish core") > 0);
        var scope = (BehaviorScope)sink.TypeRecord!.BehaviorScope!;
        var washing = scope.FindNamedTree("wash dish core");
        var stack = TreeRunner.StartObjectTree(world, sim, scope, washing, sink.StackObjectKey, world.ResolveCodeOwner(sink, scope), [0])!;
        stack.Top!.Instruction = 21;
        stack.Top.Locals[2] = 3;
        stack.Top.Locals[0] = 1;
        var brokeDuringWash = false;
        sim.InteractingObjects.Add(sink);
        world.SavedExecutionStacks[sim.Id] = stack;
        server.HandleJson("speed", new { value = 1 });
        for (int i = 0; i < 900; i++)
        {
            server.BatchRun(1);
            GenerationsE2ETests.Answer(server, world, []);
            Assert.DoesNotContain(world.ThreadErrors, e => e.ObjectId == sim.Id);
            if (!brokeDuringWash && sim.AnimationPlayback?.Clip.Name.EndsWith("sink-washdishes-loop", StringComparison.OrdinalIgnoreCase) == true)
            {
                sink[ObjectData.RepairState] = 1;
                brokeDuringWash = true;
            }
            if (!stack.Frames.Any(f => f.TreeId == washing))
            {
                Assert.True(brokeDuringWash);
                Assert.False(sim.PrimaryAnimationWaiting);
                return;
            }
        }
        Assert.Fail(string.Join(" / ", stack.Frames.Select(f => $"{f.TreeId}:{f.Instruction} {string.Join(',',f.Locals)}")));
    }
}
