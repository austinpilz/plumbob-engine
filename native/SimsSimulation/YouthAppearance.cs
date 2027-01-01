using System.IO.Compression;
using System.Numerics;
using System.Runtime.CompilerServices;
using System.Security.Cryptography;
using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{

    internal sealed record YouthShape(string Base, string? Texture, int Triangles, int[] Offsets,
        Dictionary<string, string[]>? Styles = null, Dictionary<string, int[][]>? Crawl = null, Dictionary<string, int[]>[]? Lift = null,
        Dictionary<string, Dictionary<string, int[][]>>? Care = null, bool FamilyFaces = false, Dictionary<string, byte[]>? Faces = null, int[]? FaceShift = null, int[][]? Corners = null);

    internal sealed class YouthOutfit(byte[] shape, byte[]? painted = null, int style = 0)
    {
        public int Style { get; } = style;
        public YouthOutfit? Head { get; private set; }
        internal YouthShape Shape { get; } = JsonSerializer.Deserialize<YouthShape>(shape)
            ?? throw new InvalidDataException("Missing youth shape");
        internal byte[]? Painted { get; } = painted;
        private readonly Dictionary<string, YouthOutfit> variants = new(StringComparer.OrdinalIgnoreCase);

        internal void LoadHead(Func<string, byte[]> shape, Func<string, byte[]>? texture)
        {
            var head = Head = new YouthOutfit(shape(""), texture?.Invoke(""));
            if (head.Shape.Styles is not { } styles) return;
            foreach (var (key, prefixes) in styles)
            {
                if (key.Length == 0 || !key.All(char.IsAsciiLetter)) throw new InvalidDataException("Invalid hairstyle");
                var style = new YouthOutfit(shape("-" + key), texture?.Invoke("-" + key));
                foreach (var prefix in prefixes) head.variants.Add(prefix, style);
            }
        }

        internal YouthOutfit ForAppearance(string name)
        {
            foreach (var (prefix, variant) in variants)
                if (name.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) return variant;
            return this;
        }
    }

    private readonly Dictionary<(YouthOutfit, bool), Mesh> youthModels = [];

    internal Mesh YouthModel(YouthOutfit outfit, bool painted = false)
    {
        if (youthModels.TryGetValue((outfit, painted), out var cached)) return cached;
        var shape = outfit.Shape;
        var source = ReadMesh(skins, shape.Base);
        if (source.Faces.Count != shape.Triangles || source.Vertices.Count * 3 != shape.Offsets.Length)
            throw new InvalidDataException($"Installed topology differs for {shape.Base}");
        var vertices = source.Vertices.ToArray();
        for (int i = 0, j = 0; i < vertices.Length; i++, j += 3)
        {
            var delta = new Vector3(shape.Offsets[j], shape.Offsets[j + 1], shape.Offsets[j + 2]) / 100000f;
            vertices[i] = vertices[i] with { Position = vertices[i].Position + delta };
        }
        var face = source.TextureCoordinates;
        if (painted && shape.FaceShift is { } shift)
        {
            if (shift.Length != face.Count) throw new InvalidDataException($"Installed topology differs for {shape.Base}");
            face = [.. face.Select((point, i) => point with { X = point.X + shift[i] / 100000f })];
        }
        var model = source with { Name = source.Name + "-youth", Vertices = vertices, TextureCoordinates = face };
        return youthModels[(outfit, painted)] = shape.Corners is { Length: > 0 } corners ? RetextureCorners(model, corners) : model;
    }

    private static Mesh RetextureCorners(Mesh mesh, int[][] corners)
    {
        if (mesh.Bindings.Count != 1 || mesh.Blends.Count > 0) throw new InvalidDataException($"Installed topology differs for {mesh.Name}");
        var faces = mesh.Faces.ToArray();
        var vertices = mesh.Vertices.ToList();
        var points = mesh.TextureCoordinates.ToList();
        foreach (var corner in corners)
        {
            var face = faces[corner[0]];
            vertices.Add(vertices[corner[1] switch { 0 => face.A, 1 => face.B, _ => face.C }]);
            points.Add(new Vector2(corner[2], corner[3]) / 100000f);
            var added = vertices.Count - 1;
            faces[corner[0]] = corner[1] switch { 0 => face with { A = added }, 1 => face with { B = added }, _ => face with { C = added } };
        }
        return mesh with { Faces = faces, Vertices = vertices, TextureCoordinates = points, Bindings = [mesh.Bindings[0] with { VertexCount = vertices.Count }] };
    }

    private static readonly ConditionalWeakTable<XPerson, YouthOutfit> YouthClothing = new();
    private readonly Dictionary<(YouthOutfit, string), TextureSource> youthTextures = [];

    internal static bool WearingYouth(XPerson person, YouthOutfit? outfit) =>
        YouthClothing.TryGetValue(person, out var current) ? current == outfit : outfit == null;

    internal static void DressYouth(XPerson person, YouthStage stage, YouthOutfit? outfit)
    {
        YouthClothing.Remove(person);
        if (outfit is not null) YouthClothing.Add(person, outfit);
        if (person.Youth == stage) return;
        if (person.Youth == YouthStage.Toddler)
        {
            person.WalkingPace = 1;
            person.Crawl = null;
            person.PottyLessons = person.WagonLessons = 0;
            person.Potty = null;
            person.Play = null;
            person.KnowsRhyme = false;
        }
        person.Youth = stage;
        if (stage == YouthStage.Toddler) person.WalkingPace = 1.05f;
    }

    private readonly Dictionary<string, TextureSource> toddlerFaces = [];

    internal bool HasToddlerFace(YouthOutfit clothes, string head, string texture) =>
        clothes.Head?.ForAppearance(NormalizeAppearance(head)).Shape.Faces?.ContainsKey(ReadTexture(texture).Sha1Hex) == true;

    private TextureSource ToddlerFace(TextureSource original, Dictionary<string, byte[]>? faces)
    {
        if (original.Encoding != "bmp" || faces?.GetValueOrDefault(original.Sha1Hex) is not { } packed) return original;
        if (toddlerFaces.TryGetValue(original.Sha1Hex, out var cached)) return cached;
        var (width, height, pixels) = BitmapCodec.Read(original.Bytes);
        var change = new byte[width * height * 3];
        using (var stream = new ZLibStream(new MemoryStream(packed), CompressionMode.Decompress))
            stream.ReadExactly(change);
        for (int i = 0, j = 0; i < change.Length; i += 3, j += 4)
            for (var c = 0; c < 3; c++) pixels[j + c] += change[i + c];
        return toddlerFaces[original.Sha1Hex] = new TextureSource(pixels, Convert.ToHexString(SHA1.HashData(pixels), 0, 6),
            "rgba", width, height, original.FileName + "-toddler");
    }

    private static TextureSource SoftCotton(TextureSource original)
    {
        var (w, h, pixels) = BitmapCodec.Read(original.Bytes);
        for (var i = 0; i < pixels.Length; i += 4)
        {
            int r = pixels[i], g = pixels[i + 1], b = pixels[i + 2];
            if (Math.Min(r, Math.Min(g, b)) < 130 || Math.Max(r, Math.Max(g, b)) - Math.Min(r, Math.Min(g, b)) > 24) continue;
            for (var c = 0; c < 3; c++) pixels[i + c] = (byte)(pixels[i + c] + (228 - pixels[i + c]) * .55f);
        }
        return new TextureSource(pixels, Convert.ToHexString(SHA1.HashData(pixels), 0, 6), "rgba", w, h, original.FileName + "-soft");
    }

    private static readonly string[] SkinTones = ["lgt", "med", "drk"];

    internal static string YouthSkin(string? face, string? saved, short color) =>
        SkinTones.FirstOrDefault(tone => face?.Split('_')[0].EndsWith(tone, StringComparison.OrdinalIgnoreCase) == true) ??
        SkinTones.FirstOrDefault(tone => tone.Equals(saved?.Split(';')[0].Trim(), StringComparison.OrdinalIgnoreCase)) ??
        color switch { 2 => "drk", 3 => "med", _ => "lgt" };

    private string YouthSkin(XPerson person, string? face) =>
        YouthSkin(face, ReadBodyStrings(person) is { Count: > 14 } values ? values[14] : null, person[PersonData.SkinColor]);

    internal static string YouthHand(string texture, string skin)
    {
        var name = Path.GetFileNameWithoutExtension(texture);
        return SkinTones.Any(tone => name.EndsWith(tone, StringComparison.OrdinalIgnoreCase)) ? name[..^3] + skin : texture;
    }

    private TextureSource YouthTexture(XPerson person, YouthOutfit outfit, string? face)
    {
        var skin = YouthSkin(person, face);
        if (youthTextures.TryGetValue((outfit, skin), out var cached)) return cached;
        if (outfit.Painted is null)
        {
            var name = outfit.Shape.Texture?.Replace("{skin}", skin) ?? throw new InvalidDataException("Missing youth texture");
            return youthTextures[(outfit, skin)] = outfit.Shape.FamilyFaces ? SoftCotton(ReadTexture(name)) : ReadTexture(name);
        }
        var (width, height, colors) = BitmapCodec.Read(outfit.Painted);
        if (outfit.Style > 0)
        {
            var name = outfit.Shape.Texture!.Replace("{skin}", skin);
            var (w, h, basePixels) = BitmapCodec.Read(ReadTexture(name).Bytes);
            if (width != w || height != 3 * h) throw new InvalidDataException("Mismatched play clothes");
            var start = (outfit.Style - 1) * basePixels.Length;
            for (var i = 0; i < basePixels.Length; i += 4)
            {
                var j = start + i;
                if (Math.Min(colors[j], colors[j + 2]) > colors[j + 1] + 55) continue;
                colors.AsSpan(j, 3).CopyTo(basePixels.AsSpan(i));
            }
            return youthTextures[(outfit, skin)] = new TextureSource(basePixels, Convert.ToHexString(SHA1.HashData(basePixels), 0, 6),
                "rgba", w, h, name + "-" + outfit.Style);
        }
        var factor = skin switch
        {
            "med" => new Vector3(173, 125, 92) / new Vector3(227, 174, 151),
            "drk" => new Vector3(122, 87, 63) / new Vector3(227, 174, 151),
            _ => Vector3.One
        };
        for (var i = 0; i < colors.Length; i += 4)
        {
            var pixel = new Vector3(colors[i], colors[i + 1], colors[i + 2]);
            var blend = Math.Clamp((pixel.Y - 36f) / 49f, 0f, 1f);
            var tinted = Vector3.Min(Vector3.Lerp(pixel, pixel * factor, blend), new Vector3(255));
            colors[i] = (byte)tinted.X;
            colors[i + 1] = (byte)tinted.Y;
            colors[i + 2] = (byte)tinted.Z;
        }
        return youthTextures[(outfit, skin)] = new TextureSource(colors, Convert.ToHexString(SHA1.HashData(colors), 0, 6),
            "rgba", width, height, outfit.Shape.Base + "-" + skin);
    }

    private readonly Dictionary<(Mesh, string), Mesh> haircuts = [];

    private Mesh FittedHaircut(Mesh face, string style)
    {
        if (!face.Name.Equals("xskin-c006fc_nerd-HEAD-HEAD", StringComparison.OrdinalIgnoreCase) ||
            face.Vertices.Count != 77 || face.Faces.Count != 142 || face.Bindings.Count != 1) return face;
        if (haircuts.TryGetValue((face, style), out var cached)) return cached;
        var donor = style switch
        {
            "bob" => "c007fc_round",
            "long" => "c001fc_amanda",
            "pony" => "c008fc_pony",
            _ => null
        };
        if (donor == null) return face;
        Mesh hair;
        try { hair = ReadMesh(skins, $"xskin-{donor}-HEAD-HEAD"); }
        catch (InvalidDataException) { return face; }
        if (hair.Vertices.Count != (style == "long" ? 81 : 79) ||
            hair.Faces.Count != (style == "long" ? 144 : style == "bob" ? 140 : 130)) return face;

        // Both rings run from the right jaw across the forehead to the left jaw.
        int[] jaw = [0, 5, 13, 45, 3, 14, 46, 12, 7, 6];
        int[] seam = style == "pony" ? [67, 5, 13, 26, 54, 25, 24, 12, 7, 6] : [0, 5, 15, 51, 3, 16, 52, 14, 9, 6];
        static bool Facial(Mesh m, MeshFace f)
        {
            bool Front(int i) => m.Vertices[i].Position is { X: <= .330f, Z: >= .010f };
            return Front(f.A) && Front(f.B) && Front(f.C);
        }
        var vertices = new List<MeshVertex>();
        var uvs = new List<Vector2>();
        var triangles = new List<MeshFace>();
        var indices = new Dictionary<(bool, int), int>();
        int Corner(bool donorPart, int i)
        {
            if (indices.TryGetValue((donorPart, i), out var index)) return index;
            if (donorPart && Array.IndexOf(seam, i) is var slot && slot >= 0)
                return Corner(false, jaw[slot]);
            var mesh = donorPart ? hair : face;
            var vertex = mesh.Vertices[i];
            var uv = mesh.TextureCoordinates[i];
            if (donorPart && style is "bob" or "long" && uv.Y > .625f)
            {
                // Below the ears, the neck widens into both sides of the wrapped hair texture.
                var edge = MathF.Round(uv.X);
                uv = new(edge + (uv.X - edge) * .72f, .625f + (uv.Y - .625f) * .54f);
            }
            if (donorPart && style == "pony" && i == 0)
            {
                vertex = face.Vertices[0];
                uv = face.TextureCoordinates[0] - Vector2.UnitX;
            }
            indices[(donorPart, i)] = index = vertices.Count;
            vertices.Add(vertex);
            uvs.Add(uv);
            return index;
        }
        foreach (var mesh in new[] { face, hair })
        {
            bool fromHair = mesh == hair;
            foreach (var f in mesh.Faces)
                if (Facial(mesh, f) != fromHair)
                    triangles.Add(new(Corner(fromHair, f.A), Corner(fromHair, f.B), Corner(fromHair, f.C)));
        }
        return haircuts[(face, style)] = face with
        {
            Name = face.Name + "-" + style, Faces = triangles, Vertices = vertices,
            TextureCoordinates = uvs, Bindings = [face.Bindings[0] with { VertexCount = vertices.Count }]
        };
    }

    private readonly Dictionary<(Mesh, bool), Mesh> teenHeads = [];

    private Mesh TeenHead(Mesh source, bool female)
    {
        if (teenHeads.TryGetValue((source, female), out var cached)) return cached;
        Mesh child, adult;
        try
        {
            child = ReadMesh(skins, female ? "xskin-c006fc_nerd-HEAD-HEAD" : "xskin-c002mc_sht-HEAD-HEAD");
            adult = ReadMesh(skins, female ? "xskin-c001fa_mercedes-HEAD-HEAD" : "xskin-c003ma_romancrew-HEAD-HEAD");
        }
        catch (InvalidDataException) { return teenHeads[(source, female)] = source; }
        if (child.Vertices.Count == 0 || adult.Vertices.Count == 0) return source;

        // HEAD local axes are height, width and depth. Match landmarks across different triangulations.
        Vector3[] landmarks = [
            new(-.09f, .05f, .32f), new(-.09f, .11f, .19f), new(.08f, 0, .31f),
            new(.13f, .01f, .38f), new(.12f, .16f, .22f), new(.20f, .18f, .16f),
            new(.22f, .04f, .25f), new(.31f, 0, .26f), new(.29f, .15f, .20f)
        ];
        static Vector3 Nearest(Mesh mesh, Vector3 target) =>
            mesh.Vertices.MinBy(v => Vector3.DistanceSquared(v.Position, target)).Position;
        var pairs = landmarks.Select(p =>
        {
            var from = Nearest(child, p);
            var to = Nearest(adult, p);
            return (Point: from, Delta: to - from);
        }).ToArray();
        var scale = YouthSize(YouthStage.Teen);
        Vector3 Morph(Vector3 p)
        {
            var point = p with { Y = MathF.Abs(p.Y) };
            var delta = Vector3.Zero;
            var total = 0f;
            foreach (var pair in pairs)
            {
                var d = .004f + Vector3.DistanceSquared(point, pair.Point);
                var weight = 1f / (d * d);
                delta += pair.Delta * weight;
                total += weight;
            }
            delta /= total;
            delta.Y *= Math.Clamp(p.Y / .14f, -1, 1);
            var front = Math.Clamp((p.Z - .02f) / .14f, 0, 1);
            var adultPoint = p * new Vector3(1.09f, 1.07f, 1.05f);
            adultPoint = Vector3.Lerp(adultPoint, p + delta, front * front * (3 - 2 * front));
            return Vector3.Lerp(p, adultPoint, .65f) / scale;
        }

        MeshVertex Blend(MeshVertex v)
        {
            var p = Morph(v.Position);
            var dx = Morph(v.Position + .001f * Vector3.UnitX) - p;
            var dy = Morph(v.Position + .001f * Vector3.UnitY) - p;
            var dz = Morph(v.Position + .001f * Vector3.UnitZ) - p;
            var n = Vector3.Cross(dy, dz) * v.Normal.X + Vector3.Cross(dz, dx) * v.Normal.Y +
                    Vector3.Cross(dx, dy) * v.Normal.Z;
            return new(p, n.LengthSquared() > 0 ? Vector3.Normalize(n) : v.Normal);
        }

        return teenHeads[(source, female)] = source with
        {
            Name = source.Name + (female ? "-teen-f" : "-teen-m"),
            Vertices = source.Vertices.Select(Blend).ToArray()
        };
    }

    internal static Vector3 YouthSize(YouthStage stage) => stage switch
    {
        YouthStage.Toddler => new(.79f, .68f, .79f),
        YouthStage.Teen => new(1.14f, 1.16f, 1.14f),
        _ => Vector3.One
    };
}
