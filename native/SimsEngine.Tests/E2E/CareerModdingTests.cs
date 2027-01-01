using System.Text.Json;
using SimsEngine.Simulation;
using SimsNative.Plugins;
using SimsSimulation;

namespace SimsEngine.Tests.E2E;

public sealed class CareerModdingTests
{
    private const short Culinary = 20, HeadChef = 4;

    [InstalledFact]
    public void JobChangesReachTheCareerPanelAndLaterPacksWinEvenWhenTheySubmitFirst()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var lot = new PluginWorld(() => server.World, () => 5, () => null, () => null, () => false);
        var original = lot.Careers.Single(track => track.Id == Culinary).Levels[HeadChef];
        Assert.Equal(3, original.Friends);
        Assert.Equal(new PluginJobSkills(600, 200, 200, 0, 0, 200), original.Skills);

        var sim = server.World!.WalkOrder.OfType<XPerson>().First(p => p[PersonData.FamilyNumber] > 0 && !PersonAgeCategory.IsChild(p));
        sim[PersonData.JobType] = Culinary;
        sim[PersonData.JobPromotionLevel] = HeadChef - 1;
        int[] Needed() => Panel().GetProperty("nextLevelRequirements").EnumerateArray().Take(7).Select(v => v.GetInt32()).ToArray();
        JsonElement Panel() => JsonSerializer.SerializeToElement(typeof(SimulationServer)
            .GetMethod("CareerPanel", System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Instance)!
            .Invoke(server.Server, [sim, null]));
        const int earlierPack = 0, laterPack = 1;
        void Change(int loadOrder, PluginJobChange change) => lot.SetJobChanges(loadOrder, [change]);

        Change(laterPack, new(Culinary, HeadChef) { Skills = new(100, 200, 300, 400, 500, 600) });
        Change(earlierPack, new(Culinary, HeadChef) { Friends = 1, Salary = 500 });
        Assert.Equal([1, 100, 200, 300, 400, 500, 600], Needed());
        Change(laterPack, new(Culinary, HeadChef) { Friends = 2 });
        Assert.Equal([2, 600, 200, 200, 0, 0, 200], Needed());
        Change(earlierPack, new(Culinary, HeadChef) { Friends = 5, Salary = 500 });
        Assert.Equal(2, Needed()[0]);
        sim[PersonData.JobPromotionLevel] = HeadChef;
        Assert.Equal(500, Panel().GetProperty("salary").GetInt32());
        sim[PersonData.JobPromotionLevel] = HeadChef - 1;

        Assert.Equal(original, lot.Careers.Single(track => track.Id == Culinary).Levels[HeadChef]);
        Assert.Equal((short)3, WorldBootstrap.GetOrLoadCareers(game)!.JobData(Culinary, HeadChef, 2));
        Assert.Throws<ArgumentException>(() => Change(earlierPack, new(Culinary, 10) { Friends = 1 }));
        Assert.Throws<ArgumentException>(() => Change(earlierPack, new(Culinary, HeadChef) { Friends = 101 }));
        Assert.Throws<ArgumentException>(() => Change(earlierPack, new(Culinary, HeadChef) { Skills = new(1001, 0, 0, 0, 0, 0) }));

        lot.SetJobChanges(laterPack, []);
        Assert.Equal(5, Needed()[0]);
        lot.SetJobChanges(earlierPack, []);
        Assert.Equal([3, 600, 200, 200, 0, 0, 200], Needed());

        var closed = new PluginWorld(() => null, () => 0, () => null, () => null, () => false);
        Assert.Empty(closed.Careers);
        closed.SetJobChanges(earlierPack, []);
    }
}
