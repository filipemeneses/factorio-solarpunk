"""Bake the solar kiln's working fire from its rendered glow with numpy and Pillow.

    python art/make_furnace_fire.py

The kiln's packed glow holds one still frame of the fire behind its sunburst grille. This loops a
band of rising turbulence through that light for a 64-frame fire sheet, keeping the rendered
ironwork fixed, and crops the fire out of the still glow and the baked plate shadows out of the
ground light, in their .lua sidecars. Run it after copying a new build of the sheets from
factorio-art; a second run changes nothing. The fire is drawn at the old 3x3 stone kiln's size, 64 x 48 a frame,
where it was tuned, and resized to the kiln's own frame: the 2x2 kiln is that model at 2/3.

The 3x3 solar furnace, rebuilt in steel, has no flames: its mouth glows and flickers like the
electric furnace's heater, and art/make_furnace_light.py bakes its light on its body.
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

ENTITY = Path(__file__).resolve().parents[1] / "solarpunk/graphics/entity/solarpunk-solar-kiln"
NAME = "solarpunk-solar-kiln"
MOUTH = (-21, 29, 21, 49)   # the fire's light, in pixels from the kiln's middle: above the first plate on the chute
CHUTE = 47                  # the baked plate shadows on the chute start here
FRAME = (42, 32)            # the fire sheet's frame, 2/3 of 64 x 48


def crop_sidecar(layer, bottom, why):
    """Stops a still sheet at `bottom` (pixels from the kiln's middle) by its sidecar. Returns its left and top."""
    path = ENTITY / f"{NAME}-{layer}.lua"
    text = path.read_bytes().decode().replace("\r\n", "\n")
    w, h = (int(re.search(rf"\b{k}\s*=\s*(\d+)", text)[1]) for k in ("width", "height"))
    sx, sy = map(float, re.search(r"util\.by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)\s*\)", text).groups())
    left, top = round(sx * 2 - w / 2), round(sy * 2 - h / 2)
    h = min(h, bottom - top)
    path.write_bytes(f"""return
{{
  width = {w},
  -- {why}
  height = {h},
  shift = util.by_pixel( {sx:.1f}, {(top + h / 2) / 2:.1f}),
  line_length = 1,
}}
""".encode())
    return left, top


left, top = crop_sidecar("glow", MOUTH[1], "Keep the light on the lens and roof above the separately animated fire (art/make_furnace_fire.py).")
crop_sidecar("service", CHUTE, "Stop above the baked plate shadows on the chute.")
CROP = (MOUTH[0] - left, MOUTH[1] - top, MOUTH[2] - left, MOUTH[3] - top)

# Align the light pass with the 64x48 fire layer and feather its last rows onto the sill.
with Image.open(ENTITY / f"{NAME}-glow.png") as source:
    crop = source.convert("RGB").crop(CROP).resize((64, 30), Image.LANCZOS)
glow = np.asarray(crop, dtype=float)
glow[-3:] *= np.array([0.85, 0.55, 0.22])[:, None, None]
y, x = np.mgrid[:48, :64] - np.array([24, 32])[:, None, None]
spill = np.exp(-(x/10)**2 - ((y-6)/5)**2)


def frame(i):
    # Loop a band of rising turbulence through the light, keeping the
    # rendered ironwork fixed. The arch and sill catch a softer flicker.
    t = 2 * np.pi * i / 64
    pulse = 0.10*np.sin(5*t) + 0.06*np.sin(13*t+1) + 0.04*np.cos(21*t)
    flow = (np.sin(7*t + y*0.54 + np.sin(x*0.53 + 3*t))
            + np.cos(11*t + y*0.39 - x*0.68)
            + 0.6*np.sin(17*t + y*0.83 + x*1.16))
    heat = np.exp(-(x/10)**2 - (y/6)**2) * flow
    rgb = spill[..., None] * [59, 22, 5] * (1 + pulse)
    rgb[:30] += glow * [0.88, 0.86, 0.75] * (1 + pulse)
    rgb += heat[..., None] * [20, 25, 13]
    return Image.fromarray(rgb.clip(0, 255).astype('uint8')).resize(FRAME, Image.LANCZOS)


if __name__ == "__main__":
    w, h = FRAME
    sheet = Image.new("RGB", (8 * w, 8 * h))
    for i in range(64):
        sheet.paste(frame(i), (w * (i % 8), h * (i // 8)))
    sheet.save(ENTITY / f"{NAME}-fire.png")
    print(f"{NAME}-fire.png: 64 frames of {w} x {h}")
