using System.Numerics;

namespace SimsSDL;

public sealed partial class LotRenderer
{
    private LotScene? _foundationLiftScene;
    private float[]? _foundationLifts;
    private float[] _roofPlanes = [];

    public (GroundTile Tile, int Level)? RoofAt(Vector2 point, Vector2 canvas) =>
        PickScenePoint(point, canvas) is { } location ? _groundPicker?.RoofAt(location) : null;

    public float FoundationLiftAt(GroundTile tile)
    {
        if (!ReferenceEquals(_foundationLiftScene, Scene))
        {
            _foundationLiftScene = Scene;
            _foundationLifts = Scene is null ? null : FoundationBrush.Lifts(Scene);
            _roofPlanes = _foundationLifts?.Append(0f).Distinct().OrderDescending().ToArray() ?? [];
        }

        return _foundationLifts is { } lifts && Scene?.LotWidth is { } width && tile.X >= 0 && tile.Y >= 0 &&
            tile.X < width && tile.Y * width + tile.X < lifts.Length ? lifts[tile.Y * width + tile.X] : 0f;
    }

    public GroundTile? RoofBaseTileAt(Vector2 point, Vector2 canvas, int level, GroundTile anchor)
    {
        if (PickScenePoint(point, canvas) is not { } location || _groundPicker is null) return null;
        float plane = (1 + level - ViewLevel) * PlacementPreview.StoryLiftPerLevel + FoundationLiftAt(anchor);
        foreach (float lift in _roofPlanes)
        {
            if (_groundPicker.Tile(location + new Vector2(0, plane - lift)) is { } tile &&
                MathF.Abs(FoundationLiftAt(tile) - lift) < 0.5f)
                return tile;
        }

        return _groundPicker.Tile(location + new Vector2(0, plane));
    }
}
