using System.Security.Cryptography;
using System.Text.Json;

namespace SimsTown.Server;

/// <summary>Everything an owner can set. It's one JSON file, created with a random join code the first time the server starts.</summary>
public sealed record TownOptions
{
    public string Name { get; init; } = "Plumbob Town";
    /// <summary>Everyone needs this to join. Change it to keep out anyone who had the old one.</summary>
    public string JoinCode { get; init; } = "";
    public string Listen { get; init; } = "0.0.0.0";
    public int Port { get; init; } = 4850;
    /// <summary>Holds UserData, saves in progress and backups. Relative paths start from the configuration file.</summary>
    public string DataFolder { get; init; } = "data";
    public int MaxPlayers { get; init; } = 16;
    /// <summary>How long a household stays reserved after its player's connection drops.</summary>
    public double ReconnectMinutes { get; init; } = 10;
    public bool Cheats { get; init; }
    public double BackupMinutes { get; init; } = 30;
    public int BackupsKept { get; init; } = 24;
    /// <summary>Addresses of reverse proxies whose X-Forwarded-For header can be believed.</summary>
    public string[] TrustedProxies { get; init; } = [];

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        WriteIndented = true,
        ReadCommentHandling = JsonCommentHandling.Skip,
        AllowTrailingCommas = true,
        UnmappedMemberHandling = System.Text.Json.Serialization.JsonUnmappedMemberHandling.Disallow,
    };

    public static (TownOptions Options, bool Created) LoadOrCreate(string path)
    {
        path = Path.GetFullPath(path);
        var created = !File.Exists(path);
        if (created)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path)!);
            using (var file = new FileStream(path, OwnerOnly(FileMode.CreateNew)))
                file.Write(JsonSerializer.SerializeToUtf8Bytes(new TownOptions { JoinCode = NewJoinCode() }, Json));
        }
        TownOptions options;
        try
        {
            options = JsonSerializer.Deserialize<TownOptions>(File.ReadAllBytes(path), Json)
                ?? throw new InvalidDataException("The file is empty.");
        }
        catch (JsonException error)
        {
            throw new InvalidDataException($"{path} has a mistake on line {error.LineNumber + 1}: {error.Message}", error);
        }
        return (options.Checked() with { DataFolder = Path.GetFullPath(options.DataFolder, Path.GetDirectoryName(path)!) }, created);
    }

    public TownOptions Checked()
    {
        static void Require(bool ok, string message) { if (!ok) throw new InvalidDataException(message); }
        Require(JoinCode.Trim().Length >= 4, "joinCode needs at least 4 characters.");
        Require(Name.Trim().Length is > 0 and <= 64, "name needs 1 to 64 characters.");
        Require(Port is >= 0 and <= 65535, "port must be between 0 and 65535.");
        Require(MaxPlayers is >= 1 and <= 99, "maxPlayers must be between 1 and 99.");
        Require(ReconnectMinutes is >= 0 and <= 10080, "reconnectMinutes must be between 0 and 10080.");
        Require(BackupMinutes is >= 0 and <= 525600, "backupMinutes can't be negative.");
        Require(BackupsKept is >= 1 and <= 10000, "backupsKept must be at least 1.");
        Require(System.Net.IPAddress.TryParse(Listen, out _), "listen must be an IP address.");
        Require(TrustedProxies.All(proxy => System.Net.IPAddress.TryParse(proxy, out _)), "trustedProxies must be IP addresses.");
        return this;
    }

    internal static FileStreamOptions OwnerOnly(FileMode mode)
    {
        var options = new FileStreamOptions { Mode = mode, Access = FileAccess.Write };
        if (!OperatingSystem.IsWindows()) options.UnixCreateMode = UnixFileMode.UserRead | UnixFileMode.UserWrite;
        return options;
    }

    // Leaves out letters and digits that are easy to mix up when read aloud.
    private static string NewJoinCode() => RandomNumberGenerator.GetString("ABCDEFGHJKMNPQRSTUVWXYZ23456789", 8);
}
