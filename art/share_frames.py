"""Stores what the daisugi grove's clips have in common only once. Run it after factorio-art's pack_grove.py.

In much of these clips the arm stands still, or does the same for every pole. Such pictures become one shared picture,
and a small second sheet, <sheet>-moving, drawn over it with the part that differs:
- `reach`: unfolding is the same for all five poles of a tree, except where a treetop hides the arm, and while
  it saws only the blade and the sawdust move.
- `strip`: the head waits while the pole is stored.
- `mast`: only the water and the gauge's needle move.
The sheets' own colours are kept, so every pixel drawn is one of the packed sheet's. What does differ is the grain
that reducing a sheet to 256 colours leaves on parts that stand still: it no longer flickers.
Repeated pictures of the shadows are stored once too.

sheets.lua gets a frame_sequence for each of these sheets, so pictures keep their numbers and the script needs no change.
A sheet that has one is done already and is skipped.

    python art/share_frames.py        needs Pillow, numpy and scipy
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

GROVE = Path(__file__).resolve().parent.parent / "solarpunk" / "graphics" / "entity" / "solarpunk-daisugi-grove"
POLES, REACH = 5, 26   # as in prototypes/base/daisugi-layout.lua: poles on a tree, and pictures for each
UNFOLD, SAW = 8, (12, 20)
REACHES = [[pole * REACH + i for pole in range(POLES)] for i in range(UNFOLD)] \
    + [[pole * REACH + i for i in range(*SAW)] for pole in range(POLES)]
GROUPS = {**{f"reach-{tree}": REACHES for tree in range(1, 8)}, "strip": [[20, 21, 22], list(range(33, 53))], "mast": [list(range(32))]}
SHADOWS = [f"reach-{tree}-shadow" for tree in range(1, 8)] # the seventh is the tree in the south of a turned grove
WIDEST = 8000

LINE = r'\["%s"\] = \{width = (\d+), height = (\d+), line_length = (\d+), frame_count = (\d+), scale = ([\d.]+), shift = \{([-\d.]+), ([-\d.]+)\}'


def moving(frames):
    """Where these pictures differ by more than the grain of their 256 colours, and two pixels around it."""
    drawn = np.stack(frames).astype(int)
    drawn[..., :3] = drawn[..., :3] * drawn[..., 3:] // 255
    span = drawn.max(0) - drawn.min(0)
    # Grain is gone from the average of 3x3 pixels, so what is left there is a real difference, however faint.
    soft = ndimage.uniform_filter(drawn.astype(np.float32), (0, 3, 3, 0))
    faint = (soft.max(0) - soft.min(0)).max(-1) > 9
    mask = ndimage.binary_opening(span.max(-1) > 24, np.ones((2, 2))) | (span[..., 3] > 60) | faint
    patches, count = ndimage.label(ndimage.binary_dilation(mask, iterations=4))
    for i in range(1, count + 1):
        if mask[patches == i].sum() < 4:
            mask[patches == i] = False
    return ndimage.binary_dilation(mask, iterations=2)


def unique(frames):
    """The different pictures among these, and the place of each frame among them, from 1."""
    kept, places, seen = [], [], {}
    for frame in frames:
        key = frame.tobytes()
        if key not in seen:
            kept.append(frame)
            seen[key] = len(kept)
        places.append(seen[key])
    return kept, places


def save(name, image, frames, shown, whole, scale, shift):
    """Saves a sheet cut to what its frames show, and returns its line for sheets.lua."""
    kept, places = unique(frames)
    seen = np.any([shown(f) for f in kept], axis=0)
    ys, xs = np.flatnonzero(seen.any(1)), np.flatnonzero(seen.any(0))
    y0, y1, x0, x1 = ys[0] // 2 * 2, ys[-1] // 2 * 2 + 2, xs[0] // 2 * 2, xs[-1] // 2 * 2 + 2
    w, h, n = x1 - x0, y1 - y0, min(len(kept), WIDEST // (x1 - x0))
    sheet = np.full((-(-len(kept) // n) * h, n * w) + kept[0].shape[2:], image.clear, np.uint8)
    for i, frame in enumerate(kept):
        sheet[i // n * h:i // n * h + h, i % n * w:i % n * w + w] = frame[y0:y1, x0:x1]
    out = Image.fromarray(sheet, image.mode)
    if image.mode == "P":
        out.putpalette(image.getpalette())
        out.save(GROVE / f"{name}.png", transparency=image.alpha, optimize=True)
    else:
        out.save(GROVE / f"{name}.png", optimize=True)
    px = 32 / scale
    sx, sy = shift[0] + (x0 + x1 - whole[0]) / 2 / px, shift[1] + (y0 + y1 - whole[1]) / 2 / px
    order = "" if len(kept) in (1, len(frames)) else f", frame_sequence = {{{', '.join(map(str, places))}}}"
    print(f"{name}: {len(frames)} frames, {len(kept)} kept, {w}x{h}")
    return f'["{name}"] = {{width = {w}, height = {h}, line_length = {n}, frame_count = {len(kept)}, scale = {scale:g}, shift = {{{sx}, {sy}}}{order}}},'


def share(name, text):
    if f'"{name}-moving"' in text or re.search(rf'\["{name}"\].*frame_sequence', text):
        print(f"{name}: done already")
        return text
    found = re.search(LINE % name, text)
    w, h, n, count = (int(v) for v in found.groups()[:4])
    scale, *shift = (float(v) for v in found.groups()[4:])
    image = Image.open(GROVE / f"{name}.png")
    image.load()
    sheet, rgba = np.asarray(image), np.asarray(image.convert("RGBA"))
    cut = lambda a: [a[i // n * h:i // n * h + h, i % n * w:i % n * w + w].copy() for i in range(count)]
    frames, colours = cut(sheet), cut(rgba)
    if image.mode == "P":
        image.alpha = image.info["transparency"]
        table = np.frombuffer(image.alpha.ljust(256, b"\xff"), np.uint8)
        image.clear = int(np.flatnonzero(table == 0)[0])
        shown = lambda f: table[f] > 0
    else:
        assert image.mode == "RGBA"
        image.clear = 0
        shown = lambda f: f[..., 3] > 0
    over = []
    if name in GROUPS:
        assert image.mode == "P", f"{name} is not as pack_grove.py leaves it"
        over = [np.full((h, w), image.clear, np.uint8) for _ in frames]
        for group in GROUPS[name]:
            mask = moving([colours[i] for i in group])
            # The shared picture goes on under the patch where it is solid in every frame, so no seam can show.
            solid = np.min([colours[i][..., 3] for i in group], axis=0) >= 250
            shared = frames[group[0]].copy()
            shared[mask & ~solid] = image.clear
            for i in group:
                over[i][mask] = frames[i][mask]
                over[i][~shown(over[i])] = image.clear
                frames[i] = shared
    lines = [save(name, image, frames, shown, (w, h), scale, shift)]
    if over:
        lines.append(save(f"{name}-moving", image, over, shown, (w, h), scale, shift))
    return re.sub(rf'\["{name}"\].*', lambda _: "\n  ".join(lines), text)


if __name__ == "__main__":
    listing = GROVE / "sheets.lua"
    for sheet_name in [*GROUPS, *SHADOWS]:
        listing.write_text(share(sheet_name, listing.read_text(encoding="utf-8")), encoding="utf-8", newline="\n")
