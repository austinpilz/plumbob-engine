namespace SimsEngine.Simulation;

public static class TestObjectTypePrimitive
{
    private const int Butler = unchecked((int)0x8c1bea25);
    private const int ButlerBabyCare = 4127;
    private const int Crib = 0x76f256c5;
    private const int InactiveCribHalf = 0x39e377cf;

    public static PrimitiveResult Execute(in TreeContext context, ReadOnlySpan<byte> operand)
    {
        var type = operand[0] | operand[1] << 8 | operand[2] << 16 | operand[3] << 24;
        var data = (short)(operand[4] | operand[5] << 8);
        var owner = (DataOwner)operand[6];
        var id = Variables.Get(context, owner, data);
        var item = context.World.ObjectByStackObject(context.Me, id) ?? context.World.ObjectById(id)
            ?? throw new SimulationException(SimulationError.CouldNotFindObjectReference);
        var entry = item.TypeRecord;
        if (entry is null) return PrimitiveResult.False;
        if (entry.Key == type) return PrimitiveResult.True;
        if (type == Crib && entry.Key == InactiveCribHalf &&
            context.Me.TypeRecord?.Key == Butler && context.Frame.TreeId == ButlerBabyCare)
            return PrimitiveResult.False;
        return entry.AlternativeTypeKey == type ? PrimitiveResult.True : PrimitiveResult.False;
    }
}
