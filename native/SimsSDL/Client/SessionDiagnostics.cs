using System.Diagnostics;

namespace SimsSDL.Client;

internal sealed class SessionDiagnostics
{
    private readonly Lock _gate = new();
    private readonly Queue<(long At, string Action)> _recent = new();
    private readonly Dictionary<string, int> _failures = new(StringComparer.Ordinal);
    private readonly HashSet<(string Category, int Detail)> _samples = new();
    private readonly HashSet<string> _notices = new(StringComparer.Ordinal);
    private readonly Queue<(string Title, string Text)> _pending = new();
    private string? _view;
    private long _viewTime;

    internal void UpdateView(string view)
    {
        lock (_gate)
        {
            _view = view;
            _viewTime = Stopwatch.GetTimestamp();
        }
    }

    internal void RecordAction(string operation, IReadOnlyDictionary<string, object?>? parameters)
    {
        if (operation is not ("openLot" or "closeLot" or "neighborhood" or "save" or "load" or "restoreBackup"
            or "createHousehold" or "moveInFamily" or "speed" or "blockSimulator" or "selectSim" or "dialogResponse"
            or "interact" or "groundInteract" or "cancelAction" or "level" or "walls" or "roofs" or "cameraOrientation"
            or "buyObject" or "moveObject" or "sellObject" or "recolourObject" or "architecture" or "architectureBatch"
            or "roof" or "undo" or "redo" or "pluginAction" or "travelFilter" or "quit")) return;

        var action = operation;
        if (parameters is not null)
        {
            foreach (var (key, value) in parameters)
                if ((key is "house" or "neighborhood" or "level" or "speed" or "blocked" or "sim" or "object" or "guid"
                    or "family" or "objectID" or "moveInFamily" or "roofs" || key == "value" && operation is "speed" or "level" or "cameraOrientation")
                    && value is int or uint or long or short or ushort or byte or bool)
                    action += $" {key}={value}";
        }
        AddAction(action);
    }

    internal void RecordBuildRefusal(string reason) => AddAction($"Build refused ({reason})");

    private void AddAction(string action)
    {
        lock (_gate)
        {
            if (_recent.Count >= 16) _recent.Dequeue();
            _recent.Enqueue((Stopwatch.GetTimestamp(), action));
        }
    }

    internal bool ShouldReport(string category, string detail, out int count)
    {
        lock (_gate)
        {
            if (_failures.Count >= 64 && !_failures.ContainsKey(category)) category = "other";
            count = _failures[category] = _failures.GetValueOrDefault(category) + 1;
            bool newDetail = _samples.Count < 128 && _samples.Add((category, StringComparer.Ordinal.GetHashCode(detail)));
            return newDetail || count is 1 or 10 or 100 or 1000;
        }
    }

    internal void NotifyOnce(string title, string text)
    {
        lock (_gate)
        {
            if (_notices.Add(title)) _pending.Enqueue((title, text));
        }
    }

    internal void DeferNotice(string title, string text)
    {
        lock (_gate)
        {
            if (_pending.Count < 8 && !_pending.Contains((title, text))) _pending.Enqueue((title, text));
        }
    }

    internal bool HasNotice
    {
        get { lock (_gate) return _pending.Count != 0; }
    }

    internal bool TryNotice(out (string Title, string Text) notice)
    {
        lock (_gate) return _pending.TryDequeue(out notice);
    }

    internal string Describe()
    {
        lock (_gate)
        {
            long now = Stopwatch.GetTimestamp();
            string Age(long at) => FormattableString.Invariant($"{Stopwatch.GetElapsedTime(at, now).TotalSeconds:0.0}s ago");
            string view = _view is null ? "no game view yet" : $"{_view} ({Age(_viewTime)})";
            string actions = string.Join(" > ", _recent.Select(item => $"{item.Action} ({Age(item.At)})"));
            string failures = string.Join(", ", _failures.OrderByDescending(p => p.Value).Select(p => $"{p.Key}={p.Value}"));
            return view + (actions.Length > 0 ? $"\nRecent actions: {actions}" : "")
                + (failures.Length > 0 ? $"\nFailure counts: {failures}" : "");
        }
    }
}
