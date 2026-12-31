import json
import math
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(root / "tools/blender_objects"))
from studio_max import SpriteBaker, VIEWS

work = root / "runtime/vows/render"
baker = SpriteBaker(work)


def registered_views(models):
    result = {}
    for model in models:
        frames = result[model] = []
        for direction, _ in VIEWS:
            source = baker.render_passes(model, direction)
            for zoom in (3, 2, 1):
                scale = 2 ** (3 - zoom)
                size = tuple(i // (4 * scale) for i in source[0].size)
                ground = round(size[1] / 2 + math.sqrt(3) * 96 / scale / (2 - 128 / 136))
                image, depth = baker.tools["reduce_view"](*source, size)
                rect = image.getbbox()
                assert min(rect[:2]) > 0 and rect[2] < size[0] and rect[3] < size[1]
                stem = f"{model}-{direction}-{zoom}"
                image.crop(rect).save(work / f"{stem}.png")
                depth.crop(rect).save(work / f"{stem}-z.png")
                frames.append(
                    dict(
                        direction=direction,
                        zoom=zoom,
                        image=f"{stem}.png",
                        depth=f"{stem}-z.png",
                        spriteOffset=[rect[0] - size[0] // 2, rect[3] - ground],
                    )
                )
    return result


def supports(frames):
    posts = [[], []]
    for view in frames:
        color = np.array(Image.open(work / view["image"]).convert("RGBA"))
        depth = np.array(Image.open(work / view["depth"]))[:, :, 0].astype(float)
        side, front = {1: (1, 0), 4: (0, 1), 16: (-1, 0), 64: (0, -1)}[view["direction"]]
        scale = 2 ** (3 - view["zoom"])
        left, bottom = view["spriteOffset"]
        y, x = np.indices(depth.shape) + 0.5
        u = (x + left) * scale / 64
        v = (y + bottom - depth.shape[0]) * scale / 32
        factor = 254 / (5 - 2 / 102)
        a, b = side + front, side - front
        along = (3 * (4 - depth / factor) + v) / 4
        right = along * a + u * b > 0
        for index, tile in enumerate(posts):
            p = 3 * index - 1.5
            shift = p * a
            part = Image.fromarray(color)
            part.putalpha(Image.fromarray(np.where(right == index, color[:, :, 3], 0).astype("uint8")))
            rect = part.getbbox()
            z = Image.fromarray((depth + shift * factor).clip(0, 254).round().astype("uint8")).convert("RGB")
            name = f"post-{index}-{view['direction']}-{view['zoom']}"
            part.crop(rect).save(work / (name + ".png"))
            z.crop(rect).save(work / (name + "-z.png"))
            tile.append(
                dict(
                    view,
                    image=name + ".png",
                    depth=name + "-z.png",
                    spriteOffset=[
                        left + rect[0] - round(64 * p * b / scale),
                        bottom - depth.shape[0] + rect[3] - round(32 * shift / scale),
                    ],
                )
            )
    return posts


def compile_arch(name):
    baker.tools["views"] = registered_views
    frames = baker.family({"arch": name})["arch"]
    left, right = supports(frames)
    icon = baker.preview[name, 16].copy()
    icon.thumbnail((40, 40), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (40, 40))
    canvas.paste(icon, ((40 - icon.width) // 2, (40 - icon.height) // 2))
    canvas.save(work / "arch-icon.png")
    catalog = json.loads(Path(__file__).with_name("catalog.json").read_text())
    arch = dict(
        file="WeddingArch",
        template="Sculptures.iff",
        templateObject="0xb346903c",
        guid="0xec51d000",
        linkTemplate=True,
        price=500,
        **catalog,
        catalogIcon="arch-icon.png",
        tileLayout=[
            dict(guid="0xec51d001", x=0, y=0, fields=dict(BaseGraphicID=300)),
            dict(guid="0xec51d002", x=3, y=0, fields=dict(BaseGraphicID=301)),
        ],
        fields=dict(NumGraphics=1, FunctionFlags=32, FunctionSubsort=16),
        graphics=dict(groups=[300], views=left, variants=[dict(group=301, views=right)]),
    )
    spec = work / "arch.json"
    spec.write_text(json.dumps(dict(packID="plumbob.weddings", objects=[arch])))
    with tempfile.TemporaryDirectory(dir=work) as temp:
        dest = Path(temp) / "compiled"
        subprocess.run(
            [
                "dotnet",
                str(root / "native/SimsSimulation/bin/Release/net9.0/SimsSimulation.dll"),
                "--compile-object",
                str(spec),
                str(root / "runtime/game"),
                str(dest),
            ],
            check=True,
        )
        (resource,) = (dest / "files/Downloads").rglob("*.iff")
        target = Path(__file__).with_name("WeddingArch.iff")
        shutil.copyfile(resource, target)
        print(target, target.stat().st_size)


if __name__ == "__main__":
    compile_arch(sys.argv[1] if len(sys.argv) > 1 else "wedding-arch")
