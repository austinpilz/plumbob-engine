using SimsEngine.Simulation;
using Xunit;

namespace SimsEngine.Tests;

public sealed class InteractionActionCancellationTests
{
    [Theory]
    [InlineData(61, 63, 62, 63, 61)]
    [InlineData(63, 61, 63, 61, 62)]
    public void MovingPendingActionChangesDequeueOrderAcrossWrap(int source, int target, int first, int second, int third)
    {
        var world = new SimulationWorld();
        var person = world.Add(new XPerson(10, PrimitiveTestWorld.Definition(XPerson.PersonType)));
        person.CurrentActionRecord = Action(30, 60);
        person.ActionQueueCurrent = 6;
        person.ActionQueueEnd = 9;
        for (int i = 0; i < 3; i++)
        {
            var slot = Action((short)(31 + i), 61 + i);
            slot.Secondary = slot.Owner;
            person.ActionQueue[(6 + i) & 7] = slot;
        }

        Assert.False(world.MoveQueuedAction(person, 60, target));
        Assert.False(world.MoveQueuedAction(person, source, 99));
        Assert.True(world.MoveQueuedAction(person, source, target));
        Assert.Equal(60, person.CurrentActionRecord.Sequence);
        foreach (var expected in new[] { first, second, third })
        {
            Assert.True(SimulationWorld.TryDequeueInteractionAction(person, out var next));
            Assert.Equal(expected, next!.Sequence);
            Assert.Equal(expected - 30, next.Owner!.Id);
        }
    }

    [Fact]
    public void CancellingQueuedSequenceRebuildsWrappedRingAndPreservesSurvivorOrder()
    {
        var world = new SimulationWorld();
        var person = world.Add(new XPerson(10, PrimitiveTestWorld.Definition(XPerson.PersonType)));
        person.ActionQueueCurrent = 6;
        person.ActionQueueEnd = 9;
        person.ActionQueue[6] = Action(31, 61);
        person.ActionQueue[7] = Action(32, 62);
        person.ActionQueue[0] = Action(33, 63);

        Assert.True(world.CancelInteractionAction(person, 62));

        Assert.Equal(0, person.ActionQueueCurrent);
        Assert.Equal(2, person.ActionQueueEnd);
        Assert.Equal(new[] { 61, 63 }, person.ActionQueue.Take(2).Select(item => item.Sequence));
        Assert.Equal(31, person.ActionQueue[0].Owner!.Id);
        Assert.Equal(33, person.ActionQueue[1].Owner!.Id);
    }

    [Fact]
    public void ActiveSequenceRequestsInterruptWithoutRemovingQueuedEntries()
    {
        var world = new SimulationWorld();
        var person = world.Add(new XPerson(10, PrimitiveTestWorld.Definition(XPerson.PersonType)));
        person.CurrentActionRecord = new ActionQueueSlot { Sequence = 70, Owner = world.Add(new XObject(70, PrimitiveTestWorld.Definition())) };
        person.GenericSimsCall02GateWordA84 = 70;
        person.ActionQueueEnd = 1;
        person.ActionQueue[0] = Action(31, 71);

        Assert.True(world.CancelInteractionAction(person, 70));
        Assert.False(world.CancelInteractionAction(person, 72));
        Assert.Equal((short)0, person.ActivePriority);
        Assert.True(person.ActiveActionCancelRequested);
        Assert.Equal(0, person.ActionQueueCurrent);
        Assert.Equal(1, person.ActionQueueEnd);
        Assert.Equal(71, person.ActionQueue[0].Sequence);
    }

    private static ActionQueueSlot Action(short targetId, int sequence) => new()
    {
        Owner = new XObject(targetId, PrimitiveTestWorld.Definition()),
        Sequence = sequence,
        RawDword10 = 1,
    };
}
