using System.Text.Json;
using SimsEngine.Simulation;
using SimsSDL.Core;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class GroupConversationTests
{
    [Theory]
    [InlineData(false, "finish")]
    [InlineData(true, "leave")]
    [InlineData(true, "four")]
    [InlineData(false, "reload")]
    [InlineData(false, "approach")]
    [InlineData(false, "cancel")]
    public void JoinStandingTalk(bool invite, string ending)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var world = server.World!;
        var family = world.WalkOrder.OfType<XPerson>().Where(p => p[PersonData.FamilyNumber] > 0).ToArray();
        var adults = family.Where(p => !PersonAgeCategory.IsChild(p)).ToArray();
        var first = adults[0];
        var second = adults[1];
        var child = family.First(PersonAgeCategory.IsChild);
        JsonElement Request(string op, object args)
        {
            var response = server.HandleJson(op, args);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
            return response.GetProperty("result");
        }
        void Select(XPerson sim) => Request("selectSim", new { objectID = sim.Id });
        JsonElement[] Menu(XPerson sim) => Request("menu", new { objectID = sim.Id }).EnumerateArray().ToArray();
        void Until(Func<bool> done)
        {
            for (int i = 0; i < 1400 && !done(); i++)
            {
                server.BatchRun(1);
                GenerationsE2ETests.Answer(server, world, []);
            }
            Assert.True(done(), string.Join(", ", family.Select(p => $"{p.Id} {p.Position} {p.CurrentActionRecord?.ActionTree} {p.AnimationPlayback?.Clip.Name} {p.Conversation?.Speaker?.Id}")));
        }
        Select(first);
        GenerationsE2ETests.Answer(server, world, []);
        Assert.DoesNotContain(Menu(second), e => e.TryGetProperty("conversation", out _));
        Request("interact", Menu(second).Single(e => e.GetProperty("name").GetString() == "Talk.../About Interests"));
        Until(() => first.AnimationPlayback?.Clip.Name.Contains("-talk-") == true && second.AnimationPlayback?.Clip.Name.Contains("-listen-") == true);
        if (!invite) Select(child);
        var target = invite ? child : second;
        var option = Menu(target).Single(e => e.TryGetProperty("conversation", out _)).Deserialize<SimInteraction>()!;
        Assert.Equal(invite ? "Invite to Join" : "Join Conversation", option.Name);
        var choice = option.InteractParameters(target.Id);
        Request("interact", choice);
        Assert.False(server.HandleJson("interact", choice).GetProperty("ok").GetBoolean());
        var chat = Assert.IsType<GroupConversation>(child.Conversation);
        Assert.Same(chat, second.Conversation);
        Assert.Same(chat, first.Conversation);
        Select(child);
        void Leave() => Request("cancelAction", new { objectID = child.Id, token = chat.Token(child) });
        if (ending == "approach")
        {
            Until(() => child.NativeRoute != null);
            Request("save", new { slot = "approach", lot = true });
            Leave();
            Assert.Null(child.NativeRoute);
            Assert.Null(first.Conversation);
            Assert.NotNull(first.CurrentActionRecord?.Owner);
            Request("load", new { slot = "approach" });
            world = server.World!;
            var joining = Assert.IsType<XPerson>(world.ObjectById(child.Id));
            Until(() => joining.Conversation?.Speaker == joining);
            Assert.Empty(world.ThreadErrors);
            return;
        }
        XPerson? fourth = null;
        if (ending == "four")
        {
            Select(first);
            fourth = MarriageTests.VisitingNeighbor(world, child, world.NeighborhoodFamilies!.MemberGuids(1).First());
            server.BatchRun(5);
            Request("interact", Menu(fourth).Single(e => e.TryGetProperty("conversation", out _)));
            Assert.Same(chat, fourth.Conversation);
            foreach (var sim in family.Append(fourth))
                for (var topic = PersonData.ITravelToys; topic <= PersonData.IOutdoors; topic++) sim[topic] = 900;
        }
        child[Motive.Social] = 0;
        var speakers = new HashSet<short>();
        world.AnimationSound += (id, cue) => { if (cue.Cue.StartsWith("vox_converse_", StringComparison.Ordinal)) speakers.Add(id); };
        Until(() => chat.Speaker == child);
        Assert.Contains("-talk-", child.AnimationPlayback!.Clip.Name);
        Assert.Equal(102, child.RuntimeSlots[0].ReadWord(0x2c));
        foreach (var adult in adults)
        {
            var slot = adult.RuntimeSlots[0];
            Assert.False(slot.ReadWord(0x2c) == 102 && slot.ReadWord(0x10) != 0, $"Speech {slot.ReadWord(0x14)}");
        }
        void CheckListeners(IEnumerable<XPerson> listeners)
        {
            var clips = listeners.Select(p => p.AnimationPlayback!).ToArray();
            Assert.All(clips, clip => Assert.Contains("-listen-", clip.Clip.Name));
            Assert.Equal(clips.Length, clips.Select(clip => clip.Clip.Name.Split("-listen-")[1]).Distinct().Count());
            var frames = clips.Select(clip => clip.Frame).Order().ToArray();
            for (int i = 1; i < frames.Length; i++)
                Assert.True(frames[i] - frames[i - 1] >= 10, $"Simultaneous reactions at frames {string.Join(", ", frames)}");
        }
        if (ending == "finish")
        {
            var frame = child.AnimationPlayback.Frame;
            world.AdvanceSimulationTick(new SimulationClockControl(0, 0, 0), 0, world.Clock.Ticks);
            Assert.Equal(frame, child.AnimationPlayback.Frame);
            Assert.Same(child, chat.Speaker);
        }
        if (ending == "reload")
        {
            Request("save", new { slot = "talk", lot = true });
            Request("load", new { slot = "talk" });
            world = server.World!;
            var reloaded = Assert.IsType<XPerson>(world.ObjectById(child.Id));
            Assert.Same(reloaded, reloaded.Conversation?.Speaker);
            server.BatchRun(48);
            CheckListeners(adults.Select(p => Assert.IsType<XPerson>(world.ObjectById(p.Id))));
            Until(() => reloaded.Conversation?.Speaker != reloaded);
            Assert.NotNull(reloaded.Conversation);
            Until(() => reloaded.Conversation == null);
            Assert.Empty(world.ThreadErrors);
            return;
        }
        server.BatchRun(48);
        Assert.Same(child, chat.Speaker);
        CheckListeners(adults);
        Until(() => chat.Speaker == first);
        if (fourth != null)
        {
            server.BatchRun(48);
            Assert.Same(first, chat.Speaker);
            CheckListeners([second, child, fourth]);
        }
        Assert.True(child[Motive.Social] > 0);
        if (ending == "leave")
        {
            Leave();
            Assert.Null(child.Conversation);
            Assert.Same(chat, first.Conversation);
        }
        if (ending == "cancel")
        {
            Select(first);
            Request("cancelAction", new { objectID = first.Id, token = $"native-{first.Id}-{first.CurrentActionRecord!.Sequence}" });
            Until(() => first.Conversation == null);
            Assert.Same(chat, child.Conversation);
        }
        Until(() => family.All(p => p.Conversation == null));
        if (fourth != null) Assert.Contains(fourth.Id, speakers);
        Assert.Contains(second.Id, speakers);
        Assert.Contains(first.Id, speakers);
        Assert.Contains(child.Id, speakers);
        Until(() => adults.All(p => p.CurrentActionRecord?.Owner == null));
        Assert.Empty(world.ThreadErrors);
    }
}
