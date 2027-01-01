using System.Numerics;
using SimsEngine.Simulation;
using SimsSimulation;
using Xunit;

namespace SimsEngine.Tests.E2E;

public sealed partial class GenerationsE2ETests
{
    [Fact]
    public void TeenPromFurnitureRequiresAcceptance()
    {
        using var house = new SchoolHouse();
        var sim = house.Pupil;
        AgeYouth(house.Server, sim, 12);
        AgeYouth(house.Server, house.Friend, 12);
        house.Select(sim);
        house.World.Clock.Restore(16, 0, 0);
        house.Step(16);
        var mirror = house.Buy(0xdfd8f77a, 22, 23);
        var dresser = house.Buy(0x0fd4ccef, 26, 22);
        var stereo = house.Buy(0xd49346ff, 23, 26);
        Assert.DoesNotContain("school-outfit", house.Entries(sim));
        Assert.DoesNotContain("prepare-steps", house.Entries(mirror));
        Assert.DoesNotContain("prepare-tux", house.Entries(dresser));
        house.Order(sim, "school-accept");
        Assert.DoesNotContain("school-accept", house.Entries(sim));
        Assert.Contains("school-outfit", house.Entries(sim));
        Assert.Contains("prepare-speech", house.Entries(mirror));
        Assert.Contains("prepare-check", house.Entries(mirror));
        Assert.Contains("prepare-tux", house.Entries(dresser));
        house.Select(house.Friend);
        Assert.Contains("school-accept", house.Entries(house.Friend));
        Assert.DoesNotContain("prepare-check", house.Entries(mirror));
        house.Select(sim);
        var turnOn = InteractionMenus.Read(house.World, sim, InteractionMenus.Target(house.World, stereo)).First(x => x.ActionText == "Turn On");
        Assert.True(house.World.EnqueueInteractionAction(sim, turnOn));
        house.Until(() => house.Entries(stereo).Contains("prepare-dance"), 600);
        house.Order(mirror, "prepare-steps");
        house.Until(() => house.Animations.Contains("c2o-dance-inplace-twiststop"), 800);
        house.Until(() => house.Entries(mirror).Contains("prepare-check"), 200);
        house.Order(mirror, "prepare-check");
        house.Until(() => house.Animations.Contains("c2o-mirror-admire-self-approve"), 800);
        house.Until(() => house.Entries(dresser).Contains("prepare-tux"), 200);
        house.Order(dresser, "prepare-tux");
        house.Until(() => sim.PresentationCharacter != null, 800);
        house.World.Clock.Restore(20, 0, 0);
        house.Step(16);
        Assert.DoesNotContain("prepare-steps", house.Entries(mirror));
        Assert.DoesNotContain("prepare-dance", house.Entries(stereo));
    }

    [Fact]
    public void SchoolPromVisitCanResumeAndGoHomeBeforeTheCrowning()
    {
        using var house = new SchoolHouse();
        var home = house.World;
        var server = house.Server;
        var key = house.Pupil.TypeRecord!.Key;
        void CheckBooth(int since, bool atProm = true)
        {
            var audio = server.AllEvents.Skip(since).Concat(server.DrainEvents())
                .Where(e => e.TryGetProperty("type", out var type) && type.GetString() == "audio").ToArray();
            var music = audio.Where(e => e.GetProperty("command").GetString() == "play" &&
                e.GetProperty("group").GetString() == "MUSIC").Select(e => e.GetProperty("file").GetString()).ToArray();
            if (atProm) Assert.Contains("disco", Assert.Single(music), StringComparison.OrdinalIgnoreCase);
            else
            {
                Assert.Contains(audio, e => e.GetProperty("command").GetString() == "reset");
                Assert.DoesNotContain(music, track => track?.Contains("disco", StringComparison.OrdinalIgnoreCase) == true);
            }
        }
        AgeYouth(server, house.Pupil, 12);
        home.Clock.Restore(19, 0, 0);
        house.Step(16);
        var beforeProm = server.AllEvents.Count;
        house.Order(house.Pupil, "school-accept");
        house.Order(house.Pupil, "school-prom-play");
        house.Until(() => home != server.World);
        var gym = server.World!;
        var teen = gym.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == key);
        Assert.DoesNotContain(gym.WalkOrder, p => p.TypeRecord?.Key == house.Friend.TypeRecord!.Key);
        Assert.False(server.HandleJson("buyObject", new { guid = 0x99e0a9b1, x = 168, y = 168, level = 1, direction = 1 })
            .GetProperty("ok").GetBoolean());
        house.Step(30);
        Assert.Single(gym.WalkOrder, item => (uint?)item.TypeRecord?.Key == SimulationServer.PromMirror);
        var console = Assert.Single(gym.WalkOrder, item => (uint?)item.TypeRecord?.Key == 0x8bb4d5bb);
        Assert.True(console.Attributes[0] == 1, $"{console.Position} {string.Join(',', console.Attributes)}");
        CheckBooth(beforeProm);
        var saved = server.HandleJson("save", new { slot = "prom", lot = true });
        Assert.True(saved.GetProperty("ok").GetBoolean(), saved.ToString());
        Assert.False(File.Exists(Path.Combine(house.Profile.UserData, "Houses", $"House{SimulationServer.PromHouse}.iff")));
        var beforeLeaving = server.AllEvents.Count;
        house.Order(teen, "prom-home");
        house.Until(() => server.World != gym, 60);
        Assert.False(server.World!.Clock.NightLighting);
        CheckBooth(beforeLeaving, atProm: false);
        var beforeReload = server.AllEvents.Count;
        var load = server.HandleJson("load", new { slot = "prom" });
        Assert.True(load.GetProperty("ok").GetBoolean(), load.ToString());
        var resumed = server.World!;
        Assert.Equal(SimulationServer.PromHouse, resumed[SimulationGlobal.CurrentHouse]);
        NightclubE2ETests.CheckNight(resumed);
        var attendee = resumed.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == key);
        Assert.Equal(YouthStage.Teen, attendee.Youth);
        Assert.Contains("prom-home", house.Entries(attendee));
        Assert.Equal(0, resumed.WalkOrder.Single(o => (uint?)o.TypeRecord?.Key == 0xec5a500c)[ObjectData.Graphic]);
        house.Step(30);
        CheckBooth(beforeReload);
        CheckStageLight(server);
        var ball = resumed.WalkOrder.Single(o => (uint?)o.TypeRecord?.Key == SimulationServer.PromMirror);
        Assert.Equal(1, ball.Attributes[0]);
        Assert.NotEmpty(SimulationServer.FloorReflections(resumed)!);
        Assert.Contains(resumed.WalkOrder, item => (uint?)item.TypeRecord?.Key is >= 0xec5a5120 and <= 0xec5a5137 && SceneLighting.IsLightSource(item));
        foreach (var name in new[] { "prom-maple.flr", "prom-tread.flr", "prom-panel.wll", "prom-skirt.wll" })
            Assert.NotNull(resumed.ObjectRegistry!.PackMaterial(name)?.Invoke());
        var microphone = Assert.Single(resumed.WalkOrder, item => item.TypeRecord?.Key == unchecked((int)SimulationServer.PromMicrophone));
        Assert.Equal(8, resumed.WalkOrder.Count(item => (uint?)item.TypeRecord?.Key is >= 0xec5a5120 and <= 0xec5a5127));
        var lamps = resumed.WalkOrder.Where(item => (uint?)item.TypeRecord?.Key == 0xec5a500b).ToArray();
        Assert.Equal(16, lamps.Length);
        Assert.All(lamps, lamp => Assert.Equal(1, lamp[ObjectData.Graphic]));
        Assert.Equal(18, resumed.WalkOrder.Count(item => item.ProductArt == 0xec5a5009));
        Assert.Equal(18, resumed.WalkOrder.Count(item => item.ProductArt == 0xec5a500a));
        Assert.Equal(4, resumed.WalkOrder.Count(item => (uint?)item.TypeRecord?.Key is >= 0xec5a5180 and <= 0xec5a5183));
        Assert.Equal(2, resumed.WalkOrder.Count(item => (uint?)item.TypeRecord?.Key == 0xec5a5005));
        for (var x = 18; x <= 21; x++)
            Assert.Equal(x is 19 or 20, resumed.CanPlaceObject(attendee, new(x * 16 + 8, 26 * 16 + 8, 1)));
        void Speak(bool amplified, bool fromMenu = false)
        {
            resumed.StopOwnerSounds!(attendee.Id);
            server.DrainEvents();
            if (fromMenu)
            {
                house.Order(microphone, "prom-mic");
                Assert.DoesNotContain(house.Entries(microphone), entry => entry is "prom-mic" or "prom-stage");
                CheckVoice("vox_heysh", 24, amplified);
                CheckVoice("vox_greet_shaker", 48, amplified);
            }
            else
            {
                Assert.True(resumed.PlaySoundEvent!("vox_celebrate_short", attendee.Id, true, true));
                CheckVoice("vox_celebrate_short", 2, amplified);
            }
        }
        void CheckVoice(string line, int ticks, bool amplified)
        {
            server.HandleJson("step", new { count = ticks });
            var voice = Assert.Single(server.LastEvents, e => e.TryGetProperty("cue", out var cue) &&
                cue.GetString() == line && e.GetProperty("command").GetString() == "play");
            Assert.Equal(attendee.Id, voice.GetProperty("ownerID").GetInt16());
            Assert.Equal("VOX", voice.GetProperty("group").GetString());
            if (amplified)
            {
                var cabinets = resumed.WalkOrder.Where(o => (uint?)o.TypeRecord?.Key == SimulationServer.PromSpeaker)
                    .OrderBy(o => o.Position.X).Select(o => o.Id).ToArray();
                Assert.Equal(2, cabinets.Length);
                Assert.Equal(cabinets, voice.GetProperty("speakers").EnumerateArray().Select(e => e.GetInt16()));
            }
            else Assert.False(voice.TryGetProperty("speakers", out var ids) && ids.ValueKind == System.Text.Json.JsonValueKind.Array);
            server.HandleJson("audioEnded", new { voice = voice.GetProperty("voice").GetInt64() });
        }
        Assert.DoesNotContain("prom-mic", house.Entries(microphone));
        Speak(false);
        house.Order(microphone, "prom-stage");
        var geometry = AvatarSceneGeometry.For(house.Profile.GameDir, resumed.ObjectRegistry!);
        var camera = new LotCamera(0, 128, 128);
        var heights = new List<float>();
        (Vector3 Left, Vector3 Right)? finalStep = null;
        var plantedTurn = false;
        geometry.Posed = (person, _, pose, root) =>
        {
            heights.Add(root.M42);
            if (root.M41 > 14 || plantedTurn) return;
            Vector3 Toe(string name) => Vector3.Transform(pose.First(b => b.Name == name).WorldTranslation, root);
            var left = Toe("L_TOE02");
            var right = Toe("R_TOE02");
            if (person.AnimatorControlState is 9 or 10)
                finalStep = (left, right);
            else if (finalStep is { } stop && person.AnimatorControlState == 3)
            {
                var skid = Math.Max(Vector3.Distance(stop.Left, left), Vector3.Distance(stop.Right, right));
                Assert.True(skid < .034f, $"Shoes shifted {skid:F3} tiles at the microphone");
                plantedTurn = true;
            }
        };
        var crossedSteps = false;
        int tick = 0;
        house.Until(() =>
        {
            var x = attendee.Position.X >> 4;
            var y = attendee.Position.Y >> 4;
            if (resumed.LotFoundation!.IsSteps(x, y)) crossedSteps = true;
            if (y is >= 13 and <= 16)
                for (int i = 0; i < 2; i++)
                    geometry.Build(attendee, 1, 0, resumed.LotFoundation.PointLift, camera,
                        subTickAlpha: i * .5f, updates: tick, worldSpace: true, promStage: true);
            tick++;
            return resumed.LotFoundation.IsWholeFoundation(x, y) && y == 13 && attendee.CurrentActionRecord?.Owner == null;
        }, 1200);
        geometry.Posed = null;
        Assert.True(plantedTurn);
        Assert.True(crossedSteps);
        Assert.True(heights.Count > 10);
        Assert.InRange(heights.Max() - heights.Min(), .37f, .38f);
        var rise = heights.Zip(heights.Skip(1), (a, b) => MathF.Abs(b-a)).Max();
        Assert.True(rise < .06f, $"Stage approach jumped {rise:F3} tiles in half a tick");
        Assert.Equal(4, attendee[ObjectData.Direction]);
        Speak(true);
        house.Until(() => house.Entries(microphone).Contains("prom-mic"), 120);
        attendee[ObjectData.Direction] = 2;
        Assert.DoesNotContain("prom-mic", house.Entries(microphone));
        Speak(false);
        attendee[ObjectData.Direction] = 4;
        Speak(true, fromMenu: true);
        house.Until(() => house.Entries(microphone).Contains("prom-mic"), 180);
        Speak(true, fromMenu: true);
        attendee[Motive.Bladder] = -70;
        var stall = resumed.WalkOrder.First(o => o.TypeRecord?.Key == 0x2d79c167);
        var use = InteractionMenus.Read(resumed, attendee, InteractionMenus.Target(resumed, stall)).First(a => a.ActionText == "Use");
        Assert.True(resumed.EnqueueInteractionAction(attendee, use));
        house.Until(() => attendee[Motive.Bladder] > 50 && attendee.CurrentActionRecord?.Owner == null, 1500);
        Assert.DoesNotContain("prom-mic", house.Entries(microphone));
        Assert.Empty(resumed.ThreadErrors);
        house.Order(attendee, "prom-home");
        house.Until(() => server.World != resumed, 60);
        house.Step(45);
        var back = server.World!;
        Assert.Equal(9, back[SimulationGlobal.CurrentHouse]);
        Assert.Equal(resumed.Clock.Hour, back.Clock.Hour);
        var returned = back.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == key);
        Assert.Equal(YouthStage.Teen, returned.Youth);
        Assert.Null(returned.Trip);
        Assert.True(returned[Motive.Bladder] > 45);
        Assert.DoesNotContain(back.WalkOrder, item => (uint?)item.TypeRecord?.Key == PluginWorld.PromCrown);
        Assert.DoesNotContain("prom-home", house.Entries(returned));
        Assert.DoesNotContain("school-prom-play", house.Entries(returned));
    }

    [Fact]
    public void SchoolPromVisitServesSupperAtTheDecoratedTables()
    {
        using var house = new SchoolHouse();
        var key = house.Pupil.TypeRecord!.Key;
        AgeYouth(house.Server, house.Pupil, 12);
        house.World.Clock.Restore(19, 0, 0);
        house.Step(16);
        house.Order(house.Pupil, "school-accept");
        house.Order(house.Pupil, "school-prom-play");
        house.Until(() => house.World != house.Server.World);
        var gym = house.Server.World!;
        var teen = gym.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == key);
        house.Step(30);
        var punch = gym.WalkOrder.Single(o => o.TypeRecord?.Key == 0x068ead71);
        Assert.Equal(0xec5a5007, (uint?)gym.ObjectById(punch[ObjectData.ContainerId])?.TypeRecord?.Key);
        teen[Motive.Hunger] = -55;
        var food = gym.WalkOrder.Single(o => (uint?)o.TypeRecord?.Key == 0x8e930d83);
        var meal = InteractionMenus.Read(gym, teen, InteractionMenus.Target(gym, food)).First(a => a.ActionText == "Grab a Plate");
        Assert.True(gym.EnqueueInteractionAction(teen, meal));
        bool seated = false;
        for (var i = 0; i < 2500 && !(seated && teen[Motive.Hunger] > 0); i++)
        {
            house.Step();
            if (teen[PersonData.Sitting] != 0 && gym.WalkOrder.Any(o => (uint?)o.TypeRecord?.Key == 0xec5a5008 &&
                Math.Abs(teen.Position.X - o.Position.X) < 10 && Math.Abs(teen.Position.Y - o.Position.Y) < 10)) seated = true;
        }
        Assert.True(seated, $"{teen.Position} {teen.AnimationPlayback?.Clip.Name} {teen[Motive.Hunger]}");
        Assert.True(teen[Motive.Hunger] > 0);
        Assert.Empty(gym.ThreadErrors);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void SchoolPromVisitLastsUntilClosingWithTheClass(bool liked)
    {
        using var house = new SchoolHouse(populate: true);
        var server = house.Server;
        var sim = house.Pupil;
        var dresser = house.Buy(0x0fd4ccef, 26, 22);
        AgeYouth(server, sim, 12);
        house.World.Clock.Restore(17, 0, 0);
        house.Step(16);
        house.Order(sim, "school-accept");
        house.Order(dresser, "prepare-tux");
        house.Until(() => sim.PresentationCharacter != null && !sim.NativeOutfitTransitionActive);
        house.World.Clock.Restore(18, 30, 0);
        house.Step(16);
        house.Order(sim, "school-prom-play");
        house.Until(() => server.World != house.World);
        var gym = server.World!;
        var teen = gym.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == sim.TypeRecord!.Key);
        var peers = gym.WalkOrder.OfType<XPerson>().Where(p => p.Id != teen.Id).ToArray();
        Assert.True(peers.Length >= 4);
        house.Step(30);
        var tux = File.ReadAllBytes(house.Pack.ResourcePaths.Single(x =>
            x.Key.EndsWith("/gen-tux-lgt.bmp", StringComparison.OrdinalIgnoreCase)).Value);
        var geometry = AvatarSceneGeometry.For(gym.ObjectRegistry!.GameRoot!, gym.ObjectRegistry!);
        Assert.Contains(geometry.Build(teen, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true),
            part => part.Texture.SequenceEqual(tux));
        bool Joining(XPerson p) => p.CurrentActionRecord?.Owner?.TypeRecord?.Key == 0x0420ecb1 &&
            p.AnimationPlayback?.Clip.Name.Contains("walking", StringComparison.OrdinalIgnoreCase) == true;
        for (int i = 0; i < 420 && !peers.Any(Joining); i++) house.Step();
        Assert.True(peers.Any(Joining), string.Join(", ", peers.Select(p =>
            $"{p.Id} {p.CurrentActionRecord?.Owner?.TypeRecord?.Key:x8} {p.AnimationPlayback?.Clip.Name}")));
        var dancer = peers.First(Joining);
        var relationships = gym.Neighbors[dancer[PersonData.NeighborId]].Relationships;
        var target = teen[PersonData.NeighborId];
        if (relationships.Count(target) == 0) relationships.Resize(target, 4);
        relationships.Set(target, 0, liked ? 25 : 0);
        house.Order(dancer, "prom-vote");
        var box = gym.WalkOrder.Single(o => (uint?)o.TypeRecord?.Key == 0xec5a500c);
        Assert.DoesNotContain(house.Entries(box), e => e.StartsWith("prom-vote-"));
        house.Order(dancer, "prom-dance");
        var shared = false;
        for (int frame = 0; frame < 900 && !shared; frame++)
        {
            house.Step();
            shared = teen.RuntimeSlots[0].ReadWord(0x14) == 615 && dancer.RuntimeSlots[0].ReadWord(0x14) == 615;
        }
        Assert.True(shared, $"{teen.Position} and {dancer.Position}, {teen.AnimationPlayback?.Clip.Name}, {dancer.AnimationPlayback?.Clip.Name}");
        var expected = liked ? teen : dancer;
        var onStage = false;
        var cheers = 0;
        var lastLaugh = -300;
        server.DrainEvents();
        gym.AnimationSound += (id, cue) =>
        {
            if (expected.Id == id && cue.Cue == "vox_celebrate_short" && expected.AnimationPlayback?.Clip.Name == "c2o-celebrate-short")
            {
                Assert.True(onStage);
                cheers++;
            }
        };
        house.Until(() =>
        {
            foreach (var e in server.DrainEvents())
            {
                if (!e.TryGetProperty("cue", out var cue) || cue.GetString() != "dance_alone_vox" ||
                    e.GetProperty("command").GetString() != "play") continue;
                Assert.True(gym.Clock.Ticks - lastLaugh >= 300, $"Dance laughter repeated at ticks {lastLaugh} and {gym.Clock.Ticks}");
                lastLaugh = gym.Clock.Ticks;
            }
            if (expected.PackAccessories?.GetValueOrDefault("local.generations:prom") == "gen-coronet" &&
                expected.Position.Y >> 4 == 13 && expected.Position.X >> 4 is >= 18 and <= 20 &&
                expected.NativeRoute == null && expected[ObjectData.Direction] == 4) onStage = true;
            return server.World != gym;
        }, 5800);
        Assert.True(onStage, $"{expected.Position} {expected.CurrentActionRecord?.Owner?.TypeRecord?.Name} {expected.AnimationPlayback?.Clip.Name}");
        Assert.Equal(1, cheers);
        Assert.Equal(1, box[ObjectData.Graphic]);
        Assert.All(peers, p => Assert.Contains(p, gym.WalkOrder));
        Assert.Equal(22, server.World!.Clock.Hour);
        Assert.Equal(9, server.World[SimulationGlobal.CurrentHouse]);
        Assert.Empty(gym.ThreadErrors);
        Assert.Single(gym.WalkOrder.OfType<XPerson>(), p =>
            p.PackAccessories?.GetValueOrDefault("local.generations:prom") == "gen-coronet");
        Assert.DoesNotContain(server.World.WalkOrder, s => peers.Any(p => p.TypeRecord?.Key == s.TypeRecord?.Key));
    }

    [Fact]
    public void SchoolPromVisitOpensOnlyForTheDanceAndReturnsBothTeens()
    {
        using var house = new SchoolHouse(populate: true);
        var home = house.World;
        var server = house.Server;
        var pupil = house.Pupil;
        var peer = house.Friend;
        var key = pupil.TypeRecord!.Key;
        var direct = server.HandleJson("openLot", new { house = SimulationServer.PromHouse });
        Assert.False(direct.GetProperty("ok").GetBoolean());
        Assert.Same(home, server.World);
        Assert.False(server.Server.TryApplyPendingLotSwitch(home, new(SimulationServer.PromHouse, key, 0)));
        Assert.DoesNotContain("school-prom-play", house.Entries(pupil));
        AgeYouth(server, pupil, 12);
        Classmate(house);
        house.Order(peer, "teen-invite");
        house.Until(() => pupil.CurrentActionRecord?.Owner != null);
        house.Until(() => pupil.CurrentActionRecord?.Owner == null);
        home.Clock.Restore(18, 30, 0);
        house.Step(16);
        house.Order(pupil, "school-prom-play");
        house.Until(() => home != server.World);
        var gym = server.World!;
        Assert.Equal(SimulationServer.PromHouse, gym[SimulationGlobal.CurrentHouse]);
        Assert.Equal(19, gym.Clock.Hour);
        NightclubE2ETests.CheckNight(gym);
        Assert.False(server.Server.TryApplyPendingLotSwitch(gym, new(9, key, 0)));
        var students = gym.WalkOrder.OfType<XPerson>().ToArray();
        var teen = students.Single(p => p.TypeRecord?.Key == key);
        var date = students.Single(p => p.TypeRecord?.Key == peer.TypeRecord!.Key);
        Assert.DoesNotContain(students, p => p.TypeRecord?.Key == house.Parent.TypeRecord!.Key);
        Assert.Equal(YouthStage.Teen, teen.Youth);
        Assert.Equal(YouthStage.Teen, date.Youth);
        Assert.NotEqual(teen.Position, date.Position);
        Assert.Contains("prom-home", house.Entries(teen));
        Assert.Equal(9, gym.WalkOrder.Count(o => o.TypeRecord?.Key == 0x0420ecb1));
        Assert.Equal(3, gym.WalkOrder.Count(o => (uint?)o.TypeRecord?.Key == 0xec5a5006));
        Assert.Equal(6, gym.WalkOrder.Count(o => (uint?)o.TypeRecord?.Key == 0xec5a5008));
        Assert.Single(gym.WalkOrder, o => (uint?)o.TypeRecord?.Key == 0xec5a5007);
        var start = teen.Position;
        house.Step(30);
        Assert.Equal(start, teen.Position);
        Assert.NotNull(teen.PresentationCharacter);
        bool Offers(uint guid, string action) => gym.WalkOrder.Where(o => o.TypeRecord?.Key == unchecked((int)guid))
            .Any(o => InteractionMenus.Read(gym, teen, InteractionMenus.Target(gym, o)).Any(c => c.ActionText == action));
        Assert.True(Offers(0xec5a5008, "Sit"));
        Assert.True(Offers(0x068ead71, "Drink Punch"));
        Assert.True(Offers(0x8e930d83, "Grab a Plate"));
        Assert.True(Offers(0xf444866c, "Play"));
        Assert.True(Offers(0x34fe4e17, "Wash Hands"));
        Assert.Empty(gym.ThreadErrors);
        Assert.InRange(students.Length, 12, 20);
        Assert.Equal(students.Length, students.Select(s => s.TypeRecord!.Key).Distinct().Count());
        Assert.All(students, p => Assert.Equal(YouthStage.Teen, p.Youth));
        var box = Assert.Single(gym.WalkOrder, o => (uint?)o.TypeRecord?.Key == 0xec5a500c);
        Assert.Equal(0, box[ObjectData.Graphic]);
        var choices = house.Entries(box);
        Assert.Equal(students.Length - 1, choices.Count(e => e.StartsWith("prom-vote-")));
        Assert.DoesNotContain($"prom-vote-{key:x8}", choices);
        house.Order(box, $"prom-vote-{date.TypeRecord!.Key:x8}");
        Assert.DoesNotContain(house.Entries(box), e => e.StartsWith("prom-vote-"));
        Assert.DoesNotContain("prom-vote", house.Entries(date));
        house.Order(date, "prom-dance");
        Assert.Equal(418, teen.RuntimeSlots[0].ReadWord(0x14));
        bool IsDancing(XPerson sim) => sim.AnimationPlayback?.Clip.Name is { } clip &&
            (clip.Contains("-df-", StringComparison.OrdinalIgnoreCase) || clip.Contains("dance", StringComparison.OrdinalIgnoreCase));
        var moving = 0;
        var shared = false;
        var friendship = false;
        for (int i = 0; i < 1000 && (!shared || !friendship || moving < 6); i++)
        {
            house.Step();
            moving = Math.Max(moving, students.Count(IsDancing));
            if (IsDancing(teen) && IsDancing(date)) shared = true;
            if (teen.RuntimeSlots[0].ReadWord(0x14) == 615 && date.RuntimeSlots[0].ReadWord(0x14) == 615)
            {
                Assert.True(shared);
                friendship = true;
            }
        }
        Assert.Empty(gym.ThreadErrors);
        Assert.True(shared);
        Assert.True(friendship);
        var dj = Assert.Single(gym.WalkOrder.OfType<XPerson>(), p => p.TypeRecord?.Key == SimulationServer.PromDj);
        Assert.Equal("DJ Detention", gym.SimDisplayName(dj));
        Assert.Equal(YouthStage.Teen, dj.Youth);
        var clips = new HashSet<string>();
        for (var tick = 0; tick < 800 && (clips.Count < 2 || moving < 6); tick++)
        {
            moving = Math.Max(moving, students.Count(IsDancing));
            if (dj.AnimationPlayback?.Clip.Name is { } clip && clip.Contains("-dj-", StringComparison.OrdinalIgnoreCase))
                clips.Add(clip);
            house.Step();
        }
        Assert.True(clips.Count >= 2, $"{dj.Position} {dj.AnimationPlayback?.Clip.Name} {string.Join(',', clips)}");
        var jacket = File.ReadAllBytes(house.Pack.ResourcePaths.Single(x =>
            x.Key.EndsWith("/gen-tux-claret-lgt.bmp", StringComparison.OrdinalIgnoreCase)).Value);
        Assert.Contains(AvatarSceneGeometry.For(house.Profile.GameDir, gym.ObjectRegistry!).Build(dj, 1, 0,
            (_, _) => 0, new(0, 128, 128), worldSpace: true), part => part.Texture.SequenceEqual(jacket));
        Assert.True(moving >= 6, $"Only {moving} students danced together");
        house.Step(16);
        gym.Clock.Restore(21, 30, 0);
        house.Step(16);
        Assert.Equal(1, box[ObjectData.Graphic]);
        Assert.Equal("gen-coronet", date.PackAccessories?.GetValueOrDefault("local.generations:prom"));
        Assert.Single(students, x => x.PackAccessories?.ContainsKey("local.generations:prom") == true);
        var saved = server.HandleJson("save", new { slot = "crowning", lot = true });
        Assert.True(saved.GetProperty("ok").GetBoolean(), saved.ToString());
        var loaded = server.HandleJson("load", new { slot = "crowning" });
        Assert.True(loaded.GetProperty("ok").GetBoolean(), loaded.ToString());
        var resumed = server.World!;
        house.Step(30);
        Assert.Empty(resumed.ThreadErrors);
        var winner = Assert.Single(resumed.WalkOrder.OfType<XPerson>(),
            x => x.PackAccessories?.ContainsKey("local.generations:prom") == true);
        Assert.Equal(peer.TypeRecord!.Key, winner.TypeRecord!.Key);
        var closedBox = resumed.WalkOrder.Single(o => (uint?)o.TypeRecord?.Key == 0xec5a500c);
        Assert.Equal(1, closedBox[ObjectData.Graphic]);
        Assert.DoesNotContain("prom-vote", house.Entries(winner));
        Assert.DoesNotContain(house.Entries(closedBox), e => e.StartsWith("prom-vote-"));
        house.Until(() => resumed.LotFoundation!.IsWholeFoundation(winner.Position.X >> 4, winner.Position.Y >> 4) &&
            winner.Position.Y >> 4 == 13 && winner.NativeRoute == null, 800);
        Assert.Equal(4, winner[ObjectData.Direction]);
        resumed.Clock.Restore(22, 0, 0);
        house.Until(() => server.World != resumed, 60);
        var back = server.World!;
        Assert.Equal(9, back[SimulationGlobal.CurrentHouse]);
        Assert.Equal(22, back.Clock.Hour);
        house.Step(20);
        var returned = back.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == key);
        Assert.Equal(YouthStage.Teen, returned.Youth);
        Assert.Null(returned.Trip);
        var royal = back.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == peer.TypeRecord!.Key);
        Assert.Equal("gen-coronet", royal.PackAccessories?.GetValueOrDefault("local.generations:prom"));
        Assert.DoesNotContain("prom-home", house.Entries(returned));
        CheckPromCrown(house, royal);
        Assert.True(server.HandleJson("save", new { slot = "prom-crown", lot = true }).GetProperty("ok").GetBoolean());
        Assert.True(server.HandleJson("load", new { slot = "prom-crown" }).GetProperty("ok").GetBoolean());
        house.Step(20);
        Assert.Single(server.World!.WalkOrder, item => (uint?)item.TypeRecord?.Key == PluginWorld.PromCrown);
        back = server.World!;
        returned = back.WalkOrder.OfType<XPerson>().Single(p => p.TypeRecord?.Key == key);
        back.Clock.Restore(19, 30, 0);
        Assert.DoesNotContain("school-prom-play", house.Entries(returned));
    }

    private static void CheckPromCrown(SchoolHouse house, XPerson winner)
    {
        var lot = house.Server.World!;
        bool IsCrown(XObject item) => (uint?)item.TypeRecord?.Key == PluginWorld.PromCrown;
        bool carried = false;
        for (var i = 0; i < 800; i++)
        {
            if (lot.WalkOrder.FirstOrDefault(IsCrown) is { } item)
            {
                carried |= item[ObjectData.ContainerId] == winner.ClockManagerIndex;
                if (item[ObjectData.UseCount] == 0 && item[ObjectData.ContainerId] != winner.ClockManagerIndex && item.Position.X > 0 && lot.CanPickUpObject(item)) break;
            }
            house.Step();
        }
        Assert.Empty(lot.ThreadErrors);
        var crown = Assert.Single(lot.WalkOrder, IsCrown);
        Assert.True(carried, $"Crown at {crown.Position}, winner at {winner.Position}, actions {string.Join(',', lot.EffectiveInteractions(crown)?.Interactions.Select(e => e.ActionTree) ?? [])}");
        Assert.NotEqual(winner.ClockManagerIndex, crown[ObjectData.ContainerId]);
        Assert.True(house.Server.State().GetProperty("objects").EnumerateArray()
            .Single(o => o.GetProperty("id").GetInt32() == crown.Id).GetProperty("movable").GetBoolean(),
            $"Crown at {crown.Position}, winner at {winner.Position}, movable {lot.CanPickUpObject(crown)}, reason {lot.LastPlacementFailureCode}, flags {crown[ObjectData.MovementFlags]}, use {crown[ObjectData.UseCount]}");
    }

    private static void CheckStageLight(ServerSession server)
    {
        var (scene, _) = SimsSDL.Core.LotScene.Load(server.LatestScenePath());
        var (columns, rows, mask) = SimsSDL.LotRenderer.BuildIndoorMaskBytes(scene, 0, out var floor)!.Value;
        Assert.True(mask.Length >= columns * rows);
        for (int y = 12; y <= 15; y++)
        for (int x = 16; x < 24; x++)
            Assert.True(mask[y * columns + x] >= 2, $"Tile {x},{y} is lit as open ground");
        var frame = SimsSDL.LotRenderer.LotFrame(scene)!.Value;
        var tall = scene.Sprites.Where(sprite => SimsSDL.LotRenderer.TallIndoorTint(sprite, scene.Lighting, frame, floor) is not null).ToArray();
        Assert.NotEmpty(tall);
        Assert.True(tall.Length < scene.Sprites.Count / 2, $"{tall.Length} of {scene.Sprites.Count} sprites count as taller than their room");
        Assert.All(tall, sprite => Assert.False(scene.Lighting!.Rooms[sprite.Room!.Value].Outside));
    }
}
