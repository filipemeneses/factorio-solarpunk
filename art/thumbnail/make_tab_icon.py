"""Finish the crafting tab's picture: the painted gear at 128 px, with crisp edges and a short shadow.

    uv run --no-project --with pillow --with numpy python art/thumbnail/make_tab_icon.py FOLDER [--border] [--out solarpunk/graphics/icons/solarpunk-tab.png]

FOLDER holds painted.png and shadow.png: build_tab_gear.py tells how they are made.
The shadow is as dark as on the game's own tab icons (117 of 255, measured on four of them). The menu shows the picture at 64 px.
--border draws a dark line round the gear. The user chose the icon without it: the steel stays lighter, and the game's icons have none.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SIZE, SHADOW = 128, 117 / 255


def small(path):
    """Shrunk with its colours weighed by their alpha, so that no dark fringe comes in from outside."""
    a = np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255
    a[..., :3] *= a[..., 3:]; k = len(a) // SIZE
    return a.reshape(SIZE, k, SIZE, k, 4).mean((1, 3))                 # still multiplied by alpha


def blur(a, r):
    return np.asarray(Image.fromarray((a * 255).round().astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255


def icon(folder, border=False):
    gear, shadow = small(Path(folder) / "painted.png"), small(Path(folder) / "shadow.png")
    alpha = gear[..., 3]; rgb = gear[..., :3] / np.maximum(alpha, 1e-4)[..., None]
    soft = np.stack([blur(rgb[..., c] * alpha, .8) / np.maximum(blur(alpha, .8), .02) for c in range(3)], -1)
    rgb = np.clip(rgb + .55 * (rgb - soft), 0, 1)
    under = np.minimum(shadow[..., 3], 1) * SHADOW
    if border:                                                         # the last pixel darkens, and half a pixel more lies round it
        rgb *= (.38 + .62 * np.clip((blur(alpha, 1.1) - .55) / .40, 0, 1))[..., None]
        under = np.maximum(under, np.clip(blur(alpha, .7) * 1.5, 0, 1) * .70)
    out = alpha + under * (1 - alpha)
    rgb = rgb * alpha[..., None] / np.maximum(out, 1e-4)[..., None]    # border and shadow are black
    return Image.fromarray((np.clip(np.concatenate([rgb, out[..., None]], -1), 0, 1) * 255).round().astype(np.uint8), "RGBA")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("folder")
    ap.add_argument("--out", type=Path, default=ROOT / "solarpunk/graphics/icons/solarpunk-tab.png")
    ap.add_argument("--border", action="store_true", help="a dark line round the gear")
    o = ap.parse_args(); im = icon(o.folder, o.border); im.save(o.out, optimize=True); print(o.out, im.size, im.getchannel("A").getbbox())
