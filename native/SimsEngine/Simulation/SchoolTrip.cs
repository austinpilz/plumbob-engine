namespace SimsEngine.Simulation;

public sealed class SchoolTrip(string title, int due)
{
    public string Title { get; } = title;
    public int Due { get; } = due;
    public string Token { get; } = $"school-{due}";
    public bool CancelRequested { get; set; }
    private int? arrivalMinute;

    internal bool ReturnTimedOut(int now)
    {
        if (now < Due) return false;
        arrivalMinute ??= now;
        return now - arrivalMinute.Value > 2;
    }
}
