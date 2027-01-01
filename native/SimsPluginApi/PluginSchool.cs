namespace SimsNative.Plugins;

public sealed record PluginSchoolWalk(int Sequence, short Target, int X, int Y);

public sealed record PluginPromNight(uint Student, uint Date, int Ends, IReadOnlyList<uint> Classmates,
    uint Royalty = 0, bool Celebrated = false);

public enum PluginPromPractice { Appearance, Speech, Steps, Dress, Hairstyle }

public enum PluginMicrophoneState { OutOfRange, Busy, Ready }

public partial interface IPluginSimulation
{
    IReadOnlyList<PluginMenuEntry> HairStyles(short simId) => [];
    void SetHairStyle(short simId, string? style) { }
    IReadOnlyList<uint> Classmates(short simId) => [];
    bool OfferClassmateVisit(short simId, uint guid) => false;
    short? FinishClassmateVisit(short simId) => 0;
    bool PlayWithClassmate(short hostId, short visitorId, int points) => false;
    PluginSchoolWalk? WalkToSchoolExit(short simId, string title) => null;
    bool LeaveForSchoolActivity(short simId, string title, int due) => false;
    bool VisitProm(short simId, uint date, IReadOnlyList<uint> classmates) => false;
    PluginPromNight? Prom => null;
    bool LeaveProm(short simId) => false;
    void BringHomePromCrown(short simId) { }
    bool GoOnStage(short simId, bool ceremony = false) => false;
    PluginMicrophoneState PromMicrophoneState(short simId, short microphoneId) => PluginMicrophoneState.OutOfRange;
    Func<bool?>? StartPromPractice(short simId, short objectId, PluginPromPractice practice, string title) => null;
    bool TestPromMicrophone(short simId, short microphoneId) => false;
    bool CanDanceAtProm(short simId, short partnerId) => false;
    bool DanceAtProm(short simId, short partnerId) => false;
    void StopWalk(short simId, int sequence) { }
    bool ReturnFromSchoolActivity(short simId) => false;
}
