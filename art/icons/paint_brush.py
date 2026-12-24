"""The paint brush: its shortcut's two icons, dark, and the tool in the hand, white, as the game's own planners.

    python art/icons/paint_brush.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "solarpunk/graphics/icons/shortcuts"
BIG = 1024


def glyph():
    """A wide flat brush, upright with a drip, then leaned."""
    g = Image.new("L", (BIG, BIG))
    d = ImageDraw.Draw(g)
    d.rounded_rectangle((452, 60, 572, 430), 60, 255)                      # handle
    d.ellipse((490, 100, 534, 144), 0)                                     # its hole
    d.polygon(((452, 330), (572, 330), (640, 470), (384, 470)), 255)
    d.rounded_rectangle((300, 455, 724, 600), 28, 255)                     # ferrule
    d.rectangle((300, 632, 724, 860), 255)                                 # bristles
    for x, y in ((300, 900), (406, 960), (512, 890), (618, 940)):          # their uneven ends
        d.rounded_rectangle((x, 800, x + 106, y), 34, 255)
    return g.rotate(-38, Image.BICUBIC)


g = glyph()
box = g.getbbox()
side = max(box[2] - box[0], box[3] - box[1])
cx, cy = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
g = g.crop((cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2))
for size, name, tone in ((56, "x56", 28), (24, "x24", 28), (64, "tool", 255)):
    room = round(size * .86)
    a = Image.new("L", (size, size))
    a.paste(g.resize((room, room), Image.LANCZOS), ((size - room) // 2,) * 2)
    Image.merge("RGBA", [Image.new("L", (size, size), tone)] * 3 + [a]).save(OUT / f"paint-brush-{name}.png", optimize=True)
