using SimsNative.Plugins;
using Part = SimsSDL.UI.OriginalGameplayOverlay.Part;
using Image = SimsSDL.UI.OriginalGameplayOverlay.Image;
using Wells = SimsSDL.UI.SimsVectorUiKit.CreationWells;

namespace SimsSDL.UI;

public sealed partial class OriginalHouseholdCreationOverlay
{
    private const int IconSize = SimsVectorUiKit.AppearanceIconSize;
    private static readonly HouseholdCreationLayout.Icon[] BrowserIcons =
    [
        new("heads", "CPanel.personality", "Heads", new(721, 121, IconSize, IconSize)),
        new("wardrobe", "Nbhd.hanger", "Wardrobe", new(721, 346, IconSize, IconSize))
    ];
    private static readonly CGRect Search = new(98, 44, 289, 38);
    private static readonly CGRect SearchContents = Search.InsetBy(7, 0);
    private static readonly CGRect Filter = new(401, Search.Y, 137, Search.Height);
    private static readonly CGRect Favorite = new(590, 475, 162, 34);
    private static readonly CGRect Tray = new(12, 88, 534, 436);
    private static readonly CGRect Stage = new(554, 88, 234, 380);
    private static readonly CGRect Back = new(314, 543, PlumbobUI.ArrowWidth, PlumbobUI.ArrowHeight);
    private static readonly CGRect Forward = new(468, 543, PlumbobUI.ArrowWidth, PlumbobUI.ArrowHeight);
    private const int Columns = 6, HeadRows = 5, OutfitRows = 4;
    private int PageSize => Columns * (BrowsingHeads ? HeadRows : OutfitRows);
    private static readonly string[] Slots = Enumerable.Range(0, Columns * HeadRows).Select(i => $"choice{i}").ToArray();
    private static readonly string[] Stars = Enumerable.Range(0, Slots.Length).Select(i => $"star{i}").ToArray();
    private readonly Image _smallButton;
    private readonly ClassicUi _classic;
    private readonly SingleLineEditor _search;
    private readonly Wells _wells;
    private readonly HashSet<string> _favorites = new(StringComparer.OrdinalIgnoreCase);
    private readonly List<int> _matches = [];
    private readonly HashSet<int> _missingThumbnails = [];
    private bool _missingPreview;
    private IReadOnlyDictionary<int, (string Gender, string Age, string Skin, string HeadChoice, string BodyChoice)>? _visibleChoices;
    private int _first;
    private int _trying = -1;
    private bool _favoritesOnly;
    private string _favoriteError = "";
    private CGPoint? _wardrobePointer;
    private Action<string, string, string, string, string>? _previewChoice;
    internal string? FavoritesPath { get; set; }
    internal bool Browsing => _trying >= 0;
    internal bool BrowsingHeads { get; private set; }
    private bool _browsingHair;
    private int _pendingHead, _pendingHair;
    private bool HasHairPicker => BrowsingHeads && _appearanceCatalog!.Hair.Count > 1;
    private int TryingHead => _browsingHair ? _pendingHead : _trying;
    private int TryingHair => _browsingHair ? _trying : _pendingHair;
    private string? StyleAt(int index) => index > 0 ? _appearanceCatalog!.Hair[index].Id : null;
    private static string StyledHead(string head, string? style) => style == null ? head : head + "|hair=" + style;
    private string PreviewHead(int index) => StyledHead(_appearanceCatalog!.Heads[_browsingHair ? _pendingHead : index].Id,
        StyleAt(_browsingHair ? index : _pendingHair));

    private void SwitchHairPicker()
    {
        if (_browsingHair) _pendingHair = _trying;
        else _pendingHead = _trying;
        _browsingHair = !_browsingHair;
        _trying = _browsingHair ? _pendingHair : _pendingHead;
        _search.Reset("");
        _favoritesOnly = false;
        _missingThumbnails.Clear();
        FindChoices(true);
    }

    private int CurrentIndex => BrowsingHeads ? _draft.HeadIndex : _draft.BodyIndex;
    private int PreviewKey(int index) => _browsingHair ? -1000000 - index : -1 - 2 * index - (BrowsingHeads ? 1 : 0);
    private bool CanBrowse => _page == Page.Sim && _appearanceCatalog is { Heads.Count: > 0, Bodies.Count: > 0 }
        && _draft.HeadChoice != null && _draft.BodyChoice != null;
    private IReadOnlyList<HouseholdAppearanceCatalog.Choice> Choices => _browsingHair ? _appearanceCatalog!.Hair : BrowsingHeads ? _appearanceCatalog!.Heads : _appearanceCatalog!.Bodies;
    private string FavoriteKey(int index) => _browsingHair ? "hair|" + Choices[index].Id : (BrowsingHeads ? "head|" : "") + Choices[index].Id + "|" + Choices[index].Texture;
    private bool Starred(int index) => _favorites.Contains(FavoriteKey(index));
    private int VisibleCount => Math.Min(PageSize, _matches.Count - _first);
    private CGRect Tile(int slot) => new(Tray.X + 19 + slot % Columns * 84,
        Tray.Y + 16 + slot / Columns * (BrowsingHeads ? 82 : 102), 76, BrowsingHeads ? 76 : 98);

    private CGRect Thumbnail(int slot) => BrowsingHeads ? Tile(slot).InsetBy(6, 3) : Tile(slot).InsetBy(6, 9);
    private static CGRect StarRect(CGRect tile) => new(tile.MaxX - 24, tile.Y + 3, 21, 21);
    private string FavoriteAction(int index) => Starred(index) ? "Remove Favorite" : "Add Favorite";

    internal void ThumbnailLoaded(int key, bool available)
    {
        if (!Browsing || key >= 0) return;
        if (available) _missingThumbnails.Remove(key);
        else _missingThumbnails.Add(key);
    }

    private void PrepareWardrobe(GameContent content, SimsBitmap peopleBitmap)
    {
        _buttonSheets["wardrobeHeads"] = Upload(_device, peopleBitmap, true);
        _sharpButtons["wardrobeHeads"] = SimsVectorUiKit.ToOverlayImage(SimsVectorUiKit.RenderPeopleTemplateStrip());
        _buttonSheets["wardrobeOutfits"] = Upload(_device, new SimsBitmap(content.Read("UIGraphics/CPanel/Catalog/ThumbTemplate.bmp")), true);
        _sharpButtons["wardrobeOutfits"] = SimsVectorUiKit.ToOverlayImage(SimsVectorUiKit.RenderThumbTemplateStrip());
        _buttonSheets["favorite"] = SimsVectorUiKit.AppearanceIcon("CPanel.Career.fame_star", false);
        _sharpButtons["favorite"] = SimsVectorUiKit.AppearanceIcon("CPanel.Career.fame_star", true);
    }

    private HouseholdCreationLayout.Icon? BrowserIconAt(CGPoint point)
    {
        if (!CanBrowse) return null;
        foreach (var icon in BrowserIcons)
            if (SimsVectorUiKit.SelectorContains(StripFor(icon.Key), icon.Rect, point)) return icon;
        return null;
    }

    private Action<int>? _finishOutfit;
    private Action<int>? _tryOutfit;

    internal void OpenOutfits(string token, IReadOnlyList<HouseholdAppearanceCatalog.Choice> outfits,
        int start, Action<int> preview, Action<int> finish)
    {
        _page = Page.Sim;
        _appearanceCatalog = new("", "", "", [], outfits);
        _draft.HeadChoice = token;
        _draft.BodyIndex = start;
        _draft.BodyChoice = outfits[start].Id;
        _finishOutfit = finish;
        _tryOutfit = preview;
        OpenWardrobe(false, null);
    }

    internal static int OutfitIndex(int previewKey) => (-1 - previewKey) / 2;

    internal bool EmptySearch => _search.Text.Length == 0;

    internal void StepOutfit(int delta)
    {
        if (_matches.Count == 0) return;
        int position = _matches.IndexOf(_trying);
        int next = position < 0 ? delta > 0 ? 0 : _matches.Count - 1
            : (position + delta + _matches.Count) % _matches.Count;
        _first = next / PageSize * PageSize;
        _visibleChoices = null;
        RefreshWardrobeHover();
        TryChoice(_matches[next]);
    }

    private void TryChoice(int index)
    {
        if (_trying == index && !_missingPreview) return;
        _missingPreview = false;
        _trying = index;
        if (_tryOutfit != null) _tryOutfit(index);
        else RequestPreviewForCurrentSelection(_previewChoice);
    }

    private void OpenWardrobe(bool heads, Action<string, string, string, string, string>? preview)
    {
        ClearHover();
        _previewChoice = preview;
        BrowsingHeads = heads;
        _browsingHair = false;
        _pendingHead = _draft.HeadIndex;
        _pendingHair = 0;
        if (HasHairPicker && _draft.HairStyle != null)
            for (int i = 1; i < _appearanceCatalog!.Hair.Count; i++)
                if (_appearanceCatalog.Hair[i].Id == _draft.HairStyle) _pendingHair = i;
        _trying = CurrentIndex;
        _favoritesOnly = false;
        _search.Reset("");
        _favoriteError = "";
        if (_favorites.Count == 0 && File.Exists(FavoritesPath))
        {
            try { _favorites.UnionWith(File.ReadAllLines(FavoritesPath)); }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                _favoriteError = "Can't read favorites.";
            }
        }
        FindChoices(true);
    }

    private void FindChoices(bool reveal = false, bool keepPage = false)
    {
        _matches.Clear();
        var query = _search.Text.Trim();
        for (int i = 0; i < Choices.Count; i++)
        {
            if (_favoritesOnly && !Starred(i)) continue;
            var choice = Choices[i];
            if (_browsingHair && choice.BodyType.Contains(query, StringComparison.OrdinalIgnoreCase) ||
                choice.Texture.Contains(query, StringComparison.OrdinalIgnoreCase) ||
                choice.Id.Contains(query, StringComparison.OrdinalIgnoreCase)) _matches.Add(i);
        }
        int target = keepPage ? Math.Min(_first, _matches.Count - 1) : reveal || query.Length == 0 ? _matches.IndexOf(_trying) : 0;
        _first = Math.Max(0, target) / PageSize * PageSize;
        _visibleChoices = null;
        RefreshWardrobeHover();
    }

    private void ToggleFavorite(int index)
    {
        if (_favoriteError.Length > 0) return;
        var key = FavoriteKey(index);
        bool removed = _favorites.Remove(key);
        if (!removed) _favorites.Add(key);
        if (FavoritesPath != null)
        {
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(FavoritesPath)!);
                File.WriteAllLines(FavoritesPath + ".tmp", _favorites.Order());
                File.Move(FavoritesPath + ".tmp", FavoritesPath, true);
            }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                if (removed) _favorites.Add(key);
                else _favorites.Remove(key);
                _favoriteError = "Can't save favorites.";
            }
        }
        if (_favoritesOnly) FindChoices(reveal: !removed, keepPage: removed);
        else RefreshWardrobeHover();
    }

    internal void PageChoices(int delta)
    {
        int next = _first + delta * PageSize;
        if (next < 0 || next >= _matches.Count) return;
        _first = next;
        _visibleChoices = null;
        RefreshWardrobeHover();
    }

    private void RefreshWardrobeHover()
    {
        _pressedControl = null;
        _rolloverTipText = null;
        _rolloverTipStartedAt = null;
        if (_wardrobePointer is { } point) HoverLogical(point, _quickTips);
        else _hoveredControl = null;
    }

    private void CloseWardrobe(bool accept)
    {
        if (accept && _missingPreview) return;
        if (_finishOutfit != null)
        {
            _finishOutfit(accept ? _trying : -1);
            return;
        }
        bool restore = !accept && (_missingPreview || (BrowsingHeads
            ? TryingHead != _draft.HeadIndex || StyleAt(TryingHair) != _draft.HairStyle
            : _trying != CurrentIndex));
        if (accept)
        {
            if (BrowsingHeads)
            {
                _draft.HeadIndex = TryingHead;
                _draft.HeadChoice = _appearanceCatalog!.Heads[TryingHead].Id;
                _draft.HairStyle = StyleAt(TryingHair);
            }
            else
            {
                _draft.BodyIndex = _trying;
                _draft.BodyChoice = Choices[_trying].Id;
                _draft.BodyType = Choices[_trying].BodyType;
            }
            RememberCurrentAppearance();
        }
        _trying = -1;
        BrowsingHeads = false;
        _browsingHair = false;
        _missingThumbnails.Clear();
        _missingPreview = false;
        _visibleChoices = null;
        if (restore) RequestPreviewForCurrentSelection(_previewChoice);
        _previewChoice = null;
        ClearHover();
    }

    private IEnumerable<(string Key, string Label, CGRect Rect)> WardrobeControls()
    {
        yield return ("done", _strings.OkButton(), DoneRect);
        yield return ("cancel", _strings.CancelButton(), CancelRect);
        if (HasHairPicker) yield return ("hairPicker", _browsingHair ? "Heads" : "Hairstyles", new(Stage.MidX - 81, Search.Y, 162, Search.Height));
        yield return ("filter", _favoritesOnly ? (_browsingHair ? "All Hairstyles" : BrowsingHeads ? "All Heads" : "All Outfits") : "Favorites", Filter);
        if (_favoriteError.Length == 0) yield return ("favorite", FavoriteAction(_trying), Favorite);
        if (_first > 0) yield return ("back", "Previous Page", Back);
        if (_first + PageSize < _matches.Count) yield return ("forward", "Next Page", Forward);
        if (_search.Text.Length > 0) yield return ("clear", "Clear Search", ClassicUi.SearchClear(SearchContents));
    }

    private string? WardrobeHit(CGPoint point)
    {
        foreach (var (key, _, rect) in WardrobeControls())
        {
            if (key == "done" && _missingPreview) continue;
            if (key is "done" or "cancel" ? _tileButton.Contains(rect, point) : rect.Contains(point)) return key;
        }
        for (int i = 0; i < VisibleCount; i++)
        {
            var tile = Tile(i);
            if (tile.Contains(point))
                return _favoriteError.Length == 0 && StarRect(tile).Contains(point) ? Stars[i] : Slots[i];
        }
        return null;
    }

    private void WardrobeClick(CGPoint point)
    {
        var hit = WardrobeHit(point);
        if (hit == null) return;
        PlaySound?.Invoke("ui_click");
        switch (hit)
        {
            case "done": CloseWardrobe(true); break;
            case "cancel": CloseWardrobe(false); break;
            case "forward": PageChoices(1); break;
            case "back": PageChoices(-1); break;
            case "hairPicker": SwitchHairPicker(); break;
            case "filter": _favoritesOnly = !_favoritesOnly; FindChoices(true); break;
            case "favorite": ToggleFavorite(_trying); break;
            case "clear": _search.Reset(""); FindChoices(true); break;
            default:
                int star = Array.IndexOf(Stars, hit);
                if (star >= 0)
                {
                    ToggleFavorite(_matches[_first + star]);
                    break;
                }
                TryChoice(_matches[_first + Array.IndexOf(Slots, hit)]);
                break;
        }
    }

    private void FavoriteControl(Action<Part> add, CGRect area, string key, string label)
    {
        bool hover = key == _hoveredControl;
        bool pressed = hover && _pressedControl == key;
        int state = ClassicUi.ButtonState(hover, pressed);
        if (key is "filter" or "hairPicker")
        {
            const float visibleRows = PlumbobUI.ButtonHeight - 2;
            ClassicUi.DrawDialogButton(area, state, _smallButton, part =>
            {
                part.UV = part.UV with { W = visibleRows / PlumbobUI.ButtonHeight };
                add(part);
            });
        }
        var text = _captions.Draw(label, area, new(10, "center"), state switch
        {
            1 => SelectedTextColor, 2 => HoverTextColor, _ => DefaultTextColor
        });
        if (key == "favorite")
        {
            var star = new CGRect(text.Rect.X - 17, area.MidY - 12, 32, 24);
            add(ClassicUi.Icon(StripFor("favorite"), star, hover, pressed || Starred(_trying)));
            text = text with { Rect = text.Rect.OffsetBy(12, 0) };
        }
        add(text);
    }

    private void DrawWardrobe(Action<Part> add)
    {
        void Label(string text, CGRect bounds, int size = 10) =>
            add(_captions.Draw(text, bounds, new(size, "center"), DefaultTextColor));

        string title = _browsingHair ? "SELECT A HAIRSTYLE" : BrowsingHeads ? "SELECT A HEAD" : "SELECT AN OUTFIT";
        if (_favoritesOnly) title = _browsingHair ? "FAVORITE HAIRSTYLES" : BrowsingHeads ? "FAVORITE HEADS" : "FAVORITE OUTFITS";
        Label(title, new(0, 6, 800, 32), 16);
        Label("Search", new(12, 44, 86, 38), 12);
        _classic.DrawSearch(add, Search, SearchContents, _search.Text, "", _search, _wardrobePointer, _search.Text.Length > 0);
        if (!HasHairPicker && !string.IsNullOrWhiteSpace(_draft.Name)) Label(_draft.Name, new(Stage.X, 42, Stage.Width, 43), 14);
        bool sharp = SimsBitmapFont.SharpTextEnabled;
        add(new(_wells.Frame("tray", (int)Tray.Width, (int)Tray.Height, sharp), Tray));
        add(new(_wells.Frame("stage", (int)Stage.Width, (int)Stage.Height, sharp, preview: true), Stage));
        if (_missingPreview) Label("Preview unavailable.", Stage);
        if (_favoriteError.Length > 0) Label(_favoriteError, Favorite);
        if (_matches.Count == 0)
        {
            bool emptyFavorites = _favoritesOnly && _favoriteError.Length == 0 && string.IsNullOrWhiteSpace(_search.Text);
            string message = emptyFavorites ? "No favorites yet." : _browsingHair ? "No matching hairstyles." : BrowsingHeads ? "No matching heads." : "No matching outfits.";
            Label(message, emptyFavorites ? Tray.OffsetBy(0, -13) : Tray, 12);
            if (emptyFavorites)
                Label(_browsingHair ? "Click the star to save a hairstyle." : BrowsingHeads ? "Click the star to save a head." : "Click the star to save an outfit.", Tray.OffsetBy(0, 13));
        }
        else
        {
            string noun = _browsingHair ? "hairstyle" : BrowsingHeads ? "head" : "outfit";
            string count = _matches.Count == 1 ? $"1 {noun}" : _matches.Count <= PageSize ? $"{_matches.Count} {noun}s"
                : $"{_first + 1}–{_first + VisibleCount} of {_matches.Count}";
            Label(count, new(332, 543, 136, 34));
        }
        if (_matches.Count > PageSize)
        {
            add(ClassicUi.Icon(StripFor("left"), Back, _hoveredControl == "back", _pressedControl == "back", _first == 0));
            add(ClassicUi.Icon(StripFor("right"), Forward, _hoveredControl == "forward", _pressedControl == "forward", _first + VisibleCount >= _matches.Count));
        }
        foreach (var (key, label, area) in WardrobeControls())
        {
            switch (key)
            {
                case "done": case "cancel":
                    var state = ClassicUi.ButtonState(_hoveredControl == key, _hoveredControl == key && _pressedControl == key,
                        key == "done" && _missingPreview);
                    var button = _tileButton.Draw(area, label, state);
                    add(button.Face);
                    add(button.Label);
                    break;
                case "filter": case "hairPicker": case "favorite":
                    FavoriteControl(add, area, key, label);
                    break;
            }
        }
        var frames = StripFor(BrowsingHeads ? "wardrobeHeads" : "wardrobeOutfits");
        for (int slot = 0; slot < VisibleCount; slot++)
        {
            bool hover = _hoveredControl == Slots[slot] || _hoveredControl == Stars[slot];
            int index = _matches[_first + slot];
            bool selected = index == _trying || (hover && _pressedControl == Slots[slot]);
            var tile = Tile(slot);
            add(ClassicUi.Icon(frames, tile, hover, selected));
            if (_missingThumbnails.Contains(PreviewKey(index)))
            {
                var icon = BrowserIcons[BrowsingHeads ? 0 : 1];
                add(ClassicUi.Frame(StripFor(icon.Sheet), new(tile.MidX - IconSize / 2, tile.MidY - IconSize / 2, IconSize, IconSize), 3));
            }
        }
    }

    private void DrawFavorites(Action<Part> add)
    {
        for (int slot = 0; slot < VisibleCount; slot++)
        {
            bool starred = Starred(_matches[_first + slot]);
            bool hover = _hoveredControl == Stars[slot];
            if (!starred && (!hover && _hoveredControl != Slots[slot] || _favoriteError.Length > 0)) continue;
            var area = StarRect(Tile(slot)).InsetBy(-2, 1);
            add(ClassicUi.Icon(StripFor("favorite"), area, hover, hover ? _pressedControl == Stars[slot] : starred));
        }
    }
}
