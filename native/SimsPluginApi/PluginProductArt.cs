namespace SimsNative.Plugins;

public readonly record struct PluginProductIcon(uint Art, ushort Group);

public interface IPluginProductArt
{
    bool? AllowsCookingAppliance(uint art, uint applianceGuid) => null;
    PluginProductIcon ActionIcon(short actorId, int sequence, uint targetGuid, uint targetArt) => default;
    uint ProductArt(short actorId, uint sourceGuid, uint sourceArt, uint productGuid);
}
