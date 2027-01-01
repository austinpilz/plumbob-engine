using System.Net;
using System.Net.Http.Headers;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL.Online;
using SimsTown;
using static SimsEngine.Tests.Online.TestTown;
using static SimsEngine.Tests.Online.TownWorld;

namespace SimsEngine.Tests.Online;

public class TownPlayTests
{
    private static Func<IffFile, IffFile> Earn(ushort family, int budget) => town => town.WithHousehold(family, home => home.WithBudget(budget));

    [Fact]
    public async Task TwoHouseholdsPlaySaveQuitAndRejoin()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var bob = await world.Join("Bob");
        Assert.True((await alice.TakeHousehold(Goths)).Ok);
        Assert.True((await bob.TakeHousehold(Newbies)).Ok);
        await Until(() => alice.Rules.IsFamilyBusy((short)Newbies) && bob.Rules.IsLotBusy(5), "each sees the other's household is in use");

        var slot = TownSlots.Find(LocalTown(alice))!.Free[0];
        Assert.DoesNotContain(slot, TownSlots.Find(LocalTown(bob))!.Free);
        var baby = $"Characters/User{slot + 1:D5}.iff";
        Play(alice, town => town.WithBaby(Goths, slot, "Cassandra", 0xCA55).WithFriendship(Bella, Bob, 75).WithHousehold(Goths, home => home.WithBudget(777)),
            ("Houses/House05.iff", House(5, 2)), (baby, PersonFile(0xCA55, "Cassandra")));
        Play(bob, Earn(Newbies, 888), ("Houses/House01.iff", House(1, 2)), ("Characters/User00003.iff", PersonFile(Bob, "Bob", 2)));
        Assert.Null(await alice.ReturnHousehold());
        Assert.Null(await bob.ReturnHousehold());
        await alice.DisposeAsync();
        await bob.DisposeAsync();

        foreach (var player in new[] { "Alice", "Bob" })
        {
            var again = await world.Join(player);
            var town = LocalTown(again);
            Assert.Equal(777, town.Household(Goths).Budget);
            Assert.Equal(888, town.Household(Newbies).Budget);
            Assert.Contains(0xCA55u, town.Household(Goths).Members);
            Assert.Equal([75, 0, 75, 0], town.Feels(Bella, Bob)!);
            Assert.Equal([75, 0, 75, 0], town.Feels(Bob, Bella)!);
            Assert.Equal(House(5, 2), File.ReadAllBytes(Path.Combine(again.Folder.UserData, "Houses/House05.iff")));
            Assert.Equal(House(1, 2), File.ReadAllBytes(Path.Combine(again.Folder.UserData, "Houses/House01.iff")));
            Assert.Equal(PersonFile(0xCA55, "Cassandra"), File.ReadAllBytes(Path.Combine(again.Folder.UserData, baby)));
            Assert.Equal(PersonFile(Bob, "Bob", 2), File.ReadAllBytes(Path.Combine(again.Folder.UserData, "Characters/User00003.iff")));
            Assert.Null(again.RescuedLastSession);
        }
    }

    [Fact]
    public async Task ASimultaneousClaimHasOneWinner()
    {
        await using var world = await Start();
        var players = await Task.WhenAll(Enumerable.Range(0, 6).Select(index => Task.Run(() => TownClient.Join(world.Computer("P" + index), world.Address, "P" + index, Code, Game))));
        try
        {
            for (var round = 0; round < 10; round++)
            {
                var results = await Task.WhenAll(players.Select(player => Task.Run(() => player.TakeHousehold(Goths))));
                Assert.Single(results, result => result.Ok);
                Assert.All(results.Where(result => !result.Ok), result => Assert.Contains("is playing", result.Reason));
                Assert.Single(world.Store.Claims());
                foreach (var player in players.Where(player => player.Claim is not null)) Assert.Null(await player.ReturnHousehold());
                Assert.Empty(world.Store.Claims());
            }
        }
        finally { foreach (var player in players) await player.DisposeAsync(); }
    }

    [Fact]
    public async Task APlayerHoldsOneHouseholdAndOnlyRealOnes()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        Assert.False((await alice.TakeHousehold(Strays)).Ok);
        Assert.False((await alice.TakeHousehold(999)).Ok);
        Assert.True((await alice.TakeHousehold(Goths)).Ok);
        Assert.Contains("already playing", (await alice.TakeHousehold(Newbies)).Reason);
    }

    [Fact]
    public async Task VacationLotsAreReservedForTheTrip()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var bob = await world.Join("Bob");
        await alice.TakeHousehold(Goths);
        await bob.TakeHousehold(Newbies);
        Assert.False(alice.Rules.AllowsTravelTo(40));
        Assert.True((await alice.TakeVacationLot(40)).Ok);
        Assert.True(alice.Rules.AllowsTravelTo(40));
        Assert.Contains("staying there", (await bob.TakeVacationLot(40)).Reason);
        Assert.True((await bob.TakeVacationLot(41)).Ok);

        Play(alice, town => town.WithHousehold(Goths, home => home.WithFields(field0x13C: 40)), ("Houses/House40.iff", House(40, 7)));
        Assert.Null(await alice.ReturnHousehold());
        Assert.Equal(House(40, 7), File.ReadAllBytes(world.ServerFile("Houses/House40.iff")));
        Assert.Contains("staying there", (await bob.TakeVacationLot(40)).Reason);
        Assert.Equal([5, 40], (await alice.TakeHousehold(Goths)).Lots);
    }

    [Fact]
    public async Task AFamilyMissingFromTheMapCantBeOverwritten()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        await alice.TakeHousehold(Goths);
        var theirs = File.ReadAllBytes(world.ServerFile("Houses/House01.iff"));
        Play(alice, Earn(Goths, 5), ("Houses/House01.iff", House(1, 9)), ("Characters/User00003.iff", PersonFile(Bob, "Hacked")), ("Houses/House05.iff", House(5, 3)));
        Assert.Null(await alice.ReturnHousehold());
        Assert.Equal(theirs, File.ReadAllBytes(world.ServerFile("Houses/House01.iff")));
        Assert.Equal(PersonFile(Bob, "Bob"), File.ReadAllBytes(world.ServerFile("Characters/User00003.iff")));
        Assert.Equal(House(5, 3), File.ReadAllBytes(world.ServerFile("Houses/House05.iff")));
        Assert.Equal(theirs, File.ReadAllBytes(Path.Combine(alice.Folder.UserData, "Houses/House01.iff")));
    }

    [Fact]
    public async Task ADeathDeletesTheCharacterFile()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        await alice.TakeHousehold(Goths);
        Play(alice, town => town.WithHousehold(Goths, home => home.WithoutMember(Mortimer)).WithSims(sims => sims.Where(sim => sim.Guid != Mortimer)),
            ("Characters/User00001.iff", null));
        Assert.Null(await alice.ReturnHousehold());
        Assert.False(File.Exists(world.ServerFile("Characters/User00001.iff")));
        Assert.Null(world.Town.Find(Mortimer));
    }

    [Fact]
    public async Task EachHouseholdKeepsItsOwnPackMemory()
    {
        await using var world = await Start();
        Directory.CreateDirectory(world.ServerFile("PluginState"));
        File.WriteAllText(world.ServerFile("PluginState/local.seasons.json"), """{"day":1}""");
        var alice = await world.Join("Alice");
        var mine = Path.Combine(alice.Folder.UserData, "PluginState/local.seasons.json");
        await alice.TakeHousehold(Goths);
        Play(alice, town => town, ("PluginState/local.seasons.json", """{"day":30}"""u8.ToArray()));
        await alice.ReturnHousehold();
        Assert.Equal("""{"day":1}""", File.ReadAllText(mine));
        await alice.TakeHousehold(Newbies);
        Assert.Equal("""{"day":1}""", File.ReadAllText(mine));
        await alice.ReturnHousehold();
        await alice.TakeHousehold(Goths);
        Assert.Equal("""{"day":30}""", File.ReadAllText(mine));
    }

    [Fact]
    public async Task AMarriageWaitsForTheOtherHousehold()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var bob = await world.Join("Bob");
        await alice.TakeHousehold(Goths);
        await bob.TakeHousehold(Roomies);
        Play(alice, town => town.WithHousehold(Goths, home => home.WithMember(Chris)).WithHousehold(Roomies, home => home.WithoutMember(Chris)), ("Characters/User00005.iff", PersonFile(Chris, "Chris", 2)));
        await Until(() => alice.WaitingFor is not null, "Alice's save waits");
        Assert.Contains("Chris", await alice.ReturnHousehold());
        Assert.Contains("Chris", (await alice.TakeHousehold(Newbies)).Reason);
        Assert.Null(await bob.ReturnHousehold());
        await Until(() => alice.Claim is null, "Alice's save goes through and her household is returned");
        Assert.Equal([Mortimer, Bella, Chris], world.Town.Household(Goths).Members);
        Assert.Equal(PersonFile(Chris, "Chris", 2), File.ReadAllBytes(world.ServerFile("Characters/User00005.iff")));
    }

    [Fact]
    public async Task DamagedAndForeignRequestsAreRefused()
    {
        await using var world = await Start();
        var alice = await world.Join("Alice");
        var claim = await alice.TakeHousehold(Goths);
        var before = world.Town.Bytes.ToArray();
        using var http = new HttpClient { BaseAddress = new Uri("http://" + world.Address) };
        async Task<HttpStatusCode> Post(string path, byte[] body, string? token, long number)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, path) { Content = new ByteArrayContent(body) };
            if (token is not null) request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
            request.Headers.Add(TownProtocol.ClaimHeader, number.ToString());
            request.Headers.Add(TownProtocol.SaveIdHeader, Guid.NewGuid().ToString("N"));
            using var response = await http.SendAsync(request);
            return response.StatusCode;
        }
        var token = TownFolder.KnownTowns(world.Computer("Alice")).Single().Token;
        byte[] Bundle(params (string, byte[])[] files) => new FileBundle(files.ToDictionary(file => file.Item1, file => file.Item2), []).Write();
        var good = LocalTown(alice).Bytes.ToArray();

        Assert.Equal(HttpStatusCode.Unauthorized, await Post(TownProtocol.UploadPath, Bundle((TownPaths.Neighborhood, good)), null, claim.Claim));
        Assert.Equal(HttpStatusCode.Unauthorized, await Post(TownProtocol.UploadPath, Bundle((TownPaths.Neighborhood, good)), "wrong", claim.Claim));
        Assert.Equal(HttpStatusCode.Conflict, await Post(TownProtocol.UploadPath, Bundle((TownPaths.Neighborhood, good)), token, claim.Claim + 1));
        Assert.Equal(HttpStatusCode.UnprocessableEntity, await Post(TownProtocol.UploadPath, [1, 2, 3], token, claim.Claim));
        Assert.Equal(HttpStatusCode.UnprocessableEntity, await Post(TownProtocol.UploadPath, Bundle((TownPaths.Neighborhood, good))[..^10], token, claim.Claim));
        Assert.Equal(HttpStatusCode.UnprocessableEntity, await Post(TownProtocol.UploadPath, Bundle(("Houses/House05.iff", House(5))), token, claim.Claim));
        Assert.Equal(HttpStatusCode.UnprocessableEntity, await Post(TownProtocol.UploadPath, Bundle((TownPaths.Neighborhood, good), ("Houses/House05.iff", good[..200])), token, claim.Claim));
        var random = new Random(5);
        for (var round = 0; round < 60; round++)
        {
            var broken = good.ToArray();
            for (var hit = 0; hit < 4; hit++) broken[random.Next(64, broken.Length)] = (byte)random.Next(256);
            Assert.Contains(await Post(TownProtocol.UploadPath, Bundle((TownPaths.Neighborhood, broken)), token, claim.Claim),
                new[] { HttpStatusCode.OK, HttpStatusCode.UnprocessableEntity });
            // Whatever got through, the rest of the town is still exactly as it was.
            Assert.Equal(2000, world.Town.Household(Newbies).Budget);
            Assert.Equal([Bob, Betty], world.Town.Household(Newbies).Members);
        }
        Assert.Equal(HttpStatusCode.NotFound, await Post(TownProtocol.AdminPath, "stop"u8.ToArray(), token, 0));
        Assert.Equal(HttpStatusCode.OK, (await http.GetAsync(TownProtocol.HealthPath)).StatusCode);
        Assert.NotEmpty(before);
    }

    [Fact]
    public async Task ABackupBringsTheWholeTownBack()
    {
        await using var world = await Start(options => options with { BackupsKept = 3 });
        var alice = await world.Join("Alice");
        await alice.TakeHousehold(Goths);
        var first = world.Store.Backups().Single();
        var slot = TownSlots.Find(LocalTown(alice))!.Free[0];
        Play(alice, town => town.WithBaby(Goths, slot, "Cassandra", 0xCA55), ("Characters/User00900.iff", PersonFile(0xCA55, "Cassandra")), ("Houses/House05.iff", House(5, 2)));
        await alice.ReturnHousehold();
        Assert.True(File.Exists(world.ServerFile("Characters/User00900.iff")));
        Assert.Contains("Restored", world.Admin.Run("restore " + first));
        Assert.Null(world.Town.Find(0xCA55));
        Assert.False(File.Exists(world.ServerFile("Characters/User00900.iff")));
        Assert.Equal(House(5), File.ReadAllBytes(world.ServerFile("Houses/House05.iff")));

        var again = await world.Join("Alice");
        await again.TakeHousehold(Goths);
        // An id a restored town has forgotten could still be on somebody's computer, so it isn't handed out again.
        Assert.DoesNotContain(slot, TownSlots.Find(LocalTown(again))!.Free);
        for (var index = 0; index < 5; index++) world.Admin.Run("backup");
        Assert.Equal(3, world.Store.Backups().Count);
    }
}
