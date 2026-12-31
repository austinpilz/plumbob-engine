using System.Buffers.Binary;
using System.Runtime.CompilerServices;
using SimsEngine.Content;
using SimsEngine.Formats;

namespace SimsEngine.Simulation;

internal static class WeddingSocial
{
    internal const ushort Opcode = 0xf5;
    private const uint Social = 0x3317a9cf, Date = 0xfd4fb8e4, Proposition = 0xeff48a36;
    private enum Step : byte
    {
        Ready, Hosting, Accepted, EndEngagement, Promise, Part, SameHouse, Married, FirstVow,
        TakePlace, Watch, Gather, JoinHost, Consent, Postpone, HouseholdWedding, Pending,
        Arch, Walk, Turn, Wait, Together, Seated, Sit, FaceCouple, WaitForSpace, TryAgain, ClearAisle
    }

    private sealed record Layout(int Offset, byte Exit);
    private static readonly ConditionalWeakTable<IffFile, Layout> Layouts = new();

    internal static bool Controller(XObject owner) => unchecked((uint)(owner.TypeRecord?.Key ?? 0)) is Social or Date or Proposition;

    private static Layout Inspect(IffFile file)
    {
        if (file.Find(ResourceType.Objd, 16807) is { Data.Length: >= 32 } definition &&
            BinaryPrimitives.ReadUInt32LittleEndian(definition.Data.Span[28..]) is Social or Date or Proposition &&
            file.Find(ResourceType.Bhav, Weddings.Proposer) is { } a && file.Find(ResourceType.Bhav, Weddings.Partner) is { } b)
        {
            var first = Bhav.Read(file, a).Instructions;
            var second = Bhav.Read(file, b).Instructions;
            var offset = first.Count == 73 && first[68].Opcode == 8224 ? 0 : 1;
            if (first.Count == 73 && first[19 + offset] is { Opcode: 44, Operand: [108, 1, ..] } &&
                first[3] is { Opcode: 2, Operand: [6, 0, 11, 0, ..] } &&
                first[28 + offset] is { Opcode: 2, Operand: [20, 0, 6, 2, ..] } && first[39 + offset].Opcode == 4245 &&
                first[46 + offset].Opcode == 4271 && first[30 + offset].Opcode == 23 &&
                first[24 + offset].Opcode == 44 && first[25 + offset].Opcode == 44 &&
                first[37 + offset].Opcode == 376 && first[38 + offset].Opcode == 340 &&
                second.Count == 34 && second[23].Opcode == 4212 && second[8] is { Opcode: 44, Operand: [109, 1, ..] } &&
                second[30].Opcode == 340 && second[22].Opcode == 4241 && second[31].Opcode == 376)
                return new(offset, first[38 + offset].TrueTarget);
        }
        return new(-1, 0);
    }

    internal static bool Supported(IffFile file) => Layouts.GetValue(file, Inspect).Offset >= 0;

    internal static Bhav Adapt(IffFile file, ushort id, Bhav tree)
    {
        if (id == Weddings.CheckHunger)
        {
            var steps = tree.Instructions;
            if (!Path.GetFileName(file.Source).Equals("PersonGlobals.iff", StringComparison.OrdinalIgnoreCase) ||
                steps.Count != 37 || steps[16] is not { Opcode: 8292, TrueTarget: 27 } ||
                steps[27] is not { Opcode: 23, TrueTarget: 2, Operand: [99, 1, ..] } ||
                steps[2] is not { Opcode: 44, TrueTarget: 18, Operand: [36, 0, ..] }) return tree;
            var updated = steps.ToList();
            updated[16] = steps[16] with { TrueTarget = (byte)steps.Count };
            updated.Add(new(Opcode, 18, 27, [(byte)Step.Pending,0,0,0,0,0,0,0], false));
            return new Bhav(tree.Signature, tree.Type, tree.StoredArgumentCount, tree.StoredLocalCount,
                tree.TreeVersion, updated, tree.TrailingBytes);
        }
        var layout = Layouts.GetValue(file, Inspect);
        if (layout.Offset < 0) return tree;
        var nodes = tree.Instructions.ToList();
        byte Add(BhavInstruction node)
        {
            var index = checked((byte)nodes.Count);
            nodes.Add(node);
            return index;
        }
        byte Test(Step step, byte yes, byte no) => Add(new(Opcode, yes, no, [(byte)step,0,0,0,0,0,0,0], false));
        byte Play(ushort clip, byte next) => Add(new(44, next, (byte)nodes.Count, [(byte)clip,(byte)(clip >> 8),0,0,0,0,0,0], false));
        byte Say(byte sound, byte next) => Add(new(23, next, next, [sound,0,0,0,0,0,0,0], false));
        void Continue(int index, byte next) => nodes[index] = nodes[index] with { TrueTarget = next };
        byte Stand(byte next, byte fail) => Add(new(4213, next, fail, [255,255,255,255,255,255,255,255], false));
        byte Procession(byte next, byte fail)
        {
            var together = Test(Step.Together, next, fail);
            var wait = Test(Step.Wait, (byte)(nodes.Count + 1), together);
            Add(new(370, wait, fail, [10,0,0,0,0,0,0,0], false));
            return Test(Step.Walk, Test(Step.Turn, wait, fail), fail);
        }

        // Preserve the installed node numbers so a save during a social resumes on the same instruction.
        if (id == Weddings.Guest)
        {
            if (nodes.Count != 17 || nodes[0].Opcode != 4243 || nodes[6].Opcode != 4164 ||
                nodes[9] is not { Opcode: 44, Operand: [144, 1, ..] } || nodes[13].Opcode != 370)
                return tree;
            const byte done = BhavInstruction.ReturnTrue;
            var watch = Test(Step.Watch, 1, done);
            var face = Test(Step.FaceCouple, watch, done);
            var route = Test(Step.TakePlace, face, Test(Step.TakePlace, face, done));
            var retry = Test(Step.TryAgain, (byte)(nodes.Count + 1), route);
            var idle = Add(new(370, (byte)(nodes.Count + 1), done, [10,0,0,0,0,0,0,0], false));
            var row = Test(Step.WaitForSpace, idle, (byte)(nodes.Count + 1));
            Test(Step.Sit, watch, retry);
            nodes[0] = nodes[0] with { Opcode = Opcode, TrueTarget = watch, FalseTarget = Stand(row, done),
                Operand = [(byte)Step.Seated,0,0,0,0,0,0,0] };
            Continue(1, Stand(Test(Step.FaceCouple, 14, done), done));
            Continue(13, watch);
            // The partner's exit sets the controller's B state to finished. Guests must leave independently.
            Continue(10, done);
        }
        else if (id == Weddings.Proposer)
        {
            var delta = layout.Offset;
            var exit = layout.Exit;
            var entry = nodes[3].TrueTarget;
            var fail = nodes[entry].FalseTarget;
            var arrive = Test(Step.Arch, Stand(Procession(nodes[entry].TrueTarget, fail), fail), entry);
            var invite = Add(nodes[39 + delta] with { TrueTarget = arrive, FalseTarget = arrive });
            Continue(3, Test(Step.Gather, Test(Step.ClearAisle, invite, fail), arrive));
            var part = Say(134, Play(423, Play(425, Test(Step.Part, exit, exit))));
            var ceremony = Test(Step.Accepted, nodes[39 + delta].TrueTarget, Play(32, exit));
            var begin = Test(Step.EndEngagement, part, Test(Step.Hosting, ceremony, nodes[28 + delta].TrueTarget));
            Continue(28 + delta, Test(Step.Ready, begin, exit));
            Continue(19 + delta, Test(Step.Promise, exit, nodes[19 + delta].TrueTarget));
            Continue(30 + delta, Test(Step.FirstVow, (byte)(25 + delta), (byte)(24 + delta)));
            var change = (byte)(38 + delta);
            var kiss = Test(Step.Consent, (byte)(27 + delta), change);
            Continue(24 + delta, kiss);
            Continue(25 + delta, kiss);
            Continue(37 + delta, Test(Step.Hosting, (byte)(30 + delta), (byte)(46 + delta)));
        }
        else
        {
            var approach = Test(Step.JoinHost, 3, 4);
            var stand = Stand(Test(Step.Arch, Procession(23, 4), approach), 4);
            Continue(0, Test(Step.Gather, Test(Step.ClearAisle, stand, 4), 3));
            var turnAway = Add(new(295, 1, 1, [255,255,255,255,255,255,255,255], false));
            var part = Play(424, Say(150, Play(421, turnAway)));
            var postpone = Play(35, Test(Step.Postpone, 1, 1));
            var ceremony = Test(Step.Accepted, 31, postpone);
            var begin = Test(Step.EndEngagement, part, Test(Step.Hosting, ceremony, 5));
            Continue(23, Test(Step.Ready, begin, 1));
            Continue(8, Test(Step.Promise, 1, 31));
            Continue(31, Test(Step.FirstVow, 15, 14));
            var restore = Add(nodes[30] with { TrueTarget = 1, FalseTarget = 1 });
            var kiss = Test(Step.Consent, 16, restore);
            Continue(14, kiss);
            Continue(15, kiss);
            Continue(30, Test(Step.SameHouse, Test(Step.HouseholdWedding, 1, 1), 22));
            Continue(22, Test(Step.Married, 1, 1));
        }
        return new Bhav(tree.Signature, tree.Type, tree.StoredArgumentCount, tree.StoredLocalCount,
            tree.TreeVersion, nodes, tree.TrailingBytes);
    }

    internal static PrimitiveResult Execute(in TreeContext context, byte operation)
    {
        var (world, me, frame) = context;
        if (frame.TreeId == Weddings.CheckHunger && (Step)operation == Step.Pending)
            return me is XPerson waiting && Weddings.Pending(waiting) ? PrimitiveResult.True : PrimitiveResult.False;
        if (frame.TreeId is not (Weddings.Proposer or Weddings.Partner or Weddings.Guest) ||
            frame.Table is not BehaviorScope scope || !Supported(scope.Private) ||
            me is not XPerson { CurrentActionRecord: { Owner: { } controller, Secondary: XPerson other } action } sim ||
            !Controller(controller)) return PrimitiveResult.False;
        var leading = frame.TreeId == Weddings.Proposer;
        var (actor, partner) = leading ? (sim, other) : (other, sim);
        var mode = action.Parameters[0];
        bool yes;
        switch ((Step)operation)
        {
            case Step.Gather:
                // The controller counts participants before the stock entry registers a Sim who is still walking.
                if (mode != 0)
                {
                    if (controller.Relationships.Count(sim.Id) == 0) controller.Relationships.Resize(sim.Id, 1);
                    controller.Relationships.Set(sim.Id, 0, 1);
                    controller.Attributes[3] = (short)(other.CurrentActionRecord?.Owner == controller ? 2 : 1);
                }
                if (mode != Weddings.Host) return PrimitiveResult.False;
                if (controller.Attributes[21] == 0) controller.Attributes[21] = 2;
                yes = !leading || controller.Attributes[9] == 1 && Weddings.Valid(world, actor, partner, mode);
                break;
            case Step.JoinHost:
                if (frame.Waiting) return RouteExecutor.Continue(world, sim, frame, context.Stack);
                return JoinHost(world, partner, frame, actor, context.Stack);
            case Step.ClearAisle:
                if (action.Parameters[1] == 0) return PrimitiveResult.True;
                if (WeddingArch.From(world, action) is not { } aisle) return PrimitiveResult.False;
                yes = aisle.HasRoom(world, actor, partner);
                if (!yes && leading)
                {
                    var words = WeddingWords.For(world.Language);
                    world.CreateMessageDialog(actor, partner, words.Wedding, words.ClearAisle,
                        world.UiTextString(142, 0) ?? "OK", null, null, awaitsResponse: false);
                }
                break;
            case Step.Arch:
                yes = mode == Weddings.Host && action.Parameters[1] != 0;
                break;
            case Step.Walk:
                if (frame.Waiting) return RouteExecutor.Continue(world, sim, frame, context.Stack);
                if (WeddingArch.From(world, action) is not { } arch) return PrimitiveResult.False;
                return RouteExecutor.StartDirectPosition(world, sim, frame, arch.Mark(leading), context.Stack);
            case Step.Turn:
                if (frame.Waiting) return RouteExecutor.Continue(world, sim, frame, context.Stack);
                if (WeddingArch.From(world, action) is not { } site) return PrimitiveResult.False;
                return Face(world, sim, frame, site.Mark(!leading));
            case Step.Wait:
                var index = leading ? 20 : 21;
                if (controller.Attributes[index] != 5) action.Parameters[3] = unchecked((short)world.Clock.Ticks);
                controller.Attributes[index] = 5;
                if (sim.ActiveActionCancelRequested || other.ActiveActionCancelRequested ||
                    other.CurrentActionRecord?.Owner != controller && !Weddings.Pending(other))
                    return PrimitiveResult.False;
                var elapsed = unchecked((ushort)(world.Clock.Ticks - action.Parameters[3]));
                if (controller.Attributes[leading ? 21 : 20] < 5)
                    return elapsed < 900 ? PrimitiveResult.True : PrimitiveResult.False;
                yes = leading && elapsed < 420 && world.WalkOrder.OfType<XPerson>().Any(p => Arriving(p, controller));
                break;
            case Step.Together:
                yes = other.CurrentActionRecord?.Owner == controller && Weddings.Valid(world, actor, partner, mode) &&
                    WeddingArch.From(world, action) is { } stage && stage.Mark(true) == actor.Position &&
                    stage.Mark(false) == partner.Position;
                break;
            case Step.Seated:
                yes = other.CurrentActionRecord?.Owner == controller &&
                    WeddingArch.From(world, other.CurrentActionRecord)?.InSeat(world, sim) == true;
                break;
            case Step.WaitForSpace:
                yes = other.CurrentActionRecord?.Owner == controller && !sim.ActiveActionCancelRequested &&
                    WeddingArch.From(world, other.CurrentActionRecord)?.WaitForSpace(world, sim, action) == true;
                break;
            case Step.TryAgain:
                yes = action.Parameters[1] is > 0 and < 3 && action.Parameters[3] != 0 &&
                    other.CurrentActionRecord?.Owner == controller && !sim.ActiveActionCancelRequested;
                break;
            case Step.Sit:
                if (other.CurrentActionRecord?.Owner != controller || sim.ActiveActionCancelRequested)
                    return PrimitiveResult.False;
                return WeddingArch.From(world, other.CurrentActionRecord)?.Seat(world, sim, action, context.Stack) ?? PrimitiveResult.False;
            case Step.FaceCouple:
                if (frame.Waiting) return RouteExecutor.Continue(world, sim, frame, context.Stack);
                if (WeddingArch.From(world, other.CurrentActionRecord) is not { } stageFront) return PrimitiveResult.True;
                return Face(world, sim, frame, stageFront.Center);
            case Step.TakePlace:
                if (frame.Waiting) return RouteExecutor.Continue(world, sim, frame, context.Stack);
                if (other.CurrentActionRecord?.Owner != controller || sim.ActiveActionCancelRequested)
                    return PrimitiveResult.False;
                if (WeddingArch.From(world, other.CurrentActionRecord) is { } venue)
                {
                    action.Parameters[1] = 3;
                    return venue.Stand(world, sim, frame, context.Stack);
                }
                var place = new RoutingSlotRequest
                {
                    Standing = 1, Facing = -2, Flags = 0xfe,
                    MinProximity = 27, OptimalProximity = 34, MaxProximity = 56, Resolution = 8
                };
                return RouteExecutor.Start(world, sim, frame, other, place, context.Stack);
            case Step.Watch:
                yes = other.CurrentActionRecord?.Owner == controller && !sim.ActiveActionCancelRequested &&
                    sim.Position.Height == (WeddingArch.From(world, other.CurrentActionRecord)?.Center ?? other.Position).Height;
                break;
            case Step.Ready:
                yes = mode == 0 || other.CurrentActionRecord?.Owner == controller &&
                    Weddings.Valid(world, actor, partner, mode);
                break;
            case Step.Hosting:
                yes = mode == Weddings.Host;
                break;
            case Step.Accepted:
                yes = controller.Attributes[9] == 1;
                break;
            case Step.Postpone:
                byte line = controller.Attributes[9] switch
                {
                    3 => 26, 4 => 20, 5 => 23, 6 => 33, 7 => 34, 8 => 35, 9 => 36, _ => 19
                };
                return DialogPrimitive.Execute(context, [0,0,line,0,0,0,0,0]);
            case Step.Consent:
                if (mode != Weddings.Host) return PrimitiveResult.True;
                if (controller.Attributes[9] != 1 || other.CurrentActionRecord?.Owner != controller)
                    return PrimitiveResult.False;
                if (!leading) return controller.Attributes[7] == 28 ? PrimitiveResult.True : PrimitiveResult.Stop;
                yes = Weddings.Valid(world, actor, partner, mode);
                if (!yes) controller.Attributes[9] = 0;
                break;
            case Step.EndEngagement:
                yes = mode == Weddings.CallOff;
                break;
            case Step.Promise:
                if (mode != Weddings.Engage) return PrimitiveResult.False;
                if (leading && Weddings.Valid(world, actor, partner, mode))
                {
                    Weddings.Finish(world, actor, partner, WeddingStatus.Engaged);
                    Weddings.Announce(world, actor, partner, WeddingStatus.Engaged);
                }
                return PrimitiveResult.True;
            case Step.Part:
                if (mode == Weddings.CallOff && Weddings.Valid(world, actor, partner, mode))
                {
                    Weddings.Finish(world, actor, partner, WeddingStatus.None);
                    Weddings.Announce(world, actor, partner, WeddingStatus.None);
                }
                return PrimitiveResult.True;
            case Step.SameHouse:
                yes = actor[PersonData.FamilyNumber] == partner[PersonData.FamilyNumber];
                break;
            case Step.HouseholdWedding:
            case Step.Married:
                if (actor[PersonData.FamilyNumber] == partner[PersonData.FamilyNumber] &&
                    actor[PersonData.FamilyNumber] == world.NeighborhoodFamilies?.ActiveFamilyNumber)
                {
                    Weddings.Finish(world, actor, partner, WeddingStatus.Married);
                    if ((Step)operation == Step.HouseholdWedding && mode == Weddings.Host)
                        Weddings.Announce(world, actor, partner, WeddingStatus.Married);
                }
                return PrimitiveResult.True;
            case Step.FirstVow:
                yes = actor[PersonData.Gender] == partner[PersonData.Gender] ? leading : sim[PersonData.Gender] == 0;
                break;
            default: throw new SimulationException(SimulationError.IllegalPrimitiveCode);
        }
        return yes ? PrimitiveResult.True : PrimitiveResult.False;
    }

    private static bool Arriving(XPerson person, XObject controller)
    {
        if (person.CurrentActionRecord is { ActionTree: Weddings.Guest } guest && guest.Owner == controller)
            return person.NativeRoute != null || guest.Parameters[1] < 3 && person[PersonData.Sitting] == 0;
        return person.ActionQueueCurrent != person.ActionQueueEnd &&
            person.ActionQueue[person.ActionQueueCurrent & 7] is { ActionTree: Weddings.Guest } pending &&
            pending.Owner == controller;
    }

    private static PrimitiveResult Face(SimulationWorld world, XPerson sim, StackFrame frame, ObjectPosition target) =>
        RouteExecutor.BeginLookTowardsFollow(world, sim, frame, [sim.Position, sim.Position, target]);

    private static PrimitiveResult JoinHost(SimulationWorld world, XPerson partner, StackFrame frame, XPerson actor, TreeStack? stack)
    {
        var host = actor.Position;
        var room = world.RoomAtTile(host.X >> 4, host.Y >> 4, host.Height);
        bool InRoom(ObjectPosition p) => p.Height == host.Height && world.RoomAtTile(p.X >> 4, p.Y >> 4, p.Height) == room;
        static int Distance(ObjectPosition a, ObjectPosition b) =>
            (a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y);

        if (!InRoom(partner.Position) || Distance(partner.Position, host) > 40 * 40)
        {
            var nearby = new RoutingSlotRequest
            {
                Standing = 1, Facing = -2, Flags = 0xff, MaxProximity = 32, Resolution = 8
            };
            return RouteExecutor.Start(world, partner, frame, actor, nearby, stack);
        }

        if (!world.IsInteriorRoom(room)) return PrimitiveResult.True;
        var doors = world.WalkOrder.Where(SimulationWorld.IsDoorPart).Select(o => o.Position)
            .Where(p => InRoom(p) && Distance(p, host) < 96 * 96).ToArray();
        if (!doors.Any(p => Distance(p, host) < 16 * 16 || Distance(p, partner.Position) < 25 * 25))
            return PrimitiveResult.True;
        var spots = from dx in Enumerable.Range(-4, 9)
                    from dy in Enumerable.Range(-4, 9)
                    let spot = new ObjectPosition(((host.X >> 4) + dx) * 16 + 8, ((host.Y >> 4) + dy) * 16 + 8, host.Height)
                    where spot.X >= 16 && spot.Y >= 16 && spot.X < world.ActiveLotDimension * 16 && spot.Y < world.ActiveLotDimension * 16
                        && InRoom(spot) && Distance(spot, host) >= 16 * 16 && !world.IsPoolTile(spot)
                        && doors.All(p => Distance(p, spot) >= 32 * 32)
                    orderby Distance(spot, partner.Position) + Distance(spot, host)
                    select spot;
        foreach (var spot in spots)
            if (world.CanPlaceObject(partner, spot, stack) && RouteExecutor.WalkCost(world, partner, spot) < float.MaxValue)
                return RouteExecutor.StartDirectPosition(world, partner, frame, spot, stack);
        return PrimitiveResult.True;
    }
}
