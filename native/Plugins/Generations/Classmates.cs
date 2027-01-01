using SimsNative.Plugins;

namespace Local.Generations;

public sealed partial class GenerationsPlugin
{
    private readonly Dictionary<uint, int> inClass = [];
    private short permissionSlip;

    private static bool VisitingChild(PluginSimProfile sim) => sim is
    {
        Visitor: true, Greeted: true, Child: true, Npc: false, Dog: false, Cat: false,
        YouthStage: PluginYouthStage.Child, AtWorkOrSchool: false, OnSchoolTrip: false, Guid: > 0, X: >= 0, Y: >= 0
    };

    private static bool FreeSchoolFriend(PluginSimProfile sim) =>
        VisitingChild(sim) && !sim.Asleep && !sim.Sitting && !sim.NonInterruptible && sim.CurrentAction == null &&
        sim.ActionQueue.Count == 0 && sim.Motives[Energy] > -20 && sim.Motives[9] > -35 && sim.Motives[HungerMotive] > -35;

    private void AfterSchool(IPluginSimulation lot, IReadOnlyList<PluginSimProfile> family, Dictionary<uint, Person> people)
    {
        if (permissionSlip != 0 && lot.FinishClassmateVisit(permissionSlip) is { } reply)
        {
            if (reply > 0)
                lot.TryShowSimBalloon(permissionSlip, PluginBalloonStyle.Speech, targetObjectId: reply);
            permissionSlip = 0;
        }
        if (lot.Paused) return;
        var now = lot.HomeMinute;
        var today = Today(now);
        var key = "classmates-" + lot.House;
        foreach (var kid in family)
        {
            if (!kid.Child || kid.Dog || kid.Cat || kid.YouthStage != PluginYouthStage.Child || !HasSchool(kid) || kid.OnSchoolTrip) continue;
            if (kid.AtWorkOrSchool)
            {
                if (lot.Hours is >= 8 and < 16) inClass[kid.Guid] = today;
                continue;
            }
            if (!inClass.TryGetValue(kid.Guid, out var day)) continue;
            if (day != today || lot.Hours is < 13 or >= 17 || permissionSlip != 0 ||
                context.NeighborhoodValues.TryGetValue(key, out var prior) && int.TryParse(prior, out var last) && today - last is >= 0 and < 2880)
            {
                inClass.Remove(kid.Guid);
                continue;
            }
            if (!AtHome(kid) || kid.X < 0 || kid.Y < 0 || dying.ContainsKey(kid.Guid)) continue;
            var ties = lot.GetRelationships(kid.ObjectId);
            var classmate = (from peer in lot.Classmates(kid.ObjectId)
                             where !people.TryGetValue(peer, out var known) ||
                                 known.Child && !known.Dead && StageOf(known, Span) == PluginYouthStage.Child
                             let relationship = ties.FirstOrDefault(bond => bond.TargetGuid == peer)
                             where relationship is not { Daily: < -10 } and not { ReverseDaily: < -10 }
                             orderby relationship?.MutualFriend == true,
                                 ((peer ^ kid.Guid) + (uint)(today / 1440)) % 31
                             select peer).FirstOrDefault();
            if (classmate == 0)
            {
                inClass.Remove(kid.Guid);
                continue;
            }
            if (!lot.OfferClassmateVisit(kid.ObjectId, classmate)) continue;
            inClass.Clear();
            permissionSlip = kid.ObjectId;
            context.NeighborhoodValues[key] = today.ToString(System.Globalization.CultureInfo.InvariantCulture);
        }
    }
}
