using SimsTown;

namespace SimsSDL.Online;

/// <summary>Describes this copy of the game to a server, so nobody plays a lot full of objects their game doesn't have.</summary>
internal static class TownContentScan
{
    private static readonly (string[] Folders, string Name)[] Expansions =
    [
        (["ExpansionPack", "ExpansionPack1"], "Livin’ Large"), (["ExpansionPack2"], "House Party"), (["ExpansionPack3"], "Hot Date"), (["ExpansionPack4"], "Vacation"),
        (["ExpansionPackGOLD", "Deluxe"], "Deluxe"), (["ExpansionPack5"], "Unleashed"), (["ExpansionPack6"], "Superstar"), (["ExpansionPack7"], "Makin’ Magic"),
    ];

    // Everything in Downloads that can end up on a lot or on a Sim. Readme files and screenshots don't count.
    private static readonly HashSet<string> Kinds = new([".iff", ".far", ".wll", ".flr", ".bmp", ".tga", ".skn", ".bmf", ".cmx", ".bcf", ".cfp"], StringComparer.OrdinalIgnoreCase);

    private sealed record Known(long Size, long Modified, string Hash);

    internal static TownContent Scan(GameContent content, string dataRoot) =>
        Scan(content.Root, dataRoot, content.DisabledDownloadFolders, ClientUpdater.GetCurrentVersion().Display,
            content.Packs.Ordered.Count == 0 ? ([], "") : content.Packs.Report() is var report ? (report.Packs, report.Fingerprint) : default);

    internal static TownContent Scan(string game, string dataRoot, IReadOnlyList<string> disabledFolders, string engine, (IReadOnlyList<string> Names, string Fingerprint) packs)
    {
        var entries = Directory.EnumerateFileSystemEntries(game).Select(Path.GetFileName).ToHashSet(StringComparer.OrdinalIgnoreCase);
        var expansions = Expansions.Where(expansion => expansion.Folders.Any(folder => entries.Contains(folder) || entries.Contains(folder + ".far"))).Select(expansion => expansion.Name).ToArray();

        // Hashing a big Downloads folder takes a while, so remember it until a file changes.
        var cachePath = Path.Combine(dataRoot, "runtime", "town-content.json");
        var cache = ReadCache(cachePath);
        var next = new Dictionary<string, Known>(StringComparer.Ordinal);
        var files = new List<ContentFile>();
        foreach (var (name, path) in Downloads(game, disabledFolders))
        {
            var info = new FileInfo(path);
            var known = cache.GetValueOrDefault(path);
            if (known is null || known.Size != info.Length || known.Modified != info.LastWriteTimeUtc.Ticks)
            {
                using var stream = File.OpenRead(path);
                known = new Known(info.Length, info.LastWriteTimeUtc.Ticks, Convert.ToHexStringLower(System.Security.Cryptography.SHA256.HashData(stream))[..32]);
            }
            next[path] = known;
            files.Add(new ContentFile(name, known.Hash));
        }
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(cachePath)!);
            File.WriteAllBytes(cachePath, JsonSerializer.SerializeToUtf8Bytes(next));
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException) { }
        return new TownContent(engine, expansions, packs.Names, packs.Fingerprint, files.OrderBy(file => file.Name, StringComparer.OrdinalIgnoreCase).ToArray());
    }

    private static Dictionary<string, Known> ReadCache(string path)
    {
        try { return File.Exists(path) ? JsonSerializer.Deserialize<Dictionary<string, Known>>(File.ReadAllBytes(path)) ?? [] : []; }
        catch (Exception error) when (error is JsonException or IOException or UnauthorizedAccessException) { return []; }
    }

    private static IEnumerable<(string Name, string Path)> Downloads(string game, IReadOnlyList<string> disabledFolders)
    {
        foreach (var root in Directory.EnumerateFileSystemEntries(game))
        {
            if (Path.GetFileName(root).Equals("Downloads.far", StringComparison.OrdinalIgnoreCase) && File.Exists(root)) yield return ("Downloads.far", root);
            if (!Path.GetFileName(root).Equals("Downloads", StringComparison.OrdinalIgnoreCase) || !Directory.Exists(root)) continue;
            foreach (var path in Directory.EnumerateFiles(root, "*", SearchOption.AllDirectories))
            {
                var name = Path.GetRelativePath(root, path).Replace(Path.DirectorySeparatorChar, '/');
                if (!Kinds.Contains(Path.GetExtension(path)) || name.Split('/').Any(part => part.StartsWith('.'))) continue;
                if (name.IndexOf('/') is > 0 and var slash && disabledFolders.Contains(name[..slash], StringComparer.OrdinalIgnoreCase)) continue;
                yield return (name, path);
            }
        }
    }
}
