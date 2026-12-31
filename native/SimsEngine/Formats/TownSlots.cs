namespace SimsEngine.Formats;

/// <summary>
/// The neighbor ids a town server set aside for one household, carried inside the Neighborhood.iff it sends.
/// Two households play the same town at once, so each must number its new Sims without seeing the other's.
/// </summary>
public sealed class TownSlots
{
    public static readonly ResourceType ChunkType = ResourceType.Parse("TOWN");
    public const ushort ChunkId = 1;
    private const int CurrentVersion = 1;

    /// <summary>First slot for people who come from the game or custom content rather than a household.</summary>
    public int CatalogFirst { get; }
    public int CatalogCount { get; }

    /// <summary>Zero-based slots for Sims born, adopted or created here. None of them has ever been used.</summary>
    public IReadOnlyList<int> Free { get; }

    public TownSlots(int catalogFirst, int catalogCount, IReadOnlyList<int> free)
    {
        if (catalogFirst < 0 || catalogCount < 0 || catalogFirst + catalogCount >= short.MaxValue ||
            free.Any(slot => slot is < 0 or >= short.MaxValue))
            throw new InvalidDataException("The town's reserved neighbor slots are out of range.");
        CatalogFirst = catalogFirst;
        CatalogCount = catalogCount;
        Free = free;
    }

    public static TownSlots? Find(IffFile? neighborhood) =>
        neighborhood?.Find(ChunkType, ChunkId) is { } chunk ? Read(neighborhood, chunk) : null;

    public static TownSlots Read(IffFile file, IffChunk chunk)
    {
        var stream = new PersistReader(file, chunk);
        if (stream.Version != CurrentVersion) throw stream.Error($"unsupported town slot version {stream.Version}");
        var first = stream.Int32();
        var count = stream.Int32();
        var free = new int[stream.Count(4)];
        for (var index = 0; index < free.Length; index++) free[index] = stream.Int32();
        return new TownSlots(first, count, free);
    }

    public byte[] Write()
    {
        var writer = PersistWriter.Start(swap: false, CurrentVersion, "NWOT");
        writer.Int32(CatalogFirst);
        writer.Int32(CatalogCount);
        writer.Int32(Free.Count);
        foreach (var slot in Free) writer.Int32(slot);
        return writer.ToArray();
    }

    /// <summary>
    /// A catalog person's slot depends only on their GUID and on who already holds a slot, so every client with
    /// the same content picks the same one without asking the server.
    /// </summary>
    public int CatalogSlot(uint guid, Func<int, bool> taken)
    {
        var start = CatalogCount == 0 ? 0 : (int)(guid % (uint)CatalogCount);
        for (var step = 0; step < CatalogCount; step++)
        {
            var slot = CatalogFirst + (start + step) % CatalogCount;
            if (!taken(slot)) return slot;
        }
        return -1;
    }
}
