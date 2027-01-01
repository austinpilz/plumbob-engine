using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private const string FirstPose = "a2o-photoshootee-sand-scene-clothing1-artistic";
    private const string SecondPose = "a2o-photoshootee-sand-scene-clothing1-energetic";
    private PhotoShoot? photoShoot;

    private sealed record PhotoShoot(short Camera, ObjectPosition Position, short Direction, int Start, PhotoMark[] Marks)
    {
        public bool Includes(short sim) => Marks[0].Model.Id == sim || Marks.Length == 2 && Marks[1].Model.Id == sim;
        public int? Posing { get; set; }
        public int? Exposure { get; set; }
        public bool Leaving { get; set; }
    }

    private static bool BigFlash(XObject item) => item.TypeRecord?.Key == unchecked((int)VelvetPalm.BigFlash);

    private IEnumerable<ClubAction> PhotoActions(XPerson actor, XObject camera)
    {
        if (world is not { } current || WorldBusy() || !IsHouseholdPerson(actor)) yield break;
        if (photoShoot is { } shoot)
        {
            if (shoot.Camera == camera.Id && shoot.Includes(actor.Id) && shoot.Exposure == null)
                yield return new("Cancel Picture", "stopPhoto");
            yield break;
        }
        bool Ready(XPerson p) => AvailableAdult(p) && p[PersonData.CensorshipFlags] == 0 &&
            night?.Contest?.HasDancer(p[PersonData.NeighborId]) != true;
        var clips = AvatarAnimations.GetCatalog(game, registry);
        if (!Ready(actor) || !PhotoMark.Installed(clips) || !clips.ContainsKey(FirstPose) || !clips.ContainsKey(SecondPose)) yield break;
        yield return new("Take Picture", "photo");
        var models = current.WalkOrder.OfType<XPerson>().Where(p => p != actor && Ready(p) &&
            (IsHouseholdPerson(p) || night?.Arrived.Contains(p[PersonData.NeighborId]) == true));
        foreach (var other in models.OrderBy(p => night?.Crowd.Contains(p[PersonData.NeighborId]) == true).Take(6))
            yield return new("Pose With.../" + current.SimDisplayName(other), "photo", other.Id);
    }

    private void StartPhotoShoot(SimulationWorld current, XPerson actor, XPerson? partner, XObject camera)
    {
        var direction = camera[ObjectData.Direction];
        var (dx, dy) = (direction & 7) switch { 0 => (0, 1), 2 => (-1, 0), 4 => (0, -1), _ => (1, 0) };
        int cx = camera.Position.X >> 4, cy = camera.Position.Y >> 4, level = camera.Position.Height;
        var room = current.RoomAtTile(cx, cy, level);
        var occupied = current.WalkOrder.Where(o => o.Position.Height == level && o != actor && o != partner)
            .Select(o => (o.Position.X >> 4, o.Position.Y >> 4)).ToHashSet();
        bool Clear(int x, int y) => x > 0 && y > 0 && x < current.ActiveLotDimension - 1 && y < current.ActiveLotDimension - 1 &&
            current.RoomAtTile(x, y, level) == room && !occupied.Contains((x, y));
        foreach (int distance in new[] { 2, 3, 1 })
        {
            int x = cx + distance * dx, y = cy + distance * dy;
            int ax = partner == null ? x : x - dy, ay = partner == null ? y : y + dx;
            int px = x + dy, py = y - dx;
            if (!Clear(ax, ay) || partner != null && (!Clear(x, y) || !Clear(px, py))) continue;
            PhotoMark[] marks = partner == null ? [new(actor, x, y, FirstPose)] :
                [new(actor, ax, ay, FirstPose), new(partner, px, py, SecondPose)];
            foreach (var mark in marks)
            {
                var model = mark.Model;
                CancelDanceRequest(model);
                LeaveDanceFloor(current, model);
                if (PerformingOn(model) != null) LeaveStage(current, model);
            }
            photoShoot = new(camera.Id, camera.Position, direction, current.Clock.Ticks, marks);
            pluginWorld?.TryShowSimBalloon(actor.Id, PluginBalloonStyle.Speech, camera.Id);
            return;
        }
        throw new InvalidOperationException("There’s no room in front of the camera.");
    }

    private void StopPhotoShoot(SimulationWorld current)
    {
        if (photoShoot is not { } shoot) return;
        photoShoot = null;
        if (current.ObjectById(shoot.Camera) is { } camera && BigFlash(camera)) camera[ObjectData.Graphic] = 0;
        foreach (var mark in shoot.Marks) mark.Release(current);
        if (shoot.Exposure != null) Write(new { type = "showClubPhoto", house });
    }

    private bool ReadyForPicture(SimulationWorld current, PhotoShoot shoot, PhotoMark mark)
    {
        var sim = mark.Model;
        if (sim.PhotoMark == mark) return mark.Ready(current, AvatarAnimations.GetCatalog(game, registry));
        if (mark.Arriving(shoot.Position)) return false;
        if (sim.CurrentActionRecord?.Owner != null || sim.ActionQueueEnd != sim.ActionQueueCurrent ||
            sim.PendingActionRequests.Count != 0 || !AvailableAdult(sim)) return false;
        mark.Sequence = null;
        if (sim.Position.X >> 4 == mark.X && sim.Position.Y >> 4 == mark.Y &&
            sim.Position.Height == shoot.Position.Height && sim[PersonData.Sitting] == 0)
            return mark.Ready(current, AvatarAnimations.GetCatalog(game, registry));
        if (current.Clock.Ticks >= mark.RetryAfter)
        {
            mark.Sequence = pluginWorld?.QueueWalk(sim, mark.X, mark.Y, shoot.Position.Height, "Take Picture", false, walk: true);
            mark.RetryAfter = current.Clock.Ticks + 90;
        }
        return false;
    }

    private void RunPhotoShoot(SimulationWorld current, PhotoShoot shoot)
    {
        int now = current.Clock.Ticks;
        if (current.ObjectById(shoot.Camera) is not { } camera || !BigFlash(camera) || camera.Position != shoot.Position ||
            camera[ObjectData.Direction] != shoot.Direction || now - shoot.Start > 1500 ||
            shoot.Marks.Any(m => current.ObjectById(m.Model.Id) != m.Model || m.Model[PersonData.CensorshipFlags] != 0))
        {
            StopPhotoShoot(current);
            return;
        }
        var clips = AvatarAnimations.GetCatalog(game, registry);
        if (shoot.Posing == null)
        {
            bool ready = true;
            foreach (var mark in shoot.Marks) ready &= ReadyForPicture(current, shoot, mark);
            if (!ready) return;
            foreach (var mark in shoot.Marks) mark.Pose(current, clips);
            shoot.Posing = now;
            return;
        }
        var elapsed = now - shoot.Posing.Value;
        if (shoot.Exposure is int flash)
        {
            camera[ObjectData.Graphic] = (short)(now - flash < 6 ? 2 : 0);
            if (elapsed >= 220 || shoot.Leaving && shoot.Marks.All(m => m.Model.AnimationPlayback?.EndReached != false))
            {
                StopPhotoShoot(current);
                return;
            }
            if (shoot.Leaving) return;
            bool finished = true;
            foreach (var mark in shoot.Marks) finished &= mark.Finish(current, clips);
            if (finished)
            {
                foreach (var mark in shoot.Marks) mark.Stand(current, clips);
                shoot.Leaving = true;
            }
            return;
        }
        if (shoot.Marks.Any(m => !m.Posing))
        {
            StopPhotoShoot(current);
            return;
        }
        camera[ObjectData.Graphic] = (short)(elapsed / 10 % 2);
        var first = shoot.Marks[0].Model;
        var animation = first.AnimationPlayback!;
        if (animation.Frame < .78f * animation.Clip.FrameCount) return;
        var second = shoot.Marks.Length == 2 ? shoot.Marks[1].Model : null;
        var theme = venue?.Tonight(current.Clock.Day, current.Clock.Hour);
        var rgba = SimPortrait.NightOut(AvatarSceneGeometry.For(game, EnsureRegistry()), first, second, theme);
        if (rgba == null)
        {
            StopPhotoShoot(current);
            return;
        }
        camera[ObjectData.Graphic] = 2;
        shoot.Exposure = now;
        var caption = string.Join(" & ", shoot.Marks.Select(mark => current.SimDisplayName(mark.Model)));
        if (venue != null && theme != null) caption += $" — {theme.Title} at {venue.Title(house)}";
        if (night?.Champion is short champ && shoot.Marks.FirstOrDefault(m => m.Model[PersonData.NeighborId] == champ) is { } winner)
            caption += $"\n{current.SimDisplayName(winner.Model)} won the Dance-Off!";
        Write(new { type = "clubPhoto", house, caption, width = SimPortrait.PrintWidth, height = SimPortrait.PrintHeight, rgba });
        foreach (var mark in shoot.Marks) mark.Model[Motive.Fun] = Math.Min(100, mark.Model[Motive.Fun] + 8);
    }
}
