using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{
    private readonly record struct Shoe(Vector3 Ankle, Quaternion Rotation, Quaternion Ball, Quaternion Toe);
    private sealed record LastStep(long Gate, Vector3 Target, float Travel, bool LeftPlanted, float Transfer,
        Shoe Left, Shoe Right, Shoe LeftGoal, Shoe RightGoal);

    private void FinishStride(XPerson actor, Skeleton rig, BonePose[] bones, Matrix4x4 root, float heading, float alpha, bool atProm)
    {
        if (actor.Youth == YouthStage.Toddler) return;
        if (actor.AnimationPlayback is not { } walk)
        {
            if (atProm && actor.NativeRoute == null && actor.AnimatorControlState == 3)
                HoldPlantedFeet(actor, rig, bones, root, heading, alpha);
            return;
        }
        bool careful = atProm || actor.CurrentActionRecord?.WalkOnly == true;
        void KeepContacts()
        {
            var indices = GetSkeletonInfo(rig).IndexByNameIgnoreCase;
            SandStep Contact(string toe, string foot) => new()
            {
                Toe = Vector3.Transform(bones[indices[toe]].WorldTranslation, root),
                Heel = atProm ? Vector3.Transform(bones[indices[foot]].WorldTranslation, root) : null,
                Heading = actor.NativeRoute?.TurnRootSavedDirection ?? heading,
                PlantTime = actor.AnimatorMilliseconds + (int)(alpha * 42),
                Loaded = true
            };
            var feet = StateFor(actor);
            feet.LeftShoe = Contact("L_TOE02", "L_FOOT");
            feet.RightShoe = Contact("R_TOE02", "R_FOOT");
        }
        if (careful && actor.AnimatorControlState is 4 or 5 && walk.RouteDriven)
        {
            if (atProm) StartPromTurn(actor, rig, bones, root, walk, alpha);
            KeepContacts();
            return;
        }
        if (atProm && (walk.Clip.Name == "c2o-walking-start" ||
            walk.Clip.Name.StartsWith("c2o-dance-inplace-", StringComparison.Ordinal) &&
                (walk.Clip.Name != "c2o-dance-inplace-startstand" || walk.Frame >= walk.Clip.FrameCount * .75f) ||
            actor.NativeRoute == null && (walk.Clip.Name is "c2o-celebrate-short" or "c2o-sated" or "c2c-talk-subtle" ||
                walk.Clip.Name.StartsWith("c2o-idle", StringComparison.Ordinal))))
        {
            HoldPlantedFeet(actor, rig, bones, root, heading, alpha);
            if (walk.Clip.Name.EndsWith("stop", StringComparison.Ordinal)) KeepContacts();
            return;
        }
        if (walk.Clip.Name is not ("a2o-walking-loop" or "a2o-walking-female-loop" or "c2o-walking-loop")) return;
        long gate;
        Vector3 target;
        if (actor.BeachSwim is { Stage: BeachSwim.Phase.WadeBack } swim && walk.BlendArrivalStride)
        {
            target = AvatarCoordinates.RootTranslation(swim.Route.X + .5f, swim.Route.Y + .5f, 0);
            gate = -walk.PracticeStartOrder;
        }
        else
        {
            if (!walk.RouteDriven || actor.AnimatorControlState is not (9 or 10) || actor.NativeRoute is not { } route) return;
            gate = route.LocomotionFadeEndMils;
            target = AvatarCoordinates.RootTranslation(route.MotionTargetX / 16f, route.MotionTargetY / 16f, 0);
            var prior = StateFor(actor).Landing;
            var here = root.Translation with { Y = 0 };
            if (careful && prior?.Gate == -walk.PracticeStartOrder && Vector3.DistanceSquared(prior.Target, here) < .003f)
            {
                gate = prior.Gate;
                target = prior.Target;
            }
            else if (careful && route.TurnsAtWaypoint && Vector3.Distance(target, here) <= .67f)
                gate = -walk.PracticeStartOrder;
            else if (!walk.BlendArrivalStride || !route.MotionTargetIsDestination || gate <= 0)
                gate = 0;
            if ((actor.BeachSwim != null || careful) && (gate == 0 || prior?.Gate != gate))
                HoldPlantedFeet(actor, rig, bones, root, heading, alpha);
            if (gate == 0) return;
        }
        if (!Matrix4x4.Invert(root, out var inverse)) return;
        var index = GetSkeletonInfo(rig).IndexByNameIgnoreCase;
        var state = StateFor(actor);
        var travel = target + Vector3.UnitY * root.M42 - root.Translation;
        var remaining = travel.Length();
        var facing = Quaternion.CreateFromAxisAngle(Vector3.UnitY, AvatarDirection.LotFacingAngle(heading));
        var step = state.Landing;
        if (step == null || step.Gate != gate || step.Target != target)
        {
            if (remaining < .045f || ResolveAnimation(PersonAgeCategory.IsChild(actor) ? "c2o-standing-loop" : "a2o-standing-loop") is not { } idle)
                return;
            var rest = Pose.Sample(rig, idle.Animation, idle.Curves, 0);
            bool turning = gate < 0 || actor.NativeRoute is { } routeEnd && routeEnd.Slot.Facing != -3 &&
                MathF.Abs(AvatarDirection.ShortestDelta(heading, routeEnd.ArrivalFacing)) >= .5f;
            var endFacing = careful && turning ? facing :
                Quaternion.CreateFromAxisAngle(Vector3.UnitY, AvatarDirection.LotFacingAngle(AvatarDirection.ToObjectDirection(heading)));
            if (atProm && root.M42 > 0 && turning && gate > 0)
                endFacing = Quaternion.CreateFromAxisAngle(Vector3.UnitY,
                    AvatarDirection.LotFacingAngle(AvatarDirection.Toward(travel.Z, travel.X)));
            var toEnd = Matrix4x4.CreateFromQuaternion(endFacing * Quaternion.Conjugate(facing));
            Shoe ShoeAt(string bone, string ball, string toe, bool end)
            {
                var sample = end ? rest : bones;
                var joint = sample[index[bone]];
                var p = Vector3.TransformNormal(joint.WorldTranslation, root);
                return new(end ? Vector3.TransformNormal(p, toEnd) : p - travel,
                    (end ? endFacing : facing) * joint.WorldRotation, sample[index[ball]].LocalRotation, sample[index[toe]].LocalRotation);
            }
            var left = ShoeAt("L_FOOT", "L_TOE0", "L_TOE01", false);
            var right = ShoeAt("R_FOOT", "R_TOE0", "R_TOE01", false);
            float Height(Shoe foot, string toe) =>
                foot.Ankle.Y + Vector3.TransformNormal(bones[index[toe]].WorldTranslation, root).Y;
            var planted = Height(left, "L_TOE02") <= Height(right, "R_TOE02");
            var distance = -Vector3.Dot((planted ? left : right).Ankle, travel) / travel.LengthSquared();
            state.Landing = step = new(gate, target, remaining, planted,
                Math.Clamp(1 - distance * .5f, .32f, .68f), left, right,
                ShoeAt("L_FOOT", "L_TOE0", "L_TOE01", true), ShoeAt("R_FOOT", "R_TOE0", "R_TOE01", true));
        }

        var phase = Math.Clamp(1 - remaining / step.Travel, 0, 1);
        if (careful && gate < 0 && ResolveAnimation("a2o-standing-loop") is { } standing)
            Pose.Sample(rig, standing.Animation, standing.Curves, 0, bones, phase * phase * (3 - 2 * phase),
                allowUnblendedOverride: false, destination: bones, blendRootTranslation: true);
        var first = Math.Min(1, phase / step.Transfer);
        var second = Math.Max(0, (phase - step.Transfer) / (1 - step.Transfer));
        Shoe Swing(Shoe a, Shoe b, float t)
        {
            var eased = t * t * (3 - 2 * t);
            var rise = Math.Min(.082f, Vector3.Distance(a.Ankle, b.Ankle) * .17f) * MathF.Sin(MathF.PI * t);
            var point = Vector3.Lerp(a.Ankle, b.Ankle, eased) + travel + Vector3.UnitY * rise;
            return new(Vector3.TransformNormal(point, inverse), Quaternion.Conjugate(facing) * Quaternion.Slerp(a.Rotation, b.Rotation, eased),
                Quaternion.Slerp(a.Ball, b.Ball, eased), Quaternion.Slerp(a.Toe, b.Toe, eased));
        }
        var l = Swing(step.Left, step.LeftGoal, step.LeftPlanted ? second : first);
        var r = Swing(step.Right, step.RightGoal, step.LeftPlanted ? first : second);
        float bend = actor.BeachSwim != null ? Math.Min(1, phase * 5) : MathF.Sin(MathF.PI * phase);
        PlantFeet(rig, bones, l, r, bend);
        if (atProm && gate < 0 && phase >= .9f) KeepContacts();
    }

    private static void PlantFeet(Skeleton rig, BonePose[] bones, Shoe l, Shoe r, float bend)
    {
        var index = GetSkeletonInfo(rig).IndexByNameIgnoreCase;
        var hips = index["PELVIS"];
        float Lower(string thigh, string shin, string foot, Shoe goal)
        {
            var reach = bones[index[shin]].LocalTranslation.Length() + bones[index[foot]].LocalTranslation.Length() - .003f;
            var delta = bones[index[thigh]].WorldTranslation - goal.Ankle;
            return delta.Y - MathF.Sqrt(Math.Max(0, reach * reach - delta.X * delta.X - delta.Z * delta.Z));
        }
        var lower = Math.Clamp(Math.Max(Lower("L_LEG", "L_LEG1", "L_FOOT", l), Lower("R_LEG", "R_LEG1", "R_FOOT", r)), 0, .35f);
        if (lower > 0)
        {
            var parent = bones[index[bones[hips].Parent]];
            bones[hips] = bones[hips] with
            {
                LocalTranslation = bones[hips].LocalTranslation - Vector3.Transform(Vector3.UnitY * lower, Quaternion.Conjugate(parent.WorldRotation))
            };
            Pose.ApplyHeadAdjustment(rig, bones, 0, bones);
        }
        void Plant(string thigh, string shin, string foot, string ball, string toe, Shoe goal, float side)
        {
            int ankle = index[foot];
            var pole = new Vector3(side * .18f, 0, 1.2f) * bend;
            AimLimb(bones, hips, index[thigh], index[shin], ankle, goal.Ankle, 1, pole,
                goal.Rotation * Quaternion.Conjugate(bones[ankle].WorldRotation));
            bones[index[ball]] = bones[index[ball]] with { LocalRotation = goal.Ball };
            bones[index[toe]] = bones[index[toe]] with { LocalRotation = goal.Toe };
        }
        Plant("L_LEG", "L_LEG1", "L_FOOT", "L_TOE0", "L_TOE01", l, -1);
        Plant("R_LEG", "R_LEG1", "R_FOOT", "R_TOE0", "R_TOE01", r, 1);
        Pose.ApplyHeadAdjustment(rig, bones, 0, bones);
    }
}
