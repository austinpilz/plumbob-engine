using System.Collections.Concurrent;
using SimsSDL.Online;
using SimsTown;
using SimsTown.Server.Hosting;
using static SimsEngine.Tests.Online.TownWorld;

namespace SimsEngine.Tests.Online;

public class TownJoinTests
{
    [Theory]
    [InlineData("192.168.1.5", "http://192.168.1.5:4850/", "192.168.1.5")]
    [InlineData(" sims.local:9000 ", "http://sims.local:9000/", "sims.local:9000")]
    [InlineData("host:80", "http://host/", "host:80")]
    [InlineData("https://sims.example.com", "https://sims.example.com/", "https://sims.example.com")]
    [InlineData("https://example.com/sims/", "https://example.com/sims/", "https://example.com/sims")]
    [InlineData("[::1]:5000", "http://[::1]:5000/", "[::1]:5000")]
    public void AddressesCanBeTypedLoosely(string typed, string url, string shown)
    {
        var address = TownAddress.Parse(typed)!;
        Assert.Equal(url, address.Base.AbsoluteUri);
        Assert.Equal(shown, address.ToString());
        Assert.Equal(address, TownAddress.Parse(address.ToString()));
    }

    [Theory]
    [InlineData("")]
    [InlineData("two words")]
    [InlineData("ftp://host")]
    [InlineData("http://user:secret@host")]
    [InlineData("host:99999")]
    public void NonsenseAddressesAreRefused(string typed) => Assert.Null(TownAddress.Parse(typed));

    [Fact]
    public async Task TwoPlayersSeeEachOtherAndChat()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var notices = new ConcurrentQueue<string>();
        alice.Noticed += notices.Enqueue;
        var spoke = false;
        alice.ChatReceived += _ => spoke = true;
        await alice.Say("Is anyone here?");
        await Until(() => spoke, "Alice's message goes round");
        var bob = await world.Join("Bob");
        await Until(() => alice.Players.Count == 2 && notices.Contains("Bob joined."), "Alice sees Bob");
        Assert.Equal(["Alice", "Bob"], bob.Players.Select(player => player.Name));
        Assert.Equal("Is anyone here?", Assert.Single(bob.ChatBacklog).Text);

        var heard = new ConcurrentQueue<ChatLine>();
        alice.ChatReceived += heard.Enqueue;
        await bob.Say("Hi\u0007 there‮\r\n!");
        await Until(() => !heard.IsEmpty, "Alice hears Bob");
        Assert.True(heard.TryDequeue(out var line));
        Assert.Equal(("Bob", "Hi there !", ChatLine.ServerScope), (line.Sender, line.Text, line.Scope));

        await bob.DisposeAsync();
        await Until(() => alice.Players.Count == 1 && notices.Contains("Bob left."), "Alice sees Bob leave");
    }

    [Fact]
    public async Task FloodingIsStoppedForTheSenderOnly()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var bob = await world.Join("Bob");
        var heard = new ConcurrentQueue<ChatLine>();
        var told = new ConcurrentQueue<string>();
        bob.ChatReceived += heard.Enqueue;
        alice.Noticed += told.Enqueue;
        for (var index = 0; index < 8; index++) await alice.Say($"Message {index}");
        await Until(() => told.Count(text => text.Contains("too quickly", StringComparison.Ordinal)) == 3, "Alice is told to slow down");
        Assert.Equal(Chat.Burst, heard.Count);
        await bob.Say("I can still talk");
        await Until(() => heard.Any(line => line.Sender == "Bob"), "Bob isn't affected");
    }

    [Fact]
    public async Task WrongCodeWrongVersionAndWrongContentAreExplained()
    {
        await using var world = await Start();
        Assert.Contains("join code", (await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Alice", "nope"))).Message);
        await world.Join("Alice");

        var error = await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Bob", content: Game with
        {
            Engine = "0.10.0", Expansions = ["Vacation"], Files = [new("chair.iff", "99"), new("extra.iff", "33")],
        }));
        Assert.Equal(
        [
            $"The server needs Plumbob Engine {TownHost.EngineVersion}. You have 0.10.0.", "Missing: Hot Date", "Not on the server: Vacation",
            "Missing from Downloads: lamp.iff", "Different version in Downloads: chair.iff", "Not on the server, in Downloads: extra.iff",
        ], error.Details);
        Assert.Single(Assert.Single((await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Bob", content: Game with { PackFingerprint = "zzz" }))).Details).Split("load order")[1..]);
        Assert.False(Directory.Exists(Path.Combine(world.Computer("Bob"), "runtime", "profiles")));
    }

    [Fact]
    public async Task TheFirstPlayerNeedsTheServersOwnVersionToo()
    {
        await using var world = await Start();
        var error = await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Alice", content: Game with { Engine = "9.9.9" }));
        Assert.Contains("9.9.9", Assert.Single(error.Details));
        Assert.Null(world.Store.Content);
        await world.Join("Alice");
        Assert.NotNull(world.Store.Content);
    }

    [Fact]
    public void TheServerIsTheSameVersionAsTheGame() =>
        Assert.Equal(SimsSDL.Client.ClientUpdater.GetCurrentVersion().Display, TownHost.EngineVersion);

    [Fact]
    public async Task GuessingTheCodeGetsBlocked()
    {
        await using var world = await Start();
        for (var guess = 0; guess < 8; guess++) await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Mallory", "guess" + guess));
        Assert.Contains("Too many", (await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Mallory"))).Message);
    }

    [Fact]
    public async Task BehindAProxyEveryoneIsCountedSeparately()
    {
        async Task<string> Knock(TownWorld world, string from, string code)
        {
            using var socket = new System.Net.WebSockets.ClientWebSocket();
            socket.Options.SetRequestHeader("X-Forwarded-For", from);
            await socket.ConnectAsync(new Uri($"ws://{world.Address}{TownProtocol.SocketPath}"), default);
            await socket.SendAsync(TownProtocol.Write(new Hello(TownProtocol.Version, "Someone", code, Game)), System.Net.WebSockets.WebSocketMessageType.Text, true, default);
            var buffer = new byte[64 * 1024];
            var part = await socket.ReceiveAsync(buffer, default);
            return TownProtocol.Read(buffer.AsSpan(0, part.Count)) is Refused refused ? refused.Code : "in";
        }

        await using (var trusting = await Start(options => options with { TrustedProxies = ["127.0.0.1"] }))
        {
            for (var guess = 0; guess < 8; guess++) Assert.Equal(Refused.WrongCode, await Knock(trusting, "203.0.113.5", "guess"));
            Assert.Equal(Refused.TooManyTries, await Knock(trusting, "203.0.113.5", Code));
            Assert.Equal("in", await Knock(trusting, "203.0.113.6", Code));
        }
        // A header from anyone else is only a claim, so it mustn't be a way around the limit.
        await using var wary = await Start();
        for (var guess = 0; guess < 8; guess++) await Knock(wary, "203.0.113." + guess, "guess");
        Assert.Equal(Refused.TooManyTries, await Knock(wary, "203.0.113.99", Code));
    }

    [Fact]
    public async Task ANameBelongsToWhoeverUsedItFirst()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        await alice.DisposeAsync();
        var thief = await Assert.ThrowsAsync<TownJoinException>(() => TownClient.Join(world.Computer("Mallory"), world.Address, "ALICE", Code, Game));
        Assert.Contains("called ALICE", thief.Message);
        Assert.Equal(alice.PlayerId, (await world.Join("Alice")).PlayerId);
        Assert.DoesNotContain(File.ReadAllText(Path.Combine(world.Options.DataFolder, "state.json")), TownFolder.KnownTowns(world.Computer("Alice")).Single().Token);
    }

    [Fact]
    public async Task KickBanMuteAndForgetWork()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var bob = await world.Join("Bob");
        string? closed = null;
        var heard = new ConcurrentQueue<ChatLine>();
        var told = new ConcurrentQueue<string>();
        bob.Closed += reason => closed = reason;
        bob.Noticed += told.Enqueue;
        alice.ChatReceived += heard.Enqueue;

        Assert.Equal("Muted Bob.", world.Admin.Run("mute bob"));
        await bob.Say("Can you hear me?");
        await Until(() => told.Any(text => text.Contains("muted", StringComparison.Ordinal)), "Bob is told he's muted");
        world.Admin.Run("unmute Bob");
        await bob.Say("And now?");
        await Until(() => heard.Any(line => line.Text == "And now?"), "Bob is heard again");
        Assert.DoesNotContain(heard, line => line.Text == "Can you hear me?");

        world.Admin.Run("ban Bob");
        await Until(() => closed is not null, "Bob is disconnected");
        Assert.Equal(TownConnection.Closed, bob.Connection);
        Assert.Contains("banned", (await Assert.ThrowsAsync<TownJoinException>(() => world.Join("Bob"))).Message);
        world.Admin.Run("unban Bob");
        await world.Join("Bob");
        world.Admin.Run("forget Bob");
        await TownClient.Join(world.Computer("Another Bob"), world.Address, "Bob", Code, Game).ContinueWith(joined => joined.Result.DisposeAsync().AsTask()).Unwrap();
        Assert.Contains("no command", world.Admin.Run("dance"));
    }

    [Fact]
    public async Task OnlyTheTownFolderIsDownloaded()
    {
        await using var world = await Start();
        File.WriteAllText(world.ServerFile("LotZoning.iff"), "zoning");
        var alice = await world.Join("Alice");
        Assert.True(File.Exists(Path.Combine(alice.Folder.UserData, "Houses", "House05.iff")));
        Assert.True(File.Exists(Path.Combine(alice.Folder.UserData, "LotZoning.iff")));
        Assert.False(File.Exists(Path.Combine(alice.Folder.UserData, "secret.txt")));
        Assert.Null(TownSlotsOf(alice));

        static object? TownSlotsOf(TownClient client) => SimsEngine.Formats.TownSlots.Find(LocalTown(client));
    }

    [Theory]
    [InlineData("Houses/House05.iff", TownFileKind.House)]
    [InlineData("Houses/House05.iff.runtime.json", TownFileKind.HouseRuntime)]
    [InlineData("Characters/User00012.iff", TownFileKind.Character)]
    [InlineData("PluginState/local.generations.json", TownFileKind.PluginState)]
    [InlineData("Neighborhood.iff", TownFileKind.Neighborhood)]
    [InlineData("../Neighborhood.iff", TownFileKind.Other)]
    [InlineData("Characters/../../x.iff", TownFileKind.Other)]
    [InlineData("Characters\\User00012.iff", TownFileKind.Other)]
    [InlineData("Characters/User00012.iff\n", TownFileKind.Other)]
    [InlineData("PluginState/..json", TownFileKind.Other)]
    [InlineData("/etc/passwd", TownFileKind.Other)]
    [InlineData("Houses/House5.iff", TownFileKind.Other)]
    public void FileNamesAreCheckedStrictly(string path, TownFileKind kind) => Assert.Equal(kind, TownPaths.Classify(path).Kind);

    [Fact]
    public void ChatKeepsPlainTextOnly()
    {
        Assert.Equal("a b", Chat.Clean("  a \t\n b \u0000 "));
        Assert.Equal("", Chat.Clean("​‮\r\n"));
        Assert.Equal(TownProtocol.MaxChatLength, Chat.Clean(new string('x', 500)).Length);
        var emoji = Chat.Clean(new string('x', TownProtocol.MaxChatLength - 1) + "😀");
        Assert.False(char.IsHighSurrogate(emoji[^1]));
        Assert.Equal("Señor Bob", Chat.CleanName(" Señor Bob "));
        foreach (var bad in new[] { "", "   ", "...", new string('x', 25), "a\nb", "<b>", "a  b", null }) Assert.Null(Chat.CleanName(bad));
    }
}
