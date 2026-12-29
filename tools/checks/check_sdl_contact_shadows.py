#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path
from PIL import Image

COUNTER_FRONT = (1505, 815, 1620, 880)


def check_contact_shadows(capture: Path) -> str | None:
    with Image.open(capture) as image:
        width, height = image.size
        rgb = image.convert("RGB").tobytes()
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
