using System.Security.Cryptography;
using SimsEngine.Formats;
using SimsEngine.World;

namespace SimsSDL.Client;

internal static class BuildingDiagnostics
{
    private static readonly ConditionalWeakTable<IffFile, string> FileHashes = new();

    internal static string FileHash(IffFile file) => FileHashes.GetValue(file,
        static source => Convert.ToHexStringLower(SHA256.HashData(source.Bytes.Span)));

    internal static string? CheckInstallation(string game)
    {
        var problems = new List<string>();
        foreach (var name in new[] { "walls.iff", "floors.iff", "Build.iff" })
        {
            var lookup = FloorCatalog.InspectCoreIff(game, name);
            foreach (var error in lookup.Errors.Take(5))
                AppLog.Warn($"Building file {name}: {error}");
            if (lookup.File is not { } file)
            {
                var status = lookup.Errors.Count == 0 ? "not found" : "could not load";
                AppLog.Warn($"Building file {name}: {status}, errors={lookup.Errors.Count}, searched=[{string.Join(", ", lookup.Searched)}]");
                problems.Add(name);
                continue;
            }

            var usable = name switch
            {
                "walls.iff" => file.OfType(ResourceType.Spr1).Any(),
                "floors.iff" => file.OfType(ResourceType.Spr2).Any(),
                _ => file.Find(ResourceType.Str, 0x82) is not null && file.Find(ResourceType.Str, 0x83) is not null
            };
            var summary = $"Building file {name}: source={file.Source}, bytes={file.Bytes.Length}, chunks={file.Chunks.Count}, sha256={FileHash(file)}";
            if (usable)
                AppLog.Info(summary);
            else
            {
                AppLog.Warn($"{summary}, required content missing");
                problems.Add(name);
            }
        }

        if (problems.Count == 0) return null;
        LogOtherLocations(game, problems);
        var symptom = problems.Count == 1 ? problems[0] switch
        {
            "walls.iff" => "Walls and fences may be invisible.",
            "floors.iff" => "Some floors may be invisible.",
            _ => "Some Build Mode tools may be unavailable."
        } : "Parts of buildings may be invisible.";
        var repair = game.Contains("steamapps", StringComparison.OrdinalIgnoreCase)
            ? "Verify the original game files in Steam, then restart Plumbob Engine."
            : "Repair the original game installation, then restart Plumbob Engine.";
        return $"{symptom}\nPlumbob Engine couldn’t load {string.Join(", ", problems)}.\n\n{repair}";
    }

    private static void LogOtherLocations(string game, List<string> problems)
    {
        var options = new EnumerationOptions
        {
            RecurseSubdirectories = true, MaxRecursionDepth = 5, AttributesToSkip = FileAttributes.ReparsePoint,
            IgnoreInaccessible = true
        };
        int archives = 0, hits = 0, failures = 0;
        bool Wanted(string path) => problems.Contains(Path.GetFileName(path.Replace('\\', '/')), StringComparer.OrdinalIgnoreCase);
        try
        {
            foreach (var path in Directory.EnumerateFiles(game, "*", options))
            {
                if (hits >= 12) break;
                if (Wanted(path))
                {
                    AppLog.Warn($"Building file candidate: {path}");
                    hits++;
                }
                if (!path.EndsWith(".far", StringComparison.OrdinalIgnoreCase) || archives >= 128) continue;
                archives++;
                try
                {
                    foreach (var entry in FarArchive.ReadIndex(path, 8 * 1024 * 1024).Where(e => Wanted(e.Name)).Take(12 - hits))
                    {
                        AppLog.Warn($"Building file candidate: {path}:{entry.Name}, bytes={entry.Size}");
                        hits++;
                    }
                }
                catch (Exception ex) when (ex is not OutOfMemoryException)
                {
                    if (++failures <= 3) AppLog.Warn($"Building file search skipped {path}: {ex.Message}");
                }
            }
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            AppLog.Warn($"Building file search stopped: {ex.Message}");
        }
        AppLog.Info($"Building file search: candidates={hits}, archiveIndexes={archives}, failedIndexes={failures}");
    }

    internal static void RecordLot(int neighborhood, LotScene scene)
    {
        int walls = 0, faces = 0;
        foreach (var sprite in scene.Sprites)
        {
            if (sprite.Wall is not null) faces++;
            if (sprite.ArchitectureDepth is not null || sprite.Wall is not null || sprite.Junction is not null) walls++;
        }
        var floors = scene.Meshes?.Count(m => m.Floor is not null) ?? 0;
        var missing = scene.MissingResources;
        var summary = $"Lot scene: neighborhood={neighborhood}, house={scene.House}, level={scene.SelectedLevel}, wallMode={scene.WallMode}, walls={walls}, wallFaces={faces}, floors={floors}, missingResources={missing.Count}";
        if (missing.Count == 0)
        {
            AppLog.Info(summary);
            return;
        }
        static bool BuildingFile(string s) => s.StartsWith("GameData/", StringComparison.OrdinalIgnoreCase) ||
            s.StartsWith("wall", StringComparison.Ordinal) || s.StartsWith("floor", StringComparison.Ordinal);
        var samples = missing.Where(BuildingFile).Concat(missing.Where(s => !BuildingFile(s))).Take(10);
        AppLog.Info($"{summary}, examples=[{string.Join(", ", samples)}]");
    }
}
