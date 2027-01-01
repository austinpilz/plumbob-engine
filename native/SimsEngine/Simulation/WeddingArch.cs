namespace SimsEngine.Simulation;

internal sealed record WeddingArch(XObject First, XObject Second)
{
    private const uint Left = 0xec51d001, Right = 0xec51d002;

    internal static bool IsPost(XObject item) => unchecked((uint)(item.TypeRecord?.Key ?? 0)) is Left or Right;

    private static int Distance(ObjectPosition a, ObjectPosition b) =>
        (a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y);

    private static bool Joined(XObject a, XObject b) =>
        IsPost(a) && IsPost(b) && a.TypeRecord!.Key != b.TypeRecord!.Key &&
        a.Position.Height == b.Position.Height && Distance(a.Position, b.Position) == 48 * 48;

    internal static WeddingArch? From(SimulationWorld world, ActionQueueSlot? action) =>
        action is { Parameters: [Weddings.Host, not 0, not 0, _] } &&
        world.ObjectById(action.Parameters[1]) is { } a && world.ObjectById(action.Parameters[2]) is { } b &&
        Joined(a, b) ? new(a, b) : null;

    private static WeddingArch? Find(SimulationWorld world, XObject post) =>
        world.MultiTileMembers(post) is [var a, var b] && Joined(a, b) ? new(a, b) : null;

    internal static WeddingArch? Nearest(SimulationWorld world, XPerson actor) =>
        world.WalkOrder.Where(o => o.Position.Height == actor.Position.Height && o.TypeRecord?.Key == unchecked((int)Left))
            .Select(o => Find(world, o)).OfType<WeddingArch>()
            .MinBy(arch => Distance(actor.Position, arch.Center));

    internal static void Append(SimulationWorld world, XPerson actor, XObject post, List<ActionQueueSlot> choices)
    {
        if (!IsPost(post) || Find(world, post) is not { } site ||
            !world.Neighbors.TryGetValue(actor[PersonData.NeighborId], out var first)) return;
        foreach (var partner in world.WalkOrder.OfType<XPerson>())
        {
            if (partner == actor || !world.Neighbors.TryGetValue(partner[PersonData.NeighborId], out var other) ||
                Weddings.Status(first, other) != WeddingStatus.Engaged) continue;
            var host = InteractionMenus.Read(world, actor, partner)
                .FirstOrDefault(c => c.ActionTree == Weddings.Proposal && c.Parameters[0] == Weddings.Host);
            if (host == null) return;
            host.ActionText = WeddingWords.For(world.Language).Host;
            site.Assign(host, actor, partner);
            choices.Insert(0, host);
            return;
        }
    }

    internal void Assign(ActionQueueSlot action, XPerson actor, XPerson partner)
    {
        var swap = Distance(actor.Position, First.Position) + Distance(partner.Position, Second.Position) >
            Distance(actor.Position, Second.Position) + Distance(partner.Position, First.Position);
        action.Parameters[1] = swap ? Second.Id : First.Id;
        action.Parameters[2] = swap ? First.Id : Second.Id;
    }

    internal ObjectPosition Center => new((First.Position.X + Second.Position.X) / 2,
        (First.Position.Y + Second.Position.Y) / 2, First.Position.Height);

    internal ObjectPosition Mark(bool leading)
    {
        var post = leading ? First.Position : Second.Position;
        var center = Center;
        return new(center.X + (post.X - center.X) / 3, center.Y + (post.Y - center.Y) / 3, center.Height);
    }

    internal bool HasRoom(SimulationWorld world, XPerson actor, XPerson partner)
    {
        var first = Mark(true);
        var second = Mark(false);
        return world.RoomAtTile(first.X >> 4, first.Y >> 4, first.Height) ==
            world.RoomAtTile(second.X >> 4, second.Y >> 4, second.Height) &&
            Clear(actor, first) && Clear(partner, second);

        bool Clear(XPerson person, ObjectPosition spot) => !world.IsPoolTile(spot) &&
            (person.Position == spot || world.CanPlaceObject(person, spot));
    }

    private IEnumerable<XObject> Chairs(SimulationWorld world)
    {
        var center = Center;
        var alongY = First.Position.X == Second.Position.X;
        var room = world.RoomAtTile(center.X >> 4, center.Y >> 4, center.Height);
        foreach (var chair in world.WalkOrder)
        {
            var p = chair.Position;
            if (chair is XPerson || p.Height != center.Height || chair[ObjectData.Hidden] != 0 ||
                chair[ObjectData.ParentId] != 0 || chair.TypeRecord is not { } type ||
                world.ActivitySeats.Contains(unchecked((uint)type.Key))) continue;
            var depth = alongY ? p.X - center.X : p.Y - center.Y;
            var across = alongY ? p.Y - center.Y : p.X - center.X;
            if (Math.Abs(depth) is < 24 or > 112 || Math.Abs(across) > 56 ||
                chair[ObjectData.Direction] != (alongY ? depth > 0 ? 6 : 2 : depth > 0 ? 0 : 4) ||
                !SimulationWorld.HasFunction(chair, 0x1a) || !SimulationWorld.HasFunction(chair, 0x1b) ||
                world.RoomAtTile(p.X >> 4, p.Y >> 4, p.Height) != room) continue;
            yield return chair;
        }
    }

    internal bool InSeat(SimulationWorld world, XPerson guest) => guest[PersonData.Sitting] == 1 &&
        world.ResolveParentContainer(guest) is { } seat && Chairs(world).Contains(seat);

    private static bool Vacant(XObject chair) => chair[ObjectData.UseCount] == 0 &&
        (chair.FootprintSlots.Count == 0 || chair.FootprintSlots[0].OccupantObjectId == 0);

    internal bool WaitForSpace(SimulationWorld world, XPerson guest, ActionQueueSlot action)
    {
        if (action.Parameters[1] >= 3 || !Chairs(world).Any(Vacant)) return false;
        return world.WalkOrder.OfType<XPerson>().Any(p => p != guest &&
            p.CurrentActionRecord is { ActionTree: Weddings.Guest, Parameters: [_, > 0, ..] } a &&
            a.Owner == action.Owner && p.NativeRoute != null &&
            unchecked((ushort)(world.Clock.Ticks - a.Parameters[2])) < 32);
    }

    internal PrimitiveResult Seat(SimulationWorld world, XPerson guest, ActionQueueSlot action, TreeStack? stack)
    {
        if (stack == null || action.Parameters[1]++ >= 3) return PrimitiveResult.False;
        var center = Center;
        var chairs = Chairs(world).Where(Vacant)
            .OrderBy(c => c.Id == action.Parameters[3])
            .ThenBy(c => Distance(c.Position, center) + Distance(c.Position, guest.Position));
        foreach (var chair in chairs)
            if (chair.TypeRecord?.BehaviorScope is { } table &&
                PersonInteractionStack.Push(guest, chair, stack, table, SimulationWorld.FunctionTreeId(chair, 0x1a),
                    chair.StackObjectKey, codeOwner: world.ResolveCodeOwner(chair, table)))
            {
                action.Parameters[2] = unchecked((short)world.Clock.Ticks);
                action.Parameters[3] = chair.Id;
                return PrimitiveResult.Again;
            }
        return PrimitiveResult.False;
    }

    internal PrimitiveResult Stand(SimulationWorld world, XPerson guest, StackFrame frame, TreeStack? stack)
    {
        var alongY = First.Position.X == Second.Position.X;
        var center = Center;
        var chairs = Chairs(world).ToArray();
        var direction = chairs.FirstOrDefault()?.Position ?? guest.Position;
        var reserved = world.WalkOrder.OfType<XPerson>().Where(p => p != guest && p.NativeRoute != null)
            .Select(p => p.NativeRoute!.Destination).ToHashSet();
        int side = (alongY ? direction.X < center.X : direction.Y < center.Y) ? -1 : 1;
        var places = from row in Enumerable.Range(2, 5)
                     from col in Enumerable.Range(-4, 8)
                     let depth = row * 16 * side
                     let across = col * 16 + 8
                     let spot = new ObjectPosition(center.X + (alongY ? depth : across),
                         center.Y + (alongY ? across : depth), center.Height)
                     where Math.Abs(across) > 16 && !reserved.Contains(spot) &&
                         chairs.All(c => Distance(spot, c.Position) > 16 * 16) &&
                         spot.X >= 16 && spot.Y >= 16 &&
                         spot.X < world.ActiveLotDimension * 16 && spot.Y < world.ActiveLotDimension * 16 &&
                         world.RoomAtTile(spot.X >> 4, spot.Y >> 4, spot.Height) ==
                             world.RoomAtTile(center.X >> 4, center.Y >> 4, center.Height) && !world.IsPoolTile(spot)
                     orderby Distance(spot, guest.Position) + Distance(spot, center)
                     select spot;
        foreach (var spot in places)
            if (world.CanPlaceObject(guest, spot, stack) && RouteExecutor.WalkCost(world, guest, spot) < float.MaxValue)
                return RouteExecutor.StartDirectPosition(world, guest, frame, spot, stack);
        return PrimitiveResult.False;
    }
}
