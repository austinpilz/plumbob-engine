using SimsSDL.Core;
using SimsNative.Plugins;
using SimsSimulation;
using static SimsNative.Plugins.PlumbobUI;

namespace SimsSDL;

internal sealed partial class LiveController
{
    private sealed record VenueInfo(string Kind, string Name, string Program, bool Music, bool Vacant);
    private VenueInfo? _venueInfo;
    private SimulationServer.ClubVisit? _clubVisit;
    public bool ScriptSharedDance => _clubVisit is { Dances: > 0 };

    private bool OverVenueButton(CGPoint point) => Ui.ShowVenueButton && VenueButton.Bounds(LogicalCanvas).Contains(Local(point));

    private void ReadVenue(IReadOnlyDictionary<string, JsonElement> state)
    {
        if (!state.TryGetValue("lotType", out var value)) return;
        Ui.Venue.InClub = value.ValueKind == JsonValueKind.Object && value.TryGetProperty("club", out _);
        _clubVisit = Ui.Venue.InClub ? value.Deserialize<SimulationServer.ClubVisit>(PackContentPaths.CamelCaseJsonReadOptions) : null;
        _venueInfo = Ui.Venue.InClub ? null : value.Deserialize<VenueInfo>(PackContentPaths.CamelCaseJsonReadOptions);
        Ui.Venue.Label = _clubVisit is { } visit ? visit.Open ? visit.Theme : "Nightclub..." : _venueInfo?.Kind switch
        {
            "nightclub" => "Nightclub...",
            "community" => "Lot Type...",
            _ => null
        };
    }

    private OriginalPluginPanelOverlay ShowLocalPanel(PluginWindow window, Dictionary<string, string> values,
        Action<string> action, Action<string, string> change)
    {
        var panel = new OriginalPluginPanelOverlay("", PanelDescription.FromJson(window.ToJson()),
            Content, Ui.Font, Ui.Device, Strings.CancelButton(), loadSessionImage: file =>
                Renderer.SceneRoot is { } root ? Ui.LoadSessionImage(file, root) : null)
        {
            LocalAction = action
        };
        panel.Changed += (key, value) =>
        {
            PlayUISound("ui_click");
            change(key, value);
        };
        panel.Update(values);
        Ui.PluginPanel = panel;
        SyncSimulatorBlock();
        return panel;
    }

    private void CloseLocalPanel()
    {
        Ui.PluginPanel = null;
        SyncSimulatorBlock();
    }

    internal static PluginWindow VenueWindow(bool club, bool vacant = false, bool music = false)
    {
        List<PluginControl> fields =
        [
            Label("title", "LOT TYPE", 16, "center").At(20, 10, 420, 32),
            Radio("kind", Option("community", "Community"), Option("nightclub", "Nightclub")).At(30, 55, 148, 50),
            Well("details").At(176, 46, 262, 73),
            Label("hours", "", 10, "center", binding: "hours").At(188, 58, 238, 22),
            Label("crowd", "", 10, "center", binding: "crowd").At(188, 82, 238, 22)
        ];
        if (club)
        {
            fields.AddRange([
                Label("name-label", "Club name", 10).At(32, 132, 112, 26),
                Input("name", "Club name").At(148, 132, 276, 26),
                Label("theme-label", "Theme", 10).At(32, 171, 112, 22),
                Dropdown("program", [Option("rotate", "Nightly rotation"),
                    .. LotVenue.Nights.Select(n => Option(n.Id, n.Title))]).At(148, 171, 276, 22)
            ]);
            if (vacant) fields.Add(Checkbox("build", "Build The Velvet Palm").At(148, 207, 268, 22));
            else if (!music) fields.Add(Label("setup", "Needs a jukebox or DJ booth.", 10, "center").At(16, 205, 428, 22));
        }
        int y = club ? (vacant || !music ? 243 : 211) : 141;
        fields.Add(Button("cancel", "Cancel", ButtonSize.Standard).At(26, y, 108));
        fields.Add(Button("ok", "OK", ButtonSize.Standard).At(326, y, 108));
        return Panel("venue", "Lot Type", 460, y + 50, [.. fields]);
    }

    private void EditVenue()
    {
        if (_currentHouse is not int house || _venueInfo is not { } info || !SimlessBuildMode) return;
        PlayUISound("ui_click");
        DismissMenu();
        var values = new Dictionary<string, string>
        {
            ["ok"] = Strings.OkButton(),
            ["cancel"] = Strings.CancelButton(),
            ["kind"] = info.Kind,
            ["build"] = "false",
            ["name"] = string.IsNullOrEmpty(info.Name) ? $"Club {house}" : info.Name,
            ["program"] = info.Program
        };
        OriginalPluginPanelOverlay? panel = null;
        void Refresh(bool rebuild)
        {
            bool club = values["kind"] == "nightclub";
            var theme = LotVenue.Nights.FirstOrDefault(n => n.Id == values["program"]);
            values["hours"] = club ? "6 PM to 4 AM" : "Open all day";
            values["crowd"] = club ? theme?.Audience ?? "A different crowd each night" : "Everyone welcome";
            if (panel == null || rebuild)
                panel = ShowLocalPanel(VenueWindow(club, info.Vacant, info.Music), values, Choose, Change);
            else panel.Update(values);
        }
        void Change(string key, string value)
        {
            values[key] = key == "name" ? ClassicUi.Append("", value, LotVenue.NameLimit) : value;
            if (key == "build" && values["name"] == (value == "true" ? $"Club {house}" : "The Velvet Palm"))
                values["name"] = value == "true" ? "The Velvet Palm" : $"Club {house}";
            Refresh(key == "kind");
        }
        void Choose(string action)
        {
            CloseLocalPanel();
            if (action != "ok") return;
            _ = Send("setLotType", new Dictionary<string, object?>
            {
                ["house"] = house, ["kind"] = values["kind"], ["name"] = values["name"], ["program"] = values["program"],
                ["build"] = values["build"] == "true"
            });
        }
        Refresh(true);
    }
}
