"""The mod page's pictures, and a check of its pages: README.md down to its "---" line, ITEMS.md and SOURCES.md.

    python dev/page.py                       # check the pages
    python dev/page.py pictures              # make every light tile and small icon again, then check
    python dev/page.py pictures ITEM ...     # only these items

Checking needs nothing but Python. The pictures need Pillow, which factorio-art's Python has, and ffmpeg.

A tile is art/preview/tile-ITEM.gif as WebP, about a third of its size: art/preview/tiles/ITEM.webp. All 82 pictures of the page weighed
44 MB before (2026-12-29). The pictures that README.md shows, the opening one too, are also there as MP4 for the portal: 3.9 MB
together, against 9.2 as WebP. WebM is no lighter at the same quality. An icon is the item's own, 28 pixels wide: art/preview/icons/ITEM.webp.
"""
import argparse
import html
import re
import subprocess
import sys
import urllib.parse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
PREVIEW = REPO / "art/preview"
RAW = "https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/"
BLOB = "https://github.com/filipemeneses/factorio-solarpunk/blob/main/"
LIMIT = 35_000  # characters the portal takes
PAGES = ("README.md", "ITEMS.md", "SOURCES.md", "COMPARISONS.md")
ICON = {  # items of the page whose icon has another name
    "retired-machines": "retired-stone-furnace", "hot-springs": "warm-engine", "garden-tiles": "flower-garden", "timber-boardwalk": "boardwalk",
    "ambient-life": "flower-carpet", "pets": "garden-grass", "pocket-forest": "sapling", "abandoned-places": "retired-machine",
}


def tile(item):
    out = PREVIEW / f"tiles/{item}.webp"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-threads", "1", "-i", PREVIEW / f"tile-{item}.gif", "-c:v", "libwebp_anim", "-q:v", "55",
                    "-compression_level", "4", "-loop", "0", out], check=True)
    return out.stat().st_size


def film(source):
    """A GIF of art/preview as MP4, for the portal. Its frames keep their own times: some GIFs hold one longer than another."""
    out = PREVIEW / (f"tiles/{source.removeprefix('tile-')}.mp4" if source.startswith("tile-") else f"{source}.mp4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-threads", "2", "-i", PREVIEW / f"{source}.gif", "-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p",
                    "-fps_mode", "vfr", "-c:v", "libx264", "-preset", "veryslow", "-crf", "25", "-movflags", "+faststart", "-an", out], check=True)
    return out.stat().st_size


def icon(item):
    from PIL import Image
    name = ICON.get(item, item)
    found = [REPO / f"solarpunk/graphics/icons/{name}.png", PREVIEW / f"icon-{name}.png"]
    path = next((p for p in found if p.exists()), None) or sys.exit(f"{item}: no icon {name}.png in the mod")
    with Image.open(path) as im:
        side = min(im.size)  # the largest mipmap
        im.convert("RGBA").crop((0, 0, side, side)).resize((28, 28), Image.LANCZOS).save(PREVIEW / f"icons/{item}.webp", quality=85, method=6)


def pictures(items):
    """An item made since 2026-12-28 has no tile, only its icon and words."""
    for folder in ("tiles", "icons"):
        (PREVIEW / folder).mkdir(exist_ok=True)
    for item in items:
        icon(item)
    filmed = [i for i in items if (PREVIEW / f"tile-{i}.gif").exists()]
    with ThreadPoolExecutor(6) as pool:
        size = sum(pool.map(tile, filmed))
        shown = set(re.findall(r"art/preview/tiles/([\w-]+)\.webp", (REPO / "README.md").read_text(encoding="utf-8")))
        films = [f"tile-{i}" for i in filmed if i in shown] + ["solarpunk-world"]
        lighter = sum(pool.map(film, films))
    print(f"{len(items)} icons, {len(filmed)} tiles of {size / 1e6:.1f} MB, {len(films)} films of {lighter / 1e6:.1f} MB for the portal")


def anchors(text):
    """The names GitHub gives to a page's headings."""
    names = set()
    for heading in re.findall(r"^#+ (.+)$", re.sub(r"```.*?```", "", text, flags=re.S), re.M):
        name = base = re.sub(r"[^\w\- ]", "", heading.strip().lower()).replace(" ", "-")
        n = 0
        while name in names:
            n += 1
            name = f"{base}-{n}"
        names.add(name)
    return names


def check():
    sys.path.insert(0, str(REPO / "dev"))
    from publish import page_text
    text = {p: (REPO / p).read_text(encoding="utf-8") for p in PAGES}
    page = page_text(text["README.md"])
    wrong = []
    if len(page) > LIMIT:
        wrong.append(f"the portal page has {len(page)} characters, and the portal takes {LIMIT}")
    if re.search(r"</?(a|p|br|img|table|div)\b", page):
        wrong.append("the portal shows HTML as text, and there is some above README.md's --- line")
    names = {p: anchors(t) for p, t in text.items()}
    seen = 0
    for path, t in {**text, "the portal page": page}.items():
        for link in re.findall(r"\]\(([^)\s]+)\)", t) + [html.unescape(x) for x in re.findall(r'(?:href|src)="([^"]+)"', t)]:
            for prefix in (RAW, BLOB):
                link = link.removeprefix(prefix)
            if re.match(r"\w+:", link):
                continue
            if path == "the portal page" and link in re.findall(r"\]\(([^)\s]+)\)", page):
                wrong.append(f"the portal page: {link} works on GitHub only. Write the whole address")
                continue
            seen += 1
            target, _, anchor = urllib.parse.unquote(link).partition("#")
            target = target or path
            if not (REPO / target).exists():
                wrong.append(f"{path}: {link} is not there")
            elif anchor and target in names and anchor not in names[target]:
                wrong.append(f"{path}: {link} has no such heading")
    listed = re.findall(r"\*\*\[([^\]]+)\]\(" + re.escape(BLOB) + r"ITEMS\.md#", page)
    entries = re.findall(r"^### (.+)$", text["ITEMS.md"], re.M)
    for name in sorted(set(listed) ^ set(entries)):
        wrong.append(f"{name} is only in {'README.md' if name in listed else 'ITEMS.md'}")
    print(f"{len(listed)} items, {len(page)} of {LIMIT} characters, {seen} links between the pages and to pictures")
    for line in wrong:
        print("WRONG:", line)
    return not wrong


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("what", nargs="?", choices=["check", "pictures"], default="check")
    parser.add_argument("items", nargs="*", metavar="ITEM")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    if args.what == "pictures":
        listed = re.findall(r"art/preview/icons/([\w-]+)\.webp", (REPO / "README.md").read_text(encoding="utf-8"))
        pictures(args.items or listed)
    if not check():
        sys.exit(1)


if __name__ == "__main__":
    main()
