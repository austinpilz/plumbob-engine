using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private sealed record ClubAction(string Label, string Action, short Value = 0);

    private static bool MirrorBall(XObject target) => (uint?)target.TypeRecord?.Key is VelvetPalm.LookingGlass or VelvetPalm.HighSociety;
    private static bool Stage(XObject target) => target.TypeRecord?.Key is
        unchecked((int)VelvetPalm.GildedCage) or unchecked((int)0x9cb1bb9b);

    private static IEnumerable<XPerson> ClubPartners(SimulationWorld current, NightOut visit, XPerson actor) =>
        current.WalkOrder.OfType<XPerson>().Where(p => p != actor && visit.Arrived.Contains(p[PersonData.NeighborId]) &&
            AvailableAdult(p)).OrderBy(p => visit.Crowd.Contains(p[PersonData.NeighborId])).ThenBy(p => p.Id);

    private IEnumerable<ClubAction> ClubActions(XPerson actor, XObject target)
    {
        if (BigFlash(target))
        {
            foreach (var action in PhotoActions(actor, target)) yield return action;
            yield break;
        }
        if (night is not { } visit || world is not { } current) yield break;
        if (IsBouncer(visit, target) && IsHouseholdPerson(actor))
        {
            yield return new("Who's Inside?", "list");
            yield break;
        }
        if (Stage(target) && visit.Contest is { } contest && contest.HasStage(target.Id) &&
            IsHouseholdPerson(actor) && contest.HasDancer(actor[PersonData.NeighborId]))
        {
            yield return new("Call Off Dance-Off", "stopContest");
            yield break;
        }
        if (!(Stage(target) || MirrorBall(target) || ClubMusic(target)) || !CanDanceAtClub(actor)) yield break;
        if (MirrorBall(target))
        {
            if (visit.FloorCall.Count == 0) yield return new("Everybody Dance!", "floor");
            yield break;
        }
        if (Stage(target))
        {
            if (visit.Contest != null || OtherStage(current, target) == null || !current.WalkOrder.Any(PlayingClubMusic)) yield break;
            foreach (var other in ClubPartners(current, visit, actor)
                .Where(p => !TooTired(p) && photoShoot?.Includes(p.Id) != true)
                .OrderBy(p => PerformingOn(p) != target).ThenBy(p => PerformingOn(p) == null).Take(6))
                yield return new("Dance-Off.../" + current.SimDisplayName(other), "contest", other[PersonData.NeighborId]);
            yield break;
        }
        if (target.TypeRecord?.Key != unchecked((int)0xf82ec245) ||
            !current.WalkOrder.Any(o => PlayingClubMusic(o) && InteractionMenus.Target(current, o) == target)) yield break;
        foreach (var theme in LotVenue.Nights.Where(n => n.Station != current[SimulationGlobal.HouseRadioStation]))
            yield return new("Request.../" + theme.Genre, "request", theme.Station);
        foreach (var other in ClubPartners(current, visit, actor).Where(p => !visit.Crowd.Contains(p[PersonData.NeighborId])))
            yield return new("Dedicate a Song.../" + current.SimDisplayName(other), "dedicate", other[PersonData.NeighborId]);
    }

    private static bool PlayingClubMusic(XObject item) => ClubMusic(item) && item.Position.X >= 0 &&
        item.Attributes.Length > 0 && item.Attributes[0] == 1;

    internal static Dictionary<short, ushort>? FloorReflections(SimulationWorld world)
    {
        if (!world.Clock.NightLighting || !LotVenue.Open(world.Clock.Hour) ||
            !world.WalkOrder.Any(PlayingClubMusic)) return null;
        var balls = world.WalkOrder.Where(o => (MirrorBall(o) || (uint?)o.TypeRecord?.Key == PromMirror) && o.Attributes is [1, ..] &&
            o.Position.X >= 0 && o[ObjectData.Hidden] == 0).ToArray();
        if (balls.Length == 0) return null;
        const int rose = 2, blue = 4, green = 6, gold = 8, silver = 10;
        var station = world[SimulationGlobal.HouseRadioStation];
        var (baseColor, accent) = station switch
        {
            0 => (rose, gold),
            4 => (gold, silver),
            6 => (blue, silver),
            8 => (green, blue),
            _ => (blue, rose)
        };
        Dictionary<short, ushort>? result = null;
        foreach (var tile in world.WalkOrder)
        {
            if (!ClubFloor(tile) || tile[ObjectData.Graphic] != 0 || tile.Position.X < 0) continue;
            int distance = int.MaxValue, dx = 0, dy = 0;
            foreach (var ball in balls)
            {
                if (ball.Position.Height != tile.Position.Height || ball.RoomWord84 != tile.RoomWord84) continue;
                int x = Math.Abs(ball.Position.X - tile.Position.X) / 16;
                int y = Math.Abs(ball.Position.Y - tile.Position.Y) / 16;
                if (x + y >= distance) continue;
                distance = x + y;
                dx = x;
                dy = y;
            }
            if (distance == int.MaxValue) continue;
            var tick = world.Clock.Ticks;
            bool highlight = station switch
            {
                0 => (dx + 2 * dy + tick / 18) % 5 < 2,
                4 => (dx / 2 + dy / 2 + tick / 36) % 2 == 0,
                6 => (dx + tick / 15) % 4 == 0 || (dy + tick / 30) % 6 == 0,
                8 => (dy + (dx % 4 is 1 or 2 ? 1 : 0) + tick / 30) % 5 < 2,
                _ => (distance + tick / 24) % 5 < 2
            };
            (result ??= [])[tile.Id] = checked((ushort)(tile.Definition[(int)ObjdField.BaseGraphic] +
                (highlight ? accent : baseColor)));
        }
        return result;
    }

    private void StartClubAction(SimulationWorld current, XPerson actor, XObject target, ClubAction action)
    {
        if (BigFlash(target))
        {
            if (action.Action == "photo") StartPhotoShoot(current, actor, current.ObjectById(action.Value) as XPerson, target);
            else StopPhotoShoot(current);
            return;
        }
        var visit = night!;
        var leader = actor[PersonData.NeighborId];
        switch (action.Action)
        {
            case "list":
                CheckGuestList(current, visit, actor, (XPerson)target);
                break;
            case "floor":
                RequestDance(current, visit, leader);
                visit.FloorCall.UnionWith(visit.Crowd);
                visit.FloorCallUntil = current.Clock.Ticks + 900;
                pluginWorld?.TryShowSimBalloon(actor.Id, PluginBalloonStyle.Speech, target.Id);
                break;
            case "contest":
                var other = ClubPartners(current, visit, actor).First(p => p[PersonData.NeighborId] == action.Value);
                Challenge(current, visit, actor, other, target);
                break;
            case "stopContest":
                CancelContest(current, visit);
                break;
            case "request":
            case "dedicate":
                var partner = action.Action == "dedicate" ? ClubPartners(current, visit, actor)
                    .First(p => p[PersonData.NeighborId] == action.Value) : null;
                short station = partner == null ? action.Value : LotVenue.Nights
                    .Where(n => n.Station != current[SimulationGlobal.HouseRadioStation])
                    .MaxBy(n => 2 * partner[n.Interest] + partner[n.Trait])!.Station;
                visit.RequestedMusic = false;
                visit.RequestStation = station;
                visit.SongUntil = current.Clock.Ticks + 1200;
                TuneNightclub(current, current.WalkOrder.Where(PlayingClubMusic).ToArray(), station);
                pluginWorld?.TryShowSimBalloon(actor.Id, PluginBalloonStyle.Speech, partner?.Id ?? target.Id);
                if (partner != null)
                {
                    pluginWorld?.TryShowSimBalloon(partner.Id, PluginBalloonStyle.Thought, actor.Id);
                    RequestDance(current, visit, leader);
                }
                break;
        }
    }
}
