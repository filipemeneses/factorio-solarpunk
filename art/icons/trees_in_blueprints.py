"""The switch that takes trees along in blueprints: a fir inside the dashed frame of the game's own planners.

    python art/icons/trees_in_blueprints.py

Drawn at 16x and scaled down. The 24 px version is a drawing of its own, with fewer and thicker parts, as the game's are.
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "solarpunk/graphics/icons/shortcuts"
K, INK = 16, 29


def glyph(size):
    g = Image.new("L", (size * K, size * K))
    d = ImageDraw.Draw(g)
    box = lambda x0, y0, x1, y1: d.rectangle([x0 * K, y0 * K, x1 * K - 1, y1 * K - 1], fill=255)
    if size == 56:
        edge, thick, dashes = 4, 4, ((4, 14), (23, 33), (42, 52))
        x, foot, w, h, stem, tiers = 28, 46, 26, 35, 5, 3
    else:
        edge, thick, dashes = 0, 2, ((0, 6), (18, 24))
        x, foot, w, h, stem, tiers = 12, 21, 15, 18, 3, 2
    for a, b in dashes:
        for near, far in ((edge, edge + thick), (size - edge - thick, size - edge)):
            box(a, near, b, far)
            box(near, a, far, b)
    trunk = h * .16
    each = (h - trunk) / (tiers * .62 + .38)             # each tier overlaps the one above by 38%
    for i in range(tiers):
        top, half = foot - h + i * each * .62, w / 2 * (.62 + .38 * i / (tiers - 1))
        d.polygon([(x * K, top * K), ((x + half) * K, (top + each) * K), ((x - half) * K, (top + each) * K)], fill=255)
    box(x - stem / 2, foot - trunk - 1, x + stem / 2, foot)
    return g


for size in (56, 24):                                    # each with its half size beside it, as the game's have
    sheet = Image.new("RGBA", (size * 3 // 2, size), (INK, INK, INK, 0))
    for n, at in ((size, 0), (size // 2, size)):
        art = Image.new("RGBA", (n, n), (INK, INK, INK, 0))
        art.putalpha(glyph(size).resize((n, n), Image.BOX))
        sheet.paste(art, (at, 0))
    sheet.save(OUT / f"trees-in-blueprints-x{size}.png", optimize=True)
