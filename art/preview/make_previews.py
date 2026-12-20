"""Builds the README and mod-portal previews from the mod's own sprites.

Writes art/preview/*.gif, art/preview/garden-tiles.png and solarpunk/thumbnail.png. Nothing is
rendered in the game: each frame is put together the way Factorio layers sprites (ground tiles,
belts, shadows, objects by row, arms and rotors, wires, then night light), so the result is close
to the game but is not a screenshot. Belts, inserters and stone path are vanilla sprites, read
from the game's data folder.

Needs Pillow, numpy and ffmpeg on PATH. Set FACTORIO_DATA if the game is not in the Steam folder.

    python art/preview/make_previews.py                 # everything
    python art/preview/make_previews.py factory rover   # names: see SCENES at the bottom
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

PLAYER_COLOUR = (0.869, 0.5, 0.13)  # the default player orange, for the rover's mask
SHADOW = 0.5  # how much a shadow darkens the ground
COPPER = (0.78, 0.47, 0.27)
NIGHT_AMBIENT = np.array([0.11, 0.13, 0.22], np.float32)
FULL_DARK = 0.85  # Nauvis at midnight

# Garden tiers in draw order (their tile layers), with the mod's {2x2, 4x4} probabilities.
GARDEN = {
    "garden-grass": (0.7, 0.5),
    "flower-meadow": (0.7, 0.85),
    "cottage-garden": (0.7, 0.85),
    "flower-garden": (0.7, 0.85),
    "flower-carpet": (1.0, 1.0),
}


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
        return cls(files, number("width"), number("height"), (sx / 32, sy / 32), number("line_length"),
                   int(per_file[1]) if per_file else None)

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


LAMP_POST = {k: sheet("lamp-post-pole", k) for k in ("base", "shadow", "glow")}
WIND_POLE = {k: sheet("wind-pole", k) for k in ("base", "shadow", "anim", "anim-shadow")}
FURNACE = {k: sheet("solar-furnace", k) for k in ("base", "anim", "shadow", "glow", "service", "fire")}
ROVER = {k: sheet("solar-rover", k) for k in ("main", "mask", "shadow", "glow")}

BELT = Sheet([BASE / "entity/transport-belt/transport-belt.png"], 128, 128, line_length=16)
BELT_ROW = {"east": 0, "west": 1}
INSERTER_PLATFORM = Sheet([BASE / "entity/inserter/inserter-platform.png"], 105, 79,
                          shift=(1.5 / 32, 6.5 / 32), line_length=4)
HAND_BASE = image(BASE / "entity/inserter/inserter-hand-base.png")
HAND_OPEN = image(BASE / "entity/inserter/inserter-hand-open.png")
HAND_CLOSED = image(BASE / "entity/inserter/inserter-hand-closed.png")


def icon(name, size_tiles):
    """A vanilla item icon (the 64 px mip level) drawn size_tiles wide, as items on belts are."""
    return Sheet([BASE / f"icons/{name}.png"], 64, 64, scale=size_tiles * 32 / 64)


ORE = icon("iron-ore", 0.42)
PLATE = icon("iron-plate", 0.42)

# Wire points in tiles from the pole's position (the prototypes' connection_points, copper only).
LAMP_POST_WIRE = {"wire": (0.0, -3.057), "shadow": (3.796, 0.006)}
WIND_POLE_WIRE = {"wire": (0.0, -203 / 64), "shadow": (272.4 / 64, 16.7 / 64)}  # direction 0
LAMP_LIGHT = {"shift": (-0.29, 0.15), "size": 28, "intensity": 0.8, "colour": (1.0, 0.76, 0.46)}


# --- canvas ------------------------------------------------------------------------------------

class Canvas:
    """One frame: colour, a shadow mask and (at night) a light map, in pixels; positions in tiles."""

    def __init__(self, width, height, ppt, origin=(0.0, 0.0)):
        self.ppt = ppt
        self.ox, self.oy = origin
        self.tiles_w, self.tiles_h = width, height
        self.W, self.H = round(width * ppt), round(height * ppt)
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.shadow = np.zeros((self.H, self.W), np.float32)
        self.light = np.zeros((self.H, self.W, 3), np.float32)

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
        elif mode == "light":
            self.light[sy, sx] += colour * alpha * gain

    def sprite(self, sheet_, frame, pos, mode="alpha", **kw):
        x, y = pos
        self.paint(sheet_.frame(frame, self.ppt), (x + sheet_.shift[0], y + sheet_.shift[1]), mode, **kw)

    def apply_shadows(self, extra=None):
        mask = self.shadow if extra is None else np.maximum(self.shadow, extra)
        self.rgb *= 1 - SHADOW * mask[..., None]

    def add_light(self, pos, size, intensity, colour):
        """A basic light: a soft pool whose reach grows with the prototype's size."""
        cx, cy = self.px(*pos)
        ys, xs = np.mgrid[0:self.H, 0:self.W]
        r = np.hypot(xs - cx, ys - cy) / self.ppt
        falloff = intensity * np.exp(-(r / (size * 0.11)) ** 2)
        self.light += falloff[..., None] * np.array(colour, np.float32)

    def finish(self, darkness=0.0):
        rgb = self.rgb
        if darkness > 0:
            t = darkness / FULL_DARK
            lit = (1 - t * (1 - NIGHT_AMBIENT)) + t * self.light
            rgb = rgb * np.clip(lit, 0, 1)
        return (np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)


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


def variant_count(name, size):
    if name == "stone-path":
        return image(BASE / f"terrain/stone-path/stone-path-{size}.png").width // (64 * size)
    return 16


def lay_tiles(canvas, name, cells, rng):
    """Fills the cells with the tile's 4x4, 2x2 and 1x1 variants, largest first, as the game does."""
    rows, cols = cells.shape
    layer = np.zeros((rows * canvas.ppt, cols * canvas.ppt, 3), np.float32)
    free = cells.copy()
    p2, p4 = GARDEN.get(name, (0.8, 0.8))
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
    transitions; stone path keeps a hard edge."""
    rng = random.Random(seed)
    nrng = np.random.default_rng(seed)
    p = canvas.ppt
    for name, cells in plan:
        if not cells.any():
            continue
        soft = name != "stone-path"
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
    return canvas.rgb.copy()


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


def stretched(im, a_px, b_px, top_at_a):
    """The inserter hand pictures, stretched from a to b and turned to point along it."""
    length = max(2, int(round(math.dist(a_px, b_px))))
    width = max(1, int(round(im.width * length / im.height)))
    part = resized(im, (width, length))
    vx, vy = (b_px[0] - a_px[0], b_px[1] - a_px[1]) if top_at_a else (a_px[0] - b_px[0], a_px[1] - b_px[1])
    angle = 90 - math.degrees(math.atan2(vy, vx))
    part = part.convert("RGBa").rotate(angle, resample=Image.BICUBIC, expand=True).convert("RGBA")
    return to_array(part), ((a_px[0] + b_px[0]) / 2, (a_px[1] + b_px[1]) / 2)


def swing(phase):
    """Inserter arm, 0 at the pick-up and 1 at the drop, with short pauses at both ends."""
    phase %= 1.0
    if phase < 0.08:
        return 0.0, False
    if phase < 0.46:
        t = (phase - 0.08) / 0.38
        return t * t * (3 - 2 * t), True
    if phase < 0.54:
        return 1.0, False
    if phase < 0.92:
        t = (phase - 0.54) / 0.38
        return 1 - t * t * (3 - 2 * t), False
    return 0.0, False


def inserter_arm(canvas, pos, phase, carrying, reverse=False):
    """A vanilla inserter that picks up 1 tile south and drops 1.2 tiles north (reverse: north to
    south). The arm turns through the east side."""
    s, loaded = swing(phase)
    angle = math.radians(-90 + 180 * s if reverse else 90 - 180 * s)  # screen angle
    reach = 1.0 + 0.2 * s
    shoulder = (pos[0], pos[1] - 0.25)
    tip = (pos[0] + reach * math.cos(angle), pos[1] + reach * math.sin(angle) - 0.3)
    elbow = ((shoulder[0] + tip[0]) / 2, (shoulder[1] + tip[1]) / 2 - 0.45)
    S, E, T = canvas.px(*shoulder), canvas.px(*elbow), canvas.px(*tip)
    base, c1 = stretched(HAND_BASE, S, E, top_at_a=True)
    hand, c2 = stretched(HAND_CLOSED if loaded else HAND_OPEN, E, T, top_at_a=False)
    canvas.paint(base, ((c1[0] / canvas.ppt) + canvas.ox, (c1[1] / canvas.ppt) + canvas.oy))
    canvas.paint(hand, ((c2[0] / canvas.ppt) + canvas.ox, (c2[1] / canvas.ppt) + canvas.oy))
    if loaded:
        canvas.sprite(carrying, 0, tip)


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


def lamp_post(canvas, pos, layer="body", lit=False):
    if layer == "shadow":
        canvas.sprite(LAMP_POST["shadow"], 0, pos, "shadow")
    elif layer == "body":
        canvas.sprite(LAMP_POST["base"], 0, pos)
    elif layer == "light" and lit:
        canvas.sprite(LAMP_POST["glow"], 0, pos, "light", gain=2.0)
        x, y = pos
        canvas.add_light((x + LAMP_LIGHT["shift"][0], y + LAMP_LIGHT["shift"][1]),
                         LAMP_LIGHT["size"], LAMP_LIGHT["intensity"], LAMP_LIGHT["colour"])


def furnace(canvas, pos, frame, layer="body", working=True):
    if layer == "shadow":
        canvas.sprite(FURNACE["shadow"], 0, pos, "shadow")
    elif layer == "body":
        canvas.sprite(FURNACE["base"], 0, pos)
        canvas.sprite(FURNACE["anim"], frame % 64, pos)
        if working:
            canvas.sprite(FURNACE["glow"], 0, pos, "add")
            canvas.sprite(FURNACE["fire"], frame % 64, pos, "add")


def rover(canvas, pos, direction, layer="body"):
    if layer == "shadow":
        canvas.sprite(ROVER["shadow"], direction, pos, "shadow")
    elif layer == "body":
        canvas.sprite(ROVER["main"], direction, pos)
        canvas.sprite(ROVER["mask"], direction, pos, tint=PLAYER_COLOUR)
        canvas.sprite(ROVER["glow"], direction, pos, "add")


def belt(canvas, y, x0, x1, heading, frame):
    row = BELT_ROW[heading]
    for x in range(x0, x1):
        canvas.sprite(BELT, row * 16 + frame % 16, (x + 0.5, y))


def belt_items(canvas, y, x0, x1, heading, item, lanes, spacing, offset, pattern):
    """Items on both or one lane, moving offset tiles; pattern[k % len] says if slot k has one."""
    sign = 1 if heading == "east" else -1
    first = math.floor((x0 - 1 - sign * offset) / spacing)
    for k in range(first, first + int((x1 - x0 + 2) / spacing) + 2):
        x = k * spacing + sign * offset
        if x0 - 0.5 <= x <= x1 + 0.5:
            for lane in lanes:
                if pattern[(k + lane * 7) % len(pattern)]:
                    canvas.sprite(item, 0, (x, y + (lane - 0.5) * 0.46))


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

def factory():
    """16:9 at the game's default zoom: a smelting row of solar furnaces fed by belts and
    inserters, wind poles carrying the power line, lamp-posts along a stone road, the rover
    driving past, and every garden tier."""
    W, H, PPT, N = 30, 16.875, 32, 96
    canvas = Canvas(W, H, PPT)
    plan = {name: cells(canvas) for name in [*GARDEN, "stone-path"]}
    plan["garden-grass"][:] = True
    plan["flower-meadow"][0:2, 0:18] = True
    plan["flower-carpet"][0:6, 18:30] = True
    plan["cottage-garden"][7:11, 0:10] = True
    plan["cottage-garden"][7:11, 20:30] = True
    plan["flower-garden"][7:11, 10:20] = True
    plan["flower-meadow"][14:17, :] = True
    plan["flower-garden"][15:17, 9:16] = True
    plan["flower-carpet"][15:17, 22:28] = True
    plan["stone-path"][12:14, :] = True
    floor = ground(canvas, list(plan.items()), seed=7)

    furnaces = [(3.5 + 4 * i, 3.5) for i in range(4)]
    feeders = [(x - 1, 5.5) for x, _ in furnaces]  # ore from the belt's north lane
    takers = [(x + 1, 5.5) for x, _ in furnaces]  # plates onto its south lane
    poles = [(5, 9), (15, 9), (25, 9)]
    posts = [(2.5 + 6 * i, 11.5) for i in range(5)]
    wind_wire, wind_shadow = wires(canvas, list(zip([(-5, 9)] + poles, poles + [(35, 9)])), WIND_POLE_WIRE)
    post_wire, post_shadow = wires(canvas, list(zip([(-3.5, 11.5)] + posts, posts + [(32.5, 11.5)])), LAMP_POST_WIRE)
    tie = wires(canvas, [((14.5, 11.5), (15, 9))],
                lambda p: LAMP_POST_WIRE if p == (14.5, 11.5) else WIND_POLE_WIRE)
    wire_all = np.maximum.reduce([wind_wire, post_wire, tie[0]])
    shadow_static = np.maximum.reduce([wind_shadow, post_shadow, tie[1]])

    rng = random.Random(3)
    ore_pattern = [rng.random() < 0.85 for _ in range(20)]
    plate_pattern = [rng.random() < 0.6 for _ in range(12)]

    frames = []
    for i in range(N):
        canvas.rgb = floor.copy()
        canvas.shadow = shadow_static.copy()
        offset = 6 * i / N  # a yellow belt moves 6 tiles in the loop (1/16 tile every 2 ticks)
        belt(canvas, 6.5, 0, W, "west", 2 * i)
        belt_items(canvas, 6.5, 0, W, "west", ORE, (0,), 0.3, offset, ore_pattern)
        belt_items(canvas, 6.5, 0, W, "west", PLATE, (1,), 0.5, offset, plate_pattern)
        rover_pos = (-3 + 36 * i / N, 13.0)
        for p in poles:
            wind_pole(canvas, p, i + 5 * p[0], layer="shadow")
        for p in posts:
            lamp_post(canvas, p, "shadow")
        for p in furnaces:
            furnace(canvas, p, i, "shadow")
        rover(canvas, rover_pos, 16, "shadow")
        canvas.apply_shadows()

        frame_furnace = int(i * 64 / N)
        objects = [(p[1], lambda p=p: furnace(canvas, p, frame_furnace + int(p[0]))) for p in furnaces]
        objects += [(p[1], lambda p=p: canvas.sprite(INSERTER_PLATFORM, 0, p)) for p in feeders]
        objects += [(p[1], lambda p=p: canvas.sprite(INSERTER_PLATFORM, 2, p)) for p in takers]
        objects += [(p[1], lambda p=p: wind_pole(canvas, p, i)) for p in poles]
        objects += [(p[1], lambda p=p: lamp_post(canvas, p)) for p in posts]
        objects += [(rover_pos[1], lambda: rover(canvas, rover_pos, 16))]
        for _, draw in sorted(objects, key=lambda o: o[0]):
            draw()
        above = [(p[1], lambda p=p, k=k: inserter_arm(canvas, p, i / 48 + k * 0.27, ORE)) for k, p in enumerate(feeders)]
        above += [(p[1], lambda p=p, k=k: inserter_arm(canvas, p, i / 48 + k * 0.27 + 0.5, PLATE, reverse=True))
                  for k, p in enumerate(takers)]
        above += [(p[1], lambda p=p: wind_pole(canvas, p, i + 5 * p[0], layer="rotor")) for p in poles]
        for _, draw in sorted(above, key=lambda o: o[0]):
            draw()
        paint_wires(canvas, wire_all)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "factory.gif", 25)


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


def lamp_post_scene():
    """Two lamp-posts by a stone path, from day through a night and back."""
    W, H, PPT, N = 10, 5, 64, 72
    canvas = Canvas(W, H, PPT)
    plan = [("garden-grass", cells(canvas, True)), ("flower-meadow", cells(canvas)), ("stone-path", cells(canvas))]
    plan[1][1][0:2, :] = True
    plan[2][1][4:5, :] = True
    floor = ground(canvas, plan, seed=5)
    posts = [(2.5, 3.5), (7.5, 3.5)]
    wire, wire_shadow = wires(canvas, [((-2.5, 3.5), posts[0]), (posts[0], posts[1]), (posts[1], (12.5, 3.5))], LAMP_POST_WIRE)

    def darkness(i):
        if i < 14 or i >= 60:
            return 0.0
        if i < 26:
            return FULL_DARK * (i - 14) / 12
        if i < 48:
            return FULL_DARK
        return FULL_DARK * (60 - i) / 12

    frames = []
    for i in range(N):
        canvas.rgb = floor.copy()
        canvas.shadow = wire_shadow.copy()
        canvas.light[:] = 0
        for p in posts:
            lamp_post(canvas, p, "shadow")
        canvas.apply_shadows()
        for p in posts:
            lamp_post(canvas, p)
        paint_wires(canvas, wire)
        for p in posts:
            lamp_post(canvas, p, "light", lit=True)
        frames.append(canvas.finish(darkness(i)))
    write_gif(frames, HERE / "lamp-post-pole.gif", "100/7")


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
        rover(canvas, pos, i)
        frames.append(canvas.finish())
    write_gif(frames, HERE / "solar-rover.gif", "50/3")


def thumbnail():
    """The mod's 144x144 thumbnail: a working solar furnace on a flower carpet."""
    canvas = Canvas(5, 5, 64)
    floor = ground(canvas, [("flower-carpet", cells(canvas, True))], seed=19)
    canvas.rgb = floor.copy()
    pos = (2.3, 3.0)
    furnace(canvas, pos, 20, "shadow")
    canvas.apply_shadows()
    furnace(canvas, pos, 20)
    im = Image.fromarray(canvas.finish()).resize((144, 144), Image.LANCZOS)
    path = MOD / "thumbnail.png"
    im.save(path, optimize=True)
    print(f"{path.relative_to(HERE.parents[1])}: {path.stat().st_size / 1e3:.0f} kB")


SCENES = {
    "factory": factory,
    "garden-tiles": garden_tiles,
    "lamp-post-pole": lamp_post_scene,
    "wind-pole": wind_pole_scene,
    "solar-furnace": furnace_scene,
    "rover": rover_scene,
    "thumbnail": thumbnail,
}

if __name__ == "__main__":
    for name in sys.argv[1:] or SCENES:
        SCENES[name]()
