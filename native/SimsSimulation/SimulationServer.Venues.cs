using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private LotVenue? venue;
    private bool canEditVenue;
    internal sealed record ClubVisit(short House, short Actor, string Club, string Theme, string Audience, bool Open,
        bool Music, bool CanDance, string[] Friends, int Dances, int Crowd);

    private void ResetVenue(NightOut? visit = null, int? day = null)
    {
        venue = null;
        night = null;
        photoShoot = null;
        if (world != null)
            foreach (var camera in world.WalkOrder.Where(BigFlash)) camera[ObjectData.Graphic] = 0;
        clubs = null;
        originalPalmSite = false;
        canEditVenue = false;
        if (house == PromHouse) world?.SetNightLighting(true);
        if (world == null || lot == null || !LotVenue.Supports(house, world.StateClass(house) == 2)) return;
        canEditVenue = world[SimulationGlobal.SimlessBuildMode] != 0 && activeFamilyChunkId == null;
        venue = LotVenue.Read(lot);
        world.SetNightLighting(venue != null);
        originalPalmSite = OriginalPalmSite(lot);
        if (venue == null || canEditVenue || suspendedHomeLot == null) return;
        if (day.HasValue) world.Clock.RestoreProgress(world.Clock.Ticks, day.Value);
        night = visit ?? new NightOut(0, []);
        if (visit is { Bouncer: > 0 } && world.ObjectById(visit.Bouncer) is XPerson guard && IsBouncer(visit, guard))
        {
            guard.Name = "Bouncer";
            world.ClockManager.SetTickEnabled(guard, false);
            DoorAnimation(world, guard, DoorIdle);
        }
        if (visit?.Entrance != null && house is >= 21 and <= 33)
        {
            // PedMarkers 4109 rearms arrival on load. The middle marker's 4110 would move the host back to the curb.
            foreach (var marker in world.WalkOrder.Where(o => o.TypeRecord?.Key == unchecked((int)0xbc17335c)))
                if (marker.Attributes.Length > 3) marker.Attributes[3] = 0;
        }
    }

    private object? VenueState()
    {
        if (world == null) return null;
        if (night != null && venue != null)
        {
            var theme = venue.Tonight(world.Clock.Day, world.Clock.Hour);
            var selected = world.ObjectById(selectedSim) as XPerson;
            var friends = night.Guests.Prepend(night.Host).Where(id => id != 0 && id != selected?[PersonData.NeighborId]
                && world.Neighbors.ContainsKey(id)).Select(id => world.NeighborDisplayName(world.Neighbors[id])).ToArray();
            return new ClubVisit(house, selectedSim, venue.Title(house), theme.Title, theme.Audience,
                LotVenue.Open(world.Clock.Hour), world.WalkOrder.Any(ClubMusic),
                selected != null && IsHouseholdPerson(selected) && AvailableAdult(selected),
                friends, night.SharedDances.Count, world.WalkOrder.OfType<XPerson>().Count(p =>
                    p[PersonData.GreetStatus] == 1 && p[PersonData.PersonType] == 1 && p.Position.X >= 0));
        }
        if (!canEditVenue) return null;
        return new
        {
            kind = venue == null ? "community" : "nightclub",
            name = venue?.Name ?? "",
            program = venue?.Program ?? "rotate",
            vacant = VacantPalmSite,
            music = world.WalkOrder.Any(ClubMusic),
            floor = world.WalkOrder.Any(ClubFloor)
        };
    }

    private void SetLotType(JsonElement request)
    {
        EnsureLotEditingAllowed();
        if (!canEditVenue || world == null || lot == null || request.GetProperty("house").GetInt16() != house ||
            world[SimulationGlobal.SimlessBuildMode] == 0 || speed != 0 || world.HasVisibleBlockingDialog)
            throw new InvalidOperationException("Open a community lot in Buy or Build mode to change its type.");
        var type = request.GetProperty("kind").GetString();
        var next = type switch
        {
            "community" => null,
            "nightclub" => LotVenue.Create(request.GetProperty("name").GetString() ?? "", request.GetProperty("program").GetString() ?? ""),
            _ => throw new ArgumentException("Choose a lot type.")
        };
        if (next != null && request.TryGetProperty("build", out var build) && build.GetBoolean())
        {
            BuildVelvetPalm(next);
            saveDirty = true;
            Export();
            return;
        }
        if (venue == next) return;
        var lightingChanged = (venue == null) != (next == null);
        venue = next;
        saveDirty = true;
        if (lightingChanged)
        {
            world.SetNightLighting(venue != null);
            Export();
        }
    }

    private static bool ClubMusic(XObject item) => item.TypeRecord?.Key is
        0x29cb5a51 or unchecked((int)0xf82ec245) or unchecked((int)0x8bb4d5bb) or 0x1a40d92e;
    private static bool ClubFloor(XObject item) => item.TypeRecord?.Key is
        0x0420ecb1 or unchecked((int)0x928bfbd3) or unchecked((int)0xea1085e7) or unchecked((int)0xe44acfd2);
}
