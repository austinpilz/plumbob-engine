namespace SimsNative.Plugins;

public enum PluginPracticeSkill { Charisma, Body, Logic }

public partial interface IPluginSimulation
{
    bool PracticeFamilySkill(short simId, PluginPracticeSkill skill, int points) => false;
    bool AdjustDailyFriendship(short actorId, short partnerId, int points) => false;
    bool ApplyJobReference(short simId, short career) => false;
}
