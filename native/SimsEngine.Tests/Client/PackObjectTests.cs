using SimsSDL.Core;

namespace SimsEngine.Tests.Client;

public sealed class PackObjectTests : IDisposable
{
    private const string Resource = "downloads/pews.iff";
    private readonly DirectoryInfo _temp = Directory.CreateTempSubdirectory();
    private string Root => PackContentPaths.ResolveSymlinksInPath(_temp.FullName);

    public void Dispose() => _temp.Delete(true);

    private static byte[] Definition(uint version, uint guid, int size = 216) =>
        new ChunkBuilder().U32(version).Raw(new byte[24]).U32(guid).Raw(new byte[size - 32]).ToArray();

    private List<PackObjectDefinition> ScanPack(byte[] data)
    {
        var file = Path.Combine(Root, Resource);
        Directory.CreateDirectory(Path.GetDirectoryName(file)!);
        File.WriteAllBytes(file, data);
        return PackStack.CollectObjectDefinitions(
            new Dictionary<string, string> { [Resource] = file },
            new Dictionary<string, string> { [Resource] = "test" });
    }

    [Fact]
    public void MixedVersionDownloadRegistersEveryObjectInBaseAndPackScans()
    {
        var objects = ScanPack(ChunkBuilder.File(
            ("OBJD", 128, Definition(138, 0x11223344)),
            ("OBJD", 129, Definition(202, 0x55667788)),
            ("OBJD", 130, Definition(201, 0x99aabbcc))));

        Assert.Equal([
            new PackObjectDefinition(0x11223344, 128, Resource, "test"),
            new PackObjectDefinition(0x55667788, 129, Resource, "test"),
            new PackObjectDefinition(0x99aabbcc, 130, Resource, "test")
        ], objects);

        var guids = new PackStack([]).ValidateBaseObjects(new BaseGameResources(Root), collectAll: true);
        Assert.True(guids.SetEquals(objects.Select(obj => obj.Guid)));
    }

    [Theory]
    [InlineData(201, 215)]
    [InlineData(202, 215)]
    [InlineData(203, 216)]
    public void RejectsTruncatedAndUnknownObjectDefinitions(uint version, int size)
    {
        var data = ChunkBuilder.File(("OBJD", 128, Definition(version, 1, size)));
        var error = Assert.Throws<ContentError>(() => ScanPack(data));
        Assert.Contains($"OBJD version {version}: {Resource}", error.Message);
    }
}
