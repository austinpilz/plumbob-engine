using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class PluginWorld
{
    public void EnablePregnancy()
    {
        World.ResumePregnancy(() => registry() is { GameRoot: { } root } catalog
            ? AvatarAnimations.GetCatalog(root, catalog) : new Dictionary<string, AvatarAnimationClip>());
        if (World.GlobalSprites is { } sprites && sprites.Find(ResourceType.Palt, 9) != null &&
            sprites.Find(ResourceType.Spr1, PacifierIcon.Id) == null)
            World.GlobalSprites = sprites.WithAddedChunk(ResourceType.Spr1, PacifierIcon.Id, PacifierIcon.Sprite);
    }

    public int HomeMinute => World.Clock.Day * 1440 + World.Clock.Hour * 60 + World.Clock.Minute;

    private XObject? DoubleBed(XPerson mother, XPerson father, short id)
    {
        if (AwayLot || SimlessBuildMode) return null;
        if (id != 0)
            return World.ObjectById(id) is { } bed && BedVisit.Available(World, mother, father, bed) ? bed : null;
        return World.WalkOrder.Where(item => item.MultiTileMasterId == 0 && item[ObjectData.Category] == 4 &&
                BedVisit.Available(World, mother, father, item))
            .OrderBy(item => Math.Abs(item.Position.Height - mother.Position.Height))
            .ThenBy(item => Math.Abs(item.Position.X - mother.Position.X) + Math.Abs(item.Position.Y - mother.Position.Y))
            .FirstOrDefault();
    }

    public bool CanTryForBaby(short mother, short father, short bed) =>
        World.ObjectById(mother) is XPerson first && World.ObjectById(father) is XPerson second &&
        DoubleBed(first, second, bed) != null;

    public bool TryForBaby(short mother, short father, short bed, string title) =>
        registry() is { GameRoot: { } root } catalog && World.ObjectById(mother) is XPerson first &&
        World.ObjectById(father) is XPerson second && DoubleBed(first, second, bed) is { } target &&
        BedVisit.Begin(World, first, second, target, title, AvatarAnimations.GetCatalog(root, catalog));

    public IReadOnlyList<PluginBabyAttempt> TakeBabyAttempts()
    {
        var world = World;
        if (world.CompletedVisits.Count == 0) return [];
        var attempts = world.CompletedVisits.Select(pair => new PluginBabyAttempt(
            unchecked((uint)(pair.Mother.TypeRecord?.Key ?? 0)), unchecked((uint)(pair.Father.TypeRecord?.Key ?? 0)),
            (int)(world.NextRandom() % 100), (int)(world.NextRandom() % 100))).ToArray();
        world.CompletedVisits.Clear();
        return attempts;
    }

    public void SetMaternity(short simId, int stage, bool leave)
    {
        if (World.ObjectById(simId) is not XPerson sim) return;
        sim.MaternityStage = stage;
        sim.MaternityLeave = leave;
        if (stage == 0) sim.BirthReady = false;
    }

    public bool TryMaternityAction(short simId, PluginMaternityAction action, string title)
    {
        if (AwayLot || SimlessBuildMode || registry() is not { GameRoot: { } root } catalog ||
            World.ObjectById(simId) is not XPerson sim || sim.BirthReady) return false;
        var name = "a2o-standing-loop+pregnancy-" + action.ToString().ToLowerInvariant();
        return AvatarAnimations.GetCatalog(root, catalog).TryGetValue(name, out var clip) &&
            MaternityAction.Begin(World, sim, clip, title, action == PluginMaternityAction.Labor);
    }

    public PluginBirthResult DeliverBaby(short mother, uint father, out short crib)
    {
        crib = 0;
        if (AwayLot || SimlessBuildMode || World.ObjectById(mother) is not XPerson { BirthReady: true } parent)
            return PluginBirthResult.Waiting;
        return World.PlaceNewborn(parent, father, out crib) ? PluginBirthResult.Born : PluginBirthResult.NoRoom;
    }

    public void CelebratePregnancy(short mother, short father)
    {
        var source = World.ObjectById(mother) is XPerson { CurrentActionRecord.Owner: { } bed } &&
            bed[ObjectData.Category] == 4 ? bed.Id : mother;
        World.PlaySoundEvent?.Invoke("vox_baby_coo1", source, false, false);
        if (World.GlobalSprites?.Find(ResourceType.Spr1, PacifierIcon.Id) is not { } icon ||
            !icon.Data.Span.SequenceEqual(PacifierIcon.Sprite)) return;
        TryShowSimBalloon(mother, PluginBalloonStyle.None, spriteId: PacifierIcon.Id, durationTicks: 72);
        if (father != 0) TryShowSimBalloon(father, PluginBalloonStyle.None, spriteId: PacifierIcon.Id, durationTicks: 72);
    }

    public short CribOfNewborn(uint guid) => World.NewbornCribs.Remove(guid, out var id) ? id : (short)0;

    public string? BabyName(short id, string? saved)
    {
        if (World.ObjectById(id) is not { } baby || baby.TypeRecord?.Key != unchecked((int)0xc5f45aa3)) return null;
        if (string.IsNullOrEmpty(baby.Name) && !string.IsNullOrEmpty(saved)) baby.Name = saved;
        return baby.Name;
    }
}
