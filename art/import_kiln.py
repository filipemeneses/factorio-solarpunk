"""Copies the packed solar kiln or solar furnace and its wreck from factorio-art into the mod, renamed.

    python art/import_kiln.py KIT [furnace]         KIT: a checkout of factorio-art, after the build steps in its examples/solar-kiln/README.md or examples/solar-furnace-steel/README.md

The lens swings the same way there and back, so its two sheets keep one way, 33 of the 64 frames, and the kiln's own graphics.lua plays them in both. All frames lie
on one row, which packs best. The heat in the mouth is a sheet of its own, simulated by the kit's make_heat.py.
Its shape in water: python art/reflection.py solarpunk-solar-kiln 2 -base -anim:16        (solarpunk-solar-furnace 3)
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

import shrink_sheets

KIT, (NEW, OLD) = Path(sys.argv[1]), ("solarpunk-solar-furnace", "fa-solar-furnace-steel") if sys.argv[2:] == ["furnace"] else ("solarpunk-solar-kiln", "fa-solar-kiln")
TO = Path(__file__).resolve().parent.parent / "solarpunk/graphics/entity" / NEW
FROM, WRECK = (KIT / f"mods/{OLD}/graphics/entity/{name}/{name}" for name in (OLD, OLD + "-remnants"))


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
if NEW.endswith("furnace"):                                                # its light stays out of the opening: on top of the heat it washed the orange out to pale yellow
    read = lambda layer: (Image.open(TO / f"{NEW}-{layer}.png").convert("RGBA"), (TO / f"{NEW}-{layer}.lua").read_text(encoding="utf-8"))
    (light, about), (heat, side) = read("light"), read("heat")
    at = [[float(v) * 2 for v in re.search(r"by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)", t).groups()] for t in (about, side)]
    w, h = (int(re.search(rf"\b{k} = (\d+)", side)[1]) for k in ("width", "height"))
    mouth = Image.new("L", light.size)
    mouth.paste(heat.crop((0, 0, w, h)).convert("RGB").getchannel("R").point(lambda v: 255 if v > 90 else 0),
                (round(light.width / 2 + at[1][0] - at[0][0] - w / 2), round(light.height / 2 + at[1][1] - at[0][1] - h / 2)))
    keep = 1 - .85 * np.asarray(mouth.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
    a = np.asarray(light).astype(np.float32)
    a[..., :3] *= keep[..., None]
    Image.fromarray(a.round().astype(np.uint8), "RGBA").save(TO / f"{NEW}-light.png", optimize=True)
for layer in ("heat", "sun", "light"):
    shrink_sheets.clear_black(TO / f"{NEW}-{layer}.png")
