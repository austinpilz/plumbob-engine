using SimsEngine.Formats;
using static SimsEngine.Formats.BhavInstruction;

namespace SimsEngine.Simulation;

internal static class Leftovers
{
    internal const int CoolingFactor = 12;
    internal const ushort Opcode = 0xf4;
    internal const short Store = 0x1fe0, AtFridge = 0x1fe1, Retrieve = 0x1fe2, SetTable = 0x1fe3;
    private const byte MenuIndex = 240;
    private static bool Platter(int? key) => key is 0x15866694 or unchecked((int)0xa9fe9873) or 0x543be3fe;
    private const byte Chill = 0, Transfer = 1, Serve = 2;

    private static bool Fridge(int? key) => key is 0x675c18af or 0x42c078b3 or unchecked((int)0xb94755df)
        or unchecked((int)0xcdd887b1) or unchecked((int)0x849207af);

    private static bool Working(XObject item) => Fridge(item.TypeRecord?.Key) && item[ObjectData.RepairState] == 0 &&
        item[ObjectData.Hidden] == 0 && item.Position.X >= 0;

    internal static bool Fresh(XObject food) => Platter(food.TypeRecord?.Key) && food.Attributes is [_, 6, > 0, ..];

    private static bool OnSurface(SimulationWorld world, XObject food) =>
        Fresh(food) && food.ColdTicks == 0 && food[ObjectData.Hidden] == 0 && food[ObjectData.UseCount] == 0 &&
        world.ObjectByStackObject(food, food[ObjectData.ContainerId]) is XObject and not XPerson;

    internal static void Append(SimulationWorld world, XPerson person, XObject target, List<ActionQueueSlot> choices)
    {
        var store = Platter(target.TypeRecord?.Key);
        if (store ? !OnSurface(world, target) : !Working(target)) return;
        if (PersonAgeCategory.IsPet(person) || PersonAgeCategory.IsChild(person)) return;
        var other = store
            ? world.WalkOrder.Where(Working).MinBy(o => Math.Abs(target.Position.X - o.Position.X) + Math.Abs(target.Position.Y - o.Position.Y) +
                (target.Position.Height == o.Position.Height ? 0 : 10000))
            : world.WalkOrder.FirstOrDefault(o => o.ColdTicks > 0 && Fresh(o));
        if (other == null) return;
        var (put, get) = world.Language switch
        {
            3 => ("Ranger les restes", "Sortir les restes"),
            4 => ("Reste aufbewahren", "Reste holen"),
            5 => ("Conserva gli avanzi", "Prendi gli avanzi"),
            6 => ("Guardar sobras", "Sacar sobras"),
            7 => ("Restjes bewaren", "Restjes pakken"),
            8 => ("Gem rester", "Hent rester"),
            9 => ("Spara rester", "Ta fram rester"),
            10 => ("Sett bort rester", "Hent rester"),
            11 => ("Säilytä tähteet", "Ota tähteet"),
            14 => ("Guardar sobras", "Pegar sobras"),
            _ => ("Put Away Leftovers", "Get Leftovers")
        };
        choices.Add(new ActionQueueSlot
        {
            Person = person, Owner = target, Secondary = target, RawDword10 = MenuIndex, Threshold = 50,
            ActionTree = (ushort)(store ? Store : Retrieve), ActionText = store ? put : get,
            Parameters = [other.Id, 0, 0, 0], Flags = InteractionTestEvaluator.Passed | InteractionTestEvaluator.Evaluated
        });
    }

    internal static bool IsChoice(ActionQueueSlot action) =>
        action.RawDword10 == MenuIndex && (short)action.ActionTree is Store or Retrieve;

    internal static bool Available(SimulationWorld world, XPerson person, ActionQueueSlot action)
    {
        if (person.Slots.Count > 1 && person.Slots[1] != 0 || action.Owner is not { } target ||
            world.ObjectById(action.Parameters[0]) is not { } other) return false;
        return action.ActionTree == Store ? OnSurface(world, target) && Working(other) :
            Working(target) && target[ObjectData.UseCount] == 0 && other.ColdTicks > 0 && Fresh(other);
    }

    internal static Bhav? Tree(int? key, short id) => id switch
    {
        Store when Platter(key) => PutAway,
        SetTable when Platter(key) => PlaceMeal,
        AtFridge or Retrieve when Fridge(key) => FridgeAction,
        _ => null
    };

    private static BhavInstruction Call(ushort tree, byte yes, byte no) =>
        new(tree, yes, no, [255,255,255,255,255,255,255,255], false);

    private static BhavInstruction Step(byte operation, byte yes, byte no) =>
        new(Opcode, yes, no, [operation,0,0,0,0,0,0,0], false);

    private static readonly Bhav PutAway = new(0x8002, 0, 4, 0, 1,
    [
        Call(4109, 1, ReturnFalse),
        Step(Chill, ReturnTrue, 2),
        Call(4172, ReturnFalse, ReturnFalse)
    ], 0);

    private static readonly Bhav PlaceMeal = new(0x8002, 0, 4, 0, 1,
    [
        Call(4203, ReturnTrue, 1),
        Call(4172, ReturnFalse, ReturnFalse)
    ], 0);

    private static readonly Bhav FridgeAction = new(0x8002, 0, 4, 3, 1,
    [
        Call(4142, 1, ReturnFalse),
        Call(4100, 2, ReturnFalse),
        new(44, 5, 3, [2,0,12,0,0,17,1,0], false),
        Step(Transfer, 2, 4),
        Call(4101, ReturnFalse, ReturnFalse),
        Call(4101, 6, 6),
        Step(Serve, ReturnTrue, ReturnFalse)
    ], 0);

    internal static PrimitiveResult Execute(in TreeContext context, byte operation)
    {
        var world = context.World;
        if (context.Me is not XPerson person || context.Stack is not { } stack ||
            person.CurrentActionRecord is not { Owner: { } target } action || !IsChoice(action) ||
            world.ObjectById(action.Parameters[0]) is not { } other) return PrimitiveResult.False;
        var storing = action.ActionTree == Store;
        var food = storing ? target : other;
        var fridge = storing ? other : target;
        bool Held() => person.Slots.Count > 1 && person.Slots[1] == food.StackObjectKey;
        PrimitiveResult Push(XObject item, short tree) =>
            item.TypeRecord?.BehaviorScope is { } scope && PersonInteractionStack.Push(person, item, stack, scope,
                tree, item.StackObjectKey, codeOwner: world.ResolveCodeOwner(item, scope)) ? PrimitiveResult.Again : PrimitiveResult.False;

        if (operation == Chill)
            return Held() && Working(fridge) && fridge[ObjectData.UseCount] == 0 ? Push(fridge, AtFridge) : PrimitiveResult.False;
        if (operation == Serve)
        {
            if (storing) return food.ColdTicks > 0 ? PrimitiveResult.True : PrimitiveResult.False;
            return Held() ? Push(food, SetTable) : PrimitiveResult.False;
        }
        if (operation != Transfer || !ReferenceEquals(context.Frame.Tree, FridgeAction)) return PrimitiveResult.False;
        if (context.Frame.Locals[0] != 0) return PrimitiveResult.True;
        if (!Fresh(food) || !Working(fridge) || person.ActiveActionCancelRequested) return PrimitiveResult.False;
        if (storing)
        {
            if (!Held()) return PrimitiveResult.False;
            world.PlaceObject(food, new ObjectPosition(-16, -16, 1), stack);
            food[ObjectData.Hidden] = 1;
            food.ColdTicks = 1;
        }
        else
        {
            if (food.ColdTicks == 0 || person.Slots.Count > 1 && person.Slots[1] != 0) return PrimitiveResult.False;
            world.PlaceObject(food, person.Position, stack, person, 1);
            food[ObjectData.Hidden] = 0;
            food.ColdTicks = 0;
        }
        return PrimitiveResult.True;
    }
}

public sealed partial class SimulationWorld
{
    private static readonly ResourceType LeftoverChunk = ResourceType.Parse("Cold");

    private IffFile WriteLeftovers(IffFile lot, IEnumerable<short> ids)
    {
        using var buffer = new MemoryStream();
        using var writer = new BinaryWriter(buffer);
        foreach (var id in ids)
            if (ObjectById(id) is { ColdTicks: > 0 } item)
            {
                writer.Write(id);
                writer.Write(item.ColdTicks);
            }
        if (buffer.Length == 0)
            return lot.Find(LeftoverChunk, 1) == null ? lot : lot.WithoutChunk(LeftoverChunk, 1);
        return lot.WithAddedOrReplacedChunk(LeftoverChunk, 1, buffer.ToArray(), label: "Plumbob Engine leftovers");
    }

    internal void ReadLeftovers(IffFile lot)
    {
        if (lot.Find(LeftoverChunk, 1) is not { } chunk) return;
        for (var data = chunk.Data.Span; data.Length >= 3; data = data[3..])
            if (ObjectById(System.Buffers.Binary.BinaryPrimitives.ReadInt16LittleEndian(data)) is { } food &&
                Leftovers.Fresh(food) && food[ObjectData.Hidden] != 0)
                food.ColdTicks = data[2];
    }
}
