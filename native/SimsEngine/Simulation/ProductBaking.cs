using SimsEngine.Formats;
using static SimsEngine.Formats.BhavInstruction;
using static SimsEngine.Simulation.DataOwner;

namespace SimsEngine.Simulation;

internal static class ProductBaking
{
    public const int Oven = 0x68897ff8;
    public const short TreeId = 0x1ff0;
    private const int Door = 4107, Bowl = 4108, ProcessTags = 4112, Idle = 4121;
    internal const byte Load = 2;
    private const byte Retrieve = 3;
    private const short Mixed = 303, Open = 305, Closed = 306, PutFood = 307, TakeFood = 308;

    public static bool Available(SimulationWorld world, XObject cook, XObject oven, uint recipe) =>
        oven.Position.Height == cook.Position.Height && oven[ObjectData.UseCount] == 0 &&
        oven[ObjectData.RepairState] == 0 && oven.Attributes is [0, 0, 0, ..] &&
        world.AllowsCookingAppliance?.Invoke(recipe, Oven) == true &&
        oven.TypeRecord?.BehaviorScope is { } scope && scope.Find(Door) != null && scope.Find(Bowl) != null &&
        scope.Find(ProcessTags) != null && scope.Find(Idle) != null &&
        world.ObjectAvatarAnimationTable.TryGetValue((Oven, 129, Load), out var load) &&
        load.Events.Any(e => e.Value == Mixed) && load.Events.Any(e => e.Value == PutFood) &&
        load.Events.Any(e => e.Value == Closed) &&
        world.ObjectAvatarAnimationTable.TryGetValue((Oven, 129, Retrieve), out var retrieve) &&
        retrieve.Events.Any(e => e.Value == Open) && retrieve.Events.Any(e => e.Value == TakeFood);

    internal static bool OnRack(AvatarAnimationPlayback playback, bool loading)
    {
        var cue = loading ? PutFood : TakeFood;
        var clip = playback.Clip;
        var elapsed = playback.Frame * clip.DurationMilliseconds / clip.FrameCount;
        foreach (var tag in clip.Events)
            if (tag.Value == cue) return loading == (elapsed >= tag.TimeMilliseconds);
        return false;
    }

    internal static AvatarAnimationPlayback LoadTray(AvatarAnimationClip clip, int now)
    {
        var start = clip.Events.First(e => e.Value == Mixed).TimeMilliseconds;
        var loading = clip with { Events = clip.Events.Where(e => e.TimeMilliseconds > start).ToArray() };
        var playback = new AvatarAnimationPlayback(loading, false, false, now);
        playback.StartAt(start);
        return playback;
    }

    public static PrimitiveResult Start(in TreeContext context, XPerson cook, XObject oven)
    {
        var world = context.World;
        if (context.Stack is not { } stack || oven.TypeRecord?.BehaviorScope is not { } scope ||
            cook.CurrentActionRecord?.Owner is not { ProductArt: > 0 } food || cook.Slots.Count < 2 ||
            cook.Slots[1] != food.StackObjectKey || !Available(world, cook, oven, food.ProductArt))
            return PrimitiveResult.False;
        var platter = food.TypeRecord?.Key == 0x15866694;
        short[] graphics = platter ? [4, 40, 26] : [11, 34, 12];
        return PersonInteractionStack.Push(cook, oven, stack, scope, TreeId, oven.StackObjectKey, graphics,
            flag: true, codeOwner: world.ResolveCodeOwner(oven, scope)) ? PrimitiveResult.Again : PrimitiveResult.False;
    }

    // Tags 307 and 308 move our tin between the hand and rack instead of consuming
    // magic ingredients. Only the closed door hides the food.
    public static readonly Bhav Cook = new(0x8002, 0, 3, 2, 1,
    [
        Set(1, Local, 0, StackObjectId, 0),
        Set(2, StackObjectId, 0, MySlot, 0),
        Set(3, StackObject, (short)ObjectData.Graphic, Parameter, 0),
        Set(4, StackObjectId, 0, Local, 0),
        new(27, 5, ReturnFalse, [0, 0, 0, 254, 0, 0, 0, 0], false),
        Call(Bowl, 0, 6),
        Animate(Load, 14, 7),
        IsEvent(PutFood, 6, 8),
        Set(9, Temporary, 0, Local, 1),
        CallWithTemps(ProcessTags, 10),
        IsEvent(Closed, 11, 6),
        Set(12, StackObjectId, 0, MySlot, 0),
        Set(13, StackObject, (short)ObjectData.Hidden, Literal, 1),
        Set(6, StackObjectId, 0, Local, 0),
        CallWithTemps(Idle, 15),
        Animate(Retrieve, 24, 16),
        IsEvent(TakeFood, 15, 17),
        Set(18, Temporary, 0, Local, 1),
        CallWithTemps(ProcessTags, 19),
        IsEvent(Open, 20, 15),
        Set(21, StackObjectId, 0, MySlot, 0),
        Set(22, StackObject, (short)ObjectData.Graphic, Parameter, 1),
        Set(23, StackObject, (short)ObjectData.Hidden, Literal, 0),
        Set(15, StackObjectId, 0, Local, 0),
        Call(Door, 1, 25),
        Call(Bowl, 1, 26),
        Set(27, StackObjectId, 0, MySlot, 0),
        Set(28, StackObject, (short)ObjectData.Graphic, Parameter, 2),
        Set(ReturnTrue, StackObject, (short)ObjectData.Hidden, Literal, 0)
    ], 0);

    private static BhavInstruction Set(byte next, DataOwner dest, short field, DataOwner source, short value) =>
        new(2, next, Error, [(byte)field, (byte)(field >> 8), (byte)value, (byte)(value >> 8), 0,
            (byte)ExpressionOperator.AssignTo, (byte)dest, (byte)source], false);

    private static BhavInstruction IsEvent(short tag, byte match, byte other) =>
        new(2, match, other, [1, 0, (byte)tag, (byte)(tag >> 8), 0,
            (byte)ExpressionOperator.EqualTo, (byte)Local, (byte)Literal], false);

    private static BhavInstruction Animate(byte clip, byte next, byte onEvent) =>
        new(44, next, onEvent, [clip, 0, 1, 0, 0, 0x31, 0, 0], false);

    private static BhavInstruction Call(ushort id, byte arg, byte next) =>
        new(id, next, next, [arg, 0, 0, 0, 0, 0, 0, 0], false);

    private static BhavInstruction CallWithTemps(ushort id, byte next) =>
        new(id, next, next, [255, 255, 255, 255, 255, 255, 255, 255], false);
}
