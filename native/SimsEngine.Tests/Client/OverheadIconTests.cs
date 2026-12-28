using SimsEngine.Formats;
using SimsSDL.UI;

namespace SimsEngine.Tests.Client;

public sealed class OverheadIconTests
{
    [Theory]
    [InlineData(100, 64)]
    [InlineData(102, 61)]
    public void BubbleHasOneDarkRimAroundWhitePaper(int id, int height)
    {
        var icon = SimsVectorUiKit.OverheadIcon($"runtime-slot-{id}-0.rgba");
        Assert.NotNull(icon);
        Assert.Same(icon, SimsVectorUiKit.OverheadIcon($"runtime-slot-{id}-1.rgba"));
        Assert.Equal((256, height * 4), (icon.Width, icon.Height));
        int row = 24 * 4 * icon.Width * 4;
        var scan = icon.Pixels.AsSpan(row, icon.Width * 4);
        int left = 0;
        while (left < scan.Length && scan[left + 3] == 0) left += 4;
        Assert.InRange(left, 4, 8 * 4 * 4);
        for (int x = left; x < left + 6 * 4; x += 4)
            Assert.InRange(scan[x], (byte)0, (byte)60);
        Assert.Equal(new byte[] { 255, 255, 255, 255 }, scan.Slice(icon.Width * 2, 4).ToArray());
        Assert.Null(SimsVectorUiKit.OverheadIcon($"runtime-slot-{id}-2.rgba"));
    }

    [InstalledFact]
    public void FriendshipKeepsEveryFlashAndSignFromTheInstalledFrames()
    {
        var file = IffFile.Open(Path.Combine(E2E.E2EHarness.RequireGameDir(), "GameData", "Sprites.iff"));
        for (ushort id = 615; id <= 618; id++)
        {
            var sprite = Sprite.Read(file, file.Find(ResourceType.Spr1, id)!);
            var palette = Palette.Read(file, file.Find(ResourceType.Palt, (ushort)sprite.PaletteId)!).Colors;
            for (int i = 0; i < sprite.Frames.Count; i += 3)
            {
                var original = sprite.Frames[i];
                var icon = SimsVectorUiKit.OverheadIcon($"runtime-slot-{id}-{i}.rgba");
                Assert.NotNull(icon);
                Assert.Same(icon, SimsVectorUiKit.OverheadIcon($"runtime-slot-{id}-{i + 1}.rgba"));
                Assert.Equal((original.Width * 4, original.Height * 4), (icon.Width, icon.Height));
                foreach (int x in id <= 616 ? new[] { 41, 55 } : new[] { 22, 8 })
                foreach (int y in new[] { 9, 13 })
                {
                    int source = y * original.Width + x;
                    int at = ((y * 4 + 2) * icon.Width + x * 4 + 2) * 4;
                    Assert.Equal(original.Opaque[source], icon.Pixels[at + 3] == 255);
                    if (!original.Opaque[source]) continue;
                    var color = palette[original.Indices[source]];
                    Assert.Equal(new byte[] { color.Red, color.Green, color.Blue }, icon.Pixels[at..(at + 3)]);
                }
            }
        }
        Assert.Null(SimsVectorUiKit.OverheadIcon("runtime-slot-634-0.rgba"));
    }
}
