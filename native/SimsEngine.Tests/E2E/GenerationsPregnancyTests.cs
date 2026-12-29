using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Simulation;
using SimsSimulation;
using Xunit;

namespace SimsEngine.Tests.E2E;

public sealed partial class GenerationsE2ETests
{
    private sealed class PregnancyHome
    {
        private readonly ServerSession server;
        private readonly SimsSimulation.PluginHost host;
        private readonly List<string> dialogs = [];
        internal readonly SimulationWorld World;
        internal readonly XPerson Mother, Father;
        internal readonly XObject Bed;
        internal readonly List<string> Cues = [];
        internal readonly HashSet<string> Performances = [];
        internal readonly List<int> Changes = [];
        internal bool SawPacifier;
        internal int Tick;
        internal int Minutes => World.Clock.Day * 1440 + World.Clock.Hour * 60 + World.Clock.Minute;
        internal XObject[] Babies => World.WalkOrder.Where(item => item.TypeRecord?.Key == unchecked((int)0xc5f45aa3)).ToArray();

        internal PregnancyHome(ServerSession server)
        {
            this.server = server;
            World = server.World!;
            host = Host(server);
            Answer(server, World, dialogs);
            host.Tick(0);
            XPerson Adult(int gender) => World.WalkOrder.OfType<XPerson>().First(p => p[PersonData.FamilyNumber] > 0 &&
                p[PersonData.PersonAge] >= 18 && p[PersonData.Gender] == gender);
            Mother = Adult(1);
            Father = Adult(0);
            Bed = World.WalkOrder.First(item => item[ObjectData.Category] == 4 && item.Attributes is [_, 1, 0, ..]);
            server.HandleJson("freeWill", new { enabled = false });
            server.HandleJson("speed", new { value = 1 });
            server.HandleJson("selectSim", new { objectID = Mother.Id });
            World.AnimationSound += (id, sound) => { if (id == Mother.Id && sound.Resource == "sound") Cues.Add(sound.Cue); };
        }

        internal bool Offered(XObject target) =>
            server.HandleJson("menu", new { objectID = target.Id }).GetProperty("result").EnumerateArray()
                .Any(item => item.TryGetProperty("entry", out var key) && key.GetString() == $"try-baby-{Father.Id}");

        internal void Order(bool onBed = false)
        {
            InLove(World, Mother, Father);
            InLove(World, Father, Mother);
            XObject target = onBed ? Bed : Father;
            Assert.True(Offered(target));
            var answer = server.HandleJson("interact", new { objectID = target.Id, plugin = "local.generations", entry = $"try-baby-{Father.Id}" });
            Assert.True(answer.GetProperty("ok").GetBoolean(), answer.ToString());
            Assert.NotNull(Mother.BedVisit);
            Assert.Same(Mother.BedVisit, Father.BedVisit);
        }

        internal void Step(int ticks = 15, uint roll = 1)
        {
            foreach (var sim in new[] { Mother, Father })
                foreach (var need in new[] { 5, 6, 7, 8, 9, 14, 15 }) sim.Motives[need] = 60;
            server.BatchRun(ticks);
            foreach (var dialog in World.DialogRecords.Where(d => d.Visible && d.Blocking && d.State < 2).ToArray())
            {
                var name = dialog.Owner == Babies.FirstOrDefault() ? "Alexander" : "Robin";
                server.HandleJson("dialogResponse", new { token = dialog.Token, code = (byte)0, text = name });
            }
            if (World.CompletedVisits.Count > 0) World.RandomState = roll;
            var stage = Mother.MaternityStage;
            host.Tick(Tick += ticks);
            SawPacifier |= Headline(Mother) == PacifierIcon.Id || Headline(Father) == PacifierIcon.Id;
            if (Mother.MaternityStage != stage) Changes.Add(Minutes);
            if (Mother.MaternityAction != null) Performances.Add(Mother.AnimationPlayback!.Clip.Name);
        }

        internal void FinishVisit(uint roll = 1)
        {
            for (var i = 0; i < 250 && (Mother.BedVisit != null || Father.BedVisit != null); i++)
            {
                Step(15, roll);
                Assert.NotEqual("a2o-tantrum", Mother.AnimationPlayback?.Clip.Name);
                Assert.NotEqual("a2o-tantrum", Father.AnimationPlayback?.Clip.Name);
            }
            Assert.Null(Mother.BedVisit);
            Assert.Null(Father.BedVisit);
            Assert.Equal(0, Mother[ObjectData.ContainerId]);
            Assert.Equal(0, Father[ObjectData.ContainerId]);
            Assert.Empty(Babies);
        }

        internal string[] PlayedSounds() => server.AllEvents.Concat(server.DrainEvents())
            .Where(e => e.TryGetProperty("command", out var command) && command.GetString() == "play" &&
                e.TryGetProperty("file", out var file) && !string.IsNullOrEmpty(file.GetString()))
            .Select(e => e.GetProperty("cue").GetString()!).ToArray();

        internal void Skip(int minutes)
        {
            var next = Minutes + minutes;
            World.Clock.RestoreProgress(World.Clock.Ticks, next / 1440);
            World.Clock.Restore(next / 60 % 24, next % 60, 0);
            host.Tick(Tick += 15);
        }

        internal void Until(Func<bool> done, int limit = 1200)
        {
            for (var i = 0; i < limit && !done(); i += 15) Step();
            Assert.True(done(), $"Stage {Mother.MaternityStage}, {Mother.AnimationPlayback?.Clip.Name}, {Mother.CurrentActionRecord?.Owner?.Id}, {Babies.Length} babies");
        }
    }

    private static int Headline(XPerson sim)
    {
        var slot = sim.RuntimeSlots[0];
        return slot.ReadWord(0x10) > 0 && slot.ReadWord(0x2c) == 0 && slot.ReadWord(0x38) != 0 ? slot.ReadWord(0x14) : 0;
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public void PregnancyRequiresACompleteVisitAndSuccessfulRoll(bool cancel)
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        home.Order(onBed: true);
        Assert.False(home.Offered(home.Father));
        if (cancel)
        {
            home.Until(() => home.Mother.AnimationPlayback?.Clip.Name.Contains("makelove-loop") == true);
            Assert.Contains("makelove-loop", home.Father.AnimationPlayback!.Clip.Name);
            Assert.True(home.World.CancelInteractionAction(home.Father, home.Father.CurrentActionRecord!.Sequence));
        }
        home.FinishVisit(cancel ? 1u : 2u);
        Assert.Equal(0, home.Mother.MaternityStage);
        Assert.False(home.SawPacifier);
        Assert.DoesNotContain("vox_baby_coo1", home.PlayedSounds());
        Assert.True(home.Offered(home.Father));
        Assert.Empty(home.World.ThreadErrors);
    }

    [Fact]
    public void PregnancyVisitKeepsBothSimsInsideTheQuiltAndFootboard()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var geometry = AvatarSceneGeometry.For(game, home.World.ObjectRegistry!);
        var root = Matrix4x4.Identity;
        var head = Vector3.Zero;
        var last = new Dictionary<XPerson, Vector3>();
        var sampled = 0;
        var hearts = 0;
        var footboard = 0f;
        var lowest = float.PositiveInfinity;
        var highest = 0f;
        var outer = 0f;
        var seam = 0f;
        var shoulder = 0f;
        var kissFrame = -1f;
        home.World.AnimationSound += (id, sound) =>
        {
            if (sound.Cue == "bed_tuckin_kiss")
                kissFrame = ((XPerson)home.World.ObjectById(id)!).AnimationPlayback!.Frame;
        };
        geometry.Posed = (person, _, bones, matrix) =>
        {
            root = matrix;
            head = Vector3.Transform(bones.First(b => b.Name == "HEAD").WorldTranslation, matrix);
            if (person.AnimationPlayback?.Clip.Name.StartsWith("a2o-bedd-makelove-", StringComparison.Ordinal) == true)
            {
                var name = person.AnimationPlayback.Clip.Name.EndsWith('l') ? "R_ARM1" : "L_ARM1";
                shoulder = Math.Max(shoulder, Vector3.Transform(bones.First(b => b.Name == name).WorldTranslation, matrix).Y);
            }
        };
        Vector3 Draw(XPerson person, bool together)
        {
            var body = geometry.Build(person, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true)[0];
            if (together || sampled > 0) Assert.InRange(Vector3.Distance(last[person], head), 0, .11f);
            last[person] = head;
            if (!together) return head;
            var side = person.AnimationPlayback!.Clip.Name.EndsWith('l') ? 1 : -1;
            var along = Vector3.Normalize(Vector3.TransformNormal(Vector3.UnitX, root)) * side;
            var across = Vector3.Normalize(Vector3.TransformNormal(Vector3.UnitZ, root));
            foreach (var vertex in body.Vertices)
            {
                var point = new Vector3(vertex.X, vertex.Y, vertex.Z) - root.Translation;
                var down = Vector3.Dot(point, along);
                footboard = Math.Max(footboard, down);
                lowest = Math.Min(lowest, point.Y);
                if (down <= .35f) continue;
                highest = Math.Max(highest, point.Y);
                var lateral = Vector3.Dot(point, across);
                outer = Math.Min(outer, lateral);
                seam = Math.Max(seam, lateral);
            }
            return head;
        }
        home.Order(onBed: true);
        for (var tick = 0; tick < 2400; tick++)
        {
            home.Step(1);
            var clip = home.Mother.AnimationPlayback?.Clip.Name;
            if (clip?.StartsWith("a2o-bed", StringComparison.Ordinal) != true) continue;
            var together = clip.StartsWith("a2o-bedd-makelove-", StringComparison.Ordinal);
            if (!together && sampled == 0 && home.Father.AnimationPlayback?.Clip.Name.StartsWith("a2o-bed-getin") != true) continue;
            var mother = Draw(home.Mother, together);
            var father = Draw(home.Father, together);
            if (!together)
            {
                if (sampled > 0) break;
                continue;
            }
            Assert.StartsWith(clip[..^1], home.Father.AnimationPlayback!.Clip.Name);
            Assert.True(Vector3.Distance(mother, father) > .32f);
            if (clip.Contains("makelove-loop"))
            {
                foreach (var sim in new[] { home.Mother, home.Father })
                    Assert.Empty(geometry.Build(sim, 1, 0, (_, _) => 0, new(0, 128, 128)));
                if (Headline(home.Mother) == 504 && Headline(home.Father) == 504)
                {
                    var left = geometry.HeadAttachmentPosition(home.Mother)!.Value;
                    var right = geometry.HeadAttachmentPosition(home.Father)!.Value;
                    Assert.InRange(Vector3.Distance(left, right), .6f, 1);
                    hearts++;
                }
            }
            sampled++;
        }
        geometry.Posed = null;
        Assert.True(sampled > 250);
        Assert.InRange(hearts, 72, 84);
        Assert.InRange(footboard, .6f, .8f);
        Assert.InRange(lowest, .24f, .6f);
        Assert.InRange(highest, .6f, .745f);
        Assert.InRange(outer, -.24f, 0);
        Assert.InRange(seam, 0, .49f);
        Assert.InRange(shoulder, .74f, .82f);
        Assert.InRange(kissFrame, 25f, 35f);
        Assert.Single(home.PlayedSounds(), cue => cue == "bed_tuckin_kiss");
        home.Until(() => home.Mother.MaternityStage == 1, 60);
        Assert.Equal(PacifierIcon.Id, Headline(home.Mother));
        Assert.Equal(PacifierIcon.Id, Headline(home.Father));
        var wrists = 0;
        var cuffs = 0;
        geometry.Posed = (person, _, bones, matrix) =>
        {
            var play = person.AnimationPlayback!;
            float Height(string name) => Vector3.Transform(bones.First(b => b.Name == name).WorldTranslation, matrix).Y;
            if (play.Frame is >= 30 and <= 110)
            {
                Assert.InRange(Height("L_HAND"), .36f, .61f);
                Assert.InRange(Height("R_HAND"), .36f, .61f);
                wrists++;
            }
            if (play.Clip.Name == "a2o-bed-getoutr-normal" && play.Frame is >= 131 and <= 143)
                Assert.InRange(bones.First(b => b.Name == "L_HAND").WorldTranslation.X, 1.77f, 3.4f);
            if (play.Clip.Name == "a2o-bed-getoutl-normal" && play.Frame is >= 201 and <= 215)
            {
                Assert.InRange(Height("L_FOOT"), .35f, .62f);
                cuffs++;
            }
        };
        for (var tick = 0; tick < 180; tick++)
        {
            geometry.Build(home.Mother, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
            geometry.Build(home.Father, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
            home.Step(1);
        }
        geometry.Posed = null;
        Assert.True(wrists >= 100 && cuffs >= 9);
        home.FinishVisit();
        Assert.NotEqual(PacifierIcon.Id, Headline(home.Mother));
        Assert.NotEqual(PacifierIcon.Id, Headline(home.Father));
        Assert.Empty(home.World.ThreadErrors);
    }

    private static void WearFullerDress(SimulationWorld world, XPerson mother)
    {
        var dress = WardrobeSuitService.GetActionList(world, mother, null, 0)!.Entries
            .First(e => e.First.Contains("fafat", StringComparison.OrdinalIgnoreCase));
        var character = mother.SavedCharacter!;
        var parts = character.Parts.ToArray();
        parts[0] = (dress.First, dress.Second);
        mother.PresentationCharacter = character with { Parts = parts };
    }

    [Theory]
    [InlineData(2, "belly-talk", false)]
    [InlineData(2, "belly-rub", false)]
    [InlineData(3, "belly-rub-late", false)]
    [InlineData(3, "belly-talk", true)]
    public void PregnancyBellySocialsRequireShowingAndRouteBothAdults(int stage, string entry, bool cancel)
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var (mother, actor) = (home.Mother, home.Father);
        home.Order();
        home.FinishVisit();
        server.HandleJson("selectSim", new { objectID = actor.Id });
        string[] Menu() => server.HandleJson("menu", new { objectID = mother.Id }).GetProperty("result").EnumerateArray()
            .Where(item => item.TryGetProperty("entry", out var id) && id.GetString()?.StartsWith("belly-", StringComparison.Ordinal) == true)
            .Select(item => item.GetProperty("entry").GetString()!).ToArray();
        Assert.Empty(Menu());
        home.Skip((stage - 1) * 25 * 60);
        home.Until(() => mother.MaternityAction == null && home.Performances.Count > 0);
        Assert.Equal(stage, mother.MaternityStage);
        Assert.Equal(["belly-talk", stage == 3 ? "belly-rub-late" : "belly-rub"], Menu());
        home.Cues.Clear();
        var sounds = new List<string>();
        home.World.PlaySoundEvent = (name, _, _, _) => { sounds.Add(name); return true; };
        home.World.AnimationSound += (id, sound) => { if (id == actor.Id && sound.Resource == "sound") sounds.Add(sound.Cue); };
        var response = server.HandleJson("interact", new { objectID = mother.Id, plugin = "local.generations", entry });
        Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        home.Until(() => actor.CurrentActionRecord?.Owner != null);
        if (cancel)
            Assert.True(home.World.CancelInteractionAction(actor, actor.CurrentActionRecord!.Sequence));
        else
        {
            home.Until(() => actor.AnimationPlayback?.Clip.Name == "a2a-hugger-tent+" + entry &&
                mother.AnimationPlayback?.Clip.Name == "a2a-huggee-tent+" + entry, 2400);
            if (entry != "belly-talk")
            {
                home.Until(() => actor.AnimationPlayback is { } current && current.Frame >= current.Clip.FrameCount * .45f);
                var geometry = AvatarSceneGeometry.For(game, home.World.ObjectRegistry!);
                var hand = Vector3.Zero;
                geometry.Posed = (_, _, bones, _) => hand = bones.First(b => b.Name == "R_HAND").WorldTranslation;
                void Draw() => geometry.Build(actor, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
                var previousOutfit = mother[PersonData.CurrentOutfit];
                mother[PersonData.CurrentOutfit] = 0;
                Draw();
                var original = hand;
                WearFullerDress(home.World, mother);
                Draw();
                Assert.InRange(original.Z - hand.Z, .10f, .22f);
                geometry.Posed = null;
                mother.PresentationCharacter = null;
                mother[PersonData.CurrentOutfit] = previousOutfit;
            }
            var motive = entry == "belly-talk" ? 14 : 6;
            home.Until(() => mother.Motives[motive] > 65);
        }
        home.Until(() => actor.CurrentActionRecord?.Owner == null && mother.CurrentActionRecord?.Owner == null, 1800);
        Assert.DoesNotContain("vox_hug_tent", sounds);
        Assert.Equal(!cancel, home.Cues.Contains("vox_cheeree_laugh"));
        Assert.Equal(!cancel, sounds.Contains(entry == "belly-talk" ? "vox_char_watch_guess" : "vox_braggee_admire"));
        Assert.Empty(home.World.ThreadErrors);
    }

    [Fact]
    public void PregnancyLeavePaysTheParentAndKeepsTheCarpoolAway()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var world = home.World;
        var worker = home.Mother;
        worker[PersonData.JobType] = home.Father[PersonData.JobType];
        worker[PersonData.JobPromotionLevel] = home.Father[PersonData.JobPromotionLevel];
        home.Father[PersonData.JobType] = 0;
        worker.MaternityLeave = true;
        var wage = world.CareerHost!.JobData(worker[PersonData.JobType], worker[PersonData.JobPromotionLevel], 1)!.Value;
        var initial = world.FamilyBudget!.ReadFamilyBudget();
        var performance = worker[PersonData.JobPerformance];
        for (var cycles = 0; cycles < 300 && world.Clock.Hour < 12; cycles++)
        {
            home.Step(60);
            Assert.Equal(0, worker[PersonData.IsPersonAtWorkSchool]);
        }
        Assert.Equal(12, world.Clock.Hour);
        Assert.Equal(performance, worker[PersonData.JobPerformance]);
        Assert.Equal(initial + wage, world.FamilyBudget.ReadFamilyBudget());
    }

    [Fact]
    public void PregnancyNeedsMutualRomanceAndAnAvailableDoubleBed()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var father = home.Father;
        var mother = home.Mother;
        var single = home.World.WalkOrder.First(o => o[ObjectData.Category] == 4 && o.Attributes is [_, 1, -1, ..]);
        Assert.False(home.Offered(single));
        Assert.True(home.Offered(father));
        home.Bed[ObjectData.UseCount] = 1;
        Assert.False(home.Offered(father));
        home.Bed[ObjectData.UseCount] = 0;
        home.Bed.Slots[0] = father.Id;
        Assert.False(home.Offered(father));
        home.Bed.Slots[0] = 0;
        var romance = home.World.Neighbors[father[PersonData.NeighborId]].Relationships;
        romance.Set(mother[PersonData.NeighborId], 1, 0);
        Assert.False(home.Offered(father));
        InLove(home.World, father, mother);
        Assert.True(home.Offered(home.Bed));
        Assert.Empty(HaveBaby(server, home.World, mother, father, [], 12));
        Assert.Empty(home.Babies);
        Assert.Null(mother.BedVisit);
        Assert.Empty(home.World.CompletedVisits);
    }

    [Fact]
    public void PregnancyAcceptsAReplacementDoubleBedUnderAWindow()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        home.Step(75);
        server.HandleJson("speed", new { value = 0 });
        var at = home.Bed.Position;
        var direction = 1 << home.Bed[ObjectData.Direction];
        Assert.True(server.HandleJson("sellObject", new { objectID = home.Bed.Id }).GetProperty("ok").GetBoolean());
        Answer(server, home.World, []);
        var bought = server.HandleJson("buyObject", new { guid = 0x3089d8d2u, x = at.X, y = at.Y, level = 1, direction });
        Assert.True(bought.GetProperty("ok").GetBoolean(), bought.ToString());
        server.HandleJson("speed", new { value = 1 });
        home.Step();
        server.HandleJson("selectSim", new { objectID = home.Mother.Id });
        home.Order();
        home.FinishVisit();
        Assert.Equal(1, home.Mother.MaternityStage);
        Assert.True(home.SawPacifier);
        Assert.Empty(home.World.ThreadErrors);
    }

    [Fact]
    public void PregnancyChangesTheDressAtTheWaistAndRestoresItAfterDelivery()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var geometry = AvatarSceneGeometry.For(game, home.World.ObjectRegistry!);
        var inverse = Matrix4x4.Identity;
        geometry.Posed = (_, _, _, root) => Matrix4x4.Invert(root, out inverse);
        (float Front, int Count, Vector3[] Head, Vector3[] Hands) Shape(int stage)
        {
            home.Mother.MaternityStage = stage;
            var parts = geometry.Build(home.Mother, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true,
                studioPose: skeleton => Pose.BindPose(skeleton));
            Vector3[] Points(int i) => parts[i].Vertices.Select(v => Vector3.Transform(new Vector3(v.X, v.Y, v.Z), inverse)).ToArray();
            var dress = Points(0);
            Assert.All(dress, v => Assert.True(float.IsFinite(v.LengthSquared())));
            return (dress.Where(v => Math.Abs(v.X) < .27f && v.Y is > 2.92f and < 3.78f).Max(v => v.Z),
                dress.Length, Points(parts.Count - 1), [.. Points(1), .. Points(2)]);
        }
        var usual = Shape(0);
        Assert.Equal(usual.Front, Shape(1).Front);
        var first = Shape(2);
        var full = Shape(3);
        Assert.True(first.Count > usual.Count);
        Assert.Equal(first.Count, full.Count);
        Assert.InRange(first.Front - usual.Front, .18f, .43f);
        Assert.InRange(full.Front - first.Front, .18f, .37f);
        Assert.Equal(usual.Head, full.Head);
        Assert.Equal(usual.Hands, full.Hands);
        Assert.Equal(usual.Front, Shape(0).Front);
        geometry.Posed = null;
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    public void PregnancyPajamasStayUnderTheQuiltAndShowTheBumpAgainOnWaking(int side)
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var mother = home.Mother;
        var bed = home.World.MultiTileMembers(home.Bed).Single(part => part.Attributes is [_, 1, var lane, ..] && lane == side);
        var geometry = AvatarSceneGeometry.For(game, home.World.ObjectRegistry!);
        var inverse = Matrix4x4.Identity;
        geometry.Posed = (_, _, _, root) => Matrix4x4.Invert(root, out inverse);
        float Waist(int stage)
        {
            mother.MaternityStage = stage;
            var body = geometry.Build(mother, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true,
                studioPose: skeleton => Pose.BindPose(skeleton))[0];
            return body.Vertices.Select(v => Vector3.Transform(new Vector3(v.X, v.Y, v.Z), inverse))
                .Where(v => Math.Abs(v.X) < .27f && v.Y is > 2.92f and < 3.78f).Max(v => v.Z);
        }
        mother.MaternityStage = 3;
        mother[Motive.Energy] = -50;
        var sleep = server.HandleJson("interact", new { objectID = bed.Id, interaction = 0, param0 = 0 });
        Assert.True(sleep.GetProperty("ok").GetBoolean());
        var dialogs = new List<string>();
        for (var tick = 0; tick < 1800 && mother[Motive.SleepState] >= 0; tick += 5)
        {
            server.BatchRun(5);
            Answer(server, home.World, dialogs);
        }
        Assert.True(mother[Motive.SleepState] < 0);
        Assert.Equal(1, bed[ObjectData.Graphic]);
        var pajamas = Waist(0);
        Assert.Equal(pajamas, Waist(3), 3);
        Assert.True(home.World.CancelInteractionAction(mother, mother.CurrentActionRecord!.Sequence));
        home.Until(() => mother.AnimationPlayback?.Clip.Name.StartsWith("a2o-bed-getout", StringComparison.Ordinal) == true);
        var depths = new List<float>();
        for (var tick = 0; tick < 260 && depths.Count < 36; tick++)
        {
            home.Step(1);
            if (bed[ObjectData.Graphic] != 1) depths.Add(Waist(3));
        }
        Assert.Equal(36, depths.Count);
        if (mother.AnimationPlayback!.Clip.Name == "a2o-bed-getoutr-lazy")
            Assert.True(depths[12] < pajamas + .1f);
        Assert.True(depths[^1] > pajamas + .35f);
        Assert.Contains(depths, depth => depth > pajamas + .08f && depth < depths[^1] - .08f);
        Assert.True(depths[0] < depths[^1] - .15f);
        geometry.Posed = null;
        home.Until(() => mother.CurrentActionRecord?.Owner == null, 2200);
        Assert.Equal(3, mother.MaternityStage);
        Assert.Empty(home.World.ThreadErrors);
    }

    [Fact]
    public void PregnancyWaitsUntilTheEndOfAWalkToShowTheBump()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        home.Order();
        home.FinishVisit();
        const int x = 25 * 16 + 8, y = 36 * 16 + 8, level = 1;
        var here = server.HandleJson("groundMenu", new { x, y, level }).GetProperty("result").EnumerateArray().First();
        var walk = server.HandleJson("groundInteract", new
        {
            x, y, level, interaction = here.GetProperty("interaction").GetInt32(), param0 = here.GetProperty("param0").GetInt32()
        });
        Assert.True(walk.GetProperty("ok").GetBoolean(), walk.ToString());
        home.Until(() => home.Mother.NativeRoute != null);
        home.Skip(25 * 60);
        Assert.True(home.Mother.MaternityLeave);
        Assert.Equal(1, home.Mother.MaternityStage);
        Assert.Null(home.Mother.MaternityAction);
        home.Until(() => home.Mother.MaternityAction != null, 1800);
        Assert.Equal(new ObjectPosition(x, y, level), home.Mother.Position);
        Assert.Equal(1, home.Mother.MaternityAction!.FromStage);
        Assert.Equal(2, home.Mother.MaternityStage);
        Assert.Contains("a2o-standing-loop+pregnancy-showing", home.Performances);
        Assert.Empty(home.World.ThreadErrors);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void PregnancyKeepsFoldedArmsAboveTheBumpAsLaborBegins(bool wide)
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var mother = home.Mother;
        home.Step(60);
        if (wide) WearFullerDress(home.World, mother);
        mother.MaternityStage = 3;
        var catalog = AvatarAnimations.GetCatalog(game, home.World.ObjectRegistry!);
        var geometry = AvatarSceneGeometry.For(game, home.World.ObjectRegistry!);
        var joints = new Dictionary<string, Vector3>();
        geometry.Posed = (_, _, pose, _) =>
        {
            foreach (var bone in pose) joints[bone.Name] = bone.WorldTranslation;
        };
        void Check()
        {
            geometry.Build(mother, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
            var sideways = joints["R_LEG"] - joints["L_LEG"];
            var front = Vector3.Normalize(Vector3.Cross(sideways, Vector3.UnitY));
            var centre = joints["PELVIS"] + .36f * Vector3.UnitY + .29f * front;
            foreach (var side in new[] { "L", "R" })
            {
                var elbow = joints[side + "_ARM2"];
                var wrist = joints[side + "_HAND"];
                var arm = wrist - elbow;
                var nearest = elbow + arm * Math.Clamp(Vector3.Dot(centre - elbow, arm) / arm.LengthSquared(), 0, 1);
                Assert.True(Vector3.Distance(centre, nearest) > (wide ? .79f : .69f), $"{side} forearm at {home.Tick} touches the belly");
            }
        }
        mother.AnimationPlayback = new(catalog["a2o-idle-neutral-lcrossed-fidget-1c"], false, false, mother.AnimatorMilliseconds);
        mother.LastAnimationPlayback = null;
        Check();
        Assert.True(MaternityAction.Begin(home.World, mother, catalog["a2o-standing-loop+pregnancy-labor"], "Labor", true));
        for (var i = 0; i < 14; i++)
        {
            Check();
            home.Step(1);
        }
        geometry.Posed = null;
    }

    private static ObjectPosition StairLanding(ServerSession server, XPerson mother, string staircase)
    {
        if (staircase == "straight") return new(23 * 16 + 8, 24 * 16 + 8, 2);
        var world = server.World!;
        server.BatchRun(60);
        Answer(server, world, []);
        server.HandleJson("speed", new { value = 0 });
        for (var n = 0; n < 8; n++) server.HandleJson("cheat", new { code = "rosebud" });
        var old = world.WalkOrder.First(item => item.TypeRecord?.Name?.StartsWith("Stair - ", StringComparison.Ordinal) == true);
        Assert.True(server.HandleJson("sellObject", new { objectID = old.Id }).GetProperty("ok").GetBoolean());
        Answer(server, world, []);
        var walls = server.HandleJson("architecture", new { command = "WALL_RECT", level = 1, x = 21, y = 33, x2 = 8, y2 = 8, style = 1, pattern = 0 });
        Assert.True(walls.GetProperty("ok").GetBoolean(), walls.ToString());
        for (var level = 1; level <= 2; level++)
        {
            var floor = server.HandleJson("architecture", new { command = "FLOOR_RECT", level, x = 21, y = 33, x2 = 7, y2 = 7, pattern = 1 });
            Assert.True(floor.GetProperty("ok").GetBoolean(), floor.ToString());
        }
        var spiral = staircase == "spiral";
        var stairs = server.HandleJson("buyObject", new
        {
            guid = spiral ? 0xf8f818e1u : 0x37186734u, x = 24 * 16 + 8, y = 37 * 16 + 8, level = 1, direction = spiral ? 1 : 16
        });
        Assert.True(stairs.GetProperty("ok").GetBoolean(), stairs.ToString());
        world.SetObjectPosition(mother, new(22 * 16 + 8, 39 * 16 + 8, 1));
        server.HandleJson("speed", new { value = 1 });
        return new((spiral ? 26 : 22) * 16 + 8, 38 * 16 + 8, 2);
    }

    [Theory]
    [InlineData("straight")]
    [InlineData("spiral")]
    [InlineData("sweeping")]
    public void PregnancyWalkTurnsAndTakesTheStairsWithoutMovingPlantedFeet(string staircase)
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var mother = home.Mother;
        var landing = StairLanding(server, mother, staircase);
        if (staircase != "straight") home.Step(60);
        var geometry = AvatarSceneGeometry.For(game, home.World.ObjectRegistry!);
        var camera = new LotCamera(0, 128, 128);
        var joints = new Dictionary<string, Vector3>();
        var pelvis = Vector3.Zero;
        var ankles = (Left: Vector3.Zero, Right: Vector3.Zero);
        geometry.Posed = (person, _, pose, root) =>
        {
            if (person != mother) return;
            foreach (var bone in pose) joints[bone.Name] = bone.WorldTranslation;
            pelvis = Vector3.Transform(joints["PELVIS"], root);
            ankles = (Vector3.Transform(joints["L_FOOT"], root), Vector3.Transform(joints["R_FOOT"], root));
        };
        void Draw() => geometry.Build(mother, mother.Position.Height, 0, (_, _) => 0, camera, worldSpace: true);
        mother.MaternityStage = 3;
        var (turned, walked, climbed, descended) = (false, false, false, false);
        var origin = mother.Position;
        void Route(ObjectPosition goal)
        {
            var (x, y, level) = goal;
            var here = server.HandleJson("groundMenu", new { x, y, level }).GetProperty("result").EnumerateArray().First();
            var answer = server.HandleJson("groundInteract", new { x, y, level, interaction = here.GetProperty("interaction").GetInt32(), param0 = here.GetProperty("param0").GetInt32() });
            Assert.True(answer.GetProperty("ok").GetBoolean());
            Vector3? previous = null;
            (Vector3 Left, Vector3 Right)? walking = null;
            for (var tick = 0; tick < 1400; tick++)
            {
                home.Step(1);
                if (mother.Position == goal && mother.NativeRoute == null) return;
                var motion = mother.MaternityMotion;
                Draw();
                if (previous is { } last && motion.Walk > 0)
                    Assert.InRange(Vector3.Distance(last, pelvis), 0, .22f);
                var clip = mother.AnimationPlayback?.Clip.Name;
                if (clip is "a2o-stair-climb" or "a2o-stairs-spiral-up" or "a2o-stairs-sweeping-up")
                    Assert.True(Math.Min(ankles.Left.Y, ankles.Right.Y) >= .076f);
                if (walking is { } step && clip != "a2o-walking-loop")
                {
                    Assert.InRange(Vector3.Distance(step.Left, ankles.Left), 0, .22f);
                    Assert.InRange(Vector3.Distance(step.Right, ankles.Right), 0, .22f);
                }
                walking = clip == "a2o-walking-loop" ? ankles : null;
                previous = pelvis;
                if (motion.Walk < 1) continue;
                Assert.DoesNotContain("running", mother.AnimationPlayback?.Clip.Name ?? "");
                turned |= Math.Abs(motion.Turn) > .65f;
                climbed |= motion.Steps == 1;
                descended |= motion.Steps == -1;
                walked |= motion.Stride == 1;
                if (tick % 3 != 0) continue;
                var left = joints["L_FOOT"];
                var right = joints["R_FOOT"];
                var head = joints["HEAD"];
                var support = joints["L_HAND"] - joints["PELVIS"];
                Assert.InRange(support.Y, .34f, .44f);
                if (motion.Stride == 1)
                {
                    var side = joints["R_LEG"] - joints["L_LEG"];
                    var swing = joints["R_HAND"] - joints["PELVIS"];
                    Assert.True(Vector3.Dot(swing, Vector3.Normalize(side with { Y = 0 })) > .61f);
                }
                mother.MaternityMotion = motion with { Walk = 0 };
                Draw();
                mother.MaternityMotion = motion;
                Assert.InRange(Math.Abs(left.Y - joints["L_FOOT"].Y), 0, .009f);
                Assert.InRange(Math.Abs(right.Y - joints["R_FOOT"].Y), 0, .009f);
                if (Math.Abs(motion.Steps) == 1)
                {
                    if (staircase != "straight") Assert.Contains("stairs-" + staircase, mother.AnimationPlayback!.Clip.Name);
                    Assert.InRange(Vector3.Distance(left, joints["L_FOOT"]), 0, .009f);
                    Assert.InRange(Vector3.Distance(right, joints["R_FOOT"]), 0, .009f);
                }
                if (motion.Stride == 1)
                {
                    Assert.True(Vector3.Distance(head, joints["HEAD"]) > .12f);
                    Assert.InRange(Vector3.Distance(left, joints["L_FOOT"]), .11f, .13f);
                }
            }
            Assert.Fail($"Stopped at {mother.Position}, expected {goal}");
        }
        Route(landing);
        Route(origin);
        Assert.True(turned && walked && climbed && descended);
        home.Step(20);
        Assert.Equal(default, mother.MaternityMotion);
        Assert.Empty(home.World.ThreadErrors);
        geometry.Posed = null;
    }

    [Fact]
    public void PregnancyCountsNewbornsTowardTheHouseholdLimit()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var father = unchecked((uint)home.Father.TypeRecord!.Key);
        for (var i = 0; i < 5; i++)
        {
            Assert.True(home.Offered(home.Father));
            Assert.True(home.World.PlaceNewborn(home.Mother, father, out _));
        }
        Assert.False(home.Offered(home.Father));
        Assert.False(home.Offered(home.Bed));
    }

    [Fact]
    public void PregnancyUsesTheOtherParentsTraitsAfterTheyLeaveTheLot()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        var world = home.World;
        var father = home.Father;
        var guid = unchecked((uint)father.TypeRecord!.Key);
        var neighbor = world.Neighbors[father[PersonData.NeighborId]];
        foreach (var trait in new[] { PersonData.NeatQuietPersonality, PersonData.NiceLoyalPersonality,
                     PersonData.ActivePlayfulPersonality, PersonData.OutgoingFriendlyPersonality, PersonData.PlayfulSmartPersonality })
        {
            home.Mother[trait] = 0;
            neighbor.PersonData[(int)trait] = 1000;
        }
        Assert.True(world.Remove(father.Id));
        world.RandomState = 1;
        Assert.True(world.PlaceNewborn(home.Mother, guid, out var crib));
        Assert.Contains(world.ObjectById(crib)!.Attributes[17..23], value => value is 500 or 1000);
        Assert.DoesNotContain(father, world.WalkOrder);
        Assert.Empty(world.ThreadErrors);
    }

    [Fact]
    public void PregnancyLaborGetsUpFromAnIdleChair()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5, packOverlay: TrustedPack(profile));
        var home = new PregnancyHome(server);
        home.Order();
        home.FinishVisit();
        home.Skip(50 * 60);
        home.Until(() => home.Mother.MaternityAction == null);
        var chair = home.World.WalkOrder.First(item => item.Position.Height == 1 &&
            item.TypeRecord?.Name == "Chair - Dining - Outdoor - Moderate");
        var result = server.HandleJson("interact", new { objectID = chair.Id, interaction = 0, param0 = 0 });
        Assert.True(result.GetProperty("ok").GetBoolean());
        home.Until(() => home.Mother[PersonData.Sitting] != 0 && home.Mother.CurrentActionRecord?.Owner == null);
        home.Skip(25 * 60);
        home.Until(() => home.Babies.Length == 1);
        Assert.Contains("a2o-standing-loop+pregnancy-labor", home.Performances);
        Assert.Equal(0, home.Mother[PersonData.Sitting]);
        Assert.Equal(0, home.Mother[ObjectData.ContainerId]);
        Assert.DoesNotContain(home.Mother.Id, chair.Slots);
        Assert.Empty(home.World.ThreadErrors);
    }

    [Fact]
    public void PregnancyResumesTheVisitAndLaborOnceAfterSavingMidAction()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        var pack = TrustedPack(profile);
        using (var first = E2EHarness.StartServer(profile, house: 5, packOverlay: pack))
        {
            var home = new PregnancyHome(first);
            home.Order();
            home.Until(() => home.Mother.AnimationPlayback?.Clip.Name.Contains("makelove-loop") == true);
            Assert.True(first.HandleJson("save", new { canonical = true }).GetProperty("ok").GetBoolean());
        }
        float frame;
        using (var second = E2EHarness.StartServer(profile, house: 5, packOverlay: pack))
        {
            var home = new PregnancyHome(second);
            Assert.NotNull(home.Mother.BedVisit);
            Assert.Same(home.Mother.BedVisit, home.Father.BedVisit);
            home.FinishVisit();
            Assert.Equal(1, home.Mother.MaternityStage);
            Assert.Single(home.PlayedSounds(), cue => cue == "vox_baby_coo1");
            Assert.True(home.SawPacifier);
            home.Skip(75 * 60);
            home.Until(() => home.Mother.MaternityAction != null);
            home.Step(90);
            Assert.Contains("pregnancy-labor", home.Mother.AnimationPlayback!.Clip.Name);
            frame = home.Mother.AnimationPlayback.Frame;
            Assert.True(second.HandleJson("save", new { canonical = true }).GetProperty("ok").GetBoolean());
        }
        using var third = E2EHarness.StartServer(profile, house: 5, packOverlay: pack);
        var resumed = new PregnancyHome(third);
        Assert.NotNull(resumed.Mother.MaternityAction);
        Assert.Equal(frame, resumed.Mother.AnimationPlayback!.Frame);
        resumed.Until(() => resumed.Babies.Length == 1 && resumed.Babies[0].Name == "Alexander");
        resumed.Step(300);
        Assert.Single(resumed.Babies);
        Assert.Equal(0, resumed.Mother.MaternityStage);
        Assert.True(resumed.Mother.MaternityLeave);
        Assert.Empty(resumed.World.ThreadErrors);
    }

    [Theory]
    [InlineData(0, "lazy")]
    [InlineData(1000, "energetic")]
    public void PregnancyKeepsTheQuiltInPlaceWhenReloadingAtWakeUp(short activity, string style)
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        var pack = TrustedPack(profile);
        using (var first = E2EHarness.StartServer(profile, house: 5, packOverlay: pack))
        {
            var home = new PregnancyHome(first);
            home.Mother[PersonData.ActivePlayfulPersonality] = home.Father[PersonData.ActivePlayfulPersonality] = activity;
            home.Order();
            home.Until(() => home.Mother.MaternityStage == 1, 2400);
            Assert.Equal($"a2o-bed-getoutr-{style}", home.Father.AnimationPlayback!.Clip.Name);
            Assert.True(first.HandleJson("save", new { canonical = true }).GetProperty("ok").GetBoolean());
        }
        using var second = E2EHarness.StartServer(profile, house: 5, packOverlay: pack);
        var resumed = new PregnancyHome(second);
        Assert.NotNull(resumed.Mother.BedVisit);
        Assert.Same(resumed.Mother.BedVisit, resumed.Father.BedVisit);
        var geometry = AvatarSceneGeometry.For(game, resumed.World.ObjectRegistry!);
        var samples = 0;
        geometry.Posed = (_, _, bones, matrix) =>
        {
            float Height(string name) => Vector3.Transform(bones.First(b => b.Name == name).WorldTranslation, matrix).Y;
            Assert.InRange(Height("PELVIS"), .57f, .66f);
            Assert.InRange(Height("L_LEG1"), .3f, .745f);
            Assert.InRange(Height("R_HAND"), .36f, .61f);
            samples++;
        };
        for (var tick = 0; tick < 40 && resumed.Father.AnimationPlayback!.Frame < 44; tick++)
        {
            resumed.Step(1);
            if (resumed.Father.AnimationPlayback!.Frame >= 28)
                geometry.Build(resumed.Father, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
        }
        geometry.Posed = null;
        Assert.True(samples >= 10);
        var pull = resumed.Father.AnimationPlayback!.Clip.Events.First(e => e.Value == 101).TimeMilliseconds * .03f;
        var palms = 0;
        geometry.Posed = (person, _, bones, matrix) =>
        {
            if (style == "energetic")
            {
                var knee = Vector3.Transform(bones.First(b => b.Name == "L_LEG1").WorldTranslation, matrix);
                Assert.InRange(knee.Y, .3f, .745f);
            }
            if (person.AnimationPlayback!.Frame < pull + 3) return;
            foreach (var name in new[] { "L_HAND", "R_HAND" })
                Assert.InRange(bones.First(b => b.Name == name).WorldTranslation.X, 1.77f, 3.4f);
            palms++;
        };
        for (var tick = 0; tick < 200 && resumed.Father.AnimationPlayback!.Frame < pull + 10; tick++)
        {
            resumed.Step(1);
            if (resumed.Father.AnimationPlayback!.Frame >= pull - 14)
                geometry.Build(resumed.Father, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
        }
        geometry.Posed = null;
        Assert.True(palms >= 5);
        var (start, end) = style == "lazy" ? (296, 310) : (132, 136);
        var ankles = 0;
        geometry.Posed = (_, _, bones, matrix) =>
        {
            var ankle = Vector3.Transform(bones.First(b => b.Name == "L_FOOT").WorldTranslation, matrix);
            Assert.InRange(ankle.Y, .3f, .62f);
            ankles++;
        };
        for (var tick = 0; tick < 280 && resumed.Mother.AnimationPlayback!.Frame < end; tick++)
        {
            resumed.Step(1);
            if (resumed.Mother.AnimationPlayback!.Frame >= start)
                geometry.Build(resumed.Mother, 1, 0, (_, _) => 0, new(0, 128, 128), worldSpace: true);
        }
        geometry.Posed = null;
        Assert.True(ankles >= (end - start) / 2);
        resumed.FinishVisit();
        Assert.Equal(1, resumed.Mother.MaternityStage);
        Assert.DoesNotContain("vox_baby_coo1", resumed.PlayedSounds());
        Assert.Empty(resumed.World.ThreadErrors);
    }

    [Fact]
    public void PregnancyAndTwinNamesSurviveCanonicalSaves()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        var pack = TrustedPack(profile);
        using (var first = E2EHarness.StartServer(profile, house: 5, packOverlay: pack))
        {
            var home = new PregnancyHome(first);
            home.Order();
            home.FinishVisit(50);
            Assert.Equal(1, home.Mother.MaternityStage);
            Assert.False(home.Offered(home.Bed));
            home.Skip(25 * 60);
            home.Until(() => home.Mother.MaternityAction == null);
            Assert.Equal(2, home.Mother.MaternityStage);
            Assert.True(home.Mother.MaternityLeave);
            Assert.True(first.HandleJson("save", new { canonical = true }).GetProperty("ok").GetBoolean());
        }
        using (var second = E2EHarness.StartServer(profile, house: 5, packOverlay: pack))
        {
            var home = new PregnancyHome(second);
            Assert.Equal(2, home.Mother.MaternityStage);
            Assert.True(home.Mother.MaternityLeave);
            home.Skip(25 * 60);
            Assert.Equal(3, home.Mother.MaternityStage);
            home.Skip(25 * 60);
            home.Until(() => home.Babies.Length == 2 && home.Babies.All(crib => !string.IsNullOrEmpty(crib.Name)), 2400);
            Assert.Equal(["Alexander", "Robin"], home.Babies.Select(crib => crib.Name).Order());
            Assert.Equal(0, home.Mother.MaternityStage);
            Assert.True(second.HandleJson("save", new { canonical = true }).GetProperty("ok").GetBoolean());
        }
        using var last = E2EHarness.StartServer(profile, house: 5, packOverlay: pack);
        var resumed = new PregnancyHome(last);
        Assert.True(resumed.Mother.MaternityLeave);
        Assert.Equal(["Alexander", "Robin"], resumed.Babies.Select(crib => crib.Name).Order());
        resumed.Skip(3 * 24 * 60);
        Assert.False(resumed.Mother.MaternityLeave);
        Assert.Equal(2, resumed.Babies.Length);
    }
}
