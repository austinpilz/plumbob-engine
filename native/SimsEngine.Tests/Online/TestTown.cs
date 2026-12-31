using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsTown;

namespace SimsEngine.Tests.Online;

/// <summary>A small town built from nothing: Goth in house 5, Newbie in house 1, Roomies in house 3, plus a stray dog's family.</summary>
internal static class TestTown
{
    internal const ushort Goths = 1, Newbies = 2, Roomies = 3, Strays = 4000;
    internal const uint Mortimer = 0x1001, Bella = 0x1002, Bob = 0x2001, Betty = 0x2002, Chris = 0x3001, Dog = 0x4001;
    internal const uint PhoneType = 0x7001;

    private static readonly ResourceType Nbrs = ResourceType.Parse("NBRS"), Fami = ResourceType.Parse("FAMI"),
        Ngbh = ResourceType.Parse("NGBH"), Tatt = ResourceType.Parse("TATT");

    internal static Neighbor Sim(int slot, string name, uint guid, int family, params (int Toward, int[] Values)[] feelings)
    {
        var data = new short[256];
        data[(int)PersonData.FamilyNumber] = (short)family;
        data[(int)PersonData.NeighborId] = (short)(slot + 1);
        data[(int)PersonData.PersonAge] = 27;
        return new Neighbor(slot, 10, name, 0, data, (short)(slot + 1), guid,
            feelings.ToDictionary(f => f.Toward, f => (IReadOnlyList<int>)f.Values), 10);
    }

    internal static IffFile Neighborhood()
    {
        Neighbor[] sims =
        [
            Sim(0, "Mortimer", Mortimer, Goths, (2, [80, 1, 70, 1]), (3, [10, 0, 5, 0])),
            Sim(1, "Bella", Bella, Goths, (1, [80, 1, 70, 1])),
            Sim(2, "Bob", Bob, Newbies, (4, [90, 1, 80, 1]), (1, [10, 0, 5, 0])),
            Sim(3, "Betty", Betty, Newbies, (3, [90, 1, 80, 1])),
            Sim(4, "Chris", Chris, Roomies),
            Sim(5, "Dog", Dog, Strays),
        ];
        var names = StringTable.CreateLanguageValues(["Goth"], 1);
        return new IffFile(ChunkBuilder.File(
            ("NGBH", 1, NeighborhoodData.Write([0, 3, 0], new Dictionary<short, IReadOnlyList<NeighborhoodData.InventoryItem>>
                { [1] = [new(2, 0xAA, 1)], [3] = [new(2, 0xBB, 2)] })),
            ("FAMI", 0, Family.CreateNew(0, 0, []).Write(0)),
            ("FAMI", Goths, Family.CreateNew(1, 5, [Mortimer, Bella], 1000, 5000, 1).Write(Goths)),
            ("FAMI", Newbies, Family.CreateNew(2, 1, [Bob, Betty], 2000, 6000, 1).Write(Newbies)),
            ("FAMI", Roomies, Family.CreateNew(3, 3, [Chris], 3000, 7000, 1).Write(Roomies)),
            ("FAMI", Strays, Family.CreateNew(4000, 0, [Dog], 0, 0, 0x18).Write(Strays)),
            ("FAMs", Goths, names), ("FAMs", Newbies, StringTable.CreateLanguageValues(["Newbie"], 1)),
            ("FAMs", Roomies, StringTable.CreateLanguageValues(["Roomies"], 1)),
            ("TATT", 1, TypeAttributes.Write(new Dictionary<uint, short[]> { [PhoneType] = [1, 2, 3] })),
            ("STR#", 9, StringTable.CreateLanguageValues(["Whole town"], 1)),
            ("NBRS", 1, new Neighbors(0x49, sims.Length, sims).WriteChunkData(swap: false))), "Neighborhood.iff");
    }

    internal static IReadOnlyList<Neighbor> Sims(this IffFile town) => Neighbors.Read(town, town.OfType(Nbrs).Single()).Entries;
    internal static Neighbor? Find(this IffFile town, uint guid) => town.Sims().SingleOrDefault(sim => sim.Guid == guid);
    internal static Family Household(this IffFile town, ushort id) => Family.Read(town, town.Find(Fami, id)!);
    internal static NeighborhoodData Data(this IffFile town) => NeighborhoodData.Read(town, town.Find(Ngbh, 1)!);
    internal static short[] Attributes(this IffFile town, uint type) => TypeAttributes.Read(town, town.Find(Tatt, 1)!).AttributesByGuid[type];

    /// <summary>What <paramref name="sim"/> feels toward <paramref name="toward"/>, or null if they never met.</summary>
    internal static int[]? Feels(this IffFile town, uint sim, uint toward) =>
        town.Find(sim)?.Relationships.GetValueOrDefault(town.Find(toward)!.NeighborId)?.ToArray();

    internal static IffFile WithSims(this IffFile town, Func<IReadOnlyList<Neighbor>, IEnumerable<Neighbor>> edit)
    {
        var chunk = town.OfType(Nbrs).Single();
        var roster = Neighbors.Read(town, chunk);
        var next = edit(roster.Entries).ToArray();
        return town.WithChunkDataResized(Nbrs, 1,
            new Neighbors(roster.Version, Math.Max(roster.SlotCount, next.Max(sim => sim.Slot) + 1), next).WriteChunkData(swap: false));
    }

    internal static IffFile WithSim(this IffFile town, uint guid, Func<Neighbor, Neighbor> edit) =>
        town.WithSims(sims => sims.Select(sim => sim.Guid == guid ? edit(sim) : sim));

    internal static IffFile WithFeeling(this IffFile town, uint sim, uint toward, params int[]? values)
    {
        var id = (town.Find(toward) ?? throw new InvalidOperationException("No such Sim")).NeighborId;
        return town.WithSim(sim, record =>
        {
            var next = new Dictionary<int, IReadOnlyList<int>>(record.Relationships);
            if (values is null) next.Remove(id); else next[id] = values;
            return record with { Relationships = next };
        });
    }

    internal static IffFile WithFriendship(this IffFile town, uint a, uint b, int score) =>
        town.WithFeeling(a, b, score, 0, score, 0).WithFeeling(b, a, score, 0, score, 0);

    internal static IffFile WithPersonData(this IffFile town, uint guid, PersonData field, short value) => town.WithSim(guid, sim =>
    {
        var data = sim.PersonData!.ToArray();
        data[(int)field] = value;
        return sim with { PersonData = data };
    });

    internal static IffFile WithHousehold(this IffFile town, ushort id, Func<Family, Family> edit) =>
        town.WithChunkDataResized(Fami, id, edit(town.Household(id)).Write(id));

    internal static IffFile WithInventory(this IffFile town, short neighbor, params NeighborhoodData.InventoryItem[] items) =>
        town.WithChunkDataResized(Ngbh, 1, town.Data().WithInventories(
            new Dictionary<short, IReadOnlyList<NeighborhoodData.InventoryItem>>(town.Data().Inventories) { [neighbor] = items }).Write());

    internal static IffFile WithAttributes(this IffFile town, uint type, params short[] values)
    {
        var chunk = town.Find(Tatt, 1)!;
        var next = TypeAttributes.Read(town, chunk).AttributesByGuid.ToDictionary(pair => pair.Key, pair => pair.Value);
        next[type] = values;
        return town.WithChunkDataResized(Tatt, 1, TypeAttributes.Write(next));
    }

    /// <summary>A baby, as the engine records one: a new Sim in the family, in the given slot, whom both parents love.</summary>
    internal static IffFile WithBaby(this IffFile town, ushort family, int slot, string name, uint guid)
    {
        var parents = town.Household(family).Members;
        town = town.WithSims(sims => sims.Append(Sim(slot, name, guid, family)));
        foreach (var parent in parents) town = town.WithFriendship(parent, guid, 100);
        return town.WithHousehold(family, home => home.WithMember(guid));
    }

    internal static byte[] House(int number, int version = 0) => ChunkBuilder.File(
        ("ObjM", 1, EmptyObjects()), ("objt", 0, EmptyTypes()), ("TEST", 1, [(byte)number, (byte)version]));

    private static byte[] EmptyObjects()
    {
        var objm = PersistWriter.Start(false, 0x45, "MjbO");
        objm.WriteCodingFlag(false);
        objm.Int16(0);
        objm.BeginBlock();
        objm.Int16(0);
        objm.Int32(0);
        objm.String("");
        return objm.ToArray();
    }

    private static byte[] EmptyTypes()
    {
        var objt = PersistWriter.Start(false, 3, "tjbo");
        objt.Int32(0);
        return objt.ToArray();
    }

    internal static byte[] PersonFile(uint guid, string name, int version = 0)
    {
        var objd = new ChunkBuilder();
        for (var field = 0; field < 80; field++)
            objd.U16(field switch
            {
                (int)ObjdField.Version1 => 138,
                (int)ObjdField.Type => 2,
                (int)ObjdField.Guid1 => unchecked((ushort)guid),
                (int)ObjdField.Guid2 => unchecked((ushort)(guid >> 16)),
                (int)ObjdField.BodyStringsId => 200,
                (int)ObjdField.NumAttributes => 8,
                _ => 0,
            });
        return ChunkBuilder.File(("OBJD", 128, objd.ToArray()),
            ("STR#", 200, StringTable.CreateLanguageValues(["adult", "b001fa_lgt,lgt", "c001fa_lgt,lgt"], 1)),
            ("CTSS", 2000, StringTable.CreateLanguageValues([name, $"Version {version}"], 1)));
    }

    internal static void WriteTo(string userData)
    {
        Directory.CreateDirectory(Path.Combine(userData, "Houses"));
        Directory.CreateDirectory(Path.Combine(userData, "Characters"));
        File.WriteAllBytes(Path.Combine(userData, TownPaths.Neighborhood), Neighborhood().Bytes.ToArray());
        foreach (var house in new[] { 1, 3, 5, 40, 41 })
            File.WriteAllBytes(Path.Combine(userData, TownPaths.House(house)), House(house));
        (uint, string)[] people = [(Mortimer, "Mortimer"), (Bella, "Bella"), (Bob, "Bob"), (Betty, "Betty"), (Chris, "Chris"), (Dog, "Dog")];
        for (var index = 0; index < people.Length; index++)
            File.WriteAllBytes(Path.Combine(userData, "Characters", $"User{index + 1:D5}.iff"), PersonFile(people[index].Item1, people[index].Item2));
        File.WriteAllText(Path.Combine(userData, "secret.txt"), "not part of the town");
    }
}
