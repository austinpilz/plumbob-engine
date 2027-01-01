using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class PluginWorld
{
    public bool PracticeFamilySkill(short simId, PluginPracticeSkill skill, int points)
    {
        if (AwayLot || SimlessBuildMode || points is < 1 or > 20 || !Enum.IsDefined(skill)) return false;
        var sim = HouseholdSim(simId);
        if (PersonAgeCategory.IsPet(sim) || PersonAgeCategory.IsChild(sim) && sim.Youth != YouthStage.Teen &&
            (skill != PluginPracticeSkill.Logic || sim.Youth == YouthStage.Toddler)) return false;
        var field = skill switch
        {
            PluginPracticeSkill.Body => PersonData.BodyFurnitureSkill,
            PluginPracticeSkill.Logic => PersonData.LogicSkill,
            _ => PersonData.CharismaObedienceSkill
        };
        sim[field] = (short)Math.Min(1000, sim[field] + points);
        return true;
    }

    public bool AdjustDailyFriendship(short actorId, short partnerId, int points)
    {
        if (AwayLot || SimlessBuildMode || actorId == partnerId || points is < -10 or > 10 or 0) return false;
        var actor = HouseholdSim(actorId);
        var partner = HouseholdSim(partnerId);
        if (PersonAgeCategory.IsPet(actor) || PersonAgeCategory.IsPet(partner) ||
            !World.Neighbors.TryGetValue(actor[PersonData.NeighborId], out var first) ||
            !World.Neighbors.TryGetValue(partner[PersonData.NeighborId], out var second) ||
            first.Relationships.Count(second.Id) == 0 || second.Relationships.Count(first.Id) == 0) return false;
        void Adjust(RelationshipTable saved, short key, RelationshipTable live, short id)
        {
            var value = Math.Clamp(saved.Get(key, 0) + points, -100, 100);
            saved.Set(key, 0, value);
            if (live.Count(id) > 0) live.Set(id, 0, value);
        }
        Adjust(first.Relationships, second.Id, actor.Relationships, partnerId);
        Adjust(second.Relationships, first.Id, partner.Relationships, actorId);
        World.MarkRelationshipsChanged(first, second);
        World.MarkRelationshipsChanged(second, first);
        return true;
    }

    public bool ApplyJobReference(short simId, short career)
    {
        if (AwayLot || SimlessBuildMode || career < 1 || World.CareerHost?.CareerExists(career) != true) return false;
        var sim = HouseholdSim(simId);
        if (PersonAgeCategory.IsPet(sim) || PersonAgeCategory.IsChild(sim) || sim[PersonData.JobType] != career ||
            sim[PersonData.JobPerformance] >= 100) return false;
        sim[PersonData.JobPerformance] = (short)Math.Min(100, sim[PersonData.JobPerformance] + 8);
        return true;
    }
}
