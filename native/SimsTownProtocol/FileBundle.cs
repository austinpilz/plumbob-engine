using System.Buffers.Binary;
using System.Security.Cryptography;
using System.Text.Json;

namespace SimsTown;

/// <summary>
/// Several town files in one body, so a download or a save always arrives whole or not at all.
/// Layout: a 4-byte little-endian header length, a JSON header, then every file's bytes in header order.
/// </summary>
public sealed record FileBundle(IReadOnlyDictionary<string, byte[]> Files, IReadOnlyList<string> Deleted)
{
    private const int MaxHeaderBytes = 1024 * 1024;

    private sealed record Entry(string Path, int Size, string Hash);
    private sealed record Header(IReadOnlyList<Entry> Files, IReadOnlyList<string>? Deleted);

    public static string Hash(ReadOnlySpan<byte> data) => Convert.ToHexStringLower(SHA256.HashData(data));

    public byte[] Write()
    {
        var entries = Files.Select(file => new Entry(file.Key, file.Value.Length, Hash(file.Value))).ToArray();
        var header = JsonSerializer.SerializeToUtf8Bytes(new Header(entries, Deleted), TownProtocol.Json);
        var output = new byte[checked(4 + header.Length + entries.Sum(entry => entry.Size))];
        BinaryPrimitives.WriteInt32LittleEndian(output, header.Length);
        header.CopyTo(output, 4);
        var at = 4 + header.Length;
        foreach (var entry in entries)
        {
            Files[entry.Path].CopyTo(output, at);
            at += entry.Size;
        }
        return output;
    }

    /// <exception cref="InvalidDataException">The body is cut short, padded, repeats a path or doesn't match its hashes.</exception>
    public static FileBundle Read(ReadOnlyMemory<byte> data)
    {
        if (data.Length < 4) throw new InvalidDataException("The file bundle is empty.");
        var headerLength = BinaryPrimitives.ReadInt32LittleEndian(data.Span);
        if (headerLength is <= 0 or > MaxHeaderBytes || headerLength > data.Length - 4)
            throw new InvalidDataException("The file bundle has a bad header.");
        Header header;
        try
        {
            header = JsonSerializer.Deserialize<Header>(data.Span.Slice(4, headerLength), TownProtocol.Json) is { Files: not null } parsed
                ? parsed : throw new InvalidDataException("The file bundle has a bad header.");
        }
        catch (JsonException error) { throw new InvalidDataException("The file bundle has a bad header.", error); }

        var deleted = header.Deleted ?? [];
        if (header.Files.Count > TownProtocol.MaxSaveFiles || deleted.Count > TownProtocol.MaxSaveFiles)
            throw new InvalidDataException("The file bundle lists too many files.");
        // Windows and macOS treat these as one file, so two spellings of a path would overwrite each other.
        var files = new Dictionary<string, byte[]>(StringComparer.OrdinalIgnoreCase);
        var at = 4 + headerLength;
        foreach (var entry in header.Files)
        {
            if (entry is not { Path: not null, Hash: not null } || entry.Size < 0 || entry.Size > data.Length - at)
                throw new InvalidDataException("The file bundle is cut short.");
            var bytes = data.Slice(at, entry.Size).ToArray();
            if (Hash(bytes) != entry.Hash) throw new InvalidDataException($"{entry.Path} was damaged on the way.");
            if (!files.TryAdd(entry.Path, bytes)) throw new InvalidDataException($"The file bundle repeats {entry.Path}.");
            at += entry.Size;
        }
        if (at != data.Length) throw new InvalidDataException("The file bundle has extra data at the end.");
        if (deleted.Any(path => path is null || files.ContainsKey(path)))
            throw new InvalidDataException("The file bundle both keeps and deletes a file.");
        return new FileBundle(files, deleted);
    }
}
