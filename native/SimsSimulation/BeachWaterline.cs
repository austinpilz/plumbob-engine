using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using Vertex = SimsSimulation.SceneExporter.Vertex;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{
    private struct SandStep
    {
        public Vector3 Toe, Adjustment;
        public Vector3? Heel;
        public float Heading, Twist;
        public int PlantTime;
        public bool Loaded;
    }

    private void HoldPlantedFeet(XPerson actor, Skeleton rig, BonePose[] bones, Matrix4x4 root, float heading, float alpha)
    {
        if (!Matrix4x4.Invert(root, out var inverse)) return;
        var index = GetSkeletonInfo(rig).IndexByNameIgnoreCase;
        var state = StateFor(actor);
        int now = actor.AnimatorMilliseconds + (int)(alpha * 42);
        float size = actor.AnimatorBodyScale * YouthSize(actor.Youth).Y * (PersonAgeCategory.IsChild(actor) ? .78f : 1);
        float adjustment = 0;
        var left = Plant(ref state.LeftShoe, "L_FOOT", "L_TOE0", "L_TOE01", "L_TOE02");
        var right = Plant(ref state.RightShoe, "R_FOOT", "R_TOE0", "R_TOE01", "R_TOE02");
        if (adjustment > .00001f) PlantFeet(rig, bones, left, right, Math.Min(1, adjustment * 40));

        Shoe Plant(ref SandStep step, string foot, string ball, string joint, string end)
        {
            var ankle = bones[index[foot]].WorldTranslation;
            var toe = Vector3.Transform(bones[index[end]].WorldTranslation, root);
            int elapsed = now - step.PlantTime;
            if (elapsed is < -42 or > 165) step = default;
            float rise = Vector3.TransformNormal(ankle, root).Y / size;
            var loaded = toe.Y - root.M42 < .016f * size && rise < (step.Loaded ? .175f : .127f);
            if (loaded)
            {
                if (!step.Loaded || Vector2.Distance(new(step.Toe.X, step.Toe.Z), new(toe.X, toe.Z)) > .52f)
                    step = new() { Toe = toe, Heading = heading };
                step.PlantTime = now;
                var heel = Vector3.Transform(ankle, root) - toe;
                step.Twist = AvatarDirection.ShortestDelta(heading, step.Heading) * (MathF.PI / 4);
                var offset = step.Toe - toe + Vector3.Transform(heel, Quaternion.CreateFromAxisAngle(Vector3.UnitY, step.Twist)) - heel;
                step.Adjustment = offset with { Y = 0 };
            }
            if (elapsed >= 0 || loaded) step.Loaded = loaded;
            float weight = loaded ? 1 : 1 - Ease(elapsed / 165f);
            adjustment = Math.Max(adjustment, step.Adjustment.LengthSquared() * weight);
            var goal = ankle + Vector3.TransformNormal(step.Adjustment * weight, inverse);
            var turn = Quaternion.CreateFromAxisAngle(Vector3.UnitY, step.Twist * weight);
            return new(goal, turn * bones[index[foot]].WorldRotation, bones[index[ball]].LocalRotation,
                bones[index[joint]].LocalRotation);
        }
    }

    [ThreadStatic]
    private static float[]? s_surfaceHeights;

    private static float[] SurfaceHeights(int count)
    {
        if (s_surfaceHeights == null || s_surfaceHeights.Length < count)
            s_surfaceHeights = new float[Math.Max(count, 256)];
        return s_surfaceHeights;
    }

    private static Vertex[] AboveWater(Vertex[] mesh, int[] indices, float[] heights, SceneExporter.VertexArena? arena)
    {
        int count = 0;
        bool submerged = false;
        for (int i = 0; i < indices.Length; i += 3)
        {
            var n = (heights[indices[i]] >= 0 ? 1 : 0) + (heights[indices[i + 1]] >= 0 ? 1 : 0) +
                (heights[indices[i + 2]] >= 0 ? 1 : 0);
            submerged |= n < 3;
            count += n switch { 0 => 0, 2 => 6, _ => 3 };
        }
        if (!submerged) return mesh;
        if (count == 0) return [];
        var result = arena?.Rent(count) ?? new Vertex[count];
        int output = 0;
        Span<Vertex> polygon = stackalloc Vertex[4];
        for (int i = 0; i < indices.Length; i += 3)
        {
            int length = 0;
            int last = i + 2;
            for (int j = i; j < i + 3; j++)
            {
                float a = heights[indices[last]], b = heights[indices[j]];
                if ((a >= 0) != (b >= 0))
                    polygon[length++] = Intersect(mesh[last], mesh[j], a / (a - b));
                if (b >= 0) polygon[length++] = mesh[j];
                last = j;
            }
            for (int j = 2; j < length; j++)
            {
                result[output++] = polygon[0];
                result[output++] = polygon[j - 1];
                result[output++] = polygon[j];
            }
        }
        return result;
    }

    private static Vertex Intersect(Vertex a, Vertex b, float t) =>
        new(float.Lerp(a.X, b.X, t), float.Lerp(a.Y, b.Y, t), float.Lerp(a.Z, b.Z, t),
            float.Lerp(a.U, b.U, t), float.Lerp(a.V, b.V, t),
            float.Lerp(a.Nx, b.Nx, t), float.Lerp(a.Ny, b.Ny, t), float.Lerp(a.Nz, b.Nz, t));

    private static void SkimWater(XPerson person, BeachSwim swim, Skeleton skeleton, BonePose[] pose,
        AvatarAnimationPlayback pause, float alpha)
    {
        float t = SocialGestures.SampleFrame(pause, alpha) / pause.Clip.FrameCount;
        float reach = Between(t, .08f, .90f, .24f);
        float bend = Between(t, .04f, .89f, .28f);
        float sweep = Ease((t - .31f) / .31f);
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        Tilt("SPINE", .84f * bend, -.22f * bend, (.13f - .19f * sweep) * bend);
        Tilt("HEAD", .17f * Between(t, 0, .98f, .22f), 0, (.2f - .25f * sweep) * bend);
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        float depth = swim.Sample(person, alpha).Depth;
        float size = PersonAgeCategory.IsChild(person) ? .78f : 1;
        var target = new Vector3(.43f - .34f * sweep, 0, .39f + .12f * MathF.Sin(MathF.PI * sweep)) * size;
        target.Y = depth - .012f * size + .18f * Ease((t - .58f) / .15f);
        ReachPalm(skeleton, pose, false, target * 3, reach, .5f);
        ReachPalm(skeleton, pose, true, new Vector3(-.59f, .93f, .01f) * (size * 3), bend, .5f);
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        void Tilt(string name, float pitch, float roll, float yaw)
        {
            if (!index.TryGetValue(name, out int bone) || !index.TryGetValue(pose[bone].Parent, out int parent)) return;
            var rotation = Quaternion.CreateFromYawPitchRoll(yaw, pitch, roll) * pose[bone].WorldRotation;
            pose[bone] = pose[bone] with { LocalRotation = Quaternion.Conjugate(rotation) * pose[parent].WorldRotation };
        }
    }
}
