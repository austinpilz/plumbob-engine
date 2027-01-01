using System.Text;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed record LotVenue(string Name, string Program)
{
    internal const int NameLimit = 32;
    internal const int OpenHour = 18, CloseHour = 4;
    internal static readonly ResourceType Chunk = ResourceType.Parse("PVNU");
    private static readonly UTF8Encoding Utf8 = new(false, true);
    internal sealed record Theme(string Id, string Title, string Genre, string Audience, PersonData Interest, PersonData Trait, short Station);
    internal static readonly Theme[] Nights =
    [
        new("disco", "Disco Fever", "Disco", "Party lovers and social butterflies", PersonData.IPartiesHotDate, PersonData.OutgoingFriendlyPersonality, 7),
        new("techno", "Techno Night", "Techno", "Music fans and energetic Sims", PersonData.IMusic, PersonData.ActivePlayfulPersonality, 6),
        new("country", "Country Dance", "Country Dance", "Playful, outdoorsy Sims", PersonData.IOutdoors, PersonData.PlayfulSmartPersonality, 4),
        new("latin", "Latin Night", "Latin", "Hopeless romantics", PersonData.IRomanceHotDate, PersonData.OutgoingFriendlyPersonality, 0),
        new("beach", "Beach Party", "Beach", "Globetrotters and fitness buffs", PersonData.ITravelToys, PersonData.ActivePlayfulPersonality, 8)
    ];

    internal static bool Supports(int house, bool community) =>
        house is >= 21 and <= 33 || community && house is > 0 and < 20 or >= 50 and <= 80;

    internal static bool Open(int hour) => hour is >= OpenHour or < CloseHour;

    internal Theme Tonight(int day, int hour) => Nights.FirstOrDefault(n => n.Id == Program)
        ?? Nights[((day % Nights.Length) + Nights.Length - (hour < CloseHour ? 1 : 0)) % Nights.Length];

    internal string Title(int house) => Name.Length > 0 ? Name : $"Club {house}";
    internal string Listing => Name == "The Velvet Palm"
        ? "Management recommends the garden for quiet conversation. The neighbors recommend another neighborhood."
        : $"Nightclub   •   6 PM to 4 AM\n{Nights.FirstOrDefault(n => n.Id == Program)?.Title ?? "A different theme every night"}";

    internal static LotVenue Create(string name, string program)
    {
        if (name.Any(char.IsControl)) throw new ArgumentException("Please enter a club name on one line.");
        name = name.Trim();
        if (name.Length > NameLimit)
            throw new ArgumentException($"Club names can have up to {NameLimit} letters.");
        if (program != "rotate" && !Nights.Any(n => n.Id == program))
            throw new ArgumentException("Choose a theme for this nightclub.");
        return new(name, program);
    }

    internal static LotVenue? Read(IffFile file)
    {
        if (file.Find(Chunk, 1) is not { } entry) return null;
        var data = entry.Data.Span;
        if (data.Length is < 3 or > (3 + NameLimit * 3) || data[0] != 1 || data[1] != 1 || data[2] > Nights.Length) return null;
        try
        {
            return Create(Utf8.GetString(data[3..]), data[2] == 0 ? "rotate" : Nights[data[2] - 1].Id);
        }
        catch (ArgumentException) { return null; }
    }

    internal static IffFile Write(IffFile file, LotVenue? club)
    {
        if (club == null) return file.Find(Chunk, 1) != null ? file.WithoutChunk(Chunk, 1) : file;
        byte program = checked((byte)(1 + Array.FindIndex(Nights, n => n.Id == club.Program)));
        byte[] body = [1, 1, program, .. Utf8.GetBytes(club.Name)];
        return file.WithAddedOrReplacedChunk(Chunk, 1, body, label: "Plumbob Engine Lot Type");
    }
}
