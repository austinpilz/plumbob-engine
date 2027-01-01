using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSimulation;
using Xunit;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class NightclubE2ETests
{
    internal static JsonElement Run(ServerSession game, string command, object? args = null)
    {
        var response = game.HandleJson(command, args);
        Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        return response.GetProperty("result");
    }

    private static void CheckStation(ServerSession game, string folder)
    {
        var tracks = game.AllEvents.Concat(game.DrainEvents())
            .Where(e => e.TryGetProperty("type", out var type) && type.GetString() == "audio" &&
                e.TryGetProperty("command", out var command) && command.GetString() == "play" &&
                e.TryGetProperty("group", out var group) && group.GetString() == "MUSIC")
            .Select(e => e.GetProperty("file").GetString() ?? "").ToArray();
        Assert.True(tracks.Any(f => f.Contains(folder, StringComparison.OrdinalIgnoreCase)), string.Join(", ", tracks));
    }

    private static void Reject(ServerSession game, string command, object args)
    {
        var response = game.HandleJson(command, args);
        Assert.False(response.GetProperty("ok").GetBoolean(), response.ToString());
    }

    private static JsonElement BuildClub(ServerSession game, int house = 23, bool build = true, string program = "rotate") =>
        Run(game, "setLotType", new { house, kind = "nightclub", name = build ? "The Velvet Palm" : "Club Lúa", program, build })
            .GetProperty("lotType");

    private static void Open(ServerSession game, int house, bool save = true)
    {
        Run(game, "closeLot", new { save });
        Run(game, "openLot", new { house });
    }

    private static short SelectMortimer(ServerSession game)
    {
        var actor = game.World!.WalkOrder.OfType<XPerson>().Single(p => p[PersonData.NeighborId] == 34);
        Run(game, "selectSim", new { objectID = actor.Id });
        return actor.Id;
    }

    private static short Selected(ServerSession game) => game.State().GetProperty("selectedSim").GetInt16();

    internal static void CheckNight(SimulationWorld club)
    {
        var scene = SceneLighting.Build(club, null, checked((short)club.ActiveLotNumber))!;
        Assert.Equal(2, scene.Phase);
        Assert.Equal(2, club[SimulationGlobal.TimeOfDay]);
        Assert.Equal(0, club.RoomDaylightAtCurrentClockPhase);
        Assert.Equal(0, scene.Minutes);
        Assert.Equal(new SceneLighting.RGB(26, 26, 26), scene.Backdrop);
    }

    private static void CheckSunkenFloor(SimulationWorld club)
    {
        var slab = club.LotFoundation!;
        for (int x = 22; x <= 27; x++)
        for (int y = 20; y <= 25; y++) Assert.False(slab.Occupies(x, y));
        Assert.True(slab.IsFoundation(26, 15));
        Assert.True(slab.IsFoundation(33, 22));
        Assert.True(slab.EdgeBlocked(21, 20, 20, 20));
        void Stair(int x, int y, int dx, int dy)
        {
            Assert.True(slab.IsSteps(x, y));
            Assert.Equal(4, slab.StepRiseUnits(x, y));
            Assert.NotEqual(0, slab.TreadFloor(x, y));
            Assert.False(slab.EdgeBlocked(x, y, x + dx, y + dy));
            Assert.False(slab.EdgeBlocked(x, y, x - dx, y - dy));
        }
        for (int i = 0; i < 4; i++)
        {
            Stair(21, 21 + i, -1, 0);
            Stair(28, 21 + i, 1, 0);
            Stair(23 + i, 19, 0, -1);
            Stair(23 + i, 26, 0, 1);
            Stair(10, 21 + i, 1, 0);
            Stair(36, 21 + i, -1, 0);
        }
        foreach (int x in new[] { 22, 27 }) Stair(x, 7, 0, 1);
    }

    private static JsonElement HeadOut(ServerSession game, int destination, params int[] guests) =>
        Run(game, "nightOut", new { house = 5, actor = Selected(game), destination, guests, action = "go" });

    [Fact]
    public void TheVelvetPalmCanBeUndoneEditedAndDeclinedWithoutChangingTheTemplate()
    {
        var root = E2EHarness.RequireGameDir(23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 23);
        var path = Path.Combine(profile.UserData, "Houses", "House23.iff");
        var template = File.ReadAllBytes(path);
        using var game = E2EHarness.StartServer(profile, house: 23);
        var original = game.World;
        Assert.True(game.State().GetProperty("lotType").GetProperty("vacant").GetBoolean());
        var details = BuildClub(game);
        Assert.True(details.GetProperty("music").GetBoolean());
        Assert.True(details.GetProperty("floor").GetBoolean());
        Assert.False(details.GetProperty("vacant").GetBoolean());
        var built = game.World!;
        Assert.True(built.Objects.Count > original!.Objects.Count + 300);
        CheckSunkenFloor(built);
        CheckNight(built);
        Assert.Equal(new[] { 1, 1, 1, 1, 1, 1, 3, 3 }, built.WalkOrder
            .Where(o => (uint?)o.TypeRecord?.Key == VelvetPalm.LastResort).Select(o => o.Position.Height).Order().ToArray());
        foreach (var (guid, price, name) in new[] { (VelvetPalm.LastResort, 235, "Last Resort"),
            (VelvetPalm.LookingGlass, 825, "Looking Glass"), (VelvetPalm.GildedCage, 1950, "Gilded Cage"),
            (VelvetPalm.BigFlash, 695, "Big Flash"), (VelvetPalm.SunsetStrip, 485, "Sunset Strip"),
            (VelvetPalm.SoundBarrier, 595, "Sound Barrier"), (VelvetPalm.TopShelf, 475, "Top Shelf"),
            (VelvetPalm.ExtraDry, 395, "Extra Dry"), (VelvetPalm.LiveWire, 365, "Live Wire"),
            (VelvetPalm.Nightcap, 525, "Nightcap"), (VelvetPalm.BottomsUp, 425, "Bottoms Up"), (VelvetPalm.DoubleShift, 495, "Double Shift"),
            (VelvetPalm.HighSociety, 975, "High Society") })
        {
            var fixture = built.ObjectRegistry!.Find(guid);
            Assert.NotNull(fixture);
            foreach (var category in new[] { CatalogLotType.Downtown, CatalogLotType.Community, CatalogLotType.Residential })
            {
                Assert.True(ObjectCatalog.TryGetEntry(fixture, 1, category, out var item), $"{name}, {category}");
                Assert.Equal(price, item!.Price);
                Assert.Contains(name, item.Name);
            }
        }
        Assert.True(Run(game, "undo").GetProperty("applied").GetBoolean());
        Assert.Same(original, game.World);
        Assert.NotEqual(2, game.World!.Clock.TimeOfDay);
        Assert.True(game.State().GetProperty("lotType").GetProperty("vacant").GetBoolean());
        Assert.True(Run(game, "redo").GetProperty("applied").GetBoolean());
        Assert.Same(built, game.World);
        CheckNight(built);
        Assert.Equal("The Velvet Palm", game.State().GetProperty("lotType").GetProperty("name").GetString());
        Open(game, 23, save: false);
        Assert.Equal(template, File.ReadAllBytes(path));
        Run(game, "buyObject", new { guid = 0x29cb5a51, x = 20 * 16 + 8, y = 17 * 16 + 8, level = 1, direction = 1 });
        var occupied = game.World;
        Assert.False(game.State().GetProperty("lotType").GetProperty("vacant").GetBoolean());
        Reject(game, "setLotType", new { house = 23, kind = "nightclub", name = "Oops", program = "rotate", build = true });
        Assert.Same(occupied, game.World);
        BuildClub(game, build: false, program: "latin");
        CheckNight(game.World!);
        Open(game, 23);
        var club = LotVenue.Read(IffFile.Open(path));
        Assert.Equal(new LotVenue("Club Lúa", "latin"), club);
        CheckNight(game.World!);
        Run(game, "cheat", new { code = "set_hour 12 30" });
        CheckNight(game.World!);
        Run(game, "setLotType", new { house = 23, kind = "community" });
        Assert.Equal(0, game.World!.Clock.TimeOfDay);
        Assert.Equal(750, SceneLighting.Build(game.World!, null, 23)!.Minutes);
        Open(game, 23);
        Assert.Null(LotVenue.Read(IffFile.Open(path)));
        var community = game.State().GetProperty("lotType");
        Assert.True(community.GetProperty("music").GetBoolean());
        Assert.False(community.GetProperty("vacant").GetBoolean());
    }

    internal static JsonElement ClubCommand(ServerSession game, XObject target, string outing, int arg)
    {
        var menu = Run(game, "menu", new { objectID = target.Id });
        var entry = menu.EnumerateArray().FirstOrDefault(e => e.TryGetProperty("outing", out var value) &&
            value.GetString() == outing && e.GetProperty("param0").GetInt16() == arg);
        Assert.True(entry.ValueKind == JsonValueKind.Object, $"{target.Id} {outing} {arg} {menu}");
        return entry;
    }

    internal static void VisitClub(ServerSession game)
    {
        BuildClub(game, program: "disco");
        Open(game, 5);
        SelectMortimer(game);
        Run(game, "audio", new { enabled = true });
        HeadOut(game, 23, 33);
        Run(game, "speed", new { value = 1 });
        game.BatchRun(40);
    }

    [Fact]
    public void DanceTogetherOvertakesAnIdleGuestsAutonomousDJAction()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var guest = club.WalkOrder.OfType<XPerson>().Single(o => o[PersonData.NeighborId] == 33);
        var dj = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)0x8bb4d5bb));
        var action = club.EffectiveInteractions(dj)!.Interactions.Single(i => i.TtaIndex == 6);
        Assert.True(club.EnqueueInteractionAction(guest, dj, action, 6, -8, null, false, 0));
        Run(game, "nightOut", new { house = 23, actor = Selected(game), action = "dance" });
        game.BatchRun(1400);
        Assert.Equal(1, game.State().GetProperty("lotType").GetProperty("dances").GetInt32());
    }

    [Fact]
    public void TheFirstDanceCanBeCancelledWhileWaitingForTheDJ()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var actor = Selected(game);
        JsonElement[] Actions() => game.State().GetProperty("sims").EnumerateArray()
            .Single(s => s.GetProperty("id").GetInt16() == actor).GetProperty("actions").EnumerateArray().ToArray();
        var pending = Assert.Single(Actions());
        Assert.Equal("Dance Together", pending.GetProperty("name").GetString());
        Assert.False(pending.GetProperty("active").GetBoolean());
        Assert.True(pending.GetProperty("cancellable").GetBoolean());
        var token = pending.GetProperty("token").GetString();
        Run(game, "cancelAction", new { objectID = actor, token });
        Assert.Empty(Actions());
        game.BatchRun(40);
        for (int i = 0; i < 2; i++)
            Run(game, "nightOut", new { house = 23, actor, action = "dance" });
        var next = Assert.Single(Actions());
        Assert.NotEqual(token, next.GetProperty("token").GetString());
        game.BatchRun(750);
        Assert.Equal(1, game.State().GetProperty("lotType").GetProperty("dances").GetInt32());
        var dancing = Assert.Single(Actions());
        Assert.StartsWith("native-", dancing.GetProperty("token").GetString());
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public void ADrinkAlreadyOnOrderDoesNotCostThePairTheirDance(bool pickTile)
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var actor = Assert.IsType<XPerson>(club.ObjectById(Selected(game)));
        club.RandomState = 1;
        club.ObjectManagerRandomState = 1;
        var bar = club.WalkOrder.Single(o => o.TypeRecord?.Key == 0x0bfdb320);
        var soda = Run(game, "menu", new { objectID = bar.Id }).EnumerateArray()
            .Single(e => e.GetProperty("interaction").GetInt32() == 0);
        Run(game, "interact", soda);
        game.BatchRun(100);
        if (pickTile)
        {
            var tile = club.WalkOrder.Where(o => o.TypeRecord?.Key == 0x0420ecb1).MinBy(o => o.Position.X + o.Position.Y)!;
            Run(game, "interact", ClubCommand(game, tile, "dance", 0));
        }
        else Run(game, "nightOut", new { house = 23, actor = actor.Id, action = "dance" });
        var partner = club.WalkOrder.OfType<XPerson>().Single(o => o[PersonData.NeighborId] == 33);
        bool drank = false;
        int together = 0;
        for (int i = 0; i < 160 && together < 6; i++)
        {
            game.BatchRun(20);
            var clip = actor.AnimationPlayback?.Clip.Name;
            drank |= clip?.Contains("-drink-sip") == true;
            if (!drank || clip?.Contains("-df-") != true || partner.AnimationPlayback?.Clip.Name.Contains("-df-") != true) continue;
            if (Math.Abs(actor.Position.X - partner.Position.X) <= 48 && Math.Abs(actor.Position.Y - partner.Position.Y) <= 48)
                together++;
        }
        Assert.True(drank);
        Assert.Equal(6, together);
        game.BatchRun(20);
        Assert.Equal(1, game.State().GetProperty("lotType").GetProperty("dances").GetInt32());
    }

    [Fact]
    public void TheApproachToTheFarStageClearsTheCornerOfTheDanceFloor()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var dancer = Assert.IsType<XPerson>(club.ObjectById(Selected(game)));
        var stage = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)VelvetPalm.GildedCage) && o.Position.X >> 4 == 29);
        var start = new ObjectPosition(333, 338, 1);
        var goal = new ObjectPosition(stage.Position.X, stage.Position.Y + 16, 1);
        Assert.True(club.CanPlaceObject(dancer, start));
        club.PlaceObject(dancer, start);
        club.RefreshPersonRoomStateAfterMovement(dancer);
        Assert.True(RouteExecutor.TryPath(club, dancer, goal, stage, out var path, out _, allowCrossRoom: false));
        for (int i = 1; i < path.Count; i++)
        {
            var a = path[i - 1];
            var b = path[i];
            int dx = b.X - a.X, dy = b.Y - a.Y;
            int n = Math.Max(Math.Abs(dx), Math.Abs(dy));
            for (int j = 1; j <= n; j++)
            {
                var point = new ObjectPosition(a.X + (int)Math.Round((double)j * dx / n),
                    a.Y + (int)Math.Round((double)j * dy / n), 1);
                Assert.False(club.FootprintIntersectsWall(dancer.FootprintBoundsAt(point), 1, walking: true),
                    $"Corner cuts into {point} between {a} and {b}");
            }
        }
    }

    [Fact]
    public void BothTerracesConnectToTheClubBySteps()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var person = Assert.IsType<XPerson>(club.ObjectById(Selected(game)));
        void Walk(int x, int y, Func<int, int, bool> passage)
        {
            club.CaptureExecutionTrace = true;
            club.NativeRouteTrace.Clear();
            var point = new { x = x * 16 + 8, y = y * 16 + 8, level = 1 };
            var go = Run(game, "groundMenu", point).EnumerateArray().First(p => p.GetProperty("name").GetString() == "Go Here");
            Run(game, "groundInteract", new { point.x, point.y, point.level, interaction = go.GetProperty("interaction").GetInt32(),
                param0 = go.GetProperty("param0").GetInt32() });
            bool crossed = false;
            for (int tick = 0; tick < 1600; tick++)
            {
                if (club.HasVisibleDialog) club.DismissVisibleDialogRecords();
                game.BatchRun(1);
                int u = person.Position.X >> 4, v = person.Position.Y >> 4;
                crossed |= passage(u, v);
                if (u != x || v != y) continue;
                Assert.True(crossed, $"Missed the passage to {x},{y}");
                return;
            }
            Assert.Fail($"Stopped at {person.Position} on the way to {x},{y} {string.Join(";", club.NativeRouteTrace.Where(t => t.ActorId == person.Id).TakeLast(12))}");
        }
        Walk(25, 5, (x, y) => y is 4 or 5 && x is 18 or 31);
        Walk(37, 22, (x, y) => y == 9 && x is 36 or 37);
        Walk(25, 5, (x, y) => y == 9 && x is 36 or 37);
        Walk(24, 9, (x, y) => y == 7 && x is 22 or 27);
        Walk(37, 22, (x, y) => x == 36 && y is 21 or 24);
        Walk(30, 22, (x, y) => x == 36 && y is 21 or 24);
        Walk(9, 23, (x, y) => x == 10 && y is >= 21 and <= 24);
    }

    [Fact]
    public void TheSelfTimerCanBeStoppedAndRetakenWithoutAPartner()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var camera = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)VelvetPalm.BigFlash));
        var mortimer = club.WalkOrder.OfType<XPerson>().Single(p => p[PersonData.NeighborId] == 34);
        JsonElement SelfTimer() => ClubCommand(game, camera, "photo", 0);
        Assert.Equal("Take Picture", SelfTimer().GetProperty("name").GetString());
        Run(game, "interact", SelfTimer());
        for (int i = 0; i < 1450 && mortimer.PhotoMark == null; i++) game.BatchRun(1);
        Assert.NotNull(mortimer.PhotoMark);
        Run(game, "interact", ClubCommand(game, camera, "stopPhoto", 0));
        Assert.Null(mortimer.PhotoMark);
        Assert.Equal(0, camera[ObjectData.Graphic]);
        mortimer[ObjectData.Direction] = 6;
        mortimer.AnimatorRootDirection = 6;
        Run(game, "interact", SelfTimer());
        for (int i = 0; i < 900 && camera[ObjectData.Graphic] != 2; i++) game.BatchRun(1);
        Assert.Equal(2, camera[ObjectData.Graphic]);
        Assert.Equal(2, mortimer[ObjectData.Direction]);
        game.BatchRun(125);
        Assert.Null(mortimer.PhotoMark);
        var events = game.AllEvents.Concat(game.DrainEvents()).Where(e => e.TryGetProperty("type", out _)).ToArray();
        var photo = Assert.Single(events, e => e.GetProperty("type").GetString() == "clubPhoto");
        Assert.Equal("Mortimer — Disco Fever at The Velvet Palm", photo.GetProperty("caption").GetString());
        Assert.Single(events, e => e.GetProperty("type").GetString() == "showClubPhoto");
    }

    [Fact]
    public void TheBigFlashTakesOnePictureAfterBothSimsPose()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var camera = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)VelvetPalm.BigFlash));
        XPerson Find(int id) => club.WalkOrder.OfType<XPerson>().Single(p => p[PersonData.NeighborId] == id);
        var a = Find(34);
        var b = Find(33);
        var command = ClubCommand(game, camera, "photo", b.Id);
        Assert.Contains("Bella", command.GetProperty("name").GetString());
        Reject(game, "interact", new { objectID = camera.Id, outing = "photo", param0 = a.Id });
        Run(game, "interact", command);
        Reject(game, "interact", command);
        Run(game, "interact", ClubCommand(game, camera, "stopPhoto", 0));
        Assert.Equal(0, camera[ObjectData.Graphic]);
        Run(game, "interact", command);
        var states = new HashSet<int>();
        bool posed = false;
        for (int i = 0; i < 1550; i++)
        {
            game.BatchRun(1);
            int state = camera[ObjectData.Graphic];
            states.Add(state);
            if (state == 2)
            {
                Assert.Contains("photoshootee", a.AnimationPlayback?.Clip.Name);
                Assert.Contains("photoshootee", b.AnimationPlayback?.Clip.Name);
                Assert.Null(a.NativeRoute);
                Assert.Null(b.NativeRoute);
                Assert.Equal(3, a[ObjectData.Direction]);
                Assert.Equal(1, b[ObjectData.Direction]);
                Assert.Equal(32, Math.Abs(a.Position.X - b.Position.X) + Math.Abs(a.Position.Y - b.Position.Y));
                posed = true;
            }
            if (posed && state == 0 && !((a.AnimationPlayback?.Clip.Name ?? "").Contains("photoshootee") ||
                (b.AnimationPlayback?.Clip.Name ?? "").Contains("photoshootee"))) break;
        }
        Assert.True(posed);
        Assert.Null(a.PhotoMark);
        Assert.Null(b.PhotoMark);
        Assert.True(states.SetEquals([0, 1, 2]));
        Assert.Equal(0, camera[ObjectData.Graphic]);
        var events = game.AllEvents.Concat(game.DrainEvents()).Where(e => e.TryGetProperty("type", out _)).ToArray();
        var photo = Assert.Single(events, e => e.GetProperty("type").GetString() == "clubPhoto");
        Assert.Equal("Mortimer & Bella — Disco Fever at The Velvet Palm", photo.GetProperty("caption").GetString());
        int w = photo.GetProperty("width").GetInt32(), h = photo.GetProperty("height").GetInt32();
        var frame = photo.GetProperty("rgba").GetBytesFromBase64();
        Assert.Equal(4 * w * h, frame.Length);
        Assert.Equal(480, w);
        Assert.Equal(360, h);
        Assert.True(frame.Distinct().Count() >= 128);
        Assert.Contains(events, e => e.GetProperty("type").GetString() == "showClubPhoto");
    }

    [Fact]
    public void CallingOffAChallengeLeavesTheDancersFreeForADedication()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        XObject Find(uint guid) => club.WalkOrder.First(o => o.TypeRecord?.Key == unchecked((int)guid));
        var dj = Find(0xf82ec245);
        var console = Find(0x8bb4d5bb);
        for (int i = 0; i < 120 && console.Attributes[0] != 1; i++) game.BatchRun(10);
        game.BatchRun(20);
        var stage = Find(VelvetPalm.GildedCage);
        Run(game, "interact", ClubCommand(game, stage, "contest", 33));
        var cancel = ClubCommand(game, stage, "stopContest", 0);
        Run(game, "interact", cancel);
        Reject(game, "interact", cancel);
        var bella = club.WalkOrder.OfType<XPerson>().Single(p => p[PersonData.NeighborId] == 33);
        var station = LotVenue.Nights.Where(n => n.Station != 7).MaxBy(n => 2 * bella[n.Interest] + bella[n.Trait])!.Station;
        var song = ClubCommand(game, dj, "dedicate", 33);
        Assert.Contains("Bella", song.GetProperty("name").GetString());
        Run(game, "interact", song);
        Assert.Equal(station, club[SimulationGlobal.HouseRadioStation]);
        var call = ClubCommand(game, Find(VelvetPalm.LookingGlass), "floor", 0);
        Run(game, "interact", call);
        Reject(game, "interact", call);
        var dancers = new HashSet<int>();
        int peak = 0;
        for (int i = 0; i < 80; i++)
        {
            game.BatchRun(20);
            var active = club.WalkOrder.OfType<XPerson>().Where(p =>
                p.AnimationPlayback?.Clip.Name.Contains("-df-") == true).ToArray();
            dancers.UnionWith(active.Select(p => (int)p[PersonData.NeighborId]));
            peak = Math.Max(peak, active.Length);
            if (peak >= 4 && dancers.IsSupersetOf([33, 34])) break;
        }
        Assert.True(peak >= 4 && dancers.IsSupersetOf([33, 34]), $"{peak} together. Dancers {string.Join(", ", dancers)}");
        Assert.DoesNotContain(club.DialogRecords, d => d.Title == "Dance-Off");
        var players = club.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.NeighborId] is 33 or 34);
        Assert.All(players, p => Assert.NotEqual(unchecked((int)VelvetPalm.GildedCage), p.CurrentActionRecord?.Owner?.TypeRecord?.Key));
    }

    [Fact]
    public void TheFirstRecordSurvivesThePianistsArrivalAndEndsOnRequest()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        club.RandomState = 735;
        club.ObjectManagerRandomState = 735;
        var booth = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)0x8bb4d5bb));
        Run(game, "nightOut", new { house = 23, actor = Selected(game), action = "dance" });
        game.DrainEvents();
        game.BatchRun(800);
        var sounds = game.DrainEvents();
        var songs = sounds.Where(e => e.TryGetProperty("command", out var command) && command.GetString() == "play" &&
            e.TryGetProperty("group", out var group) && group.GetString() == "MUSIC").ToArray();
        Assert.True(songs.Length == 1, string.Join(", ", songs.Select(e => e.GetProperty("cue").GetString())));
        var song = songs[0];
        Assert.Equal(booth.Id, song.GetProperty("ownerID").GetInt16());
        Assert.Equal("djbooth_disco_mod", song.GetProperty("cue").GetString());
        var voice = song.GetProperty("voice").GetInt64();
        bool Stopped(JsonElement e) => e.TryGetProperty("command", out var cmd) &&
            cmd.GetString() == "stop" && e.GetProperty("voice").GetInt64() == voice;
        Assert.DoesNotContain(sounds, Stopped);
        Assert.Equal(1, game.State().GetProperty("lotType").GetProperty("dances").GetInt32());
        Run(game, "interact", ClubCommand(game, booth, "request", 6));
        Assert.Contains(game.LastEvents, Stopped);
        Assert.Contains(game.LastEvents, e => e.TryGetProperty("cue", out var cue) && cue.GetString() == "djbooth_rave_mod");
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public void AFullClubGetsAtMostOneCelebrityPerNight(bool starNight)
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        BuildClub(game, program: "disco");
        var day = Enumerable.Range(1, 500).First(d => SimulationServer.CelebrityNight(game.World!, d) == starNight);
        Open(game, 5);
        SelectMortimer(game);
        game.World!.Clock.RestoreProgress(game.World.Clock.Ticks, day);
        HeadOut(game, 23, 33);
        Run(game, "speed", new { value = 1 });
        var club = game.World!;
        var stars = new HashSet<short>();
        int peak = 0, inside = 0, dancingDuringChat = 0;
        for (int i = 0; i < 60; i++)
        {
            game.BatchRun(50);
            var visitors = club.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.PersonType] == 1 &&
                p.Position.X >= 0 && p[ObjectData.Hidden] == 0 && p[PersonData.GreetStatus] == 1).ToArray();
            peak = Math.Max(peak, visitors.Length);
            inside = Math.Max(inside, visitors.Count(p => !club.RoomIsOutside(p.RoomWord84)));
            if (visitors.Any(p => p.AnimationPlayback?.Clip.Name.Contains("-talk-") == true &&
                p.CurrentActionRecord?.ActionTree is 4235 or 4236 && (p.Position.Y >> 4) is < 18 or > 27))
                dancingDuringChat = Math.Max(dancingDuringChat, visitors.Count(p => p.AnimationPlayback?.Clip.Name.Contains("-df-") == true));
            foreach (var p in visitors.Where(p => p[PersonData.FameStarPower09] >= 8))
                stars.Add(p[PersonData.NeighborId]);
        }
        Assert.True(peak >= 18 && inside >= 14, $"Peak {peak}, inside {inside}, stars {stars.Count}");
        Assert.Equal(starNight ? 1 : 0, stars.Count);
        Assert.True(dancingDuringChat >= 3, $"Dancing during lounge conversation {dancingDuringChat}");
    }

    [Fact]
    public void TheVelvetPalmStaysOpenUntilLastCall()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        club.RandomState = 735;
        club.ObjectManagerRandomState = 735;
        var dj = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)0x8bb4d5bb));
        int gap = 0, longestBreak = 0;
        var late = new HashSet<short>();
        bool sawReflections = false;
        for (int i = 0; i < 380; i++)
        {
            if (club.HasVisibleDialog) club.DismissVisibleDialogRecords();
            game.BatchRun(50);
            if (club.Clock.Hour == 4) break;
            if (club.Clock.Ticks < 540) continue;
            Assert.Equal(1, dj.Attributes[0]);
            var dancers = club.WalkOrder.OfType<XPerson>().Where(p =>
                p.AnimationPlayback?.Clip.Name.Contains("-df-") == true).ToArray();
            if (club.Clock.Hour < 4) late.UnionWith(dancers.Select(p => p[PersonData.NeighborId]));
            gap = dancers.Length == 0 ? gap + 50 : 0;
            longestBreak = Math.Max(longestBreak, gap);
            if (!sawReflections && SimulationServer.FloorReflections(club) is { Count: 36 } pattern)
            {
                Assert.All(pattern, tile => Assert.Equal(0, club.ObjectById(tile.Key)![ObjectData.Graphic]));
                Assert.Equal(new ushort[] { 102, 104 }, pattern.Values.Distinct().Order().ToArray());
                sawReflections = true;
            }
        }
        Assert.Equal(4, club.Clock.Hour);
        Assert.True(sawReflections);
        Assert.Null(SimulationServer.FloorReflections(club));
        Assert.False(game.State().GetProperty("lotType").GetProperty("open").GetBoolean());
        Assert.True(late.Count >= 3, $"After midnight {string.Join(", ", late)}");
        Assert.True(longestBreak < 1800, $"The floor was empty for {longestBreak / 30} minutes");
    }

    [Fact]
    public void TheDancerAlreadyOnStageCanAcceptAChallenge()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        var platform = club.WalkOrder.First(o => o.TypeRecord?.Key == unchecked((int)VelvetPalm.GildedCage));
        var console = club.WalkOrder.Single(o => o.TypeRecord?.Key == unchecked((int)0x8bb4d5bb));
        var bella = club.WalkOrder.OfType<XPerson>().Single(p => p[PersonData.NeighborId] == 33);
        for (int i = 0; i < 120 && console.Attributes[0] != 1; i++) game.BatchRun(10);
        var mortimer = Selected(game);
        Run(game, "selectSim", new { objectID = bella.Id });
        var enter = Run(game, "menu", new { objectID = platform.Id }).EnumerateArray()
            .Single(e => e.GetProperty("interaction").GetInt32() == 2);
        Run(game, "interact", enter);
        Run(game, "selectSim", new { objectID = mortimer });
        for (int i = 0; i < 140 && bella.AnimationPlayback?.Clip.Name.Contains("dance-cage-") != true; i++)
            game.BatchRun(10);
        Assert.Equal(platform, bella.CurrentActionRecord?.Owner);
        Assert.Contains("dance-cage-", bella.AnimationPlayback?.Clip.Name);
        var action = bella.CurrentActionRecord!.Sequence;
        Run(game, "interact", ClubCommand(game, platform, "contest", 33));
        Assert.Equal(action, bella.CurrentActionRecord?.Sequence);
        Assert.False(bella.ActiveActionCancelRequested);
        for (int i = 0; i < 100 && !club.HasVisibleDialog; i++) game.BatchRun(20);
        Assert.Contains(club.DialogRecords, d => d.Title == "Dance-Off");
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    [InlineData(4)]
    [InlineData(5)]
    public void TheVelvetPalmRunsADanceOffOnTwoStages(int seed)
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        VisitClub(game);
        var club = game.World!;
        XObject[] All(uint key) => club.WalkOrder.Where(o => o.TypeRecord?.Key == unchecked((int)key)).ToArray();
        var stages = All(VelvetPalm.GildedCage);
        if (seed != 0) club.RandomState = (uint)seed;
        var balls = All(VelvetPalm.LookingGlass);
        var dj = All(0xf82ec245).Single();
        Assert.Equal(2, stages.Length);
        Assert.Equal(2, balls.Length);
        JsonElement Command(XObject o, string outing, int arg) => ClubCommand(game, o, outing, arg);

        var console = All(0x8bb4d5bb).Single();
        for (int i = 0; i < 120 && console.Attributes[0] != 1; i++) game.BatchRun(10);
        Assert.Equal(1, console.Attributes[0]);
        game.BatchRun(20);
        Assert.Equal(7, club[SimulationGlobal.HouseRadioStation]);
        Assert.Equal(Command(dj, "request", 6).ToString(), Command(console, "request", 6).ToString());
        Run(game, "interact", Command(dj, "request", 6));
        Reject(game, "interact", new { objectID = dj.Id, outing = "request", param0 = 11 });
        Assert.Equal(6, club[SimulationGlobal.HouseRadioStation]);
        CheckStation(game, "rave");
        var first = stages[0];
        var dance = Command(first, "contest", 33);
        Assert.Contains("Bella", dance.GetProperty("name").GetString());
        Run(game, "interact", dance);
        Reject(game, "interact", dance);
        var performers = club.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.NeighborId] is 33 or 34).ToArray();
        Assert.Equal(2, performers.Length);
        var both = new HashSet<int>();
        var flashes = new HashSet<int>();
        for (int i = 0; i < 100; i++)
        {
            game.BatchRun(20);
            Assert.DoesNotContain(performers, p => p.Position.Y >> 4 is < 8 or > 37 || p.Position.X >> 4 >= 36);
            foreach (var ball in balls) flashes.Add(ball[ObjectData.Graphic]);
            foreach (var stage in stages)
                if (stage[ObjectData.Graphic] > 0) both.Add(stage.Id);
            if (club.HasVisibleDialog) break;
        }
        Assert.Equal(2, both.Count);
        var result = Assert.Single(club.DialogRecords, d => d.Title == "Dance-Off");
        Assert.Contains(result.Message, new[] { "Mortimer wins!", "Bella wins!", "It's a tie!" });
        Assert.True(flashes.Count >= 3, string.Join(",", flashes));
        Assert.DoesNotContain(performers, p => p.ActiveActionCancelRequested);
        club.DismissVisibleDialogRecords();
        game.BatchRun(240);
        Assert.DoesNotContain(performers, p => p.AnimationPlayback?.Clip.Name.StartsWith("a2o-dance-cage-") == true);
        Assert.Equal(0, game.State().GetProperty("lotType").GetProperty("dances").GetInt32());
        if (seed == 0)
        {
            var friend = performers.Single(p => p[PersonData.NeighborId] == 33);
            Run(game, "interact", Command(All(VelvetPalm.BigFlash).Single(), "photo", friend.Id));
            game.BatchRun(1550);
            var photo = Assert.Single(game.AllEvents.Concat(game.DrainEvents()), e =>
                e.TryGetProperty("type", out var type) && type.GetString() == "clubPhoto");
            var caption = photo.GetProperty("caption").GetString();
            Assert.Contains("Disco Fever at The Velvet Palm", caption);
            if (result.Message.EndsWith(" wins!"))
                Assert.Contains(result.Message.Replace(" wins!", " won the Dance-Off!"), caption);
            else Assert.DoesNotContain("Dance-Off", caption);
        }
        Run(game, "interact", Command(balls[0], "floor", 0));
        Run(game, "nightOut", new { house = 23, actor = Selected(game), action = "home" });
    }

    [Fact]
    public void AGroupDancesTogetherAtTheVelvetPalmAndComesHomeAfterReload()
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        BuildClub(game, program: "techno");
        Open(game, 5);
        var home = game.World!;
        home.Clock.RestoreProgress(home.Clock.Ticks, 7);
        var actor = SelectMortimer(game);
        var mortimer = home.Neighbors[34];
        mortimer.Relationships.Resize(47, 4);
        mortimer.Relationships.Set(47, 0, 66);
        home.MarkRelationshipsChanged(mortimer, home.Neighbors[47]);
        Reject(game, "setLotType", new { house = 5, kind = "nightclub", name = "Home", program = "rotate" });
        var phone = home.WalkOrder.First(o => o.TypeRecord?.Name?.StartsWith("Phone - ", StringComparison.Ordinal) == true &&
            o.Position.X > 0);
        JsonElement Choice(short target, string name) =>
            Run(game, "menu", new { objectID = target }).EnumerateArray().Single(item => item.GetProperty("name").GetString() == name);
        var viaPhone = Run(game, "interact", Choice(phone.Id, "Night Out...")).GetProperty("nightOut");
        var plan = Run(game, "interact", Choice(actor, "Night Out...")).GetProperty("nightOut");
        Assert.Equal(viaPhone.ToString(), plan.ToString());
        var friends = plan.GetProperty("friends").EnumerateArray().Select(p => p.GetProperty("id").GetInt32()).ToList();
        Assert.Contains(33, friends);
        Assert.Contains(47, friends);
        Assert.DoesNotContain(32, friends);
        Assert.DoesNotContain(34, friends);
        Assert.Equal("Techno Night", plan.GetProperty("clubs")[0].GetProperty("theme").GetString());
        foreach (var invalid in new[] { new[] { 33, 33 }, [32], [34], [33, 47, 32, 34], [short.MaxValue] })
            Reject(game, "nightOut", new { house = 5, actor, action = "go", guests = invalid, destination = 23 });
        Run(game, "audio", new { enabled = true });
        var away = HeadOut(game, 23, 33, 47);
        Run(game, "speed", new { value = 1 });
        Assert.Equal(23, away.GetProperty("house").GetInt32());
        var club = game.World!;
        Assert.Equal(18, club.Clock.Hour);
        CheckNight(club);
        Assert.Equal(0, club.Clock.Minute);
        Assert.Equal(7, club.Clock.Day);
        Assert.Equal(new[] { 1, 1, 1, 1, 1, 1, 3, 3 }, club.WalkOrder
            .Where(o => (uint?)o.TypeRecord?.Key == VelvetPalm.LastResort).Select(o => o.Position.Height).Order().ToArray());
        game.BatchRun(40);
        var floor = club.WalkOrder.First(o => o.TypeRecord?.Key == 0x0420ecb1 && o.Position.X / 16 == 24);
        var group = Choice(floor.Id, "Dance Together");
        Assert.Equal("dance", group.GetProperty("outing").GetString());
        Run(game, "interact", group);
        bool lit = false, dancing = false;
        var onSteps = new HashSet<short>();
        var onFloor = new HashSet<short>();
        for (int i = 0; i < 480; i++)
        {
            game.BatchRun(5);
            foreach (var dancer in club.WalkOrder.OfType<XPerson>())
            {
                short id = dancer[PersonData.NeighborId];
                if (id is not (33 or 34 or 47)) continue;
                int x = dancer.Position.X >> 4, y = dancer.Position.Y >> 4;
                if (x is < 21 or > 28 || y is < 19 or > 26) continue;
                if (club.LotFoundation!.IsSteps(x, y)) onSteps.Add(id);
                else if (x is >= 22 and <= 27 && y is >= 20 and <= 25 &&
                    dancer.AnimationPlayback?.Clip.Name.Contains("-df-techno-") == true) onFloor.Add(id);
            }
            lit |= club.WalkOrder.Any(o => o.TypeRecord?.Key == 0x0420ecb1 && o[ObjectData.Graphic] is > 0 and <= 10);
            dancing |= club.WalkOrder.OfType<XPerson>().Any(p => p.AnimationPlayback?.Clip.Name.Contains("-df-techno-") == true);
        }
        Assert.True(lit);
        Assert.True(dancing);
        Assert.Contains((short)34, onFloor);
        Assert.True(onFloor.Intersect(onSteps).Count() >= 2, $"Steps {string.Join(',', onSteps)}, danced {string.Join(',', onFloor)}");
        Assert.Equal(6, club[SimulationGlobal.HouseRadioStation]);
        CheckStation(game, "rave");
        Assert.Contains(club.WalkOrder, p => p.TypeRecord?.Key == 0x2e882b82 && p.Position.X >= 0);
        Assert.Contains(club.WalkOrder, p => p.TypeRecord?.Name?.StartsWith("NPC - Downtown - Bartender", StringComparison.Ordinal) == true && p.Position.X >= 0);
        var party = game.State().GetProperty("lotType");
        Assert.True(party.GetProperty("dances").GetInt32() == 2, $"Steps {string.Join(',', onSteps)}, danced {string.Join(',', onFloor)}, {party}");
        Assert.True(party.GetProperty("crowd").GetInt32() >= 3);
        foreach (int id in new[] { 33, 34, 47 })
            Assert.Single(club.WalkOrder.OfType<XPerson>(), p => p[PersonData.NeighborId] == id && p.Position.X >= 0);
        var post = Assert.Single(club.WalkOrder.OfType<XPerson>(), p => p.Name == "Bouncer").Position;
        Assert.InRange(post.X >> 4, 11, 12);
        Assert.InRange(post.Y >> 4, 21, 24);
        var hostTile = club.ObjectById(Selected(game))!.Position;
        Run(game, "save", new { slot = "night-out", lot = false });
        Run(game, "load", new { slot = "night-out" });
        var loaded = game.World!;
        var guard = Assert.Single(loaded.WalkOrder.OfType<XPerson>(), p => p.Name == "Bouncer");
        Assert.Equal(post, guard.Position);
        Assert.NotNull(guard.AnimationPlayback);
        var list = Choice(guard.Id, "Who's Inside?");
        Assert.Equal("list", list.GetProperty("outing").GetString());
        Run(game, "interact", list);
        Assert.Contains(loaded.DialogRecords, d => d.Visible && d.Title == "Guest List");
        loaded.DismissVisibleDialogRecords();
        var pendant = Assert.Single(loaded.WalkOrder, o => (uint?)o.TypeRecord?.Key == VelvetPalm.HighSociety);
        Assert.Equal(0x14, pendant[ObjectData.Flags] & 0x14);
        foreach (uint shelf in new[] { VelvetPalm.TopShelf, VelvetPalm.BottomsUp, VelvetPalm.DoubleShift })
            Assert.Equal(2, loaded.WalkOrder.Count(o => (uint?)o.TypeRecord?.Key == shelf));
        var counters = loaded.WalkOrder.Where(o => (uint?)o.TypeRecord?.Key == VelvetPalm.Nightcap).ToArray();
        Assert.Equal(4, counters.Length);
        Assert.All(counters, counter => Assert.Contains(loaded.WalkOrder, o =>
            o[ObjectData.ContainerId] == counter.Id && (uint?)o.TypeRecord?.Key is 0xad591aac or 0x0dfd8714));
        CheckSunkenFloor(loaded);
        CheckNight(loaded);
        var host = loaded.ObjectById(Selected(game))!;
        Assert.Equal(hostTile, host.Position);
        bool blendedGuestList = false;
        for (int tick = 0; tick < 100; tick++)
        {
            game.BatchRun(1);
            blendedGuestList |= guard.AnimationPlayback?.Clip.Name == "a2o-idle-armscrossed-scratchchin" &&
                guard.LastAnimationPlayback?.Clip.Name == "a2o-idle-armscrossed-breathe";
        }
        Assert.True(blendedGuestList, "The bouncer should blend from idle into the guest list check.");
        Assert.True(host.Position.X > 10 * 16, $"Host moved from {hostTile} to {host.Position}");
        var resumed = game.State().GetProperty("lotType");
        Assert.Equal("The Velvet Palm", resumed.GetProperty("club").GetString());
        Assert.Equal(party.GetProperty("dances").GetInt32(), resumed.GetProperty("dances").GetInt32());
        Assert.Equal(2, resumed.GetProperty("friends").GetArrayLength());
        Run(game, "nightOut", new { house = 23, actor = Selected(game), action = "home" });
        var returned = game.World!;
        Assert.Equal(5, returned.ActiveLotNumber);
        Assert.Equal(7, returned.Clock.Day);
        Run(game, "cheat", new { code = "set_hour 12 30" });
        Assert.Equal(0, returned.Clock.TimeOfDay);
        Assert.Equal(JsonValueKind.Null, game.State().GetProperty("lotType").ValueKind);
        Assert.Equal(new short[] { 32, 33, 34 }, returned.WalkOrder.OfType<XPerson>()
            .Where(p => p[PersonData.FamilyNumber] == 5).Select(p => p[PersonData.NeighborId]).Order().ToArray());
        Assert.DoesNotContain(returned.WalkOrder.OfType<XPerson>(), p => p[PersonData.NeighborId] == 47);
        Assert.True(returned.Neighbors[34].Relationships.Get(47, 0) >= 71);
        Assert.True(returned.Neighbors[47].Relationships.Get(34, 0) >= 5);
    }

    [Theory]
    [InlineData("country", 4, "cntryd", "-df-country-")]
    [InlineData("country", 4, "cntryd", null)]
    [InlineData("disco", 7, "disco", "-df-disco-")]
    [InlineData("latin", 0, "latin", "-df-beach-latin-")]
    [InlineData("beach", 8, "beach", "-df-beach-")]
    public void APlayerBuiltClubSetsMusicCrowdAndDances(string program, int station, string music, string? steps)
    {
        var root = E2EHarness.RequireGameDir(5, 23);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, 23);
        NeighborhoodPopulation.Populate(profile.UserData, root, 1);
        using var game = E2EHarness.StartServer(profile, house: 23);
        void Buy(uint guid, int x, int y) => Run(game, "buyObject", new { guid, x = x * 16 + 8, y = y * 16 + 8, level = 1, direction = 1 });
        Buy(0x29cb5a51, 18, 19);
        if (steps != null)
        {
            Buy(0x1e8b9ea7, 17, 22);
            Buy(0x1e8b9ea7, 19, 22);
        }
        BuildClub(game, 23, false, program);
        Open(game, 5);
        SelectMortimer(game);
        Run(game, "audio", new { enabled = true });
        HeadOut(game, 23, 33);
        Run(game, "speed", new { value = 1 });
        var club = game.World!;
        club.RandomState = 735;
        club.ObjectManagerRandomState = 735;
        var interest = LotVenue.Nights.Single(n => n.Id == program).Interest;
        foreach (var neighbor in club.Neighbors.Values)
            neighbor.PersonData[(int)interest] = (short)(neighbor.Id == 47 ? 1000 : 0);
        var clips = new HashSet<string>();
        for (int i = 0; i < 50; i++)
        {
            game.BatchRun(50);
            if (i == 1) Assert.Contains(club.WalkOrder.OfType<XPerson>(),
                p => p[PersonData.NeighborId] == 47 && p.Position.X >= 0);
            var active = club.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p[PersonData.NeighborId] == 34);
            if (active?.AnimationPlayback?.Clip.Name is { } clip) clips.Add(clip);
        }
        Assert.True(clips.Any(clip => clip.Contains(steps ?? "-dance")), string.Join(", ", clips));
        Assert.Equal(station, club[SimulationGlobal.HouseRadioStation]);
        CheckStation(game, music);
        Assert.Equal(1, game.State().GetProperty("lotType").GetProperty("dances").GetInt32());
        Run(game, "nightOut", new { house = 23, actor = Selected(game), action = "home" });
        Assert.Equal(5, game.World!.ActiveLotNumber);
    }

    [Theory]
    [InlineData(29)]
    [InlineData(75)]
    public void ExistingCommunityVenuesAcceptSoloVisitors(int number)
    {
        short house = (short)number;
        var root = E2EHarness.RequireGameDir(5, house);
        using var profile = E2EHarness.CreateIsolatedProfile(root, 5, house);
        using var game = E2EHarness.StartServer(profile, house: house);
        Assert.False(BuildClub(game, house, build: false).GetProperty("vacant").GetBoolean());
        Open(game, 5);
        SelectMortimer(game);
        game.World!.Clock.Restore(23, 59, 0);
        var before = HeadOut(game, house).GetProperty("lotType");
        game.BatchRun(360);
        var after = game.State().GetProperty("lotType");
        Assert.Equal(before.GetProperty("theme").GetString(), after.GetProperty("theme").GetString());
        Assert.Contains(game.World!.WalkOrder.OfType<XPerson>(), p => p[PersonData.NeighborId] == 34 && p.Position.X >= 0);
        Assert.Contains(game.World.WalkOrder.OfType<XPerson>(), p => p.Position.X >= 0 && p[PersonData.PersonType] == 1 &&
            p[PersonData.GreetStatus] == 1 && p[Motive.Energy] > 30 && game.World.Neighbors.TryGetValue(p[PersonData.NeighborId], out var peer) &&
            game.World.CanAttendNightclub(peer));
        game.World.Clock.Restore(3, 59, 58);
        game.BatchRun(30);
        Assert.False(game.State().GetProperty("lotType").GetProperty("open").GetBoolean());
        Reject(game, "nightOut", new { house, actor = Selected(game), action = "dance" });
        Run(game, "cheat", new { code = "set_hour 12 30" });
        game.BatchRun(60);
        CheckNight(game.World);
        Assert.Equal(12, game.World.Clock.Hour);
        Assert.True(game.World.Clock.Minute > 30);
        Assert.False(game.State().GetProperty("lotType").GetProperty("open").GetBoolean());
        Run(game, "nightOut", new { house, actor = Selected(game), action = "home" });
        Assert.Equal(5, game.World!.ActiveLotNumber);
    }
}
