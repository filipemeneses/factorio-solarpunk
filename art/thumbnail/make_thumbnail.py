"""Draw solarpunk/thumbnail.png: the living gear, a floating building of steel, solar glass and hedge, on bright water.

    uv run --no-project --with pillow --with numpy python art/thumbnail/make_thumbnail.py [--out FILE]

- building.png is the render of build_building.py.
- The water is the game's own, cut from art/preview/gallery/01-one-base.png and moved to a brighter cyan (WATER).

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
    im = Image.open(ROOT / "art/preview/gallery/01-one-base.png").convert("RGB")
    im = im.crop((1878, 865, 2140, 1127)).resize((N, N), LANCZOS)
    a, slow = np.asarray(im).astype(float), np.asarray(blur(im, 90)).astype(float)
    away = np.clip(np.hypot(xx - .45, yy - .42) / .8, 0, 1)[..., None] ** 2      # a little darker toward the corners
    a = (a - slow + slow.mean((0, 1))) * (1.05 - .30 * away)                    # without the picture's own vignette
    return picture((np.array(WATER) + (a - a.mean((0, 1))) * RIPPLES) * (1.04 - .20 * away)).convert("RGBA")


def building():
    im = Image.open(HERE / "building.png").convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 * (v > 30)).getbbox())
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
    lx, ly = (x + im.width * LAMP[0]) / N, (y + im.height * LAMP[1]) / N
    glow = np.clip(1 - np.hypot(xx - lx, (yy - ly) * 1.15) / (WIDTH / N * .36), 0, 1) ** 2.2 * 60 / 255
    a = np.asarray(bg.convert("RGB")).astype(float)
    return picture(255 - (255 - a) * (1 - glow[..., None] * np.array([1, .62, .2])))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "solarpunk/thumbnail.png")
    out = ap.parse_args().out
    im = afloat(water(), building()).resize((288, 288), LANCZOS)
    im.filter(ImageFilter.UnsharpMask(.6, 50, 0)).save(out, optimize=True)


if __name__ == "__main__":
    main()
