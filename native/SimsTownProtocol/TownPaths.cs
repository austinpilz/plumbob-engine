using System.Text.RegularExpressions;

namespace SimsTown;

public enum TownFileKind { Other, Neighborhood, House, HouseRuntime, Character, PluginState }

/// <summary>
/// Sorts the files in a town folder by what they hold. Paths use forward slashes and are relative to UserData.
/// Anything that isn't an exact match is <see cref="TownFileKind.Other"/>, which also rules out paths that leave the folder.
/// </summary>
public static partial class TownPaths
{
    public const string Neighborhood = "Neighborhood.iff";

    public static string House(int number) => $"Houses/House{number:D2}.iff";
    public static string HouseRuntime(int number) => House(number) + ".runtime.json";

    public static (TownFileKind Kind, int House) Classify(string path)
    {
        if (path == Neighborhood) return (TownFileKind.Neighborhood, 0);
        if (HousePattern().Match(path) is { Success: true } house)
            return (house.Groups[2].Success ? TownFileKind.HouseRuntime : TownFileKind.House, int.Parse(house.Groups[1].ValueSpan));
        if (CharacterPattern().IsMatch(path)) return (TownFileKind.Character, 0);
        if (PluginPattern().IsMatch(path)) return (TownFileKind.PluginState, 0);
        return (TownFileKind.Other, 0);
    }

    /// <summary>The files a server keeps and sends. Exports, caches and leftovers from other tools stay where they are.</summary>
    public static bool IsShared(string path) => Classify(path).Kind != TownFileKind.Other || SceneryPattern().IsMatch(path);

    [GeneratedRegex(@"\AHouses/House([0-9]{2})\.iff(\.runtime\.json)?\z", RegexOptions.CultureInvariant)]
    private static partial Regex HousePattern();

    [GeneratedRegex(@"\ACharacters/[A-Za-z0-9_][A-Za-z0-9_ \-]{0,63}\.iff\z", RegexOptions.CultureInvariant)]
    private static partial Regex CharacterPattern();

    [GeneratedRegex(@"\APluginState/[A-Za-z0-9_][A-Za-z0-9_\-]*(\.[A-Za-z0-9_\-]+)*\.json\z", RegexOptions.CultureInvariant)]
    private static partial Regex PluginPattern();

    // Read-only parts of a town: zoning, street names, lot descriptions and custom map art. Other bitmaps and the
    // tutorial family are left out because they come from the game itself, which every player already owns.
    [GeneratedRegex(@"\A(?:(?:LotZoning|LotLocations|StreetNames|Desc|NeighborhoodDesc|Houses/[A-Za-z0-9_ \-]{1,64})\.iff|(?:Town|Lots)\.json|Map/[A-Za-z0-9_ \-]{1,64}\.bmp)\z", RegexOptions.CultureInvariant)]
    private static partial Regex SceneryPattern();
}
