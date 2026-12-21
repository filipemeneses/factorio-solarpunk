"""Pack extras_studio.py's renders into the game's sheets, and draw the dust puff.

    python art/icons/pack_extras.py RENDER_DIR solarpunk/graphics
Writes fertilizer/{pouch,pouch-shadow,crumbs,crumbs-shadow,puff}.png and technology/biogas.png. All sheets draw at scale 0.5.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

POUCH, CRUMB, PUFF = 60, 14, 96                      # frame sizes in pixels


def shrink(im, w, h, sharpen=0):
    """Resize with premultiplied colour, so edges take no dark fringe."""
    a = np.asarray(im.convert("RGBA")).astype(np.float32) / 255
    a = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1)
    a = np.stack([np.asarray(Image.fromarray(a[..., i]).resize((w, h), Image.BOX if w * 4 <= im.width else Image.LANCZOS))
                  for i in range(4)], -1)
    a[..., :3] /= np.maximum(a[..., 3:], 1e-3)
    out = Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), "RGBA")
    if sharpen:
        rgb = out.convert("RGB").filter(ImageFilter.UnsharpMask(1, sharpen, 0))
        rgb.putalpha(out.getchannel("A"))
        out = rgb
    return out


def shade(alpha, blur):
    """A black picture with a soft edge, for draw_as_shadow."""
    out = Image.new("RGBA", alpha.size)
    out.putalpha(alpha.filter(ImageFilter.GaussianBlur(blur)))
    return out


def sheet(cells, columns):
    w, h = cells[0].size
    out = Image.new("RGBA", (w * columns, h * -(-len(cells) // columns)))
    for i, c in enumerate(cells):
        out.paste(c, (i % columns * w, i // columns * h))
    return out


def puff(frames=16, blobs=30):
    """Dust thrown out low and wide, lit from the upper left, thinning into holes as it settles."""
    rng = np.random.default_rng(7)
    n = PUFF * 2
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    grain = sum(np.asarray(Image.fromarray(rng.random((k, k)).astype(np.float32)).resize((n, n), Image.BICUBIC)) / 2 ** i
                for i, k in enumerate((7, 14, 28))) / 1.75
    angle, reach = rng.uniform(0, 2 * np.pi, blobs), np.sqrt(rng.uniform(.02, 1, blobs))
    size, late = rng.uniform(.6, 1.2, blobs), rng.uniform(0, .12, blobs)
    cells = []
    for f in range(frames):
        t = (f + 1) / frames
        rgb, cover = np.zeros((n, n, 3)), np.zeros((n, n))
        for a, q, s, d in sorted(zip(angle, reach, size, late), key=lambda b: np.sin(b[0]) * b[1]):     # far ones first
            u = max(0, t - d)
            out = 1 - (1 - u) ** 3                   # fast at first, then hanging
            dx = (x - np.cos(a) * q * .84 * out + (grain - .5) * .10) / (s * (.10 + .20 * out))
            dy = (y - np.sin(a) * q * .54 * out + .08 * out - .06 + (grain - .5) * .10) / (s * (.10 + .20 * out))
            g = .75 * np.exp(-(dx ** 2 + dy ** 2) ** 1.4)
            lit = np.clip(.52 - dx * .22 - dy * .34 + (grain - .5) * .5, 0, 1)[..., None]
            rgb = rgb * (1 - g[..., None]) + (np.array([62, 44, 31]) * (1 - lit) + np.array([150, 119, 88]) * lit) * g[..., None]
            cover = cover * (1 - g) + g
        fade = min(1, t * 5) * (1 - max(0, (t - .30) / .76)) ** 1.1
        hole = np.clip(1.2 - 2.0 * t * (1.25 - grain * 1.5), 0, 1)
        alpha = np.clip(cover * fade * hole * .85, 0, 1)
        rgb = rgb / np.maximum(cover, 1e-3)[..., None]
        im = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA")
        cells.append(shrink(im, PUFF, PUFF))
    return sheet(cells, 8)


def main(src, out):
    src, out = Path(src), Path(out) / "fertilizer"
    out.mkdir(parents=True, exist_ok=True)
    sheet([shrink(Image.open(src / f"pouch-{i:02}.png"), POUCH, POUCH, 60) for i in range(16)], 8).save(out / "pouch.png")
    sheet([shade(shrink(Image.open(src / f"pouch-shadow-{i:02}.png"), POUCH * 5 // 4, POUCH).getchannel("A"), .8) for i in range(16)],
          8).save(out / "pouch-shadow.png")
    crumbs = shrink(Image.open(src / "crumbs.png"), CRUMB * 12, CRUMB * 10, 40)
    crumbs.save(out / "crumbs.png")
    shade(crumbs.getchannel("A"), .5).save(out / "crumbs-shadow.png")
    puff().save(out / "puff.png")

    a = Image.open(src / "technology.png").convert("RGBA")
    b = np.asarray(a).astype(np.float32) / 255       # the game's light is darker than technology pictures are
    b = np.concatenate([np.clip(b[..., :3] * 1.10, 0, 1) ** .80, np.clip((b[..., 3:] - .09) / .91, 0, 1)], -1)
    a = Image.fromarray((b * 255 + .5).astype(np.uint8), "RGBA")     # the alpha's floor is the sky's shade on open ground
    a = a.crop(a.getchannel("A").point(lambda v: 255 * (v > 40)).getbbox())
    k = 248 / max(a.size)                            # the mod's others leave 8 px at the longest side's ends
    a = shrink(a, round(a.width * k), round(a.height * k), 25)
    tech = Image.new("RGBA", (256, 256))
    tech.paste(a, ((256 - a.width) // 2, (256 - a.height) // 2))
    tech.save(out.parent / "technology" / "biogas.png")


if __name__ == "__main__":
    main(*sys.argv[1:3])
