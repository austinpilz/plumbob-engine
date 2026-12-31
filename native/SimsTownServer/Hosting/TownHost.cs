using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace SimsTown.Server.Hosting;

/// <summary>Puts the town on the network.</summary>
public static class TownHost
{
    public static string EngineVersion =>
        typeof(TownHost).Assembly.GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion ?? "unknown";

    public static string AdminKeyPath(TownOptions options) => Path.Combine(options.DataFolder, "admin.key");

    public static WebApplication Build(TownOptions options, TimeProvider? clock = null, Action<ILoggingBuilder>? logging = null)
    {
        // An empty builder ignores appsettings.json and ASPNETCORE_ variables, so the one configuration file is the whole story.
        var builder = WebApplication.CreateEmptyBuilder(new WebApplicationOptions { ApplicationName = typeof(TownHost).Assembly.GetName().Name });
        builder.WebHost.UseKestrelCore().ConfigureKestrel(server =>
        {
            server.AddServerHeader = false;
            server.Limits.MaxRequestBodySize = TownProtocol.MaxSaveBytes;
            // Far more than a full town needs, and few enough that strangers can't use up the memory.
            server.Limits.MaxConcurrentConnections = 256;
            server.Limits.MaxConcurrentUpgradedConnections = options.MaxPlayers * 2 + 16;
            server.Listen(IPAddress.Parse(options.Listen), options.Port);
        });
        if (logging is not null) logging(builder.Logging);
        else
            builder.Logging.AddSimpleConsole(console => { console.SingleLine = true; console.TimestampFormat = "yyyy-MM-dd HH:mm:ss "; })
                .AddFilter("Microsoft", LogLevel.Warning).AddFilter("System", LogLevel.Warning);
        // Lets systemd or Docker give everyone time to finish a save that's arriving.
        builder.Services.Configure<HostOptions>(host => host.ShutdownTimeout = TimeSpan.FromSeconds(20));
        builder.Services.AddRoutingCore();
        builder.Services.AddSingleton(options);
        builder.Services.AddSingleton(clock ?? TimeProvider.System);
        builder.Services.AddSingleton<TownStore>();
        builder.Services.AddSingleton<Chat>();
        builder.Services.AddSingleton<TownHub>();
        builder.Services.AddSingleton(services => new AdminConsole(services.GetRequiredService<TownStore>(), services.GetRequiredService<TownHub>(),
            services.GetRequiredService<Chat>(), services.GetRequiredService<IHostApplicationLifetime>().StopApplication));
        builder.Services.AddHostedService<ClaimTimer>();

        var app = builder.Build();
        var store = app.Services.GetRequiredService<TownStore>();
        var hub = app.Services.GetRequiredService<TownHub>();
        var adminKey = NewAdminKey(options);

        if (options.TrustedProxies.Length > 0)
        {
            var forwarded = new ForwardedHeadersOptions { ForwardedHeaders = ForwardedHeaders.XForwardedFor };
            forwarded.KnownProxies.Clear();
            forwarded.KnownNetworks.Clear();
            foreach (var proxy in options.TrustedProxies) forwarded.KnownProxies.Add(IPAddress.Parse(proxy));
            app.UseForwardedHeaders(forwarded);
        }
        app.UseWebSockets(new WebSocketOptions { KeepAliveInterval = TimeSpan.FromSeconds(10), KeepAliveTimeout = TimeSpan.FromSeconds(20) });
        app.UseRouting();

        var stopping = app.Lifetime.ApplicationStopping;
        stopping.Register(hub.DropEveryone);

        app.MapGet(TownProtocol.HealthPath, () => Results.Json(new { status = "ok", engine = EngineVersion, protocol = TownProtocol.Version, players = hub.Players().Count(player => !player.Away) }, TownProtocol.Json));
        app.MapGet(TownProtocol.SocketPath, async context =>
        {
            if (!context.WebSockets.IsWebSocketRequest)
            {
                context.Response.StatusCode = StatusCodes.Status426UpgradeRequired;
                await context.Response.WriteAsync("This is a Plumbob town server. Join it from the game.");
                return;
            }
            using var socket = await context.WebSockets.AcceptWebSocketAsync();
            await hub.Serve(socket, context.Connection.RemoteIpAddress?.ToString() ?? "", stopping);
        });
        Task<IResult> Manifest(string player, long? claim) => Task.FromResult(Results.Json(store.Manifest(player, claim), TownProtocol.Json));
        app.MapGet(TownProtocol.ManifestPath, context => Answer(context, store, Manifest));
        app.MapPost(TownProtocol.DownloadPath, context => Answer(context, store, async (player, claim) =>
        {
            if (context.Request.ContentLength is not (> 0 and <= 1024 * 1024)) return Results.StatusCode(StatusCodes.Status413PayloadTooLarge);
            var request = await context.Request.ReadFromJsonAsync<DownloadRequest>(TownProtocol.Json, context.RequestAborted);
            var (version, body) = store.Download(player, claim, request?.Paths ?? []);
            context.Response.Headers["X-Town-Version"] = version.ToString(System.Globalization.CultureInfo.InvariantCulture);
            return Results.Bytes(body);
        }));
        app.MapPost(TownProtocol.UploadPath, context => Answer(context, store, async (player, claim) =>
        {
            if (claim is not { } number || context.Request.Headers[TownProtocol.SaveIdHeader].ToString() is not { Length: > 0 and <= 64 } saveId)
                return Refusal(StatusCodes.Status400BadRequest, SaveRefused.Invalid, "The save is missing its claim.");
            if (context.Request.ContentLength is not (> 0 and <= TownProtocol.MaxSaveBytes)) return Results.StatusCode(StatusCodes.Status413PayloadTooLarge);
            var body = new byte[(int)context.Request.ContentLength];
            await context.Request.Body.ReadExactlyAsync(body, context.RequestAborted);
            return Results.Json(store.Save(player, number, saveId, body), TownProtocol.Json);
        }));
        app.MapPost(TownProtocol.AdminPath, async context =>
        {
            // The key alone would do. Checking where the request came from as well keeps this off the internet behind a proxy.
            var local = context.Connection.RemoteIpAddress is { } from && (IPAddress.IsLoopback(from) || from.Equals(context.Connection.LocalIpAddress)) && !context.Request.Headers.ContainsKey("X-Forwarded-For");
            if (!local || !CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(BearerToken(context) ?? ""), Encoding.UTF8.GetBytes(adminKey)))
            {
                context.Response.StatusCode = StatusCodes.Status404NotFound;
                return;
            }
            using var reader = new StreamReader(context.Request.Body);
            var buffer = new char[4096];
            var length = await reader.ReadBlockAsync(buffer);
            await context.Response.WriteAsync(app.Services.GetRequiredService<AdminConsole>().Run(new string(buffer, 0, length)));
        });
        return app;
    }

    private static string? BearerToken(HttpContext context) =>
        context.Request.Headers.Authorization.ToString() is { } header && header.StartsWith("Bearer ", StringComparison.Ordinal) ? header["Bearer ".Length..].Trim() : null;

    private static IResult Refusal(int status, string code, string message) => Results.Json(new SaveRefused(code, message), TownProtocol.Json, statusCode: status);

    private static async Task Answer(HttpContext context, TownStore store, Func<string, long?, Task<IResult>> handle)
    {
        IResult result;
        if (store.FindPlayer(BearerToken(context)) is not { } player || store.Player(player).Banned) result = Results.StatusCode(StatusCodes.Status401Unauthorized);
        else
        {
            long? claim = long.TryParse(context.Request.Headers[TownProtocol.ClaimHeader], out var number) ? number : null;
            try { result = await handle(player, claim); }
            catch (TownRefusal refusal) { result = Refusal(refusal.Code == SaveRefused.Invalid ? StatusCodes.Status422UnprocessableEntity : StatusCodes.Status409Conflict, refusal.Code, refusal.Message); }
            catch (Exception error) when (error is System.Text.Json.JsonException or EndOfStreamException) { result = Results.StatusCode(StatusCodes.Status400BadRequest); }
        }
        await result.ExecuteAsync(context);
    }

    private static string NewAdminKey(TownOptions options)
    {
        var key = Convert.ToHexStringLower(RandomNumberGenerator.GetBytes(32));
        var path = AdminKeyPath(options);
        File.Delete(path);
        using var file = new FileStream(path, TownOptions.OwnerOnly(FileMode.CreateNew));
        file.Write(Encoding.UTF8.GetBytes(key));
        return key;
    }

    private sealed class ClaimTimer(TownHub hub, TimeProvider clock, ILogger<ClaimTimer> log) : BackgroundService
    {
        protected override async Task ExecuteAsync(CancellationToken stopping)
        {
            using var timer = new PeriodicTimer(TimeSpan.FromSeconds(5), clock);
            try
            {
                while (await timer.WaitForNextTickAsync(stopping))
                {
                    try { hub.Expire(); }
                    catch (Exception error) when (error is IOException or UnauthorizedAccessException) { log.LogError("Couldn't free expired households: {Reason}", error.Message); }
                }
            }
            catch (OperationCanceledException) { }
        }
    }
}
