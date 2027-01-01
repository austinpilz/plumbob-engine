using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL;
using SimsSDL.Core;
using SimsSimulation;
using Xunit;

namespace SimsEngine.Tests;

public sealed class NightclubTests
{
    [Fact]
    public void MirrorBallLightsOnlyEmptyTilesInItsOwnRoom()
    {
        var world = new SimulationWorld();
        world.Clock.Restore(22, 0, 0);
        world.SetNightLighting(true);
        world[SimulationGlobal.HouseRadioStation] = 6;
        XObject Item(short id, uint guid, short room = 1, int level = 1)
        {
            var definition = new short[XObject.DefinitionCount];
            definition[(int)ObjdField.BaseGraphic] = 100;
            return world.Add(new XObject(id, definition, 1)
            {
                TypeRecord = new TypeRecord(unchecked((int)guid)),
                Position = new ObjectPosition(160, 160, level),
                RoomWord84 = room
            });
        }
        var tile = Item(1, 0x0420ecb1);
        Item(2, 0x0420ecb1, room: 2);
        Item(3, 0x0420ecb1, level: 2);
        var music = Item(4, 0x29cb5a51);
        var ball = Item(5, VelvetPalm.LookingGlass);
        Assert.Null(SimulationServer.FloorReflections(world));
        music.Attributes[0] = 1;
        Assert.Null(SimulationServer.FloorReflections(world));
        ball.Attributes[0] = 1;
        var lit = Assert.Single(SimulationServer.FloorReflections(world)!);
        Assert.Equal(tile.Id, lit.Key);
        Assert.Equal(110, lit.Value);
        tile[ObjectData.Graphic] = 1;
        Assert.Null(SimulationServer.FloorReflections(world));
    }

    [Fact]
    public void TheSameBillRunsPastMidnight()
    {
        var venue = LotVenue.Create("", "rotate");
        Assert.Equal("Club 23", venue.Title(23));
        Assert.False(LotVenue.Open(17));
        Assert.True(LotVenue.Open(18));
        Assert.True(LotVenue.Open(3));
        Assert.False(LotVenue.Open(4));
        for (int day = 0; day < LotVenue.Nights.Length; day++)
        {
            var night = LotVenue.Nights[day];
            Assert.Equal(night, venue.Tonight(day, 18));
            Assert.Equal(night, venue.Tonight(day + 1, 0));
            Assert.Equal(night, venue.Tonight(day + 1, 3));
            Assert.NotEqual(night, venue.Tonight(day + 1, 4));
            Assert.Equal(night, LotVenue.Create("", night.Id).Tonight(day + 1, 19));
        }
    }

    [Fact]
    public void ClubSettingsRoundTripWithoutChangingOtherLotData()
    {
        var plain = new IffFile(ChunkBuilder.File(("SIMI", 1, [7, 8, 9])), "house.iff");
        Assert.Same(plain, LotVenue.Write(plain, null));
        foreach (var id in LotVenue.Nights.Select(n => n.Id).Prepend("rotate"))
        {
            var venue = LotVenue.Create("  L'Étoile  ", id);
            var file = LotVenue.Write(plain, venue);
            Assert.Equal("L'Étoile", venue.Name);
            Assert.Equal(venue, LotVenue.Read(file));
            Assert.Equal(plain.Bytes.ToArray(), LotVenue.Write(file, null).Bytes.ToArray());
        }
        foreach (byte[] bytes in new byte[][] { [], [1, 1], [1, 1, 255], [2, 1, 1], [1, 0, 0], [1, 1, 0, 0xff], [1, 1, 0, 9] })
            Assert.Null(LotVenue.Read(plain.WithAddedOrReplacedChunk(LotVenue.Chunk, 1, bytes)));
        Assert.Throws<ArgumentException>(() => LotVenue.Create("x", "missing"));
        Assert.Throws<ArgumentException>(() => LotVenue.Create("a\nb", "techno"));
        Assert.Throws<ArgumentException>(() => LotVenue.Create(new string('m', 33), "latin"));
    }

    [Fact]
    public void OnlyDowntownAndCommunityLotsHaveTypes()
    {
        Assert.True(LotVenue.Supports(21, false));
        Assert.True(LotVenue.Supports(30, true));
        Assert.True(LotVenue.Supports(6, true));
        Assert.True(LotVenue.Supports(75, true));
        Assert.False(LotVenue.Supports(75, false));
        Assert.False(LotVenue.Supports(5, false));
        Assert.True(LotVenue.Supports(31, false));
        Assert.True(LotVenue.Supports(32, true));
        Assert.True(LotVenue.Supports(33, true));
        Assert.False(LotVenue.Supports(34, true));
        Assert.False(LotVenue.Supports(41, true));
        Assert.False(LotVenue.Supports(90, true));
    }

    [Fact]
    public void AllClubWindowsFitTheClassicPanelRules()
    {
        foreach (bool group in new[] { false, true })
        {
            PanelDescription.FromJson(LiveController.ClubWindow(group).ToJson()).Validate();
            foreach (bool vacant in new[] { false, true })
            foreach (bool music in new[] { false, true })
                PanelDescription.FromJson(LiveController.VenueWindow(group, vacant, music).ToJson()).Validate();
            var guests = Enumerable.Range(1, group ? 5 : 0)
                .Select(id => new SimulationServer.Guest((short)id, "Friend", id == 5 ? "" : "portrait")).ToArray();
            var plan = new SimulationServer.OutingPlan(5, 6, "Host", true,
                [new(23, "Club", "Disco", "Everyone"), new(24, "Club", "Techno", "Everyone")], guests);
            PanelDescription.FromJson(LiveController.OutingWindow(plan, 0).ToJson()).Validate();
            if (group) PanelDescription.FromJson(LiveController.OutingWindow(plan, 1).ToJson()).Validate();
        }
    }
}
