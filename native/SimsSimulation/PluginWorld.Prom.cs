using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class PluginWorld
{
    internal const uint PromCrown = 0xec5a500d;

    public void BringHomePromCrown(short simId)
    {
        if (Prom != null || World.ObjectById(simId) is not XPerson winner || !Household().Contains(winner) ||
            registry()?.Find(PromCrown) == null) return;
        var home = World;
        var tiles = home.LotTileFlags;
        var size = home.ActiveLotDimension;
        bool Yard(int x, int y) => tiles == null || tiles.InsideLot(x, y) && tiles.Buildable(x, y, 1);
        var arrival = (from x in Enumerable.Range(2, size - 4)
                       from y in Enumerable.Range(2, size - 4)
                       where Yard(x, y) && Yard(x - 1, y) && Yard(x + 1, y) && Yard(x, y - 1) && Yard(x, y + 1)
                       let dx = x - (winner.Position.X >> 4)
                       let dy = y - (winner.Position.Y >> 4)
                       orderby dx * dx + dy * dy
                       select (x, y)).FirstOrDefault(t => home.CanPlaceObject(winner, new(t.x * 16 + 8, t.y * 16 + 8, 1)));
        if (arrival == default) arrival = (winner.Position.X >> 4, winner.Position.Y >> 4);
        if (TryPlaceOwnedObject("local.generations", PromCrown, arrival.x, arrival.y, 1,
                winner[ObjectData.Direction], winner.Id) is not { } id || home.ObjectById(id) is not { } crown) return;
        var putAway = home.EffectiveInteractions(crown)?.Interactions.FirstOrDefault(entry => entry.ActionTree == 4105);
        var position = crown.Position;
        if (putAway == null || !home.PlaceCreatedObjectInHand(winner, crown)) return;
        crown[ObjectData.Direction] = (short)(winner[ObjectData.Direction] & 6);
        QueueWalk(winner, arrival.x, arrival.y, 1, "Bring Home Prom Crown", false, walk: true);
        if (!home.EnqueueInteractionAction(winner, crown, putAway, (byte)putAway.TtaIndex, 50, null, false, 0))
            home.PlaceCreatedObject(crown, position);
    }

    private static bool OnPromFloor(XObject? tile) => tile?.TypeRecord?.Key is
        0x0420ecb1 or unchecked((int)0x928bfbd3) or unchecked((int)0xea1085e7) or unchecked((int)0xe44acfd2);

    private static short FloorGroup(XObject tile) => tile.MultiTileMasterId != 0 ? tile.MultiTileMasterId : tile.Id;

    private bool PromAction(XPerson student, XObject target, params int[] actions)
    {
        if (student.ActionQueueEnd - student.ActionQueueCurrent >= 8 || student.PendingActionRequests.Count != 0) return false;
        var choice = InteractionMenus.Read(World, student, target).FirstOrDefault(c => actions.Contains(c.RawDword10));
        if (choice?.Owner is not { } owner || !interactionAllowed(student.Id, Describe(owner), DescribeInteraction(student, owner, choice)))
            return false;
        return World.EnqueueInteractionAction(student, choice);
    }

    private const int PromGuestDancers = 6;
    private readonly Dictionary<short, (short Student, int Until)> dancePartners = [];

    private bool JoiningDance(XPerson guest)
    {
        if (!dancePartners.TryGetValue(guest.Id, out var request)) return false;
        if (HomeMinute < request.Until && World.ObjectById(request.Student) is XPerson student &&
            (OnPromFloor(student.CurrentActionRecord?.Owner) || student.ActionQueueCurrent < student.ActionQueueEnd))
            return true;
        dancePartners.Remove(guest.Id);
        return false;
    }

    private XObject? DanceSpot(XPerson sim, ObjectPosition near, bool guest = false)
    {
        var occupied = World.WalkOrder.OfType<XPerson>()
            .SelectMany(p => Enumerable.Range(p.ActionQueueCurrent, p.ActionQueueEnd - p.ActionQueueCurrent)
                .Select(i => p.ActionQueue[i & 7].Owner).Append(p.CurrentActionRecord?.Owner))
            .Where(OnPromFloor).Select(o => FloorGroup(o!)).ToHashSet();
        if (guest && occupied.Count >= PromGuestDancers) return null;
        var spots = World.WalkOrder.Where(o => o.TypeRecord?.Key == 0x0420ecb1 && o.Position.X >= 0);
        if (guest)
            spots = spots.GroupBy(o => o.Position.Y)
                .SelectMany(row => row.OrderBy(o => o.Position.X).Where((_, index) => index != 1))
                .Take(PromGuestDancers);
        foreach (var tile in spots.Where(o => !occupied.Contains(FloorGroup(o)))
            .OrderBy(o => Math.Abs(near.X - o.Position.X) + Math.Abs(near.Y - o.Position.Y))
            .ThenBy(o => Math.Abs(sim.Position.X - o.Position.X) + Math.Abs(sim.Position.Y - o.Position.Y)))
            if (PromAction(sim, tile, 0, 2)) return tile;
        return null;
    }

    private static bool OpenForDance(XPerson person) =>
        person.Youth == YouthStage.Teen && person.Position.X >= 0 && person.Position.Y >= 0 &&
        (OnPromFloor(person.CurrentActionRecord?.Owner) ||
         person.PendingActionRequests.Count == 0 && person.ActionQueueEnd == person.ActionQueueCurrent &&
         person.CurrentActionRecord?.Owner == null && person[PersonData.NonInterruptible] == 0);

    public bool CanDanceAtProm(short simId, short partnerId) =>
        Prom != null && AwayLot && simId != partnerId && !World.HasVisibleBlockingDialog &&
        SchoolParticipant(simId) is { } student && Household().Contains(student) && OpenForDance(student) &&
        SchoolParticipant(partnerId) is { } partner && OpenForDance(partner) &&
        !(OnPromFloor(student.CurrentActionRecord?.Owner) && OnPromFloor(partner.CurrentActionRecord?.Owner));

    public bool DanceAtProm(short simId, short partnerId)
    {
        if (!CanDanceAtProm(simId, partnerId)) return false;
        var student = SchoolParticipant(simId)!;
        var partner = SchoolParticipant(partnerId)!;
        if (!StartDance(student, partner)) return false;
        if (!Household().Contains(partner)) dancePartners[partner.Id] = (student.Id, HomeMinute + 20);
        return true;
    }

    private bool StartDance(XPerson student, XPerson partner)
    {
        if (OnPromFloor(partner.CurrentActionRecord?.Owner))
            return DanceSpot(student, partner.CurrentActionRecord!.Owner!.Position) != null;
        if (OnPromFloor(student.CurrentActionRecord?.Owner))
            return DanceSpot(partner, student.CurrentActionRecord!.Owner!.Position) != null;
        var tile = DanceSpot(student, student.Position);
        if (tile == null) return false;
        if (DanceSpot(partner, tile.Position) != null) return true;
        World.CancelInteractionAction(student, student.ActionQueue[(student.ActionQueueEnd - 1) & 7].Sequence);
        return false;
    }

    private static bool AtMicrophone(ObjectPosition p) => p.Y >> 4 == 13 && p.X >> 4 is >= 18 and <= 20;

    private static bool FacingAudience(XPerson sim) =>
        AtMicrophone(sim.Position) && sim.NativeRoute == null && sim[ObjectData.Direction] == 4;

    public PluginMicrophoneState PromMicrophoneState(short simId, short microphoneId)
    {
        if (Prom == null || !AwayLot || SchoolParticipant(simId) is not { Youth: YouthStage.Teen } sim ||
            !Household().Contains(sim) || World.ObjectById(microphoneId) is not { } mic ||
            !SimulationServer.AtPromMicrophone(sim, mic)) return PluginMicrophoneState.OutOfRange;
        return !World.HasVisibleBlockingDialog && SimulationWorld.CanStartStageGesture(sim)
            ? PluginMicrophoneState.Ready : PluginMicrophoneState.Busy;
    }

    public Func<bool?>? StartPromPractice(short simId, short objectId, PluginPromPractice practice, string title)
    {
        if (AwayLot || World.HasVisibleBlockingDialog || World.ObjectById(objectId) is not { } item || item is XPerson ||
            SchoolParticipant(simId) is not { } sim || !Household().Contains(sim) ||
            registry() is not { GameRoot: { } path } assets) return null;
        var haircut = practice == PluginPromPractice.Hairstyle;
        if (haircut ? sim.Youth == YouthStage.Toddler || PersonAgeCategory.IsPet(sim) ||
            sim.Trip != null || sim[ObjectData.Hidden] != 0 || sim[PersonData.IsPersonAtWorkSchool] != 0 ||
            World.OffLotTransit.ShouldHoldObjectTick(sim) : !ReadyForTrip(sim, title)) return null;
        var stage = sim.Youth;
        var child = PersonAgeCategory.IsChild(sim);
        string[] names = practice switch
        {
            PluginPromPractice.Hairstyle when !child => ["a2o-mirror-admire-self-start", "a2o-mirror-admire-self-loop1", "a2o-mirror-admire-self-approve"],
            PluginPromPractice.Appearance or PluginPromPractice.Hairstyle => ["c2o-mirror-admire-self-start", "c2o-mirror-admire-self-loop1", "c2o-mirror-admire-self-approve"],
            PluginPromPractice.Speech => ["c2c-talk-subtle", "c2c-talk-normal", "c2o-celebrate-short"],
            PluginPromPractice.Steps => ["c2o-dance-inplace-twiststart", "c2o-dance-inplace-twistloop", "c2o-dance-inplace-twiststop"],
            _ => []
        };
        var catalog = AvatarAnimations.GetCatalog(path, assets);
        if (!names.All(catalog.ContainsKey)) return null;
        var origin = item.Position;
        var direction = item[ObjectData.Direction];
        var (dx, dy) = (direction & 6) switch { 0 => (0, -1), 2 => (1, 0), 4 => (0, 1), _ => (-1, 0) };
        var group = item.MultiTileMasterId == 0 ? item.Id : item.MultiTileMasterId;
        var spots = World.WalkOrder.Where(o => o.Id == group || o.MultiTileMasterId == group)
            .Select(o => new ObjectPosition((o.Position.X >> 4) + dx, (o.Position.Y >> 4) + dy, origin.Height))
            .OrderBy(t => Math.Abs(t.X - (sim.Position.X >> 4)) + Math.Abs(t.Y - (sim.Position.Y >> 4)));
        foreach (var spot in spots)
        {
            var end = new ObjectPosition(spot.X * 16 + 8, spot.Y * 16 + 8, spot.Height);
            if (spot.X < 1 || spot.Y < 1 || !World.CanPlaceObject(sim, end) ||
                QueueWalk(sim, spot.X, spot.Y, spot.Height, title, false, walk: true) is not int sequence) continue;
            var facing = (short)((direction + 4) & 7);
            var arrival = haircut || practice == PluginPromPractice.Appearance
                ? new ArrivalGesture(end, facing, names.Select(name => catalog[name] with { Events = [] }).ToArray())
                : null;
            var index = 0;
            var wait = 0;
            AvatarAnimationPlayback? playing = null;
            return () =>
            {
                if (AwayLot || World.ObjectById(simId) != sim || World.ObjectById(objectId) != item ||
                    item.Position != origin || item[ObjectData.Direction] != direction || sim.Youth != stage || PersonAgeCategory.IsChild(sim) != child)
                {
                    arrival?.Cancel();
                    return false;
                }
                if (arrival?.Finished is bool complete) return complete;
                if (World.HasVisibleBlockingDialog) return null;
                if (sim.CurrentActionRecord is { Owner: { TypeRecord.Key: 0x7c4 } marker } action && action.Sequence == sequence)
                {
                    if (sim.NativeRoute is { DirectPositionRequest: false } route && route.AnchorObjectId == marker.Id)
                    {
                        route.Slot.Facing = facing;
                        sim.NativeRoute = route with { ArrivalFacing = facing, Gesture = arrival };
                    }
                    return null;
                }
                if (Enumerable.Range(sim.ActionQueueCurrent, sim.ActionQueueEnd - sim.ActionQueueCurrent)
                    .Any(i => sim.ActionQueue[i & 7].Sequence == sequence)) return null;
                if (sim.Position != end || sim[ObjectData.Direction] != facing || sim.NativeRoute != null) return false;
                if (playing != null)
                {
                    if (!playing.EndReached && playing.Frame < playing.Clip.FrameCount - 1)
                        return sim.AnimationPlayback == playing ? null : false;
                    if (sim.ActionQueueCurrent != sim.ActionQueueEnd) return false;
                }
                if (index == names.Length) return true;
                var clip = catalog[names[index]];
                if (practice == PluginPromPractice.Speech && index == 0)
                    clip = clip with { SoundEvents = [new(360, "", "sound", "vox_heysh", false, false)] };
                if (playing != null && sim.AnimationPlayback == playing)
                    sim.AnimationPlayback = new(clip with { Events = [] }, false, false, sim.AnimatorMilliseconds) { Interruptible = true };
                else if (!World.TryStageGesture(sim, clip))
                    return ++wait > 90 ? false : null;
                playing = sim.AnimationPlayback;
                index++;
                return null;
            };
        }
        return null;
    }

    public bool TestPromMicrophone(short simId, short microphoneId)
    {
        if (PromMicrophoneState(simId, microphoneId) != PluginMicrophoneState.Ready ||
            registry() is not { GameRoot: { } path } assets ||
            !AvatarAnimations.GetCatalog(path, assets).TryGetValue("c2c-talk-subtle", out var greeting)) return false;
        return World.TryStageGesture(SchoolParticipant(simId)!, greeting with
        {
            SoundEvents =
            [
                new(360, "", "sound", "vox_heysh", false, false),
                new(2470, "", "sound", "vox_greet_shaker", false, false)
            ]
        });
    }

    private static bool TakingBreak(XObject? target) =>
        target?.TypeRecord?.Key is 0x068ead71 or unchecked((int)0xf444866c) or unchecked((int)0xec5a5008);

    internal void FacePromAudience()
    {
        XPerson? ready = null;
        foreach (var actor in World.WalkOrder.OfType<XPerson>())
        {
            if (Prom is { Celebrated: false } prom && CalledOnStage(actor, prom) && !World.HasVisibleBlockingDialog)
            {
                if (FacingAudience(actor))
                {
                    if (registry() is { GameRoot: { } root } catalog &&
                        AvatarAnimations.GetCatalog(root, catalog).TryGetValue("c2o-celebrate-short", out var cheer) &&
                        World.TryStageGesture(actor, cheer))
                        Prom = prom with { Celebrated = true };
                }
                else if (actor.PrimaryAnimationWaiting && actor.AnimationPlayback?.Clip.Name == "c2o-dance-inplace-stopstand" &&
                    actor.LastAnimationPlayback?.Clip.Name is { } move &&
                    move.StartsWith("c2o-dance-inplace-", StringComparison.Ordinal) && move.EndsWith("loop", StringComparison.Ordinal) &&
                    registry() is { GameRoot: { } path } assets &&
                    AvatarAnimations.GetCatalog(path, assets).TryGetValue(move[..^4] + "stop", out var ending))
                    actor.AnimationPlayback = new(ending, false, false, actor.AnimatorMilliseconds);
                else if (actor.ActionQueueCurrent == actor.ActionQueueEnd && actor.PendingActionRequests.Count == 0 &&
                    actor.NativeRoute == null && actor.CurrentActionRecord?.Owner == null)
                    ready = actor;
            }
            if (actor.NativeRoute is not { DirectPositionRequest: false } route ||
                !AtMicrophone(route.Destination) || actor.CurrentActionRecord is not { Owner: { TypeRecord.Key: 0x7c4 } marker } action ||
                marker.Id != route.AnchorObjectId) continue;
            action.WalkOnly = true;
            if (route.Slot.Facing != -3) continue;
            route.Slot.Facing = 4;
            actor.NativeRoute = route with { ArrivalFacing = 4 };
        }
        if (ready != null) GoOnStage(ready.Id, ceremony: true);
    }

    private bool CalledOnStage(XPerson actor, PluginPromNight prom) =>
        prom.Royalty != 0 && actor.TypeRecord?.Key == unchecked((int)prom.Royalty) && (!prom.Celebrated || HomeMinute < prom.Ends - 10);

    internal bool HoldForProm(XPerson person, XObject target)
    {
        if (Prom is not { } prom || person.Youth != YouthStage.Teen) return false;
        if (target.TypeRecord?.Key == unchecked((int)0x81e6bef9)) return true;
        if (person[Motive.Bladder] <= -65 || person[Motive.Hunger] <= -65) return false;
        if (CalledOnStage(person, prom) || JoiningDance(person) && !OnPromFloor(target)) return true;
        if (target.TypeRecord?.Key is 0x2d79c167 or 0x2c57d9f1)
            return prom.Ends - HomeMinute is > 30 and <= 60;
        if (TakingBreak(target))
            return HomeMinute >= prom.Ends - 60;
        if (target.TypeRecord?.Key == unchecked((int)0x8e930d83))
            return HomeMinute >= prom.Ends - 75 || person[Motive.Hunger] > 45;
        return false;
    }

    public bool GoOnStage(short simId, bool ceremony = false)
    {
        if (Prom is not { } prom || !AwayLot || SchoolParticipant(simId) is not { Youth: YouthStage.Teen } sim)
            return false;
        if (ceremony && sim.TypeRecord is { } student && prom.Royalty != unchecked((uint)student.Key))
            Prom = prom with { Royalty = unchecked((uint)student.Key) };
        if (World.HasVisibleBlockingDialog ||
            World.WalkOrder.FirstOrDefault(o => o.TypeRecord?.Key == unchecked((int)SimulationServer.PromMicrophone)) is not { } mic)
            return false;
        if (ceremony && sim.CurrentActionRecord is { } action && (OnPromFloor(action.Owner) ||
                action.Owner?.TypeRecord?.Key is unchecked((int)0xf82ec245) or unchecked((int)0x8bb4d5bb) or 0x1a40d92e || TakingBreak(action.Owner)))
            World.CancelInteractionAction(sim, action.Sequence);
        if (SimulationServer.AtPromMicrophone(sim, mic) || sim.NativeRoute is { } route && AtMicrophone(route.Destination)) return true;
        int x = mic.Position.X >> 4, y = (mic.Position.Y >> 4) - 1;
        if (World.LotFoundation?.IsWholeFoundation(x, y) != true) return false;
        foreach (var spot in new[] { x, x + 1, x - 1 })
        {
            if (spot != x && FacingAudience(sim)) return true;
            if (World.WalkOrder.Any(p => (p is XPerson || p.TypeRecord?.Key == 0x7c4) &&
                    p.Position.X >> 4 == spot && p.Position.Y >> 4 == y) ||
                !World.CanPlaceObject(sim, new(spot * 16 + 8, y * 16 + 8, 1))) continue;
            if (QueueWalk(sim, spot, y, 1, "Go on Stage", false, walk: true) != null)
                return true;
        }
        return false;
    }

    internal void PromGuests(PluginPromNight dance, bool entering = false)
    {
        if (World.HasVisibleBlockingDialog) return;
        var guests = World.WalkOrder.OfType<XPerson>().Where(p => p.Youth == YouthStage.Teen &&
                p[PersonData.PersonType] == 1 && p[PersonData.GreetStatus] == 1 && p.Position.X >= 0 &&
                p.TypeRecord?.Key != unchecked((int)dance.Date) && p.TypeRecord?.Key != unchecked((int)dance.Student)).ToArray();
        bool Free(XPerson p) => p.CurrentActionRecord?.Owner == null && p.ActionQueueCurrent == p.ActionQueueEnd &&
            p[PersonData.NonInterruptible] == 0 && p.NativeRoute == null && p.PendingActionRequests.Count == 0 &&
            !CalledOnStage(p, dance) && !JoiningDance(p);
        var busy = guests.Select(p => p.CurrentActionRecord?.Owner?.Id ?? 0).ToHashSet();
        for (int i = 0; i < guests.Length; i++)
        {
            var guest = guests[i];
            if (JoiningDance(guest))
            {
                if (OpenForDance(guest) && guest.CurrentActionRecord?.Owner == null &&
                    World.ObjectById(dancePartners[guest.Id].Student) is XPerson student &&
                    student.CurrentActionRecord?.Owner is { } tile && OnPromFloor(tile))
                    DanceSpot(guest, tile.Position);
                continue;
            }
            if (!Free(guest) || busy.Contains(guest.Id)) continue;
            var turn = entering ? i : (World.Clock.Ticks / 900 + i) % guests.Length;
            if (turn < PromGuestDancers && DanceSpot(guest, guest.Position, guest: true) != null) continue;
            var breakTurn = turn - PromGuestDancers;
            if (breakTurn is 0 or 1 && (entering || HomeMinute < dance.Ends - 175)) continue;
            if (breakTurn == 0 && World.WalkOrder.FirstOrDefault(o => o.TypeRecord?.Key == 0x068ead71) is { } punch && !HoldForProm(guest, punch))
                PromAction(guest, punch, 5, 0);
            else if (breakTurn == 1 && World.WalkOrder.FirstOrDefault(o => o.TypeRecord?.Key == unchecked((int)0xf444866c)) is { } hoop &&
                !HoldForProm(guest, hoop))
                PromAction(guest, hoop, 0, 1);
            else if (breakTurn == 2 &&
                World.WalkOrder.FirstOrDefault(o => o.TypeRecord?.Key == unchecked((int)0x8e930d83)) is { } buffet && !HoldForProm(guest, buffet))
                PromAction(guest, buffet, 1);
            else if (breakTurn >= 2 && HomeMinute < dance.Ends - 60)
            {
                int Distance(XObject obj) => Math.Abs(obj.Position.X - guest.Position.X) + Math.Abs(obj.Position.Y - guest.Position.Y);
                var peer = guests.Where(p => p != guest && !busy.Contains(p.Id) && Free(p) && Distance(p) <= 48)
                    .OrderBy(Distance).FirstOrDefault();
                if (peer != null && StartActivity(peer, "Talk")) continue;
                var chair = World.WalkOrder.Where(o => o.TypeRecord?.Key == unchecked((int)0xec5a5008) &&
                        !busy.Contains(o.Id) && Distance(o) <= 64 && o[ObjectData.LockoutCount] == 0)
                    .OrderBy(Distance).FirstOrDefault();
                if (chair != null) StartActivity(chair, "Sit");
            }

            bool StartActivity(XObject target, string verb)
            {
                foreach (var choice in InteractionMenus.Read(World, guest, target))
                {
                    var action = DescribeInteraction(guest, target, choice);
                    if (action.EnglishName != verb && action.EnglishName?.StartsWith(verb + ".../", StringComparison.Ordinal) != true) continue;
                    if (!interactionAllowed(guest.Id, Describe(target), action) || !World.EnqueueInteractionAction(guest, choice)) continue;
                    busy.Add(target.Id);
                    return true;
                }
                return false;
            }
        }
    }
}
