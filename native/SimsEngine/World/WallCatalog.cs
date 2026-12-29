using SimsEngine.Formats;

namespace SimsEngine.World;

public sealed class WallCatalog
{
    private static readonly int[] StyleOrder = [1, 2, 13, 12, 14];
    private readonly Dictionary<int, int> prices = [];

    private WallCatalog() { }

    public static WallCatalog Read(IffFile build, byte language = 1)
    {
        var catalog = new WallCatalog();
        var chunk = build.Find(ResourceType.Str, 0x81) ?? throw new InvalidDataException("Build.iff has no wall STR# 0x81");
        var strings = StringTable.Read(build, chunk).ForLanguage(language);
        for (var index = 0; index < StyleOrder.Length && index * 3 < strings.Count; index++)
            catalog.prices[StyleOrder[index]] = int.TryParse(strings[index * 3].Trim(), out var price) ? price : 0;
        return catalog;
    }

    public static WallCatalog Open(string game, byte language = 1)
    {
        var build = FloorCatalog.TryOpenCoreIff(game, "Build.iff")
            ?? throw new FileNotFoundException("Build.iff was not found", game);
        return Read(build, language);
    }

    public bool Contains(int style) => prices.ContainsKey(style);

    public IReadOnlyCollection<int> Styles => prices.Keys;

    public int Price(int style) => prices.GetValueOrDefault(style);
}
