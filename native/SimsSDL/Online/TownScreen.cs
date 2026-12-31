using SimsTown;
using Image = SimsSDL.UI.OriginalGameplayOverlay.Image;
using Part = SimsSDL.UI.OriginalGameplayOverlay.Part;

namespace SimsSDL.Online;

/// <summary>What a shared town adds to the screen: the chat, and a name over every household someone is playing.</summary>
internal sealed class TownScreen(SimsBitmapFont font, UIDevice device)
{
    private const int LabelHeight = 18, MostLabelWidth = 150;
    private readonly ClassicUi ui = new(device, font);
    private readonly Image tag = new(new UITexture(1, 1, [7, 13, 26, 228]), new(1, 1)), ownTag = new(new UITexture(1, 1, [10, 74, 44, 235]), new(1, 1));

    internal TownChatOverlay Chat { get; } = new(font, device);
    /// <summary>Lot number, who is playing there, and whether that's this player.</summary>
    internal IReadOnlyList<(int Lot, string Name, bool Own)> Labels { get; set; } = [];

    internal IReadOnlyList<Part> HouseLabels(OriginalNeighborhoodOverlay map, CGSize canvas, float uiScale, float drawScale) =>
        HouseLabels(lot => map.HouseRect(lot, canvas, uiScale), canvas, drawScale);

    internal IReadOnlyList<Part> HouseLabels(Func<int, CGRect?> houseRect, CGSize canvas, float drawScale)
    {
        var parts = new List<Part>();
        foreach (var (lot, name, own) in Labels)
        {
            if (houseRect(lot) is not { } house) continue;
            var width = Math.Min(MostLabelWidth, font.TextWidth(name)) + 12;
            var x = Math.Clamp(house.MidX / drawScale - width / 2.0, 0, Math.Max(0, canvas.Width / drawScale - width));
            var y = Math.Clamp(house.MinY / drawScale - LabelHeight, 0, Math.Max(0, canvas.Height / drawScale - LabelHeight));
            var rect = new CGRect(Math.Round(x), Math.Round(y), width, LabelHeight);
            parts.Add(new(own ? ownTag : tag, rect));
            parts.Add(ui.Label(name, rect.InsetBy(6, 0), SimsVectorUiKit.TextHover));
        }
        return parts;
    }

    /// <summary>Copies what the client knows into words for the screen.</summary>
    internal void Update(TownClient town, IReadOnlyList<TownHousehold> households)
    {
        var names = households.ToDictionary(household => household.Family, household => household.Name);
        var playing = town.Claims.ToDictionary(claim => claim.PlayerId, claim => names.GetValueOrDefault(claim.Family) is { Length: > 0 } name ? name : $"House {claim.Lots[0]}");
        Chat.Title = town.ServerName;
        Chat.People = town.Players.Select(player => (player.Name, playing.GetValueOrDefault(player.Id) ?? "On the map", player.Away)).ToArray();
        Chat.Status = town.Connection switch
        {
            TownConnection.Reconnecting => "Reconnecting…",
            TownConnection.Closed => "Disconnected",
            _ => town.WaitingFor is not null ? "Save is waiting" : town.HasUnsentSaves ? "Sending save…" : null,
        };
        Labels = town.Claims.SelectMany(claim => claim.Lots.Select(lot => (lot, claim.Away ? claim.PlayerName + " (away)" : claim.PlayerName, claim.PlayerId == town.PlayerId))).ToArray();
    }
}
