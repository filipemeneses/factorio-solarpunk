"""Size, grade and pack the renders of icon_studio.py into 120 x 64 icons with mipmaps.

    python art/icons/grade.py RENDER_DIR OUT_DIR [TECHNOLOGY_DIR]

Those in TECHNOLOGY are written there instead, at 256 px and under the name it gives.

Buildings are graded softer than tiles: they carry more detail. Those in SHADOW stand on a soft dark
shadow, as vanilla's car and small poles do.

The solar canopy's icon has pictures of its own at 32 and 16 px, which this script would lose: factorio-art's
examples/solar-canopy/pack.py puts it together.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

BLACK, WHITE, GAMMA = .015, .93, .98     # levels; vanilla's icons run from near black to about 200-215
SHARPEN = {64: 70, 32: 60, 16: 40, 8: 0}
BUILDINGS = {"planter-box", "rainwater-collector", "lamp-post-pole", "wind-pole", "wind-turbine", "wind-turbine-2", "timber-wind-turbine",
             "solar-kiln", "solar-furnace", "sunflower-tracker", "solar-rover", "restoration-port", "solar-locomotive", "charging-post",
             "biogas-digester", "biogas-generator", "timber-canopy", "solar-canopy", "timber-bench", "timber-fence",
             "timber-fence-gate", "timber-wall", "timber-wall-gate", "timber-signpost", "garden-pond-rectangle", "garden-pond-bean", "garden-pond-round", "sun-lily", "sprinkler", "warm-pool", "daisugi-grove", "daisugi-grove-technology"}
SHADOW = {"lamp-post-pole", "wind-pole", "solar-rover", "charging-post", "timber-canopy", "solar-canopy", "timber-bench",
          "timber-fence", "timber-fence-gate", "timber-wall", "timber-wall-gate", "timber-signpost"}

BENCHES = {"bench-painted", "bench-iron", "bench-pipes", "bench-willow", "bench-glass"} # the timber bench's looks, for its window
BUILDINGS |= BENCHES
SHADOW |= BENCHES

TECHNOLOGY = {"daisugi-grove-technology": "daisugi-grove"}
# Icons with a grade of their own: black and white points, saturation, and a blur in px in place of the sharpening.
# The port is set against the roboport and offshore pump: near-black shadows, strong colour and soft edges.
GRADES = {"restoration-port": (.21, .80, 1.2, .45), "daisugi-grove": (.07, .88, 1.15, 0)}


def resize(a, w, h):
    return np.stack([np.asarray(Image.fromarray(a[..., i]).resize((w, h), Image.LANCZOS)) for i in range(4)], -1)


def main(src, out, tech=None):
    Path(out).mkdir(parents=True, exist_ok=True)
    for p in sorted(Path(src).glob("*.png")):
        building = p.stem in BUILDINGS
        black, white, sharp = (.05, .87, .65) if building else (BLACK, WHITE, 1)
        saturation, blur = 1, 0
        if p.stem in GRADES:
            black, white, saturation, blur = GRADES[p.stem]
        a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255
        ys, xs = np.where(a[..., 3] > .5)
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        a[..., :3] = np.clip((a[..., :3] - black) / (white - black), 0, 1) ** GAMMA
        grey = a[..., :3] @ np.float32([.299, .587, .114])
        a[..., :3] = np.clip(grey[..., None] + (a[..., :3] - grey[..., None]) * saturation, 0, 1)
        a[..., :3] *= a[..., 3:]                     # premultiplied, so edges take no dark fringe
        k = (61 if building else 60) / max(a.shape[:2])
        sheet, x = Image.new("RGBA", (120, 64)), 0
        for s in (256,) if p.stem in TECHNOLOGY else (64, 32, 16, 8):
            h, w = (max(1, round(n * k * s / 64)) for n in a.shape[:2])
            b = np.clip(resize(a, w, h), 0, 1)
            pad = np.pad(b, ((2, 2), (2, 2), (0, 0)))    # the edge's own colour, carried past the outline
            soft = sum(pad[y:y + h, c:c + w] for y in range(5) for c in range(5))
            rgb = np.clip(b[..., :3] + soft[..., :3] / np.maximum(soft[..., 3:], 1e-3) * (1 - b[..., 3:]), 0, 1)
            im = Image.fromarray((rgb * 255 + .5).astype(np.uint8))
            if blur:
                im = im.filter(ImageFilter.GaussianBlur(blur * (s / 64) ** .5))
            else:
                im = im.filter(ImageFilter.UnsharpMask(1, round(SHARPEN.get(s, 40) * sharp), 0))
            im.putalpha(Image.fromarray((b[..., 3] * 255 + .5).astype(np.uint8)))
            cell = Image.new("RGBA", (s, s))
            cell.paste(im, ((s - w) // 2, (s - h) // 2))
            if p.stem in SHADOW:
                dark = Image.new("L", (s, s))
                dark.paste(cell.getchannel("A"), (round(s / 32), round(s / 32)))
                dark = dark.filter(ImageFilter.GaussianBlur(s / 22)).point(lambda v: v * .6)
                under = Image.new("RGBA", (s, s))
                under.putalpha(dark)
                cell = Image.alpha_composite(under, cell)
            if s == 256:
                cell.save(Path(tech) / f"{TECHNOLOGY[p.stem]}.png", optimize=True)
                break
            sheet.paste(cell, (x, 0))
            x += s
        else:
            sheet.save(Path(out) / p.name)


if __name__ == "__main__":
    main(*sys.argv[1:4])
