using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class PluginWorld
{
    private const int CareerLevels = 10;
    private const short SalaryField = 1, FriendsField = 2, FirstSkillField = 3;
    private const int MaxFriends = 100, MaxSkill = 1000, MaxSalary = 30_000;

    private readonly List<(string Pack, Dictionary<(short Career, short Level, short Field), short> Values)> jobChanges = [];
    private SimulationWorld? jobChangesWorld;

    public IReadOnlyList<PluginCareerTrack> Careers
    {
        get
        {
            if (world()?.CareerHost is not CareerCatalog careers) return [];
            PluginCareerLevel Level(short id, short level)
            {
                int Value(int field) => careers.OriginalJobData(id, level, (short)field) ?? 0;
                return new(careers.JobText(id, level, JobTextKind.Title, female: false, (byte)LanguageCode) ?? careers.JobTitle(id, level) ?? "",
                    Value(FriendsField),
                    new(Value(FirstSkillField), Value(FirstSkillField + 1), Value(FirstSkillField + 2),
                        Value(FirstSkillField + 3), Value(FirstSkillField + 4), Value(FirstSkillField + 5)),
                    Value(SalaryField));
            }
            return careers.CareerTable().Select(id => (short)id)
                .Where(id => id > 0 && careers.JobData(id, 0, 0) == CareerLevels)
                .Select(id => new PluginCareerTrack(id, careers.TrackName(id) ?? "",
                    Enumerable.Range(0, CareerLevels).Select(level => Level(id, (short)level)).ToArray()))
                .ToArray();
        }
    }

    public void SetJobChanges(string packId, IReadOnlyList<PluginJobChange> changes)
    {
        ArgumentNullException.ThrowIfNull(changes);
        if (world() is not { CareerHost: CareerCatalog careers } lot) return;
        var values = new Dictionary<(short Career, short Level, short Field), short>();
        foreach (var change in changes)
        {
            if (change is null || change.Career <= 0 || change.Level is < 0 or >= CareerLevels ||
                careers.OriginalJobData(change.Career, (short)change.Level, SalaryField) is null)
                throw new ArgumentException("A job change needs an installed career and level");
            void Set(int field, int? value, int maximum)
            {
                if (value is not { } number) return;
                if (number < 0 || number > maximum) throw new ArgumentException($"Job values here run from 0 to {maximum}");
                values[(change.Career, (short)change.Level, (short)field)] = (short)number;
            }
            Set(SalaryField, change.Salary, MaxSalary);
            Set(FriendsField, change.Friends, MaxFriends);
            if (change.Skills is not { } skills) continue;
            int[] points = [skills.Cooking, skills.Mechanical, skills.Charisma, skills.Body, skills.Logic, skills.Creativity];
            for (var i = 0; i < points.Length; i++) Set(FirstSkillField + i, points[i], MaxSkill);
        }
        if (!ReferenceEquals(jobChangesWorld, lot))
        {
            jobChanges.Clear();
            jobChangesWorld = lot;
        }
        var index = jobChanges.FindIndex(entry => entry.Pack == packId);
        if (index < 0) jobChanges.Add((packId, values));
        else jobChanges[index] = (packId, values);
        var combined = new Dictionary<(short Career, short Level, short Field), short>();
        foreach (var (_, pack) in jobChanges)
            foreach (var (key, value) in pack) combined[key] = value;
        lot.CareerHost = careers.WithJobData(combined);
    }
}
