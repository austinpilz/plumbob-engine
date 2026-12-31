using System.Globalization;
using System.Text;

namespace SimsTown.Server.Hosting;

/// <summary>Cleans, limits and remembers what people say.</summary>
public sealed class Chat(TimeProvider clock)
{
    public const int Burst = 5;
    public static readonly TimeSpan Window = TimeSpan.FromSeconds(5);

    private readonly Lock gate = new();
    private readonly Queue<ChatLine> history = new();
    private readonly Dictionary<string, Queue<DateTimeOffset>> recent = [];
    private long lastId;

    public IReadOnlyList<ChatLine> History { get { lock (gate) return history.ToArray(); } }

    /// <summary>Returns the line to send to everyone, or a reason only the sender should see.</summary>
    public (ChatLine? Line, string? Problem) Say(string playerId, string name, string text)
    {
        text = Clean(text);
        if (text.Length == 0) return (null, null);
        lock (gate)
        {
            var now = clock.GetUtcNow();
            if (!recent.TryGetValue(playerId, out var times)) recent[playerId] = times = new();
            while (times.TryPeek(out var oldest) && now - oldest >= Window) times.Dequeue();
            if (times.Count >= Burst) return (null, "You’re sending messages too quickly. Wait a few seconds.");
            times.Enqueue(now);
            var line = new ChatLine(++lastId, ChatLine.ServerScope, name, text, now);
            history.Enqueue(line);
            while (history.Count > TownProtocol.ChatHistory) history.Dequeue();
            return (line, null);
        }
    }

    /// <summary>
    /// Leaves one line of plain text. Control characters go, and so do the invisible ones that flip text direction,
    /// which could make a message look like someone else sent it.
    /// </summary>
    public static string Clean(string? text)
    {
        var result = new StringBuilder();
        foreach (var rune in (text ?? "").EnumerateRunes())
        {
            var category = Rune.GetUnicodeCategory(rune);
            var space = category is UnicodeCategory.SpaceSeparator or UnicodeCategory.LineSeparator or UnicodeCategory.ParagraphSeparator || rune.Value is '\n' or '\r' or '\t';
            if (space)
            {
                if (result.Length > 0 && result[^1] != ' ') result.Append(' ');
                continue;
            }
            if (rune == Rune.ReplacementChar || category is UnicodeCategory.Control or UnicodeCategory.Format or UnicodeCategory.PrivateUse or UnicodeCategory.OtherNotAssigned) continue;
            if (result.Length + rune.Utf16SequenceLength > TownProtocol.MaxChatLength) break;
            result.Append(rune.ToString());
        }
        return result.ToString().TrimEnd();
    }

    /// <summary>Returns the name to use, or null when it can't be one.</summary>
    public static string? CleanName(string? name)
    {
        name = name?.Trim();
        return name is { Length: > 0 and <= TownProtocol.MaxNameLength } && name.All(c => char.IsLetterOrDigit(c) || c is ' ' or '_' or '-' or '.' or '\'') &&
            name.Any(char.IsLetterOrDigit) && !name.Contains("  ", StringComparison.Ordinal) ? name : null;
    }
}
