using DiscordRPC;
using DiscordRPC.IO;
using SimsSDL.Core;

namespace SimsSDL.Client;

/// <summary>What the player is doing, as Discord should describe it.</summary>
internal readonly record struct DiscordActivity(string? Details, string? State = null, bool DetailsInStatus = false)
{
    private const int MaxLength = 128;

    // Discord rejects a whole activity when either line is a single character or too long.
    private static string? Line(string? text)
    {
        text = text?.Trim();
        if (text is not { Length: >= 2 }) return null;
        if (text.Length <= MaxLength) return text;
        int end = char.IsHighSurrogate(text[MaxLength - 1]) ? MaxLength - 1 : MaxLength;
        return text[..end];
    }

    public static DiscordActivity Map(string place) => new(Line($"Viewing {place}"));

    public static DiscordActivity CreatingFamily(string town) => new("Creating a family", Line(town));

    public static DiscordActivity Lot(string? family, string place, bool building)
    {
        if (building) return new(Line($"Building in {place}"));
        // Discord writes "Playing" before the details in the member list.
        return string.IsNullOrWhiteSpace(family)
            ? new(Line($"Playing in {place}"))
            : new(Line($"The {family.Trim()} family"), Line(place), DetailsInStatus: true);
    }

    /// <summary>The name of the map with this mode; the player's own neighborhood goes by its town name.</summary>
    public static string Place(int mapMode, string town) => mapMode switch
    {
        2 => "Downtown",
        3 => "Vacation Island",
        4 => "Old Town",
        5 => "Studio Town",
        7 => "Magic Town",
        _ => town,
    };
}

/// <summary>
/// Shows the player's current town and family in Discord. It talks only to the Discord app on this computer, on a
/// background thread that keeps retrying, so the game never waits for Discord and Discord may start or quit at any time.
/// </summary>
internal sealed class DiscordPresence : IDisposable
{
    /// <summary>
    /// The application ID from https://discord.com/developers/applications. It is public, not a secret. The application's
    /// name is the game name Discord shows. While this is empty, the feature and its options page stay hidden.
    /// </summary>
    private const string ReleaseApplicationId = "1588281525168775430";

    /// <summary>The key of the picture uploaded under Rich Presence, Art Assets for that application.</summary>
    private const string LargeImage = "plumbob";

    private readonly DiscordRpcClient _client;
    private readonly Timestamps _started = Timestamps.Now;
    private DiscordActivity? _shown;

    /// <summary>The application ID in use, or null when there is none. SIMS_DISCORD_APP_ID overrides it for testing.</summary>
    public static string? ApplicationId { get; } =
        ParseApplicationId(Environment.GetEnvironmentVariable("SIMS_DISCORD_APP_ID")) ?? ParseApplicationId(ReleaseApplicationId);

    public static bool Available => ApplicationId is not null;

    internal static string? ParseApplicationId(string? text) =>
        text?.Trim() is { Length: >= 17 and <= 20 } id && id.All(char.IsAsciiDigit) ? id : null;

    public DiscordPresence(string applicationId, INamedPipeClient? pipe = null)
    {
        _client = new DiscordRpcClient(applicationId, client: pipe);
        _client.OnReady += static (_, _) => AppLog.Info("Discord connected.");
        _client.OnError += static (_, error) => AppLog.Warn($"Discord: {error.Message}");
        _client.Initialize();
    }

    public void Show(DiscordActivity activity)
    {
        if (_shown == activity) return;
        _shown = activity;
        _client.SetPresence(new RichPresence
        {
            Details = activity.Details,
            State = activity.State,
            StatusDisplay = activity.DetailsInStatus && activity.Details is not null
                ? StatusDisplayType.Details : StatusDisplayType.Name,
            Timestamps = _started,
            Assets = new Assets { LargeImageKey = LargeImage, LargeImageText = "Plumbob Engine" },
        });
    }

    public void Dispose() => _client.Dispose();
}
