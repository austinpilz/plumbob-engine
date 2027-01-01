using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class PluginWorld
{
    private sealed record VisitOffer(XPerson Host, NeighborState Peer, SimulationDialogRecord Dialog);

    private VisitOffer? classmateOffer;

    private XPerson? SchoolChild(short id)
    {
        if (world() is not { } current || AwayLot || SimlessBuildMode || House <= 0 ||
            current.ObjectById(id) is not XPerson sim || !PersonAgeCategory.IsChild(sim) || sim.Youth != YouthStage.Child ||
            sim[PersonData.IsGhost] != 0 || sim[PersonData.IsPersonAtWorkSchool] != 0 || sim.Trip != null ||
            sim[PersonData.PersonType] is not (0 or 1) || sim.Position.X < 0 || sim.Position.Y < 0 ||
            sim[ObjectData.Hidden] != 0) return null;
        return sim;
    }

    private XPerson? SchoolGuest(short id) =>
        SchoolChild(id) is { } sim && sim[PersonData.GreetStatus] == 1 && sim[PersonData.PersonType] == 1 &&
        World.NeighborhoodFamilies is NeighborhoodFamilies families && sim.TypeRecord is { } type &&
        families.ActiveFamilyNumber != sim[PersonData.FamilyNumber] && families.HouseNumber(sim[PersonData.FamilyNumber]) > 0 &&
        families.HasMember(sim[PersonData.FamilyNumber], type.Key) ? sim : null;

    public IReadOnlyList<uint> Classmates(short simId)
    {
        if (SchoolChild(simId) is not { } kid || !Household().Contains(kid)) return [];
        return World.Neighbors.Values.Where(World.CanVisitAfterSchool)
            .Select(peer => unchecked((uint)peer.TypeRecordKey)).ToArray();
    }

    public bool OfferClassmateVisit(short simId, uint guid)
    {
        if (SchoolChild(simId) is not { } host || !Household().Contains(host) || Hours is < 13 or >= 17 ||
            World.HasVisibleBlockingDialog || World.OffLotTransit.ShouldHoldObjectTick(host) ||
            classmateOffer is { } old && World.DialogRecords.Contains(old.Dialog) ||
            World.Neighbors.Values.FirstOrDefault(x => unchecked((uint)x.TypeRecordKey) == guid) is not { } peer ||
            !World.CanVisitAfterSchool(peer)) return false;
        var name = World.NeighborDisplayName(peer);
        if (string.IsNullOrWhiteSpace(name)) return false;
        var dialog = World.CreateMessageDialog(host, host, "After School",
            $"{Name(host)} wants to bring {name} home from school. Can {name} stay and play?",
            "Yes", "No", null, kind: 1, awaitsResponse: false);
        if (dialog == null) return false;
        classmateOffer = new(host, peer, dialog);
        return true;
    }

    public short? FinishClassmateVisit(short simId)
    {
        if (classmateOffer is not { } offer || simId != offer.Host.Id) return 0;
        if (world() != null && World.DialogRecords.Contains(offer.Dialog)) return null;
        classmateOffer = null;
        if (offer.Dialog.State != 2 || SchoolChild(simId) is not { } kid || kid != offer.Host ||
            !World.Neighbors.TryGetValue(offer.Peer.Id, out var peer) || peer != offer.Peer ||
            World.ArriveWithClassmate(kid, peer) is not { } guest) return 0;
        PlayWithClassmate(simId, guest.Id, 8);
        return guest.Id;
    }

    public bool PlayWithClassmate(short hostId, short visitorId, int points)
    {
        var host = Prom == null ? SchoolChild(hostId) : SchoolParticipant(hostId);
        var guest = Prom == null ? SchoolGuest(visitorId) : SchoolParticipant(visitorId);
        if (points is < 1 or > 10 || host == null || guest == null || host == guest || !Household().Contains(host) ||
            Prom != null && (host.Youth != YouthStage.Teen || guest.Youth != YouthStage.Teen) ||
            host.Position.Height != guest.Position.Height ||
            Math.Abs(host.Position.X - guest.Position.X) + Math.Abs(host.Position.Y - guest.Position.Y) > (Prom == null ? 96 : 160) ||
            !World.Neighbors.TryGetValue(host[PersonData.NeighborId], out var first) ||
            !World.Neighbors.TryGetValue(guest[PersonData.NeighborId], out var second)) return false;
        void Award(NeighborState a, short target)
        {
            var saved = a.Relationships;
            if (saved.Count(target) == 0) saved.Resize(target, 4);
            var score = Math.Min(100, saved.Get(target, 0) + points);
            saved.Set(target, 0, score);
        }
        Award(first, second.Id);
        Award(second, first.Id);
        guest.Motives[(int)Motive.Fun] = Math.Min(100, guest.Motives[(int)Motive.Fun] + points);
        guest.Motives[(int)Motive.Social] = Math.Min(100, guest.Motives[(int)Motive.Social] + points);
        World.MarkRelationshipsChanged(first, second);
        World.MarkRelationshipsChanged(second, first);
        return true;
    }
}
