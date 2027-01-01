using SimsEngine.Content;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private const int ClubTickInterval = 20, SharedDanceTicks = 120, DanceWaitTicks = 1200;

    private static void RequestDance(SimulationWorld current, NightOut visit, short leader, ObjectPosition? spot = null)
    {
        visit.DanceSpot = spot;
        visit.DancingTogether.Clear();
        visit.DanceRequests.UnionWith([leader, visit.Host, .. visit.Guests]);
        visit.DanceRequests.Remove(0);
        if (visit.Contest == null)
            foreach (var sim in current.WalkOrder.OfType<XPerson>())
                if (visit.DanceRequests.Contains(sim[PersonData.NeighborId]) && sim.ActivePriority <= 2 && PerformingOn(sim) != null)
                    LeaveStage(current, sim);
        visit.StartedMusic = false;
        visit.DanceSequence++;
        visit.RequestUntil = current.Clock.Ticks + DanceWaitTicks;
        visit.NextDance = current.Clock.Ticks;
    }

    private (XObject Target, string Name, string Token)? PendingDance(XPerson person)
    {
        if (night is not { } visit || world == null || !visit.DanceRequests.Contains(person[PersonData.NeighborId]) ||
            person.CurrentActionRecord is { } playing && IsFloorDance(playing)) return null;
        for (int i = person.ActionQueueCurrent; i < person.ActionQueueEnd; i++)
            if (IsFloorDance(person.ActionQueue[i & 7])) return null;
        var target = world.WalkOrder.FirstOrDefault(o => ClubFloor(o) && o.Position.X >= 0 &&
            (visit.DanceSpot == null || o.Position == visit.DanceSpot)) ??
            world.WalkOrder.FirstOrDefault(o => ClubMusic(o) && o.Position.X >= 0);
        if (target == null) return null;
        return (target, visit.Guests.Length == 0 ? "Dance" : "Dance Together", $"dance-{person.Id}-{visit.DanceSequence}");
    }

    private void CancelDanceRequest(XPerson actor)
    {
        if (photoShoot?.Includes(actor.Id) == true && world != null) StopPhotoShoot(world);
        if (night == null) return;
        var id = actor[PersonData.NeighborId];
        night.FloorCall.Remove(id);
        if (id == night.Host) night.DanceRequests.Clear();
        else night.DanceRequests.Remove(id);
    }

    private static bool HoldForDance(NightOut visit, XPerson person, XObject target)
    {
        var id = person[PersonData.NeighborId];
        if (visit.Contest is { } contest && (contest.HasDancer(id) || contest.HasStage(target.Id) ||
            target is XPerson dancer && contest.HasDancer(dancer[PersonData.NeighborId]))) return true;
        if (target is XPerson other && visit.DanceRequests.Contains(other[PersonData.NeighborId])) return true;
        if (visit.MinglingUntil.ContainsKey(id)) return true;
        if (TooTired(person)) return false;
        if (visit.Contest?.Audience.Contains(id) == true || visit.DanceRequests.Contains(id) || visit.FloorCall.Contains(id) ||
            OpeningDance(visit, id)) return true;
        if (visit.DanceRequests.Count > 0 && (ClubFloor(target) || ClubMusic(target))) return true;
        return visit.Arrived.Contains(id) && target.TypeRecord?.Key is unchecked((int)0x81e6bef9)
            or unchecked((int)0xbc17335c) or 0x02171b7b or unchecked((int)0xa7247e8f);
    }

    private static bool OpeningDance(NightOut visit, short id) => visit.OpeningSongUntil != 0 &&
        visit.Crowd.Contains(id) && !visit.LastDance.ContainsKey(id);

    private static short DanceFloorGroup(XObject tile) => tile.MultiTileMasterId != 0 ? tile.MultiTileMasterId : tile.Id;

    private static bool CanQueueDance(XPerson person, bool invited)
    {
        var action = person.CurrentActionRecord;
        if (person.ActivePriority > 2 || person.PendingActionRequests.Count > (action?.Owner == null ? 0 : 1)) return false;
        if (action?.Owner is not XPerson && (!invited || TooTired(person) || action != null && IsFloorDance(action)))
            return false;
        for (int i = person.ActionQueueCurrent; i < person.ActionQueueEnd; i++)
            if (person.ActionQueue[i & 7].Threshold > 2) return false;
        return true;
    }

    private void RunNightclub(SimulationWorld current, NightOut visit)
    {
        if (venue == null || current.HasVisibleBlockingDialog) return;
        var clock = current.Clock;
        var open = LotVenue.Open(clock.Hour);
        StaffDoor(current, visit, open);
        if (!open && visit.Evening != null)
        {
            visit.Evening = null;
            visit.DanceRequests.Clear();
            visit.FloorCall.Clear();
            CancelContest(current, visit);
        }
        if (open && visit.Evening == null)
        {
            var theme = venue.Tonight(clock.Day, clock.Hour);
            visit.Evening = clock.Day - (clock.Hour < LotVenue.CloseHour ? 1 : 0);
            visit.CelebrityChecked = false;
            visit.StartedMusic = false;
            visit.RequestedMusic = false;
            visit.RequestStation = null;
            visit.SharedDances.Clear();
            visit.Champion = null;
            visit.DancingTogether.Clear();
            current[SimulationGlobal.HouseRadioStation] = theme.Station;
        }
        if (clock.Ticks % ClubTickInterval != 0) return;
        if (clock.Ticks >= visit.FloorCallUntil) visit.FloorCall.Clear();
        if (clock.Ticks >= visit.SongUntil) visit.RequestStation = null;
        if (clock.Ticks >= visit.OpeningSongUntil) visit.OpeningSongUntil = 0;
        var sims = current.WalkOrder.OfType<XPerson>().ToArray();
        if (visit.DanceRequests.Count > 0)
        {
            if (sims.Any(p => visit.DanceRequests.Contains(p[PersonData.NeighborId]) &&
                p.CurrentActionRecord is { Owner: not null } action && !IsFloorDance(action)))
                visit.RequestUntil = clock.Ticks + DanceWaitTicks;
            else if (clock.Ticks >= visit.RequestUntil)
                visit.DanceRequests.Clear();
        }
        if (visit.Contest is { } contest) RunContest(current, visit, contest, sims);
        var host = visit.Host == 0 ? sims.FirstOrDefault(p => IsHouseholdPerson(p) && p.Position.X >= 0)
            : sims.FirstOrDefault(p => p[PersonData.NeighborId] == visit.Host);
        if (host == null || host.Position.X < 0 || host.Position.Y < 0 || host[ObjectData.Hidden] != 0) return;
        visit.Entrance ??= host.Position;
        visit.Arrived.Add(host[PersonData.NeighborId]);
        var groups = current.WalkOrder.Where(o => ClubFloor(o) && o.Position.X >= 0).DistinctBy(DanceFloorGroup).ToArray();
        var bill = venue.Tonight(clock.Day, clock.Hour);
        if (clock.Ticks >= visit.NextArrival) WelcomeClubgoer(current, visit, open, bill, sims, groups);
        if (!open) return;
        var dancers = sims.Where(p =>
        {
            var id = p[PersonData.NeighborId];
            return visit.Arrived.Contains(id) || visit.DanceRequests.Contains(id) ||
                p[PersonData.PersonType] == 1 && !IsHouseholdPerson(p) && current.Neighbors.TryGetValue(id, out var peer) &&
                current.CanAttendNightclub(peer);
        }).ToArray();
        MatchDancers(current, visit, host, dancers);
        foreach (var (id, until) in visit.MinglingUntil.ToArray())
            if (clock.Ticks >= until || visit.DanceRequests.Contains(id) || visit.FloorCall.Contains(id))
                visit.MinglingUntil.Remove(id);
        if (clock.Ticks >= visit.NextChat && visit.Contest == null && visit.Crowd.Count >= 5)
            Mingle(current, visit, dancers, groups);
        foreach (var dancer in dancers.Where(IsDancing)) visit.FloorCall.Remove(dancer[PersonData.NeighborId]);
        var music = current.WalkOrder.Where(o => ClubMusic(o) && o.Position.X >= 0).ToArray();
        if (music.Length == 0) return;
        var playing = music.Where(PlayingClubMusic).ToArray();
        if (playing.Length > 0)
        {
            visit.StartedMusic = true;
            if (!visit.RequestedMusic) TuneNightclub(current, playing, visit.RequestStation ?? bill.Station);
        }
        if (clock.Ticks < visit.NextDance) return;
        bool NextUp(XPerson p)
        {
            if (photoShoot?.Includes(p.Id) == true || !AvailableAdult(p)) return false;
            var id = p[PersonData.NeighborId];
            if (visit.Contest is { } show && (show.HasDancer(id) || show.Audience.Contains(id))) return false;
            if (!visit.DanceRequests.Contains(id) && !visit.FloorCall.Contains(id) &&
                (visit.MinglingUntil.ContainsKey(id) || p.Conversation != null ||
                 p.CurrentActionRecord?.ActionTree is 8273 or 4235 or 4236)) return false;
            if (p.CurrentActionRecord?.Owner == null && p.ActionQueueEnd == p.ActionQueueCurrent && p.PendingActionRequests.Count == 0)
                return true;
            bool invited = visit.DanceRequests.Contains(id);
            return playing.Length > 0 && (invited || visit.Contest == null && !visit.Guests.Contains(id) && !IsHouseholdPerson(p)) &&
                CanQueueDance(p, invited);
        }
        var options = dancers.Where(NextUp)
            .OrderByDescending(p => visit.DanceRequests.Contains(p[PersonData.NeighborId]))
            .ThenByDescending(p => p == host)
            .ThenByDescending(p => visit.FloorCall.Contains(p[PersonData.NeighborId]) || OpeningDance(visit, p[PersonData.NeighborId]))
            .ThenBy(p => p.CurrentActionRecord?.Owner != null)
            .ThenBy(p => visit.LastDance.GetValueOrDefault(p[PersonData.NeighborId])).ToArray();
        if (options.Length == 0) return;
        if (playing.Length > 0) StartDances(current, visit, groups, sims, options, playing[0]);
        else if (!visit.StartedMusic) StartJukebox(current, visit, music, sims, options[0]);
    }

    private void SetVisitorMotives(SimulationWorld current, XPerson visitor)
    {
        if (registry?.Find(0xbc17335c) is not { } marker ||
            WorldBootstrap.GetOrLoadGlobalLibrary(game).ScopeOf(marker) is not { } scope) return;
        var tree = scope.FindNamedTree("set visitor motives");
        if (tree == 0) return;
        var saved = visitor.Temporaries[0];
        try { TreeRunner.RunWithParameters(current, visitor, scope, tree, visitor.ClockManagerIndex, []); }
        finally { visitor.Temporaries[0] = saved; }
    }

    private void Mingle(SimulationWorld current, NightOut visit, XPerson[] dancers, XObject[] floors)
    {
        const int talkAboutInterests = 24;
        visit.NextChat = current.Clock.Ticks + 60;
        var candidates = dancers.Where(p =>
        {
            var id = p[PersonData.NeighborId];
            return visit.Crowd.Contains(id) && !visit.DanceRequests.Contains(id) && !visit.FloorCall.Contains(id) &&
                AvailableAdult(p) && p.Conversation == null && p.CurrentActionRecord?.Owner == null &&
                p.ActionQueueCurrent == p.ActionQueueEnd && p.PendingActionRequests.Count == 0 &&
                !current.RoomIsOutside(p.RoomWord84) && floors.All(tile => tile.Position.Height != p.Position.Height ||
                    Math.Max(Math.Abs(tile.Position.X - p.Position.X), Math.Abs(tile.Position.Y - p.Position.Y)) >= 40);
        }).OrderByDescending(p => visit.MinglingUntil.ContainsKey(p[PersonData.NeighborId])).ToArray();
        foreach (var first in candidates)
        foreach (var second in candidates)
        {
            if (first == second || first.RoomWord84 != second.RoomWord84 || first.Position.Height != second.Position.Height ||
                Math.Abs(first.Position.X - second.Position.X) + Math.Abs(first.Position.Y - second.Position.Y) > 96) continue;
            var a = first[PersonData.NeighborId];
            var b = second[PersonData.NeighborId];
            if (visit.MinglingUntil.Count + (visit.MinglingUntil.ContainsKey(a) ? 0 : 1) +
                (visit.MinglingUntil.ContainsKey(b) ? 0 : 1) > Math.Max(2, visit.Crowd.Count / 4)) continue;
            if (!QueueClubAction(current, first, second, talkAboutInterests)) continue;
            visit.MinglingUntil[a] = visit.MinglingUntil[b] = current.Clock.Ticks + 100;
            visit.NextChat = current.Clock.Ticks + 320;
            return;
        }
    }

    private void WelcomeClubgoer(SimulationWorld current, NightOut visit, bool open, LotVenue.Theme theme,
        XPerson[] sims, XObject[] groups)
    {
        var pending = visit.Guests.FirstOrDefault(id => !visit.Arrived.Contains(id));
        if (pending == 0)
        {
            if (!open) return;
            visit.Crowd.RemoveAll(id => !sims.Any(p => p[PersonData.NeighborId] == id && p.Position.X > 0));
            int capacity = Math.Clamp(2 * groups.Length + 2, 5, 20);
            if (visit.Crowd.Count + visit.Guests.Length >= capacity)
            {
                visit.NextArrival = current.Clock.Ticks + 120;
                return;
            }
            pending = ChooseClubgoer(current, visit, theme, sims);
        }
        if (pending <= 0 || !current.Neighbors.TryGetValue(pending, out var peer))
        {
            visit.NextArrival = current.Clock.Ticks + 180;
            return;
        }
        bool invited = visit.Guests.Contains(pending);
        int inside = Math.Clamp(groups.Length - visit.Guests.Length - 1, 0, 9);
        bool alreadyHere = !invited && visit.Crowd.Count < inside;
        var sim = sims.FirstOrDefault(p => p[PersonData.NeighborId] == pending && p.Position.X >= 0);
        if (sim == null && alreadyHere)
        {
            var floor = groups[visit.Crowd.Count * groups.Length / inside];
            var table = inside >= 6 && visit.Crowd.Count >= inside - 2
                ? current.WalkOrder.FirstOrDefault(o => o.TypeRecord?.Key == 0x1ad5b840 && o.Position.X >= 0 &&
                    o.Position.Height == floor.Position.Height && o.RoomWord84 == floor.RoomWord84)
                : null;
            sim = current.ArriveAtNightclub((table ?? floor).Position, peer, inside: true);
            if (table != null && sim != null) visit.MinglingUntil[pending] = current.Clock.Ticks + 360;
        }
        sim ??= current.ArriveAtNightclub(visit.Entrance!.Value, peer);
        if (sim != null)
        {
            if (!sims.Contains(sim)) SetVisitorMotives(current, sim);
            if (alreadyHere && visit.Crowd.Count == 0 && current.WalkOrder.Any(ClubMusic)) visit.OpeningSongUntil = current.Clock.Ticks + 540;
            if (!invited) visit.Crowd.Add(pending);
            visit.Arrived.Add(pending);
        }
        visit.NextArrival = current.Clock.Ticks + (alreadyHere && visit.Crowd.Count == inside ? 300 :
            invited || alreadyHere ? ClubTickInterval : 80);
    }

    private static void MatchDancers(SimulationWorld current, NightOut visit, XPerson host, XPerson[] dancers)
    {
        if (visit.Host == 0)
        {
            foreach (var sim in dancers.Where(IsDancing)) visit.DanceRequests.Remove(sim[PersonData.NeighborId]);
            return;
        }
        if (!IsDancing(host)) return;
        foreach (var friend in dancers)
        {
            var id = friend[PersonData.NeighborId];
            if (!visit.Guests.Contains(id) || !IsDancing(friend) || host.Position.Height != friend.Position.Height ||
                Math.Abs(host.Position.X - friend.Position.X) > 96 || Math.Abs(host.Position.Y - friend.Position.Y) > 96) continue;
            if (visit.SharedDances.Contains(id) && !visit.DanceRequests.Contains(id)) continue;
            var together = visit.DancingTogether.GetValueOrDefault(id) + ClubTickInterval;
            if (together < SharedDanceTicks)
            {
                visit.DancingTogether[id] = together;
                if (visit.DanceRequests.Contains(id)) visit.RequestUntil = current.Clock.Ticks + DanceWaitTicks;
                continue;
            }
            visit.DancingTogether.Remove(id);
            visit.DanceRequests.Remove(id);
            if (visit.SharedDances.Add(id)) SharedDance(current, host, friend);
        }
        if (!visit.Guests.Any(visit.DanceRequests.Contains)) visit.DanceRequests.Remove(visit.Host);
    }

    private void StartJukebox(SimulationWorld current, NightOut visit, XObject[] music, XPerson[] sims, XPerson first)
    {
        if (music.Any(o => o.TypeRecord?.Key != 0x29cb5a51) ||
            sims.Any(p => p.CurrentActionRecord?.Owner is { } item && ClubMusic(item) ||
                p.ActionQueue.Skip(p.ActionQueueCurrent).Take(p.ActionQueueEnd - p.ActionQueueCurrent)
                    .Any(q => q.Owner != null && ClubMusic(q.Owner)))) return;
        foreach (var box in music)
            if (QueueClubAction(current, first, box, 0))
            {
                visit.NextDance = current.Clock.Ticks + 80;
                return;
            }
    }

    private void StartDances(SimulationWorld current, NightOut visit, XObject[] groups, XPerson[] sims, XPerson[] options, XObject source)
    {
        var clock = current.Clock;
        var occupied = new HashSet<short>();
        var waiting = new HashSet<short>(visit.DanceRequests);
        var party = new HashSet<short>();
        bool keepTogether = waiting.Count > 1 && groups.Length > 0;
        void Reserve(XPerson dancer, XObject? item)
        {
            if (item == null || !ClubFloor(item)) return;
            var group = DanceFloorGroup(item);
            occupied.Add(group);
            if (waiting.Remove(dancer[PersonData.NeighborId])) party.Add(group);
        }
        foreach (var dancer in sims)
        {
            Reserve(dancer, dancer.CurrentActionRecord?.Owner);
            for (int i = dancer.ActionQueueCurrent; i < dancer.ActionQueueEnd; i++)
                Reserve(dancer, dancer.ActionQueue[i & 7].Owner);
        }
        var rest = occupied.Count < Math.Min(4, groups.Length) ? 300 : 900;
        var middleX = groups.Length == 0 ? 0 : groups.Average(tile => tile.Position.X);
        var middleY = groups.Length == 0 ? 0 : groups.Average(tile => tile.Position.Y);
        var spot = visit.DanceRequests.Count > 0 ? visit.DanceSpot : null;
        var floors = groups.OrderBy(tile => spot != null && tile.Position.Height != spot.Value.Height)
            .ThenBy(tile => Math.Abs(tile.Position.X - (spot?.X ?? middleX)) + Math.Abs(tile.Position.Y - (spot?.Y ?? middleY))).ToArray();
        foreach (var sim in options)
        {
            var id = sim[PersonData.NeighborId];
            var requested = visit.DanceRequests.Contains(id) || (visit.FloorCall.Contains(id) || OpeningDance(visit, id)) && !TooTired(sim);
            if (!requested && visit.DanceRequests.Count > 0 && groups.Length <= visit.Guests.Length + 1) continue;
            if (!requested && sim.CurrentActionRecord?.Owner != null && occupied.Count >= Math.Min(5, groups.Length)) continue;
            if (requested && groups.Length == 0 && WaitingForPartner(visit, sim, sims, source)) continue;
            if (!requested && (IsHouseholdPerson(sim) || TooTired(sim) ||
                visit.LastDance.TryGetValue(id, out var last) && clock.Ticks - last < rest)) continue;
            var available = keepTogether && waiting.Contains(id)
                ? floors.OrderByDescending(tile => party.Contains(DanceFloorGroup(tile)))
                : floors.Where(tile => !occupied.Contains(DanceFloorGroup(tile))).Skip(waiting.Contains(id) ? 0 : waiting.Count);
            var floor = available.Take(8).FirstOrDefault(tile => occupied.Contains(DanceFloorGroup(tile))
                ? QueueClubAction(current, sim, tile, 2)
                : QueueClubAction(current, sim, tile, 0, 2));
            if (floor != null || !keepTogether && QueueClubAction(current, sim, source, 6, 9))
            {
                Reserve(sim, floor);
                visit.LastDance[id] = clock.Ticks;
                if (!requested) break;
            }
        }
        visit.NextDance = clock.Ticks + (visit.DanceRequests.Count > 0 ? ClubTickInterval : 80);
    }

    private static bool WaitingForPartner(NightOut visit, XPerson sim, XPerson[] sims, XObject source)
    {
        int Distance(XPerson person) => Math.Max(Math.Abs(source.Position.X - person.Position.X),
            Math.Abs(source.Position.Y - person.Position.Y));
        return Distance(sim) <= 64 && sims.Any(other => other != sim && visit.DanceRequests.Contains(other[PersonData.NeighborId]) &&
            other.CurrentActionRecord?.Owner == source && !IsDancing(other) && Distance(other) > 80);
    }

    private bool KeepClubTrack(SimulationWorld current, HitAudioRuntime sound, string cue, short owner)
    {
        if (house == PromHouse && sound.IsStationCue(cue)) return sound.IsPlaying(owner, cue);
        if (night is not { Evening: not null } visit || venue == null || !sound.IsStationCue(cue)) return false;
        var source = current.ObjectById(owner);
        if (source is XPerson)
            return cue == "stereo_classical_exp" && current.WalkOrder.Any(PlayingClubMusic);
        if (source == null || !ClubMusic(source)) return false;
        var station = visit.RequestStation ?? venue.Tonight(current.Clock.Day, current.Clock.Hour).Station;
        return !visit.RequestedMusic && current[SimulationGlobal.HouseRadioStation] != station || sound.IsPlaying(owner, cue);
    }

    private static void TuneNightclub(SimulationWorld current, XObject[] playing, short station)
    {
        if (current[SimulationGlobal.HouseRadioStation] == station) return;
        current[SimulationGlobal.HouseRadioStation] = station;
        foreach (var item in playing)
        {
            if (item.TypeRecord?.BehaviorScope is not BehaviorScope scope) continue;
            var tree = scope.FindNamedTree("CT - Change Station");
            if (tree != 0) TreeRunner.RunWithParameters(current, item, scope, tree, item.ClockManagerIndex, []);
        }
    }

    internal static bool CelebrityNight(SimulationWorld current, int evening)
    {
        var seed = current.Neighbors.Values.Where(p => p.PersonData[(int)PersonData.FamilyNumber] == 5000)
            .MinBy(p => p.Id)?.TypeRecordKey ?? 0;
        return new Random(unchecked(seed ^ current.ActiveLotNumber * 7919 ^ evening * 104729)).Next(12) == 0;
    }

    private static short ChooseClubgoer(SimulationWorld current, NightOut visit, LotVenue.Theme theme, XPerson[] people)
    {
        var family = current.NeighborhoodFamilies?.ActiveFamilyNumber;
        var candidates = current.Neighbors.Values.Where(p => p.PersonData[(int)PersonData.FamilyNumber] != family &&
                current.CanAttendNightclub(p) && !visit.Arrived.Contains(p.Id) && !visit.Guests.Contains(p.Id) &&
                !people.Any(s => s[PersonData.NeighborId] == p.Id))
            .OrderByDescending(p => 2 * p.PersonData[(int)theme.Interest] + p.PersonData[(int)theme.Trait])
            .ThenBy(p => (p.Id * 7919L + visit.Evening * 97L) % 1009);
        if (visit.Crowd.Count >= 3 && !visit.CelebrityChecked && visit.Evening is int evening)
        {
            visit.CelebrityChecked = true;
            if (CelebrityNight(current, evening) &&
                !people.Any(p => p[PersonData.FameStarPower09] >= 8 && p.Position.X >= 0) &&
                candidates.FirstOrDefault(SimulationWorld.ClubCelebrity) is { } star) return star.Id;
        }
        return candidates.FirstOrDefault(p => !SimulationWorld.ClubCelebrity(p))?.Id ?? 0;
    }

    private bool QueueClubAction(SimulationWorld current, XPerson sim, XObject item, params int[] actions)
    {
        var choice = InteractionMenus.Read(current, sim, item).FirstOrDefault(c => actions.Contains(c.RawDword10));
        if (choice?.Owner is not { } owner || plugins is not null && pluginWorld is not null &&
            !plugins.AllowInteraction(sim.Id, pluginWorld.Describe(owner),
                new(MenuIndex(choice), choice.ActionText ?? "", choice.Parameters[0], false))) return false;
        if (Stage(item)) choice.WalkOnly = true;
        return current.IsImmediateMenuInteraction(choice) ? current.RunImmediateMenuInteraction(sim, choice)
            : current.EnqueueInteractionAction(sim, choice);
    }

    private static bool IsDancing(XPerson sim) => sim.CurrentActionRecord is { } action && IsFloorDance(action) &&
        sim.AnimationPlayback?.Clip.Name is { } clip &&
        (clip.Contains("-df-", StringComparison.OrdinalIgnoreCase) || clip.Contains("-dance", StringComparison.OrdinalIgnoreCase));

    private static void SharedDance(SimulationWorld current, XPerson host, XPerson guest)
    {
        void Enjoy(XPerson person, XPerson partner)
        {
            if (!current.Neighbors.TryGetValue(person[PersonData.NeighborId], out var from) ||
                !current.Neighbors.TryGetValue(partner[PersonData.NeighborId], out var to)) return;
            if (from.Relationships.Count(to.Id) < 4) from.Relationships.Resize(to.Id, 4);
            int daily = Math.Min(100, from.Relationships.Get(to.Id, 0) + 5);
            from.Relationships.Set(to.Id, 0, daily);
            current.MarkRelationshipsChanged(from, to);
            person[Motive.Fun] = Math.Min(100, person[Motive.Fun] + 8);
            person[Motive.Social] = Math.Min(100, person[Motive.Social] + 5);
        }
        Enjoy(host, guest);
        Enjoy(guest, host);
    }
}
