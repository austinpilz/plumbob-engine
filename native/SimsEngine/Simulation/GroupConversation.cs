using SimsEngine.Character;

namespace SimsEngine.Simulation;

public sealed class GroupConversation
{
    private const int SocialInteractions = 0x3317A9CF;
    private const int SocialTalk = 0x56148A6F;
    private const int Capacity = 4;
    private const int TurnTicks = 120;

    private sealed class Member(XPerson sim, int sequence)
    {
        public XPerson Sim { get; } = sim;
        public int Sequence { get; } = sequence;
        public bool Guest => Sequence == 0;
        public ObjectPosition? Spot;
        public int Waiting;
        public bool Ready;
        public int Turns;
        public bool Heard;
        public bool Facing;
        public int Reaction;
        public int ReactAt;
    }

    private readonly List<Member> members;
    private readonly XObject controller;
    private readonly int sequence;
    private int age, turn, elapsed;
    private bool holding;
    private Member? speaker;
    private PersonData interest;

    private GroupConversation(XObject controller, int sequence, List<Member> members)
    {
        this.controller = controller;
        this.sequence = sequence;
        this.members = members;
    }

    public sealed record SavedMember(short Id, int Sequence, bool Ready, int Turns, bool Heard, int Reaction = 0, int ReactAt = 0);
    public sealed record Snapshot(short Controller, int Sequence, SavedMember[] Members, short Speaker,
        int Age, int Turn, int Elapsed, bool Holding, PersonData Interest);

    public Snapshot? Capture(XPerson person) => members[0].Sim == person
        ? new(controller.Id, sequence, members.Select(m => new SavedMember(m.Sim.Id, m.Sequence, m.Ready, m.Turns, m.Heard, m.Reaction, m.ReactAt)).ToArray(),
            Speaker?.Id ?? 0, age, turn, elapsed, holding, interest) : null;

    public static void Restore(SimulationWorld world, Snapshot state)
    {
        if (world.ObjectById(state.Controller) is not { TypeRecord.Key: SocialInteractions or SocialTalk } owner ||
            state.Members is not { Length: >= 2 and <= Capacity } || state.Turn is < 0 or > 6 ||
            state.Turn > 0 && state.Interest is < PersonData.ITravelToys or > PersonData.IOutdoors) return;
        var restored = new List<Member>();
        foreach (var m in state.Members)
        {
            if (world.ObjectById(m.Id) is not XPerson { Conversation: null } sim ||
                restored.Any(other => other.Sim == sim) ||
                m.Sequence != 0 && (sim.CurrentActionRecord?.Sequence != m.Sequence || sim.CurrentActionRecord.Owner != owner)) return;
            restored.Add(new(sim, m.Sequence)
            {
                Ready = m.Ready, Spot = m.Ready ? sim.Position : null, Turns = m.Turns, Heard = m.Heard,
                Reaction = m.Reaction, ReactAt = m.ReactAt
            });
        }
        var chat = new GroupConversation(owner, state.Sequence, restored)
        {
            age = state.Age, turn = state.Turn, elapsed = state.Elapsed, holding = state.Holding, interest = state.Interest,
            speaker = restored.FirstOrDefault(m => m.Sim.Id == state.Speaker)
        };
        foreach (var member in restored) member.Sim.Conversation = chat;
        world.Conversations.Add(chat);
    }

    public bool Approaching(XPerson person) => members.Any(m => m.Sim == person && m.Guest && !m.Ready);

    public XPerson? Speaker => speaker?.Sim;
    public string Token(XPerson person) => $"conversation-{sequence}-{person.Id}";
    public XPerson Partner(XPerson person) => members.First(m => m.Sim != person).Sim;
    internal bool Suspends(XPerson person) => holding || members.Any(m => m.Sim == person && m.Guest);

    private static bool Eligible(XPerson sim) =>
        !PersonAgeCategory.IsPet(sim) && sim.Youth != YouthStage.Toddler && sim.PendingYouth == null &&
        sim.NaturalDeathCaption == null && sim.SceneMember == null && sim.ToddlerCarry == null && sim.Story == null &&
        sim.Play == null && !sim.NativeOutfitTransitionActive && sim.CarryAnimationPlayback == null &&
        sim[PersonData.IsGhost] == 0 && sim[PersonData.Sitting] == 0 && sim[PersonData.IsSwimming] == 0 &&
        sim[PersonData.IsPersonAtWorkSchool] == 0 && sim[ObjectData.Hidden] == 0 &&
        sim[Motive.SleepState] >= 0 && !sim.ActiveActionCancelRequested;

    private static XPerson? Other(XPerson sim)
    {
        if (sim.CurrentActionRecord is not { Owner.TypeRecord.Key: SocialInteractions or SocialTalk,
            Secondary: XPerson other, ActionTree: 4235 or 4236 } action ||
            other.CurrentActionRecord is not { } reply || reply.Owner != action.Owner || reply.Secondary != sim ||
            reply.ActionTree != (action.ActionTree == 4235 ? 4236 : 4235) || other.Conversation != null ||
            !Eligible(other) || other.Position.Height != sim.Position.Height) return null;
        return other;
    }

    public static int? Offer(XPerson host, XPerson guest)
    {
        if (host == guest || !Eligible(host) || !Eligible(guest) || guest.Conversation != null ||
            guest.CurrentActionRecord?.Owner != null || guest.ActionQueueCurrent != guest.ActionQueueEnd ||
            guest.NativeRoute != null || guest[PersonData.NonInterruptible] != 0 ||
            host.Position.Height != guest.Position.Height) return null;
        if (host.Conversation is { } chat)
            return chat.members.Count < Capacity && chat.turn < 5 ? chat.sequence : null;
        if (Other(host) is not { } other || !Talking(host) || !Talking(other) ||
            host.CurrentActionRecord?.ActionText != null || other.CurrentActionRecord?.ActionText != null) return null;
        return (host.CurrentActionRecord!.ActionTree == 4235 ? host : other).CurrentActionRecord!.Sequence;
    }

    public static bool Join(SimulationWorld world, XPerson host, XPerson guest, int offer)
    {
        if (Offer(host, guest) != offer) return false;
        var chat = host.Conversation;
        if (chat == null)
        {
            var other = Other(host)!;
            var (first, second) = host.CurrentActionRecord!.ActionTree == 4235 ? (host, other) : (other, host);
            chat = new(first.CurrentActionRecord!.Owner!, offer, [new(first, offer), new(second, second.CurrentActionRecord!.Sequence)]);
            host.Conversation = other.Conversation = chat;
            world.Conversations.Add(chat);
        }
        chat.members.Add(new(guest, 0));
        guest.Conversation = chat;
        return true;
    }

    private static int DistanceSquared(ObjectPosition a, ObjectPosition b) =>
        (a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y);

    private bool Approach(SimulationWorld world, Member joining)
    {
        var sim = joining.Sim;
        if (members[0].Spot is not { } a || members[1].Spot is not { } b) return false;
        var room = world.RoomAtTile(a.X >> 4, a.Y >> 4, a.Height);
        var angle = MathF.Atan2(b.Y - a.Y, b.X - a.X);
        var candidates = new List<ObjectPosition>();
        foreach (var radius in new[] { 16, 20, 24 })
        foreach (var side in new[] { -1, 1 })
        foreach (var offset in new[] { 0, -1, 1, -2, 2 })
        {
            var direction = angle + side * MathF.PI / 2 + offset * MathF.PI / 8;
            var spot = new ObjectPosition((a.X + b.X) / 2 + (int)MathF.Round(radius * MathF.Cos(direction)),
                (a.Y + b.Y) / 2 + (int)MathF.Round(radius * MathF.Sin(direction)), a.Height);
            int x = spot.X >> 4, y = spot.Y >> 4;
            if (x < 1 || y < 1 || x >= world.ActiveLotDimension - 1 || y >= world.ActiveLotDimension - 1 ||
                world.RoomAtTile(x, y, a.Height) != room || world.IsPoolTile(spot) ||
                members.Any(m => m.Spot is { } p && DistanceSquared(p, spot) < 16 * 16)) continue;
            candidates.Add(spot);
        }
        foreach (var spot in candidates.OrderBy(p => DistanceSquared(p, sim.Position) +
            4 * Math.Abs(DistanceSquared(a, p) - DistanceSquared(b, p)) +
            2 * (DistanceSquared(a, p) + DistanceSquared(b, p))))
        {
            if (sim.Position != spot && (!world.CanPlaceObject(sim, spot) ||
                RouteExecutor.WalkCost(world, sim, spot) == float.MaxValue || !world.StartDirectPositionRoute(sim, spot))) continue;
            if (sim.NativeRoute is { } route)
                sim.NativeRoute = route with { ArrivalFacing = AvatarDirection.ToObjectDirection(
                    AvatarDirection.Toward(a.X + b.X - 2 * spot.X, a.Y + b.Y - 2 * spot.Y)) };
            joining.Spot = spot;
            return true;
        }
        return false;
    }

    private static bool Talking(XPerson sim) => sim.NativeRoute == null && sim.AnimationPlayback?.Clip.Name is { } name &&
        (name.Contains("-talk-", StringComparison.Ordinal) || name.Contains("-listen-", StringComparison.Ordinal));

    private static bool BetweenLines(XPerson sim) => sim.AnimationPlayback?.Clip.Name is { } name &&
        (name.EndsWith("-talk-idle-loop", StringComparison.Ordinal) || name.EndsWith("-talk-idle-stop", StringComparison.Ordinal));

    internal bool Tick(SimulationWorld world)
    {
        if (++age > 1800 || world.ObjectById(controller.Id) != controller) return End(world);
        for (int i = members.Count - 1; i >= 0; i--)
        {
            var m = members[i];
            var sim = m.Sim;
            if (world.ObjectById(sim.Id) != sim || !Eligible(sim) || world.OffLotTransit.ShouldHoldObjectTick(sim) ||
                (m.Guest ? sim.CurrentActionRecord?.Owner != null || sim.ActionQueueEnd != sim.ActionQueueCurrent :
                    sim.CurrentActionRecord?.Sequence != m.Sequence || sim.CurrentActionRecord.Owner != controller) ||
                m.Ready && (sim.Position != m.Spot || sim.NativeRoute != null))
            {
                if (!m.Guest && !holding) return End(world);
                Release(world, m);
            }
        }
        if (members.Count < 2 || turn == 0 && members.Count < 3) return End(world);
        if (!holding)
        {
            var a = members[0];
            var b = members[1];
            if (!Talking(a.Sim) || !Talking(b.Sim)) return true;
            if (DistanceSquared(a.Sim.Position, b.Sim.Position) > 32 * 32) return End(world);
            a.Spot = a.Sim.Position;
            b.Spot = b.Sim.Position;
            a.Ready = b.Ready = true;
            if (BetweenLines(a.Sim) && BetweenLines(b.Sim))
            {
                holding = true;
                ClearSpeech(a.Sim);
                ClearSpeech(b.Sim);
                Play(world, a, b, 41, true);
                Play(world, b, a, 64, true);
            }
        }
        for (int i = members.Count - 1; i >= 0; i--)
        {
            var m = members[i];
            if (m.Ready || !m.Guest) continue;
            if (++m.Waiting > 480 || m.Spot == null && !Approach(world, m))
            {
                Release(world, m);
                continue;
            }
            if (m.Sim.NativeRoute != null) continue;
            if (m.Sim.Position != m.Spot) { Release(world, m); continue; }
            m.Ready = true;
            if (speaker != null) Listen(world, m, speaker);
            else Play(world, m, members[0], 41, true);
        }
        if (members.Count < 2 || turn == 0 && members.Count < 3) return End(world);
        foreach (var m in members)
            if (m.Ready && (holding || m.Guest)) Face(m);
        if (!holding || turn == 0 && !members.Any(m => m.Guest && m.Facing)) return true;
        if (speaker == null && members.Count(m => m.Facing) < 2) return true;
        if (speaker != null && ++elapsed < TurnTicks)
        {
            foreach (var m in members)
                if (m.ReactAt == elapsed) Listen(world, m, speaker);
            return true;
        }
        if (speaker != null) Reward(world, speaker);
        if (turn >= 6 || turn >= 4 && members.All(m => m.Turns > 0)) return End(world);
        var next = members.Where(m => m.Ready && m.Facing && m != speaker).OrderBy(m => m.Turns).ThenByDescending(m => m.Guest).FirstOrDefault();
        if (next == null) return End(world);
        Speak(world, next);
        return true;
    }

    private void Face(Member m)
    {
        var sim = m.Sim;
        int dx = 0, dy = 0;
        foreach (var other in members)
        {
            if (other == m || !other.Ready) continue;
            var weight = other == speaker ? 2 : 1;
            dx += weight * (other.Sim.Position.X - sim.Position.X);
            dy += weight * (other.Sim.Position.Y - sim.Position.Y);
        }
        var facing = AvatarDirection.Approach(sim.AnimatorRootDirection ?? sim[ObjectData.Direction],
            AvatarDirection.Toward(dx, dy), .12f, out var turning);
        m.Facing = !turning;
        sim.AnimatorRootDirection = facing;
        sim[ObjectData.Direction] = AvatarDirection.ToObjectDirection(facing);
    }

    private void Speak(SimulationWorld world, Member next)
    {
        var listener = speaker ?? members.First(m => m.Ready && m != next);
        speaker = next;
        next.Turns++;
        elapsed = 0;
        turn++;
        var sim = next.Sim;
        var topic = Enumerable.Range(0, 8).OrderByDescending(i => sim[PersonData.ITravelToys + (short)i] +
            members.Where(m => m.Ready && m != next).Average(m => m.Sim[PersonData.ITravelToys + (short)i]) -
            (interest == PersonData.ITravelToys + (short)i ? 2000 : 0)).First();
        interest = PersonData.ITravelToys + (short)topic;
        int gesture = topic switch { 0 => 71, 5 => 70, _ => sim[PersonData.OutgoingFriendlyPersonality] < 400 ? 50 : 51 };
        Play(world, next, listener, gesture);
        int delay = 16 + (turn * 5 + sim.Id) % 8;
        foreach (var m in members)
        {
            m.Heard = m.Ready;
            if (!m.Ready) continue;
            var target = m == next ? listener : next;
            var actor = m.Sim;
            if (m == next) m.ReactAt = 0;
            else if (m == listener) m.ReactAt = turn == 1 ? 5 : 2;
            else
            {
                m.ReactAt = delay;
                delay += 13 + actor.Id % 5;
            }
            LookTowardsPrimitive.Execute(new(world, actor, new StackFrame(target.Sim.StackObjectKey, [], [])), [0, 0]);
        }
        var icon = (byte)(topic * 3 + (PersonAgeCategory.IsChild(sim) && topic < 4 ? 24 : 0) + turn % 3);
        SetBalloonHeadlinePrimitive.Execute(new(world, sim, new StackFrame(sim.Id, [], [])), [0, 0, icon, 2, 106, 0, 2, 1]);
        var voice = gesture switch { 50 => "vox_converse_low", 51 => "vox_converse_med", _ => "vox_converse_high" };
        world.AnimationSound?.Invoke(sim.Id, new(0, "", "sound", voice, false, false));
    }

    public static bool DinnerTopic(SimulationWorld world, XPerson speaker, XPerson listener, int round)
    {
        if (speaker == listener || round < 0 || speaker[PersonData.Sitting] == 0 || listener[PersonData.Sitting] == 0 ||
            speaker.CurrentActionRecord?.Owner is not { ProductArt: > 0 } || listener.CurrentActionRecord?.Owner is not { ProductArt: > 0 } ||
            speaker.Position.Height != listener.Position.Height || speaker[ObjectData.Room] != listener[ObjectData.Room] ||
            Math.Abs(speaker.Position.X - listener.Position.X) > 64 || Math.Abs(speaker.Position.Y - listener.Position.Y) > 64)
            return false;
        foreach (var person in new[] { speaker, listener })
        {
            if (person.RuntimeSlots.Count == 0 || person.AnimationPlayback?.Clip.Name.Contains("-sit-scoot-") != true) return false;
            var slot = person.RuntimeSlots[0];
            if (slot.ReadWord(0x10) != 0 && (slot.ReadWord(0x2c) == 102 || slot.ReadWord(0x34) >= 2)) return false;
        }
        var topic = Enumerable.Range(0, 8).OrderByDescending(i => speaker[PersonData.ITravelToys + (short)i] +
            listener[PersonData.ITravelToys + (short)i]).ElementAt(round / 2 % 8);
        var icon = (byte)(topic * 3 + (PersonAgeCategory.IsChild(speaker) && topic < 4 ? 24 : 0) + round % 3);
        SetBalloonHeadlinePrimitive.Execute(new(world, speaker, new StackFrame(speaker.Id, [], [])), [0, 0, icon, 2, 106, 0, 2, 1]);
        LookTowardsPrimitive.Execute(new(world, speaker, new StackFrame(listener.StackObjectKey, [], [])), [0, 0]);
        LookTowardsPrimitive.Execute(new(world, listener, new StackFrame(speaker.StackObjectKey, [], [])), [0, 0]);
        var voice = speaker[PersonData.OutgoingFriendlyPersonality] < 400 ? "vox_converse_low" : "vox_converse_med";
        world.AnimationSound?.Invoke(speaker.Id, new(0, "", "sound", voice, false, false));
        ToddlerCarry.Add(speaker, Motive.Social, 2);
        ToddlerCarry.Add(listener, Motive.Social, 2);
        return true;
    }

    private void Listen(SimulationWorld world, Member m, Member talking)
    {
        ReadOnlySpan<int> preferences = m.Sim[interest] switch
        {
            < 250 => [61, 60, 63, 64],
            > 700 => [65, 64, 62, 61],
            _ when m.Sim[PersonData.OutgoingFriendlyPersonality] >= 500 => [62, 64, 65, 61],
            _ => [64, 62, 65, 61]
        };
        foreach (var index in preferences)
        {
            if (members.Any(other => other.Reaction == index)) continue;
            Play(world, m, talking, index);
            return;
        }
    }

    private void Reward(SimulationWorld world, Member from)
    {
        ToddlerCarry.Add(from.Sim, Motive.Social, 4);
        foreach (var m in members)
        {
            if (m == from || !m.Ready || !m.Heard) continue;
            ToddlerCarry.Add(m.Sim, Motive.Social, 3);
            ToddlerCarry.Bond(world, m.Sim, from.Sim, m.Sim[interest] > 600 ? 2 : 1, 0);
            ToddlerCarry.Bond(world, from.Sim, m.Sim, 1, 0);
        }
    }

    private void Play(SimulationWorld world, Member m, Member target, int index, bool loop = false)
    {
        var sim = m.Sim;
        var child = PersonAgeCategory.UsesChildAnimations(sim);
        var otherChild = PersonAgeCategory.UsesChildAnimations(target.Sim);
        ushort table = (child, otherChild) switch { (false, false) => 129, (true, true) => 130, (false, true) => 131, _ => 132 };
        if (!world.ObjectAvatarAnimationTable.TryGetValue((SocialInteractions, table, index), out var clip)) return;
        m.Reaction = index is >= 60 and <= 65 ? index : 0;
        var playback = new AvatarAnimationPlayback(clip, false, loop, sim.AnimatorMilliseconds);
        if (loop && index == 41) playback.StartAt(members.IndexOf(m) * 230);
        world.BeginPrimaryAnimation(sim, playback);
        sim.AnimatorControlState = 0;
    }

    public void Leave(SimulationWorld world, XPerson person)
    {
        var m = members.FirstOrDefault(m => m.Sim == person);
        if (m == null) return;
        Release(world, m);
        if (members.Count < 2 || turn == 0 && members.Count < 3)
        {
            End(world);
            world.Conversations.Remove(this);
        }
    }

    private void Release(SimulationWorld world, Member m)
    {
        var sim = m.Sim;
        members.Remove(m);
        sim.Conversation = null;
        var speaking = speaker == m;
        if (speaking) speaker = null;
        if (world.ObjectById(sim.Id) != sim) return;
        if (m.Guest && !m.Ready && m.Spot is { } spot) world.CancelDirectPositionRoute(sim, spot);
        if (m.Ready && (holding || m.Guest))
        {
            world.StopCurrentAnimation(sim);
            sim.PendingAnimationEvents.Clear();
            sim.AnimatorControlState = 3;
            LookTowardsPrimitive.Execute(new(world, sim, new StackFrame(0, [], [])), [0, 0]);
        }
        if (speaking) ClearSpeech(sim);
    }

    private static void ClearSpeech(XPerson sim)
    {
        if (sim.RuntimeSlots.FirstOrDefault() is { } slot && slot.ReadWord(0x2c) == 102)
            slot.ActivateForTicks(0);
    }

    private bool End(SimulationWorld world)
    {
        while (members.Count > 0) Release(world, members[^1]);
        return false;
    }
}
