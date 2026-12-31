using System.Text;

namespace SimsTown.Server.Hosting;

/// <summary>The owner's commands. The same ones work in the server's own console and through "SimsTownServer admin".</summary>
public sealed class AdminConsole(TownStore store, TownHub hub, Chat chat, Action stop)
{
    private const string Help = """
        status                 Who's here and what they're playing
        players                Everyone who has ever joined
        say <text>             Send a message to everyone
        kick <name>            Disconnect a player. They can rejoin
        ban <name>             Disconnect a player and keep them out
        unban <name>
        mute <name>            Hide a player's messages from everyone
        unmute <name>
        forget <name>          Free up a name, for someone who lost their saved login
        release <name>         Free the household a player has reserved
        backup                 Back up the town now
        backups                List backups
        restore <backup>       Put the town back to a backup. Disconnects everyone
        content                Show what players need to have installed
        content reset          Let the next player to join decide that again
        stop                   Shut down safely
        """;

    public string Run(string line)
    {
        var parts = line.Trim().Split(' ', 2, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        if (parts.Length == 0) return "";
        var rest = parts.Length > 1 ? parts[1] : "";
        try
        {
            switch (parts[0].ToLowerInvariant())
            {
                case "help": return Help;
                case "status": return Status();
                case "players": return Players();
                case "say":
                    if (Chat.Clean(rest) is not { Length: > 0 } text) return "Say what?";
                    hub.Broadcast(new Notice(text));
                    return "Sent.";
                case "kick": return With(rest, (id, name) => hub.Kick(id, "You were disconnected by whoever runs this server.") ? $"Disconnected {name}." : $"{name} isn't here.");
                case "ban": return With(rest, (id, name) =>
                {
                    store.UpdatePlayer(id, player => player.Banned = true);
                    hub.Kick(id, "You’ve been banned from this server.");
                    return $"Banned {name}. Change the join code too if they might come back under another name.";
                });
                case "unban": return With(rest, (id, name) => { store.UpdatePlayer(id, player => player.Banned = false); return $"{name} can join again."; });
                case "mute": return With(rest, (id, name) => { store.UpdatePlayer(id, player => player.Muted = true); return $"Muted {name}."; });
                case "unmute": return With(rest, (id, name) => { store.UpdatePlayer(id, player => player.Muted = false); return $"{name} can chat again."; });
                case "forget": return With(rest, (id, name) =>
                {
                    hub.Kick(id, "Your login was removed by whoever runs this server.");
                    store.ForgetPlayer(id);
                    return $"Forgot {name}. The next person to use that name will get it.";
                });
                case "release": return With(rest, (id, name) =>
                    store.Claims().FirstOrDefault(claim => claim.PlayerId == id) is { } claim && store.ReleaseFamily(claim.Family)
                        ? $"Household {claim.Family} is free. Anything {name} hadn't sent yet stays on their computer." : $"{name} isn't playing a household.");
                case "backup": return $"Saved backup {store.BackUp()}.";
                case "backups": return store.Backups() is { Count: > 0 } backups ? string.Join('\n', backups) : "No backups yet.";
                case "restore":
                    if (!store.Backups().Contains(rest)) return "Which backup? Type \"backups\" to list them.";
                    hub.KickEveryone("The town is being restored from a backup. You can rejoin in a moment.");
                    return $"Restored {rest}. The town as it was a moment ago is saved as {store.Restore(rest)}.";
                case "content" when rest == "reset": store.ResetContent(); return "The next player to join sets what everyone needs.";
                case "content": return Content();
                case "stop": stop(); return "Stopping.";
                default: return $"There's no command called {parts[0]}. Type \"help\" to list them.";
            }
        }
        catch (TownRefusal refusal) { return refusal.Message; }
        // Commands run on the console's own thread, where anything uncaught would take the whole server down with it.
        catch (Exception error) { return "That didn't work: " + error.Message; }
    }

    private string With(string name, Func<string, string, string> action)
    {
        var match = store.Players().FirstOrDefault(player => player.Value.Name.Equals(name, StringComparison.OrdinalIgnoreCase));
        return match.Key is null ? "Which player? Type \"players\" to list them." : action(match.Key, match.Value.Name);
    }

    private string Status()
    {
        var claims = store.Claims().ToDictionary(claim => claim.PlayerId);
        var text = new StringBuilder($"Town version {store.TownVersion}. ");
        var players = hub.Players();
        text.Append(players.Count == 0 ? "Nobody is here." : $"{players.Count(player => !player.Away)} here:");
        foreach (var player in players)
        {
            text.Append($"\n  {player.Name}");
            if (claims.TryGetValue(player.Id, out var claim)) text.Append($", playing household {claim.Family} on lot {string.Join(" and ", claim.Lots)}");
            if (player.Away) text.Append(", lost connection");
        }
        text.Append($"\n{chat.History.Count} recent messages.");
        return text.ToString();
    }

    private string Players()
    {
        var players = store.Players().Values.OrderBy(player => player.Name, StringComparer.OrdinalIgnoreCase).ToArray();
        return players.Length == 0 ? "Nobody has joined yet." : string.Join('\n', players.Select(player =>
            $"{player.Name}, last here {player.LastSeen:yyyy-MM-dd HH:mm} UTC{(player.Banned ? ", banned" : "")}{(player.Muted ? ", muted" : "")}"));
    }

    private string Content() => store.Content is not { } content ? "Nobody has joined yet, so nothing is set."
        : $"Plumbob Engine {content.Engine}\nExpansions: {List(content.Expansions)}\nPacks: {List(content.Packs)}\nCustom content files: {content.Files.Count}";

    private static string List(IReadOnlyList<string> items) => items.Count == 0 ? "none" : string.Join(", ", items);
}
