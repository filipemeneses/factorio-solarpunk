"""Build sprite previews and the mod thumbnail. For gameplay GIFs use capture.py.

Needs Pillow, numpy and ffmpeg on PATH. Set FACTORIO_DATA if the game is not in the Steam folder.

    python art/preview/make_previews.py                 # everything
    python art/preview/make_previews.py wind-pole rover   # names: see SCENES at the bottom
"""
import math
import os
import random
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
MOD = HERE.parents[1] / "solarpunk"
GFX = MOD / "graphics"
ENTITY = GFX / "entity"
DATA = Path(os.environ.get("FACTORIO_DATA", r"D:\SteamLibrary\steamapps\common\Factorio\data"))
BASE = DATA / "base" / "graphics"

# Factorio player presets, in preview order: orange, cyan, purple, pink.
ROVER_COLOURS = np.array([
    (0.869, 0.500, 0.130),
    (0.275, 0.755, 0.712),
    (0.485, 0.111, 0.659),
    (0.929, 0.386, 0.514),
])
SHADOW = 0.5  # how much a shadow darkens the ground
COPPER = (0.78, 0.47, 0.27)

# Garden tiers in draw order (their tile layers), with the mod's {2x2, 4x4} probabilities.
GARDEN = {
    "garden-grass": (0.7, 0.5),
    "flower-meadow": (0.7, 0.85),
    "cottage-garden": (0.7, 0.85),
    "flower-garden": (0.7, 0.85),
    "flower-carpet": (1.0, 1.0),
}

# Garden paths, with the same probabilities, and those that draw their own edge (EDGED).
PATHS = {
    "gravel-path": (0.7, 0.85),
}
EDGED = {"gravel-path"}
# Overgrown concretes: the vanilla floor's own material with the mod's decals scattered over it, and
# the decals a tile gets on average (the prototype's target_count per 32 x 32 chunk).
OVERGROWN = {"overgrown-concrete": ("concrete", 900 / 1024),
             "overgrown-refined-concrete": ("refined-concrete", 500 / 1024)}
HARD_EDGE = {"stone-path"} | EDGED
# Where each shape's rows sit on an edge sheet, and how many sprites a row holds (the mod's
# prototypes/base/garden-paths.lua reads them the same way).
EDGE_ROWS = {"inner_corner": (0, 8), "outer_corner": (256, 8), "side": (512, 16),
             "u_transition": (768, 4), "o_transition": (1024, 4)}


# --- sprites -----------------------------------------------------------------------------------

_images = {}


def image(path):
    path = str(path)
    if path not in _images:
        _images[path] = Image.open(path).convert("RGBA")
    return _images[path]


def to_array(im):
    return np.asarray(im, np.float32) / 255


def resized(im, size):
    if im.size == size:
        return im
    return im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


class Sheet:
    """A sprite sheet as a prototype reads it: frame size in sheet pixels, shift in tiles and the
    prototype's scale (0.5 for the usual 64-pixels-a-tile sheets)."""

    def __init__(self, files, width, height, shift=(0.0, 0.0), line_length=1, lines_per_file=None,
                 scale=0.5):
        self.files = [Path(f) for f in files]
        self.width, self.height = width, height
        self.shift = shift
        self.line_length = line_length
        self.lines_per_file = lines_per_file
        self.scale = scale
        self._frames = {}

    @classmethod
    def lua(cls, base):
        """From a packer's sidecar: <base>.lua beside <base>.png (or <base>-1.png, -2.png...)."""
        base = Path(base)
        text = base.with_suffix(".lua").read_text(encoding="utf-8")

        def number(key):
            return int(re.search(r"\b" + key + r"\s*=\s*(\d+)", text)[1])

        sx, sy = map(float, re.search(r"util\.by_pixel\(\s*([-\d.]+)\s*,\s*([-\d.]+)\s*\)", text).groups())
        suffixes = re.findall(r'"(-\d+\.png)"', text)
        files = [str(base) + s for s in suffixes] if suffixes else [str(base) + ".png"]
        per_file = re.search(r"lines_per_file\s*=\s*(\d+)", text)
        scale = re.search(r"\bscale\s*=\s*([\d.]+)", text)  # only on sheets art/shrink_sheets.py shrank
        return cls(files, number("width"), number("height"), (sx / 32, sy / 32), number("line_length"),
                   int(per_file[1]) if per_file else None, float(scale[1]) if scale else 0.5)

    def size_px(self, ppt):
        return (max(1, round(self.width * self.scale * ppt / 32)),
                max(1, round(self.height * self.scale * ppt / 32)))

    def frame(self, index, ppt):
        key = (index, ppt)
        if key not in self._frames:
            row, col = divmod(index, self.line_length)
            file = 0
            if self.lines_per_file:
                file, row = divmod(row, self.lines_per_file)
            w, h = self.width, self.height
            im = image(self.files[file]).crop((col * w, row * h, col * w + w, row * h + h))
            self._frames[key] = to_array(resized(im, self.size_px(ppt)))
        return self._frames[key]


def sheet(entity, layer):
    return Sheet.lua(ENTITY / f"solarpunk-{entity}" / f"solarpunk-{entity}-{layer}")


WIND_POLE = {k: sheet("wind-pole", k) for k in ("base", "shadow", "anim", "anim-shadow")}
FURNACE_LAYERS = ("base", "anim", "shadow", "glow", "service")
FURNACE = {k: sheet("solar-furnace", k) for k in FURNACE_LAYERS + ("light",)}  # glows, lights its body
KILN = {k: sheet("solar-kiln", k) for k in FURNACE_LAYERS + ("fire",)}       # flames over its embers


def flicker_gains(n=64, seed=5):
    """A looping stand-in for the game's `flicker` effect on a furnace's glow: its brightness
    wavers between about 0.75 and 1, a little differently every frame, and frame n leads into 0."""
    rng = np.random.default_rng(seed)
    t = np.arange(n) / n
    wave = sum(a * np.sin(2 * np.pi * (k * t + rng.random())) for k, a in ((3, 1), (7, .7), (13, .5), (19, .35)))
    wave = (wave - wave.min()) / (wave.max() - wave.min())
    return 0.75 + 0.25 * wave


FLICKER = flicker_gains()
ROVER = {k: sheet("solar-rover", k) for k in ("main", "mask", "shadow", "glow")}
TURBINE = {t: {k: sheet(t, k) for k in ("base", "anim", "shadow", "anim-shadow", "glow")}
           for t in ("wind-turbine", "timber-wind-turbine", "wind-turbine-2")}
TURBINE_FRAMES = 30  # a GIF's rotor loop, a third of a turn, picked from the game's longer one
TURBINE_SHEET_FRAMES = {"wind-turbine": 60, "timber-wind-turbine": 66, "wind-turbine-2": 75}
TRACKER = {k: sheet("sunflower-tracker", k) for k in ("base", "anim", "shadow", "anim-shadow")}

# Wire points in tiles from the pole's position (the prototypes' connection_points, copper only).
WIND_POLE_WIRE = {"wire": (0.0, -203 / 64), "shadow": (272.4 / 64, 16.7 / 64)}  # direction 0


# --- canvas ------------------------------------------------------------------------------------

class Canvas:
    """One frame: colour and a shadow mask, in pixels; positions in tiles."""

    def __init__(self, width, height, ppt, origin=(0.0, 0.0)):
        self.ppt = ppt
        self.ox, self.oy = origin
        self.tiles_w, self.tiles_h = width, height
        self.W, self.H = round(width * ppt), round(height * ppt)
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.shadow = np.zeros((self.H, self.W), np.float32)

    def px(self, x, y):
        return (x - self.ox) * self.ppt, (y - self.oy) * self.ppt

    def _clip(self, src, centre_px):
        h, w = src.shape[:2]
        x0, y0 = int(round(centre_px[0] - w / 2)), int(round(centre_px[1] - h / 2))
        xa, ya, xb, yb = max(x0, 0), max(y0, 0), min(x0 + w, self.W), min(y0 + h, self.H)
        if xa >= xb or ya >= yb:
            return None
        return src[ya - y0:yb - y0, xa - x0:xb - x0], (slice(ya, yb), slice(xa, xb))

    def paint(self, src, pos, mode="alpha", tint=None, gain=1.0):
        """Draws an RGBA array centred on a position in tiles."""
        clipped = self._clip(src, self.px(*pos))
        if clipped is None:
            return
        s, (sy, sx) = clipped
        alpha, colour = s[..., 3:4], s[..., :3]
        if tint is not None:
            colour = colour * np.array(tint, np.float32)
        if mode == "alpha":
            self.rgb[sy, sx] = colour * alpha + self.rgb[sy, sx] * (1 - alpha)
        elif mode == "add":
            self.rgb[sy, sx] += colour * alpha * gain
        elif mode == "shadow":
            np.maximum(self.shadow[sy, sx], s[..., 3], out=self.shadow[sy, sx])

    def sprite(self, sheet_, frame, pos, mode="alpha", **kw):
        x, y = pos
        self.paint(sheet_.frame(frame, self.ppt), (x + sheet_.shift[0], y + sheet_.shift[1]), mode, **kw)

    def apply_shadows(self, extra=None):
        mask = self.shadow if extra is None else np.maximum(self.shadow, extra)
        self.rgb *= 1 - SHADOW * mask[..., None]

    def finish(self):
        return (np.clip(self.rgb, 0, 1) * 255 + 0.5).astype(np.uint8)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- ground ------------------------------------------------------------------------------------

_variants = {}


def tile_variant(name, size, index, ppt):
    key = (name, size, index, ppt)
    if key not in _variants:
        if name == "stone-path":
            im, y = image(BASE / f"terrain/stone-path/stone-path-{size}.png"), 0
        else:
            im, y = image(GFX / f"terrain/{name}.png"), {1: 0, 2: 128, 4: 320}[size]
        side = 64 * size
        crop = im.crop((index * side, y, index * side + side, y + side))
        _variants[key] = to_array(resized(crop, (ppt * size, ppt * size)))[..., :3]
    return _variants[key]


def material(name, cols, rows, ppt):
    """The game's material texture for a vanilla floor (its first 8 x 8-tile texture, as world
    tiles 0 to 7 draw it), cols x rows tiles."""
    crop = image(BASE / f"terrain/concrete/{name}.png").crop((0, 0, cols * 64, rows * 64))
    return to_array(resized(crop, (cols * ppt, rows * ppt)))[..., :3]


def variant_count(name, size):
    if name == "stone-path":
        return image(BASE / f"terrain/stone-path/stone-path-{size}.png").width // (64 * size)
    return 16


def lay_tiles(canvas, name, cells, rng):
    """Fills the cells with the tile's 4x4, 2x2 and 1x1 variants, largest first, as the game does."""
    rows, cols = cells.shape
    layer = np.zeros((rows * canvas.ppt, cols * canvas.ppt, 3), np.float32)
    free = cells.copy()
    p2, p4 = GARDEN.get(name) or PATHS.get(name) or (0.8, 0.8)
    for size, chance in ((4, p4), (2, p2), (1, 1.0)):
        for ty in range(0, rows - size + 1, size):
            for tx in range(0, cols - size + 1, size):
                if free[ty:ty + size, tx:tx + size].all() and (size == 1 or rng.random() < chance):
                    v = tile_variant(name, size, rng.randrange(variant_count(name, size)), canvas.ppt)
                    p = canvas.ppt
                    layer[ty * p:(ty + size) * p, tx * p:(tx + size) * p] = v
                    free[ty:ty + size, tx:tx + size] = False
    return layer


def ground(canvas, plan, seed=1):
    """plan: list of (tile name, boolean cell array over the canvas's whole-tile grid), drawn in
    order. Garden tiers blend into what is below with a soft, ragged edge, like the game's grass
    transitions; stone path keeps a hard edge, and the paths draw their own."""
    rng = random.Random(seed)
    nrng = np.random.default_rng(seed)
    p = canvas.ppt
    for name, cells in plan:
        if not cells.any():
            continue
        soft = name not in HARD_EDGE
        draw = cells
        if soft:  # one tile more around the bed, for the edge to fade into
            draw = cells.copy()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    draw |= np.roll(np.roll(cells, dy, 0), dx, 1)
        layer = lay_tiles(canvas, name, draw, rng)[:canvas.H, :canvas.W]
        mask = np.kron(cells.astype(np.float32), np.ones((p, p), np.float32))[:canvas.H, :canvas.W]
        if soft and not cells.all():
            blurred = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(p * 0.3))
            noise = nrng.random((cells.shape[0] * 3 + 3, cells.shape[1] * 3 + 3)).astype(np.float32)
            noise = Image.fromarray((noise * 255).astype(np.uint8)).resize(
                (cells.shape[1] * p + 3 * p, cells.shape[0] * p + 3 * p), Image.BICUBIC)
            noise = np.asarray(noise, np.float32)[:canvas.H, :canvas.W] / 255 - 0.5
            mask = smoothstep(0.3, 0.7, np.asarray(blurred, np.float32) / 255 + 0.45 * noise)
        canvas.rgb = layer * mask[..., None] + canvas.rgb * (1 - mask[..., None])
        if name in EDGED:
            draw_edges(canvas, name, cells, rng)
    return canvas.rgb.copy()


def turn(d, k):
    """A neighbour offset a quarter turn clockwise k times (y down: north becomes east)."""
    dx, dy = d
    for _ in range(k % 4):
        dx, dy = -dy, dx
    return dx, dy


def edge_sprites(path, x, y):
    """The edge sprites the game draws in a cell beside a path: [(shape, direction)]. Facing path
    sides take a side each; a corner the path only touches diagonally takes an outer corner."""
    c = [(x + dx, y + dy) in path for dx, dy in (turn((0, -1), k) for k in range(4))]
    n = sum(c)
    if n == 4:
        return [("o_transition", 0)]
    if n == 3:
        return [("u_transition", (c.index(False) + 2) % 4)]
    out = []
    pair = [k for k in range(4) if c[k] and c[(k + 1) % 4]]
    if n == 2 and pair:
        out.append(("inner_corner", pair[0]))
    else:
        out += [("side", k) for k in range(4) if c[k]]
    for k in range(4):
        dx, dy = turn((1, -1), k)
        if not c[k] and not c[(k + 1) % 4] and (x + dx, y + dy) in path:
            out.append(("outer_corner", k))
    return out


def draw_edges(canvas, name, cells, rng):
    """Draws the path's own edge in every cell beside it, as the game does: the path's texture
    through the sprite's mask, the overlay over it (64 px a tile)."""
    over = to_array(image(GFX / f"terrain/{name}-edge.png"))
    mask = to_array(Image.open(GFX / f"terrain/{name}-edge-mask.png").convert("L"))
    p = canvas.ppt
    path = {(int(x), int(y)) for y, x in zip(*np.nonzero(cells))}
    rows, cols = cells.shape
    for y in range(rows):
        for x in range(cols):
            if (x, y) in path:
                continue
            for shape, d in edge_sprites(path, x, y):
                y0, count = EDGE_ROWS[shape]
                sx, sy = rng.randrange(count) * 64, y0 + d * 64
                region = canvas.rgb[y * p:(y + 1) * p, x * p:(x + 1) * p]
                h, w = region.shape[:2]
                m = mask[sy:sy + h, sx:sx + w, None]
                tex = tile_variant(name, 1, rng.randrange(16), p)[:h, :w]
                o = over[sy:sy + h, sx:sx + w]
                region[:] = region * (1 - m) + tex * m
                region[:] = region * (1 - o[..., 3:]) + o[..., :3] * o[..., 3:]


def cells(canvas, fill=False):
    return np.full((math.ceil(canvas.tiles_h), math.ceil(canvas.tiles_w)), fill, bool)


# --- entities ----------------------------------------------------------------------------------

def wire_mask(canvas, segments, width_px):
    """Antialiased hanging wires: segments of (from, to, sag) in tiles."""
    ss = 3
    im = Image.new("L", (canvas.W * ss, canvas.H * ss), 0)
    draw = ImageDraw.Draw(im)
    for a, b, sag in segments:
        points = []
        for i in range(41):
            t = i / 40
            x = a[0] + (b[0] - a[0]) * t
            y = a[1] + (b[1] - a[1]) * t + sag * 4 * t * (1 - t)
            px, py = canvas.px(x, y)
            points.append((px * ss, py * ss))
        draw.line(points, fill=255, width=max(1, round(width_px * ss)), joint="curve")
    return np.asarray(im.resize((canvas.W, canvas.H), Image.LANCZOS), np.float32) / 255


def wires(canvas, pairs, points):
    """pairs of pole positions, points the pole's wire offsets (or a function of the position)."""
    def at(pos, kind):
        offsets = points(pos) if callable(points) else points
        return pos[0] + offsets[kind][0], pos[1] + offsets[kind][1]

    def sag(a, b):
        return 0.15 + 0.045 * math.dist(a, b)

    wire = [(at(a, "wire"), at(b, "wire"), sag(a, b)) for a, b in pairs]
    shadow = [(at(a, "shadow"), at(b, "shadow"), 0.6 * sag(a, b)) for a, b in pairs]
    width = max(1.0, canvas.ppt / 28)
    return wire_mask(canvas, wire, width), wire_mask(canvas, shadow, width)


def paint_wires(canvas, mask):
    a = (mask * 0.95)[..., None]
    canvas.rgb = np.array(COPPER, np.float32) * a + canvas.rgb * (1 - a)


def wind_pole(canvas, pos, frame, direction=0, layer="body"):
    if layer == "shadow":
        canvas.sprite(WIND_POLE["shadow"], direction, pos, "shadow")
        canvas.sprite(WIND_POLE["anim-shadow"], frame % 24, pos, "shadow")
    elif layer == "body":
        canvas.sprite(WIND_POLE["base"], direction, pos)
        if direction in (0, 2):
            # Front insulator from prototypes/base/wind-pole.lua.
            clamp = image(WIND_POLE["base"].files[0]).crop((300, 85, 314, 102))
            size = (round(14 * canvas.ppt / 64), round(17 * canvas.ppt / 64))
            canvas.paint(to_array(resized(clamp, size)), (pos[0], pos[1] - 196.5 / 64))
    elif layer == "rotor":
        canvas.sprite(WIND_POLE["anim"], frame % 24, pos)


def furnace(canvas, pos, frame, layer="body", working=True, sheets=FURNACE):
    """The 3x3 solar furnace, or with sheets=KILN the 2x2 solar kiln."""
    if layer == "shadow":
        canvas.sprite(sheets["shadow"], 0, pos, "shadow")
    elif layer == "body":
        canvas.sprite(sheets["base"], 0, pos)
        canvas.sprite(sheets["anim"], frame % 64, pos)
        if working:
            if "fire" in sheets:
                canvas.sprite(sheets["glow"], 0, pos, "add")
                canvas.sprite(sheets["fire"], frame % 64, pos, "add")
            else:       # a glow and its light on the body, flickering together as the game draws them
                canvas.sprite(sheets["glow"], 0, pos, "add", gain=FLICKER[frame % 64])
                canvas.sprite(sheets["light"], 0, pos, "add", gain=FLICKER[frame % 64])


def sunflower_tracker(canvas, pos, frame, layer="body"):
    """Frames 0-31 are the open petals' sway, 32-47 the fold (47 is the night's still)."""
    if layer == "shadow":
        canvas.sprite(TRACKER["shadow"], 0, pos, "shadow")
        canvas.sprite(TRACKER["anim-shadow"], frame, pos, "shadow")
    elif layer == "body":
        canvas.sprite(TRACKER["base"], 0, pos)
        canvas.sprite(TRACKER["anim"], frame, pos)


def rover(canvas, pos, direction, layer="body", tint=None):
    if layer == "shadow":
        canvas.sprite(ROVER["shadow"], direction, pos, "shadow")
    elif layer == "body":
        canvas.sprite(ROVER["main"], direction, pos)
        canvas.sprite(ROVER["mask"], direction, pos, tint=tint)
        canvas.sprite(ROVER["glow"], direction, pos, "add")


def wind_turbine(canvas, tier, pos, frame, layer="body"):
    sheets = TURBINE[tier]
    frame = frame % TURBINE_FRAMES * TURBINE_SHEET_FRAMES[tier] // TURBINE_FRAMES
    if layer == "shadow":
        canvas.sprite(sheets["shadow"], 0, pos, "shadow")
        canvas.sprite(sheets["anim-shadow"], frame, pos, "shadow")
    elif layer == "body":
        canvas.sprite(sheets["base"], 0, pos)
        canvas.sprite(sheets["anim"], frame, pos)
        canvas.sprite(sheets["glow"], 0, pos, "add")


# --- output ------------------------------------------------------------------------------------

def write_gif(frames, path, fps):
    """frames: uint8 arrays. One shared palette with ordered dithering, so pixels that don't move
    stay identical from frame to frame; ImageMagick (if installed) then leaves them out."""
    with tempfile.TemporaryDirectory() as tmp:
        for i, f in enumerate(frames):
            Image.fromarray(f).save(Path(tmp) / f"f{i:04d}.png")
        vf = ("split[a][b];[a]palettegen=stats_mode=full[p];"
              "[b][p]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle")
        raw = Path(tmp) / "raw.gif"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(fps), "-i", str(Path(tmp) / "f%04d.png"),
                        "-vf", vf, "-loop", "0", str(raw)], check=True)
        try:
            subprocess.run(["magick", str(raw), "-layers", "Optimize", str(path)], check=True)
        except (FileNotFoundError, subprocess.CalledProcessError):
            raw.replace(path)
    print(f"{path.relative_to(HERE.parents[1])}: {len(frames)} frames, {path.stat().st_size / 1e6:.1f} MB")


# --- scenes ------------------------------------------------------------------------------------

def garden_tiles():
    """The five tiers side by side, 4x4 tiles each at full sprite resolution."""
    panels = []
    for k, name in enumerate(GARDEN):
        canvas = Canvas(4, 4, 64)
        plan = cells(canvas, True)
        panels.append(Image.fromarray(np.clip(ground(canvas, [(name, plan)], seed=11 + k) * 255 + 0.5, 0, 255).astype(np.uint8)))
    gap = 12
    strip = Image.new("RGBA", (5 * 256 + 4 * gap, 256), (0, 0, 0, 0))
    for k, panel in enumerate(panels):
        strip.paste(panel, (k * (256 + gap), 0))
    path = HERE / "garden-tiles.png"
    strip.save(path, optimize=True)
    print(f"{path.relative_to(HERE.parents[1])}: {path.stat().st_size / 1e6:.1f} MB")


def growth(rows, cols, rng):
    """A lawn's tiers as it grows for hours in clean air: yields (hours, tier of every tile, from 0).
    The rule and its times are the mod's, in scripts/garden-growth.lua."""
    text = (MOD / "scripts/garden-growth.lua").read_text(encoding="utf-8")
    alone, beside = (np.array([float(x) for x in re.search(rf"^local {key} = {{(.+)}}", text, re.M)[1].split(",")]
                              + [np.inf]) for key in ("ALONE", "BESIDE"))
    grid, step, t = np.zeros((rows + 2, cols + 2), int), 20, 0
    grid[0] = grid[-1] = grid[:, 0] = grid[:, -1] = -1
    while True:
        yield t / 3600, grid[1:-1, 1:-1].copy()
        tier = grid[1:-1, 1:-1]
        richer = sum((side > tier).astype(int) for side in
                     (grid[:-2, 1:-1], grid[2:, 1:-1], grid[1:-1, :-2], grid[1:-1, 2:]))
        rate = 1 / alone[tier] + richer / beside[tier]
        grid[1:-1, 1:-1] = tier + (rng.random(tier.shape) < 1 - np.exp(-rate * step))
        t += step


def garden_growth():
    """A lawn in clean air over a day, sped up more and more as each tier takes longer than the last."""
    W, H, PPT, FPS = 12, 6, 48, 8
    canvas = Canvas(W, H, PPT)
    # Each tier's look over the whole lawn is laid once, so a tile changes only when it grows.
    looks = [ground(canvas, [(name, cells(canvas, True))], seed=31 + k) for k, name in enumerate(GARDEN)]
    edges = np.random.default_rng(3).random((H * 3 + 3, W * 3 + 3)).astype(np.float32)
    edges = np.asarray(Image.fromarray((edges * 255).astype(np.uint8)).resize((W * PPT, H * PPT), Image.BICUBIC),
                       np.float32) / 255 - 0.5
    hours = list(np.geomspace(0.12, 20, 46))
    frames, lawn = [], growth(H, W, np.random.default_rng(8))
    for hour, tier in lawn:
        if hour < hours[0]:
            continue
        hours.pop(0)
        rgb = looks[0].copy()
        for k in range(1, len(looks)):
            mask = np.pad((tier >= k).astype(np.float32), 1, mode="edge")
            mask = np.kron(mask, np.ones((PPT, PPT), np.float32))
            blurred = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(PPT * 0.3))
            blurred = np.asarray(blurred, np.float32)[PPT:-PPT, PPT:-PPT] / 255
            mask = smoothstep(0.3, 0.7, blurred + 0.45 * edges * (blurred > 0) * (blurred < 1))[..., None]
            rgb = looks[k] * mask + rgb * (1 - mask)
        canvas.rgb = rgb
        frames.append(canvas.finish())
        if not hours:
            break
    first, last = frames[0], frames[-1]
    write_gif([first] * FPS + frames + [last] * (FPS * 2), HERE / "garden-growth.gif", FPS)


def planter_scene():
    """Two planter boxes on a lawn drying out as the air gets dirty, then greening again."""
    W, H, PPT, FPS = 7.5, 3.75, 64, 10
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("flower-meadow", cells(canvas))]
    plan[1][1][:2, :] = True
    floor = ground(canvas, plan, seed=27)
    folder = ENTITY / "solarpunk-planter-box"
    shots = []
    for look in ("green", "wilting", "dry"):
        body, shadow = Sheet([folder / f"planter-{look}.png"], 144, 144), Sheet([folder / f"shadow-{look}.png"], 256, 256)
        canvas.rgb, canvas.shadow[:] = floor.copy(), 0
        for x in (2.5, 5):
            canvas.sprite(shadow, 0, (x, 2.1), "shadow")
        canvas.apply_shadows()
        for x in (2.5, 5):
            canvas.sprite(body, 0, (x, 2.1))
        shots.append(canvas.rgb.copy())
    frames = []
    for a, b in ((0, 1), (1, 2), (2, 1), (1, 0)):
        canvas.rgb = shots[a]
        frames += [canvas.finish()] * (14 if a != 1 else 9)
        for i in range(1, 4):  # a short fade reads as wilting, not as a swapped sprite
            canvas.rgb = shots[a] * (1 - i / 4) + shots[b] * (i / 4)
            frames.append(canvas.finish())
    write_gif(frames, HERE / "planter-box.gif", FPS)


def garden_paths():
    """The paths side by side, each two tiles wide across a lawn of garden grass four tiles deep, as
    a path is usually laid: mostly 1x1 variants, so tile edges show if anything does."""
    panels = []
    width = max(4, 8 // len(PATHS))
    for k, name in enumerate(PATHS):
        canvas = Canvas(width, 4, 64)
        path = cells(canvas)
        path[1:3, :] = True
        floor = ground(canvas, [("garden-grass", cells(canvas, True)), (name, path)], seed=21 + k)
        panels.append(Image.fromarray(np.clip(floor * 255 + 0.5, 0, 255).astype(np.uint8)))
    gap = 12
    side = width * 64
    strip = Image.new("RGBA", (len(panels) * side + (len(panels) - 1) * gap, 256), (0, 0, 0, 0))
    for k, panel in enumerate(panels):
        strip.paste(panel, (k * (side + gap), 0))
    path = HERE / "garden-paths.png"
    strip.save(path, optimize=True)
    print(f"{path.relative_to(HERE.parents[1])}: {path.stat().st_size / 1e6:.1f} MB")


def scatter_decals(canvas, name, cells, per_tile, rng):
    """The tile's decals (graphics/terrain/NAME-decal.png, a row of tile-sized sprites) over the
    canvas, as the game scatters a tile's bound decoratives: each centred anywhere on a tile of the
    cells, about per_tile a tile."""
    sheet = to_array(image(GFX / f"terrain/{name}-decal.png"))
    p = canvas.ppt
    decals = [to_array(resized(Image.fromarray((sheet[:, i * 64:(i + 1) * 64] * 255).astype(np.uint8)), (p, p)))
              for i in range(sheet.shape[1] // 64)]
    for ty, tx in zip(*np.nonzero(cells)):
        for _ in range(np.random.default_rng(rng.randrange(1 << 30)).poisson(per_tile)):
            d = decals[rng.randrange(len(decals))]
            x0, y0 = int((tx + rng.random()) * p - p / 2), int((ty + rng.random()) * p - p / 2)
            xa, ya, xb, yb = max(x0, 0), max(y0, 0), min(x0 + p, canvas.W), min(y0 + p, canvas.H)
            src = d[ya - y0:yb - y0, xa - x0:xb - x0]
            region = canvas.rgb[ya:yb, xa:xb]
            region[:] = region * (1 - src[..., 3:]) + src[..., :3] * src[..., 3:]


def overgrown_concrete():
    """Each overgrown concrete beside the vanilla floor it merges with: the floor alone on the left,
    the same material with the mod's decals scattered over it on the right, as the game draws them."""
    panels = []
    for k, (name, (floor, per_tile)) in enumerate(OVERGROWN.items()):
        canvas = Canvas(6, 4, 64)
        canvas.rgb = material(floor, 6, 4, 64)
        grown = cells(canvas)
        grown[:, 2:] = True
        grown[0, 1] = grown[3, 1] = True
        scatter_decals(canvas, name, grown, per_tile, random.Random(31 + k))
        panels.append(Image.fromarray(np.clip(canvas.rgb * 255 + 0.5, 0, 255).astype(np.uint8)))
    gap = 12
    strip = Image.new("RGBA", (2 * 384 + gap, 256), (0, 0, 0, 0))
    for k, panel in enumerate(panels):
        strip.paste(panel, (k * (384 + gap), 0))
    path = HERE / "overgrown-concrete.png"
    strip.save(path, optimize=True)
    print(f"{path.relative_to(HERE.parents[1])}: {path.stat().st_size / 1e6:.1f} MB")


def wind_pole_scene():
    W, H, PPT, N = 6, 8, 64, 24
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("cottage-garden", cells(canvas))]
    plan[1][1][5:8, :] = True
    floor = ground(canvas, plan, seed=9)
    pole = (3, 6)
    wire, wire_shadow = wires(canvas, [((-27, 6), pole), (pole, (33, 6))], WIND_POLE_WIRE)
    frames = []
    for i in range(N):
        canvas.rgb = floor.copy()
        canvas.shadow = wire_shadow.copy()
        wind_pole(canvas, pole, i, layer="shadow")
        canvas.apply_shadows()
        wind_pole(canvas, pole, i)
        wind_pole(canvas, pole, i, layer="rotor")
        paint_wires(canvas, wire)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "wind-pole.gif", 25)


AMBIENT = GFX / "ambient"


def ambient_sheet(name):
    """A sheet of the ambient life, with the frame size and shift its sheets.lua gives."""
    text = (AMBIENT / "sheets.lua").read_text(encoding="utf-8")
    line = re.search(rf'^  \["{name}"\] = (.+)$', text, re.M)[1]
    w, h, length = (int(re.search(rf"\b{key} = (\d+)", line)[1]) for key in ("width", "height", "line_length"))
    return Sheet([AMBIENT / f"{name}.png"], w, h, tuple(map(float, re.search(r"shift = {([-\d.]+), ([-\d.]+)}", line).groups())), length)


def butterflies_scene():
    """Three butterflies and two bees over a flower carpet, each on the path baked into its sheet."""
    W, H, PPT, N = 8, 5, 64, 240
    canvas = Canvas(W, H, PPT)
    floor = ground(canvas, [("flower-carpet", cells(canvas, True))], seed=5)
    flock = [(ambient_sheet(name), ambient_sheet(name + "-shadow"), pos, start) for name, pos, start in (
        ("butterfly-orange", (2.6, 2.2), 0), ("butterfly-blue", (4.6, 4.1), 90), ("butterfly-white", (7.0, 2.4), 170),
        ("bee", (4.3, 1.5), 30), ("bee", (1.5, 4.0), 150))]
    frames = []
    for i in range(0, N, 2):  # the game shows 30 pictures a second; every other one keeps the file small
        canvas.rgb, canvas.shadow[:] = floor.copy(), 0
        for _, shadow, pos, start in flock:
            canvas.sprite(shadow, (i + start) % N, pos, "shadow")
        canvas.apply_shadows()
        for body, _, pos, start in flock:
            canvas.sprite(body, (i + start) % N, pos)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "butterflies.gif", 15)


def fireflies_scene():
    """A garden at night: fireflies over the flowers, by a lamp-post and a planter box."""
    W, H, PPT, N = 10, 6, 64, 192
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("flower-garden", cells(canvas))]
    plan[1][1][:, :5] = True
    canvas.rgb = ground(canvas, plan, seed=14)
    folder, post, box = ENTITY / "solarpunk-planter-box", (7.5, 4.6), (3.2, 4.2)
    lamp = {k: sheet("lamp-post-pole", k) for k in ("base", "shadow")}
    canvas.sprite(lamp["shadow"], 0, post, "shadow")
    canvas.sprite(Sheet([folder / "shadow-green.png"], 256, 256), 0, box, "shadow")
    canvas.apply_shadows()
    canvas.sprite(Sheet([folder / "planter-green.png"], 144, 144), 0, box)
    canvas.sprite(lamp["base"], 0, post)
    # Night, and the lamp-post's warm pool of light.
    yy, xx = np.mgrid[0:canvas.H, 0:canvas.W] / PPT
    pool = np.exp(-((xx - post[0]) ** 2 + (yy - post[1] + .6) ** 2) / (2 * 1.9 ** 2))[..., None]
    night = canvas.rgb * (np.array([.22, .26, .38]) + pool * np.array([.58, .46, .24]))
    swarms = [(ambient_sheet(f"fireflies-{k}"), pos, start) for k, pos, start in (
        (1, (1.9, 2.0), 0), (2, (4.9, 1.7), 60), (1, (4.3, 4.9), 110), (2, (7.9, 4.4), 150), (1, (8.4, 1.9), 40))]
    frames = []
    for i in range(0, N, 2):
        canvas.rgb = night.astype(np.float32).copy()
        for swarm, pos, start in swarms:
            canvas.sprite(swarm, (i + start) % N, pos, "add", gain=1.3)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "fireflies.gif", 7.5)


def songbirds_scene():
    """Songbirds on a wind pole fly off as a rover passes, and come back. Their flight is the mod's, in
    scripts/ambient-life.lua."""
    W, H, PPT, FPS = 10, 7.5, 64, 15
    canvas = Canvas(W, H, PPT)
    path = cells(canvas)
    path[5:, :] = True
    floor = ground(canvas, [("garden-grass", cells(canvas, True)), ("gravel-path", path)], seed=8)
    pole = (4.6, 5.1)
    points = {"wire": (46.7 / 64, -211.8 / 64), "shadow": (319.9 / 64, 8.6 / 64)}  # direction 2
    wire, wire_shadow = wires(canvas, [((-25, 5.1), pole), (pole, (35, 5.1))], points)
    perched, flying, shade = (ambient_sheet(n) for n in ("bird-perched", "bird-flying", "bird-flying-shadow"))
    # Spot on the pole (tiles from its position), way it faces, and angle, reach and bend of its flight.
    birds = [((33 / 64, -186 / 64), 0, -2.5, 12, 1.5), ((-14 / 64, -160 / 64), 1, -2.9, 13, -1.5),
             ((15 / 64, -160 / 64), 2, -1.9, 12, 2.0), ((19 / 64, -186 / 64), 1, -2.2, 13, -1.0)]
    idle = [0] * 9 + [1] * 5 + [0] * 7 + [2] * 5 + [0] * 4 + [6] + [0] * 6 + [4] * 2 + [5] + [4] + [5] + [4] * 2 + [0] * 5
    leave, back, flight, total = 38, 104, 40, 165

    def place(bird, u):
        (x, y), _, angle, far, bend = bird
        dx, dy = math.cos(angle), math.sin(angle)
        go, side, climb = far * u * (.35 + .65 * u), bend * math.sin(math.pi * u), 3.5 * (1 - (1 - u) ** 2)
        return pole[0] + x + dx * go - dy * side, pole[1] + y + dy * go + dx * side, climb

    frames = []
    for i in range(total):
        canvas.rgb, canvas.shadow = floor.copy(), wire_shadow.copy()
        wind_pole(canvas, pole, i * 2, 2, "shadow")
        car = (-3 + (i - 14) * .3, 6.6)
        rover(canvas, car, 16, "shadow")
        sitting, wing = [], []
        for k, bird in enumerate(birds):
            out, home = (i - leave - k) / flight, (i - back - 6 * k) / flight
            u = out if out < 1 else 1 - home
            if out <= 0 or home >= 1:
                sitting.append((k, bird))
            elif u < 1:
                x, y, climb = place(bird, u)
                ax, ay, ac = place(bird, u + (.02 if out < 1 else -.02))
                heading = round(math.atan2(ax - x, (y + climb) - (ay + ac)) / (2 * math.pi) * 16) % 16
                flap = (i * 2 + k * 5) % 32
                frame = heading * 9 + (flap % 8 if flap < 24 else 8)
                wing.append((frame, (x, y)))
                height = 3 + climb
                if climb > .8:
                    canvas.sprite(shade, frame, (x + 1.114 * height, y + height - .1 * height), "shadow")
        canvas.apply_shadows()
        wind_pole(canvas, pole, i * 2, 2)
        wind_pole(canvas, pole, i * 2, layer="rotor")
        for k, ((x, y), facing, *_) in sitting:
            canvas.sprite(perched, facing * 8 + idle[(i // 2 + 13 * k) % len(idle)], (pole[0] + x, pole[1] + y))
        paint_wires(canvas, wire)
        rover(canvas, car, 16, tint=ROVER_COLOURS[0])
        for frame, pos in wing:
            canvas.sprite(flying, frame, pos)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "songbirds.gif", FPS)


def furnace_scene():
    W, H, PPT, N = 5, 5.5, 64, 64
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("flower-garden", cells(canvas))]
    plan[1][1][4:6, :] = True
    floor = ground(canvas, plan, seed=13)
    pos = (2.5, 3.5)
    frames = []
    for i in range(N):
        canvas.rgb = floor.copy()
        canvas.shadow[:] = 0
        furnace(canvas, pos, i, "shadow")
        canvas.apply_shadows()
        furnace(canvas, pos, i)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "solar-furnace.gif", 20)


def kiln_scene():
    W, H, PPT, N = 4, 4.5, 64, 64
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("flower-garden", cells(canvas))]
    plan[1][1][3:5, :] = True
    floor = ground(canvas, plan, seed=23)
    pos = (2.0, 2.9)
    frames = []
    for i in range(N):
        canvas.rgb = floor.copy()
        canvas.shadow[:] = 0
        furnace(canvas, pos, i, "shadow", sheets=KILN)
        canvas.apply_shadows()
        furnace(canvas, pos, i, sheets=KILN)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "solar-kiln.gif", 20)


def rover_scene():
    W, H, PPT, N = 5, 4, 64, 64
    canvas = Canvas(W, H, PPT)
    floor = ground(canvas, [("stone-path", cells(canvas, True))], seed=17)
    pos = (2.5, 2.1)
    frames = []
    for i in range(N):
        canvas.rgb = floor.copy()
        canvas.shadow[:] = 0
        rover(canvas, pos, i, "shadow")
        canvas.apply_shadows()
        # Hold each preset, then blend into the next, including across the loop.
        span = N // len(ROVER_COLOURS)
        index, phase = divmod(i, span)
        start = ROVER_COLOURS[index]
        end = ROVER_COLOURS[(index + 1) % len(ROVER_COLOURS)]
        tint = start + (end - start) * smoothstep(span - 6, span, phase)
        rover(canvas, pos, i, tint=tint)
        # The in-game mask covers only small accents. Show the selected colour alongside.
        frame = Image.fromarray(canvas.finish())
        draw = ImageDraw.Draw(frame)
        draw.rounded_rectangle((8, 222, 129, 247), radius=4, fill="#242324", outline="#454545")
        draw.rectangle((14, 228, 27, 241), fill=tuple(np.rint(tint * 255).astype(int)))
        draw.text((34, 226), "Player colour", fill="white", font_size=14)
        frames.append(np.asarray(frame))
    write_gif(frames, HERE / "solar-rover.gif", "50/3")


def turbine_scene(tier, size, pos, fps, seed):
    """One rotor loop on a grass pad; the long afternoon shadow is cut at the right edge."""
    W, H, PPT = *size, 48
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("cottage-garden", cells(canvas))]
    plan[1][1][-2:, :] = True
    floor = ground(canvas, plan, seed=seed)
    frames = []
    for i in range(TURBINE_FRAMES):
        canvas.rgb = floor.copy()
        canvas.shadow[:] = 0
        wind_turbine(canvas, tier, pos, i, "shadow")
        canvas.apply_shadows()
        wind_turbine(canvas, tier, pos, i)
        frames.append(canvas.finish())
    write_gif(frames, HERE / f"{tier}.gif", fps)


def turbine_tech_icons():
    """256x256 technology icons: the turbine without its shadow, fitted to the square."""
    for tier, frame in (("wind-turbine", 0), ("wind-turbine-2", 0)):
        sheets = TURBINE[tier]
        big = Image.new("RGBA", (1600, 1600))
        for sheet_, index in ((sheets["base"], 0), (sheets["anim"], frame)):
            im = Image.fromarray((sheet_.frame(index, 64) * 255 + 0.5).astype(np.uint8), "RGBA")
            x = 800 + sheet_.shift[0] * 64 - im.width / 2
            y = 800 + sheet_.shift[1] * 64 - im.height / 2
            big.alpha_composite(im, (round(x), round(y)))
        big = big.crop(big.getbbox())
        k = 240 / max(big.size)
        big = big.convert("RGBa").resize((round(big.width * k), round(big.height * k)), Image.LANCZOS).convert("RGBA")
        icon = Image.new("RGBA", (256, 256))
        icon.alpha_composite(big, ((256 - big.width) // 2, (256 - big.height) // 2))
        path = GFX / "technology" / f"{tier}.png"
        path.parent.mkdir(exist_ok=True)
        icon.save(path, optimize=True)
        print(f"{path.relative_to(HERE.parents[1])}: {path.stat().st_size / 1e3:.0f} kB")


def thumbnail():
    """The mod's 144x144 thumbnail: a sunflower tracker with its petals open on a flower carpet."""
    canvas = Canvas(4, 4, 72)
    floor = ground(canvas, [("flower-carpet", cells(canvas, True))], seed=19)
    canvas.rgb = floor.copy()
    pos = (1.9, 2.55)
    sunflower_tracker(canvas, pos, 14, "shadow")
    canvas.apply_shadows()
    sunflower_tracker(canvas, pos, 14)
    im = Image.fromarray(canvas.finish()).resize((144, 144), Image.LANCZOS)
    path = MOD / "thumbnail.png"
    im.save(path, optimize=True)
    print(f"{path.relative_to(HERE.parents[1])}: {path.stat().st_size / 1e3:.0f} kB")


def header_icons():
    """The 32x32 level of each item icon, for the README's headers."""
    for path in sorted((GFX / "icons").glob("*.png")):
        Image.open(path).crop((64, 0, 96, 32)).save(HERE / f"icon-{path.name}", optimize=True)


SCENES = {
    "header-icons": header_icons,
    "garden-tiles": garden_tiles,
    "garden-growth": garden_growth,
    "planter-box": planter_scene,
    "garden-paths": garden_paths,
    "overgrown-concrete": overgrown_concrete,
    "wind-pole": wind_pole_scene,
    "butterflies": butterflies_scene,
    "fireflies": fireflies_scene,
    "songbirds": songbirds_scene,
    "solar-furnace": furnace_scene,
    "solar-kiln": kiln_scene,
    "rover": rover_scene,
    "wind-turbine": lambda: turbine_scene("wind-turbine", (11, 10), (3.5, 7.5), 30, 21),
    "timber-wind-turbine": lambda: turbine_scene("timber-wind-turbine", (13, 10.5), (4, 8), 27, 22),
    "wind-turbine-2": lambda: turbine_scene("wind-turbine-2", (13, 14), (5, 11), 24, 23),
    "turbine-tech": turbine_tech_icons,
    "thumbnail": thumbnail,
}

if __name__ == "__main__":
    for name in sys.argv[1:] or SCENES:
        SCENES[name]()
