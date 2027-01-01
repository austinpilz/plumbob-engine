using System.Numerics;
using SimsEngine.Simulation;
using SimsSimulation;
using Xunit;

namespace SimsEngine.Tests.E2E;

public sealed partial class GenerationsE2ETests
{
    [Fact]
    public void CreatedTeenKeepsAgeAndOutfitAfterMoveInAndReload()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(9), 9);
        var pack = TrustedPack(profile);
        int family;
        using (var setup = E2EHarness.StartServer(profile, house: 0, packOverlay: pack))
        {
            object[] members = [
                new { name = "Nora", code = "fafit", skin = "med" },
                new { name = "Mae", code = "fcchd", age = "teen", skin = "lgt", bodyChoice = "teen-3" }
            ];
            var created = setup.HandleJson("createHousehold", new { familyName = "Plum", moveIn = false, members });
            Assert.True(created.GetProperty("ok").GetBoolean(), created.ToString());
            family = created.GetProperty("result").GetProperty("family").GetInt32();
        }
        using var server = E2EHarness.StartServer(profile, house: 9, packOverlay: pack);
        System.Text.Json.JsonElement Run(string op, object args)
        {
            var result = server.HandleJson(op, args);
            Assert.True(result.GetProperty("ok").GetBoolean(), result.ToString());
            return result.GetProperty("result");
        }
        void Check()
        {
            Host(server).Tick(15);
            var familyMembers = server.World!.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.FamilyNumber] == family).ToArray();
            var teen = familyMembers.Single(PersonAgeCategory.IsChild);
            Assert.Equal(YouthStage.Teen, teen.Youth);
            var record = People(server, profile)[unchecked((uint)teen.TypeRecord!.Key)];
            Assert.Equal(unchecked((uint)familyMembers.Single(p => !PersonAgeCategory.IsChild(p)).TypeRecord!.Key), record.FirstParent);
            Run("selectSim", new { objectID = teen.Id });
            var draft = Run("cheat", new { code = "edit_char" });
            Assert.Equal("teen", draft.GetProperty("age").GetString());
            Assert.Equal(3, draft.GetProperty("bodyIndex").GetInt32());
        }
        Run("moveInFamily", new { family });
        Check();
        Run("save", new { canonical = true });
        Run("openLot", new { house = 9 });
        Check();
    }

    private static AvatarSceneGeometry.Part[] HandMeshes(IEnumerable<AvatarSceneGeometry.Part> parts) =>
        parts.GroupBy(part => (part.TextureHash, part.Vertices.Length)).Single(group => group.Count() == 2).ToArray();

    private static (int Count, string Texture)[] VisibleHands(SimulationWorld world, XPerson sim)
    {
        var geometry = AvatarSceneGeometry.For(world.ObjectRegistry!.GameRoot!, world.ObjectRegistry!);
        var parts = geometry.Build(sim, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
        Assert.True(parts.Count >= 4);
        return HandMeshes(parts).Select(p => (p.Vertices.Length, p.TextureHash)).ToArray();
    }

    private sealed class SchoolHouse : IDisposable
    {
        internal readonly IsolatedProfileScope Profile;
        internal readonly DirectPackOverlay Pack;
        internal readonly ServerSession Server;
        internal readonly SimulationWorld World;
        internal readonly XPerson Parent, Pupil, Friend;
        internal readonly HashSet<string> Animations = [];
        private readonly PluginHost plugins;
        private readonly List<string> dialogs = [];
        private long ticks;

        internal SchoolHouse(bool populate = false, string pupilHead = "c002fc_lisa|c002fclgt_lisa01")
        {
            Profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(9), 9);
            if (populate) NeighborhoodPopulation.Ensure(Profile.Profile, Profile.UserData, Profile.GameDir, 1);
            Pack = TrustedPack(Profile);
            int family;
            using (var setup = E2EHarness.StartServer(Profile, house: 0, packOverlay: Pack))
            {
                var members = new[]
                {
                    new { name = "Nora", code = "fafit", skin = "med", headChoice = "c002fa_ponytail|c002famed_mom" },
                    new { name = "Mae", code = "fcchd", skin = "lgt", headChoice = pupilHead },
                    new { name = "Leo", code = "mcchd", skin = "drk", headChoice = "c002mc_sht|c002mcdrk_sht" }
                };
                var created = setup.HandleJson("createHousehold", new { familyName = "Brooks", moveIn = false, members });
                Assert.True(created.GetProperty("ok").GetBoolean(), created.ToString());
                family = created.GetProperty("result").GetProperty("family").GetInt32();
            }
            Server = E2EHarness.StartServer(Profile, house: 9, packOverlay: Pack);
            var result = Server.HandleJson("moveInFamily", new { family });
            Assert.True(result.GetProperty("ok").GetBoolean(), result.ToString());
            World = Server.World!;
            plugins = Host(Server);
            plugins.NotifyWorldLoaded();
            var people = World.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.FamilyNumber] == family).ToArray();
            Parent = people.Single(p => !PersonAgeCategory.IsChild(p));
            Pupil = people.Single(p => PersonAgeCategory.IsChild(p) && p[PersonData.Gender] == 1);
            Friend = people.Single(p => PersonAgeCategory.IsChild(p) && p[PersonData.Gender] == 0);
            Server.HandleJson("freeWill", new { enabled = false });
            Server.HandleJson("speed", new { value = 1 });
            World.Clock.Restore(15, 0, 0);
            foreach (var sim in people)
            {
                World.SetObjectPosition(sim, new ObjectPosition(344 + Array.IndexOf(people, sim) * 32, 312, 1));
                foreach (var other in people.Where(p => p != sim))
                {
                    var n = other[PersonData.NeighborId];
                    var saved = World.Neighbors[sim[PersonData.NeighborId]].Relationships;
                    foreach (var (table, key) in new[] { (sim.Relationships, other.Id), (saved, n) })
                    {
                        table.Resize(key, Math.Max(4, table.Count(key)));
                        table.Set(key, 0, 90);
                        table.Set(key, 2, 95);
                    }
                }
            }
            var lot = new PluginWorld(() => World, () => 9, () => (ushort)family, () => null, () => false);
            foreach (var sim in people)
                foreach (var other in people.Where(p => p.Id > sim.Id))
                    Assert.True(lot.AdjustDailyFriendship(sim.Id, other.Id, 5));
            Answer(Server, World, dialogs);
            plugins.Tick(ticks);
            AgeYouth(Server, Pupil, 10);
            AgeYouth(Server, Friend, 10);
            Step(15);
            Select(Pupil);
        }

        public void Dispose()
        {
            Server.Dispose();
            Profile.Dispose();
        }

        internal void Select(XPerson sim) =>
            Assert.True(Server.HandleJson("selectSim", new { objectID = sim.Id }).GetProperty("ok").GetBoolean());

        internal void Step(int count = 1)
        {
            for (var i = 0; i < count; i++)
            {
                foreach (var sim in new[] { Pupil, Parent, Friend })
                {
                    foreach (var need in new[] { 3, 5, 6, 7, 8, 9, 14, 15 }) sim.Motives[need] = 80;
                    if (sim.AnimationPlayback is { } playback) Animations.Add(playback.Clip.Name);
                }
                Server.BatchRun(1);
                Answer(Server, World, dialogs);
                plugins.Tick(++ticks);
            }
        }

        internal void Until(Func<bool> done, int limit = 3000)
        {
            for (var i = 0; i < limit && !done(); i++) Step();
            Assert.True(done(), $"Time {World.Clock.Hour}:{World.Clock.Minute} {string.Join(", ", Animations)}");
        }

        internal XObject Buy(uint guid, int x = 22, int y = 21, int direction = 1)
        {
            Server.HandleJson("speed", new { value = 0 });
            var result = Server.HandleJson("buyObject", new { guid, x = x*16+8, y = y*16+8, level = 1, direction });
            Assert.True(result.GetProperty("ok").GetBoolean(), result.ToString());
            Server.HandleJson("speed", new { value = 1 });
            return World.ObjectById(result.GetProperty("result").GetProperty("objectID").GetInt16())!;
        }

        internal string[] Entries(XObject target) =>
            Server.HandleJson("menu", new { objectID = target.Id }).GetProperty("result").EnumerateArray()
                .Where(e => e.TryGetProperty("entry", out _)).Select(e => e.GetProperty("entry").GetString()!).ToArray();

        internal void Order(XObject target, string entry)
        {
            Assert.Contains(entry, Entries(target));
            var answer = Server.HandleJson("interact", new { objectID = target.Id, plugin = "local.generations", entry });
            Assert.True(answer.GetProperty("ok").GetBoolean(), answer.ToString());
        }
    }

    [Fact]
    public void MirrorFitsInstalledHairAcrossDifferentHeadLayouts()
    {
        using var house = new SchoolHouse();
        var geometry = AvatarSceneGeometry.For(house.Profile.GameDir, house.World.ObjectRegistry!);
        var catalog = geometry.HairOptions();
        Assert.Contains("bob", catalog.Keys);
        Assert.Contains("pony", catalog.Keys);
        Assert.Contains("long", catalog.Keys);
        var installed = catalog.Values.Select(o => o.File).ToHashSet(StringComparer.OrdinalIgnoreCase);
        var game = house.Profile.GameDir;
        var source = SimsEngine.Content.CharacterSearchPath.Skins(game).Files
            .Concat(SimsEngine.Content.CharacterSearchPath.Animation(game).Files);
        var expected = source.Where(f => !f.Folder.StartsWith("Downloads", StringComparison.OrdinalIgnoreCase) &&
                     System.Text.RegularExpressions.Regex.IsMatch(f.Name.ToLowerInvariant(), @"^xskin-c[0-9]{3}[fm][ac].*-head-head\.(skn|bmf)$"))
            .Select(f => Path.GetFileNameWithoutExtension(f.Name));
        Assert.Empty(expected.Except(installed, StringComparer.OrdinalIgnoreCase));

        foreach (var group in catalog.Values.GroupBy(o => o.Child))
        {
            var reference = group.First(o => o.Label == "Crew Cut");
            if (!group.Key && group.FirstOrDefault(o => o.Appearance == "c036fa_cowg") is { } fringe)
            {
                var fit = AvatarSceneGeometry.JoinHair(fringe.Part, reference.Part, out int seam);
                var edge = fit.Faces.Take(seam).SelectMany(f => new[] { f.A, f.B, f.C })
                    .Select(i => fit.Vertices[i].Position).ToHashSet();
                var shared = fit.Faces.Skip(seam).SelectMany(f => new[] { f.A, f.B, f.C })
                    .Select(i => fit.Vertices[i].Position).Where(edge.Contains);
                Assert.Contains(shared, p => p.X > .26f && p.Z > .25f && MathF.Abs(p.Y) < .002f);
            }
            var bob = group.First(o => o.Label == "Bob");
            var crew = AvatarSceneGeometry.JoinHair(bob.Part, reference.Part, out int split, false);
            var scalp = crew.Faces.Skip(split).SelectMany(f => new[] { f.A, f.B, f.C }).Select(i => crew.TextureCoordinates[i]).ToArray();
            Assert.True(scalp.Max(p => p.X) - scalp.Min(p => p.X) > .65f);
            Assert.All(scalp, p => Assert.InRange(p.Y, 0f, .47f));
            var custom = reference.Part.Mesh with
            {
                Name = "xskin-c999fc_custom-HEAD-HEAD",
                Faces = reference.Part.Mesh.Faces.Reverse().ToArray(),
                Vertices = reference.Part.Mesh.Vertices.Select(v => v.Position.Z < 0
                    ? v with { Position = v.Position * new Vector3(1, 1.05f, 1.03f) } : v).ToArray()
            };
            var customPart = Assert.IsType<AvatarSceneGeometry.HairPart>(geometry.SplitHead(custom));
            Assert.Null(geometry.SplitHead(custom with { Faces = [] }));
            foreach (var option in group)
            {
                var fit = AvatarSceneGeometry.JoinHair(reference.Part, option.Part);
                Assert.Equal(fit.Vertices.Count, fit.TextureCoordinates.Count);
                Assert.Equal(fit.Vertices.Count, Assert.Single(fit.Bindings).VertexCount);
                Assert.All(fit.Vertices, v => Assert.True(float.IsFinite(v.Position.LengthSquared())));
                Assert.All(fit.Faces, triangle => Assert.True(triangle.A < fit.Vertices.Count &&
                    triangle.B < fit.Vertices.Count && triangle.C < fit.Vertices.Count));
                var reverse = AvatarSceneGeometry.JoinHair(option.Part, customPart);
                Assert.All(option.Part.Ring, point => Assert.Contains(reverse.Vertices, v => v.Position == point));
            }
        }
        foreach (var actor in new[] { house.Friend, house.Parent })
        {
            var mirror = house.Buy(0xdfd8f77a, actor == house.Friend ? 25 : 21, 23);
            if (actor == house.Friend) AgeYouth(house.Server, actor, 5);
            house.Select(actor);
            house.Step(16);
            var menu = geometry.HairMenu(actor);
            Assert.All(menu, entry => Assert.Equal(actor == house.Friend, catalog[entry.Id].Child));
            var choice = menu.First(m => m.Name == (actor == house.Parent ? "Long Hair" : "Bob"));
            house.Order(mirror, "prepare-hair-" + choice.Id);
            house.Until(() => actor.HairStyle == choice.Id, 1200);
            Assert.Contains("prepare-hair-original", house.Entries(mirror));
            Assert.DoesNotContain("prepare-hair-" + choice.Id, house.Entries(mirror));
        }
    }

    [Fact]
    public void TeenMirrorKeepsFaceAndGlassesAcrossHaircuts()
    {
        using var house = new SchoolHouse(pupilHead: "c006fc_nerd|c006fclgt_nerd");
        var sim = house.Pupil;
        AgeYouth(house.Server, sim, 12);
        house.Select(sim);
        house.World.Clock.Restore(16, 0, 0);
        house.Step(16);
        var mirror = house.Buy(0xdfd8f77a, 22, 23);
        var geometry = AvatarSceneGeometry.For(house.Profile.GameDir, house.World.ObjectRegistry!);
        List<AvatarSceneGeometry.PosedHeadMesh> Head() =>
            geometry.BuildHeadMeshes(sim, 1, 0, (_, _) => 0, new LotCamera(0, 128, 128), portrait: true);
        var original = Head();
        var skull = original.Single(m => m.Faces.Length == 142);
        Assert.True(original.Count > 1);
        var catalog = geometry.HairOptions();
        var menu = geometry.HairMenu(sim);
        Assert.Equal(catalog.Values.Count(o => !o.Child), menu.Count);
        Assert.All(menu, entry => Assert.False(catalog[entry.Id].Child));
        foreach (var label in new[] { "Bob", "Long Hair", "Ponytail", "Original" })
        {
            var style = geometry.HairMenu(sim).Single(entry => entry.Name == label).Id;
            house.Order(mirror, "prepare-hair-" + style);
            house.Until(() => sim.HairStyle == (style == "original" ? null : style), 1200);
            var current = Head();
            Assert.Equal(original.Count + (style == "original" ? 0 : 1), current.Count);
            var cut = current.Single(m => m.Texture.SequenceEqual(skull.Texture));
            Assert.Equal(skull.Texture, cut.Texture);
            if (style == "original")
            {
                Assert.Equal(skull.Faces, cut.Faces);
                Assert.Equal(skull.UVs, cut.UVs);
            }
            else
            {
                Assert.False(skull.Faces.SequenceEqual(cut.Faces));
                Assert.True(skull.UVs.Intersect(cut.UVs).Count() >= 30);
            }
            foreach (var part in original.Where(m => m != skull))
                Assert.Contains(current, m => m.Texture.SequenceEqual(part.Texture) && m.Faces.SequenceEqual(part.Faces));
            Assert.DoesNotContain("prepare-hair-" + style, house.Entries(mirror));
        }
    }

    [Theory]
    [InlineData(23, 19, 0)]
    [InlineData(15, 16, 8)]
    public void TeenPaperRouteLeavesOnFootAndPaysOnlyForAFullShift(int x, int y, int minutesLate)
    {
        using var house = new SchoolHouse();
        var sim = house.Pupil;
        var world = house.World;
        world.SetObjectPosition(sim, new ObjectPosition(x * 16 + 8, y * 16 + 8, 1));
        sim[PersonData.JobPerformance] = 9;
        house.Step(15);
        Assert.DoesNotContain("school-papers", house.Entries(sim));
        sim[PersonData.JobPerformance] = 3;
        house.Step(15);
        int Funds() => world.FamilyBudget!.ReadFamilyBudget();
        var start = Funds();
        house.Order(sim, "school-papers");
        var portals = OffLotTransitManager.CollectBorderPedestrianPortals(world, world.ActiveLotDimension);
        Assert.True(sim.ActionQueue.Any(x => x.Owner?.TypeRecord?.Key == 0x7c4), string.Join(", ", portals));
        for (var tick = 0; tick < 1800 && sim.Trip == null; tick++) house.Step();
        Assert.True(sim.Trip != null, $"Exits {string.Join(", ", portals)}; position {sim.Position}, route {sim[PersonData.RouteResult]} {string.Join(", ", house.Animations)}");
        house.Step(5);
        Assert.Contains(world.OffLotTransit.DepartingPeople, departure => departure.Person == sim);
        Assert.Equal(12, world.LotRoomMaps[1].FloorGridWordOrZeroAt(sim.Position.X >> 4, sim.Position.Y >> 4));
        Assert.Equal(start, Funds());
        var result = house.Server.HandleJson("cancelAction", new { objectID = sim.Id, token = sim.Trip.Token });
        Assert.True(result.GetProperty("ok").GetBoolean(), result.ToString());
        house.Until(() => sim.Trip == null);
        house.Step(2);
        Assert.Contains(world.OffLotTransit.ApproachingPeople, arrival => arrival.PersonId == sim.Id);
        house.Until(() => !world.OffLotTransit.ShouldHoldObjectTick(sim));
        Assert.Equal(start, Funds());
        house.Order(sim, "school-papers");
        house.Until(() => sim.Trip != null);
        var arrival = sim.Trip!.Due + minutesLate;
        world.Clock.Restore(arrival / 60 % 24, arrival % 60, 0);
        house.Step(16);
        Assert.Null(sim.Trip);
        Assert.Equal(start + 30, Funds());
        house.Until(() => !world.OffLotTransit.ShouldHoldObjectTick(sim));
        world.Clock.Restore(16, 0, 0);
        Assert.DoesNotContain("school-papers", house.Entries(sim));
        Assert.Equal(YouthStage.Teen, sim.Youth);
        house.Step(30);
        Assert.Equal(start + 30, Funds());
    }

    [Fact]
    public void TeenStillComesHomeIfTheActivityStopsUpdating()
    {
        using var house = new SchoolHouse();
        var sim = house.Pupil;
        sim[PersonData.JobPerformance] = 3;
        house.Step(15);
        house.Order(sim, "school-papers");
        house.Until(() => sim.Trip != null);
        var arrival = sim.Trip!.Due + 8;
        house.World.Clock.Restore(arrival / 60 % 24, arrival % 60, 0);
        house.Server.BatchRun(1);
        Assert.NotNull(sim.Trip);
        arrival += 3;
        house.World.Clock.Restore(arrival / 60 % 24, arrival % 60, 0);
        house.Server.BatchRun(1);
        Assert.Null(sim.Trip);
    }

    [Fact]
    public void TeenPromAndFormalClothesSurviveAnEveningSave()
    {
        using var house = new SchoolHouse();
        var sim = house.Pupil;
        var dresser = house.Buy(0x0fd4ccef, 26, 22);
        Assert.DoesNotContain("school-prom", house.Entries(sim));
        AgeYouth(house.Server, sim, 12);
        house.World.Clock.Restore(17, 0, 0);
        house.Step(16);
        house.Order(sim, "school-accept");
        var hands = VisibleHands(house.World, sim);
        house.Order(dresser, "prepare-velvet");
        house.Until(() => sim.PresentationCharacter != null && !sim.NativeOutfitTransitionActive);
        house.World.Clock.Restore(18, 30, 0);
        house.Step(16);
        Assert.Contains("school-prom", house.Entries(sim));
        house.Order(sim, "school-prom");
        house.Until(() => sim.Trip != null);
        house.Step(90);
        Assert.Equal(1320, sim.Trip!.Due % 1440);
        Assert.True(house.Server.HandleJson("save", new { canonical = true }).GetProperty("ok").GetBoolean());
        using var resumed = E2EHarness.StartServer(house.Profile, house: 9, packOverlay: house.Pack);
        var host = Host(resumed);
        var world = resumed.World!;
        host.Tick(0);
        host.Tick(15);
        var teen = world.WalkOrder.OfType<XPerson>().Single(s => s.TypeRecord?.Key == sim.TypeRecord!.Key);
        Assert.True(teen.Trip != null, $"No trip at {world.Clock.Hour}:{world.Clock.Minute}, {teen.Position} {teen.Youth}");
        resumed.HandleJson("speed", new { value = 1 });
        resumed.BatchRun(1);
        Assert.NotNull(teen.PresentationCharacter);
        Assert.Equal(hands, VisibleHands(world, teen));
        world.Clock.Restore(22, 0, 0);
        host.Tick(30);
        Assert.Null(teen.Trip);
        resumed.HandleJson("speed", new { value = 1 });
        resumed.BatchRun(1);
        Assert.Contains(world.OffLotTransit.ApproachingPeople, arrival => arrival.PersonId == teen.Id);
        world.Clock.Restore(23, 45, 0);
        host.Tick(45);
        resumed.BatchRun(1);
        Assert.Null(teen.PresentationCharacter);
    }

    [Fact]
    public void TeenCurfewRequiresPermissionAndSneakingOutHasConsequences()
    {
        using var house = new SchoolHouse();
        var sim = house.Pupil;
        sim[PersonData.JobPerformance] = 2;
        house.World.Clock.Restore(20, 0, 0);
        house.Step(15);
        Assert.Contains("school-sneak", house.Entries(sim));
        Assert.DoesNotContain("school-out", house.Entries(sim));
        house.Order(house.Parent, "ask-curfew");
        house.Until(() => house.Entries(sim).Contains("school-out"));
        Assert.DoesNotContain("school-sneak", house.Entries(sim));
        house.Select(house.Friend);
        house.Order(house.Friend, "school-sneak");
        house.Until(() => house.Friend.Trip != null);
        var due = house.Friend.Trip!.Due;
        house.World.Clock.Restore(due / 60 % 24, due % 60, 0);
        house.Step(16);
        house.Until(() => !house.World.OffLotTransit.ShouldHoldObjectTick(house.Friend));
        house.World.Clock.RestoreProgress(house.World.Clock.Ticks, 1);
        house.World.Clock.Restore(17, 0, 0);
        house.Step(15);
        Assert.DoesNotContain("school-out", house.Entries(house.Friend));
        house.Select(sim);
        Assert.Contains("school-out", house.Entries(sim));
    }

    [Theory]
    [InlineData(0, 500)]
    [InlineData(6, 0)]
    public void TeenScholarshipIsPaidOnceAtGraduation(short grade, int prize)
    {
        using var house = new SchoolHouse();
        var sim = house.Pupil;
        sim[PersonData.JobPerformance] = grade;
        AgeYouth(house.Server, sim, 13);
        house.Step(16);
        var before = house.World.FamilyBudget!.ReadFamilyBudget();
        var result = house.Server.HandleJson("cheat", new { code = "age 1" });
        Assert.True(result.GetProperty("ok").GetBoolean(), result.ToString());
        house.Until(() => !PersonAgeCategory.IsChild(sim));
        house.Step(360);
        Assert.Equal(before + prize, house.World.FamilyBudget.ReadFamilyBudget());
        Assert.DoesNotContain("school-papers", house.Entries(sim));
    }

    private static void Classmate(SchoolHouse house)
    {
        var host = Host(house.Server);
        var state = host.Save();
        var values = state["local.generations"].NeighborhoodValues!;
        var id = $"{unchecked((uint)house.Friend.TypeRecord!.Key):x8}|";
        var entries = values["people.0"].Split('\n');
        var index = Array.FindIndex(entries, e => e.StartsWith(id, StringComparison.Ordinal));
        var row = entries[index].Split('|');
        row[3] = row[4] = "00000000";
        entries[index] = string.Join('|', row);
        values["people.0"] = string.Join('\n', entries);
        host.Restore(state);
        house.Step(16);
    }

    [Fact]
    public void TeenClassmatesAgreeToPromAndGoTogether()
    {
        using var house = new SchoolHouse();
        var teen = house.Pupil;
        var peer = house.Friend;
        Assert.DoesNotContain("teen-crush", house.Entries(peer));
        Assert.DoesNotContain("teen-invite", house.Entries(peer));
        Assert.DoesNotContain("teen-crush", house.Entries(house.Parent));
        AgeYouth(house.Server, teen, 12);
        Classmate(house);
        house.Order(peer, "teen-crush");
        house.Until(() => house.Entries(peer).Contains("teen-friends"));
        house.Until(() => teen.CurrentActionRecord?.Owner == null);
        house.World.Clock.Restore(16, 0, 0);
        Assert.Contains("school-movie", house.Entries(teen));
        house.Order(peer, "teen-invite");
        house.Until(() => teen.CurrentActionRecord?.Owner != null);
        house.Until(() => teen.CurrentActionRecord?.Owner == null);
        Assert.DoesNotContain("teen-invite", house.Entries(peer));
        var stereo = house.Buy(0xd49346ff, 23, 26);
        var turnOn = InteractionMenus.Read(house.World, teen, InteractionMenus.Target(house.World, stereo)).First(x => x.ActionText == "Turn On");
        Assert.True(house.World.EnqueueInteractionAction(teen, turnOn));
        for (var rehearsal = 0; rehearsal < 2; rehearsal++)
        {
            house.Until(() => house.Entries(stereo).Contains("prepare-duet"), 600);
            house.Order(stereo, "prepare-duet");
            house.Until(() => teen.CurrentActionRecord?.Owner != null && peer.CurrentActionRecord?.Owner != null);
            house.Until(() => teen.CurrentActionRecord?.Owner == null && peer.CurrentActionRecord?.Owner == null);
        }
        house.World.Clock.Restore(18, 30, 0);
        house.Step(16);
        Assert.Contains("Go to Prom with Leo", house.Server.HandleJson("menu", new { objectID = teen.Id }).ToString());
        house.Order(teen, "school-prom");
        house.Until(() => teen.Trip != null && peer.Trip != null);
        Assert.Equal(teen.Trip!.Due, peer.Trip!.Due);
        Assert.NotEqual(teen.Position, peer.Position);
        foreach (var passenger in new[] { teen, peer })
            Assert.Equal(12, house.World.LotRoomMaps[1].FloorGridWordOrZeroAt(passenger.Position.X >> 4, passenger.Position.Y >> 4));
        house.World.Clock.Restore(22, 0, 0);
        house.Step(16);
        Assert.Null(teen.Trip);
        Assert.Null(peer.Trip);
        var couple = new[] { teen, peer };
        foreach (var passenger in couple)
            Assert.Single(house.World.OffLotTransit.ApproachingPeople, arrival => arrival.PersonId == passenger.Id);
        var winner = Assert.Single(couple, sim => sim.PackAccessories?.GetValueOrDefault("local.generations:prom") == "gen-coronet");
        Assert.Same(couple.MinBy(sim => unchecked((uint)sim.TypeRecord!.Key)), winner);
        Assert.Single(house.World.WalkOrder, item => (uint?)item.TypeRecord?.Key == PluginWorld.PromCrown);
        house.Until(() => !house.World.OffLotTransit.HasActivePersonTransit);
        house.World.Clock.Restore(19, 0, 0);
        Assert.DoesNotContain("school-prom", house.Entries(teen));
    }

    [Fact]
    public void TeenClassmatesCannotCourtChildrenOrAdults()
    {
        using var house = new SchoolHouse();
        var peer = house.Friend;
        Classmate(house);
        Assert.Contains("teen-crush", house.Entries(peer));
        AgeYouth(house.Server, peer, 6);
        house.Select(house.Pupil);
        house.Step(16);
        Assert.DoesNotContain("teen-crush", house.Entries(peer));
        Assert.DoesNotContain("teen-invite", house.Entries(peer));
        house.Select(peer);
        Assert.DoesNotContain("teen-crush", house.Entries(house.Pupil));
        Assert.DoesNotContain("school-papers", house.Entries(peer));
        house.Select(house.Parent);
        Assert.DoesNotContain("teen-crush", house.Entries(house.Pupil));
    }

}
