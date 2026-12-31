using System.Net.WebSockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading.Channels;
using Microsoft.Extensions.Logging;

namespace SimsTown.Server.Hosting;

/// <summary>Everyone who's connected, and what gets sent to them.</summary>
public sealed class TownHub
{
    private const int MostWrongCodes = 8;
    private static readonly TimeSpan WrongCodeWindow = TimeSpan.FromMinutes(1);
    private static readonly TimeSpan HelloTimeout = TimeSpan.FromSeconds(20);
    // Generous for a person, cheap for the server. Only a broken or hostile client gets near it.
    private const int MostMessagesPerSecond = 20;

    private readonly TownStore store;
    private readonly TownOptions options;
    private readonly Chat chat;
    private readonly TimeProvider clock;
    private readonly ILogger log;
    private readonly Lock gate = new();
    private readonly Dictionary<string, Connection> online = [];
    private readonly Dictionary<string, Queue<DateTimeOffset>> wrongCodes = [];

    public TownHub(TownStore store, TownOptions options, Chat chat, ILogger<TownHub> log, TimeProvider? clock = null)
    {
        (this.store, this.options, this.chat, this.log) = (store, options, chat, log);
        this.clock = clock ?? TimeProvider.System;
        store.Changed += SendClaims;
    }

    private sealed class Connection(WebSocket socket, string playerId, string name)
    {
        // Someone who stops reading gets disconnected instead of holding messages for everyone else in memory.
        private readonly Channel<TownMessage> outgoing = Channel.CreateBounded<TownMessage>(256);
        public string PlayerId => playerId;
        public string Name => name;
        public CancellationTokenSource Closing { get; } = new();

        public void Send(TownMessage message)
        {
            if (!outgoing.Writer.TryWrite(message)) Drop();
        }

        public void Finish(TownMessage? last)
        {
            if (last is not null) outgoing.Writer.TryWrite(last);
            outgoing.Writer.TryComplete();
        }

        /// <summary>Gives the last message a moment to go out, then closes whether or not the other side is listening.</summary>
        public void FinishSoon(TownMessage? last)
        {
            Finish(last);
            // The connection can be done and cleaned up before this line. Then there's nothing left to hurry along.
            try { Closing.CancelAfter(TimeSpan.FromSeconds(3)); } catch (ObjectDisposedException) { }
        }

        public void Drop()
        {
            outgoing.Writer.TryComplete();
            try { Closing.Cancel(); } catch (ObjectDisposedException) { }
        }

        public async Task WriteLoop()
        {
            try
            {
                await foreach (var message in outgoing.Reader.ReadAllAsync(Closing.Token))
                    await socket.SendAsync(TownProtocol.Write(message), WebSocketMessageType.Text, true, Closing.Token);
                using var patience = new CancellationTokenSource(TimeSpan.FromSeconds(3));
                await socket.CloseOutputAsync(WebSocketCloseStatus.NormalClosure, null, patience.Token);
            }
            catch (Exception error) when (error is OperationCanceledException or WebSocketException or ObjectDisposedException or IOException) { }
            Drop();
        }
    }

    public async Task Serve(WebSocket socket, string address, CancellationToken stopping)
    {
        Hello? hello;
        using (var patience = CancellationTokenSource.CreateLinkedTokenSource(stopping))
        {
            patience.CancelAfter(HelloTimeout);
            try { hello = await Receive(socket, TownProtocol.MaxHelloBytes, patience.Token) as Hello; }
            catch (Exception error) when (error is OperationCanceledException or WebSocketException) { return; }
        }
        var (playerId, name, token, refusal) = Admit(hello, address);
        if (refusal is not null)
        {
            log.LogInformation("Turned someone away: {Code}.", refusal.Code);
            await Refuse(socket, refusal, stopping);
            return;
        }

        var claim = store.PlayerArrived(playerId);
        var connection = new Connection(socket, playerId, name);
        Connection? replaced;
        lock (gate)
        {
            online.Remove(playerId, out replaced);
            online[playerId] = connection;
            // Queued before anyone else can broadcast, so it's always the first thing a player hears and nothing after it is missed.
            connection.Send(new Welcome(store.ServerId, options.Name, playerId, token, store.TownVersion, options.Cheats, Players(), store.Claims(), chat.History, claim));
        }
        replaced?.FinishSoon(new Goodbye("You joined from somewhere else."));

        var writing = connection.WriteLoop();
        log.LogInformation("{Name} joined.", name);
        SendPlayers(replaced is null ? $"{name} joined." : null);
        try
        {
            using var either = CancellationTokenSource.CreateLinkedTokenSource(stopping, connection.Closing.Token);
            await ReadLoop(socket, connection, either.Token);
        }
        catch (Exception error) when (error is OperationCanceledException or WebSocketException or IOException) { }
        finally
        {
            bool gone;
            lock (gate) gone = online.GetValueOrDefault(playerId) == connection && online.Remove(playerId);
            connection.FinishSoon(null);
            await writing;
            connection.Closing.Dispose();
            if (gone)
            {
                store.PlayerLeft(playerId);
                log.LogInformation("{Name} left.", name);
                SendPlayers($"{name} left.");
            }
        }
    }

    private readonly record struct Admission(string Id, string Name, string? Token, Refused? Refusal = null);

    private Admission Admit(Hello? hello, string address)
    {
        static Admission No(string code, string message, IReadOnlyList<string>? details = null) => new("", "", null, new Refused(code, message, details));

        if (hello is not { JoinCode: not null, Content: { Engine: not null, Expansions: not null, Packs: not null, PackFingerprint: not null, Files: not null } })
            return No(Refused.WrongProtocol, "The server doesn’t understand this version of the game.");
        if (hello.Protocol != TownProtocol.Version)
            return No(Refused.WrongProtocol, hello.Protocol < TownProtocol.Version ? "This server is newer than your game. Update Plumbob Engine and try again." : "Your game is newer than this server. Ask whoever runs it to update.");
        if (TooManyWrongCodes(address, add: false)) return No(Refused.TooManyTries, "Too many wrong join codes. Wait a minute and try again.");
        if (!CryptographicOperations.FixedTimeEquals(SHA256.HashData(Encoding.UTF8.GetBytes(hello.JoinCode.Trim())), SHA256.HashData(Encoding.UTF8.GetBytes(options.JoinCode.Trim()))))
        {
            TooManyWrongCodes(address, add: true);
            return No(Refused.WrongCode, "That join code isn’t right.");
        }
        var known = store.FindPlayer(hello.Token);
        if (known is not null && store.Player(known).Banned) return No(Refused.Banned, "You’ve been banned from this server.");
        if (Chat.CleanName(hello.Name) is not { } name) return No(Refused.BadName, $"Choose a name with up to {TownProtocol.MaxNameLength} letters, numbers or spaces.");
        if (store.NameTaken(name, known)) return No(Refused.NameTaken, $"Someone else on this server is called {name}. Choose another name.");
        lock (gate)
            if (online.Count >= options.MaxPlayers && (known is null || !online.ContainsKey(known))) return No(Refused.Full, "The server is full.");
        if (store.CompareContent(hello.Content) is { Count: > 0 } differences)
            return No(Refused.WrongContent, "Your game doesn’t match the server’s. Playing anyway could delete objects from people’s lots.", differences);
        if (known is null)
        {
            var (id, token) = store.AddPlayer(name);
            return new Admission(id, name, token);
        }
        if (store.Player(known).Name != name) store.UpdatePlayer(known, player => player.Name = name);
        return new Admission(known, name, null);
    }

    private bool TooManyWrongCodes(string address, bool add)
    {
        lock (gate)
        {
            var now = clock.GetUtcNow();
            foreach (var (key, times) in wrongCodes.ToArray())
            {
                while (times.TryPeek(out var oldest) && now - oldest >= WrongCodeWindow) times.Dequeue();
                if (times.Count == 0) wrongCodes.Remove(key);
            }
            if (add)
            {
                if (!wrongCodes.TryGetValue(address, out var mine)) wrongCodes[address] = mine = new();
                mine.Enqueue(now);
            }
            return wrongCodes.GetValueOrDefault(address)?.Count >= MostWrongCodes;
        }
    }

    private static async Task Refuse(WebSocket socket, Refused message, CancellationToken stopping)
    {
        try
        {
            using var patience = CancellationTokenSource.CreateLinkedTokenSource(stopping);
            patience.CancelAfter(TimeSpan.FromSeconds(5));
            await socket.SendAsync(TownProtocol.Write(message), WebSocketMessageType.Text, true, patience.Token);
            await socket.CloseAsync(WebSocketCloseStatus.PolicyViolation, message.Code, patience.Token);
        }
        catch (Exception error) when (error is OperationCanceledException or WebSocketException or IOException) { }
    }

    private async Task ReadLoop(WebSocket socket, Connection connection, CancellationToken cancel)
    {
        var second = clock.GetTimestamp();
        var count = 0;
        while (await Receive(socket, TownProtocol.MaxMessageBytes, cancel) is { } message)
        {
            if (clock.GetElapsedTime(second) >= TimeSpan.FromSeconds(1)) (second, count) = (clock.GetTimestamp(), 0);
            if (++count > MostMessagesPerSecond)
            {
                log.LogWarning("Disconnected {Name} for flooding.", connection.Name);
                connection.Finish(new Goodbye("You were disconnected for sending too much at once."));
                return;
            }
            switch (message)
            {
                case ChatRequest { Text: not null, Scope: ChatLine.ServerScope } said: Say(connection, said.Text); break;
                case ClaimRequest { RequestId: not null } claim: connection.Send(store.Claim(claim.RequestId, connection.PlayerId, claim.Family)); break;
                case ClaimLotRequest { RequestId: not null } lot: connection.Send(store.ClaimLot(lot.RequestId, connection.PlayerId, lot.Claim, lot.Lot)); break;
                case ReleaseRequest { RequestId: not null } release: connection.Send(store.Release(release.RequestId, connection.PlayerId, release.Claim)); break;
            }
        }
    }

    private void Say(Connection connection, string text)
    {
        if (store.Player(connection.PlayerId).Muted)
        {
            connection.Send(new Notice("You’ve been muted, so nobody can see your messages."));
            return;
        }
        var (line, problem) = chat.Say(connection.PlayerId, connection.Name, text);
        if (problem is not null) connection.Send(new Notice(problem));
        if (line is not null) Broadcast(new ChatSaid(line));
    }

    // Null means the peer closed, sent something too big or stopped making sense. All three end the connection.
    private static async Task<TownMessage?> Receive(WebSocket socket, int limit, CancellationToken cancel)
    {
        var buffer = new byte[16 * 1024];
        using var whole = new MemoryStream();
        while (true)
        {
            var part = await socket.ReceiveAsync(buffer.AsMemory(), cancel);
            if (part.MessageType != WebSocketMessageType.Text || whole.Length + part.Count > limit) return null;
            whole.Write(buffer, 0, part.Count);
            if (part.EndOfMessage) return TownProtocol.Read(whole.GetBuffer().AsSpan(0, (int)whole.Length));
        }
    }

    private Connection[] Everyone { get { lock (gate) return online.Values.ToArray(); } }

    public void Broadcast(TownMessage message)
    {
        foreach (var connection in Everyone) connection.Send(message);
    }

    /// <summary>People who are here, plus anyone whose household is being held for them.</summary>
    public IReadOnlyList<TownPlayer> Players()
    {
        var here = Everyone.Select(connection => new TownPlayer(connection.PlayerId, connection.Name)).ToList();
        foreach (var claim in store.Claims())
            if (claim.Away && here.All(player => player.Id != claim.PlayerId)) here.Add(new TownPlayer(claim.PlayerId, claim.PlayerName, Away: true));
        return here.OrderBy(player => player.Name, StringComparer.OrdinalIgnoreCase).ToArray();
    }

    private void SendPlayers(string? what) => Broadcast(new PlayersChanged(Players(), what));
    private void SendClaims() => Broadcast(new ClaimsChanged(store.Claims(), store.TownVersion));

    public void Expire()
    {
        if (store.ExpireClaims() is not { Count: > 0 } expired) return;
        foreach (var player in expired) log.LogInformation("{Name} didn't come back in time, so their household is free again.", store.Player(player).Name);
        SendPlayers(null);
    }

    public bool Kick(string playerId, string reason)
    {
        Connection? connection;
        lock (gate) connection = online.GetValueOrDefault(playerId);
        connection?.FinishSoon(new Goodbye(reason));
        return connection is not null;
    }

    public void KickEveryone(string reason)
    {
        foreach (var connection in Everyone) Kick(connection.PlayerId, reason);
    }

    /// <summary>Ends every connection without a goodbye, so games reconnect by themselves once the server is back.</summary>
    public void DropEveryone()
    {
        foreach (var connection in Everyone) connection.Finish(null);
    }
}
