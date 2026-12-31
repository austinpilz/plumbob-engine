using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsTown.Server.Merging;
using static SimsEngine.Tests.Online.TestTown;

namespace SimsEngine.Tests.Online;

public class TownMergeTests
{
    private const int GothSlot = 100, NewbieSlot = 200, CatalogSlot = 50;

    private static readonly IffFile Start = Neighborhood();

    private static int ReservedFor(ushort family) => family == Goths ? GothSlot : family == Newbies ? NewbieSlot : 300;

    private static MergeOutput Merge(IffFile town, IffFile before, IffFile after, ushort family, ushort[]? busy = null, int vacation = 0) =>
        TownMerge.Merge(new MergeInput(town, before, after, family, vacation, (busy ?? []).ToHashSet(),
            slot => slot >= ReservedFor(family) && slot < ReservedFor(family) + 20, slot => slot is >= CatalogSlot and < CatalogSlot + 20));

    /// <summary>Two households load the same town, play, and save in either order while both are still being played.</summary>
    private static IffFile Both(IffFile goths, IffFile newbies, bool gothsFirst, out List<HeldChange> held)
    {
        held = [];
        var town = Start;
        foreach (var family in gothsFirst ? new[] { Goths, Newbies } : [Newbies, Goths])
        {
            var output = Merge(town, Start, family == Goths ? goths : newbies, family, [family == Goths ? Newbies : Goths]);
            town = output.Town;
            held.AddRange(output.Held);
        }
        return town;
    }

    private static string Describe(IffFile town) => string.Join("\n", town.Sims().OrderBy(sim => sim.Guid).Select(sim =>
        $"{sim.Guid:x} {sim.NeighborId} {sim.Name} {string.Join(",", sim.PersonData!)} " +
        string.Join(" ", sim.Relationships.OrderBy(pair => pair.Key).Select(pair => $"{pair.Key}:{string.Join("/", pair.Value)}"))))
        + string.Join("\n", new[] { Goths, Newbies, Roomies, Strays }.Select(town.Household).Select(f => $"{f.Budget} {f.Value} {f.Field0x120} {string.Join(",", f.Members)}"))
        + string.Join("\n", town.Data().Inventories.OrderBy(pair => pair.Key).Select(pair => $"{pair.Key}:{string.Join(",", pair.Value)}"));

    [Fact]
    public void AnUntouchedSaveChangesNothing()
    {
        var output = Merge(Start, Start, Start, Goths);
        Assert.Equal(Describe(Start), Describe(output.Town));
        Assert.Empty(output.Held);
        Assert.Empty(output.Notes);
    }

    [Fact]
    public void TwoHouseholdsKeepTheirProgressInEitherOrder()
    {
        var goths = Start.WithHousehold(Goths, f => f.WithBudget(1500)).WithPersonData(Bella, PersonData.JobPromotionLevel, 4)
            .WithInventory(1, new NeighborhoodData.InventoryItem(2, 0xCC, 9));
        var newbies = Start.WithHousehold(Newbies, f => f.WithBudget(50)).WithPersonData(Bob, PersonData.JobPromotionLevel, 7)
            .WithInventory(3);
        var results = new[] { true, false }.Select(order => Both(goths, newbies, order, out _)).ToArray();
        Assert.Equal(Describe(results[0]), Describe(results[1]));
        foreach (var town in results)
        {
            Assert.Equal(1500, town.Household(Goths).Budget);
            Assert.Equal(50, town.Household(Newbies).Budget);
            Assert.Equal(3000, town.Household(Roomies).Budget);
            Assert.Equal(4, town.Find(Bella)!.PersonData![(int)PersonData.JobPromotionLevel]);
            Assert.Equal(7, town.Find(Bob)!.PersonData![(int)PersonData.JobPromotionLevel]);
            Assert.Equal(9, town.Data().Inventories[1].Single().Count);
            Assert.Empty(town.Data().Inventories[3]);
        }
    }

    [Fact]
    public void BabiesBornAtTheSameTimeBothSurvive()
    {
        var goths = Start.WithBaby(Goths, GothSlot, "Cassandra", 0xCA55);
        var newbies = Start.WithBaby(Newbies, NewbieSlot, "Brad", 0xB4AD);
        var results = new[] { true, false }.Select(order => Both(goths, newbies, order, out _)).ToArray();
        Assert.Equal(Describe(results[0]), Describe(results[1]));
        foreach (var town in results)
        {
            Assert.Equal([Mortimer, Bella, 0xCA55u], town.Household(Goths).Members);
            Assert.Equal([Bob, Betty, 0xB4ADu], town.Household(Newbies).Members);
            Assert.Equal(GothSlot + 1, town.Find(0xCA55)!.NeighborId);
            Assert.Equal(NewbieSlot + 1, town.Find(0xB4AD)!.NeighborId);
            Assert.Equal([100, 0, 100, 0], town.Feels(Bella, 0xCA55)!);
            Assert.Equal([100, 0, 100, 0], town.Feels(0xB4AD, Bob)!);
        }
    }

    [Fact]
    public void ABabyOutsideTheReservedIdsIsRefused() =>
        Assert.Throws<InvalidDataException>(() => Merge(Start, Start, Start.WithBaby(Goths, NewbieSlot, "Cassandra", 0xCA55), Goths));

    [Fact]
    public void FriendshipWithAFreeHouseholdKeepsBothSides()
    {
        var output = Merge(Start, Start, Start.WithFriendship(Bella, Chris, 60), Goths);
        Assert.Equal([60, 0, 60, 0], output.Town.Feels(Bella, Chris)!);
        Assert.Equal([60, 0, 60, 0], output.Town.Feels(Chris, Bella)!);
        Assert.Equal(1, output.Town.Household(Goths).Field0x120);
        Assert.Equal(1, output.Town.Household(Roomies).Field0x120);
        Assert.Empty(output.Held);
    }

    [Fact]
    public void FriendshipWithAHouseholdInUseWaitsForIt()
    {
        var output = Merge(Start, Start, Start.WithFriendship(Bella, Bob, 60), Goths, [Newbies]);
        Assert.Equal([60, 0, 60, 0], output.Town.Feels(Bella, Bob)!);
        Assert.Null(output.Town.Feels(Bob, Bella));
        Assert.Equal(new[] { (Newbies, Bob, Bella) }, output.Held.Select(change => (change.Family, change.Sim, change.Toward)));

        // The Newbies save after that. Their copy has never heard of Bella, and must not erase the friendship.
        var newbies = Merge(output.Town, Start, Start.WithHousehold(Newbies, f => f.WithBudget(5)), Newbies, [Goths]);
        var town = TownMerge.ApplyHeld(newbies.Town, output.Held);
        Assert.Equal([60, 0, 60, 0], town.Feels(Bob, Bella)!);
        Assert.Equal([60, 0, 60, 0], town.Feels(Bella, Bob)!);
        Assert.Equal(1, town.Household(Goths).Field0x120);
        Assert.Equal(1, town.Household(Newbies).Field0x120);
        Assert.Equal(5, town.Household(Newbies).Budget);
    }

    [Fact]
    public void BothSidesChangingOneRelationshipAddsUp()
    {
        // Mortimer already knows Bob at 10. Both players change how Bob feels about Mortimer before either is done.
        var goths = Start.WithFeeling(Bob, Mortimer, 30, 0, 9, 0);
        var newbies = Start.WithFeeling(Bob, Mortimer, 25, 1, 5, 0);
        var town = Both(goths, newbies, gothsFirst: true, out var held);
        Assert.Equal([25, 1, 5, 0], town.Feels(Bob, Mortimer)!);
        Assert.Equal([45, 1, 9, 0], TownMerge.ApplyHeld(town, held).Feels(Bob, Mortimer)!);
    }

    [Fact]
    public void ScoresStayInRangeWhenChangesAddUp()
    {
        Assert.Equal([100, 0], TownMerge.Combine([10, 0], [90, 0], [80, 0])!);
        Assert.Equal([-100, 1], TownMerge.Combine([0, 0], [-80, 1], [-70, 0])!);
        Assert.Null(TownMerge.Combine([10], null, [10]));
        Assert.Equal([12], TownMerge.Combine(null, [12], null)!);
        Assert.Equal([7], TownMerge.Combine([3], [3], [7])!);
    }

    [Fact]
    public void StaleCopiesOfOtherHouseholdsAreIgnored()
    {
        var town = Merge(Start, Start, Start.WithHousehold(Newbies, f => f.WithBudget(9999)).WithPersonData(Bob, PersonData.JobPromotionLevel, 9), Newbies).Town;
        var goths = Start.WithHousehold(Goths, f => f.WithBudget(1)).WithHousehold(Roomies, f => f.WithBudget(1)).WithPersonData(Chris, PersonData.JobPromotionLevel, 9)
            .WithInventory(3, new NeighborhoodData.InventoryItem(2, 0xDD, 5));
        var merged = Merge(town, Start, goths, Goths).Town;
        Assert.Equal(9999, merged.Household(Newbies).Budget);
        Assert.Equal(9, merged.Find(Bob)!.PersonData![(int)PersonData.JobPromotionLevel]);
        Assert.Equal(3000, merged.Household(Roomies).Budget);
        Assert.Equal(0, merged.Find(Chris)!.PersonData![(int)PersonData.JobPromotionLevel]);
        Assert.Equal(0xBBu, merged.Data().Inventories[3].Single().Guid);
    }

    private static IffFile Marry(IffFile town) => town
        .WithHousehold(Goths, f => f.WithMember(Chris)).WithHousehold(Roomies, f => f.WithoutMember(Chris))
        .WithPersonData(Chris, PersonData.FamilyNumber, (short)Goths).WithPersonData(Chris, PersonData.JobPromotionLevel, 3)
        .WithFriendship(Bella, Chris, 95);

    [Fact]
    public void MarriageMovesASimFromAFreeHousehold()
    {
        var output = Merge(Start, Start, Marry(Start), Goths, [Newbies]);
        Assert.Equal([Mortimer, Bella, Chris], output.Town.Household(Goths).Members);
        Assert.Empty(output.Town.Household(Roomies).Members);
        Assert.Equal((short)Goths, output.Town.Find(Chris)!.PersonData![(int)PersonData.FamilyNumber]);
        Assert.Equal(3, output.Town.Find(Chris)!.PersonData![(int)PersonData.JobPromotionLevel]);
        Assert.Contains(Chris, output.OwnSims);
    }

    [Fact]
    public void MarriageIntoAHouseholdInUseWaits()
    {
        var error = Assert.Throws<MergeRefusedException>(() => Merge(Start, Start, Marry(Start), Goths, [Roomies]));
        Assert.True(error.CanRetry);
        Assert.Contains("Chris", error.Message);
        Assert.Equal([Mortimer, Bella, Chris], Merge(Start, Start, Marry(Start), Goths).Town.Household(Goths).Members);
    }

    [Fact]
    public void ASimWhoMovesOutKeepsTheirRecord()
    {
        var after = Start.WithHousehold(Goths, f => f.WithoutMember(Bella)).WithHousehold(Roomies, f => f.WithMember(Bella))
            .WithPersonData(Bella, PersonData.FamilyNumber, (short)Roomies).WithPersonData(Bella, PersonData.JobPromotionLevel, 6);
        var town = Merge(Start, Start, after, Goths).Town;
        Assert.Equal([Mortimer], town.Household(Goths).Members);
        Assert.Equal([Chris, Bella], town.Household(Roomies).Members);
        Assert.Equal(6, town.Find(Bella)!.PersonData![(int)PersonData.JobPromotionLevel]);
        Assert.Equal((short)Roomies, town.Find(Bella)!.PersonData![(int)PersonData.FamilyNumber]);
    }

    private static IffFile Bury(IffFile town, uint guid)
    {
        var id = town.Find(guid)!.NeighborId;
        return town.WithHousehold(Goths, f => f.WithoutMember(guid)).WithSims(sims => sims.Where(sim => sim.Guid != guid)
            .Select(sim => sim with { Relationships = sim.Relationships.Where(pair => pair.Key != id).ToDictionary() }));
    }

    [Fact]
    public void ADeathRemovesTheSimEverywhereAndStaysThatWay()
    {
        var output = Merge(Start, Start, Bury(Start, Mortimer), Goths, [Newbies]);
        Assert.Equal([Mortimer], output.RemovedSims);
        Assert.Null(output.Town.Find(Mortimer));
        Assert.DoesNotContain((short)1, output.Town.Data().Inventories.Keys);
        Assert.All(output.Town.Sims(), sim => Assert.DoesNotContain(1, sim.Relationships.Keys));

        // Bob's player still thinks Mortimer is alive, and even got to like him more.
        var newbies = Merge(output.Town, Start, Start.WithFeeling(Bob, Mortimer, 50, 0, 5, 0), Newbies, [Goths]);
        Assert.Null(newbies.Town.Find(Mortimer));
        Assert.DoesNotContain(1, newbies.Town.Find(Bob)!.Relationships.Keys);
        Assert.Same(newbies.Town, TownMerge.ApplyHeld(newbies.Town, newbies.Held));
    }

    [Fact]
    public void AnIdLeftByOneChildCanGoToTheNext()
    {
        var first = Start.WithBaby(Goths, GothSlot, "Cassandra", 0xCA55).WithFriendship(0xCA55, Chris, 80);
        var town = Merge(Start, Start, first, Goths).Town;
        var second = Bury(first, 0xCA55).WithBaby(Goths, GothSlot, "Alexander", 0xA1EC).WithFriendship(0xA1EC, Chris, 15);
        var output = Merge(town, first, second, Goths);
        Assert.Equal([0xCA55u], output.RemovedSims);
        Assert.Equal([Mortimer, Bella, 0xA1ECu], output.Town.Household(Goths).Members);
        Assert.Equal([15, 0, 15, 0], output.Town.Feels(Chris, 0xA1EC)!);
    }

    [Fact]
    public void AGhostStaysWithItsHouse()
    {
        var ghost = Start.WithHousehold(Goths, f => f.WithoutMember(Mortimer)).WithPersonData(Mortimer, PersonData.FamilyNumber, 0)
            .WithPersonData(Mortimer, PersonData.LingeringHouseNumber, 5);
        var town = Merge(Start, Start, ghost, Goths).Town;
        Assert.Equal(5, town.Find(Mortimer)!.PersonData![(int)PersonData.LingeringHouseNumber]);
        var later = Merge(town, town, town.WithPersonData(Mortimer, PersonData.IsGhost, 1), Goths);
        Assert.Contains(Mortimer, later.OwnSims);
        Assert.Equal(1, later.Town.Find(Mortimer)!.PersonData![(int)PersonData.IsGhost]);
        Assert.Equal([Mortimer], Merge(later.Town, later.Town, Bury(later.Town, Mortimer), Goths).RemovedSims);
    }

    [Fact]
    public void SeveralSavesInARowOnlyCountOnce()
    {
        var first = Start.WithFeeling(Chris, Bella, 20, 0, 0, 0).WithFeeling(Bella, Chris, 20, 0, 0, 0);
        var second = first.WithFeeling(Chris, Bella, 35, 0, 0, 0);
        var town = Merge(Start, Start, first, Goths).Town;
        town = Merge(town, first, second, Goths).Town;
        Assert.Equal([35, 0, 0, 0], town.Feels(Chris, Bella)!);
        // Offline saves are sent as one. The result has to match.
        Assert.Equal(Describe(town), Describe(Merge(Start, Start, second, Goths).Town));
    }

    [Fact]
    public void SharedTypeAttributesTakeOnlyWhatChanged()
    {
        var goths = Merge(Start, Start, Start.WithAttributes(PhoneType, 9, 2, 3), Goths).Town;
        var both = Merge(goths, Start, Start.WithAttributes(PhoneType, 1, 2, 8), Newbies).Town;
        Assert.Equal([9, 2, 8], both.Attributes(PhoneType));
    }

    [Fact]
    public void TutorialAndCurrentHouseBelongToTheServer()
    {
        var after = Start.WithChunkDataResized(ResourceType.Parse("NGBH"), 1, Start.Data().WithData([7, 1, 5]).Write());
        Assert.Equal(new short[] { 0, 3, 0 }, Merge(Start, Start, after, Goths).Town.Data().Data.Take(3));
    }

    [Fact]
    public void AVisitorFromCustomContentGetsOneSharedRecord()
    {
        var maid = Sim(CatalogSlot + 3, "Maid", 0x9001, 0);
        var goths = Start.WithSims(sims => sims.Append(maid)).WithFriendship(Bella, 0x9001, 40);
        var newbies = Start.WithSims(sims => sims.Append(maid)).WithFriendship(Bob, 0x9001, 30);
        var town = Both(goths, newbies, gothsFirst: true, out _);
        Assert.Equal([40, 0, 40, 0], town.Feels(0x9001, Bella)!);
        Assert.Equal([30, 0, 30, 0], town.Feels(0x9001, Bob)!);
    }

    [Fact]
    public void ChangesToTheRestOfTheTownAreLeftOutAndLogged()
    {
        var after = Start.WithChunkDataResized(ResourceType.Str, 9, StringTable.CreateLanguageValues(["Vandalised"], 1))
            .WithAddedChunk(ResourceType.Parse("FAMI"), 77, Family.CreateNew(77, 9, []).Write(77));
        var output = Merge(Start, Start, after, Goths);
        Assert.Equal(Start.Find(ResourceType.Str, 9)!.Data.ToArray(), output.Town.Find(ResourceType.Str, 9)!.Data.ToArray());
        Assert.Null(output.Town.Find(ResourceType.Parse("FAMI"), 77));
        Assert.Contains(output.Notes, note => note.Contains("STR# #9", StringComparison.Ordinal));
    }

    [Fact]
    public void MovingHouseOrTakingAnUnclaimedVacationIsRefused()
    {
        Assert.Throws<InvalidDataException>(() => Merge(Start, Start, Start.WithHousehold(Goths, f => f.WithHouseNumber(9)), Goths));
        var trip = Start.WithHousehold(Goths, f => f.WithFields(field0x13C: 41));
        Assert.Throws<InvalidDataException>(() => Merge(Start, Start, trip, Goths));
        Assert.Equal(41, Merge(Start, Start, trip, Goths, vacation: 41).Town.Household(Goths).Field0x13C);
    }

    [Fact]
    public void TakingSomeoneElsesSimWithoutAMoveIsImpossible()
    {
        // Claiming Bob as family is the only way to write his record, and that's refused while he's being played.
        var theft = Start.WithHousehold(Goths, f => f.WithMember(Bob)).WithPersonData(Bob, PersonData.JobPromotionLevel, 1);
        Assert.Throws<MergeRefusedException>(() => Merge(Start, Start, theft, Goths, [Newbies]));
    }
}
