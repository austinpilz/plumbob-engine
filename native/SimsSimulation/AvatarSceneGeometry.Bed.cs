using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsSimulation;

internal sealed partial class AvatarSceneGeometry
{
    private static bool GettingOutOfBed(string name) =>
        name is "a2o-bed-getoutl-lazy" or "a2o-bed-getoutr-lazy" or "a2o-bed-getoutl-normal" or
            "a2o-bed-getoutr-normal" or "a2o-bed-getoutl-energetic" or "a2o-bed-getoutr-energetic";

    private void SettleUnderQuilt(Skeleton skeleton, BonePose[] pose, AvatarAnimationPlayback playing, float alpha, bool expecting)
    {
        var clip = playing.Clip;
        if (expecting && clip.Name == "a2o-bed-sleepr")
        {
            RestOnRightPillow(skeleton, pose, 1);
            return;
        }
        var gettingIn = clip.Name is "a2o-bed-getinl" or "a2o-bed-getinr";
        var gettingOut = GettingOutOfBed(clip.Name);
        if (!gettingIn && !gettingOut && !clip.Name.StartsWith("a2o-bedd-makelove-", StringComparison.Ordinal)) return;
        var frame = SocialGestures.SampleFrame(playing, alpha);
        if (gettingOut) DrawBackQuilt(skeleton, pose, clip, frame);
        var weight = gettingIn ? Ease((frame - clip.FrameCount + 25) / 23) : gettingOut ? Ease(1 - frame / 26) : 1;
        if (weight <= 0) return;
        var left = gettingOut ? clip.Name.Contains("getoutl-", StringComparison.Ordinal) : clip.Name.EndsWith('l');
        if (expecting && gettingIn && !left) RestOnRightPillow(skeleton, pose, weight);
        var side = left ? 1f : -1f;
        var tuck = gettingIn || gettingOut ? 0 : RollTogether(skeleton, pose, clip, frame, left, side);
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var hips = index["PELVIS"];
        Extend(index["L_LEG"], index["L_LEG1"], index["L_FOOT"]);
        Extend(index["R_LEG"], index["R_LEG1"], index["R_FOOT"]);
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        void Extend(int thigh, int shin, int foot)
        {
            var ankle = pose[thigh].WorldTranslation + new Vector3(side * (2.43f - 1.45f * tuck),
                -.25f + .22f * tuck, -.55f - .05f * tuck);
            AimLimb(pose, hips, thigh, shin, foot, ankle, weight, new Vector3(0, 1, 17));
        }
    }

    private static void RestOnRightPillow(Skeleton skeleton, BonePose[] pose, float weight)
    {
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var hips = index["PELVIS"];
        var pelvis = pose[hips];
        var offset = new Vector3(.036f, -.183f, -.12f) * weight;
        pose[hips] = pelvis with
        {
            LocalTranslation = pelvis.LocalTranslation +
                Vector3.Transform(offset, Quaternion.Conjugate(pose[index[pelvis.Parent]].WorldRotation))
        };
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);
    }

    private static void DrawBackQuilt(Skeleton skeleton, BonePose[] pose, AvatarAnimationClip clip, float frame)
    {
        var pull = clip.Events.FirstOrDefault(e => e.Value == 101).TimeMilliseconds * .03f;
        var afterPull = frame - pull;
        var right = clip.Name.StartsWith("a2o-bed-getoutr-", StringComparison.Ordinal);
        var covered = Ease(frame / 10) * Ease((9 - afterPull) / 17);
        var rise = clip.Name == "a2o-bed-getoutr-energetic" ? 17 : 5;
        var rest = right ? Ease((rise - afterPull) / 22) : 0;
        var retract = right ? Ease(1 + afterPull / 11) * Ease((27 - afterPull) / 7) : 0;
        var arms = Math.Max(covered, retract);
        var bend = clip.Name switch
        {
            "a2o-bed-getoutl-normal" or "a2o-bed-getoutl-lazy" => Ease((afterPull - 50) / 27) * Ease((110 - afterPull) / 17),
            "a2o-bed-getoutl-energetic" => Ease((frame - 123) / 9) * Ease((140 - frame) / 5),
            _ => 0
        };
        if (rest == 0 && arms == 0 && bend == 0) return;
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        if (rest > 0) RestOnRightPillow(skeleton, pose, rest);
        if (arms > 0)
        {
            Uncover(index["L_ARM1"], index["L_ARM2"], index["L_HAND"]);
            Uncover(index["R_ARM1"], index["R_ARM2"], index["R_HAND"]);
        }
        if (bend > 0)
        {
            var ankle = index["L_FOOT"];
            AimLimb(pose, index["PELVIS"], index["L_LEG"], index["L_LEG1"], ankle,
                pose[ankle].WorldTranslation + new Vector3(-.16f, -.68f, -.24f), bend, new Vector3(0, .6f, -.5f));
        }
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);

        void Uncover(int upper, int elbow, int hand)
        {
            var position = pose[hand].WorldTranslation;
            position.X = float.Lerp(position.X, Math.Max(2.06f, position.X), retract);
            position.Y = float.Lerp(position.Y, Math.Min(1.48f, position.Y), covered);
            AimLimb(pose, index[pose[upper].Parent], upper, elbow, hand, position, 1, -Vector3.UnitY * (1.5f * arms));
        }
    }

    private float RollTogether(Skeleton skeleton, BonePose[] pose, AvatarAnimationClip clip, float frame, bool left, float side)
    {
        var turning = clip.Name.Contains("-start", StringComparison.Ordinal);
        var returning = clip.Name.Contains("-stop", StringComparison.Ordinal);
        var lean = turning ? Ease((frame - 1) / 24) : returning ? Ease((clip.FrameCount - frame) / 29) : 1;
        var tuck = turning ? Ease((frame - 46) / 42) : returning ? Ease(1 - frame / 41) : 1;
        var index = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase;
        var hips = index["PELVIS"];
        var pelvis = pose[hips];
        var root = pose[index[pelvis.Parent]];
        var target = new Vector3(side * (-.30f + .41f * tuck), .55f, .14f + .02f * tuck);
        pose[hips] = pelvis with
        {
            LocalTranslation = pelvis.LocalTranslation +
                Vector3.Transform(3 * target - pelvis.WorldTranslation, Quaternion.Conjugate(root.WorldRotation))
        };
        var spine = index["SPINE"];
        var bend = Quaternion.CreateFromYawPitchRoll(side * .275f, 0, -side * (.31f - .23f * tuck));
        pose[spine] = pose[spine] with
        {
            LocalRotation = Quaternion.Conjugate(bend * pose[spine].WorldRotation) * pelvis.WorldRotation
        };
        if (lean < 1 && ResolveAnimation(left ? "a2o-bed-getinl" : "a2o-bed-getinr") is { } entry)
        {
            var rest = Pose.Sample(skeleton, entry.Animation, entry.Curves, entry.Animation.Motions[0].FrameCount - 1,
                Pose.BindPose(skeleton));
            for (var i = 0; i < pose.Length; i++)
                pose[i] = pose[i] with
                {
                    LocalTranslation = Vector3.Lerp(rest[i].LocalTranslation, pose[i].LocalTranslation, lean),
                    LocalRotation = Quaternion.Slerp(rest[i].LocalRotation, pose[i].LocalRotation, lean)
                };
        }
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);
        var upper = index[left ? "R_ARM1" : "L_ARM1"];
        var elbow = index[left ? "R_ARM2" : "L_ARM2"];
        var hand = index[left ? "R_HAND" : "L_HAND"];
        var arm = pose[upper];
        var shoulder = index[arm.Parent];
        if (lean is > 0 and < 1)
            AimLimb(pose, shoulder, upper, elbow, hand,
                new Vector3(-.72f * side, .54f, .29f) * 3, 4 * lean * (1 - lean), new Vector3(side, -.4f, 0));
        var fold = turning ? Ease((frame - 40) / 24) : returning ? Ease((43 - frame) / 23) : 1;
        if (fold > 0)
        {
            var rotation = Quaternion.CreateFromAxisAngle(Vector3.UnitX, .64f * fold) * arm.WorldRotation;
            pose[upper] = arm with { LocalRotation = Quaternion.Conjugate(rotation) * pose[shoulder].WorldRotation };
        }
        TuckSleeve(skeleton, pose, shoulder, upper, elbow, hand);
        return tuck;
    }

    private static void TuckSleeve(Skeleton skeleton, BonePose[] pose, int shoulder, int upper, int elbow, int hand)
    {
        const float foldHeight = 2.28f;
        if (pose[upper].WorldTranslation.Y <= foldHeight) return;
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);
        var wrist = pose[hand].WorldTranslation;
        var collar = pose[shoulder];
        var axis = pose[upper].WorldTranslation - collar.WorldTranslation;
        var height = foldHeight - collar.WorldTranslation.Y;
        var offset = new Vector3(axis.X, 0, axis.Z);
        if (offset.LengthSquared() < .001f) return;
        offset *= MathF.Sqrt(Math.Max(0, axis.LengthSquared() - height * height) / offset.LengthSquared());
        offset.Y = height;
        var turn = Swing(axis, offset) * collar.WorldRotation;
        var parent = GetSkeletonInfo(skeleton).IndexByNameIgnoreCase[collar.Parent];
        pose[shoulder] = collar with { LocalRotation = Quaternion.Conjugate(turn) * pose[parent].WorldRotation };
        pose[upper] = pose[upper] with { LocalRotation = Quaternion.Conjugate(pose[upper].WorldRotation) * turn };
        Pose.ApplyHeadAdjustment(skeleton, pose, 0, pose);
        AimLimb(pose, shoulder, upper, elbow, hand, wrist, 1, Vector3.Zero);
    }

    private const float CoverDepth = .00054f;

    private readonly record struct Covers(Vector3 Neck, Vector3 Down, float Weight)
    {
        public float Depth(Vector3 position) =>
            CoverDepth * Weight * Math.Clamp(Vector3.Dot(position - Neck, Down) / .15f, 0, 1);
    }

    private static Covers? BedCovers(XPerson person, IReadOnlyList<BonePose> pose, SkeletonInfo info, float alpha)
    {
        if (person.AnimationPlayback is not { } play) return null;
        var name = play.Clip.Name.AsSpan();
        if (name.Length < 9 || !name[1..].StartsWith("2o-bed")) return null;
        var move = name[(name.StartsWith("a2o-beds-") || name.StartsWith("c2o-beds-") ? 9 : 8)..];
        var frame = SocialGestures.SampleFrame(play, alpha);
        var weight = move is "sleepl" or "sleepr" ? 1
            : move is "getinl" or "getinr" ? Ease((frame - play.Clip.FrameCount + 25) / 23)
            : move is "getoutl-normal" or "getoutr-normal" or "getoutl-lazy" or "getoutr-lazy" or
                "getoutl-energetic" or "getoutr-energetic" ? Ease(1 - frame / 26) : 0;
        if (weight <= 0 || !info.IndexByNameIgnoreCase.TryGetValue("NECK", out var neck) ||
            !info.IndexByNameIgnoreCase.TryGetValue("PELVIS", out var pelvis)) return null;
        var top = pose[neck].WorldTranslation;
        return new(top, Vector3.Normalize(pose[pelvis].WorldTranslation - top), weight);
    }

    private static bool UnderQuilt(XPerson person, float alpha)
    {
        if (person.BedVisit == null || person.AnimationPlayback is not { } play) return false;
        return play.Clip.Name switch
        {
            "a2o-bedd-makelove-loopl" or "a2o-bedd-makelove-loopr" => true,
            "a2o-bedd-makelove-startl" or "a2o-bedd-makelove-startr" => SocialGestures.SampleFrame(play, alpha) >= 78,
            "a2o-bedd-makelove-stop-satisfiedl" or "a2o-bedd-makelove-stop-satisfiedr" => SocialGestures.SampleFrame(play, alpha) <= 10,
            _ => false
        };
    }
}
