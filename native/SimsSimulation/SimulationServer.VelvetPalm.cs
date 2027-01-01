using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private bool originalPalmSite;
    private bool VacantPalmSite => originalPalmSite && canEditVenue && venue == null && !lotValuationEdited && undoStack.Count == 0;
    private sealed record ClubBuildState(SimulationWorld World, IffFile Lot, LotVenue? Venue, int? ViewLevel = null);
    private sealed record NightclubBuild(ClubBuildState Before, ClubBuildState After) : IBuildHistoryEntry
    {
        public int Charge => 0;
    }

    private bool OriginalPalmSite(IffFile source)
    {
        if (house != 23 || !canEditVenue) return false;
        string template = Path.Combine(game, "TemplateDowntown", "House23.iff");
        return File.Exists(template) && source.Bytes.Span.SequenceEqual(File.ReadAllBytes(template));
    }

    private void RestoreClubBuild(ClubBuildState state)
    {
        ClearCutaway();
        RemoveTileCursor();
        world = state.World;
        lot = state.Lot;
        venue = state.Venue;
        if (state.ViewLevel is int restoredLevel) viewLevel = restoredLevel;
        world.SetNightLighting(venue != null);
        if (viewerScale != 0) world[SimulationGlobal.ZoomLevelSML] = viewerScale;
        world[SimulationGlobal.Mode] = viewerMode;
        lotValuationEdited = venue != null;
        FlushPendingLotUpdates(world);
    }

    private void BuildVelvetPalm(LotVenue next)
    {
        if (world == null || lot == null || !VacantPalmSite)
            throw new InvalidOperationException("The Velvet Palm needs the vacant lot Downtown.");
        var before = new ClubBuildState(world, lot, venue);
        var setup = WorldBootstrap.Load(game, lot.Source, language, () => speed == 0, house,
            userDataPath: Neighborhoods.UserData(profile), preloadedLot: lot, preloadedNeighborhood: neighborhood,
            existingRegistry: registry, scoreAutonomy: ScoreAutonomyChoice, directsAutonomy: DirectsAutonomyForPerson,
            selectAutonomy: SelectAutonomyChoice);
        var current = setup.World;
        current[SimulationGlobal.SimlessBuildMode] = 1;
        HydrateTypeAttributesFromNeighborhood(current, lot, neighborhood);
        current.UiTextFile ??= registry?.UiText;
        InitializeWorldCallbacks(current);
        AttachNoticeListener(current);
        AttachTutorialFlash(current);
        if (global != null) current.AutonomyHost = BuildAutonomyHost(current, global, house);
        try
        {
            RestoreClubBuild(new(current, setup.Lot, next));
            FurnishVelvetPalm(current, setup.Lot);
            FlushPendingLotUpdates(current);
            undoStack.Push(new NightclubBuild(before, new(current, lot!, next)));
            redoStack.Clear();
        }
        catch
        {
            RestoreClubBuild(before);
            throw;
        }
    }

    private void FurnishVelvetPalm(SimulationWorld current, IffFile site)
    {
        foreach (var item in current.WalkOrder.ToArray())
        {
            if ((item.Position.X >> 4) is < 10 or > 41 || (item.Position.Y >> 4) is < 1 or > 41 ||
                current.ObjectById(item.Id) == null) continue;
            if (item.MultiTileMasterId != 0 && current.ObjectById(item.MultiTileMasterId) is { } master)
                current.RemoveCreatedObjectGroup(master);
            else current.Remove(item.Id);
        }
        var flooring = FloorCatalog.DynamicEntries(game);
        var paper = WallpaperCatalog.DynamicEntries(game);
        var materials = new Dictionary<string, ushort>(StringComparer.OrdinalIgnoreCase);
        ushort Pattern(string file)
        {
            if (materials.TryGetValue(file, out var value)) return value;
            bool wall = file.EndsWith(".wll", StringComparison.OrdinalIgnoreCase);
            var catalog = wall ? paper : flooring;
            var entry = catalog.FirstOrDefault(e => string.Equals(e.FileName, file, StringComparison.OrdinalIgnoreCase))
                ?? throw new InvalidOperationException("The Velvet Palm is missing a floor or wall covering.");
            var type = ResourceType.Parse(wall ? "WALm" : "FLRm");
            var (index, map) = ResolveDynamicLotMaterial(site, type, entry.PatternId, catalog, null);
            if (map != null) site = SceneExporter.WriteLotMaterialMap(site, type, wall ? "mLAW" : "mRLF", map);
            return materials[file] = checked((ushort)index);
        }

        var walls = LotWalls.Read(site, 1);
        var floors = LotFloors.Read(site, 1);
        var slab = LotFoundation.Empty();
        var fixtures = new VelvetPalm(walls, floors, slab, Pattern).Build();
        var upperWalls = LotWalls.Read(site, 2);
        var upperFloors = LotFloors.Read(site, 2);
        var upper = new VelvetPalm(upperWalls, upperFloors, slab, Pattern, 2).UpperStory();
        site = upperWalls.WriteTo(upperFloors.WriteTo(site));
        var terraceWalls = LotWalls.Read(site, 3);
        var terraceFloors = LotFloors.Read(site, 3);
        var terrace = new VelvetPalm(terraceWalls, terraceFloors, slab, Pattern, 3).RoofDeck();
        site = terraceWalls.WriteTo(terraceFloors.WriteTo(site));
        lot = LotTiles.RefreshStructuralFlags(slab.WriteTo(floors.WriteTo(walls.WriteTo(VelvetPalm.Roof(site)))), current.WalkOrder);
        RefreshWorldRoomMaps(current, lot);
        foreach (var (guid, x, y, facing, level) in fixtures.Concat(upper).Concat(terrace))
        {
            if (guid == VelvetPalm.HighSociety)
            {
                var ball = current.ObjectFactory?.Invoke(unchecked((int)guid))
                    ?? throw new InvalidOperationException("The disco ball is missing.");
                ball.Position = new(-16, -16, 1);
                current.Add(ball);
                current.InitializeCreatedObject(ball);
                ball[ObjectData.Flags] |= 0x14;
                ball.Attributes[0] = ball.Attributes[2] = 1;
                current.PlaceCreatedObject(ball, new(x * 16, y * 16, 1));
                continue;
            }
            var position = new ObjectPosition((short)(x * 16 + 8), (short)(y * 16 + 8), level);
            var item = CreateAndPlaceBuildObject(current, guid, position, facing, null);
            if (guid == VelvetPalm.BrassSconce && (level == 2 || x == 14 || y == 38))
            {
                item[ObjectData.LightSource] = 1;
                item[ObjectData.LightingContribution0100] = 70;
                item[ObjectData.FlagField2] |= 0x400;
            }
            var shade = guid switch
            {
                0x0bfdfb2a => "Deep plum",
                0xcaf38382 => "Rich berry",
                _ => null
            };
            if (shade == null) continue;
            var paint = MaterialFinish.Paint(0, FinishPalette.Colours[FinishPalette.Named(shade)].Rgb, 0);
            foreach (var member in MultiTileMembers(current, item)) member.Recolour = paint;
        }
    }
}
