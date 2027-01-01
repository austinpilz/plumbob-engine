using SimsNative.Plugins;
using SimsSimulation;
using static SimsNative.Plugins.PlumbobUI;

namespace SimsSDL;

internal sealed partial class LiveController
{
    private const int FriendsPerPage = 4;

    private static List<PluginControl> ClubBill(string title) =>
    [
        Label("title", title, 16, "center").At(24, 10, 432, 31),
        Well("bill").At(22, 46, 436, 80),
        Label("theme", "", 16, "center", binding: "theme").At(32, 53, 416, 27),
        Label("audience", "", 10, "center", binding: "audience").At(32, 78, 416, 19),
        Label("hours", "", 10, "center", binding: "hours").At(32, 98, 416, 19)
    ];

    internal static PluginWindow OutingWindow(SimulationServer.OutingPlan plan, int page)
    {
        var fields = ClubBill("NIGHT OUT");
        fields.Add(Label("destination", "Nightclub", 10).At(32, 141, 98, 24));
        fields.Add(Dropdown("club", [.. plan.Clubs.Select(c => Option($"lot-{c.House}",
            plan.Clubs.Count(d => d.Name == c.Name) > 1 ? $"{c.Name}  ({c.House})" : c.Name))])
            .At(131, 142, 309, 22));
        bool canInvite = plan.Friends.Length > 0;
        if (canInvite)
        {
            var prompt = plan.Friends.Length > SimulationServer.GuestLimit ? $"Invite up to {SimulationServer.GuestLimit} friends" : "Invite";
            fields.Add(Label("invite", prompt, 10, "center").At(30, 180, 420, 20));
            var friends = plan.Friends.Skip(page * FriendsPerPage).Take(FriendsPerPage).ToArray();
            for (int i = 0; i < friends.Length; i++)
            {
                var sim = friends[i];
                int x = 240 - (friends.Length - 1) * 49 + 98 * i;
                string id = $"friend-{sim.Id}";
                if (sim.Portrait.Length > 0)
                {
                    fields.Add(FramedPortrait(id, id).At(x - 22, 209) with { Tooltip = sim.Name });
                    fields.Add(Label($"name-{sim.Id}", sim.Name, 10, "center").At(x - 47, 256, 94, 20));
                }
                else fields.Add(Checkbox(id, sim.Name).At(x - 46, 223, 92, 22));
            }
            if (plan.Friends.Length > FriendsPerPage)
            {
                fields.Add(Arrow("back", "Previous", "left").At(20, 214));
                fields.Add(Arrow("next", "Next", "right").At(442, 214));
            }
        }
        int y = canInvite ? 284 : 189;
        if (!canInvite || plan.Friends.Length > FriendsPerPage)
            fields.Add(Label("party", "", 10, "center", binding: "party").At(20, y, 440, 22));
        else y -= 26;
        fields.Add(Button("cancel", "Cancel", ButtonSize.Standard).At(26, y + 34, 108));
        fields.Add(Button("ok", "Go Solo", ButtonSize.Standard).At(326, y + 34, 128));
        return Panel("night-out", "Night Out", 480, y + 83, [.. fields]);
    }

    private void PlanNightOut(SimulationServer.OutingPlan plan)
    {
        if (!Ui.ShowsLot || !Renderer.LiveMode || Ui.GameDialog != null || _currentHouse != plan.Home ||
            _selectedSim != plan.Actor || plan.Clubs.Length == 0) return;
        var party = new List<SimulationServer.Guest>();
        var club = plan.Clubs[0];
        int page = 0;
        var values = new Dictionary<string, string> { ["cancel"] = Strings.CancelButton() };
        OriginalPluginPanelOverlay? panel = null;
        void Refresh()
        {
            values["club"] = $"lot-{club.House}";
            values["theme"] = club.Theme;
            values["audience"] = club.Audience;
            values["hours"] = plan.Open ? "Open until 4 AM" : "Meet at 6 PM";
            values["ok"] = party.Count == 0 ? "Go Solo" : "Let's Go!";
            values["party"] = plan.Friends.Length == 0 ? "Nobody else is free tonight."
                : string.Join(", ", new[] { plan.Name }.Concat(party.Select(f => f.Name)));
            foreach (var friend in plan.Friends.Skip(page * FriendsPerPage).Take(FriendsPerPage))
            {
                string key = $"friend-{friend.Id}";
                bool selected = party.Contains(friend);
                values[key] = friend.Portrait.Length > 0 ? friend.Portrait : selected ? "true" : "false";
                values[key + ".tip"] = $"{(selected ? "Uninvite" : "Invite")} {friend.Name}";
                values[key + ".state"] = selected ? "selected" : party.Count == SimulationServer.GuestLimit ? "disabled" : "";
            }
            values["back"] = page > 0 ? "enabled" : "disabled";
            values["next"] = (page + 1) * FriendsPerPage < plan.Friends.Length ? "enabled" : "disabled";
            if (panel == null) panel = ShowLocalPanel(OutingWindow(plan, page), values, Choose, Change);
            else panel.Update(values);
        }
        void Change(string key, string value)
        {
            if (key == "club")
            {
                club = plan.Clubs.First(c => $"lot-{c.House}" == value);
                Refresh();
            }
            else Choose(key);
        }
        void Choose(string action)
        {
            if (action is "back" or "next")
            {
                page = Math.Clamp(page + (action == "next" ? 1 : -1), 0, (plan.Friends.Length - 1) / FriendsPerPage);
                panel = null;
                Refresh();
                return;
            }
            if (plan.Friends.FirstOrDefault(f => action == $"friend-{f.Id}") is { } friend)
            {
                if (!party.Remove(friend) && party.Count < SimulationServer.GuestLimit) party.Add(friend);
                Refresh();
                return;
            }
            CloseLocalPanel();
            if (action != "ok") return;
            _ = Send("nightOut", new Dictionary<string, object?>
            {
                ["action"] = "go", ["house"] = plan.Home, ["actor"] = plan.Actor,
                ["destination"] = club.House, ["guests"] = party.Select(f => f.Id).ToArray()
            });
        }
        Refresh();
    }

    internal static PluginWindow ClubWindow(bool together)
    {
        var fields = ClubBill("");
        fields[0] = fields[0] with { Binding = "club" };
        fields.AddRange([
            Label("party", "", 10, "center", binding: "party").At(18, 139, 444, 22),
            Button("home", "Go Home", ButtonSize.Standard).At(24, 177, 112),
            Button("cancel", "Stay", ButtonSize.Standard).At(151, 177, 108),
            Button("dance", together ? "Dance Together" : "Dance", ButtonSize.Standard).At(274, 177, 182)
        ]);
        return Panel("club-visit", "Nightclub", 480, 227, [.. fields]);
    }

    private void ShowClub(SimulationServer.ClubVisit visit)
    {
        PlayUISound("ui_click");
        DismissMenu();
        bool together = visit.Friends.Length > 0;
        bool dance = visit.CanDance && visit.Music && visit.Open;
        var values = new Dictionary<string, string>
        {
            ["club"] = visit.Club,
            ["theme"] = visit.Theme,
            ["hours"] = visit.Open ? "Open until 4 AM" : "Opens at 6 PM",
            ["audience"] = visit.Music ? visit.Audience : "No jukebox or DJ booth",
            ["party"] = together ? "Out with " + string.Join(", ", visit.Friends)
                : visit.Crowd == 1 ? "1 Sim" : $"{visit.Crowd} Sims",
            ["dance"] = dance ? "enabled" : "disabled"
        };
        ShowLocalPanel(ClubWindow(together), values, action =>
        {
            CloseLocalPanel();
            if (action == "home" || action == "dance" && dance)
                _ = Send("nightOut", new Dictionary<string, object?>
                {
                    ["action"] = action, ["house"] = visit.House, ["actor"] = visit.Actor
                });
        }, (_, _) => { });
    }
}
