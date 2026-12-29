using System.Numerics;
using System.Security.Cryptography;
using System.Text.Json;
using SimsEngine.Character;
using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using static SimsEngine.Tests.E2E.GenerationsE2ETests;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class SundaySupperTests
{
    private static DirectPackOverlay Supper(IsolatedProfileScope profile) => TrustedPack(profile, "family-recipes");

    private static JsonElement Run(ServerSession server, string op, object args)
    {
        var response = server.HandleJson(op, args);
        Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        return response;
    }

    private static string[] Entries(ServerSession server, short target) =>
        Run(server, "menu", new { objectID = target }).GetProperty("result").EnumerateArray()
            .Where(item => item.TryGetProperty("plugin", out var id) && id.GetString() == "local.supper")
            .Select(item => item.GetProperty("entry").GetString()!).ToArray();

    private static string[] Icons(ServerSession server, XPerson person) =>
        server.State().GetProperty("sims").EnumerateArray().Single(p => p.GetProperty("id").GetInt32() == person.Id)
            .GetProperty("actions").EnumerateArray().Select(a => a.GetProperty("icon").GetProperty("file").GetString()!).ToArray();

    private static string FoodIcon(SimulationWorld world, uint art, bool serving)
    {
        var bitmap = SimsSimulation.ObjectCatalog.ProductIcon(world.ObjectRegistry!.Find(art)!, (ushort)(serving ? 226 : 112));
        Assert.NotNull(bitmap);
        return "ui-" + Convert.ToHexString(SHA256.HashData(bitmap)).ToLowerInvariant() + ".bmp";
    }

    private const uint Brick = 0x68897ff8, Toaster = 0xad08fdc0;

    private static XObject Install(ServerSession server, uint guid)
    {
        var brick = guid == Brick;
        var reply = Run(server, "buyObject", new { guid, x = brick ? 312 : 264, y = brick ? 488 : 440, level = 1, direction = brick ? 1 : 4 });
        Answer(server, server.World!, []);
        var id = reply.GetProperty("result").GetProperty("objectID").GetInt16();
        return server.World!.ObjectById(id)!;
    }

    [Theory]
    [InlineData(0u)]
    [InlineData(Brick)]
    [InlineData(Toaster)]
    public void FridgeChecksSkillAndActualAppliances(uint oven)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: Supper(profile));
        var world = server.World!;
        Host(server, aging: false).Tick(0);
        Answer(server, world, []);
        var cook = world.WalkOrder.OfType<XPerson>().First(p => p[PersonData.FamilyNumber] > 0 && !PersonAgeCategory.IsChild(p));
        var fridge = world.WalkOrder.First(o => o.TypeRecord?.Key == 0x675c18af);
        Run(server, "selectSim", new { objectID = cook.Id });
        var appliance = oven == 0 ? null : Install(server, oven);
        var unlocked = new List<string>();
        foreach (var (key, level) in new (string, short)[] { ("chili", 0), ("pancakes", 100), ("pasta", 200),
            ("shortcake", 300), ("salmon", 400), ("turkey", 500), ("risotto", 600), ("chocolate", 700),
            ("crepes", 800), ("lobster", 900), ("tart", 1000) })
        {
            if (level > 0)
            {
                cook[PersonData.CookingHouseBrokenSkill] = (short)(level - 1);
                var locked = Entries(server, fridge.Id);
                Assert.DoesNotContain("cook-" + key, locked);
                Assert.DoesNotContain("serve-" + key, locked);
            }
            cook[PersonData.CookingHouseBrokenSkill] = level;
            var canCook = key switch
            {
                "turkey" => oven == Brick,
                "shortcake" or "chocolate" or "tart" => oven != 0,
                _ => true
            };
            if (canCook) unlocked.AddRange(["cook-" + key, "serve-" + key]);
            Assert.Equal(unlocked.Order(), Entries(server, fridge.Id).Order());
        }
        var stove = world.WalkOrder.First(o => o.TypeRecord?.Name == "Stove - Cheap");
        stove[ObjectData.CookValue] = 0;
        Assert.Equal(oven == Brick ? 8 : oven == Toaster ? 6 : 0, Entries(server, fridge.Id).Length);
        if (appliance != null)
        {
            if (oven == Brick) appliance.Attributes[1] = 27;
            else appliance[ObjectData.RepairState] = 1;
            Assert.Empty(Entries(server, fridge.Id));
        }
    }

    [Theory]
    [InlineData("serve-turkey", 500, 0xea4d0003u)]
    [InlineData("cook-pasta", 200, 0xea4d0002u)]
    [InlineData("cook-chili", 0, 0xea4d0001u)]
    [InlineData("cook-pancakes", 100, 0xea4d0006u)]
    [InlineData("cook-shortcake", 300, 0xea4d0005u)]
    [InlineData("cook-salmon", 400, 0xea4d0007u)]
    [InlineData("cook-risotto", 600, 0xea4d0008u)]
    [InlineData("cook-chocolate", 700, 0xea4d0004u)]
    [InlineData("cook-crepes", 800, 0xea4d0009u)]
    [InlineData("cook-lobster", 900, 0xea4d000au)]
    [InlineData("serve-tart", 1000, 0xea4d000bu)]
    [InlineData("cook-tart", 1000, 0xea4d000bu)]
    [InlineData("serve-chocolate", 700, 0xea4d0004u)]
    [InlineData("cook-turkey", 500, 0xea4d0003u)]
    [InlineData("serve-shortcake", 300, 0xea4d0005u)]
    [InlineData("serve-pancakes", 100, 0xea4d0006u)]
    public void Dinner(string order, short level, uint art)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: Supper(profile));
        var world = server.World!;
        var host = Host(server, aging: false);
        var people = world.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.FamilyNumber] > 0).ToArray();
        var cook = people.Where(p => !PersonAgeCategory.IsChild(p)).Skip(1).First();
        var fridge = world.WalkOrder.First(o => o.TypeRecord?.Key == 0x675c18af);
        var dialogs = new List<string>();
        var speakers = new HashSet<short>();
        var plates = new HashSet<short>();
        var seen = new HashSet<string>();
        var graphics = new HashSet<int>();
        var dishes = new HashSet<uint>();
        var servings = order.StartsWith("serve") ? 1 : 0;
        var oven = order switch
        {
            "serve-turkey" or "cook-turkey" or "cook-chocolate" or "serve-shortcake" or "cook-tart" => Brick,
            "cook-shortcake" or "serve-tart" or "serve-chocolate" => Toaster,
            _ => 0u
        };
        var called = false;
        var eatingTogether = 0;
        var opened = false;
        var loadedTin = false;
        var insideOven = false;
        var closedOverTin = false;
        var brownedOnRack = false;
        var retrieved = false;
        var utensils = new HashSet<(string Clip, string Look)>();
        world.AnimationSound += (id, cue) =>
        {
            if (called && cue.Cue.StartsWith("vox_converse_")) speakers.Add(id);
        };
        host.Tick(0);
        Answer(server, world, dialogs);
        Run(server, "selectSim", new { objectID = cook.Id });
        cook[PersonData.CookingHouseBrokenSkill] = level;
        world.Clock.Restore(16, 0, 0);
        world[SimulationGlobal.Hour] = 16;
        world[SimulationGlobal.Minute] = 0;
        world[SimulationGlobal.FreeWill] = 0;
        foreach (var person in people) person.Motives[(int)Motive.Hunger] = -60;
        var appliance = oven == 0 ? null : Install(server, oven);
        Run(server, "interact", new { objectID = fridge.Id, plugin = "local.supper", entry = order });
        Assert.Equal(FoodIcon(world, art, servings > 0), Assert.Single(Icons(server, cook)));
        var stages = new HashSet<(uint Dish, string Clip)>();
        var plateIcons = new HashSet<short>();
        for (int tick = 1; tick <= 6000; tick++)
        {
            server.BatchRun(1);
            Answer(server, world, dialogs);
            host.Tick(tick);
            if (cook.AnimationPlayback?.Clip.Name is { } clip)
            {
                seen.Add(clip);
                if (clip is "a2o-counter-foodprep" or "a2o-stove-cook" or "a2o-bakersoven-mixbake" or "a2o-toasteroven-putfood" &&
                    cook.CurrentActionRecord?.Owner is { ProductArt: > 0 } owner && stages.Add((owner.ProductArt, clip)))
                    Assert.Equal(FoodIcon(world, owner.ProductArt, servings > 0), Icons(server, cook).First());
                foreach (var prop in cook.TransientExtraParts.Concat(cook.SavedCharacter?.ExtraParts ?? []))
                {
                    var source = Path.GetFileNameWithoutExtension(prop.Item1);
                    var look = SocialGestures.ObjectAccessory(world.ObjectRegistry!, cook, source) ?? source;
                    if (look != "NONE") utensils.Add((clip, look));
                }
            }
            foreach (var diner in people)
                if (diner[PersonData.Sitting] != 0 && diner.CurrentActionRecord?.Owner is { ProductArt: > 0 } plate &&
                    plate.Definition[3] + plate[ObjectData.Graphic] == 112 && plateIcons.Add(diner.Id))
                    Assert.Equal(FoodIcon(world, plate.ProductArt, false), Icons(server, diner).First());
            foreach (var food in world.WalkOrder.Where(o => o.ProductArt > 0))
            {
                var group = food.Definition[3] + food[ObjectData.Graphic];
                if (food.ProductArt == art) graphics.Add(group);
                if (appliance != null && cook.CurrentActionRecord?.Owner == food)
                {
                    bool open = oven == Brick ? appliance.DynamicSpriteFlags[3] != 0 : appliance[ObjectData.Graphic] == 4;
                    if (open && cook.AnimationPlayback?.Clip.Name is "a2o-bakersoven-mixbake" or "a2o-toasteroven-putfood")
                        opened = true;
                    if (oven == Toaster && food[ObjectData.ContainerId] == appliance.Id && !open)
                    {
                        Assert.Equal(servings == 0 ? 135 : 241, group);
                        insideOven = true;
                    }
                    if (oven == Brick && SimulationWorld.LoadingBakingTin(cook))
                    {
                        Assert.Equal(0, appliance.DynamicSpriteFlags[4]);
                        Assert.Equal(cook.Slots[1], food.StackObjectKey);
                        if (open)
                        {
                            Assert.Equal(0, food[ObjectData.Hidden]);
                            Assert.Equal(servings == 0 ? 111 : 204, group);
                            if (SimulationWorld.BakingTinOnRack(cook)) insideOven = true;
                            else loadedTin = true;
                        }
                        else if (insideOven && food[ObjectData.Hidden] != 0) closedOverTin = true;
                    }
                    if (open && cook.AnimationPlayback?.Clip.Name is "a2o-bakersoven-getfood-good" or "a2o-toasteroven-getfood" &&
                        cook.Slots[1] == food.StackObjectKey)
                    {
                        if (oven == Brick) Assert.Equal(servings == 0 ? 134 : 240, group);
                        Assert.Equal(0, food[ObjectData.Hidden]);
                        if (SimulationWorld.BakingTinOnRack(cook)) brownedOnRack = true;
                        else retrieved = true;
                    }
                }
                if (group == 226) dishes.Add(food.ProductArt);
                if (group == 112) plates.Add(food.Id);
            }
            if (!called && servings > 0 && dishes.Count == servings && cook.CurrentActionRecord?.Owner == null)
            {
                var platter = world.WalkOrder.First(o => o.ProductArt == art && o.Definition[3] + o[ObjectData.Graphic] == 226);
                Assert.Contains("family", Entries(server, platter.Id));
                Run(server, "interact", new { objectID = platter.Id, plugin = "local.supper", entry = "family" });
                called = true;
            }
            if (called)
            {
                var diners = people.Count(p => p[PersonData.Sitting] != 0 && p.CurrentActionRecord?.Owner is { ProductArt: > 0 });
                eatingTogether = Math.Max(diners, eatingTogether);
            }
            if (graphics.Contains(114) && (servings == 0 || speakers.Count == people.Length)) break;
        }
        Assert.Contains("a2o-counter-foodprep", seen);
        Assert.Equal(oven == 0, seen.Contains("a2o-stove-cook"));
        Assert.Equal(oven == Brick, seen.Contains("a2o-bakersoven-mixbake"));
        Assert.Equal(oven == Brick, seen.Contains("a2o-bakersoven-getfood-good"));
        Assert.Equal(oven == Toaster, seen.Contains("a2o-toasteroven-putfood"));
        Assert.Equal(oven == Toaster, seen.Contains("a2o-toasteroven-getfood"));
        Assert.Equal(oven != 0, opened);
        Assert.Equal(oven != 0, retrieved);
        if (oven == Brick)
        {
            Assert.True(loadedTin);
            Assert.True(insideOven);
            Assert.True(closedOverTin);
            Assert.True(brownedOnRack);
            Assert.DoesNotContain(utensils, u => u.Look is "bakersoven-bowl-lh" or "bakersoven-spoon");
            Assert.Equal(1, appliance!.DynamicSpriteFlags[1]);
            Assert.Equal(0, appliance.DynamicSpriteFlags[2]);
            Assert.Equal(0, appliance.DynamicSpriteFlags[3]);
            Assert.All(appliance.Attributes.Take(3), n => Assert.Equal(0, n));
            Assert.Contains(servings == 0 ? 111 : 204, graphics);
        }
        if (oven == Toaster)
        {
            Assert.True(insideOven);
            Assert.Equal(0, appliance![ObjectData.Graphic]);
            Assert.Contains(servings == 0 ? 135 : 241, graphics);
        }
        Assert.Equal(2, stages.Count);
        Assert.Equal(servings == 0 ? 1 : people.Length, plateIcons.Count);
        if (servings == 0)
        {
            bool batter = order is "cook-shortcake" or "cook-pancakes" or "cook-chocolate" or "cook-crepes";
            Assert.Contains(("a2o-counter-foodprep", batter ? "suit-spoon" : "suit-knife"), utensils);
            if (order is "cook-pancakes" or "cook-crepes" or "cook-salmon")
                Assert.Contains(("a2o-stove-cook", "suit-spatula-left"), utensils);
            if (order is "cook-chili" or "cook-risotto")
            {
                Assert.Contains(utensils, u => u.Clip.StartsWith("a2o-sit-scoot-") && u.Look == "suit-spoon");
                Assert.DoesNotContain(utensils, u => u.Look is "suit-fork" or "suit-butterknife");
            }
        }
        Assert.Equal(servings, dishes.Count);
        Assert.Contains(112, graphics);
        Assert.Contains(113, graphics);
        Assert.Contains(114, graphics);
        Assert.True(cook.Motives[(int)Motive.Hunger] > -60);
        if (servings == 0) return;
        Assert.True(called);
        Assert.Equal(people.Length, plates.Count);
        Assert.Equal(people.Length, eatingTogether);
        Assert.Equal(people.Length, speakers.Count);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void SixSeparateOrdersShareOneTableAndLeaveRoomForPlates(bool save)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: Supper(profile));
        var world = server.World!;
        var host = Host(server, aging: false);
        var family = world.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.FamilyNumber] > 0).ToArray();
        var cook = family.Where(p => !PersonAgeCategory.IsChild(p)).Skip(1).First();
        var fridge = world.WalkOrder.First(o => o.TypeRecord?.Key == 0x675c18af);
        var dialogs = new List<string>();
        host.Tick(0);
        Answer(server, world, dialogs);
        Run(server, "selectSim", new { objectID = cook.Id });
        cook[PersonData.CookingHouseBrokenSkill] = 1000;
        world.Clock.Restore(8, 0, 0);
        world[SimulationGlobal.Hour] = 8;
        world[SimulationGlobal.Minute] = 0;
        world[SimulationGlobal.FreeWill] = 0;
        foreach (var person in family) person.Motives[(int)Motive.Hunger] = -60;
        if (!save) Install(server, Brick);
        var selection = save ?
            new[] { "salmon", "chili", "pasta", "risotto", "pancakes", "chili" } :
            new[] { "pasta", "turkey", "salmon", "chocolate", "pancakes", "lobster" };
        uint[] expected = save ?
            [0xea4d0007, 0xea4d0001, 0xea4d0002, 0xea4d0008, 0xea4d0006, 0xea4d0001] :
            [0xea4d0002, 0xea4d0003, 0xea4d0007, 0xea4d0004, 0xea4d0006, 0xea4d000a];
        foreach (var name in selection)
            Run(server, "interact", new { objectID = fridge.Id, plugin = "local.supper", entry = "serve-" + name });
        Assert.Equal(expected.Select(art => FoodIcon(world, art, true)), Icons(server, cook));
        int tick = 0;
        void Step()
        {
            server.BatchRun(1);
            Answer(server, world, dialogs);
            host.Tick(++tick);
        }
        do Step(); while (tick < 18000 && (cook.CurrentActionRecord?.Owner != null || cook.ActionQueueCurrent != cook.ActionQueueEnd || tick < 100));
        var platters = world.WalkOrder.Where(o => o.TypeRecord?.Key == 0x15866694 && o.ProductArt > 0).ToArray();
        Assert.Equal(expected.Order(), platters.Select(o => o.ProductArt).Order());
        var surfaces = platters.Select(o => world.ObjectById(o[ObjectData.ContainerId])!).ToArray();
        Assert.Equal(6, surfaces.Distinct().Count());
        var table = world.MultiTileMembers(surfaces[0]);
        Assert.All(surfaces, surface => Assert.Contains(surface, table));
        var positions = new List<Vector3>();
        foreach (var surface in surfaces)
        {
            Assert.True(surface[ObjectData.EatingSurfaceValue] > 0);
            var center = new Vector3(surface.Position.X / 16f, surface.Position.Y / 16f, .8f);
            var position = SimsSimulation.SceneExporter.PlatterPosition(world, surface, center);
            Assert.Equal(center.Z, position.Z);
            Assert.All(positions, other => Assert.True(Vector3.Distance(position, other) >= .55f));
            positions.Add(position);
        }
        Assert.All(platters, food =>
        {
            Assert.Equal(1, food[ObjectData.SlotNumber]);
            Assert.Equal(6, food.Attributes[2]);
            Assert.Contains("family", Entries(server, food.Id));
        });
        if (save)
        {
            Run(server, "save", new { slot = "recipes", lot = true });
            Run(server, "closeLot", new { save = false });
            Run(server, "load", new { slot = "recipes" });
            Assert.All(platters, food =>
            {
                var restored = server.World!.ObjectById(food.Id)!;
                Assert.Equal(food.ProductArt, restored.ProductArt);
                Assert.Equal(food[ObjectData.ContainerId], restored[ObjectData.ContainerId]);
                Assert.Contains("family", Entries(server, food.Id));
            });
            return;
        }
        var voices = new HashSet<short>();
        world.AnimationSound += (id, cue) =>
        {
            if (cue.Cue.StartsWith("vox_converse_")) voices.Add(id);
        };
        var chosen = platters.Single(o => o.ProductArt == expected[1]);
        Run(server, "interact", new { objectID = chosen.Id, plugin = "local.supper", entry = "family" });
        var gathered = false;
        var portions = new HashSet<short>();
        var recipes = new HashSet<uint>();
        var stop = tick + 3000;
        while (tick < stop)
        {
            Step();
            var seated = 0;
            foreach (var person in family)
            {
                if (person[PersonData.Sitting] == 0 || person.CurrentActionRecord?.Owner is not { ProductArt: > 0 } portion ||
                    unchecked((uint)(portion.TypeRecord?.Key ?? 0)) != 0xbf62f653) continue;
                if (portion[ObjectData.SlotNumber] > 1 && table.Contains(world.ObjectById(portion[ObjectData.ContainerId])!))
                {
                    seated++;
                    recipes.Add(portion.ProductArt);
                    portions.Add(portion.Id);
                }
            }
            gathered |= seated == family.Length;
            if (gathered && voices.Count == family.Length && family.All(p => p.Motives[(int)Motive.Hunger] > -60)) break;
        }
        Assert.True(gathered);
        Assert.Equal(family.Length, portions.Count);
        Assert.Equal(family.Length, recipes.Count);
        Assert.Equal(family.Length, voices.Count);
        Assert.All(family, p => Assert.True(p.Motives[(int)Motive.Hunger] > -60));
        Assert.Equal(36 - family.Length, platters.Sum(p => p.Attributes[2]));
    }
}
