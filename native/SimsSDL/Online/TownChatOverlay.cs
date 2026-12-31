using SimsTown;
using Image = SimsSDL.UI.OriginalGameplayOverlay.Image;
using Part = SimsSDL.UI.OriginalGameplayOverlay.Part;
using Key = SimsSDL.LiveController.Key;

namespace SimsSDL.Online;

/// <summary>
/// The chat window. Closed, it's a small tab and the last few messages, which fade so they don't cover the lot.
/// Open, it has the whole conversation, who's here and a line to type on, and takes every key until it's closed.
/// </summary>
internal sealed class TownChatOverlay(SimsBitmapFont font, UIDevice device)
{
    private const int MaxWidth = 380, OpenHeight = 190, PeopleWidth = 112, Margin = 8, Padding = 8;
    private const int TabHeight = 20, FieldHeight = 24, ClosedLines = 5;
    private const int MostKept = 200;
    private static readonly TimeSpan Shown = TimeSpan.FromSeconds(12), Fade = TimeSpan.FromSeconds(2);
    private static readonly (byte, byte, byte) NameColor = (120, 220, 255), NoticeColor = (240, 214, 130);

    private sealed record Entry(string? Sender, string Text, long At);

    private readonly ClassicUi ui = new(device, font);
    private readonly SingleLineEditor editor = new(font, device, TownProtocol.MaxChatLength);
    // Dark enough to read white text over snow, light enough to still see the lot. Colours are premultiplied.
    private readonly Image backing = new(new UITexture(1, 1, [7, 13, 26, 228]), new(1, 1)), faint = new(new UITexture(1, 1, [6, 11, 22, 190]), new(1, 1)), line = new(new UITexture(1, 1, [70, 96, 128, 255]), new(1, 1));
    private readonly List<Entry> entries = [];
    private readonly LruCache<(string, int), string[]> wrapped = new(256);
    private int scroll, unread;
    private bool swallowOpeningKey;

    internal bool Open { get; private set; }
    internal string Draft => editor.Text;
    internal string Title { get; set; } = "";
    /// <summary>Who's here, and what they're doing.</summary>
    internal IReadOnlyList<(string Name, string Detail, bool Away)> People { get; set; } = [];
    /// <summary>One short line about the connection, such as "Reconnecting…". Null when all is well.</summary>
    internal string? Status { get; set; }
    /// <summary>Only tests set this.</summary>
    internal Func<long> Clock { get; set; } = () => Environment.TickCount64;

    internal void Add(ChatLine said) => Add(said.Sender, said.Text);
    internal void AddNotice(string text) => Add(null, text);

    internal void AddHistory(IEnumerable<ChatLine> lines)
    {
        foreach (var said in lines) entries.Add(new Entry(said.Sender, said.Text, long.MinValue / 2));
    }

    private void Add(string? sender, string text)
    {
        entries.Add(new Entry(sender, text, Clock()));
        if (entries.Count > MostKept) entries.RemoveAt(0);
        if (scroll > 0) scroll++;
        if (!Open && sender is not null) unread++;
    }

    internal void Show(bool byKey)
    {
        Open = true;
        unread = 0;
        scroll = 0;
        // The letter that opens the window also arrives as text a moment later.
        swallowOpeningKey = byKey;
    }

    internal void Hide()
    {
        Open = false;
        editor.CancelDrag();
    }

    // Input. All of it goes no further while the window is open.

    internal void Insert(string text)
    {
        if (swallowOpeningKey)
        {
            swallowOpeningKey = false;
            if (text.Equals("t", StringComparison.OrdinalIgnoreCase)) return;
        }
        editor.Insert(text);
    }

    /// <summary>Returns the message to send, if this key finished one.</summary>
    internal string? Press(Key key, bool extend, bool shortcut)
    {
        swallowOpeningKey = false;
        switch (key)
        {
            case Key.Escape:
                Hide();
                break;
            case Key.Enter:
                var text = editor.Text.Trim();
                editor.Reset("");
                scroll = 0;
                if (text.Length > 0) return text;
                Hide();
                break;
            case Key.PageUp: Scroll(5); break;
            case Key.PageDown: Scroll(-5); break;
            default: editor.Handle(key, extend, shortcut); break;
        }
        return null;
    }

    internal void Scroll(int lines) => scroll = Math.Max(0, scroll + lines);

    /// <summary>Returns true if the press landed on the chat, so nothing underneath should get it.</summary>
    internal bool PointerDown(CGPoint at, CGSize canvas, bool onLot, bool extend)
    {
        if (!Open)
        {
            if (!Tab(canvas, onLot).Contains(at)) return false;
            Show(byKey: false);
            return true;
        }
        if (Tab(canvas, onLot).Contains(at) || !Window(canvas, onLot).Contains(at))
        {
            bool inside = Tab(canvas, onLot).Contains(at);
            Hide();
            return inside;
        }
        if (Field(canvas, onLot).Contains(at)) editor.Press(at.X, FieldText(canvas, onLot), extend);
        return true;
    }

    internal bool Dragging => editor.Dragging;
    internal void Drag(CGPoint at, CGSize canvas, bool onLot, bool release) => editor.Drag(at.X, FieldText(canvas, onLot), release);
    internal bool Covers(CGPoint at, CGSize canvas, bool onLot) => (Open ? Window(canvas, onLot) : Tab(canvas, onLot)).Contains(at);

    // Layout. On a lot the control panel fills the bottom, and on the map the buttons fill the top.

    private static int Width(CGSize canvas) => (int)Math.Clamp(canvas.Width - 2 * Margin, 120, MaxWidth);
    private static CGRect Tab(CGSize canvas, bool onLot) => new(Margin, onLot ? 46 : canvas.Height - Margin - TabHeight, 150, TabHeight);

    private static CGRect Window(CGSize canvas, bool onLot)
    {
        var tab = Tab(canvas, onLot);
        var room = onLot ? canvas.Height - tab.Y - 160 : canvas.Height - 100;
        var height = Math.Clamp(room, 90, OpenHeight);
        return new(Margin, onLot ? tab.Y : tab.MaxY - height, Width(canvas), height);
    }

    private static CGRect Field(CGSize canvas, bool onLot)
    {
        var window = Window(canvas, onLot);
        return new(window.X + Padding, window.MaxY - Padding - FieldHeight, window.Width - 2 * Padding, FieldHeight);
    }

    private static CGRect FieldText(CGSize canvas, bool onLot)
    {
        var field = Field(canvas, onLot);
        return new(field.X + 7, field.Y, field.Width - 14, field.Height);
    }

    private int LineHeight => font.LineHeight + 1;

    private string[] Wrap(string text, int width)
    {
        if (wrapped.TryGetValue((text, width), out var lines) && lines is not null) return lines;
        var result = new List<string>();
        foreach (var part in font.WrappedLines(text, width))
        {
            // The game's own wrapping leaves a long word on one line. Links and "aaaaa" would run off the edge.
            var rest = part;
            while (font.TextWidth(rest) > width && rest.Length > 1)
            {
                var fits = 1;
                while (fits < rest.Length && font.TextWidth(rest[..(fits + 1)]) <= width) fits++;
                if (char.IsHighSurrogate(rest[fits - 1]) && fits > 1) fits--;
                result.Add(rest[..fits]);
                rest = rest[fits..];
            }
            result.Add(rest);
        }
        return wrapped[(text, width)] = result.Count == 0 ? [""] : [.. result];
    }

    // Drawing

    internal IReadOnlyList<Part> Draw(CGSize canvas, bool onLot)
    {
        var parts = new List<Part>(64);
        if (Open) DrawOpen(parts, canvas, onLot);
        else DrawClosed(parts, canvas, onLot);
        return parts;
    }

    private void DrawClosed(List<Part> parts, CGSize canvas, bool onLot)
    {
        var tab = Tab(canvas, onLot);
        parts.Add(new(backing, tab));
        var label = Status ?? (unread > 0 ? $"{unread} new · T to chat" : $"T to chat · {People.Count(person => !person.Away)} here");
        parts.Add(ui.Label(label, tab.InsetBy(6, 0), Status is not null ? NoticeColor : unread > 0 ? SimsVectorUiKit.TextHover : SimsVectorUiKit.TextNormal));

        var now = Clock();
        var width = Width(canvas) - 2 * Padding;
        var rows = new List<(Entry Entry, string Text, bool First, float Opacity)>();
        foreach (var entry in entries.AsEnumerable().Reverse())
        {
            var age = now - entry.At;
            if (age < 0 || age >= Shown.TotalMilliseconds) break;
            var opacity = (float)Math.Clamp((Shown.TotalMilliseconds - age) / Fade.TotalMilliseconds, 0, 1);
            var lines = Wrap(Whole(entry), width);
            for (var index = lines.Length - 1; index >= 0 && rows.Count < ClosedLines; index--) rows.Add((entry, lines[index], index == 0, opacity));
            if (rows.Count >= ClosedLines) break;
        }
        rows.Reverse();
        var top = onLot ? tab.MaxY + 3 : tab.Y - 3 - rows.Count * LineHeight;
        foreach (var (entry, text, first, opacity) in rows)
        {
            var row = new CGRect(Margin, top, Width(canvas), LineHeight);
            parts.Add(new Part(faint, row) { Opacity = opacity });
            DrawLine(parts, entry, text, first, row.InsetBy(Padding, 0), opacity);
            top += LineHeight;
        }
    }

    private void DrawOpen(List<Part> parts, CGSize canvas, bool onLot)
    {
        var window = Window(canvas, onLot);
        parts.Add(new(backing, window));
        var header = new CGRect(window.X + Padding, window.Y + 3, window.Width - 2 * Padding, LineHeight + 2);
        parts.Add(ui.Label(Title, header with { Width = header.Width * 0.6 }, SimsVectorUiKit.TextHover));
        parts.Add(ui.Label(Status ?? "Esc to close", header with { X = header.X + header.Width * 0.6, Width = header.Width * 0.4 }, Status is null ? SimsVectorUiKit.TextMuted : NoticeColor, right: true));
        parts.Add(new(line, new(window.X, header.MaxY + 1, window.Width, 1)));

        var field = Field(canvas, onLot);
        var body = new CGRect(header.X, header.MaxY + 5, header.Width, field.Y - header.MaxY - 9);
        // A narrow window needs all its width for what people say.
        var people = window.Width >= 300 ? PeopleWidth : 0;
        var visible = Math.Max(1, (int)(body.Height / LineHeight));
        var width = (int)body.Width - people - (people > 0 ? 6 : 0);
        var rows = entries.SelectMany(entry => Wrap(Whole(entry), width).Select((text, index) => (Entry: entry, Text: text, First: index == 0))).ToArray();
        scroll = Math.Clamp(scroll, 0, Math.Max(0, rows.Length - visible));
        var top = body.Y;
        foreach (var (entry, text, first) in rows.SkipLast(scroll).TakeLast(visible))
        {
            DrawLine(parts, entry, text, first, new(body.X, top, width, LineHeight), 1);
            top += LineHeight;
        }
        if (rows.Length == 0) parts.Add(ui.Label("Say hello to everyone on this server.", new(body.X, body.Y, width, LineHeight), SimsVectorUiKit.TextMuted));

        if (people > 0)
        {
            var left = body.MaxX - people;
            parts.Add(new(line, new(left - 4, body.Y, 1, body.Height)));
            top = body.Y;
            var shown = visible / 2 >= People.Count ? People.Count : Math.Max(0, visible / 2 - 1);
            foreach (var (name, detail, away) in People.Take(shown))
            {
                parts.Add(ui.Label(name, new(left, top, people, LineHeight), away ? SimsVectorUiKit.TextMuted : NameColor));
                parts.Add(ui.Label(away ? "Lost connection" : detail, new(left, top + LineHeight, people, LineHeight), SimsVectorUiKit.TextMuted));
                top += 2 * LineHeight;
            }
            if (shown < People.Count) parts.Add(ui.Label($"and {People.Count - shown} more", new(left, top, people, LineHeight), SimsVectorUiKit.TextMuted));
        }

        parts.Add(new(ClassicUi.Well((int)field.Width, (int)field.Height), field));
        editor.Draw(FieldText(canvas, onLot), parts.Add);
    }

    private static string Whole(Entry entry) => entry.Sender is { } sender ? $"{sender}: {entry.Text}" : entry.Text;

    private void DrawLine(List<Part> parts, Entry entry, string text, bool first, CGRect row, float opacity)
    {
        void Label(string value, double x, (byte, byte, byte) color)
        {
            var part = ui.Label(value, new(x, row.Y, row.MaxX - x + 4, row.Height), color);
            part.Opacity = opacity;
            parts.Add(part);
        }
        if (entry.Sender is null) { Label(text, row.X, NoticeColor); return; }
        var name = entry.Sender + ":";
        if (!first || !text.StartsWith(name, StringComparison.Ordinal)) { Label(text, row.X, SimsVectorUiKit.TextHover); return; }
        Label(name, row.X, NameColor);
        var rest = text[name.Length..].TrimStart();
        if (rest.Length > 0) Label(rest, row.X + font.TextWidth(name + " "), SimsVectorUiKit.TextHover);
    }
}
