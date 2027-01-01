using SimsEngine.Formats;
using SimsEngine.World;

namespace SimsSimulation;

internal sealed class VelvetPalm(LotWalls walls, LotFloors floors, LotFoundation slab, Func<string, ushort> pattern, int level = 1)
{
    internal readonly record struct Fixture(uint Guid, int X, int Y, byte Facing, int Level);
    private readonly List<Fixture> fixtures = [];
    private const byte North = 1, East = 4, South = 16, West = 64;
    private const string Onyx = "palm-onyx.flr", Star = "palm-star.flr", Wine = "palm-wine.flr",
        Stripe = "palm-line.flr", Cobble = "floor_fashioncobblestonefan.flr",
        Paving = "floor_brutyblockrock.flr", Tile = "diner_tile4.flr";
    private const string Stucco = "decowallwhite.wll", Glass = "wall_fashioninteriorglasspanel.wll",
        Velvet = "palm-velvet.wll",
        Blue = "restx_tile.wll";
    internal const uint LastResort = 0xec5a23f1, GildedCage = 0xec5a23f2, LookingGlass = 0xec5a23f3, BigFlash = 0xec5a23f4;
    internal const uint SunsetStrip = 0xec5a23f5, SoundBarrier = 0xec5a23f6;
    internal const uint HighSociety = 0xec5a23f7, TopShelf = 0xec5a23f8, LiveWire = 0xec5a23f9, ExtraDry = 0xec5a23fa;
    internal const uint BottomsUp = 0xec5a23fb, DoubleShift = 0xec5a23fc, Nightcap = 0xec5a23fd;
    internal const uint BrassSconce = 0x7fdf0fc1;
    private const uint WallLamp = 0x4f8e1c8b, WallPods = 0x29eaef1f, Window = 0xba6e27bb, PottedPalm = 0x15316867,
        Bench = 0x7cb11019, GardenLight = 0xf6159793, Torch = 0xda746262, Bin = 0x0b1ad6cc,
        Palm = 0xde802250, Ti = 0x52ed4b7c, Fern = 0x15460fca, Rose = 0xd5ca5425,
        Hedge = 0xbb83a08a, BarrelPalm = 0xd9bd21cd;

    internal IReadOnlyList<Fixture> Build()
    {
        for (int x = 10; x < 42; x++)
        for (int y = 1; y < 42; y++)
        {
            walls[x, y].Clear();
            floors[x, y] = 0;
        }
        Inlay();
        SunkenFloor();
        Shell();
        Ballroom();
        PowderRooms();
        Lounge();
        Terrace();
        Forecourt();
        KoiGarden();
        return fixtures;
    }

    private const string Crown = "palm-crown.wll", Facade = "palm-front.wll", Lantern = "palm-lantern.wll";

    internal IReadOnlyList<Fixture> UpperStory()
    {
        Floor(Onyx, 15, 10, 35, 35);
        Floor(Onyx, 18, 8, 31, 37);
        Floor(Onyx, 13, 19, 14, 26);
        Floor(Onyx, 12, 19, 12, 26);
        foreach (var (x, y, right, bottom) in new[] { (14, 19, 17, 27), (17, 16, 24, 30), (24, 18, 29, 28) })
        {
            for (int i = x; i < right; i++)
            {
                var surface = i % 4 == 0 ? Facade : Crown;
                Wall(i, y, i + 1, y, Velvet, surface);
                Wall(i, bottom, i + 1, bottom, surface, Velvet);
            }
        }
        foreach (var (x, y, bottom) in new[] { (14, 19, 27), (17, 16, 19), (17, 27, 30) })
        for (int i = y; i < bottom; i++)
            Wall(x, i, x, i + 1, Velvet, x == 14 && i is >= 21 and <= 24 ? $"palm-crest{i - 20}.wll" : Crown);
        Wall(24, 16, 24, 18, Facade, Velvet);
        Wall(24, 28, 24, 30, Facade, Velvet);
        Wall(29, 18, 29, 28, Facade, Velvet);
        foreach (int y in new[] { 20, 25 }) Place(BrassSconce, 13, y, West);
        foreach (int y in new[] { 17, 28 }) Place(BrassSconce, 16, y, West);
        foreach (int x in new[] { 15, 20, 23, 26 })
        {
            int edge = x < 17 ? 19 : x < 24 ? 16 : 18;
            Place(BrassSconce, x, edge - 1, North);
            Place(BrassSconce, x, 46 - edge, South);
        }
        Floor("palm-canopy.flr", 12, 19, 12, 26);
        return fixtures;
    }

    internal IReadOnlyList<Fixture> RoofDeck()
    {
        Floor(Onyx, 14, 19, 16, 26);
        Floor(Wine, 17, 16, 23, 29);
        Floor(Onyx, 24, 18, 28, 27);
        Rail(14, 19, 14, 27);
        Rail(24, 16, 24, 30);
        foreach (int y in new[] { 19, 27 }) Rail(14, y, 17, y);
        foreach (int y in new[] { 16, 30 }) Rail(17, y, 24, y);
        Rail(17, 16, 17, 19);
        Rail(17, 27, 17, 30);
        foreach (int y in new[] { 19, 26 })
        {
            Place(LastResort, 15, y, West);
            Place(0x984671a9, 22, y);
            CocktailTable(20, y);
            Place(0xcaf38382, 19, y, East);
            Place(0xcaf38382, 21, y, West);
        }
        foreach (int y in new[] { 16, 29 })
        {
            Place(0x984671a9, 17, y);
            CocktailTable(20, y);
            Place(0x984671a9, 23, y);
        }
        foreach (int y in new[] { 21, 24 }) CocktailTable(14, y);
        foreach (int y in new[] { 20, 25 }) CocktailTable(23, y);
        return fixtures;
    }

    internal static IffFile Roof(IffFile site)
    {
        var plan = LotRoofPlan.Read(site);
        plan.SetAuto(AutoRoofStyle.None);
        return plan.WriteTo(site);
    }

    private void Place(uint guid, int x, int y, byte facing = North) => fixtures.Add(new(guid, x, y, facing, level));

    private void Plant(uint guid, int x, int y)
    {
        int size = guid is Palm or BarrelPalm ? 2 : 1;
        for (int dx = 0; dx < size; dx++)
        for (int dy = 0; dy < size; dy++)
            floors[x + dx, y + dy] = 0;
        Place(guid, x, y);
    }

    private void Floor(string name, int left, int top, int right, int bottom)
    {
        var tile = pattern(name);
        for (int x = left; x <= right; x++)
        for (int y = top; y <= bottom; y++) floors[x, y] = tile;
    }

    private void Inlay()
    {
        Floor(Cobble, 12, 7, 37, 38);
        Floor(Cobble, 10, 9, 13, 36);
        Floor(Onyx, 14, 9, 35, 36);
        Floor(Onyx, 18, 8, 31, 37);
        Floor(Onyx, 10, 18, 18, 27);
        Floor(Wine, 10, 21, 18, 24);
        Floor(Stripe, 10, 20, 18, 20);
        Floor(Stripe, 10, 25, 18, 25);
        Floor(Stripe, 19, 17, 30, 17);
        Floor(Stripe, 19, 28, 30, 28);
        foreach (int x in new[] { 19, 24, 25, 30 })
        foreach (int y in new[] { 17, 28 }) floors[x, y] = pattern(Star);
        foreach (int x in new[] { 19, 30 })
        foreach (int y in new[] { 20, 25 }) floors[x, y] = pattern(Star);
        Floor("extraravefloor2.flr", 22, 20, 27, 25);
        Floor(Tile, 32, 10, 35, 16);
        Floor(Tile, 32, 29, 35, 35);
    }

    private void Wall(int x, int y, int endX, int endY, string front, string back) =>
        Partition(x, y, endX, endY, 1, pattern(front), pattern(back));

    private void Rail(int x, int y, int endX, int endY)
    {
        const ushort style = 13;
        var rail = WallTool.FencePattern(style)!.Value;
        Partition(x, y, endX, endY, style, rail, rail);
    }

    private void Partition(int x, int y, int endX, int endY, ushort style, ushort front, ushort back)
    {
        bool vertical = x == endX;
        int dx = vertical ? 1 : 0, dy = 1 - dx;
        for (; x < endX || y < endY; x += dy, y += dx)
        {
            walls[x, y][0] |= (byte)(vertical ? 1 : 2);
            walls.SetStyle(x, y, dy, style);
            walls.SetPattern(x, y, 4 + dy, front);
            walls[x - dx, y - dy][0] |= (byte)(vertical ? 4 : 8);
            walls.SetPattern(x - dx, y - dy, 7 - dy, back);
        }
    }

    private void SunkenFloor()
    {
        var marble = pattern("wall_fashionexteriormarble.wll");
        var rimLight = pattern("palm-rim.wll");
        for (int x = 11; x < 36; x++)
        for (int y = 8; y < 38; y++)
        {
            if (x < 15 && (y < 19 || y > 26)) continue;
            if ((x < 18 || x > 31) && (y < 10 || y > 35)) continue;
            if (x is >= 21 and <= 28 && y is >= 19 and <= 26) continue;
            bool rim = x is >= 20 and <= 29 && y is >= 18 and <= 27;
            slab.SetFoundation(x, y, true, 4, rim ? rimLight : marble);
        }

        void Stair(int x, int y, int direction, string finish)
        {
            slab.SetSteps(x, y, direction);
            slab.SetTreadCovering(x, y, new(pattern(finish)));
        }
        for (int y = 21; y <= 24; y++)
        {
            Stair(10, y, 2, Wine);
            Stair(21, y, 0, Onyx);
            Stair(28, y, 2, Onyx);
            Stair(36, y, 0, Paving);
        }
        for (int x = 23; x <= 26; x++)
        {
            Stair(x, 19, 1, Onyx);
            Stair(x, 26, 3, Onyx);
        }
        foreach (int x in new[] { 22, 27 }) Stair(x, 7, 3, Paving);
    }

    private void Shell()
    {
        Wall(13, 19, 13, 27, Glass, Facade);
        Wall(15, 10, 15, 19, Velvet, Facade);
        Wall(15, 27, 15, 36, Velvet, Facade);
        Wall(13, 19, 15, 19, Facade, Facade);
        Wall(13, 27, 15, 27, Facade, Facade);
        Wall(15, 10, 18, 10, Velvet, Facade);
        Wall(15, 36, 18, 36, Facade, Velvet);
        Wall(18, 8, 18, 10, Velvet, Facade);
        Wall(18, 36, 18, 38, Velvet, Facade);
        Wall(18, 8, 32, 8, Velvet, Facade);
        Wall(18, 38, 22, 38, Facade, Velvet);
        Wall(22, 38, 28, 38, Facade, Velvet);
        Wall(28, 38, 32, 38, Facade, Velvet);
        foreach (int y in new[] { 11, 12, 14, 16, 18, 27, 29, 31, 33, 34 })
            Wall(15, y, 15, y + 1, Velvet, Lantern);
        foreach (int x in new[] { 15, 16, 19, 20, 23, 24, 25, 26, 28, 29, 31 })
        {
            int y = x < 18 ? 10 : 8;
            Wall(x, y, x + 1, y, Velvet, Lantern);
            Wall(x, 46 - y, x + 1, 46 - y, Lantern, Velvet);
        }
        Wall(32, 8, 32, 10, Stucco, Velvet);
        Wall(32, 36, 32, 38, Stucco, Velvet);
        Wall(32, 10, 36, 10, Blue, Stucco);
        Wall(32, 36, 36, 36, Stucco, Blue);
        Wall(36, 10, 36, 17, Stucco, Blue);
        Wall(36, 17, 36, 29, Stucco, Velvet);
        Wall(36, 29, 36, 36, Stucco, Blue);
        Wall(32, 10, 32, 17, Blue, Velvet);
        Wall(32, 29, 32, 36, Blue, Velvet);
        Wall(32, 17, 36, 17, Velvet, Blue);
        Wall(32, 29, 36, 29, Blue, Velvet);
        Wall(22, 12, 28, 12, Velvet, Velvet);
        foreach (int x in new[] { 18, 32 })
        {
            Rail(x, 2, x, 4);
            Rail(x, 6, x, 8);
        }
        Rail(18, 2, 32, 2);
        Rail(38, 9, 42, 9);
        Rail(42, 9, 42, 36);
        Rail(38, 36, 42, 36);

        foreach (int y in new[] { 21, 23 }) Place(0x55acb9e0, 13, y, East);
        foreach (int y in new[] { 20, 25 }) Place(Window, 13, y, East);

        foreach (int y in new[] { 15, 30 }) Place(0xc4387388, 32, y, East);
        foreach (int x in new[] { 21, 30 })
        {
            Place(0x41a50757, x, 8, South);
            Place(0x41a50757, x - 2, 37);
        }
        foreach (int x in new[] { 22, 27 }) Place(0xcf5b61d3, x, 8, South);
        foreach (int y in new[] { 19, 26 }) Place(0x108262be, 12, y, West);
        foreach (int y in new[] { 21, 24 }) Place(0xc56562c1, 35, y, West);
        foreach (int y in new[] { 18, 27 }) Place(Window, 35, y, West);
        foreach (int x in new[] { 19, 24, 30 }) Place(BrassSconce, x, 38, South);
        foreach (int y in new[] { 11, 34 }) Place(BrassSconce, 15, y, East);
        foreach (int y in new[] { 13, 15, 30, 32 }) Place(WallLamp, 15, y, East);
        foreach (int y in new[] { 17, 28 }) Place(0xa2666952, 15, y, East);
        foreach (int y in new[] { 11, 34 }) Place(0x34acf253, 31, y, West);
        foreach (int y in new[] { 14, 31 }) Place(BrassSconce, 31, y, West);
        foreach (int y in new[] { 17, 28 }) Place(WallPods, 35, y, West);
    }

    private void Ballroom()
    {
        for (int x = 22; x <= 26; x += 2)
        for (int y = 20; y <= 24; y += 2) Place(0x1e8b9ea7, x, y);
        Place(0xe8e88d38, 26, 15, South);
        foreach (int x in new[] { 20, 29 })
        {
            Place(GildedCage, x, 16);
            Place(LookingGlass, x, 18, x == 20 ? North : East);
        }
        foreach (int x in new[] { 21, 28 }) Place(0x8f667b23, x, 27);
        foreach (int x in new[] { 22, 27 }) Place(SoundBarrier, x, 13, South);
        Place(LastResort, 22, 15);
        Place(LastResort, 27, 15, East);
        foreach (int x in new[] { 23, 25 }) Place(LiveWire, x, 12, South);
        Place(0xb79f3182, 24, 12, South);
        Place(0x0bfdfb2a, 33, 22, East);
        foreach (int y in new[] { 19, 26 }) Place(TopShelf, 35, y, West);
        foreach (int y in new[] { 20, 25 }) Place(BottomsUp, 35, y, West);
        foreach (int y in new[] { 22, 23 }) Place(DoubleShift, 35, y, West);
        foreach (int y in new[] { 19, 26 }) Place(ExtraDry, 32, y, West);
        Place(HighSociety, 23, 21);
        Place(0x3dcc1abe, 25, 36, South);
        Place(0xc7a7215c, 24, 11, South);
    }

    private void PowderRooms()
    {
        foreach (int y in new[] { 11, 12, 33, 34 }) Place(0xd1bc4074, 34, y, West);
        foreach (int y in new[] { 15, 16, 29, 30 })
        {
            Place(0x6fb00726, 35, y, West);
            Place(0x4008dbb7, 35, y, West);
        }
        foreach (int y in new[] { 11, 14, 31, 34 }) Place(0x7fbe5529, 32, y, East);
        foreach (int y in new[] { 10, 35 }) Place(0x15445522, 35, y);
        foreach (int y in new[] { 16, 29 }) Place(0xd389c839, 32, y);
    }

    private void CocktailTable(int x, int y)
    {
        Place(0x1ad5b840, x, y);
        Place(0xee3f527d, x, y);
    }

    private void SideTable(int x, int y)
    {
        Place(0xe14bfa66, x, y);
        Place(0xc884fc9e, x, y);
    }

    private void Lounge()
    {
        const uint chair = 0xcaf38382;
        foreach (var (x, y) in new[] { (19, 13), (19, 32), (29, 12), (29, 33) })
        {
            Place(0x1ad5b840, x, y);
            Place(chair, x - 1, y, East);
            Place(chair, x + 1, y, West);
            Place(chair, x, y - 1, South);
            Place(chair, x, y + 1);
            Place(0xee3f527d, x, y);
        }
        foreach (int y in new[] { 13, 32 })
        {
            Place(0x0768a9cb, 15, y - 1, East);
            SideTable(15, y - 2);
            SideTable(15, y + 1);
        }
        foreach (var (x, y) in new[] { (15, 10), (15, 18), (15, 27), (15, 35), (18, 8), (18, 37), (31, 8),
            (31, 37), (31, 17), (31, 28), (13, 19), (13, 26), (30, 14), (30, 31) }) Place(0x984671a9, x, y);
        foreach (int y in new[] { 19, 26 }) Place(SunsetStrip, 11, y, West);
        Place(LastResort, 17, 17, South);
        Place(LastResort, 16, 28, West);
        floors[19, 27] = pattern(Star);
        floors[17, 27] = pattern(Onyx);
        floors[17, 28] = pattern(Onyx);
        Place(BigFlash, 19, 27, East);
        foreach (int x in new[] { 23, 28 })
        {
            Place(SunsetStrip, x, 8, South);
            Place(0x2f42fc26, x, 37);
        }
        foreach (int y in new[] { 20, 25 })
        foreach (int x in new[] { 10, 11, 12, 14, 15, 16 }) Place(0xce4b38cf, x, y);
        foreach (int y in new[] { 20, 21, 24, 25 })
        {
            Place(Nightcap, 32, y, East);
            Place(y is 20 or 25 ? 0xad591aacu : 0x0dfd8714u, 32, y);
        }
        foreach (int y in new[] { 19, 26 })
        {
            Place(PottedPalm, 30, y);
        }
        foreach (int x in new[] { 22, 27 }) Place(SunsetStrip, x, 35);
        foreach (int x in new[] { 23, 26 }) Place(WallLamp, x, 37);
        Place(0x8d70f7b3, 24, 37);
        Place(0x0768a9cb, 24, 30);
        foreach (int x in new[] { 23, 26 }) SideTable(x, 30);
    }

    private void Terrace()
    {
        Floor(Paving, 11, 4, 37, 8);
        Floor(Cobble, 11, 5, 36, 7);
        Floor(Paving, 18, 2, 31, 7);
        Floor("industrialpaver4.flr", 19, 3, 30, 6);
        Place(0xa9c05832, 20, 4);
        Place(0xfefda8d6, 27, 5, South);
        Place(Bin, 30, 5);
        Place(PottedPalm, 15, 7);
        foreach (int x in new[] { 23, 29 }) Place(Bench, x, 3);
        foreach (int x in new[] { 22, 28 }) Place(GardenLight, x, 3);
        foreach (int x in new[] { 23, 26 }) Place(0x43a15ebe, x, 7);
        foreach (int x in new[] { 18, 31 })
        foreach (int y in new[] { 3, 7 }) Place(Torch, x, y);
    }

    private void Forecourt()
    {
        foreach (int x in new[] { 11, 33 })
        foreach (int y in new[] { 5, 38 })
        {
            Floor(Cobble, x - 1, y - 1, x + 3, y + 3);
            Floor("floor_spainterior3.flr", x, y, x + 2, y + 2);
            Place(0x5cb56b2d, x, y);
        }
        foreach (var (x, y) in new[] { (10, 10), (12, 16), (12, 28), (10, 35), (16, 7),
            (16, 38), (33, 2), (11, 2), (18, 39), (30, 39) }) Plant(Palm, x, y);
        foreach (int y in new[] { 18, 27 })
        for (int x = 10; x <= 14; x++) Plant(Hedge, x, y);
        foreach (int y in new[] { 19, 26 })
        {
            Place(LastResort, 10, y, y == 19 ? North : East);
            Place(GardenLight, 14, y);
        }
        foreach (int y in new[] { 12, 13, 14, 15, 16, 29, 30, 31, 32, 33 })
        foreach (int x in new[] { 11, 14 }) Plant(Rose, x, y);
        foreach (int y in new[] { 11, 12, 13, 14, 15, 30, 31, 32, 33, 34 })
        foreach (int x in new[] { 12, 13 }) Plant((x + y) % 3 == 0 ? Ti : Fern, x, y);
        foreach (int y in new[] { 10, 17, 28, 35 }) Place(GardenLight, 14, y);
        foreach (int y in new[] { 13, 15, 17, 30, 32, 34 }) Place(BrassSconce, 14, y, West);
        foreach (int y in new[] { 8, 37 })
        {
            Place(Bin, 10, y);
            for (int x = 11; x <= 13; x++) Plant(0x5d723615, x, y);
        }
        foreach (int x in new[] { 15, 32 })
        foreach (int y in new[] { 3, 6, 38, 39, 40 }) Plant(y % 2 == 0 ? Rose : Fern, x, y);
        for (int x = 19; x <= 30; x++) Plant(x is 19 or 30 ? Hedge : x % 4 == 0 ? Ti : Fern, x, 2);
        foreach (int x in new[] { 20, 21, 23, 24, 26, 27, 29 }) Plant(x % 3 == 0 ? BarrelPalm : Rose, x, 40);
        foreach (int x in new[] { 21, 27 }) Place(Bench, x, 38, South);
        foreach (int x in new[] { 20, 23, 26, 29 }) Place(GardenLight, x, 39);
    }

    private void KoiGarden()
    {
        Floor(Cobble, 36, 8, 38, 37);
        foreach (int y in new[] { 9, 36 })
        {
            Place(Torch, 38, y);
            floors[37, y] = pattern("floor_fashioncobblestonestar.flr");
        }
        Floor(Paving, 36, 18, 40, 27);
        Floor("floor_fashioncobblestonestar.flr", 37, 19, 39, 26);
        Place(0x0ae5df54, 38, 21);
        foreach (int y in new[] { 10, 15, 28, 34 })
        {
            Plant(Palm, 39, y);
            Plant(Fern, 38, y);
            Plant(Ti, 38, y + 1);
        }
        foreach (int y in new[] { 12, 13, 14, 17, 27, 30, 31, 32, 33 })
        {
            Plant(Rose, 39, y);
            Plant(Fern, 40, y);
        }
        foreach (int y in new[] { 11, 14, 17, 28, 31, 34 }) Place(GardenLight, 36, y);
        foreach (int y in new[] { 12, 32 }) Place(0xa4d8c299, 36, y, East);
        foreach (int y in new[] { 10, 14, 31, 35 }) Place(BrassSconce, 36, y, East);
        Plant(Hedge, 40, 18);
        foreach (int y in new[] { 19, 26 })
        {
            Plant(BarrelPalm, 39, y == 19 ? 19 : 25);
            Plant(Fern, 38, y);
            Place(Torch, 37, y);
        }
    }
}
