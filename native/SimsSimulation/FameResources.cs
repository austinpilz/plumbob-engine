using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed record FameResources(FameTuning Tuning, IReadOnlyList<string> Titles)
{
    internal static IffFile? Open(string game)
    {
        var folder = Path.Combine(game, "GameData");
        if (!Directory.Exists(folder)) return null;
        var path = Path.Combine(folder, "fame.iff");
        if (!File.Exists(path))
            path = Directory.EnumerateFiles(folder).FirstOrDefault(candidate =>
                Path.GetFileName(candidate).Equals("fame.iff", StringComparison.OrdinalIgnoreCase));
        return path is null ? null : IffFile.Open(path);
    }

    internal static FameResources Load(string game, byte language)
    {
        if (Open(game) is not { } file)
            return new(new FameTuning(FamePromotionChecks.DefaultFameStarThresholds,
                FamePromotionChecks.DefaultFameFriendThresholds, FamePromotionChecks.DefaultFameSkillThresholds), []);

        var chunk = file.Find(ResourceType.Str, 1)
            ?? throw new InvalidDataException("fame.iff is missing STR# 1 fame titles");
        return new(FameTuning.Read(file), StringTable.Read(file, chunk).ForLanguage(language));
    }
}
