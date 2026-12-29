#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path
import re
import sys

from e2e_parity_suite import decode_png_rgb

COUNTER_FRONT = (1505, 815, 1620, 880)


def check_contact_shadows(capture: Path) -> str | None:
    width, height, rgb = decode_png_rgb(capture)
    if (width, height) != (2560, 1916):
        return f"contact shading fixture requires a 2560x1916 drawable, got {width}x{height}"
    x0, y0, x1, y1 = COUNTER_FRONT
    darkest = min(sum(rgb[(y * width + x) * 3:(y * width + x) * 3 + 3]) / (3 * 255)
                  for y in range(y0, y1) for x in range(x0, x1))
    print(f"Counter contact shading: {darkest:.3f} light remaining")
    if darkest < 0.74:
        return f"counter contact band is too dark: {darkest:.3f} light remaining (minimum 0.74)"
    if darkest >= 0.99:
        return "counter contact shading disappeared"
    return None


def check_bed_pan(shots: Path, zoom: str, original: tuple[int, int, bytearray],
                  cx: int, cy: int, scale: float) -> str | None:
    width, height, rgb = original
    left, right = cx - round(120 * scale), cx + round(116 * scale)
    top, bottom = cy - round(184 * scale), cy + round(48 * scale)
    if left < 0 or top < 0 or right >= width or bottom >= height:
        return f"bed outside the {zoom} pan comparison"
    for suffix, shift in (("pan", 1), ("return", 0)):
        w, h, moved = decode_png_rgb(shots / f"foundation-shadow-bed-{zoom}-{suffix}.png")
        if (w, h) != (width, height):
            return "drawable size changed during the bed pan"
        offset = 3 * shift * (width + 1)
        changed = peak = 0
        for row in range(top, bottom):
            start = (row * width + left) * 3
            for i in range(start, start + 3 * (right - left), 3):
                jump = max(abs(rgb[j] - moved[j + offset]) for j in range(i, i + 3))
                changed += jump > 12
                peak = max(peak, jump)
        print(f"Bed {zoom} {suffix} after alignment: {changed} pixels over 12, peak {peak}")
        if changed > 2 or peak > 40:
            return f"bed shimmered during the {zoom} {suffix}"
    return None


def check_bed_shadow(shots: Path, log: str) -> str | None:
    centres = re.findall(r"centered ground tile 22,21 at (\d+),(\d+)", log)
    if len(centres) != 3:
        return "missing camera positions for the raised bedroom"
    ratios = []
    pillow_ratios = []
    for (zoom, factor), (x, y) in zip((("medium", 1), ("far", 0.5), ("farthest", 0.33)), centres):
        original = decode_png_rgb(shots / f"foundation-shadow-bed-{zoom}.png")
        width, height, rgb = original
        scale = factor * width / 2320
        cx, cy = int(x), int(y)
        if not (30 * scale <= cx < width - 8 * scale and 159 * scale <= cy < height - 63 * scale):
            return f"raised bedroom is outside the {zoom} capture"

        def carpet(offset: int) -> float:
            left = cx - round(30 * scale)
            right = cx - round(2 * scale)
            top = cy + round((offset - 7) * scale)
            bottom = cy + round((offset + 7) * scale)
            total = sum(sum(rgb[(row * width + left) * 3:(row * width + right) * 3]) for row in range(top, bottom))
            return total / ((bottom - top) * (right - left))

        def sheet(top: int, bottom: int) -> float:
            total = count = 0
            for col in range(cx - round(28 * scale), cx + round(8 * scale)):
                centre = cy - 0.5 * (col + 0.5 - cx)
                for row in range(round(centre - top * scale), round(centre - bottom * scale)):
                    start = 3 * (row * width + col)
                    r, g, b = rgb[start:start + 3]
                    if r > b + 5 and r + g + b > 243:
                        total += r + g + b
                        count += 1
            return total / count if count else 0

        under, open_floor = carpet(11), carpet(56)
        if open_floor <= 0 or under >= open_floor * 0.85:
            return f"missing bed shadow at {zoom} zoom (under bed {under:.1f}, open carpet {open_floor:.1f})"
        ratios.append(under / open_floor)
        contact, exposed = sheet(154, 131), sheet(125, 113)
        if not contact or not exposed:
            return f"could not locate the sheet below the pillow at {zoom} zoom"
        if contact >= exposed * 0.95:
            return f"pillow shadow disappeared at {zoom} zoom (sheet brightness {contact / exposed:.3f})"
        pillow_ratios.append(contact / exposed)
        if zoom != "medium":
            error = check_bed_pan(shots, zoom, original, cx, cy, scale)
            if error:
                return error
    print("Bed shadow at medium, far and farthest zoom", *(f"{ratio:.3f}" for ratio in ratios))
    print("Pillow shadow at medium, far and farthest zoom", *(f"{ratio:.3f}" for ratio in pillow_ratios))
    if max(ratios) - min(ratios) > 0.1:
        return "bed shadow changes strength across zoom levels"
    return None


def check_cactus_edge(shots: Path, log: str) -> str | None:
    centre = re.search(r"centered ground tile 21,27 at (\d+),(\d+)", log)
    if not centre:
        return "missing camera position for the cactus"
    width, height, rgb = decode_png_rgb(shots / "foundation-shadow-cactus.png")
    cx, cy = map(int, centre.groups())
    scale = 4 * width / 2320
    if not (78 * scale <= cx < width - 10 * scale and 55 * scale <= cy < height - 35 * scale):
        return "cactus or lowered wall outside capture"

    def blue(x: int, y: int) -> int:
        return rgb[3 * (y * width + x) + 2]

    edge = floor = 0
    for x in range(cx - round(10 * scale), cx + round(10 * scale) + 1):
        for y in range(cy + round(6 * scale), cy + round(25 * scale)):
            if blue(x, y) > rgb[3 * (y * width + x)]:
                edge += max(blue(x, y + j) for j in range(max(1, round(scale))))
                floor += blue(x, y + round(6 * scale))
                break
        else:
            return "could not find the blue tile below the terracotta pot"
    if floor <= 0 or edge > 1.03 * floor:
        return "bright halo under the cactus"
    brightest = max(
        blue(x, round(cy - 68.5 * scale + (cx - x) * 0.5) + dy)
        for x in range(cx - round(78 * scale), cx - round(37 * scale))
        for dy in range(-round(4 * scale), round(4 * scale))
    )
    print(f"Cactus edge relative to floor {edge / floor:.3f}, wall edge peak blue {brightest}")
    if brightest > 135:
        return "bright pixels on the lowered wall next to the cactus"
    return None


if __name__ == "__main__":
    sys.exit(check_contact_shadows(Path(sys.argv[1]).resolve()))
