using System.Numerics;
using System.Runtime.InteropServices;
using SimsNative.Plugins;

namespace Local.Lighting;

internal static class VehicleLights
{
    // Near-zoom lens centres relative to the middle tile of each end row, facing +X (front) and -Y (rear).
    private readonly record struct Lamps(int LastRow, Vector4 Front, Vector4 Rear, float Radius = 4f)
    {
        public float Nose => (Front.X + Front.Z) / 128f;
        public float Spacing => (Front.Z - Front.X) / 128f;
        public float Tail => LastRow - (Rear.X + Rear.Z) / 128f;
        public float HalfWidth => Math.Max(0.92f, Spacing + 0.28f);
    }

    private static Lamps? Layout(uint guid) => guid switch
    {
        0x7A9022BE => new(5, new(-58, -42, 34, -88), new(-58, -68, 29, -25), 5f),
        0xDB70AA46 or 0x4EADBBD7 => new(5, new(-64, -35, 9, -72), new(55, -102, 123, -68)),
        0x4B74AB2E => new(5, new(-69, -46, 23, -94), new(-44, -49, 48, -5), 3f),
        0x720069AA or 0xD180FE53 or 0x38A5885E => new(5, new(-21, -11, 83, -62), new(-50, -65, 26, -28), 5f),
        0xBC3EABEC => new(5, new(-80, -46, 4, -88), new(-14, -81, 72, -45)),
        0x1D40AB97 => new(5, new(-36, -66, 42, -105), new(-57, -111, 62, -53)),
        0x17B0ABD6 => new(5, new(-70, -96, -24, -119), new(-62, -42, 23, 1)),
        0xF72EABB0 => new(5, new(-59, -50, 13, -85), new(-20, -91, 63, -51)),
        0xA6F9AA6E => new(5, new(-39, -69, 33, -105), new(-65, -124, 58, -61)),
        0x76F0AA53 => new(5, new(-69, -54, 31, -104), new(-46, -100, 60, -46)),
        0x50A94BD5 => new(9, new(-39, -54, 82, -115), new(-74, -133, 43, -75)),
        0x35D7B213 or 0x594A64C4 => new(7, new(-46, -51, 74, -111), new(-50, -122, 74, -60), 5f),
        0xA7F8C1A4 or 0xB1C0B3CC => new(5, new(-68, -64, 24, -110), new(-48, -106, 61, -53)),
        0x0C368B62 => new(7, new(-59, -42, 20, -82), new(10, -89, 84, -52)),
        0xA90688B9 => new(7, new(-59, -42, 20, -82), new(-21, -73, 56, -35)),
        0xF353B32C => new(7, new(-70, -81, 55, -143), new(-65, -95, 62, -32)),
        _ => null
    };

    private static Vector4 CarAhead(IReadOnlyList<PluginVehiclePose> vehicles, PluginVehiclePose car, Vector2 source, Vector2 forward)
    {
        var blocker = new Vector4(7f, 0f, 0f, 0f);
        if (vehicles.Count < 2) return blocker;
        foreach (var other in vehicles)
        {
            if (other.Facing != car.Facing || Layout(other.Guid) is not { } body) continue;
            var delta = new Vector2(other.X, other.Y) - source;
            float ahead = Vector2.Dot(delta, forward);
            float lateral = delta.Y * forward.X - delta.X * forward.Y;
            if (ahead < 1f || MathF.Abs(lateral) > 1.2f) continue;
            float rear = Math.Max(0f, ahead - body.Tail);
            if (rear < blocker.X) blocker = new(rear, lateral, body.HalfWidth, 0f);
        }
        return blocker;
    }

    public static void Draw(IPluginRenderContext render, PluginTextureHandle target, PluginTextureHandle albedo,
        PluginTextureHandle depth, PluginTextureHandle ground, PluginTextureHandle lightMap, PluginTextureHandle simMask,
        float strength, float groundOffset, bool shadows)
    {
        var scene = render.Scene;
        if (scene.LotHeightFrame is not { } frame || scene.DebugViewMode != 0 || strength <= 0f) return;
        var scale = scene.ViewportScale;
        Vector2 Project(Vector2 p, float z) => new(frame.X + 32 * (p.X - p.Y), frame.Y + 16 * (p.X + p.Y) - 40 * z);
        Span<Vector4> data = stackalloc Vector4[10];
        data[0] = new(scene.ViewportOrigin, scale, groundOffset);
        data[1] = frame;
        data[6] = scene.WorldShadowViewport ?? Vector4.Zero;
        data[9] = new(scene.LotWidth, scene.LotHeight, 0f, 0f);
        PluginTextureHandle? grass = null;
        PluginTextureHandle? sprites = null;
        foreach (var vehicle in scene.Vehicles)
        {
            if (Layout(vehicle.Guid) is not { } lamps) continue;
            var forward = vehicle.Facing switch
            {
                0 => -Vector2.UnitY,
                1 => Vector2.UnitX,
                2 => Vector2.UnitY,
                _ => -Vector2.UnitX
            };
            var origin = new Vector2(vehicle.X, vehicle.Y);
            bool front = vehicle.Facing is 1 or 2;
            var visible = front ? origin : origin - lamps.LastRow * forward;
            var lens = front ? lamps.Front : lamps.Rear;
            var pixel = Project(visible, vehicle.Z);
            var flip = vehicle.Facing >= 2 ? -0.5f : 0.5f;
            Vector2 a = pixel + new Vector2(flip * lens.X, 0.5f * lens.Y);
            Vector2 b = pixel + new Vector2(flip * lens.Z, 0.5f * lens.W);
            float nose = lamps.Nose;
            float lift = (32f * nose - (lamps.Front.Y + lamps.Front.W) * 0.5f) / 80f;
            var source = origin + forward * nose;
            var start = Project(source, vehicle.Z);
            float length = nose + lamps.Tail;
            var tail = Project(source - length * forward, vehicle.Z);
            var end = Project(source + 7f * forward, vehicle.Z);
            var lo = Vector2.Min(Vector2.Min(a, b) - new Vector2(26), Vector2.Min(start, end) - new Vector2(100, 116));
            var hi = Vector2.Max(Vector2.Max(a, b) + new Vector2(26), Vector2.Max(start, end) + new Vector2(100, 60));
            var margin = new Vector2(32f, 16f) * (lamps.HalfWidth + 0.85f);
            lo = Vector2.Min(lo, tail - margin);
            hi = Vector2.Max(hi, tail + margin);
            lo = Vector2.Max(Vector2.Zero, scene.ViewportOrigin + lo * scale);
            hi = Vector2.Min(new(target.Width, target.Height), scene.ViewportOrigin + hi * scale);
            if (hi.X <= lo.X || hi.Y <= lo.Y) continue;
            var bounds = new PluginPixelRect((int)lo.X, (int)lo.Y,
                (int)MathF.Ceiling(hi.X) - (int)lo.X, (int)MathF.Ceiling(hi.Y) - (int)lo.Y);
            data[2] = new(source, vehicle.Z + lift, lamps.Spacing);
            data[3] = new(forward, strength, front ? 1f : -1f - vehicle.Brake);
            data[4] = new(a.X, a.Y, b.X, b.Y);
            float lensHeight = front ? lift : (-(lens.X + lens.Z) * 0.25f - (lens.Y + lens.W) * 0.5f) / 80f;
            data[5] = new(vehicle.Z + lensHeight, lamps.Radius, vehicle.Z, shadows ? 1f : 0f);
            const int samplesPerTile = 24;
            var road = render.GetOrCreateTarget("vehicleGround", 8 * samplesPerTile, 7 * samplesPerTile, PluginTextureFormat.Float16Rgba, out _);
            data[7] = new(length, lamps.HalfWidth, road.Width, road.Height);
            data[8] = CarAhead(scene.Vehicles, vehicle, source, forward);
            if (grass is null)
            {
                grass = render.GetOrCreateTarget("vehicleLighting", lightMap.Width, lightMap.Height, PluginTextureFormat.Float16Rgba, out _);
                render.CopyTexture(lightMap, grass.Value);
                render.ShareTexture("lighting.resolved", grass.Value);
            }
            sprites ??= scene.Vehicles.Count == 1 ? render.AcquireDepthSpriteColor([bounds]) : render.AcquireDepthSpriteColor();
            var voxels = render.AcquireSceneBuffer(SceneBufferKind.VoxelMap);
            var height = render.AcquireSceneBuffer(SceneBufferKind.LotHeightMap);
            var frontDepth = render.AcquireSceneBuffer(SceneBufferKind.WorldShadowDepth);
            var backDepth = render.AcquireSceneBuffer(SceneBufferKind.WorldShadowBackDepth);
            render.DrawFullscreenPass("Downloads/local.lighting/shaders/vehicleGround.frag", road,
                PluginBlendMode.Opaque, false, [height, frontDepth, backDepth, voxels], MemoryMarshal.AsBytes(data));
            render.DrawFullscreenPass("Downloads/local.lighting/shaders/vehicleLights.frag", target,
                PluginBlendMode.AlphaPremultiplied, true,
                [height, frontDepth, backDepth, voxels, depth, ground, albedo, lightMap, road, sprites.Value, simMask],
                MemoryMarshal.AsBytes(data), secondaryTarget: grass, linearSamplerMask: 1u << 8, scissors: [bounds]);
        }
    }
}
