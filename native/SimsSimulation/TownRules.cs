using System.Collections.Concurrent;
using System.Text.Json;

namespace SimsSimulation;

/// <summary>
/// What a player may do in a town that lives on a server. The client keeps this current while connected, and
/// the simulation reads it from its own thread. The server checks everything again when a save arrives.
/// </summary>
internal sealed class TownRules
{
    /// <summary>A file in the profile folder that marks it as a server's town, even while disconnected.</summary>
    internal const string MarkerName = "town.json";

    private static readonly ConcurrentDictionary<string, TownRules> Active = new(StringComparer.Ordinal);

    private volatile HashSet<int> busyFamilies = [];
    private volatile HashSet<int> busyLots = [];
    private volatile HashSet<int> ownLots = [];

    public bool AllowsCheats { get; set; }

    /// <summary>The house this player has claimed, or null while they're only looking at the map.</summary>
    public short? ClaimedHouse { get; private set; }

    public void SetBusy(IEnumerable<int> families, IEnumerable<int> lots)
    {
        busyFamilies = families.ToHashSet();
        busyLots = lots.ToHashSet();
    }

    public void SetClaim(short? house, IEnumerable<int> lots)
    {
        ClaimedHouse = house;
        ownLots = lots.ToHashSet();
    }

    public bool IsFamilyBusy(short family) => busyFamilies.Contains(unchecked((ushort)family));
    public bool IsLotBusy(int lot) => busyLots.Contains(lot);

    public IEnumerable<int> BusyVacationLots => busyLots.Where(IsVacationLot);

    public static bool IsVacationLot(int lot) => lot is >= 40 and <= 49;

    // The game writes vacation lots to disk while a household stays there, so the server has to agree to the trip first.
    public bool AllowsTravelTo(int lot) => !IsLotBusy(lot) && (!IsVacationLot(lot) || ownLots.Contains(lot));

    public static TownRules Activate(string profile)
    {
        var rules = new TownRules();
        Active[Key(profile)] = rules;
        return rules;
    }

    public static TownRules? For(string profile) => Active.GetValueOrDefault(Key(profile));

    public static bool IsTownProfile(string profile) => File.Exists(Path.Combine(profile, MarkerName));

    /// <summary>True when <paramref name="userData"/> belongs to a server. Its contents must only change through play.</summary>
    public static bool IsTownFolder(string userData) =>
        Path.GetDirectoryName(Path.TrimEndingDirectorySeparator(Path.GetFullPath(userData))) is { } profile && IsTownProfile(profile);

    private static string Key(string profile) => Path.TrimEndingDirectorySeparator(Path.GetFullPath(profile));

    /// <summary>Explains why a command is refused in a shared town, or returns null when it's fine.</summary>
    public string? Refuse(string op, JsonElement request)
    {
        const string Managed = "This town is shared, so its lots and families can only be changed by whoever runs the server.";
        switch (op)
        {
            case "createHousehold" or "moveInFamily":
                return Managed;
            case "load" or "restoreBackup":
                return "Older saves can’t be loaded in a shared town. Ask whoever runs the server to restore a backup.";
            case "editCharacter" or "setMotive" when !AllowsCheats:
                return "Cheats are turned off on this server.";
            case "cheat" when !AllowsCheats && !IsHelp(request):
                return "Cheats are turned off on this server.";
            case "neighborhood" when request.TryGetProperty("edit", out var edit) && edit.ValueKind == JsonValueKind.String && edit.GetString() is { Length: > 0 }:
                return Managed;
            case "neighborhood" when request.TryGetProperty("neighborhood", out var number) && number.ValueKind == JsonValueKind.Number && number.GetInt32() != 1:
                return "Leave the server before opening one of your own neighborhoods.";
            case "openLot" when request.TryGetProperty("moveInFamily", out var family) && family.ValueKind != JsonValueKind.Null:
                return Managed;
            case "openLot" when !request.TryGetProperty("house", out var house) || !house.TryGetInt16(out var requested) || requested != ClaimedHouse:
                return "Choose a household on the map before opening its lot.";
            default:
                return null;
        }
    }

    private static bool IsHelp(JsonElement request) =>
        request.TryGetProperty("code", out var code) && code.ValueKind == JsonValueKind.String &&
        code.GetString()?.Trim() is { } text && !text.Contains(';') &&
        (text.Equals("help", StringComparison.OrdinalIgnoreCase) || text.StartsWith("help ", StringComparison.OrdinalIgnoreCase));
}
