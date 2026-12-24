"""Bring the biogas digester's sheets into the mod, with drum pictures that can lie over the building.

    python art/make_digester_levels.py <folder of the packed fa-biogas-digester sheets>

The art kit packs the pit and its stirrer (`base`, `anim`) apart from the drum, which has 16 heights
(`level`, `shadow`). A build preview or a ghost can only show what is in the prototype, so the
prototype draws the digester whole, with its drum at the bottom (`empty`), and
scripts/biogas-digester.lua draws the drum's real height over that. Each picture of a height must
therefore also hide `empty`: wherever that shows, this puts the pit back under the drum. The stirrer
keeps turning, so its pixels are left out; it looks the same from every side, so one sheet serves all. A bit of the hose hangs over open ground, where there is
no pit to put back, so `empty` goes without it: only previews and ghosts miss those few pixels.
Prints how far the result is from the real picture. Needs numpy and Pillow.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SOURCE = Path(sys.argv[1])
NAME = "solarpunk-biogas-digester"
TARGET = Path(__file__).resolve().parents[1] / "solarpunk/graphics/entity" / NAME
CANVAS = 512        # sheet pixels, with the digester's centre in the middle
LEVELS, LOOP = 16, 48


class Sheet:
    def __init__(self, layer):
        self.text = (SOURCE / f"fa-biogas-digester{layer}.lua").read_text(encoding="utf-8")
        self.w, self.h, self.columns = (int(re.search(rf"\b{key}\s*=\s*(\d+)", self.text)[1])
                                        for key in ("width", "height", "line_length"))
        shift = re.search(r"by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)\s*\)", self.text).groups()
        x, y = (float(v) * 2 for v in shift)                # by_pixel counts 32 a tile, the sheets 64
        self.left, self.top = round(CANVAS / 2 - self.w / 2 + x), round(CANVAS / 2 - self.h / 2 + y)
        self.pixels = np.asarray(Image.open(SOURCE / f"fa-biogas-digester{layer}.png").convert("RGBA")) / 255

    def cell(self, i):
        y, x = i // self.columns * self.h, i % self.columns * self.w
        return slice(y, y + self.h), slice(x, x + self.w)

    def frame(self, i):
        out = np.zeros((CANVAS, CANVAS, 4))
        out[self.top:self.top + self.h, self.left:self.left + self.w] = self.pixels[self.cell(i)]
        return out


def over(top, under):
    a = top[..., 3:] + under[..., 3:] * (1 - top[..., 3:])
    rgb = top[..., :3] * top[..., 3:] + under[..., :3] * under[..., 3:] * (1 - top[..., 3:])
    return np.concatenate([np.divide(rgb, a, out=np.zeros_like(rgb), where=a > 0), a], axis=2)


def save(pixels, layer, text):
    Image.fromarray((pixels * 255 + .5).astype(np.uint8)).save(TARGET / f"{NAME}{layer}.png", optimize=True)
    (TARGET / f"{NAME}{layer}.lua").write_text(text, encoding="utf-8", newline="\n")


TARGET.mkdir(parents=True, exist_ok=True)
ground = np.ones((CANVAS, CANVAS, 4)) * [.42, .38, .26, 1]
for way in ("", "-east", "-south", "-west"):
    base, anim, level, shadow = (Sheet(f"{way}-{layer}") for layer in ("base", "anim", "level", "shadow"))
    pit, lowest = base.frame(0), level.frame(0)
    wheel = np.max([anim.frame(i)[..., 3] for i in range(LOOP)], axis=0) > 0
    patch = pit.copy()
    patch[(lowest[..., 3] == 0) | wheel] = 0
    empty = lowest.copy()
    least = np.min([level.frame(i)[..., 3] for i in range(LEVELS)], axis=0)
    empty[(pit[..., 3] < .98) & (least < .98)] = 0
    merged = level.pixels.copy()
    worst = 0
    built = over(empty, over(anim.frame(0), over(pit, ground)))
    for i in range(LEVELS):
        real = level.frame(i)
        done = over(real, patch)
        merged[level.cell(i)] = done[level.top:level.top + level.h, level.left:level.left + level.w]
        error = np.abs(over(done, built) - over(real, over(anim.frame(0), over(pit, ground))))[..., :3].max(axis=2)
        worst = max(worst, (error > .1).sum())
        if i == LEVELS - 1 and "--debug" in sys.argv:
            Image.fromarray((np.hstack([over(done, built), over(real, over(anim.frame(0), over(pit, ground))),
                             ground * 0 + np.dstack([error] * 3 + [error * 0 + 1])])[..., :3] * 255).astype(np.uint8)).save(f"debug{way}.png")
    save(empty[level.top:level.top + level.h, level.left:level.left + level.w], f"{way}-empty",
         re.sub(r"line_length = \d+", "line_length = 1", level.text))
    save(merged, f"{way}-level", level.text)
    for sheet, layer in ((base, "base"), (anim, "anim"), (shadow, "shadow")):
        if layer == "anim" and way:
            continue
        save(sheet.pixels, f"{way}-{layer}", sheet.text)
    print(f"{NAME}{way}: at most {worst} pixels a frame off by more than a tenth")
