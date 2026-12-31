using System.Text.Json;
using System.Text.Json.Serialization;

namespace SimsTown;

/// <summary>What a Plumbob client and a town server agree on. Raise <see cref="Version"/> for any change an older peer would misread.</summary>
public static class TownProtocol
{
    public const int Version = 1;

    public const string SocketPath = "/town";
    public const string ManifestPath = "/town/files";
    public const string DownloadPath = "/town/download";
    public const string UploadPath = "/town/save";
    public const string AdminPath = "/town/admin";
    public const string HealthPath = "/healthz";

    /// <summary>Names the claim a download or upload belongs to.</summary>
    public const string ClaimHeader = "X-Town-Claim";
    /// <summary>Lets the server recognise a save it already merged when the reply got lost.</summary>
    public const string SaveIdHeader = "X-Town-Save";

    public const int MaxChatLength = 200;
    public const int ChatHistory = 50;
    public const int MaxNameLength = 24;
    /// <summary>A hello lists every custom content file, so it's far bigger than anything sent later.</summary>
    public const int MaxHelloBytes = 8 * 1024 * 1024;
    public const int MaxMessageBytes = 16 * 1024;
    public const long MaxSaveBytes = 128L * 1024 * 1024;
    public const int MaxSaveFiles = 512;

    public static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
        AllowOutOfOrderMetadataProperties = true,
    };

    public static byte[] Write(TownMessage message) => JsonSerializer.SerializeToUtf8Bytes(message, Json);

    public static TownMessage? Read(ReadOnlySpan<byte> data)
    {
        try { return JsonSerializer.Deserialize<TownMessage>(data, Json); }
        catch (Exception error) when (error is JsonException or NotSupportedException) { return null; }
    }
}

/// <summary>One custom content file and a hash of its bytes.</summary>
public sealed record ContentFile(string Name, string Hash);

/// <summary>Everything that decides which objects a player's game knows. A lot saved without one of them would lose it.</summary>
public sealed record TownContent(
    string Engine,
    IReadOnlyList<string> Expansions,
    IReadOnlyList<string> Packs,
    string PackFingerprint,
    IReadOnlyList<ContentFile> Files);

public sealed record TownPlayer(string Id, string Name, bool Away = false);

/// <summary>A household somebody is playing. <see cref="Lots"/> starts with its home and gains a vacation lot during a trip.</summary>
public sealed record TownClaim(int Family, IReadOnlyList<int> Lots, string PlayerId, string PlayerName, bool Away = false);

/// <summary><see cref="Scope"/> is "server" today. "lot" and "direct" are reserved for live visits.</summary>
public sealed record ChatLine(long Id, string Scope, string Sender, string Text, DateTimeOffset Time)
{
    public const string ServerScope = "server";
    public const string LotScope = "lot";
    public const string DirectScope = "direct";
}

public sealed record TownFile(string Path, long Size, string Hash);

public sealed record TownManifest(long TownVersion, IReadOnlyList<TownFile> Files);

public sealed record DownloadRequest(IReadOnlyList<string> Paths);

/// <summary><see cref="Skipped"/> lists files the server chose not to take, such as another family's character.</summary>
public sealed record SaveAccepted(long TownVersion, IReadOnlyList<string> Skipped);

public sealed record SaveRefused(string Code, string Message)
{
    /// <summary>The household belongs to someone else now, or the claim ran out.</summary>
    public const string ClaimLost = "claimLost";
    /// <summary>The save moves a Sim whose household is in use. Sending it again later will work.</summary>
    public const string Waiting = "waiting";
    public const string Invalid = "invalid";
}

[JsonPolymorphic(TypeDiscriminatorPropertyName = "type")]
[JsonDerivedType(typeof(Hello), "hello")]
[JsonDerivedType(typeof(Welcome), "welcome")]
[JsonDerivedType(typeof(Refused), "refused")]
[JsonDerivedType(typeof(PlayersChanged), "players")]
[JsonDerivedType(typeof(ClaimsChanged), "claims")]
[JsonDerivedType(typeof(ClaimRequest), "claim")]
[JsonDerivedType(typeof(ClaimLotRequest), "claimLot")]
[JsonDerivedType(typeof(ReleaseRequest), "release")]
[JsonDerivedType(typeof(ClaimReply), "claimed")]
[JsonDerivedType(typeof(ChatRequest), "say")]
[JsonDerivedType(typeof(ChatSaid), "chat")]
[JsonDerivedType(typeof(Notice), "notice")]
[JsonDerivedType(typeof(Goodbye), "goodbye")]
public abstract record TownMessage;

// Client to server

public sealed record Hello(int Protocol, string Name, string JoinCode, TownContent Content, string? Token = null) : TownMessage;

public sealed record ClaimRequest(string RequestId, int Family) : TownMessage;

/// <summary>Adds a vacation lot to a claim before the household leaves for it.</summary>
public sealed record ClaimLotRequest(string RequestId, long Claim, int Lot) : TownMessage;

/// <summary>Gives a household back once its last save has arrived.</summary>
public sealed record ReleaseRequest(string RequestId, long Claim) : TownMessage;

public sealed record ChatRequest(string Text, string Scope = ChatLine.ServerScope) : TownMessage;

// Server to client

/// <summary><see cref="Token"/> is only sent the first time a player joins. The server keeps nothing but its hash.</summary>
public sealed record Welcome(
    string ServerId,
    string ServerName,
    string PlayerId,
    string? Token,
    long TownVersion,
    bool Cheats,
    IReadOnlyList<TownPlayer> Players,
    IReadOnlyList<TownClaim> Claims,
    IReadOnlyList<ChatLine> Chat,
    ClaimReply? Claim = null) : TownMessage;

public sealed record Refused(string Code, string Message, IReadOnlyList<string>? Details = null) : TownMessage
{
    public const string WrongProtocol = "protocol";
    public const string WrongCode = "joinCode";
    public const string WrongContent = "content";
    public const string BadName = "name";
    public const string NameTaken = "nameTaken";
    public const string Banned = "banned";
    public const string Full = "full";
    public const string TooManyTries = "tooManyTries";
}

/// <summary><see cref="Event"/> says who just joined or left, for the chat window.</summary>
public sealed record PlayersChanged(IReadOnlyList<TownPlayer> Players, string? Event = null) : TownMessage;

public sealed record ClaimsChanged(IReadOnlyList<TownClaim> Claims, long TownVersion) : TownMessage;

public sealed record ClaimReply(string RequestId, bool Ok, long Claim, int Family, int House, IReadOnlyList<int> Lots, string? Reason = null) : TownMessage;

public sealed record ChatSaid(ChatLine Line) : TownMessage;

public sealed record Notice(string Text) : TownMessage;

/// <summary>The server is ending the connection on purpose, so the client shouldn't reconnect by itself.</summary>
public sealed record Goodbye(string Reason) : TownMessage;
