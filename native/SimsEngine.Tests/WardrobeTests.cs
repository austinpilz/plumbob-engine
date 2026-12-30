using SimsSDL;
using SimsSDL.Core;
using SimsSDL.UI;
using Xunit;

namespace SimsEngine.Tests;

[Collection("Neighborhoods")]
public sealed class WardrobeTests
{
    [InstalledFact]
    public void BrowserIconsLeaveTheFigureAndArrowsClearAndCancelOnDrag()
    {
        var editor = new OriginalHouseholdCreationOverlay(new GameContent(E2E.E2EHarness.RequireGameDir()), new());
        editor.ShowSimPreview();
        var initial = new CGSize(800, 600);
        var disabled = editor.DrawItems(initial);
        Assert.DoesNotContain(editor.Controls(initial), c => c.Label is "Heads" or "Wardrobe");
        foreach (var y in new[] { 136, 361 })
        {
            Assert.Contains(disabled, d => d.Rect.MidX == 736 && d.Rect.MidY == y && d.UV.X == .75f);
            Assert.False(editor.BeginSelectorPress(new(736, y), initial, false));
        }
        editor.SetAppearanceCatalog(new("m", "adult", "med", [new("head", "hair")], [new("body", "shirt", "fit")]));
        foreach (var canvas in new[] { new CGSize(800, 600), new CGSize(1300, 900), new CGSize(3200, 2400) })
        {
            double scale = canvas.Height / 600;
            var controls = editor.Controls(canvas);
            var figure = editor.AppearancePreviewRect(canvas)!.Value;
            var head = controls.Single(c => c.Label == "Heads").Rect;
            var clothes = controls.Single(c => c.Label == "Wardrobe").Rect;
            Assert.Equal(136 * scale, head.MidY);
            Assert.Equal(head.MidX, clothes.MidX);
            Assert.Equal(head.MidY - 116 * scale, 381 * scale - clothes.MidY);
            foreach (var name in new[] { "Heads", "Wardrobe" })
            {
                var area = controls.Single(c => c.Label == name).Rect;
                Assert.InRange(area.Width / scale, 24, 32);
                Assert.Equal(area.Width, area.Height);
                Assert.False(area.Intersects(figure));
                Assert.DoesNotContain(controls, c => c.Label != name && area.Intersects(c.Rect));
                var center = new CGPoint(area.MidX, area.MidY);
                float Frame() => editor.DrawItems(canvas).Single(d => d.Rect == area).UV.X;
                var corner = new CGPoint(area.X + 2 * scale, area.Y + 2 * scale);
                Assert.False(editor.BeginSelectorPress(corner, canvas, false));
                editor.Hover(center, canvas, false);
                Assert.Equal(.5f, Frame());
                Assert.True(editor.BeginSelectorPress(center, canvas, false));
                Assert.Equal(.25f, Frame());
                Assert.False(editor.EndSelectorPress(new(figure.MidX, figure.MidY), canvas, false));
                Assert.Equal(0f, Frame());
                Assert.True(editor.BeginSelectorPress(center, canvas, false));
                Assert.False(editor.EndSelectorPress(corner, canvas, false));
                Assert.Equal(0f, Frame());
            }
        }
    }

    [InstalledFact]
    public void BrowserTilesKeepTheirProportionsAndCancelPressesAcrossPages()
    {
        var editor = new OriginalHouseholdCreationOverlay(new GameContent(E2E.E2EHarness.RequireGameDir()), new());
        editor.ShowSimPreview();
        editor.SetAppearanceCatalog(new("m", "adult", "med",
            Enumerable.Range(0, 62).Select(i => new HouseholdAppearanceCatalog.Choice($"head{i}", $"hair{i}")).ToArray(),
            Enumerable.Range(0, 50).Select(i => new HouseholdAppearanceCatalog.Choice($"body{i}", $"shirt{i}", "fit")).ToArray()));
        foreach (var canvas in new[] { new CGSize(800, 600), new CGSize(1300, 900), new CGSize(3200, 2400) })
        foreach (var heads in new[] { false, true })
        {
            double scale = canvas.Height / 600;
            string item = heads ? "Head" : "Outfit";
            int count = heads ? 30 : 24;
            CGRect Area(string label) => editor.Controls(canvas).Single(c => c.Label == label).Rect;
            CGPoint Center(string label) => new(Area(label).MidX, Area(label).MidY);
            void Click(string label) => editor.Click(Center(label), canvas, _ => { });
            Click(heads ? "Heads" : "Wardrobe");
            var search = Area("Search");
            var favorites = Area("Favorites");
            Assert.Equal(search.MinY, favorites.MinY);
            Assert.Equal(search.MaxY, favorites.MaxY);
            var lens = Assert.Single(editor.DrawItems(canvas), part =>
                search.Contains(new(part.Rect.MidX, part.Rect.MidY)) && part.Rect.Width == 11 * scale && part.Rect.Height == 11 * scale);
            Assert.Equal(lens.Rect.MinY - search.MinY, lens.Rect.MinX - search.MinX);
            editor.Key("absent");
            var clear = Area("Clear Search");
            var cross = Assert.Single(editor.DrawItems(canvas), part => clear.Contains(new(part.Rect.MidX, part.Rect.MidY)) &&
                part.Rect.Width == 9 * scale && part.Rect.Height == 8 * scale);
            Assert.Equal(lens.Rect.MinX - search.MinX, search.MaxX - cross.Rect.MaxX);
            Click("Clear Search");
            var selection = editor.AppearancePreviewSelection();
            var choices = editor.MemberPreviewSelections();
            var rects = editor.PreviewRects(canvas);
            Assert.Equal(count, choices.Count);
            Assert.Equal(count + 1, rects.Count);
            int slot = 0;
            foreach (var key in choices.Keys)
            {
                var tile = Area($"{item} {++slot}");
                var thumb = rects[key];
                Assert.True(tile.Contains(new(thumb.MinX, thumb.MinY)) && tile.Contains(new(thumb.MaxX, thumb.MaxY)));
                Assert.False(tile.Intersects(rects[0]));
                Assert.Equal(76 * scale, tile.Width);
                Assert.Equal((heads ? 76 : 98) * scale, tile.Height);
                if (heads) Assert.InRange(thumb.Width * .85 / (thumb.Height * .9), .84, .87);
            }

            var name = $"{item} 2";
            var star = $"Star {name}";
            var point = Center(name);
            var area = Area(name);
            float Frame() => editor.DrawItems(canvas).Single(part => part.Rect == area).UV.X;
            editor.Hover(point, canvas, true);
            Assert.Equal(.5f, Frame());
            Assert.True(editor.BeginSelectorPress(point, canvas, true));
            Assert.Equal(.25f, Frame());
            Assert.False(editor.EndSelectorPress(Center(star), canvas, true));
            Assert.True(editor.BeginSelectorPress(Center(star), canvas, true));
            Assert.False(editor.EndSelectorPress(point, canvas, true));
            Assert.Equal(selection, editor.AppearancePreviewSelection());
            Assert.True(editor.BeginSelectorPress(point, canvas, true));
            editor.Key("\uf72d");
            Assert.False(editor.EndSelectorPress(point, canvas, true));
            Assert.NotSame(choices, editor.MemberPreviewSelections());
            editor.PageChoices(1);
            Assert.Equal(2, editor.MemberPreviewSelections().Count);
            Assert.DoesNotContain(editor.Controls(canvas), c => c.Label == "Next Page");
            editor.Key("\uf72c");
            Assert.Equal(count, editor.MemberPreviewSelections().Count);
            Click("Favorites");
            Assert.Equal(favorites, Area(heads ? "All Heads" : "All Outfits"));
            Assert.Empty(editor.MemberPreviewSelections());
            Assert.Single(editor.PreviewRects(canvas));
            Assert.Equal(selection, editor.AppearancePreviewSelection());
            Click("Cancel");
        }
    }

    [InstalledFact]
    public void StarsWorkWithoutChangingTheSimAndKeepTheLastPopulatedPage()
    {
        var editor = new OriginalHouseholdCreationOverlay(new GameContent(E2E.E2EHarness.RequireGameDir()), new());
        var canvas = new CGSize(800, 600);
        editor.ShowSimPreview();
        editor.SetAppearanceCatalog(new("m", "adult", "med", [new("head", "hair")],
            Enumerable.Range(0, 30).Select(i => new HouseholdAppearanceCatalog.Choice($"body{i}", $"shirt{i}", "fit")).ToArray()));
        void Click(string name)
        {
            var area = editor.Controls(canvas).Single(c => c.Label == name).Rect;
            editor.Click(new(area.MidX, area.MidY), canvas, _ => { });
        }

        Click("Wardrobe");
        var selection = editor.AppearancePreviewSelection();
        var first = editor.MemberPreviewSelections();
        for (int i = 1; i <= 24; i++) Click($"Star Outfit {i}");
        Assert.Same(first, editor.MemberPreviewSelections());
        Click("Next Page");
        Click("Star Outfit 1");
        Click("Star Outfit 2");
        Click("Favorites");
        Click("Next Page");
        Click("Star Outfit 1");
        Assert.Equal("body25", Assert.Single(editor.MemberPreviewSelections()).Value.BodyChoice);
        Click("Star Outfit 1");
        Assert.Equal(24, editor.MemberPreviewSelections().Count);
        Assert.Equal(selection, editor.AppearancePreviewSelection());
        Click("All Outfits");
        editor.Key("absent");
        Assert.Empty(editor.MemberPreviewSelections());
        Assert.DoesNotContain(editor.Controls(canvas), c => c.Label.StartsWith("Star "));
        Click("Clear Search");
        Assert.DoesNotContain(editor.Controls(canvas), c => c.Label == "Clear Search");
        Click("OK");
        Assert.Equal(selection, editor.AppearancePreviewSelection());
    }

    [InstalledFact]
    public void MissingCustomContentCanBeRetriedOrCanceledWithoutApplyingAStalePreview()
    {
        var editor = new OriginalHouseholdCreationOverlay(new GameContent(E2E.E2EHarness.RequireGameDir()), new());
        var canvas = new CGSize(800, 600);
        editor.ShowSimPreview();
        editor.SetAppearanceCatalog(new("m", "adult", "med", [new("head", "hair")],
            [new("base", "shirt", "fit"), new("custom", "unavailable", "fit"), new("other", "suit", "skn")]));
        CGPoint Center(string name)
        {
            var area = editor.Controls(canvas).Single(c => c.Label == name).Rect;
            return new(area.MidX, area.MidY);
        }
        void Click(string name) => editor.Click(Center(name), canvas, _ => { });

        Click("Wardrobe");
        int key = editor.MemberPreviewSelections().Single(pair => pair.Value.BodyChoice == "custom").Key;
        var center = Center("Outfit 2");
        editor.ThumbnailLoaded(key, false);
        Assert.Contains(editor.DrawItems(canvas), part => part.Rect.Contains(center) && part.UV.X == .75f);
        Click("Outfit 2");
        editor.PreviewFailed("Missing custom texture");
        Assert.DoesNotContain(0, editor.PreviewRects(canvas).Keys);
        Assert.False(editor.BeginSelectorPress(Center("OK"), canvas, true));
        editor.Key("\r");
        Assert.True(editor.Browsing);
        Click("Cancel");
        Assert.Equal("base", editor.AppearancePreviewSelection()?.BodyChoice);
        Click("Wardrobe");
        Assert.DoesNotContain(editor.DrawItems(canvas), part => part.Rect.Contains(center) && part.UV.X == .75f);
        Click("Outfit 2");
        editor.PreviewFailed("Missing custom texture");
        Click("Outfit 3");
        Assert.Contains(0, editor.PreviewRects(canvas).Keys);
        Click("OK");
        Assert.Equal("other", editor.AppearancePreviewSelection()?.BodyChoice);
    }

    [InstalledFact]
    public void WardrobeKeepsCatalogIdentityAcrossPagesSearchFavoritesAndCancel()
    {
        var content = new GameContent(E2E.E2EHarness.RequireGameDir());
        var canvas = new CGSize(1200, 900);
        var profile = Directory.CreateTempSubdirectory();
        var catalog = new HouseholdAppearanceCatalog("m", "adult", "med",
            Enumerable.Range(0, 60).Select(i => new HouseholdAppearanceCatalog.Choice($"head{i}", $"hair{i:D2}")).ToArray(),
            Enumerable.Range(0, 5000).Select(i => new HouseholdAppearanceCatalog.Choice(
                $"body{i}", $"fabric{i:D4}", i == 25 ? "skn" : "fit")).ToArray());

        OriginalHouseholdCreationOverlay Create()
        {
            var editor = new OriginalHouseholdCreationOverlay(content, new UIDevice())
            {
                FavoritesPath = Path.Combine(profile.FullName, "Settings", "wardrobe.txt")
            };
            editor.Key("Tester");
            Click(editor, "Add", true);
            editor.SetAppearanceCatalog(catalog);
            Click(editor, "Wardrobe");
            return editor;
        }

        void Click(OriginalHouseholdCreationOverlay editor, string name, bool prefix = false)
        {
            var rect = editor.Controls(canvas).Single(c => prefix ? c.Label.StartsWith(name) : c.Label == name).Rect;
            editor.Click(new CGPoint(rect.MidX, rect.MidY), canvas, _ => { });
        }

        try
        {
            var first = Create();
            Assert.Equal(25, first.PreviewRects(canvas).Count);
            Click(first, "Next Page");
            Click(first, "Outfit 2");
            Assert.Equal("body25", first.AppearancePreviewSelection()?.BodyChoice);
            Click(first, "Add Favorite");
            first.Key("\u001b");
            Assert.Equal("body0", first.AppearancePreviewSelection()?.BodyChoice);
            Assert.Single(first.PreviewRects(canvas));

            var second = Create();
            Click(second, "Favorites");
            Assert.Single(second.MemberPreviewSelections());
            Click(second, "Outfit 1");
            Click(second, "All Outfits");
            second.Key("FABRIC4999");
            Assert.Equal("body4999", Assert.Single(second.MemberPreviewSelections()).Value.BodyChoice);
            second.Key("x");
            Assert.Empty(second.MemberPreviewSelections());
            Click(second, "Clear Search");
            Click(second, "OK");
            Assert.Equal("body25", second.AppearancePreviewSelection()?.BodyChoice);
            Click(second, "Wardrobe");
            Assert.Equal("body24", second.MemberPreviewSelections().Values.First().BodyChoice);
            Click(second, "Cancel");
            Click(second, "Heads");
            Click(second, "Favorites");
            Assert.Empty(second.MemberPreviewSelections());
            Click(second, "All Heads");
            Click(second, "Next Page");
            Click(second, "Head 4");
            Assert.Equal("head33", second.AppearancePreviewSelection()?.HeadChoice);
            Assert.Equal("body25", second.AppearancePreviewSelection()?.BodyChoice);
            Click(second, "Add Favorite");
            Click(second, "Cancel");
            Assert.Equal("head0", second.AppearancePreviewSelection()?.HeadChoice);
            Click(second, "Heads");
            Click(second, "Favorites");
            second.Key("HAIR33");
            Assert.Equal("head33", Assert.Single(second.MemberPreviewSelections()).Value.HeadChoice);
            Click(second, "Head 1");
            Click(second, "OK");
            Assert.Equal("head33", second.AppearancePreviewSelection()?.HeadChoice);
            Assert.Equal("body25", second.AppearancePreviewSelection()?.BodyChoice);
            Click(second, "Wardrobe");
            Click(second, "Favorites");
            Assert.Equal("body25", Assert.Single(second.MemberPreviewSelections()).Value.BodyChoice);
        }
        finally
        {
            profile.Delete(true);
        }
    }
}
