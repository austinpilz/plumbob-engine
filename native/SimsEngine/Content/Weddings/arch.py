from pathlib import Path
import random
import sys
from math import sin, cos, pi, tau
import bpy
import numpy as np

sys.path.insert(0, str(Path.cwd() / "tools/blender_objects"))
from studio_max import Studio

out = Path("runtime/vows/render").resolve()
studio = Studio(out, 3.04)
scene = studio.scene
rig = studio.rig
scene.render.resolution_x = 352
scene.render.resolution_y = 480
scene.camera.data.ortho_scale *= 480 / 384
scene.name = "Something Borrowed"
rng = random.Random(137)
iron = "ebe5d5"
rim = "f4efe4"
cream = "f5e6db"
blush = "df9a94"
gold = "dda245"
leaves = ["446021", "637b31", "344720", "547135"]
roses = ["b82547", "de4c64", "da3b54", "f19290", "ffc3b1", "ffeece"]
spec = {
    iron: (49, 0.18, 0.012),
    rim: (66, 0.26, 0.008),
    cream: (19, 0.16, 0.017),
    blush: (23, 0.11, 0.015),
    gold: (122, 0.91, 0.003),
}
spec.update({m: (25, 0.11, 0.014) for m in leaves})
spec.update({m: (12, 0.065, 0.016) for m in roses})
surfaces = {}
for color in spec:
    o = rig["box"]("Surface", (0, 0, 0), (0.1, 0.1, 0.1), color)
    surfaces[color] = o.data.materials[0]
    bpy.data.objects.remove(o, do_unlink=True)


def finish(material):
    p = studio.finish(material, *spec[material.name.split()[-1]])
    p[3:5] = 0.53, 1.1
    return p


def pigment(x, n, v, uvw, ids, props):
    color, fine = studio.env["pigment"](x, n, v, uvw, ids, props)
    for k, m in enumerate(studio.env["materials"]):
        if m == surfaces[gold]:
            mask = ids == k
            reflected = 2 * (n[mask] @ v)[:, None] * n[mask] - v
            sky = np.interp(
                reflected[:, 2],
                [-1, -0.4, -0.14, 0.0, 0.08, 0.2, 0.4, 0.7, 1],
                [0.51, 0.34, 0.15, 0.058, 0.24, 1.5, 0.57, 0.8, 1.26],
            )
            sky += np.exp(-(((reflected[:, 0] - 0.21) / 0.1) ** 2)) * 1.6
            color[mask] *= sky[:, None]
    return color, fine


class Surface:
    def __init__(self, name):
        self.name = name
        self.v = []
        self.f = []
        self.m = []
        self.count = 0

    def sheet(self, points, color, wrap=False):
        pts = np.asarray(points)
        r, c = pts.shape[:2]
        n = self.count
        self.count += r * c
        self.v.append(pts.reshape(-1, 3))
        a = np.arange(r * c).reshape(r, c)[:-1] + n
        b = np.roll(a, -1, axis=1)
        if not wrap:
            a, b = a[:, :-1], b[:, :-1]
        q = np.stack([a, b, b + c, a + c], axis=-1).reshape(-1, 4)
        self.f.append(q)
        self.m.append(np.full(len(q), list(spec).index(color), "i"))

    def tube(self, points, r, color, steps=16):
        points = np.asarray(points)
        tangents = np.gradient(points, axis=0)
        tangents /= np.linalg.norm(tangents, axis=1)[:, None]
        norm = [0, 1, 0] if abs(tangents[0, 1]) < 0.9 else [1, 0, 0]
        ring = []
        theta = tau * np.arange(steps) / steps
        for i, (p, t) in enumerate(zip(points, tangents)):
            norm = norm - np.dot(norm, t) * t
            norm /= np.linalg.norm(norm)
            ring.append(p + r * (np.cos(theta)[:, None] * norm + np.sin(theta)[:, None] * np.cross(t, norm)))
        self.sheet(ring, color, True)

    def emit(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(np.concatenate(self.v).tolist(), [], np.concatenate(self.f).tolist())
        for m in surfaces.values():
            mesh.materials.append(m)
        mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
        mesh.polygons.foreach_set("material_index", np.concatenate(self.m))
        mesh.update()
        o = bpy.data.objects.new(self.name, mesh)
        scene.collection.objects.link(o)


def basis(normal):
    v = np.array(normal, float)
    v /= np.linalg.norm(v)
    u = np.cross(v, [0, 0, 1] if abs(v[2]) < 0.92 else [0, 1, 0])
    u /= np.linalg.norm(u)
    return u, np.cross(v, u), v


def rose(group, p, normal, r, color):
    u, v, w = basis(normal)
    theta = rng.random() * tau
    for i in range(14):
        t = i / 13
        h, a = np.meshgrid(np.linspace(0, 1, 15), np.linspace(-1, 1, 17), indexing="ij")
        angle = theta + 2.403 * i + a * (1.9 - 0.81 * t)
        radial = r * (0.05 + 0.47 * t + h * (0.12 + 0.16 * t) + 0.28 * t * h**5) * (1 - 0.19 * a * a)
        z = r * (
            -0.27 * t
            + (1 - 0.26 * t) * h
            - 0.26 * a * a
            - 0.13 * t * h**6
            + 0.032 * np.sin(5 * a + theta) * h**2
        )
        pts = (
            p
            + radial[:, :, None] * (np.cos(angle)[:, :, None] * u + np.sin(angle)[:, :, None] * v)
            + z[:, :, None] * w
        )
        group.sheet(pts, color)


def foliage(group, p, vec, width):
    v = np.array(vec)
    u = np.cross(v, [0, 1, 0] if abs(v[1]) < 0.10 else [0, 0, 1])
    u /= np.linalg.norm(u)
    t, a = np.meshgrid(np.linspace(0, 1, 15), np.linspace(-1, 1, 7), indexing="ij")
    rad = np.maximum(0, np.sin(t * pi)) ** 0.74
    pts = (
        p
        + t[:, :, None] * v
        + (a * width * rad)[:, :, None] * u
        + (0.036 * rad - 0.025 * a * a * rad - 0.016 * abs(a) * rad)[:, :, None] * np.array([0, 0, 1])
    )
    group.sheet(pts, rng.choice(leaves))


def make():
    metal = Surface("Enamel casting")
    cloth = Surface("Silk")
    greens = Surface("Myrtle")
    flowers = Surface("Roses")
    for s in (-1, 1):
        x = 1.5 * s
        for z0, z1, d, c in [
            (0, 0.058, 0.62, iron),
            (0.058, 0.093, 0.585, rim),
            (0.093, 0.155, 0.516, iron),
            (0.155, 0.178, 0.493, rim),
            (0.178, 0.41, 0.428, iron),
            (0.41, 0.44, 0.47, iron),
            (0.44, 0.49, 0.526, rim),
            (0.49, 0.54, 0.474, iron),
            (2.03, 2.095, 0.405, iron),
            (2.095, 2.156, 0.506, rim),
        ]:
            rig["box"]("Enameled iron", (x, 0, (z1 + z0) / 2), (d, d, z1 - z0), c, min(0.016, (z1 - z0) * 0.25))
        theta = tau * np.arange(240) / 240
        curves = []
        for z, rad, flute in [
            (0.54, 0.207, 0),
            (0.55, 0.21, 0),
            (0.573, 0.183, 0),
            (0.594, 0.166, 0),
            (0.595, 0.18, 0),
            (0.609, 0.19, 0),
            (0.629, 0.186, 0),
            (0.643, 0.154, 0),
            (0.661, 0.14, 0),
            (0.691, 0.144, 1),
            (1.96, 0.14, 1),
            (1.98, 0.14, 0),
            (1.995, 0.168, 0),
            (2.012, 0.18, 0),
            (2.021, 0.18, 0),
            (2.03, 0.168, 0),
        ]:
            ri = rad - 0.011 * flute * (0.5 + 0.5 * np.cos(18 * theta)) ** 0.63
            curves.append(
                np.stack([x + ri * np.cos(theta), ri * np.sin(theta), np.full(len(theta), z)], axis=1)
            )
        metal.sheet(curves, iron, True)
        for side in (-1, 1):
            t, a = np.meshgrid(np.linspace(0, 1, 135), np.linspace(0, 1, 75), indexing="ij")
            f = 0.045 + 0.954 * np.sin(t * pi) ** 0.65
            wave = np.cos(9 * pi * a + t * 3.1)
            px = x * t
            py = side * (0.028 + 0.03 * t + f * (0.051 + 0.032 * wave + 0.011 * a))
            pz = 2.82 - 0.54 * t - f * (0.28 + 0.245 * a + 0.011 * wave)
            sash = np.stack([px, py, pz], axis=-1)
            cloth.sheet(sash, cream)
            cloth.tube(sash[:, -1], 0.009, blush, 12)
            tail = 0.42 + 0.59 * np.cos(1.13 * pi * t) ** 2
            px = x + s * (0.265 * (a - 0.5) * tail + 0.108 * np.sin(t * pi))
            py = side * (0.178 + 0.035 * np.cos(6 * pi * a + t * 3) * tail)
            pz = 2.32 - 1.57 * t + 0.135 * t**8 * np.sin(4 * a + 0.24 * s)
            cloth.sheet(np.stack([px, py, pz], axis=-1), cream)
        for z, rad in [(1.26, 0.196), (2.22, 0.263)]:
            for j in range(42):
                a = tau * rng.random()
                p = np.array([x + rad * 0.77 * cos(a), rad * 0.77 * sin(a), z + rng.uniform(-0.10, 0.10)])
                foliage(
                    greens,
                    p,
                    [0.10 * cos(a) + rng.uniform(-0.05, 0.05), 0.10 * sin(a), rng.uniform(-0.25, 0.25)],
                    rng.uniform(0.025, 0.055),
                )
            for j in range(13):
                a = (j + 0.06) * tau / 13
                rose(
                    flowers,
                    np.array([x + rad * cos(a), rad * sin(a), z + 0.069 * (-1) ** j]),
                    [cos(a), sin(a), rng.uniform(0, 0.68)],
                    rng.uniform(0.08, 0.112) if z < 2 else rng.uniform(0.097, 0.136),
                    rng.choice(roses[:4] if s < 0 and z > 2 else roses[1:]),
                )
    for side in (-1, 1):
        for h in (0, -0.083):
            metal.tube(
                [(1.5 * cos(a), side * 0.171, 2.15 + 0.77 * sin(a) + h) for a in np.linspace(0, pi, 145)],
                0.034,
                iron,
                24,
            )
        for j in range(138):
            a = pi * (j + rng.uniform(0.06, 0.94)) / 138
            p = np.array([1.51 * cos(a), side * 0.16, 2.18 + 0.743 * sin(a)])
            foliage(
                greens,
                p,
                [rng.uniform(-0.24, 0.24), side * rng.uniform(0.024, 0.174), rng.uniform(-0.22, 0.16)],
                0.049,
            )
        for j in range(28):
            a = pi * (j + 0.5) / 28
            p = np.array([1.50 * cos(a), side * 0.197, 2.17 + 0.73 * sin(a) + 0.045 * (-1) ** j])
            rose(
                flowers,
                p,
                [rng.uniform(-0.36, 0.36), side, 0.74],
                rng.uniform(0.081, 0.138),
                rng.choice(roses[:4] if j > 21 else roses[2:]),
            )
        for s in (-1, 1):
            metal.tube(
                [
                    (
                        0.099 * s + 0.143 * cos(a),
                        side * (0.164 + 0.02 * s + 0.048 * s * cos(a)),
                        2.559 + 0.143 * sin(a),
                    )
                    for a in np.linspace(0, tau, 139)
                ],
                0.028,
                gold,
                32,
            )
    for j in range(39):
        a = pi * (j + 0.5) / 39
        p = np.array([1.49 * cos(a), rng.uniform(-0.10, 0.10), 2.167 + 0.737 * sin(a)])
        for k in range(8):
            b = tau * (k / 8 + rng.uniform(-0.064, 0.064))
            foliage(greens, p, [0.178 * cos(b), 0.174 * sin(b), rng.uniform(0.027, 0.172)], 0.044)
        rose(
            flowers,
            p,
            [0.35 * cos(a), rng.uniform(-0.31, 0.31), 1],
            rng.uniform(0.054, 0.121),
            rng.choice(roses if j < 28 else roses[:3]),
        )
    for s in (-1, 1):
        for side in (-1, 1):
            run = 0.52 if s < 0 else 0.30
            for z0, length in [(2.25, run), (1.32, 0.37)]:
                vines = [
                    np.array(
                        [
                            s * (1.60 + 0.092 * sin(4 * t)),
                            side * (0.168 + 0.048 * cos(4.5 * t)),
                            z0 - length * t,
                        ]
                    )
                    for t in np.linspace(0, 1, 17)
                ]
                greens.tube(vines, 0.013, leaves[2], 10)
                for k, p in enumerate(vines[::2]):
                    foliage(
                        greens,
                        p,
                        [
                            s * (0.047 + 0.091 * (-1) ** k),
                            side * rng.uniform(0.03, 0.13),
                            rng.uniform(-0.158, -0.087),
                        ],
                        0.035,
                    )
                rose(flowers, vines[5], [s * 0.84, side, 0.37], 0.084, roses[3 if s > 0 else 0])
    for a in np.linspace(0, pi, 13):
        x = 1.5 * cos(a)
        z = 2.15 + 0.77 * sin(a)
        metal.tube([(x, y, z) for y in np.linspace(-0.17, 0.17, 4)], 0.025, rim, 16)
    for part in (metal, cloth, greens, flowers):
        part.emit()


make()
bpy.context.view_layer.update()
if "--save" in sys.argv:
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "Something Borrowed.blend"), compress=True)
studio.render("wedding-arch", finish, pigment)
