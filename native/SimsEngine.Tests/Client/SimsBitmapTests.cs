using SimsSDL.Core;

namespace SimsEngine.Tests.Client;

public sealed class SimsBitmapTests
{
    private static byte[] Rle8(int height, byte[] stream) =>
        new ChunkBuilder().Tag("BM").S32(62 + stream.Length).U32(0).U32(62)
            .U32(40).S32(3).S32(height).U16(1).U16(8).U32(1).S32(stream.Length)
            .U32(0).U32(0).U32(2).U32(0)
            .U32(0).U32(0xFF0000).Raw(stream).ToArray();

    [Fact]
    public void RepeatedRunsStopAtTheRightEdgeUntilEndOfLine()
    {
        var bitmap = new SimsBitmap(Rle8(2, [1, 0, 255, 1, 2, 0, 0, 0, 1, 1, 0, 1]));

        Assert.Equal([255, 0, 0, 0, 255, 255], Red(bitmap));
    }

    [Fact]
    public void LiteralRunsConsumeClippedBytesAndWordPaddingBeforeTheNextRow()
    {
        var bitmap = new SimsBitmap(Rle8(-2, [0, 5, 1, 0, 1, 1, 1, 0, 0, 0, 2, 1, 0, 1]));

        Assert.Equal([255, 0, 255, 255, 255, 0], Red(bitmap));
    }

    [Fact]
    public void ExtraRowsDoNotOverwriteTheLastRow()
    {
        var bitmap = new SimsBitmap(Rle8(1, [0, 2, 1, 0, 1, 1, 0, 0, 3, 1, 0, 1]));

        Assert.Equal([0, 255, 0], Red(bitmap));
    }

    [Fact]
    public void ClippingStillRejectsTruncationInvalidColorsAndInvalidDeltas()
    {
        Assert.Throws<ContentError>(() => new SimsBitmap(Rle8(1, [0, 5, 1, 0, 1, 1])));
        Assert.Throws<ContentError>(() => new SimsBitmap(Rle8(1, [4, 2, 0, 1])));
        Assert.Throws<ContentError>(() => new SimsBitmap(Rle8(1, [0, 2, 4, 0, 0, 1])));
    }

    private static byte[] Red(SimsBitmap bitmap) =>
        bitmap.Rgba.Where((_, index) => index % 4 == 0).ToArray();
}
