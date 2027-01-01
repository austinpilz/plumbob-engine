using Microsoft.AspNetCore.Builder;
using Microsoft.Extensions.DependencyInjection;
using SimsEngine.Formats;
using SimsSDL.Online;
using SimsTown;
using SimsTown.Server;
using SimsTown.Server.Hosting;

namespace SimsEngine.Tests.Online;

/// <summary>A real server on a real port, with players whose "game" edits files and saves them the way the engine does.</summary>
internal sealed class TownWorld : IAsyncDisposable
{
    internal const string Code = "PLUMBOB";
    internal static readonly TownContent Game = new(TownHost.EngineVersion, ["Hot Date"], ["seasons@1"], "abc", [new("chair.iff", "11"), new("lamp.iff", "22")]);

    private readonly DirectoryInfo folder = Directory.CreateTempSubdirectory("town");
    private readonly List<TownClient> clients = [];
    private int port;

    internal WebApplication App { get; private set; } = null!;
    internal TownOptions Options { get; private set; }
    internal string Address => $"127.0.0.1:{port}";
    internal int Port => port;
    internal TownStore Store => App.Services.GetRequiredService<TownStore>();
    internal AdminConsole Admin => App.Services.GetRequiredService<AdminConsole>();
    internal string ServerFile(string path) => Path.Combine(Options.DataFolder, "UserData", path);
    internal IffFile Town => new(File.ReadAllBytes(ServerFile(TownPaths.Neighborhood)), "town");

    private TownWorld(Func<TownOptions, TownOptions>? edit, string? from)
    {
        Options = new TownOptions { Name = "Test Town", JoinCode = Code, Listen = "127.0.0.1", Port = 0, DataFolder = Path.Combine(folder.FullName, "server") };
        if (edit is not null) Options = edit(Options);
        var town = Path.Combine(Options.DataFolder, "UserData");
        if (from is null) TestTown.WriteTo(town);
        else
            foreach (var file in Directory.EnumerateFiles(from, "*", SearchOption.AllDirectories))
            {
                var target = Path.Combine(town, Path.GetRelativePath(from, file));
                Directory.CreateDirectory(Path.GetDirectoryName(target)!);
                File.Copy(file, target);
            }
    }

    internal static async Task<TownWorld> Start(Func<TownOptions, TownOptions>? edit = null, string? from = null)
    {
        var world = new TownWorld(edit, from);
        await world.StartServer();
        return world;
    }

    internal async Task StartServer()
    {
        // Restarting has to come back on the same port, or the players couldn't find it.
        App = TownHost.Build(Options with { Port = port }, logging: _ => { });
        await App.StartAsync();
        port = new Uri(App.Urls.Single()).Port;
    }

    internal async Task StopServer()
    {
        await App.StopAsync();
        await App.DisposeAsync();
    }

    internal string Computer(string player) => Path.Combine(folder.FullName, player);

    internal async Task<TownClient> Join(string player, string? code = null, TownContent? content = null)
    {
        var client = await TownClient.Join(Computer(player), Address, player, code ?? Code, content ?? Game);
        clients.Add(client);
        return client;
    }

    /// <summary>Plays a household for a while: changes its files, then saves the way the engine does.</summary>
    internal static void Play(TownClient client, Func<IffFile, IffFile> edit, params (string Path, byte[]? Data)[] files)
    {
        var path = Path.Combine(client.Folder.UserData, TownPaths.Neighborhood);
        var town = edit(new IffFile(File.ReadAllBytes(path), path));
        AtomicSaveCommitter.Commit(client.Folder.Profile,
            [new(path, town.Bytes), .. files.Where(file => file.Data is not null).Select(file => new AtomicSaveCommitter.StagedWrite(Path.Combine(client.Folder.UserData, file.Path), file.Data))],
            files.Where(file => file.Data is null).Select(file => Path.Combine(client.Folder.UserData, file.Path)).ToArray());
    }

    internal static IffFile LocalTown(TownClient client) => new(File.ReadAllBytes(Path.Combine(client.Folder.UserData, TownPaths.Neighborhood)), "local");

    internal static async Task Until(Func<bool> condition, string what, int seconds = 15)
    {
        var limit = DateTime.UtcNow.AddSeconds(seconds);
        while (!condition())
        {
            if (DateTime.UtcNow > limit) Assert.Fail("Timed out waiting until " + what);
            await Task.Delay(20);
        }
    }

    public async ValueTask DisposeAsync()
    {
        foreach (var client in clients) await client.DisposeAsync();
        try { await StopServer(); } catch (ObjectDisposedException) { }
        folder.Delete(true);
    }
}
