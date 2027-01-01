namespace SimsNative.Plugins;

/// <summary>A career track. Levels run from the entry job to the top job.</summary>
public sealed record PluginCareerTrack(short Id, string Name, IReadOnlyList<PluginCareerLevel> Levels);

/// <summary>A job in the installed game. Friends and skills are what a Sim needs for a promotion into it.</summary>
public sealed record PluginCareerLevel(string Title, int Friends, PluginJobSkills Skills, int Salary);

/// <summary>Skill requirements from 0 to 1000, with 100 for each point on the skill bar.</summary>
public sealed record PluginJobSkills(int Cooking, int Mechanical, int Charisma, int Body, int Logic, int Creativity);

/// <summary>New values for one job. Level is a zero-based index into <see cref="PluginCareerTrack.Levels"/>.
/// A null property keeps the original.</summary>
public sealed record PluginJobChange(short Career, int Level)
{
    /// <summary>Family friends needed for a promotion into the job, 0 to 100.</summary>
    public int? Friends { get; init; }
    public PluginJobSkills? Skills { get; init; }
    /// <summary>Daily pay, 0 to 30,000.</summary>
    public int? Salary { get; init; }
}

public partial interface IPluginSimulation
{
    /// <summary>API version 8: the installed adult careers with their original values, whatever a plugin has changed.
    /// Empty without a loaded lot.</summary>
    IReadOnlyList<PluginCareerTrack> Careers => throw new NotSupportedException("Careers need plugin API version 8");
}

public partial interface IPluginContext
{
    /// <summary>
    /// API version 8: changes what jobs ask for and pay on the loaded lot. Each call replaces this pack's earlier changes;
    /// an empty list withdraws them. Changes from several packs are combined, and the pack loaded last wins a conflict.
    /// Nothing is saved and nothing happens without a loaded lot, so call it again from <see cref="ISimsPlugin.OnWorldLoaded"/>.
    /// </summary>
    void SetJobChanges(IReadOnlyList<PluginJobChange> changes) => throw new NotSupportedException("Changing jobs needs plugin API version 8");
}
