"""The Biogas research picture, made of the mod's own sprites: a full digester behind a generator.

    python art/icons/biogas_technology.py     run it again after new art for either building. Needs Pillow and numpy
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

GRAPHICS = Path(__file__).resolve().parents[2] / "solarpunk/graphics"
CANVAS = 1024                                    # sheet pixels, 64 a tile, with the digester in the middle
GENERATOR_AT = (160, 128)                        # from the digester's middle
CROP = (368, 336, 368 + 460, 336 + 460)
DIGESTER = (("-shadow", 15), ("-base", 0), ("-anim", 0), ("-level", 15))
GENERATOR = (("-east-shadow", 0), ("-east-base", 0), ("-anim", 8))


def layer(name, suffix, frame, at=(0, 0)):
    path = GRAPHICS / f"entity/{name}/{name}{suffix}.png"
    text = path.with_suffix(".lua").read_text(encoding="utf-8")
    w, h, columns = (int(re.search(rf"\b{key}\s*=\s*(\d+)", text)[1]) for key in ("width", "height", "line_length"))
    x, y = (float(v) * 2 for v in re.search(r"by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)", text).groups())
    scale = re.search(r"\bscale = ([\d.]+)", text)
    size = float(scale[1]) * 2 if scale else 1
    left, top = frame % columns * w, frame // columns * h
    picture = Image.open(path).convert("RGBA").crop((left, top, left + w, top + h)).resize((round(w * size), round(h * size)), Image.BICUBIC)
    if "shadow" in suffix:
        pixels = np.array(picture)
        pixels[..., :3], pixels[..., 3] = 0, pixels[..., 3] * .55
        picture = Image.fromarray(pixels)
    out = Image.new("RGBA", (CANVAS, CANVAS))
    out.alpha_composite(picture, (round((CANVAS - w * size) / 2 + x + at[0]), round((CANVAS - h * size) / 2 + y + at[1])))
    return out


picture = Image.new("RGBA", (CANVAS, CANVAS))
for suffix, frame in DIGESTER:
    picture.alpha_composite(layer("solarpunk-biogas-digester", suffix, frame))
for suffix, frame in GENERATOR:
    picture.alpha_composite(layer("solarpunk-biogas-generator", suffix, frame, GENERATOR_AT))
picture.resize((256, 256), Image.LANCZOS, box=CROP).save(GRAPHICS / "technology/biogas.png", optimize=True)
