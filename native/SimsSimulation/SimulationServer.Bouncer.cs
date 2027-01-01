using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private const uint DoorStaff = 0x8f21b454;

    private static bool IsBouncer(NightOut? visit, XObject item) =>
        item is XPerson && visit?.Bouncer == item.Id && (uint?)item.TypeRecord?.Key == DoorStaff;

    private static IEnumerable<ObjectPosition> DoorPosts(SimulationWorld current, ObjectPosition entrance)
    {
        if (current.WalkOrder.Any(o => SimulationWorld.IsDoorPart(o) && o.Position.Height == 1 &&
            o.Position.X >> 4 is 12 or 13 && o.Position.Y >> 4 is 21 or 23))
        {
            yield return new(11 * 16 + 8, 24 * 16 + 8, 1);
            yield return new(11 * 16 + 8, 21 * 16 + 8, 1);
        }
        foreach (var door in current.WalkOrder.Where(o => o.Position.Height == 1 && SimulationWorld.IsDoorPart(o))
                     .OrderBy(o => Math.Abs(o.Position.X - entrance.X) + Math.Abs(o.Position.Y - entrance.Y)))
        {
            foreach (int dx in new[] { -1, 1 })
            foreach (int dy in new[] { -1, 1 })
            {
                var post = new ObjectPosition(door.Position.X + dx * 16, door.Position.Y + dy * 16, 1);
                if (current.TryGetRoomAtTile(post.X >> 4, post.Y >> 4, 1, out var room) && current.RoomIsOutside(room))
                    yield return post;
            }
        }
    }

    private const string DoorIdle = "a2o-idle-armscrossed-breathe";
    private const string DoorCheck = "a2o-idle-armscrossed-scratchchin";
    private const string DoorUncross = "a2o-idle-transition-armscrossed-armsdown";
    private const string DoorWave = "a2o-soc-greet-wave1";

    private void StaffDoor(SimulationWorld current, NightOut visit, bool open)
    {
        var staff = current.ObjectById(visit.Bouncer) as XPerson;
        if (staff == null || !IsBouncer(visit, staff))
        {
            if (!open || visit.Entrance is not { } entrance || visit.Bouncer < 0) return;
            visit.Bouncer = -1;
            var post = DoorPosts(current, entrance).FirstOrDefault(p => !current.WalkOrder.Any(o =>
                o.Position.Height == p.Height && Math.Abs(o.Position.X - p.X) < 12 && Math.Abs(o.Position.Y - p.Y) < 12));
            if (post.Height == 0 || current.ObjectFactory?.Invoke(unchecked((int)DoorStaff)) is not XPerson hire) return;
            staff = hire;
            current.Add(staff);
            current.InitializeCreatedPerson(staff);
            current.InitializeCreatedObject(staff);
            current.ClockManager.SetTickEnabled(staff, false);
            staff.Name = "Bouncer";
            staff[PersonData.PersonType] = 2;
            staff[ObjectData.Hidden] = 0;
            current.FaceCreatedObject(staff, [staff], 6);
            current.PlaceCreatedObject(staff, post);
            visit.Bouncer = staff.Id;
        }
        if (!open)
        {
            current.Remove(staff.Id);
            visit.Bouncer = 0;
            return;
        }
        current.ClockManager.SetTickEnabled(staff, false);
        if (staff.AnimationPlayback is null or { EndReached: true })
        {
            var previous = staff.AnimationPlayback;
            if (previous is { Clip.Name: DoorUncross, Backwards: false } && DoorAnimation(current, staff, DoorWave))
                visit.NextGreeting = current.Clock.Ticks + 72;
            else if (previous?.Clip.Name != DoorWave || !DoorAnimation(current, staff, DoorUncross, backwards: true))
                DoorAnimation(current, staff, DoorIdle);
        }
        else if (staff.AnimationPlayback.Loop && staff.LastAnimationPlayback == null)
        {
            if (visit.GuestListPending)
            {
                visit.GuestListPending = false;
                DoorAnimation(current, staff, DoorCheck);
            }
            else if (current.Clock.Ticks % ClubTickInterval == 0 && current.Clock.Ticks >= visit.NextGreeting)
            {
                var guest = current.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p != staff && p.Position.Height == 1 &&
                    p[ObjectData.Hidden] == 0 && visit.Arrived.Contains(p[PersonData.NeighborId]) &&
                    !visit.Greeted.Contains(p[PersonData.NeighborId]) && Math.Abs(p.Position.X - staff.Position.X) < 58 &&
                    Math.Abs(p.Position.Y - staff.Position.Y) < 58);
                if (guest != null)
                {
                    visit.Greeted.Add(guest[PersonData.NeighborId]);
                    visit.NextGreeting = current.Clock.Ticks + 72;
                    if (!DoorAnimation(current, staff, DoorUncross)) DoorAnimation(current, staff, DoorWave);
                }
            }
        }
        current.TickAvatarAnimations(staff);
    }

    private bool DoorAnimation(SimulationWorld current, XPerson staff, string name, bool backwards = false)
    {
        if (!AvatarAnimations.GetCatalog(game, EnsureRegistry()).TryGetValue(name, out var clip)) return false;
        current.BeginPrimaryAnimation(staff, new(clip, backwards, name == DoorIdle, staff.AnimatorMilliseconds));
        staff.AnimatorControlState = 0;
        return true;
    }

    private void CheckGuestList(SimulationWorld current, NightOut visit, XPerson actor, XPerson staff)
    {
        var names = current.WalkOrder.OfType<XPerson>().Where(p => p != actor && p != staff &&
            visit.Arrived.Contains(p[PersonData.NeighborId]) && p.Position.X >= 0 && p[ObjectData.Hidden] == 0 &&
            !current.RoomIsOutside(p.RoomWord84)).Select(current.SimDisplayName).Where(n => n.Length > 0).ToArray();
        if (staff.AnimationPlayback?.Clip.Name != DoorCheck) visit.GuestListPending = true;
        current.CreateMessageDialog(actor, staff, "Guest List", names.Length == 0 ? "Nobody yet." : string.Join(", ", names),
            "OK", null, null, awaitsResponse: false);
    }
}
