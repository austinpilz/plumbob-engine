using System.Numerics;
using SimsEngine.Simulation;
using Vertex = SimsSimulation.SceneExporter.Vertex;

namespace SimsSimulation;

internal static partial class SimPortrait
{
    internal const int PrintWidth = 480, PrintHeight = 360;

    internal static byte[]? NightOut(AvatarSceneGeometry geometry, XPerson first, XPerson? second, LotVenue.Theme? theme)
    {
        const int width = PrintWidth, height = PrintHeight;
        var faces = new List<Triangle>();
        bool Add(XPerson person, int side)
        {
            if (person[PersonData.CensorshipFlags] != 0) return false;
            var parts = geometry.Build(person, 1, 0, (_, _) => 0, new LotCamera(0, 128, 128),
                attachmentRoot: new Vector3(0, side * .36f, 0), inheritedRootDirection: 2 - side * .14f,
                worldSpace: true, portrait: true);
            static Vector3 Point(Vertex v) => new(v.X, v.Y, v.Z);
            static Vector2 UV(Vertex v) => new(v.U, v.V);
            static Vector3 Normal(Vertex v) => new(v.Nx, v.Ny, v.Nz);
            var start = faces.Count;
            foreach (var part in parts)
            {
                var image = part.Encoding == "rgba" ? new Texture(part.Width, part.Height, part.Texture) : Decode(part.Texture);
                var mesh = part.Vertices;
                for (int i = 0; i + 2 < mesh.Length; i += 3)
                {
                    var a = mesh[i];
                    var b = mesh[i+1];
                    var c = mesh[i+2];
                    faces.Add(new(Point(a), Point(b), Point(c), UV(a), UV(b), UV(c), Normal(a), Normal(b), Normal(c), image));
                }
            }
            return faces.Count != start;
        }
        if (!Add(first, second == null ? 0 : -1) || second != null && !Add(second, 1)) return null;
        var top = faces.Max(t => Math.Max(t.A.Y, Math.Max(t.B.Y, t.C.Y)));
        var bottom = faces.Min(t => Math.Min(t.A.Y, Math.Min(t.B.Y, t.C.Y)));
        var left = faces.Min(t => Math.Min(t.A.X, Math.Min(t.B.X, t.C.X)));
        var right = faces.Max(t => Math.Max(t.A.X, Math.Max(t.B.X, t.C.X)));
        var scale = Math.Min((height - 48) / (top - bottom), (width - 48) / (right - left));
        var people = RasterizeProjected(faces, width, height, 2 * width, 2 * height,
            p => new Vector3(width + (2 * p.X - left - right) * scale, height + (top + bottom - 2 * p.Y) * scale, p.Z), true);
        var tint = theme?.Id switch
        {
            "techno" => new Vector3(.28f, .43f, 1f),
            "country" => new Vector3(.85f, .48f, .12f),
            "latin" => new Vector3(1f, .22f, .09f),
            "beach" => new Vector3(.06f, .81f, .74f),
            _ => new Vector3(1f, .11f, .20f)
        };
        var rgba = new byte[width * height * 4];
        for (int y = 0; y < height; y++)
        for (int x = 0; x < width; x++)
        {
            var border = Math.Min(Math.Min(x, width - x - 1), Math.Min(y, height - y - 1));
            var u = x / (float)width - .5f;
            var v = y / (float)height - .35f;
            var fold = x * .147f + u * v * 3.2f;
            var shine = .65f + .25f * MathF.Sin(fold) + .1f * MathF.Sin(2 * fold - .5f);
            var velvet = (int)(145 * shine * (1 - 1.7f * u * u - .72f * v * v));
            var background = border switch
            {
                < 5 => (237, 223, 188),
                5 or 8 => (164, 129, 66),
                _ => (25 + (int)(velvet * tint.X), 8 + (int)(velvet * tint.Y), 29 + (int)(velvet * tint.Z))
            };
            Put(rgba, width, x, y, border <= 8 ? default : people[y * width + x], background);
        }
        return rgba;
    }
}
