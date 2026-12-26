"""Copies the packed solar rover and its wreck from factorio-art into the mod, renamed, and makes its reflection in water.

    python art/import_rover.py KIT        KIT: a checkout of factorio-art, after `kit.py all` on examples/solar-rover and its glass.py (see its README)

It halves the shadow and clears the lamps' black as art/shrink_sheets.py does, for the rover alone. The graphics.lua is the mod's own: it lights the lamps
only with the headlights and adds the wreck.
"""
import re
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

import shrink_sheets

KIT, TO = Path(sys.argv[1]), Path(__file__).resolve().parent.parent / "solarpunk/graphics/entity/solarpunk-solar-rover"
NEW = "solarpunk-solar-rover"


def take(folder, name, layer, new):
    text = (folder / f"{name}-{layer}.lua").read_text(encoding="utf-8")
    found = [folder / f"{name}-{layer}{end}" for end in re.findall(r'"(-\d+\.png)"', text) or [".png"]]      # an older pack may have left others
    for old in [*TO.glob(f"{new}.png"), *TO.glob(f"{new}-[0-9].png")]:
        old.unlink()
    for png in found:
        shutil.copyfile(png, TO / png.name.replace(f"{name}-{layer}", new))
    (TO / f"{new}.lua").write_text(text, encoding="utf-8", newline="\n")
    print(new, [Image.open(TO / p.name.replace(f"{name}-{layer}", new)).size for p in found])


rover = KIT / "mods/fa-solar-rover/graphics/entity/fa-solar-rover"
for layer in ("main", "mask", "shadow", "glow"):
    take(rover, "fa-solar-rover", layer, f"{NEW}-{layer}")
wreck = rover.with_name("fa-solar-rover-remnants")
take(wreck, "fa-solar-rover-remnants", "main", f"{NEW}-remnants")
take(wreck, "fa-solar-rover-remnants", "mask", f"{NEW}-remnants-mask")

shrink_sheets.shrink_sheet("solar-rover/shadow", shrink_sheets.SHADOW)
for png in sorted(TO.glob(f"{NEW}-glow*.png")):
    shrink_sheets.clear_black(png)

# As vanilla's car: a soft red shape, 20 x 24, drawn five times as large, that the engine turns with the vehicle. One pixel is ten of the sheet's.
text = (TO / f"{NEW}-main.lua").read_text(encoding="utf-8")
w, h = (int(re.search(rf"\b{k} = (\d+)", text)[1]) for k in ("width", "height"))
north = Image.open(next(iter(sorted(TO.glob(f"{NEW}-main*.png"))))).convert("RGBA").crop((0, 0, w, h)).getchannel("A")
sheet = Image.new("L", (200, 240))
sheet.paste(north, ((200 - w) // 2, (240 - h) // 2))
a = np.asarray(sheet.filter(ImageFilter.GaussianBlur(13)).resize((20, 24), Image.BOX))
out = np.zeros((24, 20, 4), np.uint8)
out[..., 0], out[..., 3] = 255, a
Image.fromarray(out, "RGBA").save(TO / f"{NEW}-reflection.png", optimize=True)
