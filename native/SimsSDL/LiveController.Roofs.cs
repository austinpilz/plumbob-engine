using System.Text.Json;
using SimsEngine.World;

namespace SimsSDL;

internal sealed partial class LiveController
{
    private readonly record struct RoofBrush(DrawnRoof Area, bool Erase, DrawnRoof? Target, bool Automatic)
    {
        public bool Single => Area.Width == 1 && Area.Depth == 1 && Area.Shape != RoofShape.Dormer;

        public object Payload => new
        {
            Area.X, Area.Y, Area.Width, Area.Depth, Area.Level, shape = (int)Area.Shape, Area.Facing, Area.Window,
            erase = Erase, hover = Single, target = Target
        };
    }

    private RoofBrush? _roofStroke;
    private RoofBrush? _roofBrush;
    private RoofBrush? _sentRoofBrush;
    private int? _roofFacing;
    private string? _roofPreviewRequest;
    private string? _roofDrawRequest;
    private string? _roofTip;
    private int? _levelBeforeRoofs;

    private int LevelBehindRoofs =>
        EffectiveRoofsVisible && _levelBeforeRoofs is { } level && LevelAvailable(level) ? level : EffectiveViewLevel;

    private void RememberLevelBeforeRoofs()
    {
        if (!EffectiveRoofsVisible)
        {
            _levelBeforeRoofs = EffectiveViewLevel;
        }
    }

    private void ReturnFromRoofs(Dictionary<string, object?> payload)
    {
        int level = LevelBehindRoofs;
        _levelBeforeRoofs = null;
        _pendingRoofsVisible = false;
        if (level != EffectiveViewLevel)
        {
            _pendingViewLevel = level;
            payload["level"] = level;
        }
    }

    private bool RoofToolReady =>
        BuildToolsReady && Renderer.RoofsVisible
        && Ui.Build.Kind == BuildCatalogPage.CatalogKind.Roof;

    private bool RoofToolShowsRoofs =>
        Ui.BuildMode
        && Ui.Build.ObjectTool is null
        && Ui.Build.TerrainMode is null
        && Ui.Build.Kind == BuildCatalogPage.CatalogKind.Roof;

    private bool DormerChosen => Ui.Build.RoofDrawShape == (int)RoofShape.Dormer;

    private bool RoofPieceSelected => Ui.Build.SelectedRoofPiece is not null;

    private bool RoofEraseHeld => DeleteModifier || ScriptDeleteModifier;

    private void RoofModifierChanged()
    {
        if (_roofStroke is null && RoofToolReady && Pointer is { } pointer)
        {
            UpdateRoofPreview(pointer);
        }
    }

    private void EditSelectedRoof(string field, object value)
    {
        if (!RoofPieceSelected)
        {
            return;
        }

        _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["edit"] = new Dictionary<string, object?>(StringComparer.Ordinal) { [field] = value },
        }, field == "delete" ? "ui_bld_dragtool_place" : "ui_click");
    }

    private void ClearRoofSelection(bool withSound)
    {
        if (!RoofPieceSelected)
        {
            return;
        }

        if (withSound)
        {
            PlayUISound("ui_click");
        }

        Ui.Build.SelectedRoofPiece = null;
        Send("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["pick"] = null });
    }

    private void SyncRoofSelection(IReadOnlyDictionary<string, JsonElement>? selected)
    {
        Ui.Build.SelectedRoofPiece = selected is null
            ? null
            : ((float)(selected.JsonDouble("pitch") ?? Ui.Build.SelectedRoofPitch), selected.JsonInt("edge"),
                (RoofShape)(selected.JsonInt("shape") ?? 0));
    }

    private void ChooseRoofDrawShape(int shape)
    {
        PlayUISound("ui_click");
        bool wasDormer = DormerChosen;
        Ui.Build.RoofDrawShape = shape;
        ClearRoofSelection(withSound: false);

        _roofFacing = null;
        CancelRoofStroke();
        if (wasDormer != DormerChosen)
        {
            RequestBuildCatalog(offset: 0);
        }
    }

    private void ChooseDormerWindow(uint guid)
    {
        PlayUISound("ui_click");
        Ui.Build.ChooseDormerWindow(guid);
        if (Pointer is { } pointer)
        {
            UpdateRoofPreview(pointer);
        }
    }

    private void ChooseAutoRoof(int style)
    {
        PlayUISound("ui_click");
        if (style == (int)AutoRoofStyle.Gable)
        {
            Ui.Build.SelectedRoofAuto = style;
            Ui.Build.SelectedRoofPiece = null;
            _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["bake"] = true });
            return;
        }

        Ui.Build.SelectedRoofAuto = style;
        Ui.Build.SelectedRoofPiece = null;
        _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["auto"] = style });
    }

    private void ChooseRoofTrim(int choice)
    {
        PlayUISound("ui_click");
        if (Ui.Build.SelectedRoofTrimChoice == choice)
        {
            return;
        }

        if (RoofPieceSelected)
        {
            EditSelectedRoof("edge", choice);
            return;
        }

        var trim = choice == 0 ? SimsEngine.World.RoofTrim.None : SimsEngine.World.LotRoofPlan.DefaultTrim;
        var color = choice == 2 ? SimsEngine.World.RoofTrimColor.White : SimsEngine.World.RoofTrimColor.Matching;
        Ui.Build.SelectedRoofTrim = (int)trim;
        Ui.Build.SelectedRoofTrimColor = (int)color;
        _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["trim"] = (int)trim,
            ["trimColor"] = (int)color,
        });
    }

    private RoofBrush? RoofBrushAt(CGPoint point, bool deleting, out bool outside)
    {
        outside = false;
        if (!RoofToolReady || OverPanelControls(point)) return null;
        if (!deleting && DormerChosen)
        {
            var hit = Renderer.SampleAt(Simd(point), SimdCanvas);
            if (hit is not { RoofLevel: int host }) return null;
            var tile = hit.Value.RoofTile;
            if (hit.Value.RoofPiece is { } piece)
            {
                if (piece.Shape == RoofShape.Dormer && _roofBrush is { Area: { Shape: RoofShape.Dormer } previous } &&
                    previous.Level == host && piece.Covers(previous.X, previous.Y)) return _roofBrush;
                if (tile is { } t)
                    tile = new GroundTile(Math.Clamp(t.X, piece.X, piece.Right - 1), Math.Clamp(t.Y, piece.Y, piece.Bottom - 1));
                else if (piece.Shape == RoofShape.Dormer) tile = new GroundTile(piece.X, piece.Y);
            }
            if (tile is not { } at) return null;
            return new RoofBrush(new DrawnRoof(host, at.X, at.Y, 1, 1, RoofShape.Dormer, 0,
                Window: Ui.Build.DormerWindow ?? 0), false, null, false);
        }
        GroundTile start, end;
        int level;
        DrawnRoof? target;
        bool automatic;
        var shape = deleting ? RoofShape.Gable : (RoofShape)Ui.Build.RoofDrawShape;
        if (_roofStroke is { } stroke)
        {
            start = new GroundTile(stroke.Area.X, stroke.Area.Y);
            level = stroke.Area.Level;
            if (Renderer.RoofBaseTileAt(Simd(point), SimdCanvas, level, start) is not { } last) return null;
            end = last;
            target = stroke.Target;
            automatic = stroke.Automatic;
        }
        else
        {
            var hit = Renderer.SampleAt(Simd(point), SimdCanvas);
            if (Renderer.RoofAt(Simd(point), SimdCanvas) is not { } aim) return null;
            target = hit?.RoofPiece;
            automatic = hit?.RoofLevel is not null && target is null;
            level = deleting && hit?.RoofLevel is int host ? host : aim.Level;
            start = end = level == aim.Level ? aim.Tile :
                Renderer.RoofBaseTileAt(Simd(point), SimdCanvas, level, aim.Tile) ?? aim.Tile;
        }

        int limit = (Renderer.Scene?.LotWidth ?? 64) - 1;
        if (end.X < 1 || end.Y < 1 || end.X >= limit || end.Y >= limit ||
            (_buildable is { } area && !area.Contains(end)))
        {
            outside = true;
            return null;
        }

        int width = Math.Abs(end.X - start.X) + 1;
        int depth = Math.Abs(end.Y - start.Y) + 1;
        int facing = deleting ? 0 : _roofFacing ?? DrawnRoof.DefaultFacing(shape, width, depth);
        var roof = new DrawnRoof(level, Math.Min(start.X, end.X), Math.Min(start.Y, end.Y), width, depth, shape, facing);
        return new RoofBrush(roof, deleting, target, automatic);
    }

    private bool StartRoofStroke(CGPoint point, bool deleting)
    {
        if (RoofBrushAt(point, deleting, out bool outside) is not { } brush)
        {
            var noHost = RoofToolReady && !deleting && DormerChosen && !OverPanelControls(point);
            if (!outside && !noHost) return false;
            RefuseBuild();
            ShowBuildRefusal(outside ? OutsideLotRefusal : "Place a dormer on a sloping roof.");
            return true;
        }

        _roofStroke = brush;
        PlayUISound("ui_bld_dragtool_mousedown");
        UpdateRoofBrush(brush);
        return true;
    }

    private bool TryTurnRoof(int steps)
    {
        if (_roofStroke is null && RoofToolReady && Ui.Build.SelectedRoofPiece is { } selected)
        {
            if (selected.Shape is RoofShape.Hip or RoofShape.Dormer) return false;
            EditSelectedRoof("turn", steps);
            return true;
        }

        if (!RoofToolReady || _roofStroke?.Erase == true || RoofEraseHeld || DormerChosen)
        {
            return false;
        }

        var shape = (RoofShape)Ui.Build.RoofDrawShape;
        var count = DrawnRoof.FacingCount(shape);
        if (shape == RoofShape.Hip)
        {
            return false;
        }
        var current = _roofFacing ?? _roofBrush?.Area.Facing ?? 0;
        _roofFacing = ((current + steps) % count + count) % count;
        PlayUISound("ui_object_rotate");
        if (Pointer is { } pointer)
        {
            UpdateRoofPreview(pointer);
        }

        return true;
    }

    private void UpdateRoofPreview(CGPoint point)
    {
        if (RoofBrushAt(point, _roofStroke?.Erase ?? RoofEraseHeld, out bool outside) is not { } brush)
        {
            ClearRoofHover();
            if (outside && _roofStroke is not null) ShowBuildRefusal(OutsideLotRefusal);
            return;
        }
        UpdateRoofBrush(brush);
    }

    private void UpdateRoofBrush(RoofBrush brush)
    {
        if (brush.Single && (brush.Automatic || (brush.Erase && brush.Target is null)))
        {
            ClearRoofHover();
            return;
        }
        if (_roofBrush != brush)
        {
            _roofBrush = brush;
            _roofTip = null;
            if (_roofPreviewRequest is null) SendRoofPreview(brush);
        }
        ShowBuildRefusal(_roofTip);
    }

    private void SendRoofPreview(RoofBrush brush)
    {
        _sentRoofBrush = brush;
        _roofPreviewRequest = Send("roof", new Dictionary<string, object?> { ["preview"] = brush.Payload });
    }

    private void RoofAnswered(string id, bool ok, IReadOnlyDictionary<string, JsonElement> evt)
    {
        var result = ok ? evt.JsonDict("result") : null;
        if (id == _roofPreviewRequest)
        {
            _roofPreviewRequest = null;
            if (_roofBrush is not { } brush) return;
            if (_sentRoofBrush != brush)
            {
                SendRoofPreview(brush);
                return;
            }
            _roofTip = result?.JsonInt("previewCost") is > 0 and var cost ? OriginalUIStrings.Simoleons(cost)
                : brush.Single && _roofStroke is null ? null : result?.JsonString("refusal");
            ShowBuildRefusal(_roofTip);
            return;
        }

        if (result?.JsonBool("previewOnly") == true) return;
        if (result?.ContainsKey("roofSelected") == true)
            SyncRoofSelection(result.JsonDict("roofSelected"));
        if (id != _roofDrawRequest) return;
        _roofDrawRequest = null;
        var refusal = result?.JsonString("refusal");
        PlayUISound(refusal is not null || !ok ? "ui_error" : result?.JsonBool("changed") == true ? "ui_bld_dragtool_place" : "ui_click");
        if (_roofBrush is null && RoofToolReady && Pointer is { } pointer && !OverPanelControls(pointer))
            ShowBuildRefusal(refusal);
    }

    private void FinishRoofStroke(CGPoint point)
    {
        if (_roofStroke is not { } stroke) return;
        if (RoofBrushAt(point, stroke.Erase, out bool outside) is not { } brush)
        {
            CancelRoofStroke();
            if (outside) ShowBuildRefusal(OutsideLotRefusal);
            return;
        }

        _roofStroke = null;
        ClearRoofHover(committing: true);
        PlayUISound("ui_bld_dragtool_mouseup");
        var request = new Dictionary<string, object?> { ["preview"] = null };
        if (brush.Erase)
        {
            if (!brush.Single || brush.Target is not null) request["erase"] = brush.Payload;
        }
        else
        {
            request["pick"] = brush.Single ? brush.Target : null;
            if (!brush.Single || (!brush.Automatic && !RoofPieceSelected)) request["draw"] = brush.Payload;
        }
        _roofDrawRequest = Send("roof", request);
    }

    private void ClearRoofHover(bool committing = false)
    {
        if (_roofBrush is null) return;
        _roofBrush = _sentRoofBrush = null;
        _roofPreviewRequest = null;
        _roofTip = null;
        ShowBuildRefusal(null);
        if (!committing) Send("roof", new Dictionary<string, object?> { ["preview"] = null });
    }

    private void CancelRoofStroke()
    {
        _roofStroke = null;
        ClearRoofHover();
    }
}
