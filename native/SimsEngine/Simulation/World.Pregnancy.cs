using SimsEngine.Content;

namespace SimsEngine.Simulation;

public sealed record PregnancyPlayback(BedVisit.Snapshot? Visit, short Father, MaternityMotion Motion,
    string? Title, int FromStage, bool BirthReady);

public readonly record struct MaternityMotion(float Walk, float Stride, float Turn, float Steps)
{
    public const int LandingTicks = 35;
    public int Landing { get; init; }

    private static int StairDirection(string? name) => name switch
    {
        "a2o-stair-climb" or "a2o-stairs-spiral-up" or "a2o-stairs-sweeping-up" => 1,
        "a2o-stair-descend" or "a2o-stairs-spiral-down" or "a2o-stairs-sweeping-down" => -1,
        _ => 0
    };

    internal static float Pace(XPerson person)
    {
        if (StairDirection(person.AnimationPlayback?.Clip.Name) != 0)
            return person.MaternityStage == 2 ? .87f : .74f;
        if (person.NativeRoute != null) return person.MaternityStage == 2 ? .94f : .85f;
        return 1f;
    }

    internal MaternityMotion Advance(XPerson person)
    {
        if (person.MaternityStage < 2) return default;
        var playback = person.AnimationPlayback;
        var name = playback?.Clip.Name;
        var stairs = StairDirection(name);
        var free = person.CarryAnimationPlayback == null && person.ToddlerCarry == null && !person.AnimatorPoolTile &&
            person[PersonData.IsSwimming] == 0 && person[PersonData.Sitting] == 0;
        var turning = name != null && (name.StartsWith("a2o-standing-turn-", StringComparison.Ordinal) ||
            name.StartsWith("a2o-walking-turn-", StringComparison.Ordinal));
        var moving = free && (stairs != 0 || turning || playback is { RouteDriven: true } ||
            name?.StartsWith("a2o-standing-adjust-", StringComparison.Ordinal) == true);
        var turn = 0f;
        if (moving && turning && name != "a2o-standing-turn-0" && playback is { Clip.FrameCount: > 0 })
        {
            var phase = Math.Clamp(playback.Frame / playback.Clip.FrameCount, 0, 1);
            turn = MathF.Sin(MathF.PI * phase) * (playback.Clip.Name.Contains("-ccw", StringComparison.Ordinal) ? -1 : 1);
        }
        static float Approach(float value, float target, float step) => value + Math.Clamp(target - value, -step, step);
        return new(Approach(Walk, moving ? 1 : 0, moving ? .075f : .1f),
            Approach(Stride, moving && !turning && stairs == 0 ? 1 : 0, .11f),
            Approach(Turn, turn, .16f), Approach(Steps, moving ? stairs : 0, .12f))
        {
            Landing = name == "a2o-stairs-spiral-up" && Landing is > 0 and <= LandingTicks ? Landing - 1 : 0
        };
    }
}

public sealed partial class SimulationWorld
{
    internal const int NewbornCrib = unchecked((int)0xc5f45aa3);
    public bool PlannedBirths { get; set; }
    public List<(XPerson Mother, XPerson Father)> CompletedVisits { get; } = [];
    public Dictionary<uint, short> NewbornCribs { get; } = [];
    public Dictionary<short, PregnancyPlayback> SavedPregnancyPlayback { get; } = [];

    public PregnancyPlayback? CapturePregnancy(XPerson person)
    {
        if (!PlannedBirths) return null;
        var visit = person.BedVisit?.Capture(person);
        var father = CompletedVisits.FirstOrDefault(pair => pair.Mother == person).Father;
        var action = person.MaternityAction;
        if (visit == null && father == null && action == null && !person.BirthReady && person.MaternityMotion == default)
            return null;
        return new(visit, father?.Id ?? 0, person.MaternityMotion, action?.Title, action?.FromStage ?? 0, person.BirthReady);
    }

    public void ResumePregnancy(Func<IReadOnlyDictionary<string, AvatarAnimationClip>> clips)
    {
        PlannedBirths = true;
        foreach (var (id, state) in SavedPregnancyPlayback)
        {
            if (ObjectById(id) is not XPerson person || person[PersonData.PersonAge] < 18) continue;
            if (state.Visit is { } visit) BedVisit.Resume(this, person, visit, clips());
            if (state.Father != 0 && ObjectById(state.Father) is XPerson father)
                CompletedVisits.Add((person, father));
            if (state.Motion is { Walk: >= 0 and <= 1, Stride: >= 0 and <= 1, Turn: >= -1 and <= 1, Steps: >= -1 and <= 1 })
                person.MaternityMotion = state.Motion;
            person.BirthReady = state.BirthReady;
            if (state.Title != null && person.AnimationPlayback is { Loop: false } playing &&
                playing.Clip.Name.StartsWith("a2o-standing-loop+pregnancy-", StringComparison.Ordinal))
                person.MaternityAction = new(state.Title, playing.Clip.Name.EndsWith("-labor", StringComparison.Ordinal), state.FromStage);
        }
        SavedPregnancyPlayback.Clear();
    }

    public bool PlaceNewborn(XPerson mother, uint fatherGuid, out short crib)
    {
        crib = 0;
        var frame = new StackFrame(mother.StackObjectKey, [], [mother.StackObjectKey]);
        var context = new TreeContext(this, mother, frame);
        var saved = mother.Temporaries.ToArray();
        XObject? created = null;
        try
        {
            if (CreateObjectInstancePrimitive.Execute(context, [0xc5, 0x56, 0xf2, 0x76, 6, 0, 0, 0]) != PrimitiveResult.True ||
                ObjectByStackObject(mother, frame.StackObject) is not { } member) return false;
            created = member;
            var baby = MultiTileMembers(member).FirstOrDefault(part => part.TypeRecord?.Key == NewbornCrib);
            if (baby?.TypeRecord?.BehaviorScope is not BehaviorScope scope ||
                FindLocationForPrimitive.Execute(context, [0, 0, 5, 0, 0, 0, 0, 0]) != PrimitiveResult.True) return false;
            var father = WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == unchecked((int)fatherGuid));
            var tree = scope.FindNamedTree("create DNA");
            if (father == null && Neighbors.Values.FirstOrDefault(n => n.TypeRecordKey == unchecked((int)fatherGuid)) is { } neighbor)
            {
                var visitor = new XPerson(2, neighbor.Definition);
                neighbor.PersonData.CopyTo(visitor.PersonData, 0);
                visitor.ObjectTableEntries.AddRange([mother, visitor, baby]);
                if (!TreeRunner.RunWithParameters(this, visitor, scope, tree, 3, [1, 2, 0])) return false;
            }
            else if (!TreeRunner.RunWithParameters(this, mother, scope, tree, baby.StackObjectKey,
                         [mother.StackObjectKey, (father ?? mother).StackObjectKey, 0])) return false;
            crib = baby.Id;
            if (father != null) NamedTreeCalled?.Invoke("create DNA", baby, [mother.Id, father.Id]);
            return true;
        }
        finally
        {
            saved.CopyTo(mother.Temporaries, 0);
            if (created != null && crib == 0) RemoveCreatedObjectGroup(created);
        }
    }
}

public sealed class MaternityAction
{
    public string Title { get; }
    public int FromStage { get; }
    private readonly bool delivery;

    internal MaternityAction(string title, bool delivery, int fromStage)
    {
        Title = title;
        FromStage = fromStage;
        this.delivery = delivery;
    }

    public static bool Begin(SimulationWorld world, XPerson mother, AvatarAnimationClip clip, string title, bool delivery)
    {
        if (mother.MaternityAction != null || mother.BedVisit != null || mother[PersonData.IsGhost] != 0 ||
            mother[PersonData.IsPersonAtWorkSchool] != 0 || mother[PersonData.IsSwimming] != 0 ||
            mother.NativeOutfitTransitionActive || mother.NaturalDeathCaption != null) return false;
        if (delivery && mother.ToddlerCarry is { Child.Crib: null } pair && pair.Actor == mother)
            pair.PutDown();
        if (mother.CurrentActionRecord is { Owner: not null } current)
        {
            if (delivery && !mother.ActiveActionCancelRequested && mother[PersonData.NonInterruptible] == 0)
                world.CancelInteractionAction(mother, current.Sequence);
            return false;
        }
        if (mother.ToddlerCarry != null || mother.SceneMember != null || mother.NativeRoute != null ||
            mother.NativeRouteParents.Count != 0 || mother[Motive.SleepState] < 0) return false;
        if (mother[PersonData.Sitting] != 0)
        {
            if (delivery && mother.ActionQueueCurrent == mother.ActionQueueEnd &&
                mother.AnimationPlayback?.Clip.Name.StartsWith("a2o-idle-sit-", StringComparison.Ordinal) == true)
            {
                ReadOnlySpan<int> exits = [0, 2, -2, 4, 1, -1, 3, -3];
                foreach (var side in exits)
                {
                    var (dx, dy) = LotGeometry.FootprintOffset((short)(mother[ObjectData.Direction] + side));
                    var at = mother.Position;
                    var target = at with { X = at.X + dx, Y = at.Y + dy };
                    if (world.CanPlaceObject(mother, target) && world.StartDirectPositionRoute(mother, target)) break;
                }
            }
            return false;
        }
        if (mother[ObjectData.ContainerId] > 0 || !world.IsIdleInMainLoop(mother) && !world.IsIdling(mother)) return false;
        world.RestartIdle(mother, true);
        world.StopReachAnimation(mother);
        mother.MaternityAction = new(title, delivery, mother.MaternityStage);
        mother.AnimatorControlState = 0;
        mother.AnimatorPracticeScaleEnabled = false;
        world.BeginPrimaryAnimation(mother, new(clip with { Events = [] }, false, false, mother.AnimatorMilliseconds));
        if (mother.LastAnimationPlayback is { } previous)
            previous.FadePracticeWeight(mother.AnimatorMilliseconds, mother.AnimatorMilliseconds + 550, previous.PracticeWeight, 0f);
        return true;
    }

    internal void Tick(SimulationWorld world, XPerson mother)
    {
        if (mother.AnimationPlayback is { EndReached: false }) return;
        if (delivery) mother.BirthReady = true;
        world.StopReachAnimation(mother);
        world.RestartIdle(mother, true);
        mother.MaternityAction = null;
    }
}
