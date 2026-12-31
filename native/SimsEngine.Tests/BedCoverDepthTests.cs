using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSimulation;

namespace SimsEngine.Tests;

public sealed class BedCoverDepthTests
{
    [Theory]
    [InlineData("a2o-bed-sleepl", 0, 1)]
    [InlineData("a2o-bed-sleepr", 0, 1)]
    [InlineData("c2o-beds-sleepl", 0, 1)]
    [InlineData("a2o-bed-getinl", 0, 0)]
    [InlineData("a2o-bed-getinl", 99, 1)]
    [InlineData("a2o-beds-getoutr-lazy", 0, 1)]
    [InlineData("a2o-beds-getoutr-lazy", 60, 0)]
    [InlineData("a2o-bed-makel", 0, 0)]
    [InlineData("a2o-sofa-sleepl", 0, 0)]
    [InlineData("a2o-bed", 0, 0)]
    public void CoversHideTheBodyButNotTheHead(string clip, int frame, int covered)
    {
        var game = Path.Combine(Path.GetTempPath(), $"sims-bed-covers-{Guid.NewGuid():N}");
        var skins = Path.Combine(game, "GameData", "Skins");
        Directory.CreateDirectory(skins);
        try
        {
            Bone Joint(string name, string parent, float height) =>
                new(name, parent, [], new Vector3(0, height, 0), Quaternion.Identity, [0, 0, 0], [0, 0]);
            var skeleton = new Skeleton("adult",
                [Joint("ROOT", "NULL", 0), Joint("PELVIS", "ROOT", 3), Joint("NECK", "PELVIS", 2), Joint("HEAD", "NECK", .3f)]);
            var appearance = new Appearance("b001mafit_bed", [0, 0], [new Binding("PELVIS", "xskin-b001mafit_bed", [0, 0])]);
            using (var file = File.Create(Path.Combine(skins, "bed.cmx")))
                AnimationAuthor.WriteCharacterContainer(file, [skeleton], [appearance], [], cmx: true);
            var mesh = new Mesh("xskin-b001mafit_bed", "b001mafit_bed", ["PELVIS", "NECK", "HEAD"], [new MeshFace(0, 1, 2)],
                [new MeshBinding(0, 0, 1, -1, 0), new MeshBinding(1, 1, 1, -1, 0), new MeshBinding(2, 2, 1, -1, 0)],
                [Vector2.Zero, Vector2.UnitX, Vector2.UnitY], [],
                [
                    new MeshVertex(new Vector3(.2f, .5f, 0), Vector3.UnitY),
                    new MeshVertex(Vector3.Zero, Vector3.UnitY),
                    new MeshVertex(new Vector3(0, -1, .1f), Vector3.UnitY),
                ]);
            File.WriteAllBytes(Path.Combine(skins, "xskin-b001mafit_bed.skn"), OutfitMesh.Write(mesh));
            File.WriteAllBytes(Path.Combine(skins, "b001mafit_bed.bmp"), OutfitAuthor.WriteBitmap(4, 4, new byte[64]));
            var geometry = AvatarSceneGeometry.For(game, new ObjectRegistry());
            var person = new XPerson(1, PrimitiveTestWorld.Definition(XPerson.PersonType))
            {
                SavedCharacter = new PersonCharacter(0, 0,
                    [("b001mafit_bed", "b001mafit_bed"), ("NONE", ""), ("NONE", ""), ("NONE", ""), ("NONE", "")],
                    [], [], null, []),
                Position = new ObjectPosition(0x20, 0x20, 1),
            };
            SceneExporter.Vertex[] Draw() =>
                Assert.Single(geometry.Build(person, 1, 0, (_, _) => 0, new LotCamera(0, 64, 64),
                    studioPose: rig => Pose.BindPose(rig))).Vertices;
            var awake = Draw();
            person.AnimationPlayback = new AvatarAnimationPlayback(new AvatarAnimationClip(clip, 100, []), false, false);
            person.AnimationPlayback.SetFrame(frame);
            var inBed = Draw();
            Assert.Equal(awake.Select(v => (v.X, v.Y)), inBed.Select(v => (v.X, v.Y)));
            Assert.Equal(covered == 1, inBed[0].Z > awake[0].Z + .0001f);
            Assert.Equal(awake[1].Z, inBed[1].Z);
            Assert.Equal(awake[2].Z, inBed[2].Z);
        }
        finally
        {
            Directory.Delete(game, true);
        }
    }
}
