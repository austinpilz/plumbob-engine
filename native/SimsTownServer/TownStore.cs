using System.Globalization;
using System.Security.Cryptography;
using System.Text.Json;
using Microsoft.Extensions.Logging;
using SimsEngine.Formats;
using SimsSimulation;
using SimsTown.Server.Merging;

namespace SimsTown.Server;

/// <summary>Thrown for anything a client did that the server won't accept. The message is safe to show them.</summary>
public sealed class TownRefusal(string code, string message) : Exception(message)
{
    public string Code { get; } = code;
}

/// <summary>
/// The master copy of the town, who is playing what, and every rule about changing either.
/// One lock covers all of it, so claims and saves happen strictly one after another. Every change goes to disk in a
/// single crash-safe commit before anyone hears about it.
/// </summary>
public sealed class TownStore
{
    private const int CatalogSlots = 512;
    private const int BlockSize = 32;
    private const int MinimumFreeSlots = 16;
    private static readonly TimeSpan LapsedClaimsKept = TimeSpan.FromDays(30);
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    private readonly Lock gate = new();
    private readonly TownOptions options;
    private readonly TimeProvider clock;
    private readonly ILogger log;
    private readonly string root, userData, statePath, claimsFolder, pluginsFolder, backupsFolder;
    private readonly Dictionary<string, (DateTime Stamp, long Size, string Hash)> hashes = [];
    private TownState state = new();

    /// <summary>Raised outside the lock after the claims, or the town itself, have changed.</summary>
    public event Action? Changed;

    public TownStore(TownOptions options, ILogger<TownStore> log, TimeProvider? clock = null)
    {
        this.options = options;
        this.log = log;
        this.clock = clock ?? TimeProvider.System;
        root = Path.GetFullPath(options.DataFolder);
        userData = Path.Combine(root, "UserData");
        statePath = Path.Combine(root, "state.json");
        claimsFolder = Path.Combine(root, "claims");
        pluginsFolder = Path.Combine(root, "plugins");
        backupsFolder = Path.Combine(root, "backups");
        Open();
    }

    public string ServerId => state.ServerId;
    public long TownVersion { get { lock (gate) return state.TownVersion; } }

    // Opening

    private void Open()
    {
        Directory.CreateDirectory(root);
        if (AtomicSaveCommitter.RecoverIfNeeded(root, sweepStaleTemps: true))
            log.LogWarning("The server stopped in the middle of a save. The town was put back to how it was before that save.");
        if (!File.Exists(FullPath(TownPaths.Neighborhood)))
            throw new FileNotFoundException(
                $"There's no town yet. Copy the UserData folder of the neighborhood you want to share to {userData}, so that {FullPath(TownPaths.Neighborhood)} exists. " +
                "It's in Plumbob's runtime/profiles/player folder. Open that neighborhood in Plumbob once with every expansion installed before you copy it.");
        var town = ReadTown();
        var (_, roster) = TownMerge.ReadRoster(town, "The town");
        if (File.Exists(statePath))
        {
            state = JsonSerializer.Deserialize<TownState>(File.ReadAllBytes(statePath), Json) ?? throw new InvalidDataException($"{statePath} is empty.");
            foreach (var claim in state.Claims) claim.AwaySince ??= clock.GetUtcNow();
        }
        else
        {
            state.ServerId = RandomNumberGenerator.GetHexString(16, lowercase: true);
            // Character files are named after neighbor ids, so reserved ids also have to clear every file that's already there.
            var highestFile = Directory.Exists(FullPath("Characters"))
                ? Directory.EnumerateFiles(FullPath("Characters")).Select(FileNumber).DefaultIfEmpty().Max() : 0;
            var highest = roster.Entries.Select(sim => Math.Max(sim.Slot + 1, sim.NeighborId)).Append(roster.SlotCount).Append(highestFile).Max();
            state.CatalogFirst = (highest / BlockSize + 1) * BlockSize;
            state.CatalogCount = CatalogSlots;
            state.NextSlot = state.CatalogFirst + CatalogSlots;
            if (state.NextSlot + 100 * BlockSize >= short.MaxValue) throw new InvalidDataException("This town has too many Sims to share.");
        }
        Commit([], []);
        if (state.LastBackup == default) BackUp("first");
        log.LogInformation("Town ready: {Families} households, version {Version}.", TownMerge.ReadFamilies(town).Values.Count(family => family.HouseNumber > 0), state.TownVersion);
    }

    private static int FileNumber(string path)
    {
        var name = Path.GetFileNameWithoutExtension(path);
        return name.StartsWith("User", StringComparison.OrdinalIgnoreCase) && int.TryParse(name.AsSpan(4), NumberStyles.None, CultureInfo.InvariantCulture, out var number)
            && number < short.MaxValue ? number : 0;
    }

    private string FullPath(string relative) => Path.Combine(userData, relative.Replace('/', Path.DirectorySeparatorChar));
    private string BasePath(long claim) => Path.Combine(claimsFolder, claim.ToString(CultureInfo.InvariantCulture) + ".iff");
    private string PluginPath(int family, string relative) => Path.Combine(pluginsFolder, family.ToString(CultureInfo.InvariantCulture), Path.GetFileName(relative));
    private IffFile ReadTown() => IffFile.Open(FullPath(TownPaths.Neighborhood));

    private void Commit(List<AtomicSaveCommitter.StagedWrite> writes, IReadOnlyList<string> deletes)
    {
        writes.Add(new(statePath, JsonSerializer.SerializeToUtf8Bytes(state, Json)));
        AtomicSaveCommitter.Commit(root, writes, deletes);
    }

    /// <summary>Runs a change and saves it. If either fails, the remembered state goes back to what's on disk.</summary>
    private T Change<T>(Func<List<AtomicSaveCommitter.StagedWrite>, List<string>, T> change, bool announce = true)
    {
        T result;
        lock (gate)
        {
            var writes = new List<AtomicSaveCommitter.StagedWrite>();
            var deletes = new List<string>();
            try
            {
                result = change(writes, deletes);
                Commit(writes, deletes);
            }
            catch
            {
                state = JsonSerializer.Deserialize<TownState>(File.ReadAllBytes(statePath), Json)!;
                throw;
            }
        }
        if (announce) Changed?.Invoke();
        return result;
    }

    // Players

    public (string Id, string Token) AddPlayer(string name) => Change((_, _) =>
    {
        var id = RandomNumberGenerator.GetHexString(12, lowercase: true);
        var token = Convert.ToHexStringLower(RandomNumberGenerator.GetBytes(32));
        state.Players[id] = new PlayerRecord { Name = name, TokenHash = HashToken(token), LastSeen = clock.GetUtcNow() };
        return (id, token);
    }, announce: false);

    // Tokens are 256 random bits, so a plain hash is enough. There's nothing to guess.
    private static string HashToken(string token) => FileBundle.Hash(System.Text.Encoding.UTF8.GetBytes(token));

    public string? FindPlayer(string? token)
    {
        if (string.IsNullOrEmpty(token) || token.Length > 256) return null;
        var hash = HashToken(token);
        lock (gate)
            return state.Players.Where(player => player.Value.TokenHash == hash).Select(player => player.Key).FirstOrDefault();
    }

    public PlayerRecord Player(string id)
    {
        lock (gate)
            return state.Players.GetValueOrDefault(id) is { } player
                ? new PlayerRecord { Name = player.Name, Banned = player.Banned, Muted = player.Muted, LastSeen = player.LastSeen } : new PlayerRecord();
    }

    public IReadOnlyDictionary<string, PlayerRecord> Players() { lock (gate) return state.Players.Keys.ToDictionary(id => id, Player); }

    public bool NameTaken(string name, string? except) { lock (gate) return state.Players.Any(player => player.Key != except && player.Value.Name.Equals(name, StringComparison.OrdinalIgnoreCase)); }

    public void UpdatePlayer(string id, Action<PlayerRecord> update) => Change((_, _) =>
    {
        if (state.Players.TryGetValue(id, out var player)) update(player);
        return true;
    });

    public void ForgetPlayer(string id) => Change((writes, deletes) =>
    {
        foreach (var claim in state.Claims.Where(claim => claim.PlayerId == id).ToArray()) End(claim, writes, deletes);
        return state.Players.Remove(id);
    });

    // Content

    /// <summary>
    /// Compares a player's game with the town's. The first player to join sets which expansions, packs and downloads
    /// everyone else needs. The engine version is always the server's own, so updating both sides is enough.
    /// </summary>
    public IReadOnlyList<string> CompareContent(TownContent content)
    {
        lock (gate)
        {
            var expected = (state.Content ?? content) with { Engine = Hosting.TownHost.EngineVersion };
            if (state.Content is not null || expected.Engine != content.Engine) return ContentCheck.Differences(expected, content);
        }
        Change((_, _) => state.Content ??= content, announce: false);
        log.LogInformation("Recorded the game version, expansions, packs and {Count} custom files everyone will need.", content.Files.Count);
        return [];
    }

    public TownContent? Content { get { lock (gate) return state.Content; } }
    public void ResetContent() => Change((_, _) => { state.Content = null; return true; }, announce: false);

    // Claims

    private IEnumerable<ClaimRecord> Live => state.Claims.Where(claim => !claim.Lapsed);

    public IReadOnlyList<TownClaim> Claims()
    {
        lock (gate)
            return Live.Select(claim => new TownClaim(claim.Family, claim.Lots, claim.PlayerId,
                state.Players.GetValueOrDefault(claim.PlayerId)?.Name ?? "Someone", claim.AwaySince is not null)).ToArray();
    }

    public ClaimReply Claim(string requestId, string playerId, int family)
    {
        try
        {
            return Change((writes, deletes) =>
            {
                if (Live.FirstOrDefault(claim => claim.PlayerId == playerId) is { } mine)
                    return mine.Family == family ? Reply(requestId, mine) : throw new TownRefusal("busy", "You’re already playing another household.");
                if (Live.FirstOrDefault(claim => claim.Family == family) is { } taken)
                    throw new TownRefusal("taken", $"{state.Players.GetValueOrDefault(taken.PlayerId)?.Name ?? "Someone"} is playing this household.");
                var town = ReadTown();
                if (family is <= 0 or > ushort.MaxValue || TownMerge.ReadFamilies(town).GetValueOrDefault((ushort)family) is not { HouseNumber: > 0, Members.Count: > 0 } household ||
                    !File.Exists(FullPath(TownPaths.House(household.HouseNumber))))
                    throw new TownRefusal("missing", "That household can’t be played.");
                if (Live.Any(claim => claim.Lots.Contains(household.HouseNumber) || household.Field0x13C != 0 && claim.Lots.Contains(household.Field0x13C)))
                    throw new TownRefusal("taken", "Someone is playing on this household’s lot.");

                // Whoever's claim lapsed here can no longer hand in their save without undoing this one.
                foreach (var lapsed in state.Claims.Where(claim => claim.Family == family || claim.PlayerId == playerId).ToArray()) Forget(lapsed, deletes);
                var claim = new ClaimRecord
                {
                    Number = ++state.LastClaim, Family = (ushort)family, House = household.HouseNumber, VacationLot = household.Field0x13C, PlayerId = playerId,
                };
                state.Claims.Add(claim);
                writes.Add(new(BasePath(claim.Number), StartingPoint(claim, town).Bytes));
                return Reply(requestId, claim);
            });
        }
        catch (TownRefusal refusal)
        {
            return new ClaimReply(requestId, false, 0, family, 0, [], refusal.Message);
        }
    }

    private static ClaimReply Reply(string requestId, ClaimRecord claim) => new(requestId, true, claim.Number, claim.Family, claim.House, claim.Lots);

    public ClaimReply ClaimLot(string requestId, string playerId, long number, int lot)
    {
        try
        {
            return Change((_, _) =>
            {
                var claim = Owned(playerId, number);
                if (lot is < 40 or > 49) throw new TownRefusal("missing", "That isn’t a vacation lot.");
                if (claim.VacationLot != lot)
                {
                    if (Live.Any(other => other != claim && other.Lots.Contains(lot)) ||
                        TownMerge.ReadFamilies(ReadTown()).Any(family => family.Key != claim.Family && family.Value.Field0x13C == lot))
                        throw new TownRefusal("taken", "Another household is staying there. Choose a different vacation spot.");
                    claim.VacationLot = lot;
                }
                return Reply(requestId, claim);
            });
        }
        catch (TownRefusal refusal)
        {
            return new ClaimReply(requestId, false, number, 0, 0, [], refusal.Message);
        }
    }

    public ClaimReply Release(string requestId, string playerId, long number)
    {
        try
        {
            return Change((writes, deletes) =>
            {
                var claim = Owned(playerId, number);
                End(claim, writes, deletes);
                return Reply(requestId, claim);
            });
        }
        catch (TownRefusal refusal)
        {
            return new ClaimReply(requestId, false, number, 0, 0, [], refusal.Message);
        }
    }

    /// <summary>Frees a household on the owner's orders.</summary>
    public bool ReleaseFamily(int family) => Change((writes, deletes) =>
    {
        var claims = state.Claims.Where(claim => claim.Family == family).ToArray();
        foreach (var claim in claims) End(claim, writes, deletes);
        return claims.Length > 0;
    });

    private ClaimRecord Owned(string playerId, long number) =>
        Live.FirstOrDefault(claim => claim.Number == number && claim.PlayerId == playerId)
        ?? throw new TownRefusal(SaveRefused.ClaimLost, "This household is no longer reserved for you.");

    // Ends a claim for good and lets in whatever was waiting for its Sims.
    private void End(ClaimRecord claim, List<AtomicSaveCommitter.StagedWrite> writes, List<string> deletes)
    {
        if (!claim.Lapsed) ApplyHeld(claim.Family, writes);
        Forget(claim, deletes);
    }

    private void Forget(ClaimRecord claim, List<string> deletes)
    {
        state.Claims.Remove(claim);
        deletes.Add(BasePath(claim.Number));
    }

    private void ApplyHeld(ushort family, List<AtomicSaveCommitter.StagedWrite> writes)
    {
        var due = state.Held.Where(change => change.Family == family).ToArray();
        if (due.Length == 0) return;
        state.Held.RemoveAll(change => change.Family == family);
        var town = ReadTown();
        var next = TownMerge.ApplyHeld(town, due);
        if (ReferenceEquals(next, town)) return;
        writes.Add(new(FullPath(TownPaths.Neighborhood), next.Bytes));
        state.TownVersion++;
    }

    /// <summary>Marks a returning player's claim as active again. Returns it so the client knows which save it can still send.</summary>
    public ClaimReply? PlayerArrived(string playerId) => Change((_, _) =>
    {
        if (state.Players.TryGetValue(playerId, out var player)) player.LastSeen = clock.GetUtcNow();
        if (state.Claims.FirstOrDefault(claim => claim.PlayerId == playerId) is not { } claim) return null;
        if (claim.Lapsed && Live.Any(other => other.Lots.Intersect(claim.Lots).Any())) return null;
        claim.Lapsed = false;
        claim.AwaySince = null;
        return Reply("", claim);
    });

    public void PlayerLeft(string playerId) => Change((_, _) =>
    {
        foreach (var claim in Live.Where(claim => claim.PlayerId == playerId)) claim.AwaySince ??= clock.GetUtcNow();
        if (state.Players.TryGetValue(playerId, out var player)) player.LastSeen = clock.GetUtcNow();
        return true;
    });

    /// <summary>Frees households whose players have been gone too long. Returns their player ids.</summary>
    public IReadOnlyList<string> ExpireClaims()
    {
        var now = clock.GetUtcNow();
        bool Expired(ClaimRecord claim) => !claim.Lapsed && claim.AwaySince is { } since && now - since >= TimeSpan.FromMinutes(options.ReconnectMinutes);
        bool Forgotten(ClaimRecord claim) => claim.Lapsed && claim.AwaySince is { } since && now - since >= LapsedClaimsKept;
        lock (gate)
            if (!state.Claims.Any(claim => Expired(claim) || Forgotten(claim))) return [];
        return Change((writes, deletes) =>
        {
            foreach (var claim in state.Claims.Where(Forgotten).ToArray()) Forget(claim, deletes);
            var expired = state.Claims.Where(Expired).ToArray();
            foreach (var claim in expired)
            {
                claim.Lapsed = true;
                // Several households can run out at once, and each builds on the file the last one staged.
                if (writes.Count > 0) { Commit(writes, deletes); writes.Clear(); deletes.Clear(); }
                ApplyHeld(claim.Family, writes);
            }
            return expired.Select(claim => claim.PlayerId).ToArray();
        });
    }

    // Reserved neighbor slots

    private IffFile StartingPoint(ClaimRecord claim, IffFile town) =>
        town.WithAddedOrReplacedChunk(TownSlots.ChunkType, TownSlots.ChunkId, new TownSlots(state.CatalogFirst, state.CatalogCount, FreeSlots(claim.Family)).Write());

    private int[] FreeSlots(int family)
    {
        if (!state.SlotBlocks.TryGetValue(family, out var blocks)) state.SlotBlocks[family] = blocks = [];
        int[] Free() => blocks.SelectMany(first => Enumerable.Range(first, BlockSize)).Where(slot => !state.UsedSlots.Contains(slot)).ToArray();
        while (Free().Length < MinimumFreeSlots)
        {
            if (state.NextSlot + BlockSize >= short.MaxValue) throw new TownRefusal("full", "The town has run out of room for new Sims.");
            blocks.Add(state.NextSlot);
            state.NextSlot += BlockSize;
        }
        return Free();
    }

    private bool IsReserved(int family, int slot) =>
        state.SlotBlocks.TryGetValue(family, out var blocks) && blocks.Any(first => slot >= first && slot < first + BlockSize);

    // Downloads

    public TownManifest Manifest(string playerId, long? claimNumber)
    {
        lock (gate)
        {
            var claim = claimNumber is { } number ? Owned(playerId, number) : null;
            // Until the first save, the player may as well start from the town as it is now.
            if (claim is { Saved: false }) Commit([new(BasePath(claim.Number), StartingPoint(claim, ReadTown()).Bytes)], []);
            var files = new List<TownFile>();
            foreach (var (path, full) in Shared(claim))
            {
                var info = new FileInfo(full);
                files.Add(new TownFile(path, info.Length, HashOf(full, info)));
            }
            return new TownManifest(state.TownVersion, files);
        }
    }

    public (long Version, byte[] Body) Download(string playerId, long? claimNumber, IReadOnlyList<string> paths)
    {
        lock (gate)
        {
            var claim = claimNumber is { } number ? Owned(playerId, number) : null;
            var shared = Shared(claim);
            var files = new Dictionary<string, byte[]>();
            foreach (var path in paths.Take(TownProtocol.MaxSaveFiles))
                if (shared.TryGetValue(path, out var full)) files[path] = File.ReadAllBytes(full);
            return (state.TownVersion, new FileBundle(files, []).Write());
        }
    }

    // Maps each shared path to the file that answers for it. A household has its own copy of what packs remember.
    private Dictionary<string, string> Shared(ClaimRecord? claim)
    {
        var files = new Dictionary<string, string>();
        foreach (var full in Directory.EnumerateFiles(userData, "*", new EnumerationOptions { RecurseSubdirectories = true, AttributesToSkip = FileAttributes.ReparsePoint }))
        {
            var path = Path.GetRelativePath(userData, full).Replace(Path.DirectorySeparatorChar, '/');
            if (TownPaths.IsShared(path)) files[path] = full;
        }
        if (claim is null) return files;
        files[TownPaths.Neighborhood] = BasePath(claim.Number);
        var own = Path.Combine(pluginsFolder, claim.Family.ToString(CultureInfo.InvariantCulture));
        if (Directory.Exists(own))
            foreach (var full in Directory.EnumerateFiles(own)) files["PluginState/" + Path.GetFileName(full)] = full;
        return files;
    }

    private string HashOf(string full, FileInfo info)
    {
        if (hashes.TryGetValue(full, out var known) && known.Stamp == info.LastWriteTimeUtc && known.Size == info.Length) return known.Hash;
        var hash = FileBundle.Hash(File.ReadAllBytes(full));
        hashes[full] = (info.LastWriteTimeUtc, info.Length, hash);
        return hash;
    }

    // Saves

    public SaveAccepted Save(string playerId, long claimNumber, string saveId, ReadOnlyMemory<byte> body)
    {
        FileBundle bundle;
        try { bundle = FileBundle.Read(body); }
        catch (InvalidDataException error) { throw new TownRefusal(SaveRefused.Invalid, error.Message); }
        try
        {
            var accepted = Change((writes, deletes) => Merge(playerId, claimNumber, saveId, bundle, writes, deletes));
            BackUpIfDue();
            return accepted;
        }
        catch (MergeRefusedException error)
        {
            throw new TownRefusal(error.CanRetry ? SaveRefused.Waiting : SaveRefused.Invalid, error.Message);
        }
        catch (Exception error) when (error is InvalidDataException or ResourceFormatException or ArgumentException or OverflowException or
            IndexOutOfRangeException or FormatException or JsonException or KeyNotFoundException or EndOfStreamException)
        {
            log.LogWarning("Turned down a save for claim {Claim}: {Reason}", claimNumber, error.Message);
            throw new TownRefusal(SaveRefused.Invalid, "The server couldn’t read this save.");
        }
    }

    private SaveAccepted Merge(string playerId, long claimNumber, string saveId, FileBundle bundle,
        List<AtomicSaveCommitter.StagedWrite> writes, List<string> deletes)
    {
        var claim = Owned(playerId, claimNumber);
        if (claim.LastSaveId == saveId) return new SaveAccepted(state.TownVersion, []);
        if (!bundle.Files.TryGetValue(TownPaths.Neighborhood, out var saved)) throw new InvalidDataException("The save has no Neighborhood.iff.");

        var output = TownMerge.Merge(new MergeInput(ReadTown(), IffFile.Open(BasePath(claim.Number)), new IffFile(saved, "the save"), claim.Family, claim.VacationLot,
            Live.Where(other => other != claim).Select(other => other.Family).ToHashSet(),
            slot => IsReserved(claim.Family, slot), slot => slot >= state.CatalogFirst && slot < state.CatalogFirst + state.CatalogCount));

        var skipped = new List<string>();
        var characters = CharacterFiles();
        writes.Add(new(FullPath(TownPaths.Neighborhood), output.Town.Bytes));
        foreach (var (path, data) in bundle.Files)
        {
            var (kind, house) = TownPaths.Classify(path);
            switch (kind)
            {
                case TownFileKind.Neighborhood:
                    break;
                case TownFileKind.House when claim.Lots.Contains(house):
                    CheckLot(new IffFile(data, path));
                    writes.Add(new(FullPath(path), data));
                    break;
                case TownFileKind.HouseRuntime when claim.Lots.Contains(house):
                    using (var runtime = JsonDocument.Parse(data))
                        if (runtime.RootElement.ValueKind != JsonValueKind.Object) throw new InvalidDataException($"{path} isn't valid.");
                    writes.Add(new(FullPath(path), data));
                    break;
                case TownFileKind.Character when CharacterGuid(new IffFile(data, path)) is var guid && output.OwnSims.Contains(guid):
                    if (characters.TryGetValue(guid, out var existing))
                    {
                        writes.Add(new(existing, data));
                        break;
                    }
                    if (File.Exists(FullPath(path)) || characters.Values.Any(other => Path.GetFileName(other).Equals(Path.GetFileName(path), StringComparison.OrdinalIgnoreCase)))
                        throw new InvalidDataException($"{path} already belongs to another Sim.");
                    writes.Add(new(FullPath(path), data));
                    break;
                case TownFileKind.PluginState:
                    using (JsonDocument.Parse(data)) { }
                    writes.Add(new(PluginPath(claim.Family, path), data));
                    break;
                default:
                    skipped.Add(path);
                    break;
            }
        }
        foreach (var guid in output.RemovedSims)
            if (characters.TryGetValue(guid, out var file)) deletes.Add(file);

        foreach (var sim in TownMerge.ReadRoster(output.Town, "The town").Roster.Entries)
            if (IsReserved(claim.Family, sim.NeighborId - 1)) state.UsedSlots.Add(sim.NeighborId - 1);
        state.Held.AddRange(output.Held);
        state.TownVersion++;
        claim.Saved = true;
        claim.LastSaveId = saveId;
        writes.Add(new(BasePath(claim.Number), saved));
        foreach (var note in output.Notes) log.LogInformation("Claim {Claim}: {Note}", claim.Number, note);
        if (skipped.Count > 0) log.LogInformation("Claim {Claim}: left out {Files}.", claim.Number, string.Join(", ", skipped));
        return new SaveAccepted(state.TownVersion, skipped);
    }

    // The objects themselves can't be checked without the game's own files, only that the lot is whole enough to open.
    private static void CheckLot(IffFile lot)
    {
        var types = lot.OfType(ResourceType.Parse("objt")).FirstOrDefault() ?? throw new InvalidDataException($"{lot.Source} has no object list.");
        _ = ObjectTypeTable.Read(lot, types);
        if (!lot.OfType(ResourceType.Parse("ObjM")).Any() && !lot.OfType(ResourceType.Parse("OBJM")).Any()) throw new InvalidDataException($"{lot.Source} has no objects.");
        if (lot.Find(ResourceType.Parse("SIMI"), 1) is { } simulation) _ = SimulationState.Read(lot, simulation);
    }

    private static uint CharacterGuid(IffFile file) =>
        file.OfType(ResourceType.Objd).FirstOrDefault() is { } chunk && Objd.Read(file, chunk).Guid is var guid and not 0
            ? guid : throw new InvalidDataException($"{file.Source} doesn't describe a Sim.");

    private Dictionary<uint, string> CharacterFiles()
    {
        var files = new Dictionary<uint, string>();
        if (!Directory.Exists(FullPath("Characters"))) return files;
        foreach (var path in Directory.EnumerateFiles(FullPath("Characters"), "*.iff").Order(StringComparer.Ordinal))
        {
            try { files.TryAdd(CharacterGuid(IffFile.Open(path)), path); }
            catch (Exception error) when (error is InvalidDataException or ResourceFormatException) { log.LogWarning("Couldn't read {File}.", Path.GetFileName(path)); }
        }
        return files;
    }

    // Backups

    public IReadOnlyList<string> Backups() =>
        Directory.Exists(backupsFolder)
            ? Directory.EnumerateDirectories(backupsFolder).Select(path => Path.GetFileName(path)!).Where(name => !name.StartsWith('.')).Order(StringComparer.Ordinal).ToArray() : [];

    private void BackUpIfDue()
    {
        lock (gate)
            if (clock.GetUtcNow() - state.LastBackup < TimeSpan.FromMinutes(options.BackupMinutes)) return;
        // The save is already safe. A full disk shouldn't make it look like it failed.
        try { BackUp(); }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException) { log.LogError("Couldn't back up the town: {Reason}", error.Message); }
    }

    public string BackUp(string? label = null)
    {
        lock (gate)
        {
            var now = clock.GetUtcNow();
            var name = now.ToString("yyyyMMdd-HHmmss-fff", CultureInfo.InvariantCulture) + (label is null ? "" : "-" + label);
            var staging = Path.Combine(backupsFolder, "." + name);
            foreach (var (path, full) in Shared(null)) Copy(full, Path.Combine(staging, "UserData", path));
            if (Directory.Exists(pluginsFolder))
                foreach (var full in Directory.EnumerateFiles(pluginsFolder, "*", SearchOption.AllDirectories)) Copy(full, Path.Combine(staging, "plugins", Path.GetRelativePath(pluginsFolder, full)));
            Directory.Move(staging, Path.Combine(backupsFolder, name));
            state.LastBackup = now;
            Commit([], []);
            foreach (var old in Backups().SkipLast(options.BackupsKept)) Directory.Delete(Path.Combine(backupsFolder, old), recursive: true);
            return name;
        }

        static void Copy(string from, string to)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(to)!);
            File.Copy(from, to);
        }
    }

    /// <summary>Puts the whole town back to a backup. Every claim ends, so players keep unsent saves as recovery copies.</summary>
    public string Restore(string name)
    {
        if (!Backups().Contains(name)) throw new TownRefusal("missing", $"There’s no backup called {name}.");
        var safety = BackUp("before-restore");
        Change((writes, deletes) =>
        {
            void Replace(string from, string to, IEnumerable<string> existing)
            {
                var kept = new HashSet<string>(StringComparer.Ordinal);
                if (Directory.Exists(from))
                    foreach (var file in Directory.EnumerateFiles(from, "*", SearchOption.AllDirectories))
                    {
                        var target = Path.Combine(to, Path.GetRelativePath(from, file));
                        kept.Add(target);
                        writes.Add(new(target, File.ReadAllBytes(file)));
                    }
                deletes.AddRange(existing.Where(file => !kept.Contains(file)));
            }
            var folder = Path.Combine(backupsFolder, name);
            Replace(Path.Combine(folder, "UserData"), userData, Shared(null).Values);
            Replace(Path.Combine(folder, "plugins"), pluginsFolder, Directory.Exists(pluginsFolder) ? Directory.GetFiles(pluginsFolder, "*", SearchOption.AllDirectories) : []);
            foreach (var claim in state.Claims.ToArray()) Forget(claim, deletes);
            state.Held.Clear();
            state.TownVersion++;
            return true;
        });
        return safety;
    }
}
