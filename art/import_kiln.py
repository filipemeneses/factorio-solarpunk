"""Copies the packed solar kiln and its wreck from factorio-art into the mod, renamed.

    python art/import_kiln.py KIT         KIT: a checkout of factorio-art, after the build steps in its examples/solar-kiln/README.md

The lens swings the same way there and back, so its two sheets keep one way, 33 of the 64 frames, and the kiln's own graphics.lua plays them in both. All frames lie
on one row, which packs best. The heat in the mouth is a sheet of its own, simulated by the kit's make_heat.py.
Its shape in water: python art/reflection.py solarpunk-solar-kiln 2 -base -anim:16
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import shrink_sheets

KIT, TO = Path(sys.argv[1]), Path(__file__).resolve().parent.parent / "solarpunk/graphics/entity/solarpunk-solar-kiln"
NEW, FROM = "solarpunk-solar-kiln", KIT / "mods/fa-solar-kiln/graphics/entity/fa-solar-kiln/fa-solar-kiln"
WRECK = KIT / "mods/fa-solar-kiln/graphics/entity/fa-solar-kiln-remnants/fa-solar-kiln-remnants"


def take(source, layer, new, frames=(0,)):
    text = Path(f"{source}-{layer}.lua").read_text(encoding="utf-8")
    w, h, line = (int(re.search(rf"\b{k} = (\d+)", text)[1]) for k in ("width", "height", "line_length"))
    old = Image.open(f"{source}-{layer}.png").convert("RGBA")
    cut = lambda i: old.crop((i % line * w, i // line * h, i % line * w + w, i // line * h + h))
    out = Image.new("RGBA", (w * len(frames), h))
    for k, i in enumerate(frames):
        out.paste(cut(i), (k * w, 0))
    a = np.array(out)
    a[a[..., 3] == 0] = 0                                                  # colours nobody sees
    Image.fromarray(a, "RGBA").save(TO / f"{NEW}-{new}.png", optimize=True)
    (TO / f"{NEW}-{new}.lua").write_text(re.sub(r"line_length = \d+", f"line_length = {len(frames)}", text), encoding="utf-8", newline="\n")
    print(new, out.size)


for old in TO.glob("*"):
    if not old.name.endswith(("-graphics.lua", "-reflection.png")):
        old.unlink()
swing = [(48 + k) % 64 for k in range(33)]                                 # from one end of the swing to the other
take(FROM, "base", "base")
take(FROM, "anim", "anim", swing)
take(FROM, "shimmer", "sun", swing)
take(FROM, "shadow", "shadow")
take(FROM, "heat", "heat", range(48))
take(FROM, "service", "light")
take(FROM, "frozen", "frozen")
take(WRECK, "main", "remnants")
shrink_sheets.clear_haze(TO / f"{NEW}-shadow.png")
for layer in ("heat", "sun", "light"):
    shrink_sheets.clear_black(TO / f"{NEW}-{layer}.png")
