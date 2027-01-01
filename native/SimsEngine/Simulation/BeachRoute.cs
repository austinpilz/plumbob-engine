using System.Numerics;
using SimsEngine.Character;
using SimsEngine.World;

namespace SimsEngine.Simulation;

public readonly record struct BeachRoute(int X, int Y, int Dx, int Dy)
{
    internal ObjectPosition Shore => new(X * 16 + 8, Y * 16 + 8, 1);
    internal float Length => MathF.Sqrt(Dx * Dx + Dy * Dy);
    internal float Heading => AvatarDirection.Toward(Dx, Dy);
    internal short Direction => AvatarDirection.ToObjectDirection(Heading);
    public Vector2 Axis() => Vector2.Normalize(new(Dx, Dy));
    public float WaterStart() => .5f * Length / Math.Max(Math.Abs(Dx), Math.Abs(Dy));

    private static readonly (int X, int Y)[] Directions = [(1, 0), (0, 1), (-1, 0), (0, -1)];

    private static bool Wet(SimulationWorld world, RoomMap map, int x, int y) =>
        x > 0 && y > 0 && x < world.ActiveLotDimension - 1 && y < world.ActiveLotDimension - 1 &&
        world.HasPlacementEligibilityAt(x, y, 1) && map.FloorGridWordOrZeroAt(x, y) is 0 or 65534 &&
        !world.IsPoolTile(new(x * 16, y * 16, 1));

    private static HashSet<(int X, int Y)>? Coast(SimulationWorld world, ObjectPosition point)
    {
        int tx = point.X >> 4, ty = point.Y >> 4;
        if (point.Height != 1 || !LotWater.IsBeach(world.ActiveLotNumber) ||
            !world.LotRoomMaps.TryGetValue(1, out var map) || !Wet(world, map, tx, ty)) return null;
        var water = new HashSet<(int X, int Y)> { (tx, ty) };
        var search = new Queue<(int X, int Y)>();
        search.Enqueue((tx, ty));
        bool sea = false;
        int edge = world.ActiveLotDimension - 2;
        while (search.TryDequeue(out var tile))
        {
            sea |= tile.X == 1 || tile.Y == 1 || tile.X == edge || tile.Y == edge;
            foreach (var (dx, dy) in Directions)
            {
                int x = tile.X + dx, y = tile.Y + dy;
                if (Wet(world, map, x, y) && water.Add((x, y))) search.Enqueue((x, y));
            }
        }
        return sea ? water : null;
    }

    internal static bool IsSea(SimulationWorld world, ObjectPosition point) => Coast(world, point) != null;

    internal readonly record struct Options(BeachRoute? Wade, BeachRoute? Swim);

    internal static Options? Find(SimulationWorld world, XPerson person, ObjectPosition point, XObject? destination = null)
    {
        if (Coast(world, point) is not { } water) return null;
        int tx = point.X >> 4, ty = point.Y >> 4;
        if (Occupied(world, person, tx, ty)) return new Options();
        var map = world.LotRoomMaps[1];
        var entries = new List<(BeachRoute Path, int Cost, bool Wade)>();
        foreach (var tile in water)
        foreach (var (dx, dy) in Directions)
        {
            int x = tile.X - dx, y = tile.Y - dy;
            if (x < 2 || y < 2 || x >= world.ActiveLotDimension - 2 || y >= world.ActiveLotDimension - 2 ||
                world.HasPlacementEligibilityAt(x, y, 1) || world.IsPoolTile(new(x * 16, y * 16, 1)) ||
                world.LotFoundation?.IsFoundation(x, y) == true || world.LotFoundation?.IsSteps(x, y) == true ||
                map.HasDiagonalWall(x, y) || !world.RoomIsOutside(world.RoomAtTile(x, y, 1))) continue;

            int along = (tx - x) * dx + (ty - y) * dy;
            int across = Math.Abs((tx - x) * dy - (ty - y) * dx);
            if (along < 1) continue;
            if (along >= 3 && across > 0 && across <= along)
                entries.Add((new(x, y, tx - x, ty - y), along + 2 * across, false));

            if (across > 8) continue;
            int depth = 0;
            while (ClearStep(world, person, map, x + dx * depth, y + dy * depth, dx, dy)) depth++;
            if (depth >= 2 && along + across <= 2)
                entries.Add((new(x, y, 2 * dx, 2 * dy), along + 100 * across, true));
            if (depth < 3) continue;
            int miss = Math.Max(0, along - depth);
            int length = Math.Min(along > 2 ? along : 4, depth);
            entries.Add((new(x, y, dx * length, dy * length), (across * across + miss * miss) * 100 + along, false));
        }
        BeachRoute? wade = null, swim = null;
        foreach (var (path, _, shallow) in entries.OrderBy(entry => entry.Cost))
        {
            if ((shallow ? wade : swim) != null || !path.Open(world, person)) continue;
            if (world.WalkOrder.OfType<XPerson>().Any(other => other != person &&
                (other.NativeRoute?.Destination == path.Shore || other.BeachSwim is { } active && path.Crosses(active.Route)))) continue;
            if (!world.CanPlaceObject(person, path.Shore)) continue;
            if (destination != null && person.Position.Height == 1 && person[PersonData.Sitting] == 0 &&
                map.RoomAtPosition(person.Position.X, person.Position.Y) == map.RoomAt(path.X, path.Y) &&
                !RouteExecutor.TryPath(world, person, path.Shore, destination, out _, out _)) continue;
            if (shallow) wade = path;
            else swim = path;
            if (wade != null && swim != null) break;
        }
        return new Options(wade, swim);
    }

    private static bool Occupied(SimulationWorld world, XPerson person, int x, int y) =>
        world.ObjectsAtTile(x, y, 1).Any(item => item != person && item.TypeRecord?.Key != BeachSwim.Destination);

    private bool Crosses(BeachRoute other)
    {
        var a = new Vector2(X, Y);
        var b = a + new Vector2(Dx, Dy);
        var c = new Vector2(other.X, other.Y);
        var d = c + new Vector2(other.Dx, other.Dy);
        return (Straddles(a, b, c, d) && Straddles(c, d, a, b)) ||
            Near(a, c, d) || Near(b, c, d) || Near(c, a, b) || Near(d, a, b);

        static bool Straddles(Vector2 start, Vector2 end, Vector2 p, Vector2 q)
        {
            var normal = new Vector2(start.Y - end.Y, end.X - start.X);
            return Vector2.Dot(p - start, normal) * Vector2.Dot(q - start, normal) < 0;
        }

        static bool Near(Vector2 point, Vector2 start, Vector2 end)
        {
            var segment = end - start;
            float t = Math.Clamp(Vector2.Dot(point - start, segment) / segment.LengthSquared(), 0, 1);
            return Vector2.DistanceSquared(point, start + t * segment) < 1.25f * 1.25f;
        }
    }

    private static bool ClearStep(SimulationWorld world, XPerson person, RoomMap map, int x, int y, int dx, int dy)
    {
        int nx = x + dx, ny = y + dy;
        if (!Wet(world, map, nx, ny)) return false;
        int direction = AvatarDirection.ToObjectDirection(AvatarDirection.Toward(dx, dy));
        return !map.HasDiagonalWall(nx, ny) &&
            !world.BlocksRouteDirectionAt(map, x, y, direction) &&
            !world.BlocksRouteDirectionAt(map, nx, ny, (direction + 4) & 7) &&
            world.LotFoundation?.IsFoundation(nx, ny) != true && world.LotFoundation?.IsSteps(nx, ny) != true &&
            !Occupied(world, person, nx, ny);
    }

    internal bool Open(SimulationWorld world, XPerson person)
    {
        if (!world.LotRoomMaps.TryGetValue(1, out var map)) return false;
        int width = Math.Abs(Dx), height = Math.Abs(Dy);
        int sx = Math.Sign(Dx), sy = Math.Sign(Dy);
        int x = X, y = Y;
        while (x != X + Dx || y != Y + Dy)
        {
            int vertical = (2 * Math.Abs(x - X) + 1) * height;
            int horizontal = (2 * Math.Abs(y - Y) + 1) * width;
            bool stepX = vertical <= horizontal, stepY = horizontal <= vertical;
            if (stepX && !ClearStep(world, person, map, x, y, sx, 0) ||
                stepY && !ClearStep(world, person, map, x, y, 0, sy)) return false;
            if (stepX && stepY && (!ClearStep(world, person, map, x + sx, y, 0, sy) ||
                !ClearStep(world, person, map, x, y + sy, sx, 0))) return false;
            if (stepX) x += sx;
            if (stepY) y += sy;
        }
        return true;
    }
}
