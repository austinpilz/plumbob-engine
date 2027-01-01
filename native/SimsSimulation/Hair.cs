using System.Numerics;
using System.Security.Cryptography;
using System.Text;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{
    internal sealed record HairPart(Mesh Mesh, bool[] Front, Vector3[] Ring, float[] Distance);
    internal sealed record HairOption(string Key, string Label, bool Child, HairPart Part, string File, string Appearance);
    private Dictionary<string, HairOption>? hairOptions;
    private readonly Dictionary<Mesh, HairPart?> hairParts = new(ReferenceEqualityComparer.Instance);

    internal HairPart? SplitHead(Mesh mesh)
    {
        if (hairParts.TryGetValue(mesh, out var cached)) return cached;
        if (mesh.Bones.Count != 1 || !mesh.Bones[0].Equals("HEAD", StringComparison.OrdinalIgnoreCase) ||
            mesh.Bindings.Count != 1 || mesh.Blends.Count != 0 || mesh.Vertices.Count != mesh.TextureCoordinates.Count ||
            mesh.Faces.Count is < 24 or > 12000 || mesh.Vertices.Count > 24000) return hairParts[mesh] = null;
        var points = mesh.Vertices.Select(v => Vector3.Round(v.Position * 100000f) / 100000f).ToArray();
        if (points.Any(p => !float.IsFinite(p.LengthSquared()) || p.LengthSquared() > 9) ||
            mesh.TextureCoordinates.Any(uv => !float.IsFinite(uv.LengthSquared())) ||
            mesh.Faces.Any(t => (uint)t.A >= points.Length || (uint)t.B >= points.Length || (uint)t.C >= points.Length))
            return hairParts[mesh] = null;

        var front = new bool[mesh.Faces.Count];
        var boundary = new HashSet<(Vector3 A, Vector3 B)>();
        var next = new Dictionary<Vector3, Vector3>();
        bool FindRing(float top, float depth, float width)
        {
            bool Inside(int i) => points[i].X <= top && points[i].Z >= depth && MathF.Abs(points[i].Y) < width;
            void Edge(Vector3 a, Vector3 b)
            {
                if (a != b && !boundary.Remove((b, a))) boundary.Add((a, b));
            }
            boundary.Clear();
            next.Clear();
            var count = 0;
            for (int i = 0; i < front.Length; i++)
            {
                var (a, b, c) = mesh.Faces[i];
                front[i] = Inside(a) && Inside(b) && Inside(c);
                if (!front[i]) continue;
                count++;
                Edge(points[a], points[b]);
                Edge(points[b], points[c]);
                Edge(points[c], points[a]);
            }
            if (count < 10 || front.Length - count < 14 || boundary.Count is < 5 or > 48) return false;
            foreach (var (a, b) in boundary)
                if (!next.TryAdd(a, b)) return false;
            var start = next.Keys.MinBy(p => Vector3.DistanceSquared(p, new(.32f, 0, .26f)));
            var point = start;
            for (var i = 0; i < next.Count; i++)
            {
                if (!next.TryGetValue(point, out point) || point == start && i + 1 != next.Count) return false;
            }
            if (point != start || next.Keys.Min(p => p.Y) > -.1f || next.Keys.Max(p => p.Y) < .1f ||
                next.Keys.Min(p => p.X) > .03f || next.Keys.Max(p => p.X) < .235f) return false;
            for (int i = 0; i < front.Length; i++)
            {
                if (front[i]) continue;
                var (a, b, c) = mesh.Faces[i];
                boundary.Remove((points[b], points[a]));
                boundary.Remove((points[c], points[b]));
                boundary.Remove((points[a], points[c]));
            }
            return boundary.Count == 0;
        }

        // A seam can have duplicated vertices wherever the artist unwrapped the bitmap.
        foreach (float width in new[] { .245f, .19f, .185f })
        foreach (float top in new[] { .33f, .31f, .36f, .38f, .34f, .32f, .405f, .43f, .29f, .45f, .26f })
        foreach (float depth in new[] { .01f, .035f, -.015f, .065f, .09f, .115f, -.04f, .14f, .16f, .18f, .20f })
        {
            if (!FindRing(top, depth, width)) continue;
            var ring = new Vector3[next.Count];
            var distance = new float[ring.Length + 1];
            var point = next.Keys.MinBy(p => Vector3.DistanceSquared(p, new(.32f, 0, .26f)));
            for (int i = 0; i < ring.Length; i++)
            {
                ring[i] = point;
                point = next[point];
                distance[i + 1] = distance[i] + Vector3.Distance(ring[i], point);
            }
            for (int i = 0; i < distance.Length; i++) distance[i] /= distance[^1];
            return hairParts[mesh] = new(mesh, front, ring, distance);
        }
        return hairParts[mesh] = null;
    }

    internal IReadOnlyDictionary<string, HairOption> HairOptions()
    {
        if (hairOptions != null) return hairOptions;
        var options = new Dictionary<string, HairOption>();
        var counts = new Dictionary<string, int>();
        animationPath ??= SimsEngine.Content.CharacterSearchPath.Animation(gameRoot, registry);
        static bool Human(string n) => n.Length >= 7 && n[0] == 'c' && n[4] is 'f' or 'm' &&
            n[5] is 'a' or 'c' && (n[6] == '_' || n.AsSpan(1, 3).IndexOfAnyExceptInRange('0', '9') < 0);
        var names = skins.Files.Concat(animationPath.Files).Select(f => f.Name.ToLowerInvariant())
            .Where(n => n.StartsWith("xskin-c", StringComparison.Ordinal) &&
                (n.EndsWith("-head-head.skn", StringComparison.Ordinal) || n.EndsWith("-head-head.bmf", StringComparison.Ordinal)))
            .Select(n => n[6..^14]).Where(Human).Distinct().Order(StringComparer.Ordinal)
            .Select(n => (Name: n, Path: skins, File: $"xskin-{n}-HEAD-HEAD"));
        var registered = appearances.Values.Select(a => (Name: a.Appearance.Name.ToLowerInvariant(), Source: a))
            .Where(a => Human(a.Name)).OrderBy(a => a.Name, StringComparer.Ordinal)
            .SelectMany(a => a.Source.Appearance.Bindings.Where(b => b.Mesh.Contains("HEAD-HEAD", StringComparison.OrdinalIgnoreCase))
                .Select(b => (a.Name, a.Source.Path, File: b.Mesh)));
        var seen = new HashSet<Mesh>(ReferenceEqualityComparer.Instance);
        foreach (var (name, path, file) in names.Concat(registered))
        {
            Mesh mesh;
            try { mesh = ReadMesh(path, file); }
            catch (Exception ex) when (ex is InvalidDataException or FormatException or OverflowException or EndOfStreamException) { continue; }
            if (!seen.Add(mesh) || SplitHead(mesh) is not { } part) continue;
            var child = name[5] == 'c';
            var label = name switch
            {
                "c007fc_round" => "Bob",
                "c001fc_amanda" => "Long Hair",
                "c008fc_pony" => "Ponytail",
                "c006fc_nerd" => "Pigtails",
                "c002mc_sht" => "Crew Cut",
                "c003mc_poofy" => "Curls",
                "c012mc_buzz" => "Buzz Cut",
                "c003ma_romancrew" => "Crew Cut",
                "c002fa_ponytail" => "Ponytail",
                "c003fa_longhair" => "Long Hair",
                "c001fa_mercedes" => "Bob",
                _ => ""
            };
            var key = name switch
            {
                "c007fc_round" => "bob", "c001fc_amanda" => "long", "c008fc_pony" => "pony",
                _ => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(name)), 0, 10)
            };
            if (label.Length == 0)
            {
                var length = -mesh.Vertices.Where(v => v.Position.Z < .02f).Select(v => v.Position.X).DefaultIfEmpty().Min();
                var group = length > .29f ? "Long" : length > .12f ? "Medium" : "Short";
                var bucket = group + name[5];
                var number = counts[bucket] = counts.GetValueOrDefault(bucket) + 1;
                var suffix = name[(name.IndexOf('_') + 1)..];
                var title = new string(suffix.Where(char.IsAsciiLetterOrDigit).Take(16).ToArray());
                label = $"{group}.../{(title.Length == 0 ? "Style" : char.ToUpperInvariant(title[0]) + title[1..])} {number}";
            }
            options.TryAdd(key, new(key, label, child, part, file, name));
        }
        return hairOptions = options;
    }

    private static readonly ResourceType HairstyleChunk = ResourceType.Parse("PBHR");

    internal static string? SavedHair(IffFile file) =>
        file.Find(HairstyleChunk, 1) is { Data.Length: > 0 and <= 32 } chunk ? Encoding.ASCII.GetString(chunk.Data.Span) : null;

    internal static IffFile SaveHair(IffFile file, string? style) => style != null
        ? file.WithAddedOrReplacedChunk(HairstyleChunk, 1, Encoding.ASCII.GetBytes(style))
        : file.Find(HairstyleChunk, 1) == null ? file : file.WithoutChunk(HairstyleChunk, 1);

    internal string? CheckHair(string age, string? style)
    {
        if (style == null) return null;
        if (age == "toddler" || !HairOptions().TryGetValue(style, out var option) || option.Child != (age == "child"))
            throw new ArgumentException("Selected hairstyle is unavailable for this Sim.");
        return style;
    }

    private string? DefaultHair(XPerson sim)
    {
        if (sim.TypeRecord is not { } type || registry.Find(unchecked((uint)type.Key)) is not { } entry ||
            SavedHair(entry.File) is not { } style || !HairOptions().TryGetValue(style, out var option)) return null;
        return option.Child == (sim.Youth != YouthStage.Teen && PersonAgeCategory.IsChild(sim)) ? style : null;
    }

    internal AppearanceChoice[] CreationHair(string age)
    {
        if (age == "toddler") return [];
        var styles = HairOptions().Values.Where(o => o.Child == (age == "child"))
            .OrderBy(o => o.Label.Contains('/')).ThenBy(o => o.Label, StringComparer.Ordinal)
            .Select(o => new AppearanceChoice(o.Key, o.Label.Replace(".../", " / "), o.Appearance));
        return [new("original", "Original"), .. styles];
    }

    internal IReadOnlyList<PluginMenuEntry> HairMenu(XPerson sim)
    {
        if (sim.Youth == YouthStage.Toddler || sim.SavedCharacter?.Parts is not { Count: >= 5 } parts) return [];
        var name = NormalizeAppearance(ResolveEffectiveParts(sim, parts).Head.Item1);
        if (!appearances.TryGetValue(name, out var source)) return [];
        var binding = source.Appearance.Bindings.FirstOrDefault(b => b.Mesh.Contains("HEAD-HEAD", StringComparison.OrdinalIgnoreCase));
        if (binding == null) return [];
        Mesh face;
        try { face = ReadMesh(source.Path, binding.Mesh); }
        catch (InvalidDataException) { return []; }
        if (SplitHead(face) == null) return [];
        var child = sim.Youth != YouthStage.Teen && PersonAgeCategory.IsChild(sim);
        var result = new List<PluginMenuEntry>();
        var current = sim.HairStyle ?? DefaultHair(sim);
        if (sim.HairStyle != null) result.Add(new("original", "Original"));
        foreach (var option in HairOptions().Values.OrderBy(o => o.Label.Contains('/')))
            if (option.Child == child && option.Part.Mesh != face && option.Key != current)
                result.Add(new(option.Key, option.Label));
        return result;
    }

    private readonly Dictionary<(Mesh, string), (Mesh Face, Mesh Hair)> styledHeads = [];
    private readonly Dictionary<(Mesh, string, string), TextureSource?> hairPaint = [];
    private ILookup<string, string>? hairBitmapNames;

    private TextureSource? HairPaint(HairOption option, TextureSource face, Mesh front, Mesh back)
    {
        var key = (front, option.Key, face.Sha1Hex);
        if (hairPaint.TryGetValue(key, out var saved)) return saved;
        var tone = SkinTones.FirstOrDefault(t => face.FileName.Split('_')[0].EndsWith(t, StringComparison.OrdinalIgnoreCase));
        if (tone == null || option.Appearance.Length < 7) return null;
        hairBitmapNames ??= textures.Files.Where(f => f.Extension.Equals(".bmp", StringComparison.OrdinalIgnoreCase))
            .Select(f => Path.GetFileNameWithoutExtension(f.Name))
            .Where(n => n.Length > 9 && n[9] == '_').ToLookup(n => n[..9], StringComparer.OrdinalIgnoreCase);
        var names = SkinTones.OrderBy(t => t != tone)
            .SelectMany(t => hairBitmapNames[option.Appearance[..6] + t]);
        var name = names.FirstOrDefault(n => n[9..].Equals(option.Appearance[6..], StringComparison.OrdinalIgnoreCase))
            ?? names.FirstOrDefault();
        if (name == null || face.Encoding != "bmp") return hairPaint[key] = null;
        try
        {
            var paint = ReadTexture(name);
            if (paint.Width > 512 || paint.Height > 512 || face.Width > 512 || face.Height > 512) return hairPaint[key] = null;
            return hairPaint[key] = TintHair(paint, face, front, back);
        }
        catch (InvalidDataException) { return hairPaint[key] = null; }
    }

    private static TextureSource TintHair(TextureSource paint, TextureSource face, Mesh front, Mesh back)
    {
        static Vector3 Color(byte[] pixels, int i) => new(pixels[i], pixels[i + 1], pixels[i + 2]);
        static Vector3 Sample(byte[] pixels, int width, int height, float y)
        {
            Vector3 sum = default;
            int count = 0;
            for (int row = (int)(height * y); row < height * (y + .06f); row++)
            for (int col = (int)(width * .42f); col < width * .58f; col++)
            {
                sum += Color(pixels, 4 * (row * width + col));
                count++;
            }
            return sum / count;
        }
        var (w, h, rgba) = BitmapCodec.Read(paint.Bytes);
        var (fw, fh, target) = BitmapCodec.Read(face.Bytes);
        var hair = Sample(rgba, w, h, .10f);
        var skin = Sample(rgba, w, h, .42f);
        var tint = Sample(target, fw, fh, .10f);
        var complexion = Sample(target, fw, fh, .42f);
        bool dye = Vector3.Distance(hair, skin) >= 30;
        static Vector3 Chroma(Vector3 color) => color / Math.Max(12, color.X + color.Y + color.Z);
        var skinChroma = Chroma(skin);
        var hairChroma = Chroma(hair);
        bool distinct = Vector3.Distance(skinChroma, hairChroma) > .12f;
        static float Luma(Vector3 rgb) => Vector3.Dot(rgb, new(.299f, .587f, .114f));
        float baseLight = Luma(hair);
        float targetLight = Luma(tint);
        float contrast = Math.Clamp((targetLight + 24) / (baseLight + 24), .6f, 1.45f);
        for (int i = 0; i < rgba.Length; i += 4)
        {
            var color = Color(rgba, i);
            float weight = Math.Clamp(.5f + (Vector3.Distance(color, skin) - Vector3.Distance(color, hair)) / 48, 0, 1);
            if (distinct)
            {
                var hue = Chroma(color);
                float affinity = Vector3.Distance(hue, skinChroma) - Vector3.Distance(hue, hairChroma);
                weight = Math.Clamp(.5f + affinity * 5, 0, 1);
            }
            var shaded = color + (complexion - skin) * Math.Clamp(color.Length() / Math.Max(1f, skin.Length()), 0, 1);
            float detail = (Luma(color) - baseLight) * contrast;
            var strand = tint + detail * Vector3.Lerp(tint / Math.Max(1, targetLight), Vector3.One, .52f);
            var dyed = dye ? Vector3.Lerp(shaded, strand, weight) : color;
            dyed = Vector3.Clamp(dyed, Vector3.Zero, new(255));
            rgba[i] = (byte)dyed.X;
            rgba[i + 1] = (byte)dyed.Y;
            rgba[i + 2] = (byte)dyed.Z;
        }
        BlendHairline(front, back, target, fw, fh, rgba, w, h);
        return new(rgba, Convert.ToHexString(SHA1.HashData(rgba), 0, 6), "rgba", w, h, paint.FileName + "-hair");
    }

    private static void BlendHairline(Mesh front, Mesh back, byte[] face, int fw, int fh, byte[] hair, int w, int h)
    {
        static IEnumerable<(int A, int B)> Edges(Mesh mesh)
        {
            foreach (var (a, b, c) in mesh.Faces)
            {
                yield return (a, b);
                yield return (b, c);
                yield return (c, a);
            }
        }
        var border = new Dictionary<(Vector3, Vector3), (Vector2, Vector2)>();
        foreach (var (a, b) in Edges(front))
        {
            var p = front.Vertices[a].Position;
            var q = front.Vertices[b].Position;
            if (!border.Remove((q, p))) border[(p, q)] = (front.TextureCoordinates[a], front.TextureCoordinates[b]);
        }
        Vector3 Sample(Vector2 uv)
        {
            float x = Math.Clamp(uv.X * fw - .5f, 0, fw - 1);
            float y = Math.Clamp(uv.Y * fh - .5f, 0, fh - 1);
            Vector3 Read(int col, int row)
            {
                int i = 4 * (Math.Min(fh - 1, row) * fw + Math.Min(fw - 1, col));
                return new(face[i], face[i + 1], face[i + 2]);
            }
            Vector3 Row(int row) => Vector3.Lerp(Read((int)x, row), Read((int)x + 1, row), x - (int)x);
            return Vector3.Lerp(Row((int)y), Row((int)y + 1), y - (int)y);
        }

        // Match the two UV layouts along the shared 3D edges, then feather outward on the scalp only.
        var weights = new float[w * h];
        var colors = new Vector4[w * h];
        foreach (var (a, b) in Edges(back))
        {
            if (!border.TryGetValue((back.Vertices[b].Position, back.Vertices[a].Position), out var edge)) continue;
            var u = back.TextureCoordinates[a];
            var v = back.TextureCoordinates[b];
            if (MathF.Abs(u.X - v.X) > .5f || MathF.Abs(edge.Item1.X - edge.Item2.X) > .5f) continue;
            var shift = TextureShift(u, v, v);
            u += shift;
            v += shift;
            var offset = TextureShift(edge.Item1, edge.Item2, edge.Item2);
            var delta = v - u;
            float length = delta.LengthSquared();
            if (length < 1e-10f) continue;
            const float radius = .075f;
            int left = Math.Max(0, (int)((Math.Min(u.X, v.X) - radius) * w));
            int right = Math.Min(w - 1, (int)((Math.Max(u.X, v.X) + radius) * w));
            int top = Math.Max(0, (int)((Math.Min(u.Y, v.Y) - radius) * h));
            int bottom = Math.Min(h - 1, (int)((Math.Max(u.Y, v.Y) + radius) * h));
            for (int y = top; y <= bottom; y++)
            for (int x = left; x <= right; x++)
            {
                var point = new Vector2((x + .5f) / w, (y + .5f) / h);
                float t = Math.Clamp(Vector2.Dot(point - u, delta) / length, 0, 1);
                var outward = point - (u + delta * t);
                float d = outward.Length() / radius;
                int index = y * w + x;
                if (d >= 1) continue;
                float weight = 1 - d * d * (3 - 2 * d);
                weights[index] = Math.Max(weights[index], weight);
                var uv = Vector2.Lerp(edge.Item2, edge.Item1, t) + offset;
                var skin = Sample(uv + outward);
                var forehead = Sample(new Vector2(Math.Clamp(uv.X, .375f, .625f), .42f));
                float brow = Math.Clamp((.56f - uv.Y) * 18, 0, 1) * Math.Clamp((.245f - MathF.Abs(uv.X - .5f)) * 20, 0, 1);
                skin = Vector3.Lerp(skin, forehead, brow * Math.Clamp((d - .12f) * 3.5f, 0, 1));
                float influence = weight / (.004f + d * d);
                colors[index] += new Vector4(skin, 1) * influence;
            }
        }
        for (int index = 0; index < weights.Length; index++)
        {
            if (colors[index].W <= 0) continue;
            for (int c = 0; c < 3; c++)
            {
                int i = index * 4 + c;
                hair[i] = (byte)MathF.Round(float.Lerp(hair[i], colors[index][c] / colors[index].W, weights[index]));
            }
        }
    }

    private void ApplyHair(List<(Binding Binding, Mesh Mesh, TextureSource Texture)> bindings, string style)
    {
        if (!HairOptions().TryGetValue(style, out var option)) return;
        int index = bindings.FindIndex(b => b.Binding.Mesh.Contains("HEAD-HEAD", StringComparison.OrdinalIgnoreCase));
        if (index < 0) return;
        var (binding, face, texture) = bindings[index];
        var cut = Haircut(face, style);
        if (cut == face) return;
        bindings[index] = (binding, cut, texture);
        bindings.RemoveAll(b => b.Binding.Mesh.Contains("-HEAD-HAT", StringComparison.OrdinalIgnoreCase));
        if (!appearances.TryGetValue(option.Appearance, out var source)) return;
        foreach (var hat in source.Appearance.Bindings.Where(b => b.Mesh.Contains("-HEAD-HAT", StringComparison.OrdinalIgnoreCase)))
        {
            try
            {
                var mesh = ReadMesh(source.Path, hat.Mesh);
                bindings.Add((hat, mesh, ReadTexture(mesh.Texture)));
            }
            catch (InvalidDataException) { }
        }
        if (!styledHeads.TryGetValue((face, style), out var pieces))
        {
            var joined = JoinHair(SplitHead(face)!, option.Part, out int split);
            pieces = (joined with { Faces = joined.Faces.Take(split).ToArray() },
                joined with { Name = joined.Name + "-hair", Faces = joined.Faces.Skip(split).ToArray() });
            styledHeads[(face, style)] = pieces;
        }
        TextureSource? paint;
        if (option.Appearance is "c202ma_oldgypsyman" or "c203fa_suffragette" or "c207ma_oldtraveler")
        {
            try { paint = ReadTexture(option.Appearance.Insert(6, "med")); }
            catch (InvalidDataException) { return; }
        }
        else
        {
            if (style is "bob" or "long" or "pony" && face.Name.Equals("xskin-c006fc_nerd-HEAD-HEAD", StringComparison.OrdinalIgnoreCase)) return;
            paint = HairPaint(option, texture, pieces.Face, pieces.Hair);
            if (paint == null) return;
        }
        int head = bindings.FindIndex(b => b.Binding == binding);
        bindings[head] = (binding, pieces.Face, texture);
        bindings.Add((binding with { Mesh = pieces.Hair.Name }, pieces.Hair, paint));
    }

    private Mesh Haircut(Mesh face, string key)
    {
        if (!face.Name.Contains("HEAD-HEAD", StringComparison.OrdinalIgnoreCase)) return face;
        if (haircuts.TryGetValue((face, key), out var cached)) return cached;
        if (!HairOptions().TryGetValue(key, out var option) || SplitHead(face) is not { } part ||
            face == option.Part.Mesh) return face;
        if (key is "bob" or "long" or "pony" && face.Name.Equals("xskin-c006fc_nerd-HEAD-HEAD", StringComparison.OrdinalIgnoreCase) &&
            FittedHaircut(face, key) is { } fitted && fitted != face) return fitted;
        return haircuts[(face, key)] = JoinHair(part, option.Part);
    }

    internal static Mesh JoinHair(HairPart face, HairPart hair) => JoinHair(face, hair, out _, false);

    internal static Mesh JoinHair(HairPart face, HairPart hair, out int split, bool keepTexture = true)
    {
        var vertices = new List<MeshVertex>();
        var uvs = new List<Vector2>();
        var triangles = new List<MeshFace>();
        static Vector3 Position(HairPart part, float distance)
        {
            var edge = Math.Max(0, Array.FindLastIndex(part.Distance, value => value <= distance));
            if (edge >= part.Ring.Length) return part.Ring[0];
            float t = (distance - part.Distance[edge]) / (part.Distance[edge + 1] - part.Distance[edge]);
            return Vector3.Lerp(part.Ring[edge], part.Ring[(edge + 1) % part.Ring.Length], t);
        }

        // A forehead midpoint may lie inside an edge rather than at a vertex.
        static float Forehead(HairPart part)
        {
            float best = float.MaxValue, center = 0;
            for (int i = 0; i < part.Ring.Length; i++)
            {
                var a = part.Ring[i];
                var b = part.Ring[(i + 1) % part.Ring.Length];
                if (a.Y * b.Y > 0 || a.Y == b.Y) continue;
                float t = a.Y / (a.Y - b.Y);
                float score = Vector3.DistanceSquared(Vector3.Lerp(a, b, t), new(.32f, 0, .26f));
                if (score >= best) continue;
                best = score;
                center = float.Lerp(part.Distance[i], part.Distance[i + 1], t);
            }
            return center;
        }
        float shift = Forehead(face) - Forehead(hair);
        static float Wrap(float distance) => distance - MathF.Floor(distance);
        var hairDistances = hair.Distance.Take(hair.Ring.Length).Select(d => Wrap(d + shift)).ToArray();
        var hairPoints = hairDistances.Select(d => Position(face, d)).ToArray();

        // Subdivide both rims at the union of their arc lengths. The face sets every shared position.
        void AddPart(HairPart part, HairPart other, bool front)
        {
            var samples = Enumerable.Range(0, other.Ring.Length).Select(i => front
                ? (Distance: hairDistances[i], Point: hairPoints[i])
                : (Distance: Wrap(face.Distance[i] - shift), Point: face.Ring[i])).OrderBy(s => s.Distance).ToArray();
            if (!front) Array.Reverse(samples);
            var mapped = new Dictionary<int, int>();
            var rim = part.Ring.Select((p, i) => (p, i)).ToDictionary(pair => pair.p, pair => pair.i);
            var mesh = part.Mesh;
            int Add(Vector3 position, Vector3 normal, Vector2 uv)
            {
                vertices.Add(new(position, normal));
                uvs.Add(uv);
                return vertices.Count - 1;
            }
            int Rim(int i) => rim.GetValueOrDefault(Vector3.Round(mesh.Vertices[i].Position * 100000f) / 100000f, -1);
            int Corner(int i)
            {
                if (mapped.TryGetValue(i, out var index)) return index;
                var (point, normal) = mesh.Vertices[i];
                var uv = mesh.TextureCoordinates[i];
                int slot = Rim(i);
                if (slot >= 0) point = front ? face.Ring[slot] : hairPoints[slot];
                if (!front && !keepTexture)
                {
                    // The fringe spans the top of the bitmap. Only the temples extend below it, above the ribbon slots.
                    float u = 1 - MathF.Abs(MathF.IEEERemainder(uv.X - 1, 2));
                    float side = Math.Clamp((MathF.Abs(u - .5f) - .21f) / .16f, 0, 1);
                    float v = uv.Y < 0 ? uv.Y - MathF.Floor(uv.Y) : uv.Y;
                    float depth = slot >= 0 ? .43f : .23f + side * .22f;
                    uv = new(.012f + .976f * u, .02f + Math.Clamp(v * (slot >= 0 ? .94f : .78f), 0, depth));
                }
                return mapped[i] = Add(point, normal, uv);
            }
            var polygon = new List<int>();
            void Edge(int a, int b)
            {
                var ia = Corner(a);
                polygon.Add(ia);
                int start = Rim(a), end = Rim(b);
                if (start < 0 || end < 0) return;
                int edge = front ? start : end;
                if ((edge + 1) % part.Ring.Length != (front ? end : start)) return;
                float lo = part.Distance[edge], hi = part.Distance[edge + 1];
                var ib = Corner(b);
                foreach (var (distance, position) in samples)
                {
                    if (distance <= lo || distance >= hi) continue;
                    float t = front ? (distance - lo) / (hi - lo) : (hi - distance) / (hi - lo);
                    polygon.Add(Add(position, Vector3.Lerp(vertices[ia].Normal, vertices[ib].Normal, t),
                        Vector2.Lerp(uvs[ia], uvs[ib], t)));
                }
            }
            for (int i = 0; i < mesh.Faces.Count; i++)
            {
                if (part.Front[i] != front) continue;
                var (a, b, c) = mesh.Faces[i];
                polygon.Clear();
                Edge(a, b);
                Edge(b, c);
                Edge(c, a);
                if (polygon.Count == 3)
                {
                    triangles.Add(new(polygon[0], polygon[1], polygon[2]));
                    continue;
                }
                var x = vertices[Corner(a)];
                var y = vertices[Corner(b)];
                var z = vertices[Corner(c)];
                int center = Add((x.Position + y.Position + z.Position) / 3, (x.Normal + y.Normal + z.Normal) / 3,
                    (uvs[Corner(a)] + uvs[Corner(b)] + uvs[Corner(c)]) / 3);
                for (int j = 0; j < polygon.Count; j++)
                    triangles.Add(new(center, polygon[j], polygon[(j + 1) % polygon.Count]));
            }
        }
        AddPart(face, hair, true);
        split = triangles.Count;
        int hairStart = vertices.Count;
        AddPart(hair, face, false);
        var normals = new Dictionary<Vector3, Vector3>();
        for (int i = 0; i < hairStart; i++) normals[vertices[i].Position] = vertices[i].Normal;
        for (int i = hairStart; i < vertices.Count; i++)
            if (normals.TryGetValue(vertices[i].Position, out var normal))
                vertices[i] = vertices[i] with { Normal = normal };
        return face.Mesh with
        {
            Name = face.Mesh.Name + "-" + hair.Mesh.Name, Vertices = vertices, TextureCoordinates = uvs,
            Faces = triangles, Bindings = [new(0, 0, vertices.Count, -1, 0)]
        };
    }
}
