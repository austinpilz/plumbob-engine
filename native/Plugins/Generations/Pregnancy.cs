using System.Globalization;
using System.Text.Json;
using SimsNative.Plugins;

namespace Local.Generations;

internal sealed class Pregnancy(uint father, int babies)
{
    public const int Trimester = 25 * 60;
    public const int Term = 3 * Trimester;
    public uint Father { get; } = father;
    public int Babies { get; set; } = babies;
    public int Minutes { get; set; }
    public int NextNausea { get; set; } = 8 * 60;
    public int Shown { get; set; } = 1;
    public int Stage => Math.Min(3, 1 + Minutes / Trimester);

    public string Write() => FormattableString.Invariant($"{Father:x8},{Babies},{Minutes},{NextNausea},{Shown}");

    public static Pregnancy? Read(string field)
    {
        if (field.Split(',') is not [var parent, var count, var time, var next, var seen] ||
            !uint.TryParse(parent, NumberStyles.HexNumber, CultureInfo.InvariantCulture, out var father) || father == 0 ||
            !int.TryParse(count, out var babies) || babies is < 1 or > 2 ||
            !int.TryParse(time, out var minutes) || minutes is < 0 or > Term ||
            !int.TryParse(next, out var nausea) || !int.TryParse(seen, out var shown)) return null;
        return new(father, babies) { Minutes = minutes, NextNausea = nausea, Shown = Math.Clamp(shown, 1, 3) };
    }
}

public sealed partial class GenerationsPlugin
{
    private int? lastHomeMinute;
    private readonly Dictionary<uint, int> retryPlacement = [];
    private PregnancyWords BabyWords => PregnancyWords.For(context.LanguageCode);
    private bool KinAvailable(PluginSimProfile? sim) =>
        sim is { Household: true, Guid: not 0, Dog: false, Cat: false, Npc: false, AtWorkOrSchool: false, Asleep: false }
        && !dying.ContainsKey(sim.Guid);

    private const string TalkToBelly = "belly-talk", RubBelly = "belly-rub", RubFullBelly = "belly-rub-late";

    private IEnumerable<(PluginMenuEntry Menu, PluginInteraction Interaction, string Label, uint Actor)> BellySocials(short simId, PluginObject target)
    {
        var lot = context.Simulation;
        if (!target.IsPerson || simId == target.ObjectId || lot.House <= 0 || lot.SimlessBuildMode || lot.AwayLot) yield break;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (people.GetValueOrDefault(target.Guid)?.Pregnancy is not { Shown: >= 2, Minutes: < Pregnancy.Term } pregnancy)
            yield break;
        var sims = lot.AllSims;
        var actor = sims.FirstOrDefault(sim => sim.ObjectId == simId);
        var mother = sims.FirstOrDefault(sim => sim.ObjectId == target.ObjectId);
        if (actor is not { Child: false } || mother is not { Child: false } ||
            !KinAvailable(actor) || !KinAvailable(mother) ||
            lot.CarriedToddlers.Any(pair => pair.Holder == simId || pair.Holder == target.ObjectId)) yield break;
        var relationship = lot.GetRelationships(simId).FirstOrDefault(link => link.TargetObjectId == target.ObjectId);
        if (relationship == null || relationship.Daily <= 15 && relationship.Lifetime <= 25 ||
            lot.GetInteractions(simId, target.ObjectId).FirstOrDefault(item => !item.Global && item.Id == 65) is not { } greeting)
            yield break;
        var (talk, rub) = PregnancyWords.Socials(context.LanguageCode);
        yield return (new(TalkToBelly, talk), greeting, talk, actor.Guid);
        if (relationship.Daily > 60 || relationship.Lifetime > 50)
            yield return (new(pregnancy.Shown == 3 ? RubFullBelly : RubBelly, rub), greeting, rub, actor.Guid);
    }

    private static int FreePlaces(IPluginSimulation lot, Dictionary<uint, Person> people)
    {
        var occupied = lot.AllSims.Where(s => s.Household)
            .Sum(s => 1 + (people.GetValueOrDefault(s.Guid)?.Pregnancy?.Babies ?? 0));
        return 8 - occupied - lot.Objects.Count(o => o.Guid == 0xc5f45aa3);
    }

    private IEnumerable<(PluginMenuEntry Menu, short Mother, short Father, short Bed)> PregnancyMenu(short simId, PluginObject target)
    {
        var lot = context.Simulation;
        if (!target.IsPerson && target.Category != 4 || target.ObjectId == simId ||
            lot.House <= 0 || lot.SimlessBuildMode || lot.AwayLot) yield break;
        var sims = lot.AllSims;
        bool Eligible(PluginSimProfile sim) => sim is { Child: false, Dog: false, Cat: false, Guid: not 0, AtWorkOrSchool: false, Asleep: false }
            && !dying.ContainsKey(sim.Guid) && (sim.Household || !sim.Npc && sim.Visitor && sim.Greeted);
        if (sims.FirstOrDefault(s => s.ObjectId == simId) is not { Household: true } actor || !Eligible(actor)) yield break;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        var bed = target.IsPerson ? (short)0 : target.ObjectId;
        foreach (var partner in sims)
        {
            if (target.IsPerson && partner.ObjectId != target.ObjectId || partner.Gender == actor.Gender || !Eligible(partner)) continue;
            var mother = actor.Gender == 1 ? actor : partner;
            var father = mother == actor ? partner : actor;
            if (!mother.Household || !people.TryGetValue(mother.Guid, out var woman) ||
                woman.Elder || woman.Pregnancy != null || woman.Days > Span.ElderStart - 5 ||
                AreRelatives(mother.Guid, father.Guid) || !lot.CanTryForBaby(mother.ObjectId, father.ObjectId, bed)) continue;
            bool Sweethearts(PluginSimProfile a, PluginSimProfile b) => lot.GetRelationships(a.ObjectId)
                .Any(r => r.TargetObjectId == b.ObjectId && (r.Crush || r.Love) && r.Daily >= 70);
            if (!Sweethearts(actor, partner) || !Sweethearts(partner, actor)) continue;
            if (FreePlaces(lot, people) < 1) yield break;
            var name = target.IsPerson ? BabyWords.Try : $"{BabyWords.Try}.../{partner.Name.Replace('/', ' ')}";
            yield return (new($"try-baby-{partner.ObjectId}", name[..Math.Min(name.Length, 64)]),
                mother.ObjectId, father.ObjectId, bed);
        }
    }

    private void RestoreMaternity(IPluginSimulation lot)
    {
        var people = PeopleStore.Read(context.NeighborhoodValues);
        foreach (var sim in lot.AllSims)
            if (people.TryGetValue(sim.Guid, out var person) && (person.Pregnancy != null || person.MaternityLeave > 0))
                ProjectMaternity(lot, sim, person);
        lastHomeMinute = lot.HomeMinute;
    }

    private static void ProjectMaternity(IPluginSimulation lot, PluginSimProfile sim, Person person)
    {
        var pregnancy = person.Pregnancy;
        var stage = pregnancy is { Minutes: >= Pregnancy.Term } ? 3 : pregnancy?.Shown ?? 0;
        lot.SetMaternity(sim.ObjectId, stage, person.MaternityLeave > 0 || pregnancy?.Stage >= 2);
    }

    private string MaternityStatus(Person person) => person.Pregnancy is { Shown: >= 2 } pregnancy
        ? "\n" + (pregnancy.Minutes >= Pregnancy.Term ? BabyWords.Labor : BabyWords.Expecting)
        : person.MaternityLeave > 0 ? "\n" + BabyWords.Leave : "";

    private void SaveCribs(int house)
    {
        var key = $"cribs.{house}";
        if (babies.Count == 0) context.NeighborhoodValues.Remove(key);
        else context.NeighborhoodValues[key] = JsonSerializer.Serialize(babies, Json);
    }

    private void RestoreCribs(IPluginSimulation lot)
    {
        if (!context.NeighborhoodValues.TryGetValue($"cribs.{lot.House}", out var saved)) return;
        if (JsonSerializer.Deserialize<PendingBaby[]>(saved, Json) is not { } records) return;
        babies.AddRange(records);
        RememberBabyNames(lot);
    }

    private bool RememberBabyNames(IPluginSimulation lot)
    {
        var changed = false;
        for (var i = 0; i < babies.Count; i++)
        {
            var baby = babies[i];
            if (lot.BabyName(baby.ObjectId, baby.Name) is { Length: > 0 } name && baby.Name != name)
            {
                babies[i] = baby with { Name = name };
                changed = true;
            }
        }
        return changed;
    }

    private void PregnancyTick(IPluginSimulation lot, List<PluginSimProfile> sims, Dictionary<uint, Person> people)
    {
        var now = lot.HomeMinute;
        var elapsed = Math.Max(0, now - (lastHomeMinute ?? now));
        lastHomeMinute = now;
        foreach (var sim in sims)
        {
            var person = people[sim.Guid];
            if (person.MaternityLeave == 0 && person.Pregnancy == null) continue;
            person.MaternityLeave = Math.Max(0, person.MaternityLeave - elapsed);
            if (person.Pregnancy is { } pregnancy && !dying.ContainsKey(sim.Guid))
            {
                pregnancy.Minutes = Math.Min(Pregnancy.Term, pregnancy.Minutes + elapsed);
                if (pregnancy.Minutes >= Pregnancy.Term) GiveBirth(lot, sim, person, pregnancy, now);
                else if (pregnancy.Stage > pregnancy.Shown && lot.TryMaternityAction(sim.ObjectId,
                    pregnancy.Stage == 2 ? PluginMaternityAction.Showing : PluginMaternityAction.Kicking,
                    pregnancy.Stage == 2 ? BabyWords.Expecting : BabyWords.Kick))
                {
                    pregnancy.Shown = pregnancy.Stage;
                    Announce(string.Format(CultureInfo.CurrentCulture, pregnancy.Stage == 2 ? BabyWords.News : BabyWords.Movement, sim.Name));
                }
                else if (pregnancy.Stage == 1 && pregnancy.Minutes >= pregnancy.NextNausea &&
                    lot.TryMaternityAction(sim.ObjectId, PluginMaternityAction.Nausea, BabyWords.Sick))
                    pregnancy.NextNausea = pregnancy.Minutes + 10 * 60;
            }
            ProjectMaternity(lot, sim, person);
        }
        foreach (var attempt in lot.TakeBabyAttempts())
        {
            if (attempt.ConceptionRoll >= 60 || attempt.Father == 0 || dying.ContainsKey(attempt.Mother) ||
                sims.FirstOrDefault(sim => sim.Guid == attempt.Mother) is not { } mother ||
                people[mother.Guid] is not { Pregnancy: null, Child: false, Elder: false } parent) continue;
            var places = FreePlaces(lot, people);
            if (places <= 0) continue;
            parent.Pregnancy = new(attempt.Father, places > 1 && attempt.TwinsRoll < 10 ? 2 : 1);
            var father = lot.AllSims.FirstOrDefault(s => s.Guid == attempt.Father);
            if (father != null && !people.ContainsKey(attempt.Father))
                people[father.Guid] = new(father.Guid) { Name = father.Name, Days = Span.ChildDays };
            ProjectMaternity(lot, mother, parent);
            lot.CelebratePregnancy(mother.ObjectId, father?.ObjectId ?? 0);
        }
    }

    private void GiveBirth(IPluginSimulation lot, PluginSimProfile mother, Person person, Pregnancy pregnancy, int now)
    {
        if (retryPlacement.TryGetValue(mother.Guid, out var retry) && now < retry) return;
        while (pregnancy.Babies > 0)
        {
            switch (lot.DeliverBaby(mother.ObjectId, pregnancy.Father, out var crib))
            {
                case PluginBirthResult.Waiting:
                    if (lot.TryMaternityAction(mother.ObjectId, PluginMaternityAction.Labor, BabyWords.Labor))
                        Announce(string.Format(CultureInfo.CurrentCulture, BabyWords.Coming, mother.Name));
                    return;
                case PluginBirthResult.NoRoom:
                    if (!retryPlacement.ContainsKey(mother.Guid)) Announce(BabyWords.Space);
                    retryPlacement[mother.Guid] = now + 5;
                    return;
                case PluginBirthResult.Born:
                    babies.RemoveAll(baby => baby.ObjectId == crib);
                    babies.Add(new(crib, mother.Guid, pregnancy.Father));
                    SaveCribs(lot.House);
                    pregnancy.Babies--;
                    break;
            }
        }
        retryPlacement.Remove(mother.Guid);
        person.Pregnancy = null;
        person.MaternityLeave = 3 * 24 * 60;
    }

    private void Announce(string text)
    {
        grownUpText = text;
        grownUpSequence++;
    }
}
