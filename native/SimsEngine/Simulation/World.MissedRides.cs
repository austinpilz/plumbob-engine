using SimsEngine.Formats;

namespace SimsEngine.Simulation;

public sealed partial class SimulationWorld
{
    private readonly Dictionary<short, (int Day, int Hour, bool School)> _missedRides = [];
    public const short WalkToShift = -2716;

    internal void RecordMissedRides(XObject vehicle)
    {
        bool school = vehicle.TypeRecord?.Key == YouthInteractions.SchoolBus;
        if (school && vehicle.TypeRecord?.BehaviorScope?.Constants(4097, allowTuningOverride: true)?.FirstOrDefault() != Clock.Hour) return;
        if (IsDayOff() || this[SimulationGlobal.SimlessBuildMode] != 0 ||
            !school && (!OffLotTransitManager.IsCarGlobalsLead(this, vehicle) || vehicle.Attributes.ElementAtOrDefault(2) == 1)) return;
        foreach (var sim in WalkOrder.OfType<XPerson>())
        {
            if (sim.Youth == YouthStage.Toddler || PersonAgeCategory.IsPet(sim) || school != PersonAgeCategory.IsChild(sim) ||
                sim.TypeRecord is not { } type || !ActivePersonRecordKeys.Contains(type.Key) ||
                sim[PersonData.IsPersonAtWorkSchool] != 0 || sim[ObjectData.Hidden] != 0 ||
                sim.Trip != null || sim.MaternityLeave || sim[PersonData.IsGhost] != 0) continue;
            if (!school && (sim[PersonData.JobType] <= 0 ||
                CareerHost?.JobData(sim[PersonData.JobType], sim[PersonData.JobPromotionLevel], 12) != Clock.Hour)) continue;
            _missedRides[sim.Id] = (Clock.Day, Clock.Hour, school);
        }
    }

    public ActionQueueSlot? WalkAfterMissedRide(XPerson sim)
    {
        if (!_missedRides.TryGetValue(sim.Id, out var ride) || ride.Day != Clock.Day || ride.Hour != Clock.Hour ||
            sim.CurrentActionRecord is { Owner.TypeRecord.Key: YouthInteractions.CarPortal, ActionTree: 4102 or 4116 } ||
            IsDayOff() || sim.MaternityLeave || sim.Trip != null || sim[PersonData.IsPersonAtWorkSchool] != 0 ||
            sim[ObjectData.Hidden] != 0 || sim[PersonData.IsGhost] != 0 ||
            ride.School != PersonAgeCategory.IsChild(sim) || !ride.School && (sim[PersonData.JobType] <= 0 ||
                CareerHost?.JobData(sim[PersonData.JobType], sim[PersonData.JobPromotionLevel], 12) != ride.Hour)) return null;
        for (int i = sim.ActionQueueCurrent; i < sim.ActionQueueEnd; i++)
            if (sim.ActionQueue[i & 7].Parameters is [_, _, _, WalkToShift]) return null;
        var portal = WalkOrder.FirstOrDefault(o => o.TypeRecord?.Key == YouthInteractions.CarPortal);
        var entry = EffectiveInteractions(portal)?.Interactions.FirstOrDefault(i => i.ActionTree == (ride.School ? 4116 : 4102));
        if (portal == null || entry == null) return null;
        return new ActionQueueSlot
        {
            Person = sim, Owner = portal, Secondary = portal, Threshold = 50, Flags = 0x80,
            InteractionId = (byte)entry.TtaIndex, ActionTree = entry.ActionTree,
            ActionText = ride.School ? "Walk to School" : "Walk to Work",
            Parameters = [0, 0, (short)Clock.Hour, WalkToShift]
        };
    }

    internal PrimitiveResult? WalkToShiftExit(XPerson sim, StackFrame frame, TreeStack stack)
    {
        if (sim.CurrentActionRecord is not { Owner.TypeRecord.Key: YouthInteractions.CarPortal,
                ActionTree: 4102 or 4116, Parameters: [_, _, var hour, WalkToShift] } action ||
            !ReferenceEquals(frame.Table, action.Owner.TypeRecord.BehaviorScope)) return null;
        PrimitiveResult result = PrimitiveResult.False;
        if (frame.Waiting)
            result = RouteExecutor.Continue(this, sim, frame, stack);
        if (result == PrimitiveResult.False && Clock.Hour == hour && !sim.ActiveActionCancelRequested && !sim.MaternityLeave)
        {
            sim.CurrentActionRecord.ActionText = PersonAgeCategory.IsChild(sim) ? "Walk to School" : "Walk to Work";
            var reserved = WalkOrder.OfType<XPerson>().Where(other => other.NativeRoute != null)
                .Select(other => other.NativeRoute!.Destination).ToHashSet();
            foreach (var (x, y) in OffLotTransitManager.PedestrianEntryTiles(this, sim))
            {
                var destination = new ObjectPosition(x * 16 + 8, y * 16 + 8, 1);
                if (reserved.Contains(destination) || !CanPlaceObject(sim, destination)) continue;
                result = RouteExecutor.StartDirectPosition(this, sim, frame, destination, stack);
                if (result != PrimitiveResult.False) break;
            }
        }
        if (result is not (PrimitiveResult.True or PrimitiveResult.False)) return result;
        bool arrived = result == PrimitiveResult.True && !sim.ActiveActionCancelRequested;
        if (arrived) sim[ObjectData.Hidden] = 1;
        frame.Instruction = arrived ? BhavInstruction.ReturnTrue : BhavInstruction.ReturnFalse;
        return PrimitiveResult.Again;
    }
}
