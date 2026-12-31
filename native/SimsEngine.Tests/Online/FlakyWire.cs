using System.Net;
using System.Net.Sockets;

namespace SimsEngine.Tests.Online;

/// <summary>A network cable between a player and the server that a test can pull out.</summary>
internal sealed class FlakyWire : IDisposable
{
    private readonly TcpListener listener = new(IPAddress.Loopback, 0);
    private readonly List<TcpClient> open = [];
    private readonly Func<int> target;
    private volatile bool cut;
    private long bytesUp;

    internal string Address => $"127.0.0.1:{((IPEndPoint)listener.LocalEndpoint).Port}";
    /// <summary>Cuts the wire by itself after this many more bytes from the player, to land in the middle of an upload.</summary>
    internal long? CutAfter { get; set; }
    /// <summary>Swallows whatever the server answers, so a save arrives but its confirmation doesn't.</summary>
    internal bool LoseReplies { get; set; }

    internal FlakyWire(Func<int> target)
    {
        this.target = target;
        listener.Start();
        _ = Task.Run(Accept);
    }

    internal void Cut()
    {
        cut = true;
        lock (open)
        {
            foreach (var client in open) client.Close();
            open.Clear();
        }
    }

    internal void Mend()
    {
        CutAfter = null;
        LoseReplies = false;
        cut = false;
    }

    private async Task Accept()
    {
        try
        {
            while (true)
            {
                var player = await listener.AcceptTcpClientAsync();
                if (cut) { player.Close(); continue; }
                var server = new TcpClient();
                try { await server.ConnectAsync(IPAddress.Loopback, target()); }
                catch (SocketException) { player.Close(); continue; }
                lock (open) open.AddRange([player, server]);
                _ = Pump(player, server, up: true);
                _ = Pump(server, player, up: false);
            }
        }
        catch (Exception error) when (error is SocketException or ObjectDisposedException) { }
    }

    private async Task Pump(TcpClient from, TcpClient to, bool up)
    {
        var buffer = new byte[4096];
        try
        {
            while (await from.GetStream().ReadAsync(buffer) is > 0 and var count)
            {
                if (up && CutAfter is { } limit && (bytesUp += count) > limit) { bytesUp = 0; Cut(); return; }
                if (!up && LoseReplies) continue;
                await to.GetStream().WriteAsync(buffer.AsMemory(0, count));
            }
        }
        catch (Exception error) when (error is IOException or ObjectDisposedException or InvalidOperationException) { }
        from.Close();
        to.Close();
    }

    public void Dispose()
    {
        listener.Stop();
        Cut();
    }
}
