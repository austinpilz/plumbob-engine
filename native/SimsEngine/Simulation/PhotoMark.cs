using SimsEngine.Character;

namespace SimsEngine.Simulation;

public sealed class PhotoMark(XPerson person, int x, int y, string pose)
{
    public XPerson Model => person;
    public bool Posing => person.AnimationPlayback?.Clip.Name == pose;
    public int X => x;
    public int Y => y;
    public int? Sequence { get; set; }
    public int RetryAfter { get; set; }
    private const string Start = "a2o-photoshootee-sand-start";
    private const string Pause = "a2o-photoshootee-sand-ready-idle";
    private const string Stop = "a2o-photoshootee-sand-stop";

    public static bool Installed(IReadOnlyDictionary<string, AvatarAnimationClip> clips) =>
        clips.ContainsKey(Start) && clips.ContainsKey(Pause) && clips.ContainsKey(Stop);

    public bool Arriving(ObjectPosition camera)
    {
        if (person.NativeRoute is not { } route) return false;
        if (Sequence.HasValue && person.CurrentActionRecord?.Sequence == Sequence && !route.LookTowardsFollow &&
            route.Destination.X >> 4 == x && route.Destination.Y >> 4 == y)
        {
            person[ObjectData.RoutePreference] = 0;
            var heading = AvatarDirection.Toward(camera.X - route.Destination.X, camera.Y - route.Destination.Y);
            var facing = AvatarDirection.ToObjectDirection(heading);
            if (route.Slot.Facing != facing || route.ArrivalFacing != facing)
            {
                route.Slot.Facing = facing;
                person.NativeRoute = route with { ArrivalFacing = facing };
            }
        }
        return true;
    }

    public bool Ready(SimulationWorld world, IReadOnlyDictionary<string, AvatarAnimationClip> clips)
    {
        if (person.PhotoMark == this)
        {
            if (person.AnimationPlayback?.Clip.Name == Pause) return true;
            if (person.AnimationPlayback?.EndReached != false) Wait(world, clips);
            return false;
        }
        if (person.NativeRouteParents.Count != 0 || !world.IsIdleInMainLoop(person) && !world.IsIdling(person)) return false;
        world.RestartIdle(person, true);
        person.PhotoMark = this;
        person.AnimatorControlState = 0;
        person.AnimatorPracticeScaleEnabled = false;
        Begin(world, clips[Start]);
        return false;
    }

    private void Wait(SimulationWorld world, IReadOnlyDictionary<string, AvatarAnimationClip> clips) =>
        world.BeginPrimaryAnimation(person, new(clips[Pause], false, true, person.AnimatorMilliseconds));

    private void Begin(SimulationWorld world, AvatarAnimationClip clip)
    {
        world.BeginPrimaryAnimation(person, new(clip, false, false, person.AnimatorMilliseconds));
        person.LastAnimationPlayback = null;
    }

    public void Stand(SimulationWorld world, IReadOnlyDictionary<string, AvatarAnimationClip> clips) => Begin(world, clips[Stop]);

    public bool Finish(SimulationWorld world, IReadOnlyDictionary<string, AvatarAnimationClip> clips)
    {
        if (person.AnimationPlayback?.Clip.Name != pose) return true;
        if (!person.AnimationPlayback.EndReached) return false;
        Wait(world, clips);
        return true;
    }

    public void Pose(SimulationWorld world, IReadOnlyDictionary<string, AvatarAnimationClip> clips) =>
        Begin(world, clips[pose]);

    public void Release(SimulationWorld world)
    {
        if (world.ObjectById(person.Id) != person) return;
        if (Sequence is int sequence) world.CancelInteractionAction(person, sequence);
        if (person.PhotoMark != this) return;
        world.StopReachAnimation(person);
        world.RestartIdle(person, true);
        person.PhotoMark = null;
    }
}
