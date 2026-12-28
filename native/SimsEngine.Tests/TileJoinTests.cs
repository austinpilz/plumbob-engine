using SimsEngine.Formats;
using SimsSimulation;

namespace SimsEngine.Tests;

public sealed class TileJoinTests
{
    [Theory]
    [InlineData(1, 1, false)]
    [InlineData(4, 3, false)]
    [InlineData(16, 3, true)]
    [InlineData(64, 2, true)]
    public void TouchingTilesHaveSolidJoinsAndSoftOuterEdges(int direction, int zoom, bool flip)
    {
        var file = Painting(direction, zoom, flip);
        foreach (ushort id in new ushort[] { 1, 2 })
        {
            var pixels = Pixels(file, id);
            bool right = (direction is 1 or 64) == (id == 1);
            int edge = right != flip ? 3 : 0;
            for (int y = 0; y < 8; y++)
            {
                Assert.Equal(255, pixels[(y * 4 + edge) * 4 + 3]);
                Assert.Equal(197, pixels[(y * 4 + 3 - edge) * 4 + 3]);
            }
        }
    }

    [Theory]
    [InlineData(1, 1, 31)]
    [InlineData(-1, 1, 31)]
    [InlineData(0, 2, 31)]
    [InlineData(0, 1, 20)]
    public void GapsOverlapsSeparateObjectsAndTranslucencyStayIntact(int gap, ushort master, byte inside)
    {
        var file = Painting(1, 3, false, gap, master, inside);
        Assert.Equal(197, Pixels(file, 1)[15]);
        Assert.Equal(197, Pixels(file, 2)[3]);
    }

    private static byte[] Pixels(IffFile file, ushort id)
    {
        var group = DrawGroup.Read(file, file.Find(ResourceType.Dgrp, id)!);
        var part = group.Images.Single().Sprites.Single();
        var (frame, legacy, w, h, palette) = SceneExporter.ReadDgrpPart(file, part, 0, null);
        var pixels = SceneExporter.GetPartRgbaBytes(file, part, frame, legacy, w, h, palette)!;
        Assert.Equal(24, frame!.Alpha[0]);
        Assert.Equal(24, frame.Alpha[3]);
        return pixels;
    }

    private static IffFile Painting(int direction, int zoom, bool flip, int gap = 0, ushort master = 1, byte inside = 31)
    {
        static byte[] Tile(ushort id, ushort master, ushort sub) => new ChunkBuilder()
            .Raw(new byte[6]).U16(id).U16(1).Raw(new byte[10]).U16(master).U16(sub).Raw(new byte[8]).ToArray();

        byte[] Group(int id, int x, int y) => new ChunkBuilder().S16(20003).U32(1)
            .S32(direction).S32(zoom).U32(1).S32(id).S32(0).S32(x).S32(y).F32(0).U32(flip ? 1u : 0u).ToArray();

        var art = new ChunkBuilder().U32(1000).U32(1).U32(1).U32(16)
            .U16(4).U16(8).U32(7).U16(1).U16(0).S16(0).S16(0);
        for (int y = 0; y < 8; y++)
            art.U16(16).U16(0x4004).Raw([80, 0, 24, 80, 0, inside, 80, 0, inside, 80, 0, 24]);
        var frame = art.U16(0xa000).ToArray();
        int x = (direction is 1 or 64 ? 1 : -1) * (4 + gap - (8 << zoom));
        int yOffset = (direction is 1 or 4 ? -1 : 1) * (4 << zoom);
        return new IffFile(ChunkBuilder.File(
            ("OBJD", 1, Tile(1, 1, 0)), ("OBJD", 2, Tile(2, master, 256)),
            ("DGRP", 1, Group(1, 0, 0)), ("DGRP", 2, Group(2, x, yOffset)),
            ("SPR2", 1, frame), ("SPR2", 2, frame),
            ("PALT", 1, new ChunkBuilder().U32(1).U32(1).Raw(new byte[8]).Raw([180, 125, 70]).ToArray())), "painting.iff");
    }
}
