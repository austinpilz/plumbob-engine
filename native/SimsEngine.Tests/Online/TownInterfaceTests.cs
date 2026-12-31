using SimsSDL;
using SimsSDL.Core;
using SimsSDL.Online;
using SimsSDL.UI;
using SimsTown;
using Key = SimsSDL.LiveController.Key;

namespace SimsEngine.Tests.Online;

public class TownInterfaceTests
{
    private static TownChatOverlay Chat(Func<long>? clock = null)
    {
        var chat = new TownChatOverlay(TestScreen.Font, new UIDevice())
        {
            Title = "Test Town",
            People = [("Alice", "The Goths", false), ("Bob", "On the map", false), ("Christopher", "The Newbies", true)],
        };
        if (clock is not null) chat.Clock = clock;
        return chat;
    }

    private static void Converse(TownChatOverlay chat)
    {
        chat.AddNotice("Bob joined.");
        chat.Add(new ChatLine(1, "server", "Alice", "Hi! I just had a baby, come and see her when you get a chance.", default));
        chat.Add(new ChatLine(2, "server", "Bob", "On my way. The Newbies are nearly out of money again, so I might be a while", default));
        chat.Add(new ChatLine(3, "server", "Alice", "https://example.com/" + new string('w', 90), default));
        chat.Add(new ChatLine(4, "server", "Bob", "lol", default));
    }

    public static TheoryData<int, int, float> Screens => new() { { 1280, 720, 1 }, { 1920, 1080, 1.5f }, { 3840, 2160, 3 }, { 800, 600, 1 }, { 640, 480, 2 } };

    [Theory]
    [MemberData(nameof(Screens))]
    public void TheChatFitsEveryScreen(int width, int height, float scale)
    {
        var canvas = new CGSize(width / scale, height / scale);
        foreach (var onLot in new[] { true, false })
            foreach (var open in new[] { true, false })
            {
                var chat = Chat(() => 1000);
                Converse(chat);
                if (open) { chat.Show(byKey: false); chat.Insert("Typing something to say"); }
                var parts = chat.Draw(canvas, onLot);
                Assert.All(parts, part =>
                {
                    Assert.InRange(part.Rect.X, 0, canvas.Width);
                    Assert.InRange(part.Rect.Y, 0, canvas.Height);
                    Assert.InRange(part.Rect.MaxX, 0, canvas.Width);
                    Assert.InRange(part.Rect.MaxY, 0, canvas.Height);
                });
                var screen = new TestScreen(width, height, scale);
                screen.Draw(parts);
                screen.Save($"chat-{width}x{height}-{(onLot ? "lot" : "map")}-{(open ? "open" : "closed")}");
            }
    }

    [Theory]
    [MemberData(nameof(Screens))]
    public void TheJoinWindowCanBeDrawnWithALongProblem(int width, int height, float scale)
    {
        var canvas = new CGSize(width / scale, height / scale);
        var join = new TownJoinOverlay(TestScreen.Font, new UIDevice(), new("192.168.1.5", "Alice", ""));
        var screen = new TestScreen(width, height, scale);
        screen.Draw(join.Draw(canvas));
        screen.Save($"join-{width}x{height}");
        join.Fail("Your game doesn’t match the server’s. Playing anyway could delete objects from people’s lots.",
            ["Missing: Hot Date", .. Enumerable.Range(1, 20).Select(index => $"Missing from Downloads: chairs/fancy-chair-{index}.iff")]);
        screen = new TestScreen(width, height, scale);
        var parts = join.Draw(canvas);
        screen.Draw(parts);
        screen.Save($"join-{width}x{height}-problem");
        if (canvas.Height >= 480) Assert.All(parts, part => Assert.InRange(part.Rect.Y, 0, canvas.Height));
    }

    [Fact]
    public void TypingSendsOneMessageAndEscapeCloses()
    {
        var chat = Chat();
        chat.Show(byKey: true);
        chat.Insert("t");
        chat.Insert("that worked");
        Assert.Equal("that worked", chat.Draft);
        Assert.Equal("that worked", chat.Press(new Key.Enter(), false, false));
        Assert.Equal("", chat.Draft);
        Assert.True(chat.Open);
        Assert.Null(chat.Press(new Key.Enter(), false, false));
        Assert.False(chat.Open);

        chat.Show(byKey: true);
        chat.Press(new Key.Left(), false, false);
        chat.Insert("t");
        Assert.Equal("t", chat.Draft);
        chat.Press(new Key.Escape(), false, false);
        Assert.False(chat.Open);
        Assert.Equal("t", chat.Draft);

        chat.Show(byKey: false);
        chat.Insert(new string('x', 500));
        Assert.Equal(TownProtocol.MaxChatLength, chat.Draft.Length);
    }

    [Fact]
    public void ClosedChatFadesAndCountsWhatWasMissed()
    {
        long now = 0;
        var chat = Chat(() => now);
        var canvas = new CGSize(1280, 720);
        var quiet = chat.Draw(canvas, true).Count;
        chat.Add(new ChatLine(1, "server", "Alice", "Hello", default));
        Assert.True(chat.Draw(canvas, true).Count > quiet);
        now = 11_000;
        Assert.Contains(chat.Draw(canvas, true), part => part.Opacity is > 0 and < 1);
        now = 12_000;
        Assert.Equal(quiet, chat.Draw(canvas, true).Count);
        Assert.True(chat.PointerDown(new CGPoint(20, 50), canvas, true, false));
        Assert.True(chat.Open);
        Assert.False(chat.PointerDown(new CGPoint(1000, 600), canvas, true, false));
        Assert.False(chat.Open);
    }

    [Fact]
    public void TheJoinWindowNeedsEveryField()
    {
        var join = new TownJoinOverlay(TestScreen.Font, new UIDevice(), null);
        Assert.Equal(TownJoinOverlay.Result.None, join.Press(new Key.Enter(), false, false));
        join.Insert("host");
        join.Press(new Key.Tab(), false, false);
        join.Insert("Alice");
        Assert.Equal(TownJoinOverlay.Result.None, join.Press(new Key.Enter(), false, false));
        join.Insert("CODE");
        Assert.Equal(new TownJoinOverlay.Request("host", "Alice", "CODE"), join.Entered);
        Assert.Equal(TownJoinOverlay.Result.Join, join.Press(new Key.Enter(), false, false));
        join.Start();
        Assert.Equal(TownJoinOverlay.Result.None, join.Press(new Key.Enter(), false, false));
        join.Insert("ignored");
        Assert.Equal("CODE", join.Entered.Code);
        Assert.Equal(TownJoinOverlay.Result.Cancel, join.Press(new Key.Escape(), false, false));
        join.Fail("No", []);
        var canvas = new CGSize(1280, 720);
        var button = join.Controls(canvas).Single(control => control.Label == "Join").Rect;
        join.PointerDown(new(button.MidX, button.MidY), canvas, false);
        Assert.Equal(TownJoinOverlay.Result.Join, join.PointerUp(new(button.MidX, button.MidY), canvas));
    }

    [Fact]
    public void ContentScanSeesObjectsAndIgnoresTheRest()
    {
        var folder = Directory.CreateTempSubdirectory("town-content");
        try
        {
            var game = Path.Combine(folder.FullName, "game");
            foreach (var name in new[] { "ExpansionPack3", "Downloads/chairs", "Downloads/off", "Downloads/.hidden" }) Directory.CreateDirectory(Path.Combine(game, name));
            File.WriteAllText(Path.Combine(game, "ExpansionPack5.far"), "");
            foreach (var name in new[] { "chairs/a.iff", "off/b.iff", ".hidden/c.iff", "readme.txt", "D.FAR" }) File.WriteAllText(Path.Combine(game, "Downloads", name), name);
            TownContent Scan() => TownContentScan.Scan(game, folder.FullName, ["OFF"], "0.11.2", (["pack@1"], "print"));
            var first = Scan();
            Assert.Equal(["Hot Date", "Unleashed"], first.Expansions);
            Assert.Equal(["chairs/a.iff", "D.FAR"], first.Files.Select(file => file.Name));
            Assert.Equal(first.Files, Scan().Files);
            File.WriteAllText(Path.Combine(game, "Downloads/chairs/a.iff"), "changed");
            Assert.NotEqual(first.Files[0].Hash, Scan().Files[0].Hash);
            Assert.Equal(first.Files[1].Hash, Scan().Files[1].Hash);
        }
        finally { folder.Delete(true); }
    }
}
