using System.Text;
using SimsTown;

namespace SimsEngine.Tests.Online;

public class TownProtocolTests
{
    [Fact]
    public void EveryMessageSurvivesTheTrip()
    {
        TownMessage[] messages =
        [
            new Hello(1, "Bob", "CODE", new TownContent("0.11.2", ["Hot Date"], [], "", [new("a", "b")])),
            new Welcome("id", "Town", "p1", "token", 3, false, [new("p1", "Bob")], [new(1, [5], "p1", "Bob")], [new(1, "server", "Bob", "Hi", DateTimeOffset.UnixEpoch)], new ClaimReply("", true, 1, 1, 5, [5])),
            new Refused(Refused.WrongContent, "No", ["Why"]), new PlayersChanged([], "Bob left."), new ClaimsChanged([], 4), new ClaimRequest("r", 1), new ClaimLotRequest("r", 1, 40),
            new ReleaseRequest("r", 1), new ClaimReply("r", false, 0, 0, 0, [], "Taken"), new ChatRequest("Hi"), new ChatSaid(new(1, "server", "Bob", "Hi", DateTimeOffset.UnixEpoch)), new Notice("n"), new Goodbye("bye"),
        ];
        foreach (var message in messages)
        {
            var bytes = TownProtocol.Write(message);
            var back = System.Text.Json.JsonSerializer.Deserialize<TownMessage>(bytes, TownProtocol.Json);
            Assert.Equal(message.GetType(), back!.GetType());
            Assert.Equal(bytes, TownProtocol.Write(TownProtocol.Read(bytes)!));
        }
        foreach (var nonsense in new[] { "", "{}", "[]", "null", "{\"type\":\"nope\"}", "{\"type\":\"say\",\"text\":5}", "{" }) Assert.Null(TownProtocol.Read(Encoding.UTF8.GetBytes(nonsense)));
    }

    [Fact]
    public void BundlesCatchDamage()
    {
        var bundle = new FileBundle(new Dictionary<string, byte[]> { ["a"] = [1, 2, 3], ["b"] = [] }, ["c"]);
        var bytes = bundle.Write();
        var back = FileBundle.Read(bytes);
        Assert.Equal([1, 2, 3], back.Files["a"]);
        Assert.Empty(back.Files["b"]);
        Assert.Equal(["c"], back.Deleted);
        for (var cut = 0; cut < bytes.Length; cut++) Assert.Throws<InvalidDataException>(() => FileBundle.Read(bytes.AsMemory(0, cut)));
        Assert.Throws<InvalidDataException>(() => FileBundle.Read(bytes.Append((byte)0).ToArray()));
        bytes[^1] ^= 1;
        Assert.Throws<InvalidDataException>(() => FileBundle.Read(bytes));
        Assert.Throws<InvalidDataException>(() => FileBundle.Read(new FileBundle(new Dictionary<string, byte[]> { ["a"] = [1], ["A"] = [2] }, []).Write()));
        Assert.Throws<InvalidDataException>(() => FileBundle.Read(new FileBundle(new Dictionary<string, byte[]> { ["a"] = [1] }, ["a"]).Write()));
    }
}
