"""An item icon made of the building's own sheets in the mod, as vanilla's machines are: 64 px with its three smaller sizes beside it.

    python art/icons/sheet_icon.py solarpunk-biogas-generator -base -anim:8      sheets from the back to the front, `:8` for the ninth picture

Run it again after new art. Good for a building about as wide as it is high; a long one needs a short model of its own. Needs Pillow.
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

GRAPHICS = Path(__file__).resolve().parents[2] / "solarpunk/graphics"
SHARPEN = {64: 60, 32: 80, 16: 60, 8: 0}
FILL = 62 / 64                                     # vanilla's machines all but touch the edges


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
    out = Image.new("RGBA", (800, 800))
    out.alpha_composite(picture, (round(400 + x - picture.width / 2), round(400 + y - picture.height / 2)))
    return out


def main(name, *parts):
    whole = Image.new("RGBA", (800, 800))
    for part in parts:
        whole.alpha_composite(sheet(name, part))
    whole = whole.crop(whole.getchannel("A").point(lambda a: 255 * (a > 90)).getbbox())      # without the soft shade on the ground
    out, x = Image.new("RGBA", (120, 64)), 0
    for size, amount in SHARPEN.items():
        k = size * FILL / max(whole.size)
        small = whole.convert("RGBa").resize((max(1, round(whole.width * k)), max(1, round(whole.height * k))), Image.LANCZOS).convert("RGBA")
        small = ImageEnhance.Brightness(small.filter(ImageFilter.UnsharpMask(1, amount, 1))).enhance(1.15)
        out.alpha_composite(small, (x + (size - small.width) // 2, (size - small.height) // 2))
        x += size
    out.save(GRAPHICS / f"icons/{name.removeprefix('solarpunk-')}.png", optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
