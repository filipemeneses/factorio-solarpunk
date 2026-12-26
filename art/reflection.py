"""A building's shape in water, as the game's own machines have one: a small red silhouette, upside down, which the game's water breaks up.

    python art/reflection.py solarpunk-biogas-generator 3 -base -anim           its depth in tiles, then the sheets that together make the outline; writes <name>-reflection.png
    python art/reflection.py solarpunk-warm-engine 5 -base -anim and 3 -east-base -east-anim      one that lies two ways: both on one sheet, for `variation_count = 2`

Vanilla's are a tenth of the sheets' size, drawn at scale 5, and purely red: the game only reads how much of a pixel is covered. Needs Pillow.
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageFilter

GRAPHICS = Path(__file__).resolve().parents[1] / "solarpunk/graphics"


def sheet(name, part):
    """One picture of a sheet on a wide canvas whose middle is the building's middle."""
    suffix, _, frame = part.partition(":")
    path = GRAPHICS / f"entity/{name}/{name}{suffix}.png"
    text = path.with_suffix(".lua").read_text(encoding="utf-8")
    w, h, columns = (int(re.search(rf"\b{key}\s*=\s*(\d+)", text)[1]) for key in ("width", "height", "line_length"))
    x, y = (float(v) * 2 for v in re.search(r"by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)", text).groups())
    scale = re.search(r"\bscale = ([\d.]+)", text)
    size, n = float(scale[1]) * 2 if scale else 1, int(frame or 0)
    left, top = n % columns * w, n // columns * h
    picture = Image.open(path).convert("RGBA").crop((left, top, left + w, top + h)).resize((round(w * size), round(h * size)), Image.BICUBIC)
    out = Image.new("RGBA", (1600, 1600))                         # wide enough for the big wind turbine, ten tiles tall
    out.alpha_composite(picture, (round(800 + x - picture.width / 2), round(800 + y - picture.height / 2)))
    return out


def upside_down(name, tiles, *parts):
    """The shape in water at a tenth of its size, on a canvas of 160 x 320 whose (80, 80) is the building's middle."""
    whole = Image.new("RGBA", (1600, 1600))
    for part in parts:
        whole.alpha_composite(sheet(name, part))
    solid = whole.getchannel("A").point(lambda a: 255 * (a > 150))
    left, top, right, bottom = solid.getbbox()
    axis = int(tiles) * 16                                        # vanilla's fold half way between the middle of the tiles and their front edge
    mirrored = Image.new("L", (1600, 3200))
    mirrored.paste(solid.crop((left, top, right, bottom)).transpose(Image.FLIP_TOP_BOTTOM), (left, 800 + 2 * axis - (bottom - 800)))
    return mirrored.filter(ImageFilter.GaussianBlur(8)).resize((160, 320), Image.BOX)


def main(name, *args):
    cut = [-1, *(i for i, a in enumerate(args) if a == "and"), len(args)]
    ways = [upside_down(name, *args[i + 1:j]) for i, j in zip(cut, cut[1:])]
    boxes = [small.point(lambda a: 255 * (a > 4)).getbbox() for small in ways]
    x0, y0, x1, y1 = (f(box[i] for box in boxes) for i, f in enumerate((min, min, max, max)))
    w, h = (x1 - x0 + 5) // 4 * 4, (y1 - y0 + 5) // 4 * 4             # sides in fours
    x0, y0 = (x0 + x1 - w) // 2, (y0 + y1 - h) // 2
    mask = Image.new("L", (w * len(ways), h))
    for i, small in enumerate(ways):
        mask.paste(small.crop((x0, y0, x0 + w, y0 + h)), (i * w, 0))
    out = Image.merge("RGBA", (mask.point(lambda a: 255), *(Image.new("L", mask.size) for _ in "gb"), mask))
    out.save(GRAPHICS / f"entity/{name}/{name}-reflection.png", optimize=True)
    print(f"width = {w}, height = {h}, shift = {{{(x0 + w / 2 - 80) * 10 / 64:.3f}, {(y0 + h / 2 - 80) * 10 / 64:.3f}}}, scale = 5, variation_count = {len(ways)}")


if __name__ == "__main__":
    main(*sys.argv[1:])
