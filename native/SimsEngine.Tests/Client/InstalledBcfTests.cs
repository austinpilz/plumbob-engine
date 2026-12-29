using SimsSDL.Core;

namespace SimsEngine.Tests.Client;

public sealed class InstalledBcfTests
{
    [Fact]
    public void ExtendedBinaryStringsPreserveAppearanceNamesForConflictChecks()
    {
        const string path = "downloads/skins.far::extended.bcf";
        var bytes = new CharacterWriter(false).Ints(0, 1).Str("CreatorSkin").Ints(0, 0, 1)
            .Str("HEAD").Str(new string('m', 300)).Ints(0, 0, 0).ToArray();
        var resource = Assert.Single(AvatarContainer.ReadInstalled(bytes, path));
        Assert.Equal(new PackAvatarResource("appearance", "creatorskin", path, "base"), resource);
    }

    [Fact]
    public void UnreadableInstalledBinaryDoesNotRelaxPackValidation()
    {
        var bytes = new CharacterWriter(false).Ints(0, 1).Str("Bad\0Skin").ToArray();
        Assert.Empty(AvatarContainer.ReadInstalled(bytes, "downloads/skins.far::bad.bcf"));
        var error = Assert.Throws<ContentError>(() => AvatarContainer.Read(bytes, "downloads/bad.bcf", "test.skin"));
        Assert.Equal("Invalid avatar string", error.Message);
    }
}
