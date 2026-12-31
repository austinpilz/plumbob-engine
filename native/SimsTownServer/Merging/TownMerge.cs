using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsTown.Server.Merging;

/// <summary>A change to someone else's Sim that has to wait until nobody is playing them.</summary>
/// <param name="Family">The household being played elsewhere.</param>
/// <param name="Sim">Whose feelings changed, by GUID.</param>
/// <param name="Toward">Whom they feel it toward, by GUID.</param>
/// <param name="Before">The values the change started from, or null if they hadn't met.</param>
/// <param name="After">The new values, or null if the relationship ended.</param>
public sealed record HeldChange(ushort Family, uint Sim, uint Toward, int[]? Before, int[]? After);

/// <summary>Why a save can't be merged. <see cref="CanRetry"/> means it will fit once another household is free.</summary>
public sealed class MergeRefusedException(string message, bool canRetry = false) : Exception(message)
{
    public bool CanRetry { get; } = canRetry;
}

/// <param name="Town">The server's Neighborhood.iff as it stands now.</param>
/// <param name="Before">What the player's copy held after their last merged save. Differences from it are their changes.</param>
/// <param name="After">The Neighborhood.iff the player just saved.</param>
/// <param name="Family">The household they claimed.</param>
/// <param name="VacationLot">The vacation lot covered by the claim, or 0.</param>
/// <param name="BusyFamilies">Households claimed by other players.</param>
/// <param name="IsOwnSlot">True for zero-based neighbor slots reserved for this household.</param>
/// <param name="IsCatalogSlot">True for slots reserved for people from the game or custom content.</param>
/// <param name="FriendshipThreshold">How much two Sims must like each other to count as friends.</param>
public sealed record MergeInput(
    IffFile Town,
    IffFile Before,
    IffFile After,
    ushort Family,
    int VacationLot,
    IReadOnlySet<ushort> BusyFamilies,
    Func<int, bool> IsOwnSlot,
    Func<int, bool> IsCatalogSlot,
    int FriendshipThreshold = 50);

/// <param name="OwnSims">Sims whose character files this save may write.</param>
/// <param name="RemovedSims">Sims who no longer exist, whose character files should go too.</param>
/// <param name="Notes">Changes that were left out, for the server log.</param>
public sealed record MergeOutput(
    IffFile Town,
    IReadOnlyList<HeldChange> Held,
    IReadOnlySet<uint> OwnSims,
    IReadOnlySet<uint> RemovedSims,
    IReadOnlyList<string> Notes);

/// <summary>
/// Folds one household's save into the shared town.
///
/// Every save rewrites the whole Neighborhood.iff, including a stale copy of everyone else. So the file is never
/// taken as it is: each record is compared with what the player started from, and only their own changes to things
/// they're allowed to change are applied. That makes the result the same whichever household saves first.
///
/// Two parts of the file belong to the whole town:
///  - The 16 general NGBH values hold the tutorial house, tutorial progress and the house currently being played.
///    None of them mean anything on a server, so the town keeps its own.
///  - TATT holds attributes shared by every object of one type. Only values the player changed are applied, and if two
///    households change the same one, the later save wins, just as it would between two lots in the original game.
/// </summary>
public static class TownMerge
{
    private static readonly ResourceType Fami = ResourceType.Parse("FAMI");
    private static readonly ResourceType Fams = ResourceType.Parse("FAMs");
    private static readonly ResourceType Nbrs = ResourceType.Parse("NBRS");
    private static readonly ResourceType Ngbh = ResourceType.Parse("NGBH");
    private static readonly ResourceType Tatt = ResourceType.Parse("TATT");

    private const int FamilyNumberField = (int)PersonData.FamilyNumber;
    private const int LingeringHouseField = (int)PersonData.LingeringHouseNumber;

    public static MergeOutput Merge(MergeInput input)
    {
        ArgumentNullException.ThrowIfNull(input);
        return new Pass(input).Run();
    }

    /// <summary>Applies changes that waited for a household to become free. Call it once its claim has ended.</summary>
    public static IffFile ApplyHeld(IffFile town, IEnumerable<HeldChange> held, int friendshipThreshold = 50)
    {
        var (chunk, roster) = ReadRoster(town, "The town");
        var sims = roster.Entries.ToDictionary(entry => entry.Guid);
        var changed = new HashSet<uint>();
        foreach (var change in held)
        {
            // Either Sim may have died or left town in the meantime.
            if (!sims.TryGetValue(change.Sim, out var sim) || !sims.TryGetValue(change.Toward, out var toward)) continue;
            sims[change.Sim] = WithFeelings(sim, toward.NeighborId,
                Combine(change.Before, change.After, sim.Relationships.GetValueOrDefault(toward.NeighborId)));
            changed.Add(change.Sim);
            changed.Add(change.Toward);
        }
        if (changed.Count == 0) return town;
        var entries = roster.Entries.Select(entry => sims[entry.Guid]).ToArray();
        town = town.WithChunkDataResized(chunk.Type, chunk.Id, roster.WithEntries(entries).WriteChunkData(Swapped(chunk)));
        return RecountFriends(town, entries, family => family.Members.Any(changed.Contains), friendshipThreshold);
    }

    public static (IffChunk Chunk, Neighbors Roster) ReadRoster(IffFile file, string owner)
    {
        var chunk = file.OfType(Nbrs).FirstOrDefault() ?? throw new InvalidDataException($"{owner} has no list of Sims.");
        var roster = Neighbors.Read(file, chunk);
        if (roster.Entries.Select(entry => entry.Guid).Distinct().Count() != roster.Entries.Count ||
            roster.Entries.Select(entry => entry.NeighborId).Distinct().Count() != roster.Entries.Count ||
            roster.Entries.Select(entry => entry.Slot).Distinct().Count() != roster.Entries.Count)
            throw new InvalidDataException($"{owner} lists the same Sim or neighbor id twice.");
        return (chunk, roster);
    }

    public static Dictionary<ushort, Family> ReadFamilies(IffFile file)
    {
        var families = new Dictionary<ushort, Family>();
        foreach (var chunk in file.OfType(Fami))
            if (chunk.Id != 0) families.TryAdd(chunk.Id, Family.Read(file, chunk));
        return families;
    }

    private static bool Swapped(IffChunk chunk) => chunk.Data.Length > 0 && chunk.Data.Span[0] != 0;

    private static short Field(Neighbor sim, int index) => sim.PersonData is { } data && index < data.Count ? data[index] : (short)0;

    private static Neighbor WithFeelings(Neighbor sim, int toward, int[]? values)
    {
        var next = new Dictionary<int, IReadOnlyList<int>>(sim.Relationships);
        if (values is null) next.Remove(toward);
        else next[toward] = values;
        return sim with { Relationships = next };
    }

    private static bool Same(IReadOnlyList<int>? a, IReadOnlyList<int>? b) =>
        a is null ? b is null : b is not null && a.SequenceEqual(b);

    /// <summary>
    /// Applies the change from <paramref name="before"/> to <paramref name="after"/> on top of <paramref name="now"/>.
    /// Slots 0 and 2 are daily and lifetime scores, so two changes add up. Slots 1 and 3 are the crush and love flags.
    /// </summary>
    public static int[]? Combine(IReadOnlyList<int>? before, IReadOnlyList<int>? after, IReadOnlyList<int>? now)
    {
        if (Same(before, after)) return now?.ToArray();
        if (Same(before, now) || after is null) return after?.ToArray();
        var length = Math.Max(after.Count, now?.Count ?? 0);
        var result = new int[length];
        for (var index = 0; index < length; index++)
        {
            int was = before?.ElementAtOrDefault(index) ?? 0, current = now?.ElementAtOrDefault(index) ?? 0;
            var next = index < after.Count ? after[index] : was;
            result[index] = next == was ? current
                : current == was ? next
                : index is 0 or 2 ? Math.Clamp(current + next - was, -100, 100)
                : next;
        }
        return result;
    }

    private static IffFile RecountFriends(IffFile town, IReadOnlyList<Neighbor> sims, Func<Family, bool> affected, int threshold)
    {
        foreach (var chunk in town.OfType(Fami).ToArray())
        {
            if (chunk.Id == 0) continue;
            var family = Family.Read(town, chunk);
            if (!affected(family)) continue;
            var friends = SimulationWorld.CountFamilyFriends(family, new Neighbors(0, 0, sims), threshold);
            if (friends != family.Field0x120)
                town = town.WithChunkDataResized(chunk.Type, chunk.Id, family.WithFields(field0x120: friends).Write(chunk.Id));
        }
        return town;
    }

    private sealed class Pass
    {
        private readonly MergeInput input;
        private readonly List<string> notes = [];
        private readonly List<HeldChange> held = [];
        private readonly Dictionary<ushort, Family> townFamilies, beforeFamilies, afterFamilies;
        private readonly Family home, homeAfter;
        private readonly IffChunk rosterChunk;
        private readonly Neighbors townRoster;
        private readonly Dictionary<uint, Neighbor> before, after, result;
        private readonly HashSet<uint> own = [], added = [], removed = [], touched = [];
        private readonly Dictionary<ushort, Family> changedFamilies = [];

        public Pass(MergeInput input)
        {
            this.input = input;
            (rosterChunk, townRoster) = ReadRoster(input.Town, "The town");
            before = ReadRoster(input.Before, "The last merged save").Roster.Entries.ToDictionary(sim => sim.Guid);
            after = ReadRoster(input.After, "The save").Roster.Entries.ToDictionary(sim => sim.Guid);
            result = townRoster.Entries.ToDictionary(sim => sim.Guid);
            townFamilies = ReadFamilies(input.Town);
            beforeFamilies = ReadFamilies(input.Before);
            afterFamilies = ReadFamilies(input.After);
            home = townFamilies.GetValueOrDefault(input.Family) ?? throw new MergeRefusedException("That household isn't in the town anymore.");
            homeAfter = afterFamilies.GetValueOrDefault(input.Family) ?? throw new InvalidDataException("The save is missing its own household.");
        }

        public MergeOutput Run()
        {
            if (homeAfter.HouseNumber != home.HouseNumber)
                throw new InvalidDataException("The save moves the household to another lot.");
            if (homeAfter.Field0x13C != 0 && homeAfter.Field0x13C != input.VacationLot)
                throw new InvalidDataException("The save puts the household on a vacation lot it didn't claim.");

            MergeMembership();
            FindOwnSims();
            MergeSims();
            var town = input.Town;
            town = MergeRoster(town);
            town = MergeFamilies(town);
            town = MergeInventories(town);
            town = MergeTypeAttributes(town);
            NoteIgnoredChunks();
            // Friend counts depend on both sides of every friendship, so they're worked out again from the merged town.
            town = RecountFriends(town, result.Values.ToArray(), family => family.Members.Any(guid => own.Contains(guid) || touched.Contains(guid)),
                input.FriendshipThreshold);
            return new MergeOutput(town, held, own, removed, notes);
        }

        private Family CurrentFamily(ushort id) => changedFamilies.GetValueOrDefault(id) ?? townFamilies[id];

        private ushort? TownFamilyOf(uint guid)
        {
            foreach (var id in townFamilies.Keys)
                if (CurrentFamily(id).Members.Contains(guid)) return id;
            return null;
        }

        // Marriages, moving in, moving out and deaths, all measured against what the player started from.
        private void MergeMembership()
        {
            var was = beforeFamilies.GetValueOrDefault(input.Family)?.Members ?? [];
            var joined = homeAfter.Members.Except(was).ToArray();
            var left = was.Except(homeAfter.Members).ToArray();
            var members = home.Members.ToList();
            foreach (var guid in joined)
            {
                if (members.Contains(guid)) continue;
                if (TownFamilyOf(guid) is { } from)
                {
                    RequireFree(from, guid);
                    changedFamilies[from] = CurrentFamily(from).WithoutMember(guid);
                }
                members.Add(guid);
            }
            foreach (var guid in left)
            {
                members.Remove(guid);
                foreach (var (id, family) in afterFamilies)
                {
                    if (id == input.Family || !family.Members.Contains(guid)) continue;
                    if (!townFamilies.ContainsKey(id)) { notes.Add($"Family {id} was started by this save and left out."); continue; }
                    if (beforeFamilies.GetValueOrDefault(id)?.Members.Contains(guid) == true) continue;
                    RequireFree(id, guid);
                    changedFamilies[id] = CurrentFamily(id).WithMember(guid);
                }
            }
            changedFamilies[input.Family] = homeAfter.WithMembership(home.FamilyNumber, members);
            own.UnionWith(members);
            own.UnionWith(left.Where(guid => TownFamilyOf(guid) is not { } family || !input.BusyFamilies.Contains(family)));
        }

        private void RequireFree(ushort family, uint guid)
        {
            if (!input.BusyFamilies.Contains(family)) return;
            var name = after.GetValueOrDefault(guid)?.Name ?? "A Sim";
            throw new MergeRefusedException($"{name} belongs to a household someone else is playing. The move will go through once they're done.", canRetry: true);
        }

        private void FindOwnSims()
        {
            foreach (var sim in townRoster.Entries)
                if (TownFamilyOf(sim.Guid) is null && IsHouseholdGhost(sim)) own.Add(sim.Guid);
            foreach (var sim in after.Values)
            {
                if (result.ContainsKey(sim.Guid) || before.ContainsKey(sim.Guid)) continue;
                if (input.IsOwnSlot(sim.NeighborId - 1)) own.Add(sim.Guid);
                else if (own.Contains(sim.Guid))
                    throw new InvalidDataException($"{sim.Name} was given a neighbor id that isn't reserved for this household.");
            }
        }

        // Someone who died here keeps a record so they can haunt the lot. A newborn may not have joined the family yet.
        private bool IsHouseholdGhost(Neighbor sim) =>
            Field(sim, LingeringHouseField) == home.HouseNumber && home.HouseNumber != 0 || input.IsOwnSlot(sim.NeighborId - 1);

        private void MergeSims()
        {
            // Departures go first. A Sim born and lost in one sitting can leave their id to a sibling.
            foreach (var guid in before.Keys)
            {
                if (after.ContainsKey(guid) || !own.Contains(guid) || !result.TryGetValue(guid, out var gone)) continue;
                result.Remove(guid);
                removed.Add(guid);
                foreach (var other in result.Values.Where(other => other.Relationships.ContainsKey(gone.NeighborId)).ToArray())
                {
                    result[other.Guid] = WithFeelings(other, gone.NeighborId, null);
                    touched.Add(other.Guid);
                }
                foreach (var id in townFamilies.Keys)
                    if (CurrentFamily(id).Members.Contains(guid)) changedFamilies[id] = CurrentFamily(id).WithoutMember(guid);
            }
            foreach (var sim in after.Values)
            {
                if (result.TryGetValue(sim.Guid, out var current))
                {
                    if (current.NeighborId != sim.NeighborId)
                    {
                        if (own.Contains(sim.Guid)) throw new InvalidDataException($"{sim.Name} changed neighbor id.");
                        notes.Add($"{sim.Name} has a different neighbor id in this save and was left alone.");
                        continue;
                    }
                    if (own.Contains(sim.Guid)) MergeOwn(sim, current);
                    else MergeOthersFeelings(sim, current);
                }
                else if (!before.ContainsKey(sim.Guid)) Add(sim);
                // A Sim the player still has but the town doesn't was removed by another household. They stay gone.
            }
            own.ExceptWith(removed);
            foreach (var guid in own.Where(guid => !result.ContainsKey(guid)).ToArray())
            {
                notes.Add($"Sim {guid:x8} is in the family but has no record.");
                own.Remove(guid);
            }
            // The family list decides who belongs where. Keep each moved Sim's own copy of it in step.
            foreach (var guid in own.Concat(changedFamilies.Values.SelectMany(family => family.Members)).Distinct().ToArray())
            {
                if (!result.TryGetValue(guid, out var sim) || sim.PersonData is not { Count: > FamilyNumberField } data) continue;
                var family = unchecked((short)(TownFamilyOf(guid) ?? 0));
                if (data[FamilyNumberField] == family) continue;
                var next = data.ToArray();
                next[FamilyNumberField] = family;
                result[guid] = sim with { PersonData = next };
            }
        }

        private void MergeOwn(Neighbor sim, Neighbor current)
        {
            var feelings = new Dictionary<int, IReadOnlyList<int>>();
            var was = before.GetValueOrDefault(sim.Guid);
            foreach (var toward in sim.Relationships.Keys.Concat(current.Relationships.Keys).Distinct())
                if (Combine(was?.Relationships.GetValueOrDefault(toward), sim.Relationships.GetValueOrDefault(toward),
                        current.Relationships.GetValueOrDefault(toward)) is { } values)
                    feelings[toward] = values;
            result[sim.Guid] = sim with { Slot = current.Slot, Relationships = feelings };
        }

        // A friendship needs both Sims to agree, so what others came to feel about this household has to be kept.
        // Nothing else about them is: this copy of them is stale.
        private void MergeOthersFeelings(Neighbor sim, Neighbor current)
        {
            var was = before.GetValueOrDefault(sim.Guid);
            var family = TownFamilyOf(sim.Guid);
            foreach (var guid in own)
            {
                if ((after.GetValueOrDefault(guid) ?? before.GetValueOrDefault(guid)) is not { } member || !after.ContainsKey(guid)) continue;
                var old = before.ContainsKey(guid) ? was?.Relationships.GetValueOrDefault(member.NeighborId) : null;
                var next = sim.Relationships.GetValueOrDefault(member.NeighborId);
                if (Same(old, next)) continue;
                if (family is { } busy && input.BusyFamilies.Contains(busy))
                {
                    held.Add(new HeldChange(busy, sim.Guid, guid, old?.ToArray(), next?.ToArray()));
                    continue;
                }
                current = WithFeelings(current, member.NeighborId, Combine(old, next, current.Relationships.GetValueOrDefault(member.NeighborId)));
                touched.Add(sim.Guid);
            }
            result[sim.Guid] = current;
        }

        private void Add(Neighbor sim)
        {
            var slot = sim.NeighborId - 1;
            if (!input.IsOwnSlot(slot) && !input.IsCatalogSlot(slot))
            {
                notes.Add($"{sim.Name} isn't from this household and was left out.");
                return;
            }
            if (result.Values.Any(other => other.NeighborId == sim.NeighborId || other.Slot == slot))
            {
                if (own.Contains(sim.Guid)) throw new InvalidDataException($"{sim.Name}'s neighbor id is already taken.");
                notes.Add($"{sim.Name}'s neighbor id is already taken, so they were left out.");
                return;
            }
            result[sim.Guid] = sim with { Slot = slot };
            added.Add(sim.Guid);
        }

        private IffFile MergeRoster(IffFile town)
        {
            var ids = result.Values.Select(sim => (int)sim.NeighborId).ToHashSet();
            // Another household may have lost someone since this player loaded the town. Don't bring feelings about them back.
            var known = before.Values.Concat(after.Values).Select(sim => (int)sim.NeighborId).ToHashSet();
            foreach (var sim in result.Values.ToArray())
                foreach (var toward in sim.Relationships.Keys.Where(id => !ids.Contains(id) && known.Contains(id)).ToArray())
                    result[sim.Guid] = WithFeelings(result[sim.Guid], toward, null);
            var entries = result.Values.OrderBy(sim => sim.Slot).ToArray();
            var slots = Math.Max(townRoster.SlotCount, entries.Length == 0 ? 0 : entries[^1].Slot + 1);
            return town.WithChunkDataResized(rosterChunk.Type, rosterChunk.Id,
                new Neighbors(townRoster.Version, slots, entries).WriteChunkData(Swapped(rosterChunk)));
        }

        private IffFile MergeFamilies(IffFile town)
        {
            foreach (var (id, family) in changedFamilies)
                town = town.WithChunkDataResized(Fami, id, family.Write(id));
            if (input.After.Find(Fams, input.Family) is { } name)
            {
                _ = StringTable.Read(input.After, name);
                town = town.WithAddedOrReplacedChunk(Fams, input.Family, name.Data, name.Flags, name.Label);
            }
            return town;
        }

        private IffFile MergeInventories(IffFile town)
        {
            if (input.After.Find(Ngbh, 1) is not { } savedChunk) return town;
            var saved = NeighborhoodData.Read(input.After, savedChunk);
            var chunk = town.Find(Ngbh, 1);
            var current = chunk is null ? null : NeighborhoodData.Read(town, chunk);
            var inventories = current is null ? [] : new Dictionary<short, IReadOnlyList<NeighborhoodData.InventoryItem>>(current.Inventories);
            foreach (var guid in own.Concat(added))
            {
                if (!after.TryGetValue(guid, out var sim)) continue;
                if (saved.Inventories.TryGetValue(sim.NeighborId, out var items)) inventories[sim.NeighborId] = items;
                else inventories.Remove(sim.NeighborId);
            }
            foreach (var guid in removed) inventories.Remove(before[guid].NeighborId);
            var bytes = current is { Version: >= 0x40 } || current is not null && inventories.Count == 0
                ? current.WithInventories(inventories).Write(Swapped(chunk!))
                : NeighborhoodData.Write(current?.Data ?? new short[16], inventories, swap: chunk is not null && Swapped(chunk));
            return town.WithAddedOrReplacedChunk(Ngbh, 1, bytes);
        }

        private IffFile MergeTypeAttributes(IffFile town)
        {
            if (input.After.Find(Tatt, 1) is not { } savedChunk) return town;
            var saved = TypeAttributes.Read(input.After, savedChunk).AttributesByGuid;
            var started = input.Before.Find(Tatt, 1) is { } startedChunk ? TypeAttributes.Read(input.Before, startedChunk).AttributesByGuid : new Dictionary<uint, short[]>();
            var chunk = town.Find(Tatt, 1);
            var current = chunk is null ? null : TypeAttributes.Read(town, chunk);
            var merged = current is null ? [] : current.AttributesByGuid.ToDictionary(pair => pair.Key, pair => pair.Value);
            foreach (var (guid, values) in saved)
            {
                if (!own.Contains(guid) && TownFamilyOf(guid) is not null) continue;
                var was = started.GetValueOrDefault(guid) ?? [];
                var now = merged.GetValueOrDefault(guid) ?? [];
                var next = new short[Math.Max(values.Length, now.Length)];
                now.CopyTo(next, 0);
                for (var index = 0; index < values.Length; index++)
                    if (values[index] != was.ElementAtOrDefault(index)) next[index] = values[index];
                merged[guid] = next;
            }
            foreach (var guid in removed) merged.Remove(guid);
            if (chunk is null && merged.Count == 0) return town;
            var coded = chunk is not { Data.Length: > 12 } || chunk.Data.Span[12] != 0;
            return town.WithAddedOrReplacedChunk(Tatt, 1,
                TypeAttributes.Write(merged, current?.Version ?? 0x49, coded, chunk is not null && Swapped(chunk)));
        }

        private void NoteIgnoredChunks()
        {
            foreach (var chunk in input.After.Chunks)
            {
                if (chunk.Type == ResourceType.Rsmp || chunk.Type == TownSlots.ChunkType || chunk.Type == Nbrs || chunk.Type == Ngbh ||
                    chunk.Type == Tatt || chunk.Type == Fami || chunk.Type == Fams && chunk.Id == input.Family) continue;
                if (input.Before.Find(chunk.Type, chunk.Id)?.Data.Span.SequenceEqual(chunk.Data.Span) != true)
                    notes.Add($"{chunk} changed but belongs to the whole town.");
            }
        }
    }
}
