using System.Text.Json;
using SimsEngine.Content;
using SimsEngine.Tests.E2E;
using SimsSDL.Core;
using SimsSimulation;

namespace SimsEngine.Tests;

public sealed class LotCatalogGroupTests
{
    [InstalledFact]
    public void EveryLotTypeSortsItsCatalogIntoTheOriginalGroups()
    {
        var registry = ObjectRegistry.Scan(E2EHarness.RequireGameDir());
        var session = Path.Combine(Path.GetTempPath(), "lot-groups-" + Guid.NewGuid().ToString("N"));
        JsonElement Page(CatalogLotType lot, int category, int? room, uint? focus = null) => JsonSerializer.SerializeToElement(
            ObjectCatalog.Page(registry, 1, category, 0, 1, session, room, lotType: lot, focus: new CatalogFocus(focus, null)));
        try
        {
            foreach (var (lot, field) in new[]
            {
                (CatalogLotType.Downtown, 95), (CatalogLotType.Vacation, 97), (CatalogLotType.Community, 99),
                (CatalogLotType.StudioTown, 103), (CatalogLotType.MagicTown, 104),
            })
            {
                var sold = registry.ByGuid.Values.Where(e => ObjectCatalog.TryGetEntry(e, 1, lot, out var item) && (item!.Categories & 0xff) != 0).ToArray();
                foreach (var group in OriginalBuyLayout.Groups((BuyCatalogLot)lot))
                {
                    int expected = sold.Count(e => (e.Definition[(SimsEngine.Formats.ObjdField)field] & (1 << group.Index)) != 0);
                    Assert.True(expected > 0, $"{lot} {group.Label}");
                    Assert.Equal(expected, Page(lot, -1, group.Index).GetProperty("total").GetInt32());
                }
                Assert.Throws<ArgumentException>(() => Page(lot, -1, 4));

                var sample = sold.First(e => (e.Definition[(SimsEngine.Formats.ObjdField)field] & 0x8f) == 0x80);
                Assert.True(ObjectCatalog.TryGetEntry(sample, 1, lot, out var entry));
                int category = System.Numerics.BitOperations.TrailingZeroCount((uint)entry!.Categories);
                var found = Page(lot, category, null, sample.Guid);
                Assert.Equal(7, found.GetProperty("room").GetInt32());
                Assert.Equal(sample.Guid, found.GetProperty("items")[0].GetProperty("guid").GetUInt32());
            }
        }
        finally
        {
            if (Directory.Exists(session)) Directory.Delete(session, true);
        }
    }

    [Fact]
    public void CatalogLotsMatchTheSimulation() =>
        Assert.Equal(Enum.GetNames<CatalogLotType>(), Enum.GetNames<BuyCatalogLot>());
}
