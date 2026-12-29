namespace SimsNative.Plugins;

public sealed record PluginBabyAttempt(uint Mother, uint Father, int ConceptionRoll, int TwinsRoll);
public enum PluginMaternityAction { Nausea, Showing, Kicking, Labor }
public enum PluginBirthResult { Waiting, NoRoom, Born }

public partial interface IPluginSimulation
{
    void EnablePregnancy() { }
    int HomeMinute => ((Month - 1) * 30 + DayOfMonth - 1) * 1440 + Hours * 60 + Minutes;
    bool CanTryForBaby(short mother, short father, short bed) => false;
    bool TryForBaby(short mother, short father, short bed, string title) => false;
    IReadOnlyList<PluginBabyAttempt> TakeBabyAttempts() => [];
    void SetMaternity(short simId, int stage, bool leave) { }
    bool TryMaternityAction(short simId, PluginMaternityAction action, string title) => false;
    PluginBirthResult DeliverBaby(short mother, uint father, out short crib)
    {
        crib = 0;
        return PluginBirthResult.Waiting;
    }
    void CelebratePregnancy(short mother, short father) { }
    short CribOfNewborn(uint guid) => 0;
    string? BabyName(short id, string? saved) => null;
}
