using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{
    private float WaistDepth(XPerson person, Skeleton skeleton)
    {
        if ((person.PresentationCharacter ?? person.SavedCharacter) is not { Parts.Count: >= 5 } character) return 0;
        var body = ResolveEffectiveParts(person, character.Parts).Body;
        if (!appearances.TryGetValue(NormalizeAppearance(body.Item1), out var outfit)) return 0;
        foreach (var binding in outfit.Appearance.Bindings)
        {
            var mesh = ReadMesh(outfit.Path, binding.Mesh);
            var layout = GetMeshLayout(mesh);
            var bones = layout.ResolveSkeleton(mesh, skeleton);
            if (bones.WaistDepth is { } depth) return depth;
            if (bones.BoneIndices is not { } map || !mesh.Bones.Any(Torso)) continue;
            var rest = Pose.BindPose(skeleton);
            var front = 0f;
            for (var i = 0; i < layout.BoneForVertex.Length; i++)
            {
                var bone = rest[map[layout.BoneForVertex[i]]];
                if (!Torso(bone.Name)) continue;
                var point = bone.WorldTranslation + Vector3.Transform(mesh.Vertices[i].Position, Pose.BoneMatrixRotation(bone.WorldRotation));
                if (Math.Abs(point.X) < .28f && point.Y is > 3.12f and < 3.58f)
                    front = Math.Max(front, point.Z);
            }
            bones.WaistDepth = front;
            return front;
        }
        return 0;
    }

    private void MaternityReach(XPerson person, Skeleton skeleton, BonePose[] pose, AvatarAnimationPlayback scene, float alpha)
    {
        var name = scene.Clip.Name;
        var reaching = name.StartsWith("a2a-hugger-tent+belly-rub", StringComparison.Ordinal);
        if (!reaching && !name.StartsWith("a2o-standing-loop+pregnancy-", StringComparison.Ordinal) &&
            !name.StartsWith("a2a-huggee-tent+belly-", StringComparison.Ordinal)) return;
        var mother = reaching ? PairedAnimation.PartnerOf(person) : person;
        if (mother == null || scene.Clip.FrameCount <= 0) return;
        var extra = Math.Clamp(WaistDepth(mother, skeleton) - .225f, 0, .22f);
        if (extra < .02f) return;
        var frame = SocialGestures.SampleFrame(scene, alpha);
        var ramp = Math.Clamp(Math.Min(frame, scene.Clip.FrameCount - frame) / 14, 0, 1);
        var amount = extra * ramp * ramp * (3 - 2 * ramp);
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var hips = pose[index["PELVIS"]].WorldTranslation;
        Reach("R_ARM1", "R_ARM2", "R_HAND", "R_FINGER0");
        if (!reaching) Reach("L_ARM1", "L_ARM2", "L_HAND", "L_FINGER0");
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        void Reach(string arm, string forearm, string hand, string finger)
        {
            var upper = index[arm];
            var wrist = pose[index[hand]].WorldTranslation;
            Vector3 offset;
            if (reaching) offset = -Vector3.UnitZ * Math.Clamp((wrist.Z - .7f) * 1.25f, 0, 1);
            else
            {
                var palm = Vector3.Lerp(wrist, pose[index[finger]].WorldTranslation, .65f) - hips;
                var normal = new Vector3(palm.X * .8f, (palm.Y - .35f) * .35f, palm.Z - .1f);
                var weight = Math.Clamp((1.2f - (wrist.Y - hips.Y)) * 3, 0, 1);
                offset = normal / Math.Max(.15f, normal.Length()) * weight * Math.Clamp(.8f + palm.Z, .55f, 1.12f);
            }
            if (offset == Vector3.Zero) return;
            var rotation = pose[index[hand]].WorldRotation;
            var goal = wrist + offset * amount;
            if (!reaching) LeanIntoReach(skeleton, pose, upper, index[forearm], index[hand], goal, pose[upper].Parent);
            AimLimb(pose, index[pose[upper].Parent], upper, index[forearm], index[hand], goal, 1, Vector3.Zero,
                rotation * Quaternion.Conjugate(pose[index[hand]].WorldRotation));
        }
    }

    private void MaternityArms(XPerson person, Skeleton skeleton, BonePose[] pose)
    {
        var playback = person.AnimationPlayback;
        if (person.CarryAnimationPlayback != null || person.ToddlerCarry != null || playback == null ||
            !(playback.Clip.Name.StartsWith("a2o-idle-", StringComparison.Ordinal) ||
              person.LastAnimationPlayback?.Clip.Name.StartsWith("a2o-idle-", StringComparison.Ordinal) == true)) return;
        var size = MaternitySize(person);
        if (size <= 0) return;
        var extra = Math.Clamp(WaistDepth(person, skeleton) - .225f, 0, .22f);
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var across = pose[index["R_LEG"]].WorldTranslation - pose[index["L_LEG"]].WorldTranslation;
        var facing = Quaternion.CreateFromAxisAngle(Vector3.UnitY, MathF.Atan2(-across.Z, across.X));
        var centre = pose[index["PELVIS"]].WorldTranslation + Vector3.Transform(new Vector3(0, .36f, .29f), facing);
        var adjusted = Clear(index["R_ARM1"], index["R_ARM2"], index["R_HAND"], 1);
        adjusted |= Clear(index["L_ARM1"], index["L_ARM2"], index["L_HAND"], -1);
        if (adjusted) Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        bool Clear(int upper, int lower, int wrist, int sign)
        {
            var elbow = pose[lower].WorldTranslation;
            var hand = pose[wrist].WorldTranslation;
            var arm = hand - elbow;
            var t = Math.Clamp(Vector3.Dot(centre - elbow, arm) / arm.LengthSquared(), 0, 1);
            var nearest = elbow + arm * t - centre;
            var distance = nearest.Length();
            var gap = .49f + .34f * size + extra * .8f - distance;
            if (gap <= 0 || distance < .001f) return false;
            var push = nearest * (gap / distance);
            var forward = Vector3.Transform(Vector3.UnitZ, facing);
            push += forward * (extra * Math.Clamp(gap * 5, 0, 1) * Math.Clamp((hand.Y - centre.Y) * 2, 0, 1));
            return AimLimb(pose, index[pose[upper].Parent], upper, lower, wrist, hand + push * 1.18f, 1,
                push * 3 + Vector3.Transform(Vector3.UnitX, facing) * (sign * gap * 1.8f));
        }
    }

    private static void StairApproach(XPerson person, Skeleton skeleton, BonePose[] pose, float alpha)
    {
        if (person.MaternityMotion.Landing > 0)
            SpiralLanding(skeleton, pose, 1 - (person.MaternityMotion.Landing - alpha) / MaternityMotion.LandingTicks);
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var ankle = Math.Min(pose[index["L_FOOT"]].WorldTranslation.Y, pose[index["R_FOOT"]].WorldTranslation.Y);
        var lift = .24f - 3 * EntityTransform.StoryHeight - ankle;
        if (lift <= 0) return;
        var hips = index["PELVIS"];
        var parent = pose[index[pose[hips].Parent]];
        pose[hips] = pose[hips] with
        {
            LocalTranslation = pose[hips].LocalTranslation + Vector3.Transform(Vector3.UnitY * lift, Quaternion.Conjugate(parent.WorldRotation))
        };
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);
    }

    private static void SpiralLanding(Skeleton skeleton, BonePose[] pose, float t)
    {
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var hips = index["PELVIS"];
        var parent = index[pose[hips].Parent];
        var left = pose[index["L_FOOT"]];
        var right = pose[index["R_FOOT"]];
        var phase = t * MathF.PI * 3;
        var transfer = MathF.Sin(phase);
        var first = Step(t * 3);
        var second = Step(t * 3 - 1);
        var third = Step(t * 3 - 2);
        var rise = (9 - 3 * EntityTransform.StoryHeight) * (1 - third);
        var shift = new Vector3(-.085f * transfer, rise - .14f * (1 - transfer * transfer) * MathF.Sin(t * MathF.PI),
            -3 * (1 - t + .082f * MathF.Sin(2 * MathF.PI * t)));
        pose[hips] = pose[hips] with
        {
            LocalTranslation = pose[hips].LocalTranslation + Vector3.Transform(shift, Quaternion.Conjugate(pose[parent].WorldRotation))
        };
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);
        Foot("L_LEG", "L_LEG1", "L_FOOT", left, -3 * (1 - second), .29f * Lift(second), -1);
        Foot("R_LEG", "R_LEG1", "R_FOOT", right, -3.08f + first * 1.5f + third * 1.58f,
            .22f * (Lift(first) + Lift(third)) - .14f * (1 - third), 1);
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        static float Step(float u)
        {
            u = Math.Clamp(u, 0, 1);
            return u * u * (3 - 2 * u);
        }
        static float Lift(float u) => 4 * u * (1 - u);
        void Foot(string thigh, string shin, string ankle, BonePose foot, float offset, float lift, int sign)
        {
            AimLimb(pose, hips, index[thigh], index[shin], index[ankle],
                foot.WorldTranslation + new Vector3(0, lift + rise, offset), 1, new(sign * .15f, 0, .9f));
        }
    }

    private static void MaternityGait(XPerson person, Skeleton skeleton, BonePose[] pose)
    {
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        if (!index.TryGetValue("PELVIS", out var hips) || !index.TryGetValue(pose[hips].Parent, out var parent) ||
            !index.TryGetValue("L_FOOT", out var left) || !index.TryGetValue("R_FOOT", out var right)) return;
        var (a, walking, turn, steps) = person.MaternityMotion;
        var ease = a * a * (3 - 2 * a);
        var weight = ease * (person.MaternityStage == 2 ? .64f : 1);
        var stairs = Math.Abs(steps);
        var upStep = Math.Max(0, steps);
        var downStep = Math.Max(0, -steps);
        var l = pose[left];
        var r = pose[right];
        var across = pose[index["R_LEG"]].WorldTranslation - pose[index["L_LEG"]].WorldTranslation;
        var facing = Quaternion.CreateFromAxisAngle(Vector3.UnitY, MathF.Atan2(-across.Z, across.X));
        Vector3 Local(Vector3 delta) => Vector3.Transform(delta, Quaternion.Conjugate(facing));
        Vector3 World(Vector3 delta) => Vector3.Transform(delta, facing);
        var stride = Local(l.WorldTranslation - r.WorldTranslation);
        var side = Math.Clamp(stride.Y * (4.5f - stairs * 2.8f) - stride.Z * .12f, -1, 1);
        var shift = World(new(.076f * side + turn * .045f, -.054f - .04f * Math.Abs(turn), .05f - downStep * .045f)) * weight;
        pose[hips] = pose[hips] with
        {
            LocalTranslation = pose[hips].LocalTranslation + Vector3.Transform(shift, Quaternion.Conjugate(pose[parent].WorldRotation))
        };
        Bend(hips, -.05f, .05f * side);
        Bend(index["SPINE"], -.10f - .066f * walking + .075f * upStep, -.085f * side - turn * .038f);
        Bend(index["SPINE2"], .03f, .014f * side, turn * .095f);
        Bend(index["NECK"], .107f + .06f * walking + .12f * upStep + .27f * downStep, .018f * side, turn * .13f);
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        Foot(l, left, index["L_LEG"], index["L_LEG1"], -1);
        Foot(r, right, index["R_LEG"], index["R_LEG1"], 1);
        var hand = pose[index["L_HAND"]];
        var back = pose[hips].WorldTranslation + World(new(-.44f, .39f, -.24f));
        var brace = Vector3.Lerp(hand.WorldTranslation, back, ease);
        brace -= World(Vector3.UnitX) * (.15f * MathF.Sin(ease * MathF.PI));
        var fingers = Vector3.Normalize(new Vector3(.64f, -.65f, -.41f));
        var palm = Vector3.Normalize(Vector3.Cross(fingers, Vector3.UnitY));
        var up = Vector3.Cross(palm, fingers);
        var orientation = Quaternion.CreateFromRotationMatrix(new(fingers.X, fingers.Y, fingers.Z, 0,
            up.X, up.Y, up.Z, 0, palm.X, palm.Y, palm.Z, 0, 0, 0, 0, 1));
        var support = Quaternion.Slerp(hand.WorldRotation, facing * orientation, ease) * Quaternion.Conjugate(hand.WorldRotation);
        Arm("L_ARM1", "L_ARM2", "L_HAND", brace, World(new(-2, -.2f, -1.6f)) * ease, support);
        var swing = Local(pose[index["R_HAND"]].WorldTranslation - pose[hips].WorldTranslation);
        swing.X += (.10f + .16f * downStep + .10f * Math.Abs(turn)) * weight;
        swing.Y += (.45f * stairs + .16f * Math.Abs(turn)) * weight;
        swing.Z = float.Lerp(swing.Z, .11f + stride.Z * .14f + stairs * .52f - turn * .26f, weight * .65f);
        var clearance = .58f + .12f * weight + .09f * Math.Clamp(swing.Z, 0, .6f);
        swing.X += Math.Max(0, clearance - swing.X) * ease;
        Arm("R_ARM1", "R_ARM2", "R_HAND", pose[hips].WorldTranslation + World(swing), World(new(.5f, 0, -.55f)) * weight);
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        void Bend(int bone, float pitch, float roll, float yaw = 0)
        {
            var rotation = facing * Quaternion.CreateFromYawPitchRoll(yaw * weight, pitch * weight, roll * weight) * Quaternion.Conjugate(facing);
            pose[bone] = pose[bone] with
            {
                LocalRotation = Quaternion.Conjugate(rotation * pose[bone].WorldRotation) * pose[index[pose[bone].Parent]].WorldRotation
            };
        }

        void Foot(BonePose planted, int foot, int thigh, int shin, int sign)
        {
            var target = planted.WorldTranslation + World(new(sign * .118f * weight * walking, 0, 0));
            AimLimb(pose, hips, thigh, shin, foot, target, 1, World(new(sign * .18f, 0, .35f)) * weight,
                planted.WorldRotation * Quaternion.Conjugate(pose[foot].WorldRotation));
        }

        void Arm(string arm, string forearm, string handName, Vector3 target, Vector3 pole, Quaternion? turn = null)
        {
            var upper = index[arm];
            AimLimb(pose, index[pose[upper].Parent], upper, index[forearm], index[handName], target, 1, pole, turn);
        }
    }

    private static float MaternitySize(XPerson person, float alpha = 1)
    {
        static float Size(int stage) => stage switch { 2 => 0.53f, 3 => 1f, _ => 0f };
        var current = Size(person.MaternityStage);
        if (person.CurrentActionRecord is { ActionTree: 4106, Owner: { } bed } && bed[ObjectData.Category] == 4 &&
            person.AnimationPlayback is { } sleep && sleep.Clip.Name.StartsWith("a2o-bed-", StringComparison.Ordinal))
        {
            if (bed[ObjectData.Graphic] == 1) return 0;
            if (sleep.Clip.Name is "a2o-bed-getinl" or "a2o-bed-getinr")
                return current * Ease((sleep.Clip.FrameCount - SocialGestures.SampleFrame(sleep, alpha) - 25) / 31);
            if (GettingOutOfBed(sleep.Clip.Name))
            {
                var open = sleep.Clip.Events.FirstOrDefault(e => e.Value == 0).TimeMilliseconds * .03f;
                var span = Math.Max(7, .1f * open);
                if (sleep.Clip.Name.StartsWith("a2o-bed-getoutr-", StringComparison.Ordinal))
                {
                    var pull = sleep.Clip.Events.FirstOrDefault(e => e.Value == 101).TimeMilliseconds * .03f;
                    open = Math.Max(open, pull - 3);
                    span = pull + 24 - open;
                }
                return current * Ease((SocialGestures.SampleFrame(sleep, alpha) - open) / span);
            }
        }
        if (person.MaternityAction is not { } action || action.FromStage >= person.MaternityStage ||
            person.AnimationPlayback is not { Clip.FrameCount: > 0 } playing) return current;
        var seconds = playing.Frame / playing.Clip.FrameCount * playing.Clip.DurationMilliseconds / 1000;
        var t = Math.Clamp((seconds - 0.65f) / 1.15f, 0, 1);
        return float.Lerp(Size(action.FromStage), current, t * t * (3 - 2 * t));
    }

    private static bool Torso(string bone) => bone is "PELVIS" or "SPINE" or "SPINE1" or "SPINE2" or "L_LEG" or "R_LEG";

    private static Mesh RoundTorso(Mesh mesh, Skeleton skeleton, MeshBindingLayout layout, int[] map)
    {
        if (!mesh.Bones.Any(Torso)) return mesh;
        var rest = Pose.BindPose(skeleton);
        var rotations = rest.Select(bone => Pose.BoneMatrixRotation(bone.WorldRotation)).ToArray();
        var count = mesh.TextureCoordinates.Count;
        var vertices = mesh.Vertices.Take(count).ToList();
        var secondary = mesh.Vertices.Skip(count).ToList();
        var coords = mesh.TextureCoordinates.ToList();
        var bindings = mesh.Bindings.ToList();
        var blends = mesh.Blends.ToList();
        var faces = new List<MeshFace>(mesh.Faces.Count);
        var splits = new Dictionary<(int, int), int>();
        foreach (var (a, b, c) in mesh.Faces)
        {
            var ab = Split(a, b);
            var bc = Split(b, c);
            var ca = Split(c, a);
            if (ab >= 0 && bc >= 0 && ca >= 0)
            {
                faces.Add(new(a, ab, ca));
                faces.Add(new(ab, b, bc));
                faces.Add(new(ca, bc, c));
                faces.Add(new(ab, bc, ca));
            }
            else if (ab >= 0 && ca < 0) Divide(a, b, c, ab, bc);
            else if (bc >= 0 && ab < 0) Divide(b, c, a, bc, ca);
            else if (ca >= 0 && bc < 0) Divide(c, a, b, ca, ab);
            else faces.Add(new(a, b, c));
        }
        if (vertices.Count == count) return mesh;
        vertices.AddRange(secondary);
        return mesh with { Vertices = vertices, Bindings = bindings, TextureCoordinates = coords, Faces = faces, Blends = blends };

        void Divide(int a, int b, int c, int ab, int bc)
        {
            faces.Add(new(a, ab, c));
            if (bc < 0) faces.Add(new(ab, b, c));
            else
            {
                faces.Add(new(ab, b, bc));
                faces.Add(new(ab, bc, c));
            }
        }

        int Split(int a, int b)
        {
            if (a > b) (a, b) = (b, a);
            if (splits.TryGetValue((a, b), out var previous)) return previous;
            var first = layout.BoneForVertex[a];
            var second = layout.BoneForVertex[b];
            if (!Torso(mesh.Bones[first]) || !Torso(mesh.Bones[second])) return -1;
            var start = Position(a, first);
            var end = Position(b, second);
            var mid = (start + end) / 2;
            if (mid.Y is < 2.64f or > 4.12f || mid.Z < -0.13f || Vector3.DistanceSquared(start, end) < 0.035f) return -1;
            var n = Vector3.Transform(vertices[a].Normal, rotations[map[first]]) +
                Vector3.Transform(vertices[b].Normal, rotations[map[second]]);
            if (n.LengthSquared() > 0) n = Vector3.Normalize(n);
            var index = vertices.Count;
            splits[(a, b)] = index;
            coords.Add((coords[a] + coords[b]) / 2);
            vertices.Add(Local(first));
            bindings.Add(new(first, index, 1, 0, 0));
            if (first != second)
            {
                bindings.Add(new(second, 0, 0, blends.Count, 1));
                blends.Add(new(index, 16384));
                secondary.Add(Local(second));
            }
            return index;

            Vector3 Position(int i, int bone) =>
                rest[map[bone]].WorldTranslation + Vector3.Transform(vertices[i].Position, rotations[map[bone]]);
            MeshVertex Local(int bone)
            {
                var inverse = Quaternion.Conjugate(rotations[map[bone]]);
                return new(Vector3.Transform(mid - rest[map[bone]].WorldTranslation, inverse), Vector3.Transform(n, inverse));
            }
        }
    }

    private static MeshVertex[] MaternityShape(Mesh mesh, Skeleton skeleton, MeshBindingLayout layout, int[] map,
        Vector3[] normals)
    {
        var rest = Pose.BindPose(skeleton);
        var rotations = rest.Select(bone => Pose.BoneMatrixRotation(bone.WorldRotation)).ToArray();
        var offsets = new MeshVertex[mesh.Vertices.Count];
        for (var i = 0; i < layout.BoneForVertex.Length; i++)
        {
            var primary = map[layout.BoneForVertex[i]];
            if (!Torso(rest[primary].Name)) continue;
            var point = rest[primary].WorldTranslation + Vector3.Transform(mesh.Vertices[i].Position, rotations[primary]);
            var delta = Expand(point);
            if (delta == Vector3.Zero) continue;
            var n = Vector3.Transform(normals[i], rotations[primary]);
            var x = Tangent(Vector3.UnitX);
            var y = Tangent(Vector3.UnitY);
            var z = Tangent(Vector3.UnitZ);
            var changed = Vector3.Cross(y, z) * n.X + Vector3.Cross(z, x) * n.Y + Vector3.Cross(x, y) * n.Z;
            var tilt = changed.LengthSquared() > 0 ? Vector3.Normalize(changed) - n : Vector3.Zero;
            offsets[i] = Offset(primary);
            if (layout.BlendBoneForVertex[i] is >= 0 and var blend)
                offsets[layout.BlendVertexForVertex[i]] = Offset(map[blend]);

            Vector3 Tangent(Vector3 axis) =>
                axis + (Expand(point + 0.01f * axis) - Expand(point - 0.01f * axis)) * 50;
            MeshVertex Offset(int bone)
            {
                var inverse = Quaternion.Conjugate(rotations[bone]);
                return new(Vector3.Transform(delta, inverse), Vector3.Transform(tilt, inverse));
            }
        }
        return offsets;

        static Vector3 Expand(Vector3 p)
        {
            var height = (p.Y - 3.36f) / 0.71f;
            var width = p.X / 0.62f;
            var section = 1 - height * height;
            if (section <= 0 || MathF.Abs(width) >= 1 || p.Z <= -0.2f) return Vector3.Zero;
            var front = Math.Clamp((p.Z + 0.2f) / 0.36f, 0, 1);
            var round = section * (1 + 0.38f * height * height) * front * front * (3 - 2 * front);
            return new(0.52f * p.X * round * (1 - MathF.Pow(width, 4)),
                -0.04f * round, 0.69f * round * (1 - width * width));
        }
    }
}
