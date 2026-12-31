using SimsTown.Server.Merging;

namespace SimsTown.Server;

/// <summary>Everything the server remembers besides the town itself. Saved in the same commit as the files it describes.</summary>
public sealed class TownState
{
    public string ServerId { get; set; } = "";
    /// <summary>Goes up whenever a file in the town changes.</summary>
    public long TownVersion { get; set; } = 1;
    public long LastClaim { get; set; }
    public int CatalogFirst { get; set; }
    public int CatalogCount { get; set; }
    /// <summary>First neighbor slot no household has been given yet.</summary>
    public int NextSlot { get; set; }
    /// <summary>First slot of each block a household owns.</summary>
    public Dictionary<int, List<int>> SlotBlocks { get; set; } = [];
    /// <summary>Reserved slots some Sim has held. They're never handed out again, even after a death.</summary>
    public HashSet<int> UsedSlots { get; set; } = [];
    public List<HeldChange> Held { get; set; } = [];
    public List<ClaimRecord> Claims { get; set; } = [];
    public TownContent? Content { get; set; }
    public Dictionary<string, PlayerRecord> Players { get; set; } = [];
    public DateTimeOffset LastBackup { get; set; }
}

public sealed class PlayerRecord
{
    public string Name { get; set; } = "";
    public string TokenHash { get; set; } = "";
    public bool Banned { get; set; }
    public bool Muted { get; set; }
    public DateTimeOffset LastSeen { get; set; }
}

public sealed class ClaimRecord
{
    public long Number { get; set; }
    public ushort Family { get; set; }
    public int House { get; set; }
    public int VacationLot { get; set; }
    public string PlayerId { get; set; } = "";
    /// <summary>When the player's connection dropped, or null while they're here.</summary>
    public DateTimeOffset? AwaySince { get; set; }
    /// <summary>
    /// Ran out while the player was away. The household is free for anyone, but until somebody takes it
    /// the player can still come back and hand in what they saved.
    /// </summary>
    public bool Lapsed { get; set; }
    /// <summary>True once a save has been merged. From then on the starting point can't be replaced by a newer town.</summary>
    public bool Saved { get; set; }
    public string? LastSaveId { get; set; }

    public IReadOnlyList<int> Lots => VacationLot == 0 ? [House] : [House, VacationLot];
}
