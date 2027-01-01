using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{
    private struct TurnPlant
    {
        public long Clip;
        public Vector3 Toe, Heel;
        public Vector3? Anchor, Sole;
        public float Release;
    }

    private void StartPromTurn(XPerson actor, Skeleton rig, BonePose[] bones, Matrix4x4 root, AvatarAnimationPlayback turn, float alpha)
    {
        if (!Matrix4x4.Invert(root, out var inverse)) return;
        var state = StateFor(actor);
        var index = GetSkeletonInfo(rig).IndexByNameIgnoreCase;
        int now = actor.AnimatorMilliseconds + (int)(alpha * 42);
        bool changed = false;
        var left = Pivot(ref state.LeftPivot, state.LeftShoe, "L_FOOT", "L_TOE0", "L_TOE01", "L_TOE02");
        var right = Pivot(ref state.RightPivot, state.RightShoe, "R_FOOT", "R_TOE0", "R_TOE01", "R_TOE02");
        if (changed) PlantFeet(rig, bones, left, right, 1);

        Shoe Pivot(ref TurnPlant plant, SandStep support, string ankle, string ball, string joint, string tip)
        {
            var foot = bones[index[ankle]];
            var heel = Vector3.Transform(foot.WorldTranslation, root);
            var toe = Vector3.Transform(bones[index[tip]].WorldTranslation, root);
            if (plant.Clip != turn.PracticeStartOrder)
            {
                plant = new() { Clip = turn.PracticeStartOrder, Toe = toe, Heel = heel };
                if (support.Loaded && now - support.PlantTime is >= -42 and < 150 && Vector3.Distance(toe, support.Toe) < .17f)
                {
                    plant.Anchor = support.Toe with { Y = root.M42 };
                    plant.Sole = support.Heel - support.Toe;
                }
            }
            var pivot = Math.Max(Vector3.Distance(heel, plant.Heel), Vector3.Distance(toe, plant.Toe));
            plant.Release = Math.Max(plant.Release, Ease((pivot - .045f) / .12f));
            var anklePosition = foot.WorldTranslation;
            var rotation = foot.WorldRotation;
            if (plant.Anchor is { } anchor && plant.Release < 1)
            {
                var axis = Vector3.TransformNormal(heel - toe, inverse);
                var planted = Vector3.Transform(Vector3.Lerp(anchor, toe, plant.Release), inverse);
                var tilt = plant.Sole is { } sole
                    ? Quaternion.Slerp(Swing(axis, Vector3.TransformNormal(sole, inverse)), Quaternion.Identity, plant.Release)
                    : Quaternion.Identity;
                anklePosition = planted + Vector3.Transform(axis, tilt);
                rotation = tilt * rotation;
                changed = true;
            }
            return new(anklePosition, rotation, bones[index[ball]].LocalRotation, bones[index[joint]].LocalRotation);
        }
    }

    private struct TreadPlant
    {
        public Vector3 Toe, Landing;
        public int Time;
        public bool Swing;
    }

    private Matrix4x4 CrossPromSteps(XPerson actor, Skeleton rig, BonePose[] bones, Matrix4x4 root,
        Func<float, float, float> elevation, float heading, float alpha)
    {
        const float front = SimulationServer.PromStepRow + 1;
        float x = root.M43, y = root.M41;
        if (x is < SimulationServer.PromStepLeft or >= SimulationServer.PromStepRight ||
            y < front - 1.43f || y > front + .93f || !Matrix4x4.Invert(root, out var inverse)) return root;

        var floor = elevation(x, front + .25f) / 40;
        var tread = elevation(x, front - .25f) / 40;
        var deck = elevation(x, front - .75f) / 40;
        var weight = Ease((1.18f - Math.Abs(y - (front - .25f))) / .23f);
        float Lift(float first, float second) => floor + first * (tread - floor) + second * (deck - tread);
        var facing = Vector3.Normalize(Vector3.TransformNormal(Vector3.UnitZ, root));
        var direction = facing.X;
        var start = front + .126f - .03f * direction;
        var height = Lift(Ease((start - y) / .5f), Ease((start - .5f - y) / .5f));
        var index = GetSkeletonInfo(rig).IndexByNameIgnoreCase;
        var state = StateFor(actor);
        int now = actor.AnimatorMilliseconds + (int)(alpha * 42);
        var walk = actor.AnimationPlayback;
        float phase = walk is { Clip.Name: "c2o-walking-loop", Clip.FrameCount: > 0 }
            ? SocialGestures.SampleFrame(walk, alpha) / walk.Clip.FrameCount : -1;
        var left = Plant(ref state.LeftTread, ref state.LeftShoe, .75f, "L_FOOT", "L_TOE0", "L_TOE01", "L_TOE02");
        var right = Plant(ref state.RightTread, ref state.RightShoe, .25f, "R_FOOT", "R_TOE0", "R_TOE01", "R_TOE02");
        PlantFeet(rig, bones, left, right, weight);
        root.M42 = height;
        return root;

        Shoe Plant(ref TreadPlant plant, ref SandStep support, float shift, string ankle, string ball, string joint, string tip)
        {
            var foot = bones[index[ankle]];
            var heel = Vector3.Transform(foot.WorldTranslation, root);
            var toe = Vector3.Transform(bones[index[tip]].WorldTranslation, root);
            var swing = phase < 0 ? 1 : (phase + shift) % 1 * 2;
            var reset = plant.Time == 0 || now - plant.Time is < -42 or > 175;
            var mid = (heel.X + toe.X) * .5f;
            Vector3 StepAt(float centre, float reach, float across)
            {
                float edge = centre > front - .25f ? front : front - .5f;
                float gap = centre - edge;
                var point = centre + MathF.CopySign(Math.Max(.154f - Math.Abs(gap), 0), gap);
                return new(point + reach, point < front - .5f ? deck : point < front ? tread : floor, across);
            }
            var target = toe;
            if (reset || phase < 0)
            {
                plant.Toe = plant.Landing = StepAt(mid, toe.X - mid, toe.Z);
            }
            if (swing < 1)
            {
                if (!plant.Swing || reset)
                {
                    var stride = .283f + .405f * (1 - swing);
                    var across = x + facing.Z * stride;
                    if (actor.NativeRoute is { MotionTargetX: not int.MinValue } route)
                    {
                        var next = route.MotionTargetX / 16f;
                        across = Math.Clamp(across, Math.Min(next, x), Math.Max(next, x));
                    }
                    var spread = direction * (shift > .5f ? .075f : -.075f);
                    plant.Landing = StepAt(y + direction * stride, direction * .09f, across + spread);
                }
                var goal = plant.Landing;
                var rise = goal.Y - plant.Toe.Y;
                var crossing = Math.Abs(rise) > tread - floor + .001f;
                var travel = crossing ? (rise < 0 ? .74f : .85f) : .804f;
                var lift = crossing ? .8f : .595f;
                var step = rise > 0 ? Ease(1 - (1 - swing) / travel) : Ease(swing / travel);
                var climb = rise > 0 ? Ease(swing / lift) : Ease(1 - (1 - swing) / lift);
                target.X = plant.Toe.X + (goal.X - plant.Toe.X) * step;
                target.Y = plant.Toe.Y + rise * climb + (rise == 0 ? .086f : .115f) * MathF.Sin(swing * MathF.PI);
                target.Z = plant.Toe.Z + (goal.Z - plant.Toe.Z) * Ease(swing / .88f);
            }
            else
            {
                if (plant.Swing || reset)
                    plant.Toe = Vector3.Lerp(toe, plant.Landing, weight) with { Y = plant.Landing.Y };
                target = plant.Toe;
                if (phase >= 0 && (direction < 0 && y < front - .5f || direction > 0 && y > front))
                    support = new() { Toe = target, Heading = heading, PlantTime = now, Loaded = true };
            }
            plant.Time = now;
            plant.Swing = swing < 1;

            var influence = plant.Swing || phase < 0 ? weight : 1f;
            var offset = (target - toe) * influence + Vector3.UnitY * (root.M42 - height);
            return new(foot.WorldTranslation + Vector3.TransformNormal(offset, inverse),
                foot.WorldRotation, bones[index[ball]].LocalRotation, bones[index[joint]].LocalRotation);
        }
    }
}
