using System.Buffers.Binary;
using System.Globalization;

namespace SimsEngine.Simulation;

public enum WeddingStatus { None, Engaged, Married }

public static class Weddings
{
    internal const int Proposal = 8280, Proposer = 4239, Partner = 4240, Guest = 4242, CheckHunger = 8219;
    internal const short Engage = -7101, Host = -7102, CallOff = -7103;
    // Installed person socials use relationship entries 0–4. A bond is valid only on matching NBRS rows.
    private const int Bond = 5;
    private const int Promise = 0x5745, Marriage = 0x574D;

    private static int Link(NeighborState sim, short other) =>
        sim.Relationships.Count(other) <= Bond ? 0 : sim.Relationships.Get(other, Bond);

    public static WeddingStatus Status(NeighborState sim, NeighborState other)
    {
        if (sim == other || sim.PersonData[(int)PersonData.IsGhost] != 0 || other.PersonData[(int)PersonData.IsGhost] != 0)
            return WeddingStatus.None;
        var link = Link(sim, other.Id);
        if (link == 0 || link != Link(other, sim.Id)) return WeddingStatus.None;
        return link switch { Promise => WeddingStatus.Engaged, Marriage => WeddingStatus.Married, _ => WeddingStatus.None };
    }

    private static bool Committed(SimulationWorld world, NeighborState sim)
    {
        foreach (var id in sim.Relationships.Targets)
            if (Link(sim, id) is Promise or Marriage && world.Neighbors.TryGetValue(id, out var other) &&
                Status(sim, other) != WeddingStatus.None) return true;
        return false;
    }

    internal static bool CanWatch(SimulationWorld world, XPerson sim) =>
        Eligible(sim) && sim.Youth != YouthStage.Toddler && sim[PersonData.NonInterruptible] == 0 &&
        (sim[PersonData.FamilyNumber] == world.NeighborhoodFamilies?.ActiveFamilyNumber || sim[PersonData.GreetStatus] == 1);

    private static bool Eligible(XPerson sim) =>
        !PersonAgeCategory.IsPet(sim) &&
        sim[PersonData.PersonType] is 0 or 1 && sim[PersonData.IsGhost] == 0 && sim[PersonData.IsPersonAtWorkSchool] == 0 &&
        sim[ObjectData.Hidden] == 0 && sim[Motive.SleepState] >= 0 && sim.NaturalDeathCaption == null && sim.SceneMember == null &&
        sim.Trip == null && sim.ToddlerCarry == null && sim.BedVisit == null;

    private static bool InLove(NeighborState sim, NeighborState other) =>
        sim.Relationships.Count(other.Id) > 3 && sim.Relationships.Get(other.Id, 3) == 1;

    private static bool Available(SimulationWorld world, XPerson actor, XPerson partner, short choice)
    {
        if (actor == partner || !Eligible(actor) || !Eligible(partner) ||
            PersonAgeCategory.IsChild(actor) || PersonAgeCategory.IsChild(partner) ||
            world.NeighborhoodFamilies is not { ActiveFamilyNumber: > 0 } family ||
            actor[PersonData.FamilyNumber] != family.ActiveFamilyNumber ||
            partner[PersonData.FamilyNumber] != family.ActiveFamilyNumber && partner[PersonData.GreetStatus] != 1 ||
            world.ActiveLotNumber <= 0 || world.StateClass((short)world.ActiveLotNumber) != 1 ||
            !world.Neighbors.TryGetValue(actor[PersonData.NeighborId], out var first) ||
            !world.Neighbors.TryGetValue(partner[PersonData.NeighborId], out var second) || first == second ||
            actor.TypeRecord?.Key != first.TypeRecordKey || partner.TypeRecord?.Key != second.TypeRecordKey ||
            world.AreRelatives?.Invoke(unchecked((uint)first.TypeRecordKey), unchecked((uint)second.TypeRecordKey)) == true)
            return false;
        return choice switch
        {
            Engage => InLove(first, second) && first.Relationships.Get(second.Id, 0) >= 75 &&
                Link(first, second.Id) == 0 && Link(second, first.Id) == 0 && !Committed(world, first) && !Committed(world, second),
            Host => Status(first, second) == WeddingStatus.Engaged && InLove(first, second),
            CallOff => Status(first, second) == WeddingStatus.Engaged,
            _ => false
        };
    }

    private static bool Busy(XPerson sim)
    {
        if (sim.CurrentActionRecord is { ActionTree: Proposer or Partner, Owner: { } owner } && WeddingSocial.Controller(owner)) return true;
        for (var i = sim.ActionQueueCurrent; i < sim.ActionQueueEnd; i++)
            if (sim.ActionQueue[i & 7] is { ActionTree: Proposer or Partner, Owner: { } pending } && WeddingSocial.Controller(pending)) return true;
        return false;
    }

    internal static void Append(SimulationWorld world, XPerson actor, XPerson partner, ActionQueueSlot[] candidates,
        List<ActionQueueSlot> choices)
    {
        if (actor == partner || candidates.FirstOrDefault(c => c.ActionTree == Proposal) is not { } proposal ||
            !world.Neighbors.TryGetValue(actor[PersonData.NeighborId], out var first) ||
            !world.Neighbors.TryGetValue(partner[PersonData.NeighborId], out var second)) return;
        var busy = Busy(actor) || Busy(partner);
        var status = Status(first, second);
        var direct = choices.FirstOrDefault(c => c.ActionTree == Proposal);
        if (busy || Committed(world, first) || Committed(world, second))
        {
            if (direct != null) choices.Remove(direct);
            if (busy || status != WeddingStatus.Engaged) return;
        }
        var sameHome = actor[PersonData.FamilyNumber] == partner[PersonData.FamilyNumber];
        if (status == WeddingStatus.None && direct == null && !sameHome) return;
        var entry = world.EffectiveInteractions(partner)?.Interactions.FirstOrDefault(i => i.TtaIndex == proposal.RawDword10);
        if (entry is not { GuardTree: 8281, Name: { } label } || (entry.Flags & 4) == 0 ||
            partner.TypeRecord?.BehaviorScope?.Find(Proposal)?.Instructions is not [_, _, { Opcode: 42 } create, ..] ||
            world.ObjectRegistry?.Find(BinaryPrimitives.ReadUInt32LittleEndian(create.Operand)) is not { } social ||
            !WeddingSocial.Supported(social.File)) return;

        var text = WeddingWords.For(world.Language);
        if (status == WeddingStatus.Engaged)
        {
            Add(Host, text.Wedding + ".../" + text.Host);
            Add(CallOff, text.Wedding + ".../" + text.CallOff);
        }
        else Add(Engage, label[..(label.LastIndexOf('/') + 1)] + text.Engage);

        void Add(short mode, string name)
        {
            if (!Available(world, actor, partner, mode)) return;
            var option = proposal.Copy();
            option.ActionText = name;
            option.Parameters[0] = mode;
            if (mode == Host) WeddingArch.Nearest(world, actor)?.Assign(option, actor, partner);
            InteractionTestEvaluator.Evaluate(world, actor, [option], false);
        }
    }

    internal static bool Special(ActionQueueSlot action) =>
        action.ActionTree == Proposal && action.Parameters[0] is Engage or Host or CallOff;

    internal static bool Pending(XPerson sim) =>
        sim.ActionQueueCurrent != sim.ActionQueueEnd &&
        sim.ActionQueue[sim.ActionQueueCurrent & 7] is { ActionTree: Proposer or Partner, Owner: { } controller } slot &&
        slot.Parameters[0] is Engage or Host or CallOff && WeddingSocial.Controller(controller);

    internal static bool WaitForPartner(SimulationWorld world, XPerson sim, ActionQueueSlot slot)
    {
        if (slot.ActionTree is not (Proposer or Partner) || slot.Parameters[0] != Host ||
            slot.Owner is not { } controller || !WeddingSocial.Controller(controller) || slot.Secondary is not XPerson other)
            return false;
        var partner = slot.ActionTree == Partner ? sim : other;
        if (partner.CurrentActionRecord?.Owner != null || partner[Motive.Hunger] >= -25 ||
            !world.SavedExecutionStacks.TryGetValue(partner.Id, out var stack) || !stack.Frames.Any(frame => frame.TreeId == CheckHunger))
            return false;
        if (sim == partner) return true;
        return partner.AnimationPlayback switch
        {
            { Clip.Name: "a2o-hungry1" } plea => plea.Frame < plea.Clip.FrameCount * .4f,
            { Clip.Name: "a2o-hungry1start", Backwards: true } => false,
            _ => true
        };
    }

    internal static void Inherit(ActionQueueSlot source, ActionQueueSlot action, byte language)
    {
        if (!Special(source) || action.Owner == null || !WeddingSocial.Controller(action.Owner)) return;
        source.Parameters.CopyTo(action.Parameters, 0);
        var text = WeddingWords.For(language);
        action.ActionText = source.Parameters[0] switch { Engage => text.Engage, Host => text.Host, _ => text.CallOff };
        action.Flags |= 0x80;
    }

    internal static bool Valid(SimulationWorld world, XPerson actor, XPerson partner, short mode) =>
        !actor.ActiveActionCancelRequested && !partner.ActiveActionCancelRequested &&
        Available(world, actor, partner, mode);

    internal static void Finish(SimulationWorld world, XPerson actor, XPerson partner, WeddingStatus status)
    {
        if (!world.Neighbors.TryGetValue(actor[PersonData.NeighborId], out var first) ||
            !world.Neighbors.TryGetValue(partner[PersonData.NeighborId], out var second) ||
            first == second || Status(first, second) == status ||
            Link(first, second.Id) is not (0 or Promise or Marriage) ||
            Link(second, first.Id) is not (0 or Promise or Marriage)) return;
        var value = status switch { WeddingStatus.Engaged => Promise, WeddingStatus.Married => Marriage, _ => 0 };
        Write(first, second);
        Write(second, first);

        void Write(NeighborState from, NeighborState to)
        {
            var table = from.Relationships;
            if (table.Count(to.Id) <= Bond) table.Resize(to.Id, Bond + 1);
            table.Set(to.Id, Bond, value);
            world.MarkRelationshipsChanged(from, to);
        }
    }

    internal static void Announce(SimulationWorld world, XPerson actor, XPerson partner, WeddingStatus status)
    {
        var words = WeddingWords.For(world.Language);
        var title = status switch
        {
            WeddingStatus.Engaged => words.Engaged,
            WeddingStatus.Married => words.Married,
            _ => words.CallOff
        };
        var message = status switch
        {
            WeddingStatus.Engaged => words.Acceptance,
            WeddingStatus.Married => words.Celebration,
            _ => words.Ended
        };
        world.CreateMessageDialog(actor, partner, title, string.Format(CultureInfo.InvariantCulture, message,
            world.SimDisplayName(actor), world.SimDisplayName(partner)),
            world.UiTextString(142, 0) ?? "OK", null, null, awaitsResponse: false);
    }
}
