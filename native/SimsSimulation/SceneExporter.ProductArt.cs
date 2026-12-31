using System.Numerics;
using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal static partial class SceneExporter
{
    internal static Vector3 PlatterPosition(SimulationWorld world, XObject table, Vector3 position)
    {
        if (table is XPerson || table[ObjectData.EatingSurfaceValue] <= 0 ||
            table[ObjectData.PrepValue] != 0 || table.MultiTileNextId == 0 && table.MultiTileMasterId == 0)
            return position;
        var dx = 0;
        var dy = 0;
        foreach (var other in world.MultiTileMembers(table))
        {
            if (other == table || other.Position.Height != table.Position.Height || other[ObjectData.EatingSurfaceValue] <= 0)
                continue;
            var x = other.Position.X - table.Position.X;
            var y = other.Position.Y - table.Position.Y;
            if (Math.Abs(x) + Math.Abs(y) != 16) continue;
            dx += x;
            dy += y;
        }
        return position + new Vector3(dx, dy, 0) * (.22f / 16);
    }

    private static void ResolveProductArt(SimulationWorld world, ObjectRegistry registry, XObject? source,
        ref ObjectEntry entry, ref uint guid, ref short graphic, ref Vector3 origin)
    {
        origin.Z += source?.WallLift ?? 0;
        if (source is not { ProductArt: > 0 } || registry.Find(source.ProductArt) is not { Scan: ObjectScan.Downloads } art) return;
        var group = SelectedGraphic(entry.Definition[ObjdField.BaseGraphic], graphic);
        if (art.File.Find(ResourceType.Dgrp, group) == null) return;
        if (guid == 0x15866694 && (ContainmentParent(world, source) ?? world.ObjectById(source[ObjectData.ContainerId])) is { } table)
            origin = PlatterPosition(world, table, origin);
        entry = art;
        guid = art.Guid;
        graphic = (short)(group - art.Definition[ObjdField.BaseGraphic]);
    }
}
