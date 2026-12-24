"""Bake the 3x3 solar furnace's working light on its own body, as vanilla's electric furnace does.

    python art/make_furnace_light.py

The electric furnace draws three working layers: its glowing heater, a dim orange light on its own
studs, frame and body (`electric-furnace-light.png`, draw_as_glow, so it shows by day too) and a
pool of light on the ground (draw_as_light, night only). The art kit renders the furnace's fire
light, reflected by the model, into one `-service` sheet that the game draws as light, so by day
the body never catches it. This keeps the part of that sheet that falls on the body (the base
sprite's own pixels; the ground around it is left out) and writes it, brightened, as
`solarpunk-solar-furnace-light.png` with its .lua sidecar. Like vanilla's, the light is strongest
round the mouth and fades away from it, and it leaves the opening itself to the glow sheet (adding
onto it washed the opening's orange out to pale yellow); a soft cap keeps the chute under the
mouth from turning yellow-white. The prototype draws it as glow over the heater's own glow, in the
visualisation that flickers.

Run it after copying a new build of the sheets from factorio-art.
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

ENTITY = Path(__file__).resolve().parents[1] / "solarpunk/graphics/entity/solarpunk-solar-furnace"
NAME = "solarpunk-solar-furnace"
GAIN = 2.6          # the light on the body, times the rendered spill: about vanilla's brightness
CAP = 0.7           # the brightest it gets, approached softly
REACH = 48          # sheet pixels from the mouth at which the light has halved


def sidecar(layer):
    """Frame size and shift (in pixels of the sheet) from a packer's .lua sidecar."""
    text = (ENTITY / f"{NAME}-{layer}.lua").read_text(encoding="utf-8")
    w = int(re.search(r"\bwidth\s*=\s*(\d+)", text)[1])
    h = int(re.search(r"\bheight\s*=\s*(\d+)", text)[1])
    sx, sy = map(float, re.search(r"util\.by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)\s*\)", text).groups())
    return w, h, sx * 2, sy * 2       # by_pixel counts 32 a tile; these sheets have 64


def under(layer, values, shape, at):
    """`values` (a sheet of `layer`) under each pixel of a sheet of `shape` at shift `at`: both are
    centred on their shifts. Zero where the sheets don't overlap."""
    sw, sh, sx, sy = at
    bw, bh, bx, by = sidecar(layer)
    out = np.zeros(shape)
    ox = round(sx - sw / 2 - (bx - bw / 2))
    oy = round(sy - sh / 2 - (by - bh / 2))
    y0, x0 = max(0, -oy), max(0, -ox)
    y1, x1 = min(sh, bh - oy), min(sw, bw - ox)
    out[y0:y1, x0:x1] = values[y0 + oy:y1 + oy, x0 + ox:x1 + ox]
    return out


def sheet(layer, mode):
    w, h = sidecar(layer)[:2]
    with Image.open(ENTITY / f"{NAME}-{layer}.png") as im:
        return np.asarray(im.convert(mode), dtype=float)[:h, :w] / 255


def main():
    at = sidecar("service")
    sw, sh, sx, sy = at
    spill = sheet("service", "RGB")
    body = under("base", sheet("base", "RGBA")[..., 3], (sh, sw), at)
    glow = under("glow", sheet("glow", "RGB").max(axis=2), (sh, sw), at)
    opening = np.clip((glow - 0.15) / 0.35, 0, 1)      # the glowing opening, feathered
    opening[:round(sh / 2 - sy)] = 0                   # not the lens's spot and beam, behind the furnace's middle
    ys, xs = np.nonzero(opening > 0.5)
    cy, cx = ys.mean(), xs.mean()
    y, x = np.mgrid[:sh, :sw]
    fade = 1 / (1 + ((x - cx) ** 2 + (y - cy) ** 2) / REACH ** 2)
    raw = spill * (body * (1 - opening) * fade)[..., None] * GAIN
    light = CAP * (1 - np.exp(-raw / CAP))
    Image.fromarray((light * 255 + 0.5).astype(np.uint8), "RGB").save(ENTITY / f"{NAME}-light.png", optimize=True)
    (ENTITY / f"{NAME}-light.lua").write_bytes((
        "-- Written by art/make_furnace_light.py from the -service and -base sheets: the fire's light on\n"
        "-- the furnace's own body, drawn as glow (vanilla's electric-furnace-light).\n"
        "return\n{\n"
        f"  width = {sw},\n  height = {sh},\n"
        f"  shift = util.by_pixel( {sx / 2:.1f}, {sy / 2:.1f}),\n"
        "  line_length = 1,\n}\n").encode())
    lit = light.max(axis=2)
    print(f"{NAME}-light.png: {sw}x{sh}, {np.count_nonzero(lit > 4 / 255)} lit pixels, peak {lit.max():.2f}")


if __name__ == "__main__":
    main()
