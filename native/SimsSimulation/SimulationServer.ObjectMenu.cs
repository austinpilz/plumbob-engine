using System.Text.Json;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    private (XPerson Host, XPerson Guest, int Sequence)? ConversationChoice(XPerson actor, XObject target)
    {
        if (target is not XPerson other || !IsHouseholdPerson(actor) ||
            !(IsHouseholdPerson(other) || other[PersonData.PersonType] is 0 or 1 && other[PersonData.GreetStatus] != 0)) return null;
        if (GroupConversation.Offer(other, actor) is int join) return (other, actor, join);
        if (GroupConversation.Offer(actor, other) is int invite) return (actor, other, invite);
        return null;
    }

    private string ConversationLabel(bool invite) => language switch
    {
        3 => invite ? "Inviter à discuter" : "Participer à la discussion",
        4 => invite ? "Zum Gespräch einladen" : "Mitreden",
        5 => invite ? "Invita a conversare" : "Unisciti alla conversazione",
        6 => invite ? "Invitar a charlar" : "Unirse a la conversación",
        7 => invite ? "Uitnodigen voor gesprek" : "Meepraten",
        8 => invite ? "Invitér til samtale" : "Deltag i samtalen",
        9 => invite ? "Bjud in till samtalet" : "Delta i samtalet",
        10 => invite ? "Inviter til samtalen" : "Bli med i samtalen",
        11 => invite ? "Kutsu keskusteluun" : "Liity keskusteluun",
        14 => invite ? "Convidar para conversar" : "Entrar na conversa",
        _ => invite ? "Invite to Join" : "Join Conversation"
    };

    private ActionQueueSlot? JoinChoice(XPerson actor, XObject target)
    {
        if (world?.FanSeasons is null || target is not XPerson guest || !IsHouseholdPerson(actor) ||
            !(IsHouseholdPerson(guest) || guest[PersonData.PersonType] == 0 && guest[PersonData.GreetStatus] != 0) ||
            FanSeasons.JoinChoice(world, actor, guest) is not { Owner: { } owner } choice) return null;
        if (plugins is not null && pluginWorld is not null && !plugins.AllowInteraction(guest.Id, pluginWorld.Describe(owner),
                new(MenuIndex(choice), choice.ActionText ?? "", choice.Parameters[0], false) { FromPlayerMenu = true })) return null;
        return choice;
    }

    private (object[] Entries, XObject? Owner) ObjectMenu(XPerson actor, XObject clicked)
    {
        var target = InteractionMenus.Target(world!, clicked);
        if (world!.OffLotTransit.IsEntityOutsideLotBounds(world, clicked.Id) ||
            world.OffLotTransit.IsEntityOutsideLotBounds(world, target.Id))
            return ([], null);
        var describedTarget = pluginWorld?.Describe(target);
        var choices = InteractionMenus.Read(world, actor, clicked)
            .Select(choice => (choice, interaction: MenuIndex(choice)))
            .Where(item => plugins is null || describedTarget is null ||
                plugins.AllowInteraction(actor.Id, describedTarget, new(item.interaction, item.choice.ActionText ?? "", item.choice.Parameters[0], false) { FromPlayerMenu = true }))
            .ToArray();
        var nativeEntries = choices.Select(item => (object)new
        {
            name = item.choice.ActionText ?? throw new NotSupportedException("Native interaction name is unavailable."),
            interaction = item.interaction,
            param0 = item.choice.Parameters[0],
            global = false,
            objectID = InteractionMenus.MenuOwner(target, item.choice)?.Id,
        });
        var pluginEntries = (plugins is not null && describedTarget is not null && IsHouseholdPerson(actor)
            ? plugins.MenuEntries(actor.Id, describedTarget)
            : [])
            .Select(entry => (object)new
            {
                name = entry.Name,
                interaction = 0,
                param0 = 0,
                global = false,
                plugin = entry.PackId,
                entry = entry.Entry,
            });
        var join = JoinChoice(actor, target);
        object[] entries = BigFlash(target) || IsBouncer(night, target) ? [.. pluginEntries] : [.. nativeEntries, .. pluginEntries, .. VisitMenuEntries(actor, clicked), .. PhoneMenuEntries(actor, target)];
        if (CanPlanNightOut(actor, target))
            entries = [.. entries, new
            {
                name = "Night Out...", interaction = 0, param0 = 0, global = false, objectID = target.Id, outing = "plan"
            }];
        else if (GroupDanceTarget(actor, target))
            entries = [.. entries, new
            {
                name = "Dance Together", interaction = 0, param0 = 0, global = false, objectID = target.Id, outing = "dance"
            }];
        if (night != null || BigFlash(target))
            entries = [.. entries, .. ClubActions(actor, target).Select(c => new
            {
                name = c.Label, interaction = 0, param0 = c.Value, global = false, objectID = target.Id, outing = c.Action
            })];
        if (actor == target && world.WalkAfterMissedRide(actor) is { } walk)
            entries = [new
            {
                name = walk.ActionText, interaction = MenuIndex(walk), param0 = SimulationWorld.WalkToShift,
                global = false, objectID = actor.Id
            }, .. entries];
        if (ConversationChoice(actor, target) is { } chat)
            entries = [new
            {
                name = ConversationLabel(chat.Host == actor), interaction = 0, param0 = 0, global = false,
                objectID = target.Id, conversation = chat.Sequence
            }, .. entries];
        if (join?.Owner is { } group)
        {
            var label = registry?.Find(0x33ad9d51)?.File is { } carolers && carolers.Find(SimsEngine.Formats.ResourceType.Str, 302) is { } labels
                ? SimsEngine.Formats.StringTable.CachedLanguage(carolers, labels, language).FirstOrDefault() : null;
            entries = [.. entries, new
            {
                name = label ?? "Join", interaction = MenuIndex(join), param0 = join.Parameters[0],
                global = false, objectID = target.Id, joinObjectID = group.Id
            }];
        }
        return (entries, choices.Length > 0 ? InteractionMenus.MenuOwner(target, choices[0].choice) ?? target : entries.Length > 0 ? target : null);
    }

    private int[] HoverHighlight(JsonElement request)
    {
        if (world is null || world.ObjectById(selectedSim) is not XPerson actor ||
            !request.TryGetProperty("objectID", out var value) || !value.TryGetInt16(out var id) ||
            world.ObjectById(id) is not { } hovered)
            return [];
        return ObjectMenu(actor, hovered).Owner is { } owner
            ? MultiTileMembers(world, owner).Select(part => (int)part.Id).ToArray()
            : [];
    }
}
