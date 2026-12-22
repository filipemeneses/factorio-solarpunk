"""Capture the beehive and beeswax lantern previews with the local Windows client and ffmpeg, as capture.py does.

python art/preview/capture_bees.py            both GIFs
python art/preview/capture_bees.py NAME.gif   films both, rebuilds this one
"""
import sys

import capture as base
import capture_biogas as client

# Frame prefix, frame count, frames per second, frame size, crop and GIF width: see encode() in capture.py.
GIFS = {
    "beehive.gif": ("hive", 120, 15, (832, 416), None, 640),
    "beeswax-lantern.gif": ("lantern", 36, 6, (832, 416), None, 640),
}

if __name__ == "__main__":
    client.SCRIPT = base.HERE / "capture_bees.lua"
    base.frames = client.film(False, "lantern035.png")
    for name in sys.argv[1:] or GIFS:
        prefix, *args = GIFS[name]
        base.encode(prefix, name, *args)
        (base.frames / name).replace(base.HERE / name)
        print(base.HERE / name)
