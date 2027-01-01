using SimsEngine.Formats;

namespace SimsEngine.World;

public sealed class LotTerrain
{
    private readonly LotArray array;
    private byte[] data;

    private LotTerrain(LotArray array)
    {
        this.array = array;
        data = array.Data.ToArray();
    }

    public static LotTerrain Read(IffFile lot)
    {
        var chunk = lot.Find(ResourceType.Parse("Arry"), 0) ?? throw new InvalidDataException("The lot has no terrain array");
        var array = LotArray.Read(lot, chunk);
        if (array.Rows != LotWalls.Size || array.Width != LotWalls.Size || array.ElementSize != 4)
            throw new InvalidDataException($"Terrain array is {array.Rows}x{array.Width} of {array.ElementSize}-byte tiles");
        return new LotTerrain(array);
    }

    public ReadOnlySpan<byte> Corners(int x, int y) => data.AsSpan((x * array.Width + y) * 4, 4);

    public byte ReferenceHeight(int x, int y) => Corners(x, y)[1];

    public bool EditableTile(int x, int y) =>
        x is >= 1 and <= LotWalls.Size - 2 && y is >= 1 and <= LotWalls.Size - 2;

    public bool IsFlatAt(int x, int y, byte reference)
    {
        foreach (var corner in Corners(x, y)) if (corner != reference) return false;
        return true;
    }

    public byte Height(int x, int y) => Corners(x, y)[1];

    public void SetHeight(int x, int y, byte height)
    {
        void Put(int tileX, int tileY, int corner)
        {
            if ((uint)tileX < (uint)array.Rows && (uint)tileY < (uint)array.Width) data[(tileX * array.Width + tileY) * 4 + corner] = height;
        }
        Put(x, y, 1);
        Put(x - 1, y, 2);
        Put(x, y - 1, 0);
        Put(x - 1, y - 1, 3);
    }

    public byte[] Snapshot() => data.ToArray();

    public void Restore(byte[] snapshot) => data = snapshot.ToArray();

    public IffFile WriteTo(IffFile lot)
    {
        var type = ResourceType.Parse("Arry");
        var updated = lot.WithChunkDataResized(type, 0, array.ToChunkData(data));
        var flagsId = LotTiles.FlagsChunkId(1);
        if (lot.Find(type, flagsId) is not { } chunk) return updated;
        var flags = LotArray.Read(lot, chunk);
        if (flags.OldLayout || flags.Rows != array.Rows || flags.Width != array.Width || flags.ElementSize != 1)
            return updated;

        var changed = false;
        for (var x = 1; x < array.Rows - 1; x++)
        for (var y = 1; y < array.Width - 1; y++)
        {
            var index = x * array.Width + y;
            var value = flags.Data[index];
            if (value == 0 || (value & 0x20) != 0) continue;
            var old = array.Element(x, y);
            var wasFlat = old[0] == old[1] && old[2] == old[1] && old[3] == old[1];
            var isFlat = IsFlatAt(x, y, Height(x, y));
            if (wasFlat == isFlat) continue;
            var next = isFlat ? (byte)(value | 1) : (byte)(value & ~1);
            changed |= next != value;
            flags.Data[index] = next;
        }
        return changed ? updated.WithChunkDataResized(type, flagsId, flags.ToChunkData(flags.Data)) : updated;
    }
}
