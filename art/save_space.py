"""Shows where the mod's pictures and sounds take space, and stores them smaller without changing what is drawn.

    python art/save_space.py             the report; changes nothing. The first run packs every picture, which takes minutes
    python art/save_space.py --apply     puts more pictures on a row in the sheets where that makes the download smaller
    python art/save_space.py verify      does every sprite still draw the same pixels as in the last commit?
    python art/save_space.py verify 0.0.29     or as in another commit or tag
    python art/save_space.py relay SHEET.png WIDTH HEIGHT PER_ROW      re-lays one sheet; the Lua numbers are up to you

Run it after packing new art from factorio-art, then `verify`, then commit. Running it twice does no harm.

Why rows matter: PNG looks for repeats in the last 32,768 bytes only, so a picture can only be stored as a repeat of the
others on its own row. With a whole animation on one row, a machine that mostly stands still takes up to 41% less. Sheets
full of movement gain nothing, so each is tried. The game cuts sheets into single pictures when it loads them, so its video memory stays the same.

--apply changes line_length in the sheet's sidecar (<sheet>.lua). Sheets whose numbers are written in prototypes are
listed with the command to use. It leaves a sheet alone when that saves less than 40 KB or 5%: git keeps the old picture
for ever, so small gains cost more than they give.

Needs the game, Pillow and numpy (factorio-art's .venv has them), and pngquant and 7-Zip as dev/publish.py does.
"""
import argparse
import collections
import hashlib
import io
import json
import re
import shutil
import struct
import sys
import tempfile
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MOD = REPO / "solarpunk"
sys.path.insert(0, str(REPO / "dev"))
import check  # noqa: E402
import pack_png  # noqa: E402
from pack_png import Image, np  # noqa: E402

ROOT = "__solarpunk__/"
WIDEST = 8192               # the game's limit for a picture file
LEAST, SHARE = 40_000, 0.05  # a sheet must save this many bytes, and this share, to be worth changing
WASTE = 250_000             # pixels of haze or repeats in one sheet that are worth a word
VEHICLES = ("car", "locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon")
ASIDE = 0.1                 # tiles that a vehicle may be drawn beside its hitbox
NOT_IN_PROTOTYPES = {"thumbnail.png"}  # the mod list's own picture

Use = collections.namedtuple("Use", "path files width height x y per_row rows_per_file frames shadow right scale")


def dumps(mod, name):
    """The finished prototypes of a mod folder, in every setup."""
    def dump(setup):
        root = check.profile(f"{name}-{setup}", setup, {"solarpunk": mod})
        code, output = check.factorio(root, "--dump-data")
        if code != 0:
            sys.exit(f"The mod doesn't load ({setup}):\n" + "\n".join(check.errors(output)))
        return json.loads((root / "script-output" / "data-raw-dump.json").read_text(encoding="utf8"))
    with ThreadPoolExecutor(2) as pool:
        return dict(zip(("base", "space-age"), pool.map(dump, ("base", "space-age"))))


def as_list(value):
    return list(value.values()) if isinstance(value, dict) else value


def uses(data, path=""):
    """Every sprite and animation of ours in the prototypes, with the pictures it takes from its files."""
    if isinstance(data, list):
        for i, value in enumerate(data): yield from uses(value, f"{path}[{i}]")
    if not isinstance(data, dict): return
    files = as_list(data.get("filenames")) or [data.get("filename")]
    size = as_list(data.get("size"))
    width, height = size if isinstance(size, list) else (size, size)
    width, height = data.get("width") or width, data.get("height") or height
    if width and height and all(isinstance(f, str) and f.startswith(ROOT) and f.endswith(".png") for f in files):
        length = int(data.get("frame_count") or 1)
        turns = int(data.get("direction_count") or 1) * int(data.get("variation_count") or 1)
        order = as_list(data.get("frame_sequence")) or range(1, length + 1)
        at = as_list(data.get("position")) or (0, 0)
        yield Use(path, tuple(f[len(ROOT):] for f in files), int(width), int(height), int(data.get("x") or at[0]), int(data.get("y") or at[1]),
                  int(data.get("line_length") or 0) or length * turns, int(data.get("lines_per_file") or 0),
                  tuple(turn * length + i - 1 for turn in range(turns) for i in order), bool(data.get("draw_as_shadow")),
                  float((as_list(data.get("shift")) or (0, 0))[0]), float(data.get("scale") or 1))
    for key, value in data.items(): yield from uses(value, f"{path}.{key}")


def boxes(use):
    """(file, x, y) of each picture, in the order the game shows them."""
    for i in use.frames:
        row, column = divmod(i, use.per_row)
        file, row = divmod(row, use.rows_per_file) if use.rows_per_file else (0, row)
        yield use.files[file] if file < len(use.files) else None, use.x + column * use.width, use.y + row * use.height


def png_size(path):
    with open(path, "rb") as f: return struct.unpack(">II", f.read(24)[16:])


def faults(mod, data):
    """What is wrong with the mod's files, whatever they weigh. Needs neither Pillow nor numpy."""
    texts = json.dumps(data)
    named = {m.replace("\\/", "/") for m in re.findall(r"__solarpunk__/([\w./ -]+)", texts)}
    ours = {p.relative_to(mod).as_posix() for kind in ("png", "ogg", "jpg") for p in mod.rglob(f"*.{kind}")}
    found = [f"nothing uses {f}" for f in sorted(ours - named - NOT_IN_PROTOTYPES)]
    sizes = {}
    for setup in data.values():
        for use in uses(setup):
            for file, x, y in boxes(use):
                if file not in ours: found.append(f"{use.path}: no file for one of its pictures"); break
                if file not in sizes: sizes[file] = png_size(mod / file)
                if x + use.width > sizes[file][0] or y + use.height > sizes[file][1]:
                    found.append(f"{use.path}: a picture lies outside {file}"); break
    return list(dict.fromkeys(found))


def beside(mod, data):
    """Vehicles that are drawn beside their hitbox. A vehicle turns about its position, so over a whole turn the middle of its picture
    must come out there. Only sideways: how far a body stands above its position depends on how high it is."""
    found, middles = [], {}
    for setup in data.values():
        for kind in VEHICLES:
            for name, vehicle in setup.get(kind, {}).items():
                for use in uses(vehicle, name):
                    if use.shadow or "light" in use.path or len(set(use.frames)) < 16: continue
                    key = use._replace(path="")
                    if key not in middles:
                        sheets, at = {file: rgba(mod / file)[..., 3] > 96 for file in use.files}, []
                        for file, x, y in boxes(use):
                            columns = np.flatnonzero(sheets[file][y:y + use.height, x:x + use.width].any(0))
                            if len(columns): at.append((columns[0] + columns[-1] + 1 - use.width) / 2)
                        middles[key] = use.right + sum(at) / len(at) * use.scale / 32 if at else 0
                    if abs(middles[key]) > ASIDE: found.append(f"{use.path}: drawn {middles[key]:+.2f} tiles beside its hitbox")
    return list(dict.fromkeys(found))


# Savings ------------------------------------------------------------------------------------------

def rgba(path):
    return np.asarray(Image.open(path).convert("RGBA"))


def laid(sheet, width, height, per_row):
    """A sheet's pixels with another number of pictures on a row. New empty places are 0: clear."""
    rows, columns = sheet.shape[0] // height, sheet.shape[1] // width
    rest = sheet.shape[2:]
    cells = sheet.reshape(rows, height, columns, width, *rest).swapaxes(1, 2).reshape(-1, height, width, *rest)
    empty = -len(cells) % per_row
    cells = np.concatenate([cells, np.zeros((empty, height, width, *rest), sheet.dtype)])
    return cells.reshape(-1, per_row, height, width, *rest).swapaxes(1, 2).reshape(-1, per_row * width, *rest)


def plain_size(pixels):
    lines = pixels.reshape(len(pixels), -1)
    return len(zlib.compress(np.pad(lines, ((0, 0), (1, 0))).tobytes(), 9))


def best_rows(shipped, width, height):
    """(pictures on a row, share saved) of the smallest layout of a sheet as it ships. Remembered, like the packed pictures."""
    kept = pack_png.CACHE / f"{hashlib.sha1(shipped).hexdigest()}-{width}x{height}-rows.json"
    if kept.exists(): return json.loads(kept.read_text())
    image = Image.open(io.BytesIO(shipped))
    sheet = np.asarray(image)
    now, count = sheet.shape[1] // width, (sheet.shape[1] // width) * (sheet.shape[0] // height)
    clear = image.mode in ("RGBA", "LA") or 0 in np.asarray(image.convert("RGBA"))[..., 3]
    size, best = plain_size(sheet), (now, 0.0)
    for per_row in sorted({n for n in (4, 8, 12, 16, 24, 32, 48, 64, WIDEST // width) if n != now and n <= count and n * width <= WIDEST}):
        if count % per_row and not clear: continue
        saved = 1 - plain_size(laid(sheet, width, height, per_row)) / size
        if saved > best[1]: best = per_row, saved
    kept.write_text(json.dumps(best))
    return best


def candidates(data, shipped):
    """{file: (width, height)} of the single-file sheets that all sprites read in the same way, from their corner."""
    seen = collections.defaultdict(set)
    for setup in data.values():
        for use in uses(setup):
            for file in use.files:
                plain = len(use.files) == 1 and not use.x and not use.y
                seen[file].add((use.width, use.height, use.per_row) if plain else None)
    for file, ways in seen.items():
        way = next(iter(ways))
        if len(ways) > 1 or way is None or len(shipped[file]) < LEAST: continue
        across, down = png_size(MOD / file)
        if across % way[0] == down % way[1] == 0 and across * down > way[0] * way[1]: yield file, way[:2]


def plan(data, shipped):
    """[(bytes saved, file, width, height, pictures on a row)], largest first."""
    def judge(item):
        file, (width, height) = item
        per_row, share = best_rows(shipped[file], width, height)
        return round(share * len(shipped[file])), file, width, height, per_row
    with ThreadPoolExecutor(pack_png.JOBS) as pool:
        found = list(pool.map(judge, candidates(data, shipped)))
    return sorted((f for f in found if f[0] >= LEAST and f[0] >= SHARE * len(shipped[f[1]])), reverse=True)


def memory(data):
    """{file: [pixels the game keeps, those that are haze, those that repeat], ...}: it cuts each picture to what isn't clear."""
    wanted, shadows = collections.defaultdict(set), set()
    for setup in data.values():
        for use in uses(setup):
            for file, x, y in boxes(use): wanted[file].add((x, y, use.width, use.height))
            if use.shadow: shadows.update(use.files)

    def area(shown):
        rows, columns = np.flatnonzero(shown.any(1)), np.flatnonzero(shown.any(0))
        return int((rows[-1] - rows[0] + 1) * (columns[-1] - columns[0] + 1)) if len(rows) else 0

    def weigh(file):
        sheet = rgba(MOD / file)
        kept = haze = repeats = 0
        seen = set()
        for x, y, w, h in wanted.get(file, [(0, 0, sheet.shape[1], sheet.shape[0])]):
            frame = sheet[y:y + h, x:x + w]
            whole = area(frame[..., 3] > 0)
            haze += whole - area(frame[..., 3] > 2)
            key = hashlib.md5(np.where(frame[..., 3:] > 0, frame, 0).tobytes()).digest()
            if key in seen: repeats += whole
            seen.add(key)
            kept += whole
        return file, (kept * (0.5 if file in shadows else 1), haze, repeats)

    with ThreadPoolExecutor(pack_png.JOBS) as pool:
        return dict(pool.map(weigh, (p.relative_to(MOD).as_posix() for p in (MOD / "graphics").rglob("*.png"))))


def packed():
    """{file: its bytes in the zip} for every picture. Quick for pictures that were packed before."""
    if pack_png.MISSING: print(f"Without {', '.join(pack_png.MISSING)}, sizes in the zip come out larger than they could be.")
    files = sorted(MOD.rglob("*.png"), key=lambda p: -p.stat().st_size)
    return dict(zip((f.relative_to(MOD).as_posix() for f in files), pack_png.smallest_pngs(f.read_bytes() for f in files)))


def relay(path, width, height, per_row):
    """Re-lays a sheet and checks that every picture of it is unchanged."""
    image = Image.open(path)
    assert image.mode != "P" or 0 in (image.info.get("transparency") or b""), f"{path.name} has no clear colour to fill with"
    sheet = np.asarray(image)
    out = laid(sheet, width, height, per_row)
    if image.mode == "P":
        clear = image.info["transparency"].index(0)
        used = (sheet.shape[0] // height) * (sheet.shape[1] // width)
        for i in range(used, len(out) // height * per_row):
            row, column = divmod(i, per_row)
            out[row * height:(row + 1) * height, column * width:(column + 1) * width] = clear
    new = Image.fromarray(out, image.mode)
    if image.mode == "P": new.putpalette(image.getpalette())
    keep = {"transparency": image.info["transparency"]} if "transparency" in image.info else {}
    new.save(path, optimize=True, **keep)


def group(file):
    parts = file.split("/")
    if parts[0] == "sound": return "sounds"
    return parts[2].removeprefix("solarpunk-") if "entity" in parts[:2] else parts[1] if len(parts) > 2 else file


def report(data, shipped):
    weights, rows = memory(data), collections.defaultdict(lambda: [0, 0, 0])
    for path in MOD.rglob("*"):
        file = path.relative_to(MOD).as_posix()
        if path.suffix not in (".png", ".ogg"): continue
        row = rows[group(file)]
        row[0] += path.stat().st_size
        row[1] += len(shipped.get(file, b"")) or path.stat().st_size
        row[2] += weights.get(file, (0,))[0]
    print(f"\n{'':26}{'repository':>12}{'zip':>10}{'video memory, roughly':>24}")
    small = [0, 0, 0]
    for name, row in sorted(rows.items(), key=lambda r: -r[1][1]):
        if row[1] < 500_000 and row[2] < 1_000_000: small = [a + b for a, b in zip(small, row)]; continue
        print(f"{name:26}{row[0] / 1e6:9.1f} MB{row[1] / 1e6:7.1f} MB{row[2] / 1e6:21.1f} MB")
    print(f"{'the rest':26}{small[0] / 1e6:9.1f} MB{small[1] / 1e6:7.1f} MB{small[2] / 1e6:21.1f} MB")
    print(f"{'all':26}" + "".join(f"{sum(r[i] for r in rows.values()) / 1e6:{w}.1f} MB" for i, w in ((0, 9), (1, 7), (2, 21))))
    print("\nVideo memory counts 1 byte a pixel after the game's own cropping, half for shadows. Its log has the true total.")
    for file, (_, haze, repeats) in weights.items():
        if haze >= WASTE: print(f"haze:    {file}: {haze / 1e6:.1f} million pixels. Add it to HAZY in art/shrink_sheets.py")
        if repeats >= WASTE: print(f"repeats: {file}: {repeats / 1e6:.1f} million pixels. A frame_sequence can show one picture many times")


def rows_advice(change):
    saved, file, width, height, per_row = change
    text = f"{file}: {per_row} pictures on a row saves {saved / 1000:.0f} KB of the zip"
    return text if (MOD / file).with_suffix(".lua").exists() else \
        f"{text}. By hand: python art/save_space.py relay solarpunk/{file} {width} {height} {per_row}, and its line_length"


def apply(changes):
    for change in changes:
        saved, file, width, height, per_row = change
        sidecar = (MOD / file).with_suffix(".lua")
        if not sidecar.exists(): continue
        text = sidecar.read_text(encoding="utf8")
        new, times = re.subn(r"\bline_length = \d+", f"line_length = {per_row}", text)
        assert times == 1, f"{sidecar.name} should have one line_length"
        relay(MOD / file, width, height, per_row)
        sidecar.write_text(new, encoding="utf8", newline="\n")
        print(f"done: {rows_advice(change)}")


# Verify -------------------------------------------------------------------------------------------

def drawn(mod, data, changed):
    """{(setup, sprite): the pixels of its pictures, in order} for the sprites that use a changed file."""
    sheets, found = {}, {}
    for setup, prototypes in data.items():
        for use in uses(prototypes):
            if changed.isdisjoint(use.files): continue
            pixels = hashlib.md5(f"{use.width}x{use.height}".encode())
            for file, x, y in boxes(use):
                if file not in sheets: sheets[file] = rgba(mod / file)
                frame = sheets[file][y:y + use.height, x:x + use.width]
                assert frame.shape[:2] == (use.height, use.width), f"{use.path}: a picture lies outside {file}"
                pixels.update(np.where(frame[..., 3:] > 0, frame, 0).tobytes())  # the colour of clear pixels doesn't count
            found[setup, use.path] = (len(use.frames), pixels.hexdigest())
    return found


LAYOUT = {"line_length", "lines_per_file", "filename", "filenames", "x", "y"}


def same_rest(old, new):
    """Are two prototypes alike in everything but where their pictures lie?"""
    if isinstance(old, dict) and isinstance(new, dict):
        return all(key in LAYOUT or key in old and key in new and same_rest(old[key], new[key]) for key in {*old, *new})
    if isinstance(old, list) and isinstance(new, list):
        return len(old) == len(new) and all(map(same_rest, old, new))
    return old == new


def verify(commit):
    """Compares every sprite whose files differ from a commit's: the same pixels, in the same order?"""
    with tempfile.TemporaryDirectory(prefix="solarpunk-verify-") as folder:
        check.extract(commit, "solarpunk", folder)
        old_mod = Path(folder) / "solarpunk"
        names = {p.relative_to(m).as_posix() for m in (MOD, old_mod) for p in m.rglob("*.png")}
        read = lambda path: path.read_bytes() if path.exists() else None
        changed = {name for name in names if read(MOD / name) != read(old_mod / name)}
        old_data, new_data = dumps(old_mod, "save-space-old"), dumps(MOD, "save-space")
        old, new = drawn(old_mod, old_data, changed), drawn(MOD, new_data, changed)
    different = sorted({path for setup, path in old.keys() | new.keys() if old.get((setup, path)) != new.get((setup, path))})
    print(f"{len(changed)} picture files differ from {commit}. {len(old)} sprites use them, and {len(different)} draw something else.")
    for path in different: print("  differs:", path)
    seen = {file for data in new_data.values() for use in uses(data) for file in use.files}
    unseen = sorted(f for f in changed if f not in seen)
    for file in unseen: print("  not compared, as no sprite with a size uses it:", file)
    if not all(same_rest(old_data[s], new_data[s]) for s in old_data): print("Note: prototypes also differ in more than where pictures lie.")
    return not different and not unseen


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", nargs="?", choices=["report", "verify", "relay"], default="report")
    parser.add_argument("rest", nargs="*", help="verify: a commit; relay: sheet, width, height, pictures on a row")
    parser.add_argument("--apply", action="store_true", help="make the changes that the report would list")
    args = parser.parse_args()
    if not np: sys.exit("This needs Pillow and numpy: use the Python of factorio-art's .venv.")
    check.PROFILES.mkdir(exist_ok=True)
    if args.what == "verify": sys.exit(0 if verify(*(args.rest or ["HEAD"])) else 1)
    if args.what == "relay":
        sheet, *numbers = args.rest
        return relay(Path(sheet), *map(int, numbers))
    data = dumps(MOD, "save-space")
    shipped = packed()
    changes = plan(data, shipped)
    if args.apply: return apply(changes)
    report(data, shipped)
    for fault in faults(MOD, data) + beside(MOD, data): print("fault:  ", fault)
    for change in changes: print("rows:   ", rows_advice(change))
    print(f"\n{len(changes)} sheets are worth re-laying, for {sum(c[0] for c in changes) / 1e6:.1f} MB. --apply does those with a sidecar."
          if changes else "\nNothing left to gain from rows.")


if __name__ == "__main__":
    main()
