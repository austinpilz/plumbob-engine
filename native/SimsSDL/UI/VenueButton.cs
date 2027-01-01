namespace SimsSDL.UI;

internal sealed class VenueButton(GameContent content, UIDevice device, SimsBitmapFont font)
{
    private readonly ClassicUi.Captions captions = new(content, device, font);
    private OriginalGameplayOverlay.Image? button;

    internal string? Label { get; set; }
    internal bool InClub { get; set; }
    internal bool Hovered { get; set; }
    internal bool Pressed { get; set; }

    internal static CGRect Bounds(CGSize canvas) => new(Math.Floor(canvas.Width) - 154, 9, 144, 33);

    internal void Draw(CGSize canvas, List<OriginalGameplayOverlay.Part> parts)
    {
        if (Label == null) return;
        if (button == null)
        {
            var bitmap = new SimsBitmap(content.Read(ClassicUi.DialogButtonResource));
            button = OriginalGameplayOverlay.CreateImage(device, bitmap.Width, bitmap.Height, bitmap.Rgba, magenta: true);
        }
        var bounds = Bounds(canvas);
        bool down = Hovered && Pressed;
        ClassicUi.DrawDialogButton(bounds, ClassicUi.ButtonState(Hovered, down), button, parts.Add);
        parts.Add(captions.Draw(Label, bounds.InsetBy(13, 0).OffsetBy(0, down ? 1 : 0), new(10, "center"),
            down ? SimsVectorUiKit.TextSelected : Hovered ? SimsVectorUiKit.TextHover : SimsVectorUiKit.TextNormal));
    }
}
