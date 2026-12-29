namespace SimsEngine.Content;

public static class CoreGameFiles
{
    public static bool IsBuildingFile(string name) =>
        name.Equals("walls.iff", StringComparison.OrdinalIgnoreCase) ||
        name.Equals("floors.iff", StringComparison.OrdinalIgnoreCase) ||
        name.Equals("Build.iff", StringComparison.OrdinalIgnoreCase);

    public static IEnumerable<string> UiTextFiles(string game)
    {
        foreach (var relative in new[] { "GameData", "", @"GameData\Objects" })
        {
            var folder = ObjectRegistry.Resolve(game, relative);
            if (folder is null || !Directory.Exists(folder)) continue;
            foreach (var path in Directory.EnumerateFiles(folder))
                if (Path.GetFileName(path).Equals("UIText.iff", StringComparison.OrdinalIgnoreCase))
                    yield return path;
        }
    }
}
