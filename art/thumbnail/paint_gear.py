"""Paint over the render of build_gear.py, as the kit does with the mod's buildings, and save gear.png.

    FACTORIO-ART/.venv/Scripts/python art/thumbnail/paint_gear.py FACTORIO-ART RENDER-FOLDER [--out art/thumbnail/gear.png] [--plain]

Metal and glass go through the kit's painter with roles-gear.yaml. The rest is done here, from the same passes: the hull gets a
line of algae where it meets the water, the hedge its dark gaps, and the solar cells keep their blue under the lamp.
"""
import argparse, json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE = Path(__file__).resolve().parent
ap = argparse.ArgumentParser(); ap.add_argument('kit', type=Path); ap.add_argument('render', type=Path)
ap.add_argument('--out', type=Path, default=HERE / 'gear.png'); ap.add_argument('--plain', action='store_true', help='without the painter')
o = ap.parse_args(); sys.path.insert(0, str(o.kit / 'tools'))
import painter
from spritesheet import load_passes

ALGAE = np.array((62, 84, 34)) / 255
soft = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

meta = json.loads((o.render / 'meta.json').read_text()); ss = meta['ss']
passes = load_passes(str(o.render), 0, meta); names = {int(k): v[0] for k, v in meta['objects'].items()}
big = np.asarray(Image.open(o.render / 'render.png').convert('RGBA'), np.float32) / 255
rgb, alpha = big[..., :3].copy(), big[..., 3]
of = lambda *starts: np.isin(passes['id'], [k for k, n in names.items() if n.startswith(starts)])
lum = lambda a: a @ np.array([.2126, .7152, .0722], np.float32)

# solar cells: under the orange lamp their dark side would turn purple brown; they stay blue, and a little of the light stays on them
cell = np.isin(passes['id'], [k for k, n in names.items() if n.startswith('petal-') and n.split('/')[-1].startswith(('glass', 'cells', 'etch', 'dim', 'lines'))])
r, g, b = np.moveaxis(rgb[cell], -1, 0); lost = np.maximum(r - (.42 * b + .015), 0)
rgb[cell] = np.stack([r - lost, g + .25 * lost, b + .9 * lost], -1)
# algae on the hull, in ragged tufts just over the water
wet = of('hull', 'strake'); z = (passes['height'] - meta['lift']) / meta['k']
rag = gaussian_filter(np.random.default_rng(4).normal(size=z.shape), 2.2 * ss); rag /= rag.std()
green = (wet * (1 - soft(.0, .055, z + .012 * rag)) * .62)[..., None]
rgb = rgb * (1 - green) + ALGAE * (.35 + 1.1 * lum(rgb))[..., None] * green
# the hedge: what lies in the gaps sinks, what stands out keeps its light
leaf = of('leaves'); near = gaussian_filter(np.where(leaf, passes['height'], 0), 5 * ss) / np.maximum(gaussian_filter(leaf.astype(np.float32), 5 * ss), 1e-3)
deep = leaf * soft(.02, .22, near - passes['height']); rgb *= (1 - .58 * deep)[..., None]

frame = np.concatenate([rgb * alpha[..., None], alpha[..., None]], -1); h, w = alpha.shape
frame = frame.reshape(h // ss, ss, w // ss, ss, 4).mean((1, 3)); frame[..., :3] /= np.maximum(frame[..., 3:], 1e-6)
if not o.plain:
    roles = painter.load_roles(HERE / 'roles-gear.yaml')
    S = painter.Surface(passes, ss, meta['px_per_m'] * ss, {int(k): v for k, v in meta['objects'].items()}, meta['center'], roles, tilt=meta['tilt'])
    frame = painter.paint(frame, S, roles)
Image.fromarray((np.clip(frame, 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(o.out, optimize=True)
v = lum(frame[..., :3])[frame[..., 3] > .98] * 255
print(f'{o.out}: mean {v.mean():.0f}, darker than 30: {100 * (v < 30).mean():.0f}%, lighter than 200: {100 * (v > 200).mean():.1f}%')
