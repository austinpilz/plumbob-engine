using System.Globalization;
using SimsNative.Plugins;
using static SimsNative.Plugins.PlumbobUI;

public sealed class CareerRequirements : ISimsPlugin, IPluginWindows, IPluginPanelInput
{
    private const string Panel = "requirements";
    private const int MaxPercent = 200;
    private const int SkillPoint = 100;

    private sealed record Need(string Id, string Name, int Maximum, Func<PluginCareerLevel, int> Original);

    // Friends are counted one by one. Skills are shown in points and stored by the game in hundredths.
    private static readonly Need[] Needs =
    [
        new("friends", "Family friends", 100, job => job.Friends),
        new("cooking", "Cooking", 10, job => job.Skills.Cooking),
        new("mechanical", "Mechanical", 10, job => job.Skills.Mechanical),
        new("charisma", "Charisma", 10, job => job.Skills.Charisma),
        new("body", "Body", 10, job => job.Skills.Body),
        new("logic", "Logic", 10, job => job.Skills.Logic),
        new("creativity", "Creativity", 10, job => job.Skills.Creativity)
    ];

    private IPluginContext context = null!;
    private IReadOnlyList<PluginCareerTrack> careers = [];
    private int shownCareer;
    private int shownLevel = 1;
    private string? applied;

    public IEnumerable<PluginWindow> Windows =>
    [
        Window(Panel, "Career Requirements", 340,
        [
            Label("friends-text", "", "friends-text"),
            Slider("friends-percent", 0, MaxPercent) with { Tooltip = "Scales the friends every promotion normally needs." },
            Label("skills-text", "", "skills-text"),
            Slider("skills-percent", 0, MaxPercent) with { Tooltip = "Scales the skills every promotion normally needs." },
            Rule("divider"),
            Row(Arrow("previous-career", "Previous career", "left"),
                Label("career", "", 12, "center", binding: "career") with { Height = 24 },
                Arrow("next-career", "Next career", "right")),
            Row(Arrow("previous-job", "Previous job", "left"),
                Label("job", "", 10, "center", binding: "job") with { Height = 24 },
                Arrow("next-job", "Next job", "right")),
            .. Needs.Select(need => Row(
                Label($"{need.Id}-label", "", $"{need.Id}-label"),
                Input(need.Id) with { Width = 56, Tooltip = $"Type 0 to {need.Maximum}. Clear it to use the percentage." })),
            Row(Button("reset-career", "Reset Career"), Button("reset-all", "Reset All"))
        ])
    ];

    public void Initialize(IPluginContext context) => this.context = context;

    // Also called when a lot closes. There are no careers then.
    public void OnWorldLoaded()
    {
        careers = context.Simulation.Careers;
        shownCareer = Math.Clamp(shownCareer, 0, Math.Max(0, careers.Count - 1));
        applied = null;
        Apply();
    }

    // Loading a save can replace the stored values after the lot is ready.
    public void OnTick(long update)
    {
        if (update % 30 == 0) Apply();
    }

    public IEnumerable<PluginMenuEntry> GetMenuEntries(short simId, PluginObject target) =>
        careers.Count > 0 && simId == target.ObjectId ? [new("open", "Career Requirements...")] : [];

    public void OnMenuEntry(short simId, PluginObject target, string entryId)
    {
        if (context.Simulation.AllSims.FirstOrDefault(sim => sim.ObjectId == simId)?.Career is { IsSchool: false } job)
            for (var i = 0; i < careers.Count; i++)
                if (careers[i].Id == job.JobType)
                    (shownCareer, shownLevel) = (i, Math.Clamp(job.JobLevel + 1, 1, careers[i].Levels.Count - 1));
        Refresh();
        context.ShowPanel(Panel);
    }

    public void OnPanelAction(string panelId, string action)
    {
        if (panelId != Panel || careers.Count == 0) return;
        // Nobody is promoted into the entry job, so the jobs start at level 1.
        var promotions = careers[shownCareer].Levels.Count - 1;
        switch (action)
        {
            case "previous-career": shownCareer = (shownCareer + careers.Count - 1) % careers.Count; break;
            case "next-career": shownCareer = (shownCareer + 1) % careers.Count; break;
            case "previous-job": shownLevel = (shownLevel + promotions - 2) % promotions + 1; break;
            case "next-job": shownLevel = shownLevel % promotions + 1; break;
            case "reset-career": context.NeighborhoodValues.Remove(Key(careers[shownCareer])); break;
            case "reset-all": context.NeighborhoodValues.Clear(); break;
            default: return;
        }
        Apply();
        Refresh();
    }

    public void OnPanelInput(string panelId, string action, string value)
    {
        if (panelId != Panel || careers.Count == 0) return;
        if (action is "friends-percent" or "skills-percent")
        {
            if (Number(value, MaxPercent) is { } percent)
                context.NeighborhoodValues[action] = percent.ToString(CultureInfo.InvariantCulture);
        }
        else if (Needs.FirstOrDefault(need => need.Id == action) is { } need)
        {
            var career = careers[shownCareer];
            var exact = Exact(career);
            if (string.IsNullOrWhiteSpace(value)) exact.Remove($"{shownLevel}.{need.Id}");
            else if (Number(value, need.Maximum) is { } amount) exact[$"{shownLevel}.{need.Id}"] = amount;
            if (exact.Count == 0) context.NeighborhoodValues.Remove(Key(career));
            else context.NeighborhoodValues[Key(career)] = string.Join(',', exact.Select(entry => $"{entry.Key}={entry.Value}"));
        }
        else return;
        Apply();
        Refresh();
    }

    private static string Key(PluginCareerTrack career) => $"career.{career.Id}";

    private static int? Number(string text, int maximum) =>
        int.TryParse(text.Trim(), NumberStyles.None, CultureInfo.InvariantCulture, out var number) && number <= maximum ? number : null;

    private int Percent(string key) =>
        context.NeighborhoodValues.TryGetValue(key, out var text) ? Number(text, MaxPercent) ?? 100 : 100;

    // Exact numbers for one career, such as "4.friends=1,4.cooking=3".
    private SortedDictionary<string, int> Exact(PluginCareerTrack career)
    {
        var entries = new SortedDictionary<string, int>(StringComparer.Ordinal);
        if (!context.NeighborhoodValues.TryGetValue(Key(career), out var text)) return entries;
        foreach (var part in text.Split(','))
            if (part.Split('=') is [var name, var amount] &&
                Needs.FirstOrDefault(need => name.EndsWith("." + need.Id, StringComparison.Ordinal)) is { } need &&
                Number(amount, need.Maximum) is { } number)
                entries[name] = number;
        return entries;
    }

    // The value the game stores: friends, or hundredths of a skill point.
    private int Required(PluginCareerTrack career, int level, Need need, IReadOnlyDictionary<string, int> exact)
    {
        var unit = need.Id == "friends" ? 1 : SkillPoint;
        if (exact.TryGetValue($"{level}.{need.Id}", out var amount)) return amount * unit;
        var percent = Percent(need.Id == "friends" ? "friends-percent" : "skills-percent");
        var original = need.Original(career.Levels[level]);
        if (percent == 100) return original;
        return Math.Min((original * percent + 50 * unit) / (100 * unit), need.Maximum) * unit;
    }

    private void Apply()
    {
        var settings = string.Join(';', context.NeighborhoodValues.OrderBy(pair => pair.Key, StringComparer.Ordinal)
            .Select(pair => $"{pair.Key}:{pair.Value}"));
        if (careers.Count == 0 || settings == applied) return;
        var changes = new List<PluginJobChange>();
        foreach (var career in careers)
        {
            var exact = Exact(career);
            for (var level = 1; level < career.Levels.Count; level++)
            {
                var job = career.Levels[level];
                var values = Needs.Select(need => Required(career, level, need, exact)).ToArray();
                var skills = new PluginJobSkills(values[1], values[2], values[3], values[4], values[5], values[6]);
                if (values[0] != job.Friends || skills != job.Skills)
                    changes.Add(new(career.Id, level)
                    {
                        Friends = values[0] == job.Friends ? null : values[0],
                        Skills = skills == job.Skills ? null : skills
                    });
            }
        }
        context.SetJobChanges(changes);
        applied = settings;
    }

    private void Refresh()
    {
        if (careers.Count == 0) return;
        var career = careers[shownCareer];
        var job = career.Levels[shownLevel];
        var exact = Exact(career);
        void Show(string binding, string text) => context.SetPanelValue(Panel, binding, text);
        Show("friends-percent", Percent("friends-percent").ToString(CultureInfo.InvariantCulture));
        Show("friends-text", $"Friends in all careers: {Percent("friends-percent")}%");
        Show("skills-percent", Percent("skills-percent").ToString(CultureInfo.InvariantCulture));
        Show("skills-text", $"Skills in all careers: {Percent("skills-percent")}%");
        Show("career", career.Name);
        Show("job", $"Promotion to {job.Title}");
        foreach (var need in Needs)
        {
            var unit = need.Id == "friends" ? 1 : SkillPoint;
            Show($"{need.Id}-label", $"{need.Name} (normally {need.Original(job) / unit})");
            Show(need.Id, (Required(career, shownLevel, need, exact) / unit).ToString(CultureInfo.InvariantCulture));
        }
    }
}
