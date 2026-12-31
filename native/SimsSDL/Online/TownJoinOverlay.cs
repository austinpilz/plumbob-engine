using SimsTown;
using Image = SimsSDL.UI.OriginalGameplayOverlay.Image;
using Part = SimsSDL.UI.OriginalGameplayOverlay.Part;
using Key = SimsSDL.LiveController.Key;

namespace SimsSDL.Online;

/// <summary>The Join Server window: an address, a name and a code, and room to say what went wrong.</summary>
internal sealed class TownJoinOverlay
{
    internal sealed record Request(string Address, string Name, string Code);
    internal enum Result { None, Join, Cancel }

    private const int PanelWidth = 440, FieldLeft = 134, FieldWidth = 282, RowTop = 50, RowPitch = 36, FieldHeight = 26, ButtonWidth = 100, ButtonHeight = 24;
    private const int MostProblemLines = 11;
    private static readonly (string Label, string Hint)[] Fields =
        [("Server address", "192.168.1.5 or sims.example.com"), ("Your name", "Shown to other players"), ("Join code", "Ask whoever runs the server")];
    private static readonly (byte, byte, byte) ProblemColor = (255, 196, 140);

    private readonly SimsBitmapFont font;
    private readonly ClassicUi ui;
    private readonly SingleLineEditor[] editors;
    private readonly Image dim = new(new UITexture(1, 1, [0, 4, 24, 138]), new(1, 1));
    private string[] problem = [];
    private CGPoint? pointer;
    private Result pressed;
    private int focus;

    internal bool Busy { get; private set; }
    internal Request Entered => new(editors[0].Text.Trim(), editors[1].Text.Trim(), editors[2].Text.Trim());

    internal TownJoinOverlay(SimsBitmapFont font, UIDevice device, Request? last)
    {
        this.font = font;
        ui = new ClassicUi(device, font);
        editors = [new(font, device, 253), new(font, device, TownProtocol.MaxNameLength), new(font, device, 64)];
        editors[0].Reset(last?.Address ?? "");
        editors[1].Reset(last?.Name ?? "");
        editors[2].Reset(last?.Code ?? "");
        focus = Math.Max(0, Array.FindIndex(editors, editor => editor.Text.Length == 0));
    }

    internal void Start()
    {
        Busy = true;
        problem = [];
    }

    internal void Fail(string message, IReadOnlyList<string> details)
    {
        Busy = false;
        var lines = font.WrappedLines(message, PanelWidth - 48).ToList();
        foreach (var detail in details)
        {
            var wrapped = font.WrappedLines("• " + detail, PanelWidth - 48);
            if (lines.Count + wrapped.Count > MostProblemLines - 1 && detail != details[^1])
            {
                lines.Add("The rest of the list is in the log.");
                break;
            }
            lines.AddRange(wrapped);
        }
        problem = [.. lines];
    }

    private bool Ready => !Busy && editors.All(editor => !string.IsNullOrWhiteSpace(editor.Text));

    // Input

    internal void Insert(string text)
    {
        if (!Busy) editors[focus].Insert(text);
    }

    internal Result Press(Key key, bool extend, bool shortcut)
    {
        switch (key)
        {
            case Key.Escape: return Result.Cancel;
            case Key.Enter when Ready: return Result.Join;
            case Key.Enter when !Busy: focus = Array.FindIndex(editors, editor => string.IsNullOrWhiteSpace(editor.Text)); break;
            case Key.Tab or Key.Down or Key.Up:
                var step = key is Key.Up || key is Key.Tab && extend ? editors.Length - 1 : 1;
                focus = (focus + step) % editors.Length;
                editors[focus].Handle(new Key.End(), false, false);
                break;
            default:
                if (!Busy) editors[focus].Handle(key, extend, shortcut);
                break;
        }
        return Result.None;
    }

    internal void PointerDown(CGPoint at, CGSize canvas, bool extend)
    {
        var local = Local(at, canvas);
        pointer = local;
        pressed = ButtonAt(local);
        if (Busy) return;
        for (var index = 0; index < editors.Length; index++)
            if (Field(index).Contains(local))
            {
                focus = index;
                editors[index].Press(local.X, Text(index), extend);
            }
    }

    internal void PointerMoved(CGPoint at, CGSize canvas)
    {
        pointer = Local(at, canvas);
        editors[focus].Drag(pointer.Value.X, Text(focus), release: false);
    }

    internal Result PointerUp(CGPoint at, CGSize canvas)
    {
        var local = Local(at, canvas);
        editors[focus].Drag(local.X, Text(focus), release: true);
        var chosen = pressed != Result.None && ButtonAt(local) == pressed ? pressed : Result.None;
        pressed = Result.None;
        return chosen;
    }

    // Layout, in a panel that grows to fit the problem

    private int PanelHeight => RowTop + Fields.Length * RowPitch + (problem.Length > 0 ? problem.Length * (font.LineHeight + 1) + 10 : 0) + 18 + ButtonHeight + 16;
    private static CGRect Field(int row) => new(FieldLeft, RowTop + row * RowPitch, FieldWidth, FieldHeight);
    private static CGRect Text(int row) => Field(row).InsetBy(8, 0);
    private CGRect Button(Result which) => new(which == Result.Join ? PanelWidth - 20 - ButtonWidth : 20, PanelHeight - 16 - ButtonHeight, ButtonWidth, ButtonHeight);
    private CGPoint Origin(CGSize canvas) => new(Math.Floor((canvas.Width - PanelWidth) / 2), Math.Floor((canvas.Height - PanelHeight) / 2));
    private CGPoint Local(CGPoint at, CGSize canvas) => new(at.X - Origin(canvas).X, at.Y - Origin(canvas).Y);
    private Result ButtonAt(CGPoint local) => Button(Result.Cancel).Contains(local) ? Result.Cancel : Ready && Button(Result.Join).Contains(local) ? Result.Join : Result.None;

    internal IReadOnlyList<(string Label, CGRect Rect)> Controls(CGSize canvas)
    {
        var origin = Origin(canvas);
        var controls = Fields.Select((field, index) => (field.Label, Field(index).OffsetBy(origin.X, origin.Y))).ToList();
        controls.Add(("Cancel", Button(Result.Cancel).OffsetBy(origin.X, origin.Y)));
        if (Ready) controls.Add(("Join", Button(Result.Join).OffsetBy(origin.X, origin.Y)));
        return controls;
    }

    internal IReadOnlyList<Part> Draw(CGSize canvas)
    {
        var parts = new List<Part>(48) { new(dim, new(0, 0, canvas.Width, canvas.Height)) };
        var origin = Origin(canvas);
        void Add(Part part) => parts.Add(new Part(part.Image, part.Rect.OffsetBy(origin.X, origin.Y)) { UV = part.UV, Opacity = part.Opacity });

        Add(ClassicUi.Panel(new(0, 0, PanelWidth, PanelHeight)));
        var title = ui.Label("JOIN SERVER", new(0, 14, PanelWidth, 24), SimsVectorUiKit.TextHover);
        Add(new Part(title.Image, title.Rect with { X = Math.Floor((PanelWidth - title.Rect.Width) / 2) }));
        for (var row = 0; row < Fields.Length; row++)
        {
            var field = Field(row);
            Add(ui.Label(Fields[row].Label, new(24, field.Y, FieldLeft - 30, field.Height), SimsVectorUiKit.TextNormal));
            Add(new(ClassicUi.Well((int)field.Width, (int)field.Height), field));
            if (editors[row].Text.Length == 0 && (Busy || row != focus)) Add(ui.Label(Fields[row].Hint, Text(row), SimsVectorUiKit.TextMuted));
            else editors[row].Draw(Text(row), Add, focused: row == focus && !Busy);
        }
        double top = RowTop + Fields.Length * RowPitch + 4;
        foreach (var line in problem)
        {
            Add(ui.Label(line, new(24, top, PanelWidth - 44, font.LineHeight), ProblemColor));
            top += font.LineHeight + 1;
        }
        foreach (var (which, label) in new[] { (Result.Cancel, "Cancel"), (Result.Join, Busy ? "Joining…" : "Join") })
        {
            var rect = Button(which);
            bool disabled = which == Result.Join && !Ready, over = pointer is { } at && rect.Contains(at), down = over && pressed == which;
            ClassicUi.DrawDialogButton(rect, ClassicUi.ButtonState(over, down, disabled), null, Add);
            var text = ui.Label(label, rect, disabled ? SimsVectorUiKit.TextDialogDisabled : over ? SimsVectorUiKit.TextHover : SimsVectorUiKit.TextNormal);
            Add(new Part(text.Image, text.Rect with { X = Math.Floor(rect.MidX - text.Rect.Width / 2) + (down ? 1 : 0), Y = text.Rect.Y + (down ? 1 : 0) }));
        }
        return parts;
    }
}
