"""Draw solarpunk/thumbnail.png: the living gear, a floating building of steel, solar glass and hedge, on bright water.

    uv run --no-project --with pillow --with numpy python art/thumbnail/make_thumbnail.py [--first] [--size 288] [--out FILE]

- gear.png is the living gear of 0.19.0 (build_gear.py, then paint_gear.py).
- --first takes building.png instead, the gear of 0.3.0 to 0.18.0 (build_building.py). Both lie over each other to the pixel.
- The water is the game's own (water.png, cut from a gallery picture that has changed since), moved to a brighter cyan (WATER).

What we learned (2026-12-24):
- The portal shows the picture at 144 px and the game's mod list at 72 px: judge it at both, among other mods.
- Popular mods are dark: one bright object with a clear outline stands out. Scenes and long names turn to noise.
- Half of the gear stays steel, so that the eye completes the hedge's teeth. A gear all of leaves reads as a wreath.
- The glass is a deeper blue than the game's panels: in their cyan it looked like a hole down to the water.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
N, LANCZOS = 576, Image.LANCZOS                      # twice the 288 px file
yy, xx = np.mgrid[0:N, 0:N] / N

WATER, RIPPLES = (40, 226, 250), 1.3                 # the water's mean colour, and how strong its own ripples are
GLASS = ((10, 30, 66), (24, 84, 150), (150, 214, 240))   # its shade, its middle and its glints
WIDTH, LAMP = 540, (.47, .40)                        # the building's width, and where its lamp is on it
GEAR, ROOM = True, 12                                # False with --first, and the pixels left round the gear


def picture(a):
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def blur(im, r):
    return im.filter(ImageFilter.GaussianBlur(r))


def shifted(im, dx, dy):
    out = Image.new("L", (N, N))
    out.paste(im, (dx, dy))
    return out


def noise(cells, seed):
    grid = np.random.default_rng(seed).random((cells, cells)) * 255
    return np.asarray(picture(grid).resize((N, N), Image.BICUBIC)).astype(float) / 255 - .5


def water():
    im = Image.open(HERE / "water.png").convert("RGB").resize((N, N), LANCZOS)
    a, slow = np.asarray(im).astype(float), np.asarray(blur(im, 90)).astype(float)
    away = np.clip(np.hypot(xx - .45, yy - .42) / .8, 0, 1)[..., None] ** 2      # a little darker toward the corners
    a = (a - slow + slow.mean((0, 1))) * (1.05 - .30 * away)                    # without the picture's own vignette
    return picture((np.array(WATER) + (a - a.mean((0, 1))) * RIPPLES) * (1.04 - .20 * away)).convert("RGBA")


def building():
    im = Image.open(HERE / "building.png").convert("RGBA")
    box = im.getchannel("A").point(lambda v: 255 * (v > 30)).getbbox()
    if GEAR:                                          # seen by the same camera, so it takes the same frame, with room for a loose leaf
        im = Image.open(HERE / "gear.png").convert("RGBA").crop((box[0] - ROOM, box[1] - ROOM, box[2] + ROOM, box[3] + ROOM))
        k = WIDTH / (box[2] - box[0])
        return im.resize((round(im.width * k), round(im.height * k)), LANCZOS)       # its glass and tone are finished already
    im = im.crop(box)
    a = np.asarray(im).astype(float)
    glass = (a[..., 3] > 250) & (a[..., 2] > np.maximum(a[..., 0], a[..., 1] * .92) + 26)
    lo, hi = np.percentile(a[..., :3].mean(2)[glass], [4, 97])

    im = im.resize((WIDTH, round(WIDTH * im.height / im.width)), LANCZOS)
    a = np.asarray(im.convert("RGB")).astype(float)
    glass = np.clip((a[..., 2] - np.maximum(a[..., 0], a[..., 1] * .92)) / 26, 0, 1)
    glass = np.asarray(blur(picture(glass * 255), .8)).astype(float)[..., None] / 255
    light = np.clip((a.mean(2) - lo) / (hi - lo), 0, 1) ** 1.25
    blue = np.dstack([np.interp(light, [0, .55, 1], c) for c in zip(*GLASS)])
    rgb = picture(a * (1 - glass) + blue * glass)
    rgb = ImageEnhance.Contrast(ImageEnhance.Brightness(rgb).enhance(1.04)).enhance(1.06)
    rgb.putalpha(im.getchannel("A"))
    return rgb


def afloat(bg, im):
    x, y = round(N / 2 - 10 - im.width / 2), round(N / 2 - 6 - im.height / 2)
    shape = Image.new("L", (N, N))
    shape.paste(im.getchannel("A"), (x, y))
    # its shadow on the water, to the east as in the game, and the hull going down
    shadow = np.max([np.asarray(shifted(shape, round(46 * t), round(20 * t))) for t in np.linspace(0, 1, 14)], 0)
    bg.paste((3, 38, 48), (0, 0), blur(Image.fromarray(shadow), 7).point(lambda v: v * 150 // 255))
    bg.paste((4, 52, 62), (0, 0), blur(shifted(shape, 0, 16), 6).point(lambda v: v * 170 // 255))
    # a broken line of ripples where the hull meets the water, and a fainter one outside it
    line = blur(shifted(shape, 0, 5), 3).point(lambda v: 255 * (v > 110))
    for inner, outer, strength, seed in ((5, 13, 190, 9), (17, 21, 80, 21)):
        ring = np.asarray(line.filter(ImageFilter.MaxFilter(outer))).astype(float) - np.asarray(line.filter(ImageFilter.MaxFilter(inner)))
        ring *= np.clip((yy - .30) * 2.2, .12, 1) * np.clip(.62 + 2.6 * noise(26, seed), 0, 1) * strength / 255
        bg.paste((150, 232, 238), (0, 0), blur(picture(ring), 1.3))
    layer = Image.new("RGBA", (N, N))
    layer.paste(im, (x, y))
    bg.alpha_composite(layer)
    # the lamp's glow
    room = ROOM if GEAR else 0
    lx, ly = (x + room + (im.width - 2 * room) * LAMP[0]) / N, (y + room + (im.height - 2 * room) * LAMP[1]) / N
    glow = np.clip(1 - np.hypot(xx - lx, (yy - ly) * 1.15) / (WIDTH / N * .36), 0, 1) ** 2.2 * 60 / 255
    a = np.asarray(bg.convert("RGB")).astype(float)
    return picture(255 - (255 - a) * (1 - glow[..., None] * np.array([1, .62, .2])))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "solarpunk/thumbnail.png")
    ap.add_argument("--first", action="store_true", help="the first version of the building")
    ap.add_argument("--size", type=int, default=288, help="288 for the mod, 576 to look at it")
    o = ap.parse_args()
    global GEAR
    GEAR = not o.first
    im = afloat(water(), building())
    if o.size != N:
        im = im.resize((o.size, o.size), LANCZOS).filter(ImageFilter.UnsharpMask(.6, 50, 0))
    im.save(o.out, optimize=True)


if __name__ == "__main__":
    main()
