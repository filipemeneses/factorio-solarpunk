"""Makes the mod's PNGs as small as they get for the zip. Used by dev/publish.py and art/save_space.py.

Each PNG ships as the smallest of: the original; re-saved with invisible pixels cleared; or pngquant's 256-colour
palette at quality 80 or better, 70 for big sheets (skipped for any image it can't keep at that quality). Vanilla
ships palette PNGs too. Then, without changing a pixel:
- 7-Zip packs the pixels. It writes the same format as every PNG, but searches harder.
- Floors, which have no clear areas, also get their palette sorted from dark to light, and store how each pixel differs
  from its neighbours. That is 4 to 9% smaller. Sprites come out bigger that way, so each image takes what suits it.
Every packed image is unpacked again and compared before it is used.

Results are kept in a folder of the system's temporary files, so only new images take time: about six minutes for all of
them, seconds after that. Needs Pillow and numpy, pngquant and 7-Zip; whatever is missing is left out, and said.
"""
import hashlib
import io
import os
import shutil
import struct
import subprocess
import tempfile
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

try:
    import numpy as np
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None
except ImportError:
    np = None

PNGQUANT = shutil.which("pngquant")
SEVEN_ZIP = shutil.which("7z") or next((p for p in (r"C:\Program Files\7-Zip\7z.exe",) if os.path.exists(p)), None)
MISSING = [name for name, tool in (("Pillow and numpy", np), ("pngquant", PNGQUANT), ("7-Zip", SEVEN_ZIP)) if not tool]
CACHE = Path(tempfile.gettempdir()) / "solarpunk-png-cache"
# pngquant stops adding colours to a picture once it is this good, of 100. 100 always takes all 256. Measured on 2026-12-23 for the
# whole zip: 95 saves about 9 MB and 90 about 14 MB, but at 90 the garden pond gets specks and the floors lose their rust tint.
MOST = 100
VERSION = ("3" if MOST == 100 else f"3-{MOST}") + "".join(MISSING)  # raise the number when this file packs differently
SMALL = 100_000  # bytes of pixels. Below that, starting 7-Zip takes longer than the few bytes it saves are worth
JOBS = min(8, max(1, (os.cpu_count() or 2) - 2))


def lossless_png(data):
    """The PNG re-saved with fully transparent pixels made black."""
    im = Image.open(io.BytesIO(data))
    mode = im.mode
    if mode in ("RGBA", "LA"):
        rgba = im.convert("RGBA")
        visible = rgba.getchannel("A").point(lambda a: 255 if a else 0)
        im = Image.composite(rgba, Image.new("RGBA", rgba.size, (0, 0, 0, 0)), visible).convert(mode)
    out = io.BytesIO()
    im.save(out, "PNG", optimize=True, compress_level=9)
    return out.getvalue()


def palette_png(data):
    """pngquant's 256-colour version at quality 80 or better, or None. At 80 no difference shows at
    twice the game's size, and the large animations and flower tiles shrink to about a third; at 90 most
    of them were refused. A big sheet may go down to 70, which the bicycle's (73 and 78) and the watering drone's need: at 37 dB
    it is still as close as the others, and about what the game's own compression loses."""
    result = subprocess.run([PNGQUANT, f"--quality={70 if len(data) > 100_000 else 80}-{MOST}", "--speed=1", "--strip", "-"],
                            input=data, capture_output=True)
    return result.stdout if result.returncode == 0 and result.stdout else None


def deflate(raw):
    """The bytes in zlib's format. 7-Zip has no zlib files, but its gzip files hold the same data in another wrapper."""
    if not SEVEN_ZIP or len(raw) < SMALL:
        return zlib.compress(raw, 9)
    out = subprocess.run([SEVEN_ZIP, "a", "-tgzip", "-mx=9", "-mfb=258", "-mpass=1", "-si", "-so", "x"],
                         input=raw, capture_output=True, check=True).stdout
    assert out[:3] == b"\x1f\x8b\x08", "not a gzip file"
    start = 10
    if out[3] & 8:  # a file name
        start = out.index(b"\0", start) + 1
    return b"\x78\xda" + out[start:-8] + struct.pack(">I", zlib.adler32(raw))


def chunks(data):
    at = 8
    while at < len(data):
        size = struct.unpack(">I", data[at:at + 4])[0]
        yield data[at + 4:at + 8], data[at + 8:at + 8 + size]
        at += 12 + size


def assemble(parts):
    return b"\x89PNG\r\n\x1a\n" + b"".join(
        struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body)) for kind, body in parts)


def filtered(pixels, kind):
    """One-byte pixels as PNG lines, each pixel less its left (1), upper (2), average (3) or likeliest (4) neighbour."""
    a = pixels.astype(np.int16)
    if kind:
        left = np.pad(a, ((0, 0), (1, 0)))[:, :-1]
        up = np.pad(a, ((1, 0), (0, 0)))[:-1]
        if kind == 1: a = a - left
        elif kind == 2: a = a - up
        elif kind == 3: a = a - (left + up) // 2
        else:
            corner = np.pad(a, ((1, 0), (1, 0)))[:-1, :-1]
            to_left, to_up, to_corner = abs(up - corner), abs(left - corner), abs(left + up - 2 * corner)
            a = a - np.where((to_left <= to_up) & (to_left <= to_corner), left, np.where(to_up <= to_corner, up, corner))
    return np.concatenate([np.full((len(a), 1), kind, np.uint8), (a & 255).astype(np.uint8)], axis=1).tobytes()


def sorted_palette(data):
    """A palette PNG's (lines, PLTE, tRNS) with the palette from dark to light and the best filter, or None if plain lines are better."""
    image = Image.open(io.BytesIO(data))
    parts = dict(chunks(data))
    if image.mode != "P" or parts[b"IHDR"][8] != 8:
        return None
    pixels = np.asarray(image)
    palette = np.frombuffer(parts[b"PLTE"], np.uint8).reshape(-1, 3)
    alpha = np.frombuffer(parts.get(b"tRNS", b"").ljust(len(palette), b"\xff"), np.uint8)
    order = np.argsort(palette @ np.array([299, 587, 114]) + alpha * 1000.0, kind="stable")
    place = np.zeros(256, np.uint8)
    place[order] = np.arange(len(order))
    pixels = place[pixels]
    # A taste of every line kind on a strip from the middle tells which is worth packing in full.
    middle = pixels[len(pixels) // 3:][:256]
    sizes = [len(zlib.compress(filtered(middle, kind), 6)) for kind in range(5)]
    best = sizes.index(min(sizes))
    if best == 0:
        return None
    return filtered(pixels, best), palette[order].tobytes(), alpha[order].tobytes().rstrip(b"\xff")


def squeeze(data):
    """The same picture, packed harder."""
    parts = list(chunks(data))
    head = [p for p in parts if p[0] not in (b"IDAT", b"IEND")]
    versions = [head + [(b"IDAT", deflate(zlib.decompress(b"".join(body for kind, body in parts if kind == b"IDAT"))))]]
    if np and (found := sorted_palette(data)):
        lines, palette, alpha = found
        versions.append([parts[0], (b"PLTE", palette)] + [(b"tRNS", alpha)] * bool(alpha) + [(b"IDAT", deflate(lines))])
    out = min((assemble(v + [(b"IEND", b"")]) for v in versions), key=len)
    if len(out) >= len(data):
        return data
    if np:
        before, after = (Image.open(io.BytesIO(d)).convert("RGBA").tobytes() for d in (data, out))
        assert before == after, "the packed picture differs"
    return out


def smallest_png(data):
    kept = CACHE / f"{hashlib.sha1(data).hexdigest()}-{VERSION}.packed"
    if kept.exists():
        stored = kept.read_bytes()
        check, png = stored[:20], stored[20:]
        if hashlib.sha1(png).digest() == check: return png  # a crash once left files full of zeros
    versions = [data]
    if np: versions.append(lossless_png(data))
    if PNGQUANT: versions.append(palette_png(data))
    out = squeeze(min((v for v in versions if v), key=len))
    CACHE.mkdir(exist_ok=True)
    part = kept.with_suffix(f".{os.getpid()}-{id(data)}.part")  # another run may be writing the same picture
    part.write_bytes(hashlib.sha1(out).digest() + out)
    try:
        os.replace(part, kept)
    except PermissionError:  # the other run is reading or writing it just now, with the same result
        part.unlink()
    return out


def looks_like(packed, data):
    """Is a packed picture the original, give or take what a palette of 256 colours changes?"""
    new, old = (Image.open(io.BytesIO(d)).convert("RGBA") for d in (packed, data))
    if new.size != old.size: return False
    new, old = (np.asarray(im).astype(np.int32) for im in (new, old))
    new, old = (np.concatenate([a[..., :3] * a[..., 3:] // 255, a[..., 3:]], axis=2) for a in (new, old))
    seen = (new[..., 3] > 0) | (old[..., 3] > 0)
    return not seen.any() or float(((new - old)[seen] ** 2).mean()) < 65  # 30 dB; the most that pngquant changes is 36 to 38


def smallest_pngs(images):
    """The same for many images at once, in order."""
    with ThreadPoolExecutor(JOBS) as pool:
        yield from pool.map(smallest_png, images)
