using SimsEngine.Formats;
using SimsSimulation;
using SimsTown;
using NeighborhoodExport = SimsSimulation.NeighborhoodExport;

namespace SimsSDL.Online;

/// <summary>What the player typed to join a town, plus the login its server gave them.</summary>
internal sealed record TownLogin(string ServerId, string ServerName, string Address, string PlayerName, string JoinCode, string Token);

/// <summary>
/// One server's town on this computer. It has a profile of its own, so the player's neighborhoods are never touched.
///
/// The folder is also the upload queue. <c>town-sync.json</c> lists what the server is known to have, and any file
/// that differs from it still has to be sent. Nothing extra has to survive a crash.
/// </summary>
internal sealed class TownFolder
{
    private const string SyncName = "town-sync.json";
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    /// <param name="Claim">The claim these files belong to, or 0 for a town that's only being looked at.</param>
    private sealed record SyncState(long Claim, Dictionary<string, string> Files);

    private readonly Lock gate = new();
    private readonly Dictionary<string, (DateTime Stamp, long Size, string Hash)> hashes = [];
    private readonly HashSet<string> unacknowledged = new(StringComparer.Ordinal);
    private SyncState sync;
    [ThreadStatic] private static bool applying;

    internal string DataRoot { get; }
    internal string ProfileId { get; }
    internal string Profile { get; }
    internal string UserData { get; }

    internal static string ProfileIdFor(string serverId) => "online-" + serverId;

    internal TownFolder(string dataRoot, TownLogin login)
    {
        DataRoot = dataRoot;
        ProfileId = ProfileIdFor(login.ServerId);
        Profile = SimulationHost.ProfileDirectory(dataRoot, ProfileId);
        UserData = Path.Combine(Profile, "UserData");
        Directory.CreateDirectory(UserData);
        SaveLogin(login);
        AtomicSaveCommitter.RecoverIfNeeded(Profile);
        sync = ReadJson<SyncState>(Path.Combine(Profile, SyncName)) ?? new SyncState(0, []);
    }

    // Logins

    internal static IReadOnlyList<TownLogin> KnownTowns(string dataRoot)
    {
        var profiles = SimulationHost.ProfilesDirectory(dataRoot);
        if (!Directory.Exists(profiles)) return [];
        return Directory.EnumerateDirectories(profiles, "online-*")
            .Select(folder => Path.Combine(folder, TownRules.MarkerName))
            .Where(File.Exists).OrderByDescending(File.GetLastWriteTimeUtc)
            .Select(ReadJson<TownLogin>).OfType<TownLogin>().ToArray();
    }

    private void SaveLogin(TownLogin login)
    {
        // Holds the player's login, so nobody else on this computer should be able to read it.
        var path = Path.Combine(Profile, TownRules.MarkerName);
        var temporary = path + ".tmp";
        var options = new FileStreamOptions { Mode = FileMode.Create, Access = FileAccess.Write };
        if (!OperatingSystem.IsWindows()) options.UnixCreateMode = UnixFileMode.UserRead | UnixFileMode.UserWrite;
        using (var file = new FileStream(temporary, options)) file.Write(JsonSerializer.SerializeToUtf8Bytes(login, Json));
        File.Move(temporary, path, overwrite: true);
    }

    private static T? ReadJson<T>(string path) where T : class
    {
        try { return File.Exists(path) ? JsonSerializer.Deserialize<T>(File.ReadAllBytes(path), Json) : null; }
        catch (Exception error) when (error is JsonException or IOException or UnauthorizedAccessException) { return null; }
    }

    // Reading

    internal long Claim { get { lock (gate) return sync.Claim; } }

    private string Full(string path) => Path.Combine(UserData, path.Replace('/', Path.DirectorySeparatorChar));

    private string Hash(string full)
    {
        var info = new FileInfo(full);
        if (hashes.TryGetValue(full, out var known) && known.Stamp == info.LastWriteTimeUtc && known.Size == info.Length) return known.Hash;
        var hash = FileBundle.Hash(File.ReadAllBytes(full));
        hashes[full] = (info.LastWriteTimeUtc, info.Length, hash);
        return hash;
    }

    private Dictionary<string, string> SharedFiles()
    {
        var files = new Dictionary<string, string>(StringComparer.Ordinal);
        foreach (var full in Directory.EnumerateFiles(UserData, "*", SearchOption.AllDirectories))
        {
            var path = Path.GetRelativePath(UserData, full).Replace(Path.DirectorySeparatorChar, '/');
            if (TownPaths.IsShared(path)) files[path] = Hash(full);
        }
        return files;
    }

    /// <summary>Lists the families that have a house, from the copy on this computer.</summary>
    internal IReadOnlyList<TownHousehold> Households(byte language)
    {
        try
        {
            var path = Full(TownPaths.Neighborhood);
            if (!File.Exists(path)) return [];
            var town = new IffFile(File.ReadAllBytes(path), path);
            var names = NeighborhoodExport.ReadFamilyStrings(town, language);
            return town.OfType(ResourceType.Parse("FAMI")).Where(chunk => chunk.Id != 0).Select(chunk => (chunk.Id, Family: Family.Read(town, chunk)))
                .Where(family => family.Family is { HouseNumber: > 0, Members.Count: > 0 })
                .Select(family => new TownHousehold(family.Id, family.Family.HouseNumber, family.Family.Field0x13C, names.GetValueOrDefault(family.Id) ?? "")).ToArray();
        }
        catch (Exception error) when (error is IOException or InvalidDataException or ResourceFormatException) { return []; }
    }

    private static bool IsPlayed(string path) => TownPaths.Classify(path).Kind != TownFileKind.Other;

    /// <summary>
    /// Everything the server hasn't confirmed yet, or null when it has it all. Several saves made offline become one,
    /// which merges the same way because the server only looks at the difference from where the player started.
    /// </summary>
    internal FileBundle? Unsent()
    {
        while (true)
        {
            var (settled, bundle) = TryUnsent();
            if (settled) return bundle;
            Thread.Sleep(20);
        }
    }

    private (bool Settled, FileBundle? Bundle) TryUnsent()
    {
        lock (gate)
        {
            if (sync.Claim == 0) return (true, null);
            if (SaveInProgress) return (false, null);
            var now = SharedFiles().Where(file => IsPlayed(file.Key)).ToDictionary();
            // A file that changed back since the last attempt still has to be sent if that attempt might have arrived.
            var changed = now.Where(file => sync.Files.GetValueOrDefault(file.Key) != file.Value || unacknowledged.Contains(file.Key)).Select(file => file.Key).ToList();
            var deleted = sync.Files.Keys.Where(path => IsPlayed(path) && !now.ContainsKey(path)).ToArray();
            if (changed.Count == 0 && deleted.Length == 0) return (true, null);
            if (!changed.Contains(TownPaths.Neighborhood)) changed.Add(TownPaths.Neighborhood);
            unacknowledged.UnionWith(changed);
            var files = changed.ToDictionary(path => path, path => File.ReadAllBytes(Full(path)));
            // The game may have been writing the next save meanwhile. Two halves of different saves must never be sent together.
            if (SaveInProgress || files.Any(file => FileBundle.Hash(file.Value) != now[file.Key]) || !SharedFiles().Where(file => IsPlayed(file.Key)).ToDictionary().OrderBy(file => file.Key).SequenceEqual(now.OrderBy(file => file.Key)))
                return (false, null);
            return (true, new FileBundle(files, deleted));
        }
    }

    private bool SaveInProgress => Directory.Exists(Path.Combine(Profile, ".save-journal"));

    // Writing

    /// <summary>Records that the server has merged this save.</summary>
    internal void Confirm(FileBundle sent)
    {
        lock (gate)
        {
            var files = new Dictionary<string, string>(sync.Files);
            foreach (var (path, data) in sent.Files) files[path] = FileBundle.Hash(data);
            foreach (var path in sent.Deleted) files.Remove(path);
            unacknowledged.ExceptWith(sent.Files.Keys);
            WriteSync(new SyncState(sync.Claim, files));
        }
    }

    /// <summary>Lists what has to be downloaded to match the server.</summary>
    internal IReadOnlyList<string> Missing(TownManifest manifest)
    {
        lock (gate)
        {
            var have = SharedFiles();
            return manifest.Files.Where(file => TownPaths.IsShared(file.Path) && have.GetValueOrDefault(file.Path) != file.Hash).Select(file => file.Path).ToArray();
        }
    }

    /// <summary>Makes the folder match the server exactly. Unsent changes are gone afterwards, so send or rescue them first.</summary>
    internal void Apply(long claim, TownManifest manifest, IReadOnlyDictionary<string, byte[]> downloaded)
    {
        lock (gate)
        {
            var wanted = manifest.Files.Where(file => TownPaths.IsShared(file.Path)).ToDictionary(file => file.Path, file => file.Hash);
            foreach (var (path, data) in downloaded)
                if (wanted.GetValueOrDefault(path) != FileBundle.Hash(data)) throw new InvalidDataException($"The server sent a different {path} than it promised.");
            var writes = downloaded.Select(file => new AtomicSaveCommitter.StagedWrite(Full(file.Key), file.Value)).ToList();
            writes.Add(new(Path.Combine(Profile, SyncName), JsonSerializer.SerializeToUtf8Bytes(new SyncState(claim, wanted), Json)));
            var extra = SharedFiles().Keys.Where(path => !wanted.ContainsKey(path)).Select(Full).ToArray();
            applying = true;
            try { AtomicSaveCommitter.Commit(Profile, writes, extra); }
            finally { applying = false; }
            sync = new SyncState(claim, wanted);
            unacknowledged.Clear();
        }
    }

    /// <summary>True while files are being written because the server sent them, not because the player saved.</summary>
    internal static bool IsApplying => applying;

    /// <summary>Forgets which claim the files belong to, so nothing more is sent from them.</summary>
    internal void Detach()
    {
        lock (gate)
        {
            unacknowledged.Clear();
            WriteSync(new SyncState(0, sync.Files));
        }
    }

    private void WriteSync(SyncState next)
    {
        var path = Path.Combine(Profile, SyncName);
        File.WriteAllBytes(path + ".tmp", JsonSerializer.SerializeToUtf8Bytes(next, Json));
        File.Move(path + ".tmp", path, overwrite: true);
        sync = next;
    }

    /// <summary>Copies the whole town somewhere safe, in a form that can be dropped onto the game to play it offline.</summary>
    internal string Rescue(string serverName)
    {
        lock (gate)
        {
            var name = new string(serverName.Select(c => char.IsLetterOrDigit(c) || c is ' ' or '-' or '_' ? c : '_').ToArray()).Trim();
            var folder = Path.Combine(DataRoot, "runtime", "town-recovery", $"{name} {DateTime.Now.ToString("yyyy-MM-dd HH.mm.ss.fff", CultureInfo.InvariantCulture)}");
            foreach (var path in SharedFiles().Keys)
            {
                var target = Path.Combine(folder, "UserData", path.Replace('/', Path.DirectorySeparatorChar));
                Directory.CreateDirectory(Path.GetDirectoryName(target)!);
                File.Copy(Full(path), target);
            }
            return folder;
        }
    }
}

/// <summary>A family living in the town.</summary>
internal sealed record TownHousehold(int Family, int House, int VacationLot, string Name);
