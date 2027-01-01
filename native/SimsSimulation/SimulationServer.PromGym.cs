using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    internal const uint PromMirror = 0xec5a500e, PromBooth = 0xe8e88d38, PromDj = 0x2e882b82;
    internal const uint PromSpeaker = 0xec5a5002, PromMicrophone = 0xec5a5003;
    internal const int PromStepLeft = 18, PromStepRight = 22, PromStepRow = 15;
    private static class PromGym
    {
        private const ushort Maple = 0x7201, Honey = 0x7202, Boards = 0x7203, Velvet = 0x7204,
            Star = 0x7205, Runner = 0x7206, Stone = 0x7207, Mosaic = 0x7208,
            Panel = 0x7211, Skirt = 0x7212, Riser = 0x7213, Glaze = 0x7214;

        internal static IffFile Build(IffFile site)
        {
            site = SceneExporter.WriteLotMaterialMap(site, ResourceType.Parse("FLRm"), "mRLF",
                new Dictionary<ushort, string>
                {
                    [Maple] = "prom-maple.flr", [Honey] = "prom-honey.flr", [Boards] = "prom-tread.flr",
                    [Velvet] = "prom-velvet.flr", [Star] = "prom-medallion.flr", [Runner] = "prom-runner.flr",
                    [Stone] = "prom-stone.flr", [Mosaic] = "prom-mosaic.flr"
                });
            site = SceneExporter.WriteLotMaterialMap(site, ResourceType.Parse("WALm"), "mLAW",
                new Dictionary<ushort, string>
                {
                    [Panel] = "prom-panel.wll", [Skirt] = "prom-skirt.wll", [Riser] = "prom-riser.wll",
                    [Glaze] = "prom-glaze.wll"
                });
            var floors = LotFloors.Read(site, 1);
            var walls = LotWalls.Read(site, 1);
            var deck = LotFoundation.Empty();
            for (var x = 12; x < 28; x++)
            for (var y = 11; y < 28; y++)
            {
                var border = x is 12 or 27 || y is 11 or 27;
                var band = x is >= 16 and <= 23 && y is >= 16 and <= 23 && (x is 16 or 23 || y is 16 or 23);
                floors[x, y] = (border, band) switch
                {
                    (true, _) => Velvet,
                    (_, true) => x is 16 or 23 && y is 16 or 23 ? Star : Velvet,
                    _ => (x + y) % 2 == 0 ? Maple : Honey
                };
                if (y >= 23 && x is 19 or 20) floors[x, y] = Runner;
                if (y >= 24 && x is 18 or 21) floors[x, y] = y == 27 ? Star : Velvet;
            }
            for (var y = 28; y <= 30; y++)
            for (var x = 18; x <= 21; x++)
                floors[x, y] = x is 19 or 20 ? Runner : y == 30 ? Star : Velvet;
            for (var y = 29; y <= 30; y++)
            for (var x = 11; x <= 17; x++)
                floors[x, y] = Stone;
            for (var y = 11; y < 28; y++)
            {
                Wall(12, y, 0);
                Wall(28, y, 0);
            }
            for (var x = 12; x < 28; x++)
            {
                Wall(x, 11, 1);
                Wall(x, 28, 1);
            }
            for (var x = 28; x < 32; x++)
            {
                for (var y = 18; y < 22; y++) floors[x, y] = Mosaic;
                Wall(x, 18, 1);
                Wall(x, 22, 1);
            }
            for (var y = 18; y < 22; y++) Wall(32, y, 0);
            for (var x = 16; x < 24; x++)
            for (var y = 12; y < 15; y++)
            {
                deck.SetFoundation(x, y, true, 2, Skirt);
                floors[x, y] = Boards;
            }
            for (var x = PromStepLeft; x < PromStepRight; x++)
            {
                deck.SetSteps(x, PromStepRow, 1);
                deck.SetTreadCovering(x, PromStepRow, new(Boards));
                deck.SetSidePattern(x, PromStepRow, LotFoundation.StepsSide, Riser);
            }
            return LotTiles.RefreshStructuralFlags(deck.WriteTo(floors.WriteTo(walls.WriteTo(site))));

            void Wall(int x, int y, int side)
            {
                walls[x, y][0] |= (byte)(1 << side);
                walls.SetStyle(x, y, side, 1);
                walls.SetPattern(x, y, 4 + side, Cover(x, y));
                int nx = x - 1 + side, ny = y - side;
                walls[nx, ny][0] |= (byte)(4 << side);
                walls.SetPattern(nx, ny, 7 - side, Cover(nx, ny));
            }

            static ushort Cover(int x, int y) => (x, y) switch
            {
                (>= 12 and < 28, >= 11 and < 28) => Panel,
                (>= 28 and < 32, >= 18 and < 22) => Glaze,
                _ => 22
            };
        }
    }

    private void FurnishPromGym(SimulationWorld current)
    {
        using var types = current.BeginSavedObjectTypeRegistrationScope();
        foreach (var tree in current.WalkOrder.Where(o => o is not XPerson && o.Position.X >> 4 is >= 12 and < 32 &&
            o.Position.Y >> 4 is >= 11 and < 28).ToArray())
            if (current.ObjectById(tree.Id) == tree) current.RemoveCreatedObjectGroup(tree);
        Put(0xec5a5001, 23, 12, 4);
        Put(PromSpeaker, 16, 14, 4);
        Put(PromSpeaker, 23, 14, 4);
        Put(PromMicrophone, 19, 14, 4);
        Put(0xec5a5004, 21, 26, 4);
        Put(0xec5a500c, 16, 26, 2);
        Put(0xec5a5005, 15, 14, 4);
        Put(0xec5a5005, 24, 13, 4);
        for (int x = 17; x <= 21; x += 2)
        for (int y = 17; y <= 21; y += 2)
            Put(0x1e8b9ea7, x, y);
        Put(PromMirror, 19, 19);
        Put(PromBooth, 26, 15, 4);
        Put(0xba9dc16a, 14, 24, 2);
        Put(0x8e3520bd, 13, 18);
        Put(0xec5a5007, 13, 22);
        Put(0x068ead71, 13, 22);
        foreach (var x in new[] { 12, 27 })
        {
            foreach (var y in new[] { 11, 27 }) Put(0x9ae018bb, x, y);
            var facing = (short)(x == 12 ? 2 : 6);
            foreach (var y in new[] { 13, 16, 19, 22, 25 }) Put(0xec5a500b, x, y, facing);
        }
        foreach (var x in new[] { 14, 17, 22, 25 }) Put(0xec5a500b, x, 27);
        foreach (var x in new[] { 14, 25 }) Put(0xec5a500b, x, 11, 4);
        foreach (var y in new[] { 18, 22, 25 })
        {
            Put(0xec5a5006, 25, y);
            Put(0xec5a5008, 24, y, 2);
            Put(0xec5a5008, 26, y, 6);
        }
        Put(0x2aca7211, 27, 20, 6);
        Put(0x2c57d9f1, 30, 19, 6);
        Put(0x2c57d9f1, 30, 20, 6);
        Put(0x34fe4e17, 28, 18, 4);
        Put(0x7fbe5529, 29, 18, 4);
        Put(0x7fbe5529, 29, 21);
        Put(0xc3927fa3, 19, 27);
        Put(0xc3927fa3, 20, 27);
        foreach (var x in new[] { 17, 22 })
            Put(0xba67ead2, x, 28);
        foreach (var x in new[] { 13, 14, 15, 16, 23, 24, 25, 26 })
            Put(x is 13 or 16 or 23 or 26 ? 0x2c555ea3u : 0x65274a4fu, x, 28);
        foreach (var x in new[] { 12, 27 })
            Put(0xd5ca5425, x, 28);
        types.Commit();
        lot = LotTiles.RefreshStructuralFlags(lot!, current.WalkOrder);
        RefreshWorldRoomMaps(current, lot);

        void Put(uint guid, int x, int y, short direction = 0)
        {
            var key = unchecked((int)guid);
            var group = current.ObjectGroupFactory?.Invoke(key);
            if (group is { Count: 0 }) return;
            var item = group?[0] ?? current.ObjectFactory?.Invoke(key);
            if (item == null) return;
            if (group == null)
            {
                item.Position = new(-16, -16, 1);
                current.Add(item);
                current.InitializeCreatedObject(item);
            }
            var destination = new ObjectPosition(x * 16 + 8, y * 16 + 8, 1);
            current.FaceCreatedObject(item, group ?? [item], direction);
            if (guid == PromMirror)
            {
                item[ObjectData.Flags] |= 0x14;
                item.Attributes[0] = 1;
                item.Attributes[2] = 1;
                current.PlaceCreatedObject(item, new(20 * 16, 20 * 16, 1));
                return;
            }
            if (guid is 0xba9dc16a or PromBooth)
                foreach (var part in group ?? [item]) part[ObjectData.RoomPlacement] = 0;
            if (!current.CanPlaceObjectFromEditor(item, destination, out var surface, out var slot))
            {
                current.RemoveCreatedObjectGroup(item);
                return;
            }
            current.PlaceCreatedObjectFromEditor(item, destination, surface, slot);
            ApplyPortalWallEdits(CapturePortalWallEdits(current, item, resetToDefault: false));
            if (guid == 0x1e8b9ea7)
                foreach (var panel in group ?? [item])
                {
                    var color = ((panel.Position.X ^ panel.Position.Y) & 16) == 0 ? 0xec5a5009u : 0xec5a500au;
                    current.TrySetProductArt(panel, color);
                }
            if (guid == 0xec5a5004)
                foreach (var post in group ?? [item])
                    if (post.Position.X >> 4 is 19 or 20) post[ObjectData.Flags] |= 0x10;
            if (guid is 0x7fbe5529 or 0xec5a500b) item[ObjectData.Flags] |= 0x400;
            if (guid == 0xec5a5001)
                foreach (var footlight in (group ?? [item]).Where(part => part.Position.X >> 4 is 19 or 20))
                {
                    footlight[ObjectData.LightSource] = 1;
                    footlight[ObjectData.LightingContribution0100] = 70;
                    footlight[ObjectData.FlagField2] |= 0x400;
                }
            if (guid == PromBooth)
            {
                current[SimulationGlobal.HouseRadioStation] = 7;
                foreach (var panel in group ?? [item])
                    if (ClubMusic(panel))
                    {
                        panel.Attributes[0] = 1;
                        panel.Attributes[2] = 1;
                    }
            }
            if (guid == 0x068ead71)
            {
                item.Attributes[1] = 12;
                item.Attributes[2] = 1;
                Refresh(item, "Update Appearance");
            }
            if (guid == 0x8e3520bd)
            {
                item.Attributes[0] = 1;
                item.Attributes[3] = 12;
                Refresh(item, "Update Table Graphics");
            }
        }

        void Refresh(XObject item, string name)
        {
            if (item.TypeRecord?.BehaviorScope is BehaviorScope scope && scope.FindNamedTree(name) is short id && id != 0)
                TreeRunner.RunWithParameters(current, item, scope, id, item.ClockManagerIndex, []);
        }
    }
}
