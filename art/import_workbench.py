"""Copies the packed retrofit workbench and its wreck from factorio-art into the mod, renamed.

    python art/import_workbench.py KIT         KIT: a checkout of factorio-art, after the build steps in its examples/retrofit-workbench/README.md

The kit packs the bench in parts (examples/retrofit-workbench/gen_spec.py says which); solarpunk-retrofit-workbench-graphics.lua, which this script leaves alone, plays them together.
Pictures that show the same moment are stored once: the script prints the `frame_sequence` of such a sheet. All pictures of a sheet lie on one row, which packs best.
Its shape in water: python art/reflection.py solarpunk-retrofit-workbench 2 -base -turn -work
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import shrink_sheets

KIT, NAME = Path(sys.argv[1]), "solarpunk-retrofit-workbench"
TO = Path(__file__).resolve().parent.parent / "solarpunk/graphics/entity" / NAME


def matt(a, knee=160, slope=.42):
    """A new panel that lies flat in the fork, or looks west, catches so much light that it turned white: above the knee, brightness rises more slowly."""
    v = a[..., :3].max(axis=2).astype(float)
    k = np.where(v > knee, (knee + (v - knee) * slope) / np.maximum(v, 1), 1)
    return np.dstack([(a[..., :3] * k[..., None] + .5).astype(np.uint8), a[..., 3]])


def take(part, layer, new, count=1, first=0, still=9):
    """first: the pictures before it only tell the kit something. still: how far a colour may be off, on average over what changes, for two pictures to count as one."""
    source = KIT / f"mods/{NAME}{part}/graphics/entity/{NAME}{part}/{NAME}{part}{layer and '-' + layer}"
    text = Path(f"{source}.lua").read_text(encoding="utf-8")
    w, h, line = (int(re.search(rf"\b{k} = (\d+)", text)[1]) for k in ("width", "height", "line_length"))
    old, kept, sequence = Image.open(f"{source}.png").convert("RGBA"), [], []
    for i in range(first, first + count):
        a = np.array(old.crop((i % line * w, i // line * h, i % line * w + w, i // line * h + h)))
        a[a[..., 3] == 0] = 0                                              # colours nobody sees
        if part in ("-load", "-work", "-home"):
            a = matt(a)
        elif part == "-done":                                              # bit by bit: its first picture follows one of `turn`, which has none of this
            a = matt(a, slope=1 - .58 * min(1, (i - first) / 9))
        for k, b in enumerate(kept):
            if abs(a.astype(int) - b).max() <= still:
                sequence.append(k + 1)
                break
        else:
            kept.append(a)
            sequence.append(len(kept))
    out = Image.fromarray(np.concatenate(kept, axis=1), "RGBA")
    out.save(TO / f"{NAME}-{new}.png", optimize=True)
    (TO / f"{NAME}-{new}.lua").write_text(re.sub(r"line_length = \d+", f"line_length = {len(kept)}", text), encoding="utf-8", newline="\n")
    if new.endswith("shadow"):
        shrink_sheets.clear_haze(TO / f"{NAME}-{new}.png")
    print(f"{new}: {out.size}, {(TO / f'{NAME}-{new}.png').stat().st_size / 1024:.0f} KB", f"frame_sequence = {{{', '.join(map(str, sequence))}}}" if len(kept) < count else "")


if __name__ == "__main__":
    TO.mkdir(exist_ok=True)
    for old in TO.glob("*"):
        if not old.name.endswith(("-graphics.lua", "-reflection.png")):
            old.unlink()
    take("-frame", "base", "base")
    take("-frame", "shadow", "shadow")
    take("-pile", "anim", "old", first=1)                                  # with the panel that still sits in the machine
    take("-pile", "anim", "pile", first=2)
    for part, count in (("wait", 1), ("turn", 18), ("load", 14), ("work", 48), ("home", 11)):
        take(f"-{part}", "anim", part, count)
        take(f"-{part}", "shadow", f"{part}-shadow", count if part in ("load", "work", "home") else 1)
    take("-done", "anim", "done", 22, first=1)                             # its first picture is the second one of `turn`, and so is its shadow
    take("", "remnants", "remnants")
