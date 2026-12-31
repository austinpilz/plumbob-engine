using System.Net.Http.Headers;
using Microsoft.Extensions.DependencyInjection;
using SimsTown;
using SimsTown.Server;
using SimsTown.Server.Hosting;

const string Usage = """
    SimsTownServer [--config <file>]                  Run the server
    SimsTownServer [--config <file>] admin <command>  Send a command to a running server ("admin help" lists them)
    """;

var rest = args.ToList();
var config = Environment.GetEnvironmentVariable("TOWN_CONFIG") is { Length: > 0 } fromEnvironment ? fromEnvironment : "town-server.json";
if (rest.IndexOf("--config") is >= 0 and var at)
{
    if (at + 1 >= rest.Count) { Console.Error.WriteLine(Usage); return 2; }
    config = rest[at + 1];
    rest.RemoveRange(at, 2);
}
if (rest is ["--version"]) { Console.WriteLine($"{TownHost.EngineVersion} (protocol {TownProtocol.Version})"); return 0; }

try
{
    var (options, created) = TownOptions.LoadOrCreate(config);
    if (rest is ["admin", _, ..]) return await SendCommand(options, string.Join(' ', rest.Skip(1)));
    if (rest.Count > 0) { Console.Error.WriteLine(Usage); return 2; }
    if (created) Console.WriteLine($"Created {Path.GetFullPath(config)}. Your join code is in there.");

    await using var app = TownHost.Build(options);
    await app.StartAsync();
    Console.WriteLine($"{options.Name} is open on port {options.Port}. Plumbob Engine {TownHost.EngineVersion}. Type \"help\" for commands.");
    var console = app.Services.GetRequiredService<AdminConsole>();
    // A background thread, because a console read can't be cancelled and mustn't hold up shutdown.
    new Thread(() =>
    {
        while (Console.ReadLine() is { } line)
            if (console.Run(line) is { Length: > 0 } answer) Console.WriteLine(answer);
    }) { IsBackground = true }.Start();
    await app.WaitForShutdownAsync();
    Console.WriteLine("Closed.");
    return 0;
}
catch (Exception error) when (error is IOException or InvalidDataException or UnauthorizedAccessException or SimsEngine.Formats.ResourceFormatException)
{
    Console.Error.WriteLine(error.Message);
    return 1;
}

static async Task<int> SendCommand(TownOptions options, string command)
{
    var keyPath = TownHost.AdminKeyPath(options);
    if (!File.Exists(keyPath)) { Console.Error.WriteLine("The server isn't running."); return 1; }
    using var http = new HttpClient { Timeout = TimeSpan.FromMinutes(2) };
    var host = options.Listen is "0.0.0.0" or "::" ? "127.0.0.1" : options.Listen.Contains(':') ? $"[{options.Listen}]" : options.Listen;
    using var request = new HttpRequestMessage(HttpMethod.Post, $"http://{host}:{options.Port}{TownProtocol.AdminPath}") { Content = new StringContent(command) };
    request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", File.ReadAllText(keyPath));
    try
    {
        using var response = await http.SendAsync(request);
        Console.WriteLine(response.IsSuccessStatusCode ? await response.Content.ReadAsStringAsync() : "The server didn't accept the command.");
        return response.IsSuccessStatusCode ? 0 : 1;
    }
    catch (HttpRequestException) { Console.Error.WriteLine("The server isn't running."); return 1; }
}
