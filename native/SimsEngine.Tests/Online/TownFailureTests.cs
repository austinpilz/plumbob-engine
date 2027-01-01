using System.Collections.Concurrent;
using System.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL.Online;
using SimsTown;
using SimsTown.Server.Hosting;
using static SimsEngine.Tests.Online.TestTown;
using static SimsEngine.Tests.Online.TownWorld;

namespace SimsEngine.Tests.Online;

public class TownFailureTests
{
    private static Func<IffFile, IffFile> Earn(ushort family, int budget) => town => town.WithHousehold(family, home => home.WithBudget(budget));
    private static void ExpireNow(TownWorld world) => world.App.Services.GetRequiredService<TownHub>().Expire();
    private static Task<TownClient> JoinThrough(TownWorld world, FlakyWire wire, string player) => TownClient.Join(world.Computer(player), wire.Address, player, Code, Game);

    [Fact]
    public async Task PlayingOnThroughALostConnectionLosesNothing()
    {
        await using var world = await Start();
        using var wire = new FlakyWire(() => world.Port);
        await using var alice = await JoinThrough(world, wire, "Alice");
        await alice.TakeHousehold(Goths);
        wire.Cut();
        await Until(() => alice.Connection == TownConnection.Reconnecting, "Alice notices");
        await Until(() => world.Store.Claims().Single().Away, "the server holds her household");
        Play(alice, Earn(Goths, 11), ("Houses/House05.iff", House(5, 1)));
        Play(alice, Earn(Goths, 22), ("Houses/House05.iff", House(5, 2)));
        Assert.True(alice.HasUnsentSaves);
        var bob = await world.Join("Bob");
        Assert.Contains("Alice is playing", (await bob.TakeHousehold(Goths)).Reason);
        wire.Mend();
        await Until(() => !alice.HasUnsentSaves && alice.Connection == TownConnection.Online, "Alice's saves arrive");
        Assert.Equal(22, world.Town.Household(Goths).Budget);
        Assert.Equal(House(5, 2), File.ReadAllBytes(world.ServerFile("Houses/House05.iff")));
        Assert.Null(await alice.ReturnHousehold());
    }

    [Fact]
    public async Task ACutInTheMiddleOfAnUploadIsHarmless()
    {
        await using var world = await Start();
        using var wire = new FlakyWire(() => world.Port);
        await using var alice = await JoinThrough(world, wire, "Alice");
        await alice.TakeHousehold(Goths);
        var big = new IffFile(House(5, 1), "house").WithAddedChunk(ResourceType.Parse("PADD"), 1, new byte[200_000]).Bytes.ToArray();
        wire.CutAfter = 60_000;
        Play(alice, Earn(Goths, 33), ("Houses/House05.iff", big));
        await Until(() => alice.Connection == TownConnection.Reconnecting, "the wire breaks");
        Assert.Equal(1000, world.Town.Household(Goths).Budget);
        Assert.Equal(House(5), File.ReadAllBytes(world.ServerFile("Houses/House05.iff")));
        wire.Mend();
        await Until(() => !alice.HasUnsentSaves, "the save is sent again");
        Assert.Equal(33, world.Town.Household(Goths).Budget);
        Assert.Equal(big, File.ReadAllBytes(world.ServerFile("Houses/House05.iff")));
    }

    [Fact]
    public async Task ASaveWhoseReplyWasLostCountsOnce()
    {
        await using var world = await Start();
        using var wire = new FlakyWire(() => world.Port);
        await using var alice = await JoinThrough(world, wire, "Alice");
        await alice.TakeHousehold(Goths);
        wire.LoseReplies = true;
        Play(alice, town => town.WithFeeling(Chris, Bella, 30, 0, 0, 0).WithFeeling(Bella, Chris, 30, 0, 0, 0));
        await Until(() => world.Town.Feels(Chris, Bella) is not null, "the save arrives");
        var version = world.Store.TownVersion;
        wire.Cut();
        await Until(() => alice.Connection == TownConnection.Reconnecting, "the wire breaks");
        wire.Mend();
        await Until(() => !alice.HasUnsentSaves, "the save is confirmed");
        Assert.Equal(version, world.Store.TownVersion);
        Assert.Equal([30, 0, 0, 0], world.Town.Feels(Chris, Bella)!);
    }

    [Fact]
    public async Task ACrashedGameHandsInItsSaveNextTime()
    {
        await using var world = await Start();
        using var wire = new FlakyWire(() => world.Port);
        var alice = await JoinThrough(world, wire, "Alice");
        await alice.TakeHousehold(Goths);
        wire.Cut();
        Play(alice, Earn(Goths, 44), ("Houses/House05.iff", House(5, 4)));
        await alice.DisposeAsync();
        Assert.Equal(1000, world.Town.Household(Goths).Budget);

        wire.Mend();
        await using var again = await JoinThrough(world, wire, "Alice");
        Assert.Null(again.RescuedLastSession);
        Assert.Equal(44, world.Town.Household(Goths).Budget);
        Assert.Equal(House(5, 4), File.ReadAllBytes(world.ServerFile("Houses/House05.iff")));
        await Until(() => world.Store.Claims().Count == 0, "her household is free again");
        Assert.Equal(44, LocalTown(again).Household(Goths).Budget);
    }

    [Fact]
    public async Task ComingBackLateStillWorksIfNobodyTookTheHousehold()
    {
        await using var world = await Start(options => options with { ReconnectMinutes = 0 });
        using var wire = new FlakyWire(() => world.Port);
        await using var alice = await JoinThrough(world, wire, "Alice");
        await using var bob = await world.Join("Bob");
        await alice.TakeHousehold(Goths);
        await bob.TakeHousehold(Newbies);
        Play(bob, town => town.WithFriendship(Bob, Bella, 40));
        await Until(() => !bob.HasUnsentSaves, "Bob's save arrives");
        Assert.Null(world.Town.Feels(Bella, Bob));
        wire.Cut();
        await Until(() => world.Store.Claims().Any(claim => claim.Away), "the server notices");
        ExpireNow(world);
        Assert.Equal([40, 0, 40, 0], world.Town.Feels(Bella, Bob)!);
        Play(alice, Earn(Goths, 55));
        wire.Mend();
        await Until(() => alice.Connection == TownConnection.Online && !alice.HasUnsentSaves, "Alice's save arrives after all");
        Assert.Equal(55, world.Town.Household(Goths).Budget);
        Assert.Equal([40, 0, 40, 0], world.Town.Feels(Bella, Bob)!);
    }

    [Fact]
    public async Task ALostHouseholdLeavesARecoveryCopy()
    {
        await using var world = await Start(options => options with { ReconnectMinutes = 0 });
        using var wire = new FlakyWire(() => world.Port);
        await using var alice = await JoinThrough(world, wire, "Alice");
        await using var bob = await world.Join("Bob");
        var lost = new ConcurrentQueue<(string Message, string? Copy)>();
        alice.ClaimLost += (message, copy) => lost.Enqueue((message, copy));
        await alice.TakeHousehold(Goths);
        wire.Cut();
        await Until(() => world.Store.Claims().Any(claim => claim.Away), "the server notices");
        ExpireNow(world);
        Assert.True((await bob.TakeHousehold(Goths)).Ok);
        Play(alice, Earn(Goths, 66), ("Houses/House05.iff", House(5, 6)));
        Play(bob, Earn(Goths, 77));
        wire.Mend();
        await Until(() => !lost.IsEmpty, "Alice is told");
        var copy = lost.Single().Copy!;
        Assert.Equal(66, new IffFile(File.ReadAllBytes(Path.Combine(copy, "UserData", TownPaths.Neighborhood)), "copy").Household(Goths).Budget);
        Assert.Equal(House(5, 6), File.ReadAllBytes(Path.Combine(copy, "UserData", "Houses/House05.iff")));
        await Until(() => !bob.HasUnsentSaves, "Bob's save arrives");
        Assert.Equal(77, world.Town.Household(Goths).Budget);

        // The lot is still open on Alice's screen. One more save there goes to a copy too, never to the server.
        var copies = Path.GetDirectoryName(copy)!;
        Play(alice, Earn(Goths, 67));
        Assert.Equal(2, Directory.GetDirectories(copies).Length);
        Assert.Null(await alice.ReturnHousehold());
        Assert.True(await alice.RefreshMap());
        Assert.Equal(77, LocalTown(alice).Household(Goths).Budget);
    }

    [Fact]
    public async Task ACrashedGameWhoseHouseholdIsGoneKeepsACopy()
    {
        await using var world = await Start(options => options with { ReconnectMinutes = 0 });
        using var wire = new FlakyWire(() => world.Port);
        var alice = await JoinThrough(world, wire, "Alice");
        await alice.TakeHousehold(Goths);
        wire.Cut();
        Play(alice, Earn(Goths, 88));
        await alice.DisposeAsync();
        await Until(() => world.Store.Claims().All(claim => claim.Away), "the server notices");
        ExpireNow(world);
        await using var bob = await world.Join("Bob");
        await bob.TakeHousehold(Goths);
        wire.Mend();
        await using var again = await JoinThrough(world, wire, "Alice");
        Assert.Equal(88, new IffFile(File.ReadAllBytes(Path.Combine(again.RescuedLastSession!, "UserData", TownPaths.Neighborhood)), "copy").Household(Goths).Budget);
        Assert.Equal(1000, LocalTown(again).Household(Goths).Budget);
    }

    [Fact]
    public async Task QuittingWhileOfflineKeepsTheSaveForNextTime()
    {
        await using var world = await Start();
        using var wire = new FlakyWire(() => world.Port);
        var alice = await JoinThrough(world, wire, "Alice");
        await alice.TakeHousehold(Goths);
        wire.Cut();
        Play(alice, Earn(Goths, 99));
        await alice.Leave(TimeSpan.FromSeconds(1));
        wire.Mend();
        await using var again = await JoinThrough(world, wire, "Alice");
        Assert.Equal(99, world.Town.Household(Goths).Budget);
    }

    [Fact]
    public async Task ARestartedServerRemembersEverything()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var bob = await world.Join("Bob");
        await alice.TakeHousehold(Goths);
        await bob.TakeHousehold(Newbies);
        Play(alice, town => town.WithFriendship(Bella, Bob, 64));
        await Until(() => !alice.HasUnsentSaves, "Alice's save arrives");
        await world.StopServer();
        Play(bob, Earn(Newbies, 12));
        await world.StartServer();
        await Until(() => alice.Connection == TownConnection.Online && bob.Connection == TownConnection.Online && !bob.HasUnsentSaves, "both are back", 40);
        Assert.Equal(2, world.Store.Claims().Count(claim => !claim.Away));
        Assert.Null(world.Town.Feels(Bob, Bella));
        Assert.Null(await bob.ReturnHousehold());
        Assert.Equal([64, 0, 64, 0], world.Town.Feels(Bob, Bella)!);
        Assert.Equal(12, world.Town.Household(Newbies).Budget);
    }

    [Fact]
    public async Task KillingTheServerAgainAndAgainLosesNoConfirmedSave()
    {
        if (OperatingSystem.IsWindows()) return;
        var folder = Directory.CreateTempSubdirectory("town-kill");
        Process? server = null;
        try
        {
            WriteTo(Path.Combine(folder.FullName, "data", "UserData"));
            var port = FreePort();
            var config = Path.Combine(folder.FullName, "town.json");
            File.WriteAllText(config, $$"""{"joinCode":"{{Code}}","listen":"127.0.0.1","port":{{port}},"backupMinutes":0,"backupsKept":2}""");
            Process Launch()
            {
                var start = new ProcessStartInfo(Environment.ProcessPath!, ["exec", typeof(TownHost).Assembly.Location, "--config", config]) { RedirectStandardInput = true, RedirectStandardOutput = true, RedirectStandardError = true };
                var process = Process.Start(start)!;
                process.OutputDataReceived += (_, _) => { };
                process.BeginOutputReadLine();
                process.BeginErrorReadLine();
                return process;
            }
            IffFile Town() => new(File.ReadAllBytes(Path.Combine(folder.FullName, "data", "UserData", TownPaths.Neighborhood)), "town");

            server = Launch();
            using var wire = new FlakyWire(() => port);
            TownClient? alice = null;
            for (var attempt = 0; alice is null; attempt++)
            {
                try { alice = await TownClient.Join(Path.Combine(folder.FullName, "alice"), $"127.0.0.1:{port}", "Alice", Code, Game); }
                catch (TownJoinException) when (attempt < 100) { await Task.Delay(100); }
            }
            await using var player = alice;
            Assert.True((await alice.TakeHousehold(Goths)).Ok);
            var random = new Random(1856);
            var budget = 1000;
            for (var round = 0; round < 4; round++)
            {
                // Kills land anywhere from before the upload to after its confirmation.
                for (var save = 0; save < 4; save++) Play(alice, Earn(Goths, ++budget), ("Houses/House05.iff", House(5, budget & 0xff)));
                await Task.Delay(random.Next(0, 120));
                var confirmed = !alice.HasUnsentSaves;
                server.Kill();
                await server.WaitForExitAsync();
                server.Dispose();
                server = Launch();
                await Until(() => alice.Connection == TownConnection.Online && !alice.HasUnsentSaves, $"round {round} settles", 60);
                Assert.Equal(budget, Town().Household(Goths).Budget);
                Assert.Equal(House(5, budget & 0xff), File.ReadAllBytes(Path.Combine(folder.FullName, "data", "UserData", "Houses", "House05.iff")));
                Assert.True(!confirmed || Town().Household(Goths).Budget == budget);
            }
            Assert.Null(await alice.ReturnHousehold());
        }
        finally
        {
            if (server is { HasExited: false }) server.Kill();
            server?.Dispose();
            folder.Delete(true);
        }
    }

    private static int FreePort()
    {
        var listener = new System.Net.Sockets.TcpListener(System.Net.IPAddress.Loopback, 0);
        listener.Start();
        var port = ((System.Net.IPEndPoint)listener.LocalEndpoint).Port;
        listener.Stop();
        return port;
    }
}
