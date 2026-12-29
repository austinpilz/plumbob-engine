using SimsSDL.Core;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class UpperFloorCornerTests
{
    [InstalledFact]
    public void CoveredRoomEndsAtFloorCornersAtEveryRotationAndArtZoom()
    {
        var game = E2EHarness.RequireGameDir(5);
        using var profile = E2EHarness.CreateIsolatedProfile(game, 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        void Send(string op, object args)
        {
            var response = server.HandleJson(op, args);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
        }
        void Room(int level) => Send("architecture", new
        {
            command = "WALL_RECT", level, x = 26, y = 40, x2 = 3, y2 = 3, style = 1, pattern = 0
        });
        (LotScene Scene, List<byte[]> Pixels) Load()
        {
            Send("scene", new { });
            return LotScene.Load(server.LatestScenePath());
        }
        static IEnumerable<LotScene.Sprite> Walls(LotScene scene) => scene.Sprites.Where(s =>
            s.ArchitectureDepth is { Level: 1, X: >= 25 and <= 29, Y: >= 39 and <= 43 });

        Send("walls", new { mode = "up" });
        Room(1);
        Send("level", new { value = 2, roofs = false });
        Assert.Equal(2, Walls(Load().Scene).Count(s => s.Wall is null));
        Send("architecture", new { command = "FLOOR_RECT", level = 2, x = 26, y = 42, x2 = 0, y2 = 0, pattern = 1 });
        Assert.Single(Walls(Load().Scene), s => s.Wall is null);
        Send("architecture", new { command = "FLOOR_RECT", level = 2, x = 26, y = 40, x2 = 2, y2 = 2, pattern = 1 });
        for (var rotation = 0; rotation < 4; rotation++)
        {
            Send("cameraOrientation", new { value = rotation });
            var (scene, pixels) = Load();
            var tiles = scene.Meshes!.Where(m => m.Level == 2 && m.Floor is { X: >= 26 and <= 28, Y: >= 40 and <= 42 }).ToArray();
            Assert.Equal(9, tiles.Length);
            var vertices = tiles.SelectMany(t => t.Vertices).ToArray();
            var left = vertices.MinBy(v => v.X)!;
            var right = vertices.MaxBy(v => v.X)!;
            var walls = Walls(scene).ToArray();
            Assert.Equal(12, walls.Length);
            foreach (var zoom in new Func<LotScene.Sprite, LotScene.ZoomImage?>[] { s => s.Far, _ => null, s => s.Near })
            {
                Assert.Equal(left.X, walls.Min(s => s.X + (zoom(s)?.X ?? 0)));
                Assert.Equal(right.X, walls.Max(s => s.X + (zoom(s)?.X ?? 0) + (zoom(s)?.Width ?? s.Width)));
            }
            foreach (var tip in new[] { left, right })
            {
                var ends = walls.Where(s => s.X == tip.X || s.X + s.Width == tip.X).OrderBy(s => s.Y).ToArray();
                Assert.Equal(2, ends.Length);
                float WallTop(LotScene.Sprite wall, int fromTip)
                {
                    var near = wall.Near!;
                    var texture = scene.Textures[near.Texture];
                    var column = wall.X == tip.X ? fromTip : texture.Width - 1 - fromTip;
                    var row = Enumerable.Range(0, texture.Height)
                        .First(y => pixels[near.Texture][(y * texture.Width + column) * 4 + 3] != 0);
                    return wall.Y + near.Y + row * near.Height / texture.Height;
                }
                Assert.True(WallTop(ends[0], 0) >= tip.Y);
                var face = ends[1].Near!;
                var width = scene.Textures[face.Texture].Width;
                for (int x = 0; x < width; x++)
                {
                    var floorY = tip.Y + x * face.Width / width / 2;
                    Assert.InRange(WallTop(ends[1], x), floorY - 0.5f, floorY);
                }
            }
        }

        Room(2);
        Assert.Equal(2, Walls(Load().Scene).Count(s => s.Wall is null));
    }
}
