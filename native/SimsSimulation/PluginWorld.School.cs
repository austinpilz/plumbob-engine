using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class PluginWorld
{
    private XPerson? SchoolParticipant(short simId) =>
        World.ObjectById(simId) is XPerson sim && sim[PersonData.PersonType] < 2 &&
        (sim[PersonData.GreetStatus] != 0 || Household().Contains(sim)) ? sim : null;

    private bool ReadyForTrip(XPerson sim, string title) =>
        !AwayLot && !SimlessBuildMode && sim.Trip == null && sim.Youth == YouthStage.Teen &&
        PersonAgeCategory.IsChild(sim) && !PersonAgeCategory.IsPet(sim) &&
        !string.IsNullOrWhiteSpace(title) && title.Length <= 64 && !title.Any(char.IsControl) &&
        sim[PersonData.IsPersonAtWorkSchool] == 0 && sim[PersonData.JobData] == 0 &&
        sim.Position.X >= 0 && sim.Position.Y >= 0 && sim[ObjectData.Hidden] == 0 &&
        !World.OffLotTransit.ShouldHoldObjectTick(sim);

    public PluginSchoolWalk? WalkToSchoolExit(short simId, string title)
    {
        var sim = SchoolParticipant(simId);
        if (sim == null || !ReadyForTrip(sim, title) || World.HasVisibleBlockingDialog) return null;
        var occupied = World.WalkOrder.Where(o => o.Position.Height == 1 && o != sim &&
                (o is XPerson || o.TypeRecord?.Key == 0x7c4))
            .Select(o => (o.Position.X >> 4, o.Position.Y >> 4)).ToHashSet();
        foreach (var (x, y) in OffLotTransitManager.PedestrianEntryTiles(World, sim))
        {
            if (occupied.Contains((x, y)) || !World.CanPlaceObject(sim, new(x * 16 + 8, y * 16 + 8, 1)) ||
                QueueWalk(sim, x, y, 1, title, false) is not int sequence) continue;
            var marker = sim.ActionQueue.First(slot => slot.Sequence == sequence && slot.Owner?.TypeRecord?.Key == 0x7c4);
            return new(sequence, marker.Owner!.Id, x, y);
        }
        return null;
    }

    public bool LeaveForSchoolActivity(short simId, string title, int due)
    {
        var sim = SchoolParticipant(simId);
        if (sim == null) return false;
        if (!ReadyForTrip(sim, title) || due <= HomeMinute || due > HomeMinute + 360 ||
            sim.Position.Height != 1 || sim[PersonData.Sitting] != 0 || sim.NativeRoute != null ||
            sim.CurrentActionRecord?.Owner != null || sim[PersonData.NonInterruptible] != 0 ||
            !OffLotTransitManager.CollectBorderPedestrianPortals(World, World.ActiveLotDimension)
                .Any(p => Math.Abs(p.TileX - (sim.Position.X >> 4)) <= 2 && Math.Abs(p.TileY - (sim.Position.Y >> 4)) <= 2))
            return false;
        sim.Trip = new SchoolTrip(title, due);
        return true;
    }

    internal PluginPromNight? PendingProm { get; set; }
    private PluginPromNight? prom;
    public PluginPromNight? Prom
    {
        get => prom;
        internal set
        {
            if (value == null || prom == null) dancePartners.Clear();
            prom = value;
        }
    }
    internal bool PromEnding { get; set; }

    public bool VisitProm(short simId, uint date, IReadOnlyList<uint> classmates)
    {
        if (AwayLot || SimlessBuildMode || PendingProm != null || Prom != null ||
            SchoolParticipant(simId) is not { Youth: YouthStage.Teen, Trip: { CancelRequested: false } trip } student ||
            !Household().Contains(student) || student.TypeRecord is not { } record ||
            HomeMinute % 1440 < 1110 || trip.Due != HomeMinute / 1440 * 1440 + 1320 || trip.Due <= HomeMinute)
            return false;
        var guid = unchecked((uint)record.Key);
        if (date == guid) return false;
        if (date != 0 && World.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == unchecked((int)date)) is { } partner &&
            (partner.Youth != YouthStage.Teen || partner.Trip is not { CancelRequested: false } other || other.Due != trip.Due))
            return false;
        PendingProm = new(guid, date, trip.Due, classmates.Distinct().Take(19).ToArray());
        return true;
    }

    public bool LeaveProm(short simId)
    {
        if (Prom == null || !AwayLot || !Household().Any(p => p.Id == simId)) return false;
        PromEnding = true;
        return true;
    }

    public void StopWalk(short simId, int sequence)
    {
        var sim = HouseholdSim(simId);
        var slot = sim.CurrentActionRecord?.Sequence == sequence ? sim.CurrentActionRecord :
            sim.ActionQueue.FirstOrDefault(item => item.Sequence == sequence);
        if (slot?.Owner?.TypeRecord?.Key == 0x7c4) World.CancelInteractionAction(sim, sequence);
    }

    public bool ReturnFromSchoolActivity(short simId)
    {
        var sim = SchoolParticipant(simId);
        if (sim == null) return false;
        if (sim.Trip == null) return false;
        World.OffLotTransit.ReturnFromSchoolTrip(World, sim);
        return true;
    }
}
