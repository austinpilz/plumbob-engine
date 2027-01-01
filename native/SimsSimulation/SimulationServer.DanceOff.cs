using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private const int DanceInCage = 2, WatchCage = 3;

    internal sealed record Contestant(short Neighbor, short Platform)
    {
        public HashSet<string> Moves { get; init; } = [];
        public HashSet<short> Fans { get; init; } = [];
        public int RetryAfter { get; set; }
        public XPerson? Find(XPerson[] sims) => sims.FirstOrDefault(p => p[PersonData.NeighborId] == Neighbor);
        public int Score(XPerson person) => person[PersonData.BodyFurnitureSkill] +
            person[PersonData.CharismaObedienceSkill] + person[PersonData.CreativitySkill] / 2 +
            100 * Moves.Count + 150 * Fans.Count;
    }

    internal sealed record DanceOff(Contestant First, Contestant Second, int Start)
    {
        public bool HasStage(short id) => id == First.Platform || id == Second.Platform;
        public bool HasDancer(short id) => id == First.Neighbor || id == Second.Neighbor;
        public int Duet { get; set; }
        public HashSet<short> Audience { get; } = [];
    }

    private static bool TooTired(XPerson p) => p[Motive.Energy] < -45 || p[Motive.Hunger] < -50 || p[Motive.Bladder] < -50;

    private static XObject? PerformingOn(XPerson p) =>
        p.CurrentActionRecord is { RawDword10: DanceInCage, Owner: { } stage } && Stage(stage) ? stage : null;

    private static bool FreeStage(SimulationWorld current, XObject item) =>
        item.Attributes is [0, ..] && !current.WalkOrder.OfType<XPerson>().Any(p => PerformingOn(p) == item);

    private static XObject? OtherStage(SimulationWorld current, XObject first, XPerson? actor = null, XPerson? rival = null)
    {
        var a = actor == null ? null : PerformingOn(actor);
        var b = rival == null ? null : PerformingOn(rival);
        return current.WalkOrder.Where(o => Stage(o) && o.Position.X >= 0 && o != first && o.Position.Height == first.Position.Height)
            .OrderBy(o => o != a && o != b)
            .ThenBy(o => !FreeStage(current, o))
            .ThenBy(o => Math.Abs(o.Position.X - first.Position.X) + Math.Abs(o.Position.Y - first.Position.Y)).FirstOrDefault();
    }

    private static bool IsFloorDance(ActionQueueSlot slot) => slot.Owner is { } target &&
        (ClubFloor(target) && slot.RawDword10 is 0 or 2 || ClubMusic(target) && slot.RawDword10 is 6 or 9);

    private static void LeaveDanceFloor(SimulationWorld current, XPerson person)
    {
        for (int i = person.ActionQueueEnd - 1; i >= person.ActionQueueCurrent; i--)
        {
            var action = person.ActionQueue[i & 7];
            if (IsFloorDance(action)) current.CancelInteractionAction(person, action.Sequence);
        }
        if (person.CurrentActionRecord is { } playing && IsFloorDance(playing))
            current.CancelInteractionAction(person, playing.Sequence);
    }

    private static void LeaveStage(SimulationWorld current, XPerson person)
    {
        if (person.CurrentActionRecord is not { } active || person.ActiveActionCancelRequested) return;
        if (person.AnimationPlayback is { Loop: false } move && move.Clip.Name.StartsWith("a2o-dance-cage-", StringComparison.Ordinal))
            active.FinishAtIdle = true;
        else current.CancelInteractionAction(person, active.Sequence);
    }

    private void Challenge(SimulationWorld current, NightOut visit, XPerson actor, XPerson rival, XObject stage)
    {
        var other = OtherStage(current, stage, actor, rival)!;
        if (PerformingOn(rival) == stage || PerformingOn(actor) == other) (stage, other) = (other, stage);
        var contest = new DanceOff(new(actor[PersonData.NeighborId], stage.Id),
            new(rival[PersonData.NeighborId], other.Id), current.Clock.Ticks);
        visit.Contest = contest;
        visit.DanceRequests.Clear();
        visit.FloorCall.Clear();
        foreach (var dancer in current.WalkOrder.OfType<XPerson>().ToArray())
        {
            if (dancer == actor || dancer == rival || PerformingOn(dancer) is not { } platform || !contest.HasStage(platform.Id)) continue;
            if (!IsHouseholdPerson(dancer) || dancer.ActivePriority <= 2) LeaveStage(current, dancer);
        }
        void Enter(XPerson person, XObject platform)
        {
            if (PerformingOn(person) == platform) return;
            LeaveDanceFloor(current, person);
            if (FreeStage(current, platform)) QueueClubAction(current, person, platform, DanceInCage);
        }
        Enter(actor, stage);
        Enter(rival, other);
        pluginWorld?.TryShowSimBalloon(actor.Id, PluginBalloonStyle.Speech, rival.Id);
        pluginWorld?.TryShowSimBalloon(rival.Id, PluginBalloonStyle.Speech, stage.Id);
    }

    private static void CancelContest(SimulationWorld current, NightOut visit)
    {
        if (visit.Contest is not { } contest) return;
        visit.Contest = null;
        var sims = current.WalkOrder.OfType<XPerson>().ToArray();
        foreach (var entrant in new[] { contest.First, contest.Second })
        {
            if (entrant.Find(sims) is not { } person) continue;
            bool ContestAction(ActionQueueSlot? s) => s?.Owner?.Id == entrant.Platform && s.RawDword10 == DanceInCage;
            for (int i = person.ActionQueueEnd - 1; i >= person.ActionQueueCurrent; i--)
            {
                var action = person.ActionQueue[i & 7];
                if (ContestAction(action)) current.CancelInteractionAction(person, action.Sequence);
            }
            if (person.CurrentActionRecord is { } active && ContestAction(active)) LeaveStage(current, person);
        }
    }

    private void RunContest(SimulationWorld current, NightOut visit, DanceOff contest, XPerson[] sims)
    {
        var first = contest.First;
        var second = contest.Second;
        var elapsed = current.Clock.Ticks - contest.Start;
        if (first.Find(sims) is not { } a || second.Find(sims) is not { } b ||
            current.ObjectById(first.Platform) is not { } left || !Stage(left) ||
            current.ObjectById(second.Platform) is not { } right || !Stage(right) || elapsed > 1800)
        {
            CancelContest(current, visit);
            return;
        }
        static bool Performing(Contestant entrant, XPerson person)
        {
            if (person.CurrentActionRecord is not { Owner.Id: var platform } action || platform != entrant.Platform) return false;
            action.WalkOnly = true;
            if (person.AnimationPlayback?.Clip.Name is not { } clip ||
                !clip.Contains("dance-cage-", StringComparison.OrdinalIgnoreCase) ||
                clip.Contains("getin", StringComparison.OrdinalIgnoreCase) ||
                clip.Contains("getout", StringComparison.OrdinalIgnoreCase)) return false;
            if (!clip.Contains("idle", StringComparison.OrdinalIgnoreCase)) entrant.Moves.Add(clip);
            return true;
        }
        void ReturnToStage(Contestant entrant, XPerson person, XObject stage)
        {
            if (elapsed < entrant.RetryAfter || person.CurrentActionRecord?.Owner != null ||
                person.ActionQueueEnd != person.ActionQueueCurrent || person.PendingActionRequests.Count != 0 ||
                !AvailableAdult(person) || TooTired(person) || !FreeStage(current, stage)) return;
            entrant.RetryAfter = elapsed + 120;
            QueueClubAction(current, person, stage, DanceInCage);
        }
        bool one = Performing(first, a), two = Performing(second, b);
        if (contest.Duet == 0)
        {
            if (!one) ReturnToStage(first, a, left);
            if (!two) ReturnToStage(second, b, right);
        }
        if (one && two) contest.Duet += 20;
        var spectators = sims.Where(p => visit.Crowd.Contains(p[PersonData.NeighborId]) && a != p && b != p &&
            photoShoot?.Includes(p.Id) != true && AvailableAdult(p) && !TooTired(p)).ToArray();
        contest.Audience.RemoveWhere(id => !spectators.Any(p => p[PersonData.NeighborId] == id));
        if (contest.Audience.Count < 3)
        {
            foreach (var p in spectators.Where(p => p.CurrentActionRecord?.Owner == null)
                .OrderBy(p => Math.Abs(p.Position.X - left.Position.X) + Math.Abs(p.Position.Y - left.Position.Y)))
            {
                contest.Audience.Add(p[PersonData.NeighborId]);
                if (contest.Audience.Count == 3) break;
            }
        }
        if (!one && !two && contest.Duet == 0) return;
        foreach (var p in spectators)
        {
            if (p.CurrentActionRecord is { RawDword10: WatchCage, Owner: { } stage } && contest.HasStage(stage.Id))
            {
                if (Math.Abs(p.Position.X - stage.Position.X) <= 80 && Math.Abs(p.Position.Y - stage.Position.Y) <= 80)
                    (stage == left ? first : second).Fans.Add(p[PersonData.NeighborId]);
                continue;
            }
            if (!contest.Audience.Contains(p[PersonData.NeighborId]) || p.CurrentActionRecord?.Owner != null ||
                p.ActionQueueEnd != p.ActionQueueCurrent || p.PendingActionRequests.Count != 0) continue;
            var favorite = !two || one && (p.Id & 1) == 0 ? left : right;
            QueueClubAction(current, p, favorite, WatchCage);
        }
        bool resting = a.AnimationPlayback?.Clip.Name == "a2o-dance-cage-idle" || b.AnimationPlayback?.Clip.Name == "a2o-dance-cage-idle";
        if (contest.Duet == 0 || contest.Duet < (resting ? 160 : 240) && one && two) return;
        CancelContest(current, visit);
        int difference = first.Score(a) - second.Score(b);
        var winner = difference == 0 ? null : difference > 0 ? a : b;
        visit.Champion = winner?[PersonData.NeighborId];
        if (winner != null)
            foreach (var p in spectators.Where(p => p.CurrentActionRecord?.Owner is { } o && contest.HasStage(o.Id)))
                pluginWorld?.TryShowSimBalloon(p.Id, PluginBalloonStyle.Speech, winner.Id);
        foreach (var sim in new[] { a, b })
            sim[Motive.Fun] = Math.Min(100, sim[Motive.Fun] + (winner == null ? 14 : sim == winner ? 20 : 8));
        current.CreateMessageDialog(left, winner ?? a, "Dance-Off",
            winner == null ? "It's a tie!" : current.SimDisplayName(winner) + " wins!", "OK", null, null, awaitsResponse: false);
    }
}
