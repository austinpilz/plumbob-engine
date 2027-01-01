using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    internal sealed record NightOut(short Host, short[] Guests)
    {
        public short Bouncer { get; set; }
        public bool GuestListPending { get; set; }
        public int NextGreeting { get; set; }
        public HashSet<short> Greeted { get; init; } = [];
        public ObjectPosition? Entrance { get; set; }
        public Dictionary<short, int> MinglingUntil { get; init; } = [];
        public int NextChat { get; set; }
        public List<short> Crowd { get; init; } = [];
        public HashSet<short> Arrived { get; init; } = [];
        public HashSet<short> DanceRequests { get; init; } = [];
        public HashSet<short> SharedDances { get; init; } = [];
        public Dictionary<short, int> DancingTogether { get; init; } = [];
        public int? Evening { get; set; }
        public bool CelebrityChecked { get; set; }
        public int NextArrival { get; set; }
        public int OpeningSongUntil { get; set; }
        public int NextDance { get; set; }
        public int DanceSequence { get; set; }
        public int RequestUntil { get; set; }
        public ObjectPosition? DanceSpot { get; set; }
        public Dictionary<short, int> LastDance { get; init; } = [];
        public bool StartedMusic { get; set; }
        public bool RequestedMusic { get; set; }
        public short? RequestStation { get; set; }
        public int SongUntil { get; set; }
        public short? Champion { get; set; }
        public DanceOff? Contest { get; set; }
        public HashSet<short> FloorCall { get; init; } = [];
        public int FloorCallUntil { get; set; }
    }

    internal sealed record Destination(short House, string Name, string Theme, string Audience);
    internal sealed record Guest(short Id, string Name, string Portrait);
    internal sealed record OutingPlan(short Home, short Actor, string Name, bool Open, Destination[] Clubs, Guest[] Friends);
    internal const int GuestLimit = 3;

    private NightOut? night;
    private Dictionary<short, LotVenue>? clubs;

    private Dictionary<short, LotVenue> Nightclubs()
    {
        if (clubs != null) return clubs;
        clubs = [];
        var userData = Neighborhoods.UserData(profile);
        for (short number = 1; number <= 80; number++)
        {
            if (!LotVenue.Supports(number, world!.StateClass(number) == 2)) continue;
            var path = Path.Combine(userData, "Houses", $"House{number:D2}.iff");
            if (!File.Exists(path)) continue;
            try
            {
                if (LotVenue.Read(IffFile.Open(path)) is { } club) clubs.Add(number, club);
            }
            catch (Exception ex) when (ex is ResourceFormatException or IOException or UnauthorizedAccessException) { }
        }
        return clubs;
    }

    private static bool AvailableAdult(XPerson sim) =>
        sim.TypeRecord != null && sim[PersonData.NeighborId] > 0 && sim[PersonData.PersonType] is 0 or 1 &&
        PersonAgeCategory.IsAdult(sim[PersonData.PersonAge]) && !PersonAgeCategory.IsPet(sim) &&
        sim.Position.X >= 0 && sim.Position.Y >= 0 && sim[ObjectData.Hidden] == 0 && sim[PersonData.IsGhost] == 0 &&
        sim[PersonData.IsPersonAtWorkSchool] == 0 && sim[PersonData.JobData] == 0 && sim.Trip == null &&
        sim[PersonData.NonInterruptible] == 0 && sim[Motive.SleepState] >= 0 && sim.ToddlerCarry == null &&
        sim.Huggle == null && sim.Play == null;

    private bool CanPlanNightOut(XPerson actor, XObject target) =>
        (target == actor || target.TypeRecord is { } type &&
            string.Equals(registry?.Find(unchecked((uint)type.Key))?.SemiGlobal, "PhoneGlobals", StringComparison.OrdinalIgnoreCase)) &&
        world != null && !WorldBusy() && !IsEmergencyBuyBuildLocked && world[SimulationGlobal.SimlessBuildMode] == 0 &&
        IsHouseholdPerson(actor) && AvailableAdult(actor) && !IsVisitingAwayLot && Nightclubs().Count > 0;

    private bool WorldBusy() => world!.PendingLotSwitch != null || world.HasVisibleBlockingDialog;

    private bool CanDanceAtClub(XPerson actor) => night != null && world != null && !WorldBusy() && photoShoot?.Includes(actor.Id) != true &&
        IsHouseholdPerson(actor) && AvailableAdult(actor) && LotVenue.Open(world.Clock.Hour) && world.WalkOrder.Any(ClubMusic);

    private bool GroupDanceTarget(XPerson actor, XObject target) =>
        night is { Guests.Length: > 0 } &&
        (target == actor || ClubFloor(target) || ClubMusic(target) || target is XPerson other &&
            (night.Host == other[PersonData.NeighborId] || night.Guests.Contains(other[PersonData.NeighborId]))) &&
        CanDanceAtClub(actor);

    private IEnumerable<NeighborState> Invitees(XPerson actor)
    {
        var current = world!;
        if (!current.Neighbors.TryGetValue(actor[PersonData.NeighborId], out var owner)) yield break;
        var family = actor[PersonData.FamilyNumber];
        int Daily(NeighborState peer) => owner.Relationships.Count(peer.Id) > 0 ? owner.Relationships.Get(peer.Id, 0) : 0;
        bool Household(NeighborState peer) => peer.PersonData[(int)PersonData.FamilyNumber] == family;
        foreach (var peer in current.Neighbors.Values
            .Where(n => n.Id != owner.Id && (Household(n) || Daily(n) > 0) && current.CanAttendNightclub(n))
            .OrderByDescending(Household).ThenByDescending(Daily).ThenBy(n => n.Id))
        {
            var live = current.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p[PersonData.NeighborId] == peer.Id);
            if (live != null ? !AvailableAdult(live) : Household(peer)) continue;
            yield return peer;
        }
    }

    private Guest DescribeGuest(NeighborState peer)
    {
        var portrait = images?.PortraitFile(unchecked((uint)peer.TypeRecordKey)) is { } face
            ? $"{face.Columns}x{face.Rows}:{face.File}" : "";
        return new Guest(peer.Id, world!.NeighborDisplayName(peer), portrait);
    }

    private OutingPlan PlanNightOut(XPerson actor)
    {
        var time = world!.Clock;
        var destinations = Nightclubs().Select(pair =>
        {
            var theme = pair.Value.Tonight(time.Day, time.Hour);
            return new Destination(pair.Key, pair.Value.Title(pair.Key), theme.Title, theme.Audience);
        }).ToArray();
        return new(house, actor.Id, world.SimDisplayName(actor), LotVenue.Open(time.Hour), destinations,
            Invitees(actor).Select(DescribeGuest).ToArray());
    }

    private void NightOutAction(JsonElement request)
    {
        var current = world ?? throw new InvalidOperationException("Choose a Sim first.");
        var actor = SelectedPerson();
        if (request.GetProperty("house").GetInt16() != house || request.GetProperty("actor").GetInt16() != actor.Id ||
            !IsHouseholdPerson(actor) || WorldBusy())
            throw new InvalidOperationException("Choose your Sim again.");
        var action = request.GetProperty("action").GetString();
        if (action == "go" && CanPlanNightOut(actor, actor))
        {
            var destination = request.GetProperty("destination").GetInt16();
            var guests = request.GetProperty("guests").EnumerateArray().Select(e => e.GetInt16()).ToArray();
            if (guests.Length > GuestLimit || guests.Distinct().Count() != guests.Length ||
                guests.Except(Invitees(actor).Select(n => n.Id)).Any())
                throw new InvalidOperationException("Someone on the guest list can't go out just now.");
            if (!Nightclubs().ContainsKey(destination)) throw new InvalidOperationException("Choose an open nightclub.");
            var visit = new NightOut(actor[PersonData.NeighborId], guests);
            foreach (var friend in current.WalkOrder.OfType<XPerson>().Where(p =>
                IsHouseholdPerson(p) && guests.Contains(p[PersonData.NeighborId]))) current.StoreTraveler(friend);
            var open = LotVenue.Open(current.Clock.Hour);
            current.RunGenericSimsCall11Native(actor, destination, open ? (short)0 : (short)(LotVenue.OpenHour - current.Clock.Hour),
                open ? (short)0 : (short)-current.Clock.Minute, 2);
            if (TryApplyPendingLotSwitch(current, new(destination, actor.TypeRecord!.Key, actor[PersonData.FamilyNumber]), visit)) return;
        }
        else if (night != null && venue != null && suspendedHomeLot != null)
        {
            if (action == "home")
            {
                foreach (var traveler in current.WalkOrder.OfType<XPerson>().Where(IsHouseholdPerson)) current.StoreTraveler(traveler);
                if (TryApplyPendingLotSwitch(current, new(-1, actor.TypeRecord!.Key, actor[PersonData.FamilyNumber]))) return;
            }
            if (action == "dance" && CanDanceAtClub(actor))
            {
                RequestDance(current, night, actor[PersonData.NeighborId]);
                return;
            }
        }
        throw new InvalidOperationException("Your Sim can't do that right now.");
    }
}
