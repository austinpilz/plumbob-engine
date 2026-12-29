namespace SimsEngine.Simulation;

public sealed class BedVisit
{
    public sealed record Snapshot(short Partner, short LeftBed, short RightBed, int LeftAction, int RightAction,
        bool LeftReady, bool RightReady, int Beat, int Started, bool Cancelled, string Title);

    private sealed class Side(XPerson sim, XObject bed, string suffix)
    {
        public XPerson Sim { get; } = sim;
        public XObject Bed { get; } = bed;
        public string Suffix { get; } = suffix;
        public int Sequence { get; set; }
        public bool Ready { get; set; }

        public bool Active => Sim.CurrentActionRecord is { } current && Matches(current);
        public bool Matches(ActionQueueSlot slot) => slot.Owner == Bed && slot.Sequence == Sequence;
        public ActionQueueSlot? Action
        {
            get
            {
                if (Active) return Sim.CurrentActionRecord;
                for (var i = Sim.ActionQueueCurrent; i < Sim.ActionQueueEnd; i++)
                    if (Matches(Sim.ActionQueue[i & 7])) return Sim.ActionQueue[i & 7];
                return null;
            }
        }
        public bool Waiting => Active ? !Sim.ActiveActionCancelRequested : Action != null;

        public bool Queue(SimulationWorld world, string title)
        {
            var action = new ActionQueueSlot
            {
                Person = Sim, Owner = Bed, Secondary = Bed, ActionTree = 4106, InteractionId = 0,
                ActionText = title, Threshold = 50, Flags = 0x80
            };
            if (!world.EnqueueInteractionAction(Sim, action)) return false;
            Sequence = Sim.ActionQueue[(Sim.ActionQueueEnd - 1) & 7].Sequence;
            return true;
        }
    }

    private readonly Side left, right;
    private readonly IReadOnlyDictionary<string, AvatarAnimationClip> clips;
    private readonly int started;
    private int beat;
    private bool cancelled;
    private static readonly string[] Beats = ["start", "loop", "loop", "stop-satisfied"];
    private const string Prefix = "a2o-bedd-makelove-";

    private BedVisit(Side left, Side right, IReadOnlyDictionary<string, AvatarAnimationClip> clips, int started)
    {
        this.left = left;
        this.right = right;
        this.clips = clips;
        this.started = started;
    }

    public static bool Available(SimulationWorld world, XPerson mother, XPerson father, XObject bed)
    {
        static bool Ready(XPerson sim) => sim.BedVisit == null && sim.ToddlerCarry == null && sim.SceneMember == null &&
            sim.MaternityAction == null && !sim.NativeOutfitTransitionActive && sim.NaturalDeathCaption == null &&
            sim[PersonData.IsGhost] == 0 && sim[PersonData.IsPersonAtWorkSchool] == 0 && sim[PersonData.JobData] == 0 &&
            sim[PersonData.PersonAge] >= 18 && sim[Motive.SleepState] >= 0 && !PersonAgeCategory.IsPet(sim) &&
            sim.ActionQueueEnd - sim.ActionQueueCurrent is >= 0 and < 8;
        return world.PlannedBirths && mother[PersonData.Gender] == 1 && father[PersonData.Gender] == 0 &&
            mother[PersonData.FamilyNumber] == world[SimulationGlobal.CurrentFamily] &&
            (father[PersonData.FamilyNumber] == mother[PersonData.FamilyNumber] ||
                father[PersonData.PersonType] <= 1 && father[PersonData.GreetStatus] != 0) &&
            mother.MaternityStage == 0 && mother.Manner == null && Ready(mother) && Ready(father) &&
            Sides(world, bed) != null;
    }

    private static (XObject Left, XObject Right)? Sides(SimulationWorld world, XObject bed)
    {
        if (bed[ObjectData.Category] != 4 || bed.Position.X < 0 || bed.Position.Y < 0) return null;
        XObject? left = null, right = null;
        foreach (var part in world.MultiTileMembers(bed))
        {
            if (part[ObjectData.UseCount] != 0) return null;
            if (part.Attributes is not [_, 1, var side, ..] ||
                world.EffectiveInteractions(part)?.Interactions.Any(i => i is { TtaIndex: 0, ActionTree: 4106, GuardTree: 4107 }) != true ||
                part.TypeRecord?.BehaviorScope is not Content.BehaviorScope scope || scope.FindNamedTree("_sleep") != 4112) continue;
            if (part.Slots.Any(slot => slot != 0)) return null;
            if (side == 0) left = part;
            if (side == 1) right = part;
        }
        return left == null || right == null ? null : (left, right);
    }

    public static bool Begin(SimulationWorld world, XPerson mother, XPerson father, XObject bed, string title,
        IReadOnlyDictionary<string, AvatarAnimationClip> clips)
    {
        if (!Available(world, mother, father, bed) || Sides(world, bed) is not { } pair ||
            Beats.Any(beat => !clips.ContainsKey(Prefix + beat + "l") || !clips.ContainsKey(Prefix + beat + "r"))) return false;
        static int Distance(XPerson sim, XObject side) =>
            Math.Abs(sim.Position.X - side.Position.X) + Math.Abs(sim.Position.Y - side.Position.Y);
        var swap = Distance(mother, pair.Right) + Distance(father, pair.Left) < Distance(mother, pair.Left) + Distance(father, pair.Right);
        var left = new Side(swap ? father : mother, pair.Left, "l");
        var right = new Side(swap ? mother : father, pair.Right, "r");
        if (!left.Queue(world, title)) return false;
        if (!right.Queue(world, title))
        {
            world.CancelInteractionAction(left.Sim, left.Sequence);
            return false;
        }
        mother.BedVisit = father.BedVisit = new(left, right, clips, world.Clock.Ticks);
        return true;
    }

    private Side For(XPerson sim) => sim == left.Sim ? left : right;

    internal Snapshot? Capture(XPerson person) =>
        person == left.Sim && left.Action?.ActionText is { } title && right.Action != null
            ? new(right.Sim.Id, left.Bed.Id, right.Bed.Id, left.Sequence, right.Sequence,
                left.Ready, right.Ready, beat, started, cancelled, title) : null;

    internal static void Resume(SimulationWorld world, XPerson first, Snapshot state, IReadOnlyDictionary<string, AvatarAnimationClip> clips)
    {
        if (state.Beat < 0 || state.Beat > Beats.Length + 1 || world.ObjectById(state.Partner) is not XPerson second ||
            first == second || first.BedVisit != null || second.BedVisit != null ||
            first[PersonData.PersonAge] < 18 || second[PersonData.PersonAge] < 18 ||
            world.ObjectById(state.LeftBed) is not { } l || world.ObjectById(state.RightBed) is not { } r ||
            l[ObjectData.Category] != 4 || r[ObjectData.Category] != 4 || !world.MultiTileMembers(l).Contains(r) ||
            Beats.Any(beat => !clips.ContainsKey(Prefix + beat + "l") || !clips.ContainsKey(Prefix + beat + "r"))) return;
        var left = new Side(first, l, "l") { Sequence = state.LeftAction, Ready = state.LeftReady };
        var right = new Side(second, r, "r") { Sequence = state.RightAction, Ready = state.RightReady };
        if (left.Action is not { ActionTree: 4106 } a || right.Action is not { ActionTree: 4106 } b) return;
        a.ActionText = b.ActionText = state.Title;
        first.BedVisit = second.BedVisit = new(left, right, clips, state.Started) { beat = state.Beat, cancelled = state.Cancelled };
    }

    internal bool Owns(XPerson sim, ActionQueueSlot action) => For(sim).Matches(action);
    public bool IsActive(XPerson sim) => For(sim).Active;

    internal void Check(SimulationWorld world, XPerson sim)
    {
        if (!cancelled && beat <= Beats.Length &&
            (world.Clock.Ticks - started > 3600 || !Present(left) || !Present(right)))
        {
            cancelled = true;
            Cancel(left);
            Cancel(right);
        }
        if (!For(sim).Active && !For(sim).Waiting) sim.BedVisit = null;

        bool Present(Side side) => world.ObjectById(side.Sim.Id) == side.Sim && world.ObjectById(side.Bed.Id) == side.Bed &&
            side.Waiting && side.Sim[PersonData.IsGhost] == 0 && side.Sim[PersonData.IsPersonAtWorkSchool] == 0;
        void Cancel(Side side)
        {
            if (side.Waiting && !side.Ready) world.CancelInteractionAction(side.Sim, side.Sequence);
        }
    }

    internal PrimitiveResult Together(SimulationWorld world, XPerson sim)
    {
        if (beat > Beats.Length) return PrimitiveResult.True;
        var side = For(sim);
        if (!side.Ready)
        {
            if (sim[ObjectData.ContainerId] != side.Bed.Id) cancelled = true;
            side.Ready = true;
        }
        if (cancelled && beat == 0) return PrimitiveResult.True;
        if (!left.Ready || !right.Ready) return PrimitiveResult.Stop;
        if (beat != 0 && (left.Sim.AnimationPlayback is { EndReached: false } || right.Sim.AnimationPlayback is { EndReached: false }))
            return PrimitiveResult.Stop;
        if (cancelled && beat < Beats.Length) beat = Beats.Length - 1;
        if (beat == Beats.Length)
        {
            beat++;
            if (!cancelled)
            {
                var mother = left.Sim[PersonData.Gender] == 1 ? left.Sim : right.Sim;
                var father = mother == left.Sim ? right.Sim : left.Sim;
                world.CompletedVisits.Add((mother, father));
            }
            return PrimitiveResult.True;
        }
        var name = Prefix + Beats[beat++];
        Play(left);
        Play(right);
        if (beat == 2) world.PlaySoundEvent?.Invoke("bed_play_left_vox", left.Sim.Id, true, true);
        if (beat == 3) world.PlaySoundEvent?.Invoke("bed_play_right_vox", right.Sim.Id, true, true);
        return PrimitiveResult.Stop;

        void Play(Side role)
        {
            var actor = role.Sim;
            var clip = clips[name + role.Suffix] with { Events = [] };
            if (beat == 1 && role == left)
                clip = clip with { SoundEvents = [new(960, "", "sound", "bed_tuckin_kiss", false, false)] };
            world.BeginPrimaryAnimation(actor, new(clip, false, false, actor.AnimatorMilliseconds));
            actor.AnimatorControlState = 0;
            actor.AnimatorPracticeScaleEnabled = false;
            if (beat == 2)
                SetBalloonHeadlinePrimitive.Execute(new(world, actor, new StackFrame(actor.Id, [], [])), [0, 0, 4, 5, 84, 0, 3, 1]);
        }
    }
}
