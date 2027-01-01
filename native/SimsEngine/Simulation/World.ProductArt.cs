using System.Buffers.Binary;
using SimsEngine.Content;
using SimsEngine.Formats;

namespace SimsEngine.Simulation;

public sealed partial class SimulationWorld
{
    public Func<uint, uint, bool?>? AllowsCookingAppliance { get; set; }
    public Func<short, uint, uint, uint, uint>? SelectProductArt { get; set; }
    private static readonly ResourceType ProductArtChunk = ResourceType.Parse("PArt");

    public static bool LoadingBakingTin(XPerson person) =>
        person.CurrentActionRecord?.Owner is { ProductArt: > 0 } &&
        person.AnimationPlayback?.Clip.Name == "a2o-bakersoven-mixbake";

    public static bool RetrievingBakingTin(XPerson person) =>
        person.CurrentActionRecord?.Owner is { ProductArt: > 0 } &&
        person.AnimationPlayback?.Clip.Name == "a2o-bakersoven-getfood-good";

    public static bool BakingTinOnRack(XPerson person) =>
        person.AnimationPlayback is { } playback && (LoadingBakingTin(person)
            ? ProductBaking.OnRack(playback, true)
            : RetrievingBakingTin(person) && ProductBaking.OnRack(playback, false));

    internal RoutingSlotRequest? ReachAcrossTable(XObject anchor, XObject platter, RoutingSlotRequest slot)
    {
        var tile = anchor == platter ? ResolveParentContainer(platter) : anchor;
        if (tile == null || tile[ObjectData.EatingSurfaceValue] <= 0 || tile[ObjectData.PrepValue] != 0 ||
            tile[ObjectData.ServingSurfaceValue] <= 0 || tile.Position.Height != anchor.Position.Height ||
            slot.SnapTargetSlot >= 0 || slot.Standing == 0 && slot.Sitting == 0) return null;
        uint directions = 0;
        foreach (var part in MultiTileMembers(tile))
        {
            if (part.Position.Height != tile.Position.Height || part[ObjectData.Room] != tile[ObjectData.Room] ||
                part[ObjectData.EatingSurfaceValue] <= 0 || part[ObjectData.PrepValue] != 0) continue;
            directions |= (part.Position.X - tile.Position.X, part.Position.Y - tile.Position.Y) switch
            {
                (0, -16) => 1u,
                (16, 0) => 4u,
                (0, 16) => 16u,
                (-16, 0) => 64u,
                _ => 0u
            };
        }
        if (directions == 0) return null;
        return new RoutingSlotRequest
        {
            Flags = (slot.Flags & 0x4000) | 0x0200 | directions, Facing = -2,
            Standing = slot.Standing, Sitting = slot.Sitting,
            CheckCandidateFootprintAgainstWall = true,
            MinProximity = 32, OptimalProximity = 32, MaxProximity = 32
        };
    }

    public bool TrySetProductArt(XObject product, uint art)
    {
        if (product is XPerson || ObjectById(product.Id) != product ||
            ObjectRegistry?.Find(art) is not { Scan: ObjectScan.Downloads }) return false;
        product.ProductArt = art;
        return true;
    }

    internal void AssignProductArt(XObject actor, XObject? source, XObject product)
    {
        if (SelectProductArt == null || product is XPerson || actor is not XPerson) return;
        product.ProductArt = SelectProductArt(actor.Id, source == null ? 0 : ObjectGuid(source),
            source?.ProductArt ?? 0, ObjectGuid(product));
    }

    private IffFile WriteProductArt(IffFile lot, IEnumerable<short> savedIds)
    {
        using var buffer = new MemoryStream();
        using var writer = new BinaryWriter(buffer);
        foreach (var id in savedIds)
        {
            if (ObjectById(id) is not { ProductArt: > 0 } item) continue;
            writer.Write(id);
            writer.Write(ObjectGuid(item));
            writer.Write(item.ProductArt);
        }
        if (buffer.Length == 0)
            return lot.Find(ProductArtChunk, 1) == null ? lot : lot.WithoutChunk(ProductArtChunk, 1);
        return lot.WithAddedOrReplacedChunk(ProductArtChunk, 1, buffer.ToArray(), label: "Plumbob Engine product art");
    }

    internal void ReadProductArt(IffFile lot)
    {
        if (lot.Find(ProductArtChunk, 1) is not { } chunk || chunk.Data.Length % 10 != 0) return;
        for (var data = chunk.Data.Span; !data.IsEmpty; data = data[10..])
        {
            var id = BinaryPrimitives.ReadInt16LittleEndian(data);
            if (ObjectById(id) is { } item && item is not XPerson && ObjectGuid(item) == BinaryPrimitives.ReadUInt32LittleEndian(data[2..]))
                item.ProductArt = BinaryPrimitives.ReadUInt32LittleEndian(data[6..]);
        }
    }
}
