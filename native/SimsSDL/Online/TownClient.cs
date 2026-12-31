using System.Collections.Concurrent;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Net.WebSockets;
using SimsSimulation;
using SimsTown;

namespace SimsSDL.Online;

internal enum TownConnection { Connecting, Online, Reconnecting, Closed }

/// <summary>Why joining didn't work, in words for the player.</summary>
internal sealed class TownJoinException(string message, IReadOnlyList<string>? details = null, Exception? cause = null) : Exception(message, cause)
{
    internal IReadOnlyList<string> Details { get; } = details ?? [];
}

/// <summary>
/// A player's link to a town server. It keeps the connection up, moves files and hands every save over.
/// Events arrive on background threads. The game itself never waits for any of this.
/// </summary>
internal sealed class TownClient : IAsyncDisposable
{
    private static readonly TimeSpan[] RetryDelays = [TimeSpan.FromSeconds(1), TimeSpan.FromSeconds(2), TimeSpan.FromSeconds(5), TimeSpan.FromSeconds(10), TimeSpan.FromSeconds(15)];
    private static readonly TimeSpan ReplyTimeout = TimeSpan.FromSeconds(20);

    private readonly string dataRoot;
    private readonly TownAddress address;
    private readonly TownContent content;
    private readonly string joinCode;
    private readonly HttpClient http;
    private readonly CancellationTokenSource leaving = new();
    private readonly ConcurrentDictionary<string, TaskCompletionSource<ClaimReply>> replies = new();
    private readonly SemaphoreSlim sending = new(1, 1);
    // Only one of these runs at a time: sending saves, taking a household, giving it back or refreshing the town.
    private readonly SemaphoreSlim syncing = new(1, 1);
    private readonly SemaphoreSlim savesWaiting = new(0);
    private ClientWebSocket? socket;
    private Task? connectionLoop, uploadLoop;
    private volatile TownLogin login;
    private volatile bool leftOnPurpose;
    // The lot may still be open after its claim is gone. Whatever is saved from then on is only for the player.
    private volatile bool lostHousehold;
    private volatile string? waitingFor;
    private ClaimReply? claim;

    internal TownFolder Folder { get; private set; } = null!;
    internal TownRules Rules { get; private set; } = null!;
    internal string ServerName => login.ServerName;
    internal string PlayerId { get; private set; } = "";
    internal string PlayerName => login.PlayerName;
    internal TownConnection Connection { get; private set; } = TownConnection.Connecting;
    internal IReadOnlyList<TownPlayer> Players { get; private set; } = [];
    internal IReadOnlyList<TownClaim> Claims { get; private set; } = [];
    internal long TownVersion { get; private set; }
    /// <summary>The household this player has open, or null on the map.</summary>
    internal ClaimReply? Claim => claim;
    /// <summary>True until the server has confirmed every save.</summary>
    internal bool HasUnsentSaves { get; private set; }
    /// <summary>Set while a save is on hold because it involves a household someone else is playing.</summary>
    internal string? WaitingFor => waitingFor;

    internal event Action? StatusChanged;
    internal event Action<ChatLine>? ChatReceived;
    /// <summary>Something for the chat window that nobody said, such as who joined.</summary>
    internal event Action<string>? Noticed;
    /// <summary>The town changed on the server. Refresh the map when it's convenient.</summary>
    internal event Action? TownChanged;
    /// <summary>The household was lost. Carries a message and the folder with the player's own copy, if they had unsent changes.</summary>
    internal event Action<string, string?>? ClaimLost;
    /// <summary>The connection is over and won't come back by itself.</summary>
    internal event Action<string>? Closed;

    private TownClient(string dataRoot, TownAddress address, string playerName, string joinCode, TownContent content, HttpMessageHandler? handler)
    {
        this.dataRoot = dataRoot;
        this.address = address;
        this.content = content;
        this.joinCode = joinCode;
        // Only this address ever gets the login it issued.
        var known = TownFolder.KnownTowns(dataRoot).FirstOrDefault(town => town.Address == address.ToString());
        login = known is null ? new TownLogin("", "", address.ToString(), playerName, joinCode, "") : known with { PlayerName = playerName, JoinCode = joinCode };
        http = handler is null ? new HttpClient(new SocketsHttpHandler { AllowAutoRedirect = false, ConnectTimeout = TimeSpan.FromSeconds(10) }) : new HttpClient(handler);
        http.Timeout = TimeSpan.FromMinutes(5);
        http.MaxResponseContentBufferSize = 512 * 1024 * 1024;
    }

    /// <summary>Joins, hands over anything left from last time, and downloads the town.</summary>
    /// <exception cref="TownJoinException">With a reason to show the player.</exception>
    internal static async Task<TownClient> Join(string dataRoot, string addressText, string playerName, string joinCode, TownContent content,
        HttpMessageHandler? handler = null, CancellationToken cancel = default)
    {
        var address = TownAddress.Parse(addressText) ?? throw new TownJoinException("Enter the server’s address, such as 192.168.1.5 or sims.example.com.");
        var client = new TownClient(dataRoot, address, playerName.Trim(), joinCode.Trim(), content, handler);
        try
        {
            var welcome = await client.Connect(cancel);
            client.connectionLoop = Task.Run(() => client.StayConnected(welcome.Socket));
            await client.syncing.WaitAsync(cancel);
            try
            {
                await client.SettleLastSession(welcome.Message.Claim, cancel);
                await client.Refresh(0, cancel);
            }
            finally { client.syncing.Release(); }
            AtomicSaveCommitter.Committed += client.OnSaved;
            client.uploadLoop = Task.Run(client.SendSaves);
            return client;
        }
        catch (Exception error)
        {
            await client.DisposeAsync();
            if (error is TownJoinException || error is OperationCanceledException && cancel.IsCancellationRequested) throw;
            AppLog.Warn($"Joining {address} failed: {error.GetType().Name}: {error.Message}");
            throw new TownJoinException(error switch
            {
                IOException or UnauthorizedAccessException => "The town couldn’t be saved on this computer. Check that there’s enough free space.",
                InvalidDataException => "The server sent something that doesn’t look like a town.",
                _ => "Couldn’t reach the server. Check the address and that the server is running.",
            }, cause: error);
        }
    }

    // Connection

    private async Task<(ClientWebSocket Socket, Welcome Message)> Connect(CancellationToken cancel)
    {
        var next = new ClientWebSocket();
        try
        {
            next.Options.KeepAliveInterval = TimeSpan.FromSeconds(10);
            next.Options.KeepAliveTimeout = TimeSpan.FromSeconds(20);
            using var patience = CancellationTokenSource.CreateLinkedTokenSource(cancel, leaving.Token);
            patience.CancelAfter(TimeSpan.FromSeconds(20));
            await next.ConnectAsync(address.Socket(TownProtocol.SocketPath), patience.Token);
            await next.SendAsync(TownProtocol.Write(new Hello(TownProtocol.Version, login.PlayerName, joinCode, content, login.Token is { Length: > 0 } token ? token : null)),
                WebSocketMessageType.Text, true, patience.Token);
            switch (await Receive(next, patience.Token))
            {
                case Welcome { ServerId: not null } welcome:
                    Accept(welcome);
                    socket = next;
                    return (next, welcome);
                case Refused refused:
                    throw new TownJoinException(refused.Message, refused.Details);
                default:
                    throw new TownJoinException("That address didn’t answer like a Plumbob server.");
            }
        }
        catch
        {
            next.Dispose();
            throw;
        }
    }

    private void Accept(Welcome welcome)
    {
        // The id becomes a folder name, so it can't be taken on trust.
        if (welcome.ServerId.Length is < 8 or > 40 || !welcome.ServerId.All(char.IsAsciiLetterOrDigit)) throw new TownJoinException("That server sent an invalid id.");
        var first = Folder is null;
        if (!first && login.ServerId != welcome.ServerId) throw new TownJoinException("A different server is answering at this address now. Leave and join again.");
        login = login with { ServerId = welcome.ServerId, ServerName = CleanName(welcome.ServerName), Token = welcome.Token ?? login.Token };
        if (first)
        {
            Folder = new TownFolder(dataRoot, login);
            Rules = TownRules.Activate(Folder.Profile);
        }
        if (http.DefaultRequestHeaders.Authorization?.Parameter != login.Token) http.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", login.Token);
        PlayerId = welcome.PlayerId;
        Players = welcome.Players;
        TownVersion = welcome.TownVersion;
        Rules.AllowsCheats = welcome.Cheats;
        SetClaims(welcome.Claims);
        Connection = TownConnection.Online;
        if (first)
            foreach (var line in welcome.Chat) ChatBacklog.Add(line);
    }

    /// <summary>What was said before joining. Read it once, right after <see cref="Join"/>.</summary>
    internal List<ChatLine> ChatBacklog { get; } = [];

    private static string CleanName(string? name) => name is { Length: > 0 } ? name.Length > 64 ? name[..64] : name : "Town";

    private void SetClaims(IReadOnlyList<TownClaim> claims)
    {
        Claims = claims;
        var others = claims.Where(other => other.PlayerId != PlayerId).ToArray();
        Rules.SetBusy(others.Select(other => other.Family), others.SelectMany(other => other.Lots));
    }

    private async Task StayConnected(ClientWebSocket current)
    {
        var attempt = 0;
        while (true)
        {
            var goodbye = await ReadUntilClosed(current);
            foreach (var reply in replies.Values) reply.TrySetException(new IOException("The connection was lost."));
            current.Dispose();
            if (leaving.IsCancellationRequested) return;
            if (goodbye is not null) { Close(goodbye); return; }
            Connection = TownConnection.Reconnecting;
            Players = [];
            StatusChanged?.Invoke();
            Noticed?.Invoke("Lost the connection to the server. You can keep playing. Your saves will be sent once it’s back.");
            while (true)
            {
                try
                {
                    await Task.Delay(RetryDelays[Math.Min(attempt++, RetryDelays.Length - 1)], leaving.Token);
                    var (next, welcome) = await Connect(leaving.Token);
                    current = next;
                    attempt = 0;
                    StatusChanged?.Invoke();
                    Noticed?.Invoke("Reconnected.");
                    // Not awaited: it may have to wait for a reply that only this loop can read.
                    _ = Task.Run(() => ReconcileClaim(welcome.Claim));
                    break;
                }
                catch (TownJoinException error) { Close(error.Message); return; }
                catch (Exception error) when (error is WebSocketException or IOException or HttpRequestException) { }
                catch (OperationCanceledException) when (!leaving.IsCancellationRequested) { }
                catch (OperationCanceledException) { return; }
            }
        }
    }

    private void Close(string reason)
    {
        Connection = TownConnection.Closed;
        StatusChanged?.Invoke();
        Closed?.Invoke(reason);
    }

    private async Task<string?> ReadUntilClosed(ClientWebSocket current)
    {
        try
        {
            while (await Receive(current, leaving.Token) is { } message)
            {
                switch (message)
                {
                    case PlayersChanged players:
                        Players = players.Players;
                        StatusChanged?.Invoke();
                        if (players.Event is { Length: > 0 } what) Noticed?.Invoke(what);
                        break;
                    case ClaimsChanged claims:
                        var changed = claims.TownVersion != TownVersion;
                        TownVersion = claims.TownVersion;
                        SetClaims(claims.Claims);
                        // Whoever this player's save was waiting for may be done now.
                        if (waitingFor is not null) savesWaiting.Release();
                        StatusChanged?.Invoke();
                        if (changed) TownChanged?.Invoke();
                        break;
                    case ClaimReply reply when replies.TryRemove(reply.RequestId, out var waiting): waiting.TrySetResult(reply); break;
                    case ChatSaid { Line: not null } said: ChatReceived?.Invoke(said.Line); break;
                    case Notice notice: Noticed?.Invoke(notice.Text); break;
                    case Goodbye goodbye: return goodbye.Reason;
                }
            }
        }
        catch (Exception error) when (error is WebSocketException or IOException or OperationCanceledException or ObjectDisposedException) { }
        return null;
    }

    private static async Task<TownMessage?> Receive(ClientWebSocket from, CancellationToken cancel)
    {
        var buffer = new byte[16 * 1024];
        using var whole = new MemoryStream();
        while (true)
        {
            var part = await from.ReceiveAsync(buffer.AsMemory(), cancel);
            if (part.MessageType != WebSocketMessageType.Text || whole.Length + part.Count > TownProtocol.MaxHelloBytes) return null;
            whole.Write(buffer, 0, part.Count);
            if (part.EndOfMessage) return TownProtocol.Read(whole.GetBuffer().AsSpan(0, (int)whole.Length));
        }
    }

    private async Task Send(TownMessage message, CancellationToken cancel)
    {
        await sending.WaitAsync(cancel);
        try
        {
            if (Connection != TownConnection.Online || socket is not { State: WebSocketState.Open } open) throw new IOException("There’s no connection to the server right now.");
            await open.SendAsync(TownProtocol.Write(message), WebSocketMessageType.Text, true, cancel);
        }
        finally { sending.Release(); }
    }

    private async Task<ClaimReply> Ask(Func<string, TownMessage> message, CancellationToken cancel)
    {
        var id = Guid.NewGuid().ToString("N");
        var reply = replies[id] = new TaskCompletionSource<ClaimReply>(TaskCreationOptions.RunContinuationsAsynchronously);
        try
        {
            await Send(message(id), cancel);
            return await reply.Task.WaitAsync(ReplyTimeout, cancel);
        }
        catch (Exception error) when (error is IOException or WebSocketException or TimeoutException)
        {
            return new ClaimReply(id, false, 0, 0, 0, [], "There’s no connection to the server right now. Try again in a moment.");
        }
        finally { replies.TryRemove(id, out _); }
    }

    // Chat

    internal async Task Say(string text)
    {
        try { await Send(new ChatRequest(text), leaving.Token); }
        catch (Exception error) when (error is IOException or WebSocketException) { Noticed?.Invoke("Your message wasn’t sent because the connection was lost."); }
        catch (OperationCanceledException) { }
    }

    // Households

    /// <summary>Reserves a household and brings its files up to date. Open its lot only if this succeeds.</summary>
    internal async Task<ClaimReply> TakeHousehold(int family, CancellationToken cancel = default)
    {
        await syncing.WaitAsync(cancel);
        try
        {
            if (Folder.Unsent() is not null)
                return new ClaimReply("", false, 0, family, 0, [], waitingFor ?? "Your last save is still being sent. Try again in a moment.");
            var reply = await Ask(id => new ClaimRequest(id, family), cancel);
            if (!reply.Ok) return reply;
            try
            {
                await Refresh(reply.Claim, cancel);
            }
            catch (Exception error) when (error is HttpRequestException or IOException or InvalidDataException or OperationCanceledException)
            {
                AppLog.Warn($"Couldn't download household {family}: {error.Message}");
                await Ask(id => new ReleaseRequest(id, reply.Claim), CancellationToken.None);
                return reply with { Ok = false, Reason = "The household couldn’t be downloaded. Try again in a moment." };
            }
            claim = reply;
            Rules.SetClaim(checked((short)reply.House), reply.Lots);
            StatusChanged?.Invoke();
            return reply;
        }
        finally { syncing.Release(); }
    }

    /// <summary>Reserves a vacation lot before the household leaves for it.</summary>
    internal async Task<ClaimReply> TakeVacationLot(int lot, CancellationToken cancel = default)
    {
        if (claim is not { } current) return new ClaimReply("", false, 0, 0, 0, [], "Choose a household first.");
        if (current.Lots.Contains(lot)) return current;
        var reply = await Ask(id => new ClaimLotRequest(id, current.Claim, lot), cancel);
        if (reply.Ok && ReferenceEquals(claim, current))
        {
            claim = reply;
            Rules.SetClaim(checked((short)reply.House), reply.Lots);
        }
        return reply;
    }

    /// <summary>
    /// Sends the last save and gives the household back, then refreshes the map. Returns null when that's done, or why it
    /// has to wait. Waiting is safe: the upload loop finishes the job by itself.
    /// </summary>
    internal async Task<string?> ReturnHousehold(CancellationToken cancel = default)
    {
        leftOnPurpose = true;
        Rules.SetClaim(null, []);
        await syncing.WaitAsync(cancel);
        try { return await FinishLeaving(cancel); }
        finally { syncing.Release(); }
    }

    private async Task<string?> FinishLeaving(CancellationToken cancel)
    {
        if (claim is not { } current) { leftOnPurpose = false; return null; }
        if (await SendOne(cancel) is { } problem) { savesWaiting.Release(); return problem; }
        if (claim is null) { leftOnPurpose = false; return null; }
        var reply = await Ask(id => new ReleaseRequest(id, current.Claim), cancel);
        if (!reply.Ok && Connection != TownConnection.Online) { savesWaiting.Release(); return reply.Reason; }
        claim = null;
        leftOnPurpose = false;
        Folder.Detach();
        try { await Refresh(0, cancel); }
        catch (Exception error) when (error is HttpRequestException or IOException or InvalidDataException) { AppLog.Warn($"Couldn't refresh the town: {error.Message}"); }
        StatusChanged?.Invoke();
        return null;
    }

    /// <summary>Downloads whatever changed in the town. Does nothing while a household is open.</summary>
    internal async Task<bool> RefreshMap(CancellationToken cancel = default)
    {
        await syncing.WaitAsync(cancel);
        try
        {
            if (claim is not null || Folder.Claim != 0) return false;
            return await Refresh(0, cancel);
        }
        catch (Exception error) when (error is HttpRequestException or IOException or InvalidDataException)
        {
            AppLog.Warn($"Couldn't refresh the town: {error.Message}");
            return false;
        }
        finally { syncing.Release(); }
    }

    private async Task<bool> Refresh(long claimNumber, CancellationToken cancel)
    {
        using var either = CancellationTokenSource.CreateLinkedTokenSource(cancel, leaving.Token);
        for (var attempt = 0; ; attempt++)
        {
            using var manifestRequest = Request(HttpMethod.Get, TownProtocol.ManifestPath, claimNumber);
            using var manifestResponse = await http.SendAsync(manifestRequest, either.Token);
            manifestResponse.EnsureSuccessStatusCode();
            var manifest = await manifestResponse.Content.ReadFromJsonAsync<TownManifest>(TownProtocol.Json, either.Token) ?? throw new InvalidDataException("The server sent no file list.");
            var missing = Folder.Missing(manifest);
            var files = new Dictionary<string, byte[]>();
            var stale = false;
            foreach (var batch in missing.Chunk(TownProtocol.MaxSaveFiles / 2))
            {
                using var request = Request(HttpMethod.Post, TownProtocol.DownloadPath, claimNumber);
                var body = JsonSerializer.SerializeToUtf8Bytes(new DownloadRequest(batch), TownProtocol.Json);
                request.Content = new ByteArrayContent(body) { Headers = { ContentType = new MediaTypeHeaderValue("application/json") } };
                using var response = await http.SendAsync(request, either.Token);
                response.EnsureSuccessStatusCode();
                stale |= response.Headers.TryGetValues("X-Town-Version", out var version) && version.FirstOrDefault() != manifest.TownVersion.ToString(CultureInfo.InvariantCulture);
                foreach (var (path, data) in FileBundle.Read(await response.Content.ReadAsByteArrayAsync(either.Token)).Files) files[path] = data;
            }
            // Someone saved between the list and the files. Start again so the town can't be a mix of two moments.
            if (stale && attempt < 5) continue;
            if (missing.Any(path => !files.ContainsKey(path))) throw new InvalidDataException("The server left out some files.");
            Folder.Apply(claimNumber, manifest, files);
            lostHousehold = false;
            TownVersion = Math.Max(TownVersion, manifest.TownVersion);
            return missing.Count > 0;
        }
    }

    private HttpRequestMessage Request(HttpMethod method, string path, long claimNumber)
    {
        var request = new HttpRequestMessage(method, address.Http(path));
        if (claimNumber != 0) request.Headers.Add(TownProtocol.ClaimHeader, claimNumber.ToString(CultureInfo.InvariantCulture));
        return request;
    }

    // Saves

    private void OnSaved(string root, IReadOnlyCollection<string> written, IReadOnlyCollection<string> deleted)
    {
        if (TownFolder.IsApplying || root != Path.GetFullPath(Folder.Profile) && root != Path.GetFullPath(Folder.UserData)) return;
        if (lostHousehold)
        {
            // The save itself is already on disk. Trouble copying it mustn't make the game report it as failed.
            try
            {
                var copy = Folder.Rescue(ServerName);
                Noticed?.Invoke($"Saved a copy for you in {copy}.");
            }
            catch (Exception error) when (error is IOException or UnauthorizedAccessException) { AppLog.Warn($"Couldn't copy a save: {error.Message}"); }
            return;
        }
        HasUnsentSaves = true;
        savesWaiting.Release();
    }

    private async Task SendSaves()
    {
        var retry = 0;
        while (!leaving.IsCancellationRequested)
        {
            try
            {
                // Also looks now and then without being told, in case the last try failed.
                await savesWaiting.WaitAsync(retry == 0 ? TimeSpan.FromSeconds(30) : RetryDelays[Math.Min(retry - 1, RetryDelays.Length - 1)], leaving.Token);
                while (savesWaiting.Wait(0)) { }
                if (Connection != TownConnection.Online || claim is null) { retry = 0; continue; }
                await syncing.WaitAsync(leaving.Token);
                try
                {
                    var problem = leftOnPurpose ? await FinishLeaving(leaving.Token) : await SendOne(leaving.Token);
                    retry = problem is null || waitingFor is not null ? 0 : retry + 1;
                }
                finally { syncing.Release(); }
            }
            catch (OperationCanceledException) when (leaving.IsCancellationRequested) { return; }
            catch (Exception error) when (error is IOException or UnauthorizedAccessException or OperationCanceledException)
            {
                AppLog.Warn($"Sending a save failed: {error.Message}");
                retry++;
            }
        }
    }

    // Returns null once the server has everything, or why it doesn't yet.
    private async Task<string?> SendOne(CancellationToken cancel)
    {
        while (Folder.Unsent() is { } bundle)
        {
            HasUnsentSaves = true;
            StatusChanged?.Invoke();
            var number = Folder.Claim;
            var body = bundle.Write();
            using var request = Request(HttpMethod.Post, TownProtocol.UploadPath, number);
            // The same content always gets the same id, so sending it again after a lost reply changes nothing.
            request.Headers.Add(TownProtocol.SaveIdHeader, FileBundle.Hash(body)[..40]);
            request.Content = new ByteArrayContent(body);
            HttpResponseMessage response;
            try { response = await http.SendAsync(request, cancel); }
            catch (HttpRequestException) { return "The server can’t be reached right now."; }
            catch (OperationCanceledException) when (!cancel.IsCancellationRequested) { return "The server is taking too long to answer."; }
            using (response)
            {
                if (response.IsSuccessStatusCode)
                {
                    waitingFor = null;
                    Folder.Confirm(bundle);
                    continue;
                }
                if (response.StatusCode is not (HttpStatusCode.Conflict or HttpStatusCode.UnprocessableEntity or HttpStatusCode.RequestEntityTooLarge or HttpStatusCode.Unauthorized or HttpStatusCode.BadRequest))
                    return "The server had a problem with the save.";
                SaveRefused? refused = null;
                try { refused = await response.Content.ReadFromJsonAsync<SaveRefused>(TownProtocol.Json, cancel); }
                catch (Exception error) when (error is JsonException or NotSupportedException) { }
                if (refused?.Code == SaveRefused.Waiting)
                {
                    if (waitingFor != refused.Message) Noticed?.Invoke(refused.Message);
                    return waitingFor = refused.Message;
                }
                LoseClaim(refused?.Code == SaveRefused.ClaimLost
                    ? "Your household was released while you were away, and the server has moved on without your last save."
                    : "The server couldn’t accept your last save.");
                return null;
            }
        }
        HasUnsentSaves = false;
        StatusChanged?.Invoke();
        return null;
    }

    private void LoseClaim(string message)
    {
        var copy = Folder.Unsent() is null ? null : Folder.Rescue(ServerName);
        Folder.Detach();
        claim = null;
        waitingFor = null;
        HasUnsentSaves = false;
        leftOnPurpose = false;
        lostHousehold = true;
        RescuedLastSession = copy;
        Rules.SetClaim(null, []);
        StatusChanged?.Invoke();
        ClaimLost?.Invoke(message, copy);
    }

    private async Task ReconcileClaim(ClaimReply? held)
    {
        try
        {
            await syncing.WaitAsync(leaving.Token);
            try
            {
                if (claim is { } mine && held?.Claim != mine.Claim) LoseClaim("You were away too long, so your household was given to someone else.");
            }
            finally { syncing.Release(); }
            savesWaiting.Release();
            TownChanged?.Invoke();
        }
        catch (OperationCanceledException) { }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException) { AppLog.Warn($"Couldn't check the household after reconnecting: {error.Message}"); }
    }

    // The game may have closed or crashed with a household open. Send what it left, then start from the map.
    private async Task SettleLastSession(ClaimReply? held, CancellationToken cancel)
    {
        if (Folder.Claim != 0 && Folder.Unsent() is not null)
        {
            if (held?.Claim != Folder.Claim) RescuedLastSession = Folder.Rescue(ServerName);
            else
            {
                claim = held;
                // The town can't be opened over a save that's still wanted. It stays here until it can be sent.
                if (await SendOne(cancel) is { } problem)
                    throw new TownJoinException($"Your last save hasn’t been sent yet. {problem} It’s safe on this computer, so try joining again later.");
            }
        }
        claim = null;
        waitingFor = null;
        HasUnsentSaves = false;
        Folder.Detach();
        if (held is not null) await Ask(id => new ReleaseRequest(id, held.Claim), cancel);
    }

    /// <summary>Where a save from last time went, if the server couldn't take it anymore.</summary>
    internal string? RescuedLastSession { get; private set; }

    // Leaving

    /// <summary>Tries to hand over the last save before the game closes. Anything left is sent next time.</summary>
    internal async Task Leave(TimeSpan patience)
    {
        using var limit = new CancellationTokenSource(patience);
        try { await ReturnHousehold(limit.Token); }
        catch (OperationCanceledException) { }
        await DisposeAsync();
    }

    public async ValueTask DisposeAsync()
    {
        AtomicSaveCommitter.Committed -= OnSaved;
        if (leaving.IsCancellationRequested) return;
        if (socket is { State: WebSocketState.Open } open)
        {
            try
            {
                using var limit = new CancellationTokenSource(TimeSpan.FromSeconds(2));
                await sending.WaitAsync(limit.Token);
                await open.CloseOutputAsync(WebSocketCloseStatus.NormalClosure, null, limit.Token);
            }
            catch (Exception error) when (error is WebSocketException or IOException or OperationCanceledException or ObjectDisposedException) { }
        }
        await leaving.CancelAsync();
        foreach (var loop in new[] { connectionLoop, uploadLoop })
            if (loop is not null) await loop;
        socket?.Dispose();
        http.Dispose();
        Connection = TownConnection.Closed;
    }
}
