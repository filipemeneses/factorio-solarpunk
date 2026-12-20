"""Bake the kiln's working animation from its rendered glow with numpy and Pillow."""
from pathlib import Path

import numpy as np
from PIL import Image

ENTITY = Path(__file__).resolve().parents[1] / "solarpunk/graphics/entity/solarpunk-solar-furnace"

# Align the original light pass with the 64x48 fire layer. Stop before the
# first plate at source row 240 and feather the last few rows onto the sill.
with Image.open(ENTITY / "solarpunk-solar-furnace-glow.png") as source:
    glow = np.asarray(source.crop((43, 210, 107, 240)), dtype=float)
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
    return Image.fromarray(rgb.clip(0, 255).astype('uint8'))


if __name__ == "__main__":
    sheet = Image.new("RGB", (512, 384))
    for i in range(64):
        sheet.paste(frame(i), (64 * (i % 8), 48 * (i // 8)))
    sheet.save(ENTITY / "solarpunk-solar-furnace-fire.png")
