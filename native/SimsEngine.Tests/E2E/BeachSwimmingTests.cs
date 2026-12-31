using System.Numerics;
using System.Text.Json;
using SimsEngine.Simulation;
using SimsSimulation;
using static SimsEngine.Simulation.BeachSwim;

namespace SimsEngine.Tests.E2E;

internal sealed class BeachVisit : IDisposable
{
    private readonly IsolatedProfileScope profile;
    private readonly List<string> dialogs = [];
    internal readonly string Game;
    internal readonly ServerSession Server;
    internal SimulationWorld World => Server.World!;
    internal int Tick { get; private set; }
    internal int Family { get; }
    internal XPerson Visitor(bool child = false) => World.WalkOrder.OfType<XPerson>().First(p =>
        p[PersonData.FamilyNumber] == Family && p.TypeRecord != null && PersonAgeCategory.IsChild(p) == child);

    internal BeachVisit(short lot = 47)
    {
        Game = E2EHarness.RequireGameDir(5, lot);
        profile = E2EHarness.CreateIsolatedProfile(Game, 5, lot);
        Server = E2EHarness.StartServer(profile, 5);
        var sim = World.WalkOrder.OfType<XPerson>().First(p => p[PersonData.FamilyNumber] > 0 && p.TypeRecord != null);
        Family = sim[PersonData.FamilyNumber];
        World.RunGenericSimsCall11Native(sim, lot, 10, 0, 1);
        Server.BatchRun(1);
        Server.DrainEvents();
        Assert.Equal(lot, World.ActiveLotNumber);
        Request("freeWill", new { enabled = false });
        for (int i = 0; i < 80; i++)
        {
            Server.BatchRun(10);
            GenerationsE2ETests.Answer(Server, World, dialogs);
        }
    }

    internal JsonElement Request(string operation, object args)
    {
        var response = Server.HandleJson(operation, args);
        Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        return response.GetProperty("result");
    }

    internal JsonElement[] Menu(XPerson person, int x, int y)
    {
        Request("selectSim", new { objectID = person.Id });
        return Request("groundMenu", new { x = x * 16 + 8, y = y * 16 + 8, level = 1 }).EnumerateArray().ToArray();
    }

    internal void Order(XPerson person, int x, int y, string name = "Swim Here")
    {
        var menu = Menu(person, x, y);
        var choice = Assert.Single(menu, c => c.GetProperty("name").GetString() == name);
        Request("groundInteract", new { x = x * 16 + 8, y = y * 16 + 8, level = 1,
            interaction = choice.GetProperty("interaction").GetInt32(), param0 = choice.GetProperty("param0").GetInt32() });
    }

    internal void Step()
    {
        Server.BatchRun(1);
        GenerationsE2ETests.Answer(Server, World, dialogs);
        Tick++;
    }

    internal void Until(XPerson person, Func<bool> done, int limit = 1200)
    {
        for (var i = 0; i < limit; i++)
        {
            if (done()) return;
            Step();
        }
        Assert.Fail($"Lot {World.ActiveLotNumber}, {person.Position}, {person.BeachSwim}, {person.AnimationPlayback?.Clip.Name}, {person.CurrentActionRecord?.ActionText}, errors {string.Join(", ", World.ThreadErrors)}");
    }

    public void Dispose()
    {
        Server.Dispose();
        profile.Dispose();
    }
}

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class BeachSwimmingTests
{
    [Theory]
    [InlineData(28, 40, 16)]
    [InlineData(28, 40, 24)]
    [InlineData(28, 41, 38)]
    [InlineData(29, 40, 25)]
    [InlineData(29, 40, 19)]
    [InlineData(46, 26, 37)]
    [InlineData(46, 27, 37)]
    [InlineData(47, 40, 25)]
    [InlineData(47, 26, 40)]
    [InlineData(47, 40, 40)]
    public void SwimFromSandAndBack(short lot, int x, int y)
    {
        using var visit = new BeachVisit(lot);
        var sim = visit.Visitor();
        var outfit = sim[PersonData.CurrentOutfit];
        if (lot == 28 && y == 16)
        {
            Assert.DoesNotContain(visit.Menu(sim, x, y), c => c.GetProperty("name").GetString() is "Wade" or "Swim Here");
            x = 38;
        }
        visit.Order(sim, x, y);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.WadeOut);
        var shore = sim.BeachSwim!.Route.Shore;
        Assert.False(BeachRoute.IsSea(visit.World, shore));
        Assert.Equal(2, sim[PersonData.CurrentOutfit]);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.SwimOut);
        Assert.True(BeachRoute.IsSea(visit.World, sim.Position));
        Assert.True(sim.AnimatorPoolTile);
        Assert.Equal(1, sim[PersonData.IsSwimming]);
        Assert.Contains("pool-swim-loop", sim.AnimationPlayback!.Clip.Name);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.Float);
        if (lot == 46 && x == 27)
        {
            Assert.Contains(visit.World.ObjectsAtTile(27, 34, 1), o => o.TypeRecord?.Name?.Contains("Shrub") == true);
            Assert.Equal(26, shore.X >> 4);
        }
        Assert.Equal(new ObjectPosition(x * 16 + 8, y * 16 + 8, 1), sim.Position);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.SwimBack);
        visit.Until(sim, () => sim.BeachSwim == null && sim.CurrentActionRecord?.Owner == null);
        Assert.Equal(shore, sim.Position);
        Assert.Equal(outfit, sim[PersonData.CurrentOutfit]);
        Assert.Equal(0, sim[PersonData.IsSwimming]);
        Assert.False(sim.AnimatorPoolTile);
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void OfferWaterActivitiesOnlyOnTheBeach()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        string[] Names(int x, int y) => visit.Menu(sim, x, y).Select(c => c.GetProperty("name").GetString()!).ToArray();
        Assert.Contains("Go Here", Names(36, 25));
        Assert.Equal(["Wade", "Swim Here"], Names(37, 25));
        Assert.Equal(["Swim Here"], Names(40, 25));
        Assert.True(visit.World.IsPoolTile(new(21 * 16 + 8, 10 * 16 + 8, 1)));
        Assert.DoesNotContain("Swim Here", Names(21, 10));
        Assert.Empty(Names(34, 15));
        Assert.Equal(["Wade", "Swim Here"], Names(34, 19));
        Assert.False(BeachRoute.IsSea(visit.World, new(40 * 16 + 8, 25 * 16 + 8, 2)));
        var child = visit.Visitor(true);
        child.Youth = YouthStage.Toddler;
        Assert.Empty(visit.Menu(child, 40, 25));
        visit.Order(sim, 40, 25);
        var target = sim.ActionQueue[sim.ActionQueueCurrent & 7].Owner!;
        Assert.Contains(InteractionMenus.Read(visit.World, sim, target), BeachSwim.IsChoice);
        sim[PersonData.IsGhost] = 1;
        Assert.Empty(InteractionMenus.Read(visit.World, sim, target));
    }

    [Theory]
    [InlineData(29, 37, 13)]
    [InlineData(48, 25, 24)]
    public void OrdinaryWaterStaysSeparate(short lot, int x, int y)
    {
        using var visit = new BeachVisit(lot);
        var point = new ObjectPosition(x * 16 + 8, y * 16 + 8, 1);
        Assert.True(visit.World.HasPlacementEligibilityAt(x, y, 1) || visit.World.IsPoolTile(point));
        Assert.False(BeachRoute.IsSea(visit.World, point));
        Assert.DoesNotContain(visit.Menu(visit.Visitor(), x, y),
            c => c.GetProperty("name").GetString() is "Wade" or "Swim Here");
    }

    [Fact]
    public void WadeBesideTheFishingPier()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        visit.Order(sim, 34, 19, "Wade");
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.Float);
        Assert.Equal(34, sim.Position.X >> 4);
        Assert.Equal(19, sim.Position.Y >> 4);
        Assert.Equal(0, sim[PersonData.IsSwimming]);
        visit.Until(sim, () => sim.BeachSwim == null);
        Assert.False(BeachRoute.IsSea(visit.World, sim.Position));
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void TwoSwimmersChooseSeparateRoutesAndCanGoElsewhereAfterwards()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        var child = visit.Visitor(true);
        child[PersonData.CurrentOutfit] = 2;
        sim[Motive.Fun] = 0;
        visit.Order(sim, 40, 25);
        visit.Order(child, 40, 25);
        visit.Until(sim, () => sim.BeachSwim != null && child.BeachSwim != null);
        var shore = sim.BeachSwim!.Route.Shore;
        var other = child.BeachSwim!.Route.Shore;
        Assert.NotEqual(shore, other);
        var childSwam = false;
        var adultSwam = false;
        visit.Until(sim, () =>
        {
            if (child.BeachSwim?.Stage == Phase.SwimOut)
            {
                Assert.Equal("c2o-pool-swim-loop", child.AnimationPlayback?.Clip.Name);
                childSwam = true;
            }
            adultSwam |= sim.BeachSwim?.Stage == Phase.SwimOut;
            Assert.NotEqual(sim.Position, child.Position);
            return sim.BeachSwim == null && child.BeachSwim == null &&
                sim.CurrentActionRecord?.Owner == null && child.CurrentActionRecord?.Owner == null;
        }, 1800);
        Assert.True(childSwam && adultSwam);
        Assert.Equal(shore, sim.Position);
        Assert.Equal(other, child.Position);
        Assert.Equal(2, child[PersonData.CurrentOutfit]);
        Assert.True(sim[Motive.Fun] > 4);
        visit.Order(sim, 35, 25, "Go Here");
        visit.Until(sim, () => sim.Position == new ObjectPosition(35 * 16 + 8, 25 * 16 + 8, 1));
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Theory]
    [InlineData(Phase.Approach)]
    [InlineData(Phase.Change)]
    [InlineData(Phase.WadeOut)]
    [InlineData(Phase.PushOff)]
    [InlineData(Phase.Float)]
    public void CancelAndContinueToDryLand(Phase stage)
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        var outfit = sim[PersonData.CurrentOutfit];
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim?.Stage == stage);
        for (int i = 0; i < 15; i++) visit.Step();
        var previous = sim.Position;
        visit.Request("cancelAction", new { objectID = sim.Id, token = $"native-{sim.Id}-{sim.CurrentActionRecord!.Sequence}" });
        Assert.Equal(previous, sim.Position);
        visit.Order(sim, 35, 25, "Go Here");
        visit.Until(sim, () =>
        {
            var next = sim.Position;
            if (stage == Phase.Approach) Assert.False(BeachRoute.IsSea(visit.World, next));
            if (BeachRoute.IsSea(visit.World, previous) || BeachRoute.IsSea(visit.World, next))
                Assert.InRange(Math.Abs(next.X - previous.X) + Math.Abs(next.Y - previous.Y), 0, 1);
            previous = next;
            return sim.BeachSwim == null && sim.Position == new ObjectPosition(35 * 16 + 8, 25 * 16 + 8, 1);
        });
        Assert.Equal(outfit, sim[PersonData.CurrentOutfit]);
        Assert.Equal(0, sim[PersonData.IsSwimming]);
        Assert.False(sim.AnimatorPoolTile);
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void TravelHomeWhileInTheWater()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        int key = sim.TypeRecord!.Key;
        var outfit = sim[PersonData.CurrentOutfit];
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.SwimOut);
        visit.World.PendingLotSwitch = new SimulationWorld.LotSwitchRequest(-1, key, sim[PersonData.FamilyNumber]);
        visit.Step();
        visit.Server.DrainEvents();
        Assert.Equal(5, visit.World.ActiveLotNumber);
        sim = visit.World.WalkOrder.OfType<XPerson>().First(p => p.TypeRecord?.Key == key);
        Assert.Null(sim.BeachSwim);
        Assert.Equal(outfit, sim[PersonData.CurrentOutfit]);
        Assert.Equal(0, sim[PersonData.IsSwimming]);
        Assert.False(sim.AnimatorPoolTile);
    }

    [Fact]
    public void WadeBesideAReturnedSwimmer()
    {
        using var visit = new BeachVisit();
        var adult = visit.Visitor();
        var child = visit.Visitor(true);
        visit.Order(adult, 40, 25);
        visit.Until(adult, () => adult.BeachSwim?.Stage == Phase.SwimOut);
        visit.Until(adult, () => adult.BeachSwim == null && adult.CurrentActionRecord?.Owner == null);
        Assert.Equal(new ObjectPosition(36 * 16 + 8, 25 * 16 + 8, 1), adult.Position);
        visit.Order(child, 37, 26, "Wade");
        visit.Until(child, () => child.BeachSwim != null);
        var route = child.BeachSwim!.Route;
        visit.Until(child, () => child.BeachSwim?.Stage == Phase.Float);
        Assert.True(BeachRoute.IsSea(visit.World, child.Position));
        visit.Until(child, () => child.BeachSwim == null && child.CurrentActionRecord?.Owner == null);
        Assert.Equal(route.Shore, child.Position);
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void FindAnotherWayInIfTheShoreFillsUp()
    {
        using var visit = new BeachVisit();
        var swimmer = visit.Visitor();
        var child = visit.Visitor(true);
        visit.Order(swimmer, 40, 25);
        visit.Until(swimmer, () => swimmer.BeachSwim != null && swimmer.Position.X >= 28 * 16);
        var first = swimmer.BeachSwim!.Route.Shore;
        visit.World.SetObjectPosition(child, first);
        visit.Request("selectSim", new { objectID = child.Id });
        Assert.False(visit.World.CanPlaceObject(swimmer, first));
        visit.Until(swimmer, () => swimmer.BeachSwim?.Stage != Phase.Approach);
        Assert.Equal(first, child.Position);
        Assert.NotNull(swimmer.BeachSwim);
        var clear = swimmer.BeachSwim!.Route.Shore;
        Assert.NotEqual(first, clear);
        visit.Until(swimmer, () => swimmer.BeachSwim?.Stage == Phase.Float);
        Assert.Equal(new ObjectPosition(40 * 16 + 8, 25 * 16 + 8, 1), swimmer.Position);
        visit.Until(swimmer, () => swimmer.BeachSwim == null && swimmer.CurrentActionRecord?.Owner == null);
        Assert.Equal(clear, swimmer.Position);
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void WalkToTheShoreWithoutSnappingToTheMarker()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim != null && sim.Position.X >= 34 * 16);
        float step = LargestFrameStep(visit, sim, () => sim.BeachSwim?.Stage == Phase.Approach);
        Assert.Equal(Phase.Change, sim.BeachSwim?.Stage);
        Assert.InRange(step, .01f, .11f);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void StartAndFinishAStrokeWithoutJumping(bool child)
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor(child);
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim is { Stage: Phase.WadeOut, Distance: > 1.5f });
        float step = LargestFrameStep(visit, sim, () => sim.BeachSwim is { Distance: > 1.5f });
        Assert.Equal(Phase.WadeBack, sim.BeachSwim?.Stage);
        Assert.InRange(step, .01f, .075f);
    }

    private static float LargestFrameStep(BeachVisit visit, XPerson sim, Func<bool> playing,
        Action<IReadOnlyList<Character.BonePose>, Matrix4x4>? sample = null)
    {
        var geometry = AvatarSceneGeometry.For(visit.Game, visit.World.ObjectRegistry!);
        Vector3? last = null;
        int start = visit.Tick, frame = 0;
        float largest = 0;
        while (playing() && frame < 1000)
        {
            float elapsed = (visit.Tick - start) * .042f;
            while (frame < (elapsed + .042f) * 30 - .0001f)
            {
                float alpha = Math.Clamp((frame++ / 30f - elapsed) / .042f, 0, 1);
                if (sample != null) geometry.Posed = (_, _, pose, root) => sample(pose, root);
                geometry.Build(sim, 1, 0, (_, _) => 0, new(0, 128, 128),
                    updates: visit.Tick, worldSpace: true, subTickAlpha: alpha);
                geometry.Posed = null;
                var hip = geometry.PelvisPosition(sim)!.Value;
                if (last is { } previous) largest = Math.Max(largest, (hip - previous).Length());
                last = hip;
            }
            if (sample != null)
                foreach (float secondView in new[] { 0, .5f, .999f })
                    geometry.Build(sim, 1, 0, (_, _) => 0, new(1, 128, 128), updates: visit.Tick,
                        worldSpace: true, subTickAlpha: secondView);
            visit.Step();
        }
        return largest;
    }

    [Theory]
    [InlineData(false, false)]
    [InlineData(true, false)]
    [InlineData(false, true)]
    [InlineData(true, true)]
    public void KeepPlantedFeetOnTheSand(bool child, bool wade)
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor(child);
        visit.Order(sim, wade ? 37 : 40, 25, wade ? "Wade" : "Swim Here");
        var plants = new Dictionary<string, Vector2>();
        float approach = 0, landing = 0;
        int contacts = 0;
        void CheckFeet(IReadOnlyList<Character.BonePose> pose, Matrix4x4 root)
        {
            Vector3 Joint(string name) => Vector3.Transform(pose.First(b => b.Name == name).WorldTranslation, root);
            foreach (var side in new[] { "L", "R" })
            {
                var toe = Joint(side + "_TOE02");
                var ankle = Joint(side + "_FOOT");
                if (toe.Y > .012f || ankle.Y > (child ? .095f : .125f))
                {
                    plants.Remove(side);
                    continue;
                }
                var point = new Vector2(toe.X, toe.Z);
                if (plants.TryAdd(side, point)) continue;
                contacts++;
                var travel = Vector2.Distance(point, plants[side]);
                if (sim.BeachSwim?.Stage == Phase.Approach) approach = Math.Max(approach, travel);
                else landing = Math.Max(landing, travel);
            }
        }
        visit.Until(sim, () => sim.BeachSwim != null && sim.Position.X >= 34 * 16);
        LargestFrameStep(visit, sim, () => sim.BeachSwim?.Stage == Phase.Approach && sim.AnimatorControlState is 9 or 3, CheckFeet);
        plants.Clear();
        visit.Until(sim, () => sim.BeachSwim is { Stage: Phase.WadeBack, Distance: < .48f });
        LargestFrameStep(visit, sim, () => sim.BeachSwim?.Stage is Phase.WadeBack ||
            sim.BeachSwim?.Stage == Phase.Dress && sim.AnimationPlayback?.Frame < 6, CheckFeet);
        Assert.True(contacts > 24, $"Only {contacts} contacts");
        Assert.True(approach < .025f && landing < .025f, $"Foot drift on approach {approach:F3} and return {landing:F3}");
    }

    [Fact]
    public void TheSurfaceHidesSubmergedLimbsWithoutDrawingAnExtraEffect()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        var geometry = AvatarSceneGeometry.For(visit.Game, visit.World.ObjectRegistry!);
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.WadeOut);
        var swimwear = geometry.Build(sim, 1, 0, (_, _) => 10, new(0, 128, 128),
            updates: visit.Tick, worldSpace: true).Select(part => part.TextureHash).ToHashSet();
        Assert.NotEmpty(swimwear);
        visit.Until(sim, () => sim.BeachSwim is { Stage: Phase.WadeOut, Distance: > 1 });
        int frames = 0;
        while (sim.BeachSwim is { Distance: > 1 } && frames++ < 700)
        {
            var mesh = geometry.Build(sim, 1, 0, (_, _) => 10, new(0, 128, 128),
                updates: visit.Tick, worldSpace: true, subTickAlpha: .5f);
            Assert.All(mesh, part => Assert.Contains(part.TextureHash, swimwear));
            var vertices = mesh.SelectMany(part => part.Vertices).ToArray();
            Assert.InRange(vertices.Min(v => v.Y), .2499f, .251f);
            Assert.InRange(vertices.Max(v => v.Y), .38f, 1.85f);
            visit.Step();
        }
        Assert.InRange(frames, 240, 650);
    }

    [Theory]
    [InlineData(false, false)]
    [InlineData(true, false)]
    [InlineData(true, true)]
    public void WadeSkimsWaterWithOneHand(bool child, bool teen)
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor(child);
        if (teen) sim.Youth = YouthStage.Teen;
        var geometry = AvatarSceneGeometry.For(visit.Game, visit.World.ObjectRegistry!);
        visit.Order(sim, 37, 25, "Wade");
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.Float);
        var at = sim.Position;
        int splashes = 0;
        visit.World.AnimationSound += (id, cue) =>
        {
            if (id == sim.Id && cue.Cue == "footstep_puddle") splashes++;
        };
        var contacts = new List<float>();
        float nearest = float.MaxValue;
        while (sim.BeachSwim?.Stage == Phase.Float)
        {
            geometry.Build(sim, 1, 0, (_, _) => 10, new(0, 128, 128), updates: visit.Tick, worldSpace: true);
            var hand = geometry.HandPosition(sim)!.Value;
            if (hand.X > at.X / 16f + .25f)
            {
                nearest = Math.Min(nearest, hand.Z - .25f);
                if (Math.Abs(hand.Z - .25f) < .055f)
                {
                    contacts.Add(hand.Y);
                    Assert.True(geometry.LeftHandPosition(sim)!.Value.Z > .30f);
                }
            }
            Assert.Equal(at, sim.Position);
            visit.Step();
        }
        Assert.Equal(1, splashes);
        Assert.InRange(nearest, -.04f, .018f);
        Assert.InRange(contacts.Count, 8, 24);
        Assert.InRange(contacts.Max() - contacts.Min(), .15f, .55f);
    }

    [Fact]
    public void LeaveRoomToComeBackAshore()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        var child = visit.Visitor(true);
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.SwimOut);
        var shore = sim.BeachSwim!.Route.Shore;
        var marker = sim.CurrentActionRecord!.Owner!;
        Assert.False(visit.World.CanPlaceObject(child, shore), $"Beach marker {marker[ObjectData.Flags]} at {marker.Position}");
        visit.Until(sim, () => sim.BeachSwim == null && sim.CurrentActionRecord?.Owner == null);
        visit.Order(sim, 35, 25, "Go Here");
        visit.Until(sim, () => sim.Position == new ObjectPosition(35 * 16 + 8, 25 * 16 + 8, 1));
        Assert.DoesNotContain(marker, visit.World.WalkOrder);
        Assert.True(visit.World.CanPlaceObject(child, shore));
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void CancelQueuedSwimLeavesNoMarker()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        visit.Order(sim, 35, 25, "Go Here");
        visit.Order(sim, 40, 25);
        var queued = Assert.Single(sim.ActionQueue, BeachSwim.IsChoice);
        var marker = queued.Owner!;
        visit.Request("cancelAction", new { objectID = sim.Id, token = $"native-{sim.Id}-{queued.Sequence}" });
        visit.Until(sim, () => sim.Position == new ObjectPosition(35 * 16 + 8, 25 * 16 + 8, 1));
        Assert.Null(sim.BeachSwim);
        Assert.DoesNotContain(sim.ActionQueue, BeachSwim.IsChoice);
        Assert.DoesNotContain(marker, visit.World.WalkOrder);
        Assert.Empty(visit.World.ThreadErrors);
    }

    [Fact]
    public void WadeInTheShallows()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor(true);
        visit.Order(sim, 37, 25, "Wade");
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.WadeOut);
        bool inWater = false;
        visit.Until(sim, () =>
        {
            Assert.False(sim.AnimatorPoolTile);
            inWater |= BeachRoute.IsSea(visit.World, sim.Position);
            return sim.BeachSwim == null;
        });
        Assert.True(inWater);
        Assert.False(BeachRoute.IsSea(visit.World, sim.Position));
    }

    [Fact]
    public void ResumeOffshoreAndCancel()
    {
        using var visit = new BeachVisit();
        var sim = visit.Visitor();
        var outfit = sim[PersonData.CurrentOutfit];
        visit.Order(sim, 40, 25);
        visit.Until(sim, () => sim.BeachSwim is { Stage: Phase.SwimOut, Distance: > 3 });
        var at = sim.Position;
        visit.Request("save", new { slot = "tide", lot = true });
        visit.Request("load", new { slot = "tide" });
        sim = visit.Visitor();
        Assert.Equal(at, sim.Position);
        Assert.Equal(Phase.SwimOut, sim.BeachSwim?.Stage);
        Assert.Equal("Swim Here", sim.CurrentActionRecord?.ActionText);
        var shore = sim.BeachSwim!.Route.Shore;
        visit.Request("selectSim", new { objectID = sim.Id });
        visit.Request("cancelAction", new { objectID = sim.Id, token = $"native-{sim.Id}-{sim.CurrentActionRecord!.Sequence}" });
        Assert.Equal(at, sim.Position);
        visit.Until(sim, () => sim.BeachSwim?.Stage == Phase.SwimBack);
        visit.Until(sim, () => sim.BeachSwim == null && sim.CurrentActionRecord?.Owner == null);
        Assert.Equal(shore, sim.Position);
        Assert.Equal(outfit, sim[PersonData.CurrentOutfit]);
        Assert.False(sim.AnimatorPoolTile);
        Assert.Empty(visit.World.ThreadErrors);
    }
}
