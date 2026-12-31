namespace SimsTown.Server;

/// <summary>Works out what a player has to change before they can join, in words they can act on.</summary>
public static class ContentCheck
{
    private const int MostListed = 20;

    public static IReadOnlyList<string> Differences(TownContent town, TownContent player)
    {
        var found = new List<string>();
        if (town.Engine != player.Engine) found.Add($"The server needs Plumbob Engine {town.Engine}. You have {player.Engine}.");
        found.AddRange(town.Expansions.Except(player.Expansions, StringComparer.OrdinalIgnoreCase).Select(name => $"Missing: {name}"));
        found.AddRange(player.Expansions.Except(town.Expansions, StringComparer.OrdinalIgnoreCase).Select(name => $"Not on the server: {name}"));
        var packs = found.Count;
        found.AddRange(town.Packs.Except(player.Packs).Select(name => $"Turn on this pack: {name}"));
        found.AddRange(player.Packs.Except(town.Packs).Select(name => $"Turn off this pack: {name}"));
        if (found.Count == packs && town.PackFingerprint != player.PackFingerprint)
            found.Add("Your packs have the right names, but their files or load order are different.");

        var needed = ByName(town.Files);
        var have = ByName(player.Files);
        found.AddRange(needed.Keys.Where(name => !have.ContainsKey(name)).Order(StringComparer.OrdinalIgnoreCase).Select(name => $"Missing from Downloads: {name}"));
        found.AddRange(needed.Where(file => have.TryGetValue(file.Key, out var hash) && hash != file.Value).Select(file => $"Different version in Downloads: {file.Key}"));
        found.AddRange(have.Keys.Where(name => !needed.ContainsKey(name)).Order(StringComparer.OrdinalIgnoreCase).Select(name => $"Not on the server, in Downloads: {name}"));
        return found.Count <= MostListed ? found : [.. found.Take(MostListed), $"…and {found.Count - MostListed} more"];
    }

    private static Dictionary<string, string> ByName(IReadOnlyList<ContentFile> files)
    {
        var result = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        foreach (var file in files) result[file.Name] = file.Hash;
        return result;
    }
}
