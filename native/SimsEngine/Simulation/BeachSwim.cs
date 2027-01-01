using SimsEngine.Character;

namespace SimsEngine.Simulation;

public sealed record BeachSwim(BeachRoute Route, bool Wade, short Outfit)
{
    internal const int Destination = 0x7c4;
    private const short SwimHere = -2717, WadeHere = -2718;
    private const short Swimwear = 2, ChangeTag = 101;
    public enum Phase { Approach, Change, WadeOut, PushOff, SwimOut, Rise, Float, Turn, PushBack, SwimBack, Stand, WadeBack, Dress }

    public Phase Stage { get; set; }
    public ObjectPosition? Target { get; init; }
    public float Distance { get; set; }
    public float Speed { get; set; }
    public bool Returning { get; set; }
    public float TurnDistance { get; set; }
    public float WalkDistance { get; set; }

    internal static IReadOnlyList<ActionQueueSlot> Choices(SimulationWorld world, XPerson person,
        List<ActionQueueSlot> choices, BeachRoute.Options routes)
    {
        if (choices.FirstOrDefault(c => c.ActionTree == 4096) is not { Owner: not null } walk ||
            !Eligible(world, person)) return [];

        var entries = new List<ActionQueueSlot>(2);
        if (routes.Wade != null) Add(WadeHere);
        if (routes.Swim != null) Add(SwimHere);
        return entries;

        void Add(short command)
        {
            var choice = walk.Copy();
            choice.Parameters[0] = command;
            choice.ActionText = Title(world, choice);
            choice.Flags |= 0x80;
            entries.Add(choice);
        }
    }

    internal static string Title(SimulationWorld world, ActionQueueSlot action)
    {
        var (swim, shallows) = world.Language switch
        {
            3 => ("Nager ici", "Patauger"),
            4 => ("Hier schwimmen", "Waten"),
            5 => ("Nuota qui", "Cammina in acqua"),
            6 => ("Nadar aquí", "Chapotear"),
            7 => ("Hier zwemmen", "Pootjebaden"),
            8 => ("Svøm her", "Soppe"),
            9 => ("Simma här", "Vada"),
            10 => ("Svøm her", "Vasse"),
            11 => ("Ui täällä", "Kahlaa"),
            12 => ("לשחות כאן", "לשכשך במים"),
            13 => ("Плавать здесь", "Зайти в воду"),
            14 => ("Nadar aqui", "Andar na água"),
            15 => ("ここで泳ぐ", "浅瀬で遊ぶ"),
            16 => ("Pływaj tutaj", "Brodź w wodzie"),
            17 => ("在这里游泳", "在浅水区戏水"),
            18 => ("在這裡游泳", "在淺水區戲水"),
            19 => ("ว่ายน้ำที่นี่", "เดินลุยน้ำ"),
            20 => ("여기서 수영하기", "물가에서 놀기"),
            _ => ("Swim Here", "Wade")
        };
        return action.Parameters[0] == WadeHere ? shallows : swim;
    }

    private static bool Eligible(SimulationWorld world, XPerson person) =>
        person.Youth != YouthStage.Toddler && !PersonAgeCategory.IsPet(person) &&
        person[PersonData.IsGhost] == 0 && person[PersonData.IsLivingGhost] == 0 &&
        person[PersonData.IsPersonAtWorkSchool] == 0 && person[ObjectData.Hidden] == 0 &&
        person.ToddlerCarry == null && person.NaturalDeathCaption == null &&
        person[PersonData.IsSwimming] == 0 && !world.IsPoolTile(person.Position) &&
        person.Slots is not [_, not 0, ..] && ChangeClip(world, person) != null &&
        RouteExecutor.ResolveWalkAnimation(world, person, 20) is { StandardDistance: > 0, DurationMilliseconds: > 0 } &&
        RouteExecutor.ResolveWalkAnimation(world, person, 3) != null &&
        RouteExecutor.ResolveWalkAnimation(world, person, 4) != null &&
        RouteExecutor.ResolvePoolAnimation(world, person, 20) is { StandardDistance: > 0, DurationMilliseconds: > 0 } &&
        RouteExecutor.ResolvePoolAnimation(world, person, 19) != null &&
        RouteExecutor.ResolvePoolAnimation(world, person, 3) != null &&
        RouteExecutor.ResolvePoolAnimation(world, person, 4) != null;

    internal static bool IsChoice(ActionQueueSlot? action) =>
        action is { Owner.TypeRecord.Key: Destination, ActionTree: 4096, Parameters: [SwimHere or WadeHere, ..] };

    private static AvatarAnimationClip? ChangeClip(SimulationWorld world, XPerson sim) =>
        world.AvatarAnimationTable.GetValueOrDefault(((byte)3, PersonAgeCategory.UsesChildAnimations(sim), 2));

    internal static PrimitiveResult Execute(in TreeContext context, XPerson person, ActionQueueSlot action)
    {
        var (world, _, frame) = context;
        var marker = action.Owner!;
        if (person.BeachSwim == null)
        {
            bool wade = action.Parameters[0] == WadeHere;
            if (frame.Waiting || !world.RoutingEnabled || !Eligible(world, person) || person.ActiveActionCancelRequested ||
                BeachRoute.Find(world, person, marker.Position, marker) is not { } routes ||
                (wade ? routes.Wade : routes.Swim) is not { } route)
                return PrimitiveResult.False;
            person[ObjectData.WalkStyle] = 0;
            person[ObjectData.RoutePreference] = 0;
            person.BeachSwim = new(route, wade, person[PersonData.CurrentOutfit]) { Target = marker.Position };
            world.SetObjectPosition(marker, route.Shore);
        }
        var swim = person.BeachSwim;
        if (swim.Stage == Phase.Approach)
        {
            var result = frame.Waiting ? RouteExecutor.Continue(world, person, frame, context.Stack) :
                RouteExecutor.Start(world, person, frame, marker,
                    new RoutingSlotRequest { Standing = 1, Facing = swim.Route.Direction,
                        Flags = swim.Target == null ? 0x4200u : 0x0200u }, context.Stack);
            if (result is not (PrimitiveResult.True or PrimitiveResult.False)) return result;
            if (person.ActiveActionCancelRequested || !Eligible(world, person) || person[PersonData.Sitting] != 0)
            {
                person.BeachSwim = null;
                return PrimitiveResult.False;
            }
            if (result != PrimitiveResult.True || person.Position != swim.Route.Shore || !swim.Route.Open(world, person))
            {
                if (swim.Target is { } target && BeachRoute.Find(world, person, target, marker) is { } options &&
                    (swim.Wade ? options.Wade : options.Swim) is { } clear)
                {
                    person.BeachSwim = swim with { Route = clear, Target = null };
                    world.SetObjectPosition(marker, clear.Shore);
                    person[PersonData.RouteResult] = 0;
                    return PrimitiveResult.Stop;
                }
                person.BeachSwim = null;
                return PrimitiveResult.False;
            }
            person[PersonData.RoutingComplete] = 1;
            marker[ObjectData.Flags] |= 2;
            world.NotePlacementMutation();
            swim.WalkDistance = swim.Route.WaterStart() + (swim.Wade ? .84f : 1.42f);
            swim.TurnDistance = swim.Wade ? swim.WalkDistance : swim.Route.Length;
            swim.Play(world, person, swim.Outfit == Swimwear ? Phase.WadeOut : Phase.Change);
            return PrimitiveResult.Stop;
        }
        if (swim.Step(world, person)) return PrimitiveResult.Stop;
        swim.Finish(world, person);
        return PrimitiveResult.True;
    }

    private void Play(SimulationWorld world, XPerson sim, Phase next)
    {
        Stage = next;
        sim.AnimatorPoolTile = next is >= Phase.PushOff and <= Phase.Stand && !Wade && TurnDistance > WalkDistance;
        sim[PersonData.IsSwimming] = sim.AnimatorPoolTile ? (short)1 : (short)0;
        sim.AnimatorControlState = 0;
        sim.AnimatorPracticeScaleEnabled = false;
        int index = next switch
        {
            Phase.WadeOut or Phase.WadeBack or Phase.SwimOut or Phase.SwimBack => 20,
            Phase.Turn => 4,
            Phase.Float => 3,
            _ => 19
        };
        var clip = (next is Phase.Change or Phase.Dress ? ChangeClip(world, sim) :
            RouteExecutor.ResolveWalkAnimation(world, sim, index))!;
        if (Wade && next == Phase.Float)
        {
            var touch = new AvatarAnimationSoundEvent((int)(clip.DurationMilliseconds * .32f), "", "sound", "footstep_puddle", false, false);
            clip = clip with { SoundEvents = [touch] };
        }
        var playback = new AvatarAnimationPlayback(clip, next is Phase.Rise or Phase.Stand, index == 20,
            sim.AnimatorMilliseconds);
        if (next is Phase.WadeOut or Phase.WadeBack) playback.SetPracticeScale(.76f);
        if (Wade && next == Phase.Float) playback.SetPracticeScale(.82f);
        world.BeginPrimaryAnimation(sim, playback);
        Speed = 0;
        if (index != 20) return;
        float stride = clip.StandardDistance / 3;
        if (sim.AnimatorPoolTile)
        {
            var leg = TurnDistance - WalkDistance;
            stride = leg / Math.Max(1, MathF.Round(leg / stride));
        }
        Speed = stride * 42 * playback.PracticeScale / clip.DurationMilliseconds;
        if (next is Phase.SwimBack or Phase.WadeBack) Speed = -Speed;
    }

    private bool Step(SimulationWorld world, XPerson sim)
    {
        if (sim.AnimationPlayback is not { } playing) return false;
        Returning |= sim.ActiveActionCancelRequested || sim[Motive.Energy] <= -85;
        if (Stage is Phase.Change or Phase.Dress && sim.PendingAnimationEvents.Remove(ChangeTag))
            sim[PersonData.CurrentOutfit] = Stage == Phase.Change && !Returning ? Swimwear : Outfit;
        if (Speed != 0)
        {
            float goal = Stage switch
            {
                Phase.WadeOut or Phase.SwimBack => WalkDistance,
                Phase.SwimOut => TurnDistance,
                _ => 0
            };
            Distance = Speed > 0 ? Math.Min(goal, Distance + Speed) : Math.Max(goal, Distance + Speed);
            var (x, y) = Position(Distance);
            var position = new ObjectPosition((int)MathF.Round(x), (int)MathF.Round(y), 1);
            if (sim.Position != position)
            {
                world.SetObjectPosition(sim, position);
                world.RefreshPersonRoomStateAfterMovement(sim);
            }
            sim.AnimatorRootX = x;
            sim.AnimatorRootY = y;
            if (Stage == Phase.WadeBack && !playing.BlendArrivalStride &&
                Distance <= (PersonAgeCategory.IsChild(sim) ? .4f : .52f))
            {
                playing.BlendArrivalStride = true;
                var duration = (int)MathF.Ceiling(Distance / -Speed * 42);
                playing.FadePracticeWeight(sim.AnimatorMilliseconds, sim.AnimatorMilliseconds + duration, playing.PracticeWeight, 0);
            }
            if (Distance > .65f)
            {
                sim[Motive.Fun] = Math.Min(100f, sim[Motive.Fun] + (sim.AnimatorPoolTile ? .055f : .024f));
                sim[Motive.Energy] = Math.Max(-100f, sim[Motive.Energy] - (sim.AnimatorPoolTile ? .018f : .005f));
            }
            if (Stage == Phase.WadeOut && Returning)
            {
                TurnDistance = Distance;
                Play(world, sim, Phase.Turn);
                return true;
            }
            if (Stage == Phase.SwimOut && Returning && playing.Frame < playing.Clip.FrameCount * 42f / playing.Clip.DurationMilliseconds &&
                Distance > WalkDistance + .5f) TurnDistance = Distance;
            else if (Distance != goal) return true;
        }
        else if (!playing.EndReached && !(Returning && !Wade && Stage == Phase.Float)) return true;

        switch (Stage)
        {
            case Phase.Change:
                if (Returning && sim[PersonData.CurrentOutfit] == Outfit) return false;
                Play(world, sim, Returning ? Phase.Dress : Phase.WadeOut);
                break;
            case Phase.WadeOut:
                Play(world, sim, Wade ? Phase.Float : Phase.PushOff);
                break;
            case Phase.PushOff: Play(world, sim, Phase.SwimOut); break;
            case Phase.SwimOut: Play(world, sim, Phase.Rise); break;
            case Phase.Rise: Play(world, sim, Returning ? Phase.Turn : Phase.Float); break;
            case Phase.Float: Play(world, sim, Phase.Turn); break;
            case Phase.Turn:
                sim[ObjectData.Direction] = (short)((Route.Direction + 4) & 7);
                sim.AnimatorRootDirection = sim[ObjectData.Direction];
                Play(world, sim, Wade || TurnDistance <= WalkDistance ? Phase.WadeBack : Phase.PushBack);
                sim.LastAnimationPlayback = null;
                break;
            case Phase.PushBack: Play(world, sim, Phase.SwimBack); break;
            case Phase.SwimBack: Play(world, sim, Phase.Stand); break;
            case Phase.Stand: Play(world, sim, Phase.WadeBack); break;
            case Phase.WadeBack:
                if (Outfit == Swimwear) return false;
                Play(world, sim, Phase.Dress);
                sim.LastAnimationPlayback = null;
                break;
            case Phase.Dress: return false;
        }
        return true;
    }

    private (float X, float Y) Position(float distance)
    {
        var step = Route.Axis() * (distance * 16);
        return (Route.Shore.X + step.X, Route.Shore.Y + step.Y);
    }

    public bool InWater() => Distance > 0 && Distance > Route.WaterStart() - .05f;

    public bool BlendStroke() => !Wade && TurnDistance > WalkDistance &&
        Stage is Phase.PushOff or Phase.SwimOut or Phase.Rise or Phase.SwimBack or Phase.Stand or Phase.WadeBack;

    public (float X, float Y, float Depth, float Turn) Sample(XPerson sim, float alpha)
    {
        var distance = Math.Clamp(Distance + alpha * Speed,
            Stage == Phase.SwimBack ? WalkDistance : 0, Stage == Phase.WadeOut ? WalkDistance : TurnDistance);
        var (x, y) = Position(distance);
        float submerge = Math.Clamp((distance - Route.WaterStart()) / 1.42f, 0, 1);
        float scale = PersonAgeCategory.UsesChildAnimations(sim) ? .78f : 1;
        float depth = scale * submerge * 1.27f;
        if (sim.AnimatorPoolTile || Stage == Phase.WadeBack && BlendStroke())
        {
            float fade = sim.LastAnimationPlayback?.EvaluatePracticeWeight(sim.AnimatorMilliseconds, alpha) ?? 0;
            depth *= Stage switch
            {
                Phase.PushOff => fade,
                Phase.WadeBack => 1 - fade,
                _ => 0
            };
        }
        float turn = AvatarDirection.ShortestDelta(Route.Direction, Route.Heading) * Math.Clamp(distance / .5f, 0, 1);
        return (x / 16, y / 16, depth, turn);
    }

    public void Finish(SimulationWorld world, XPerson sim)
    {
        sim.BeachSwim = null;
        if (Stage == Phase.Approach) return;
        if (sim.CurrentActionRecord?.Owner is { TypeRecord.Key: Destination } marker)
        {
            marker[ObjectData.Flags] = (short)(marker[ObjectData.Flags] & ~2);
            world.NotePlacementMutation();
        }
        if (sim.Position != Route.Shore)
        {
            world.SetObjectPosition(sim, Route.Shore);
            world.RefreshPersonPlacementCallbacksAfterMovement(sim);
        }
        sim[PersonData.IsSwimming] = 0;
        sim[PersonData.CurrentOutfit] = Outfit;
        sim.AnimatorPoolTile = false;
        sim.AnimatorRouteTransitionState = 0;
        sim.AnimatorControlState = 3;
        sim.PendingAnimationEvents.Clear();
        world.StopCurrentAnimation(sim);
    }
}
