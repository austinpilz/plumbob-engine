namespace SimsEngine.Simulation;

public sealed partial class SimulationWorld
{
    public static bool IsInternalUserLabel(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return true;
        var label = value.AsSpan().Trim();
        if (!label.StartsWith("user", StringComparison.OrdinalIgnoreCase)) return false;
        var suffix = label[4..];
        if (suffix.StartsWith("_")) suffix = suffix[1..];
        return !suffix.IsEmpty && !suffix.ContainsAnyExceptInRange('0', '9');
    }

    public static string CharacterName(string? preferred, string? fallback, string? label = null)
    {
        if (!IsInternalUserLabel(preferred)) return preferred!;
        if (!IsInternalUserLabel(fallback)) return fallback!;
        if (label is null) return "";
        var split = label.IndexOf(" - ", StringComparison.Ordinal);
        if (split > 0 && IsInternalUserLabel(label[..split])) label = label[(split + 3)..].Trim();
        return IsInternalUserLabel(label) ? "" : label;
    }

    public string SimDisplayName(XPerson person)
    {
        Neighbors.TryGetValue(person[PersonData.NeighborId], out var neighbor);
        return CharacterDisplayName(person, neighbor);
    }

    public string NeighborDisplayName(NeighborState neighbor) => CharacterDisplayName(null, neighbor);

    internal string CharacterDisplayName(XObject? live, NeighborState? neighbor)
    {
        var key = live?.TypeRecord?.Key ?? neighbor?.TypeRecordKey ?? 0;
        var entry = ObjectRegistry?.Find(unchecked((uint)key));
        bool IsDisplayName(string value)
        {
            if (IsInternalUserLabel(value)) return false;
            if (entry is null || entry.Definition[Formats.ObjdField.Type] != XPerson.PersonType) return true;
            var source = entry.Source.AsSpan();
            var file = source[(source.LastIndexOfAny('/', '\\', ':') + 1)..];
            var name = value.AsSpan().Trim();
            return !name.Equals(Path.GetFileNameWithoutExtension(file), StringComparison.OrdinalIgnoreCase) &&
                   !name.Equals(file, StringComparison.OrdinalIgnoreCase);
        }

        if (live?.Name is { } liveName && IsDisplayName(liveName)) return liveName;
        if (neighbor?.Name is { } savedName && IsDisplayName(savedName)) return savedName;
        if (live?.TypeRecord?.CatalogName is { } catalog && !IsInternalUserLabel(catalog)) return catalog;
        try
        {
            var name = CharacterName(entry?.CatalogString(0, Language), Language == 1 ? null : entry?.CatalogString(0, 1));
            if (name.Length != 0) return name;
        }
        catch (Exception error) when (error is InvalidDataException or Formats.ResourceFormatException) { }
        return CharacterName(null, null, live?.TypeRecord?.Name);
    }
}
