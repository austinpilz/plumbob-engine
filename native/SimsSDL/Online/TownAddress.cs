namespace SimsSDL.Online;

/// <summary>
/// Where a town server is. Players type anything from "192.168.1.5" to "https://sims.example.com".
/// Without a scheme it's plain HTTP on the usual port, which is what a server on the same network speaks.
/// </summary>
internal sealed record TownAddress(Uri Base)
{
    internal const int DefaultPort = 4850;

    internal static TownAddress? Parse(string? text)
    {
        text = text?.Trim().TrimEnd('/');
        if (string.IsNullOrEmpty(text) || text.Length > 253 || text.Any(char.IsWhiteSpace)) return null;
        var hasScheme = text.Contains("://", StringComparison.Ordinal);
        if (!Uri.TryCreate(hasScheme ? text : "http://" + text, UriKind.Absolute, out var uri) ||
            uri.Scheme is not ("http" or "https") || uri.UserInfo.Length > 0 || uri.Query.Length > 0 || uri.Fragment.Length > 0) return null;
        // "host:80" is a real choice, but Uri hides it because 80 is the scheme's own default.
        var hasPort = !uri.IsDefaultPort || text.EndsWith(":80", StringComparison.Ordinal);
        var builder = new UriBuilder(uri) { Port = hasScheme || hasPort ? uri.Port : DefaultPort, Path = uri.AbsolutePath.TrimEnd('/') + "/" };
        return new TownAddress(builder.Uri);
    }

    internal Uri Http(string path) => new(Base, path.TrimStart('/'));
    internal Uri Socket(string path) => new UriBuilder(Http(path)) { Scheme = Base.Scheme == "https" ? "wss" : "ws" }.Uri;

    /// <summary>The shortest way to write it, for showing and remembering.</summary>
    public override string ToString()
    {
        var path = Base.AbsolutePath.TrimEnd('/');
        return Base.Scheme == "https" ? $"https://{Base.Authority}{path}"
            : Base.Port == DefaultPort ? Base.Host + path : $"{Base.Host}:{Base.Port.ToString(CultureInfo.InvariantCulture)}{path}";
    }
}
