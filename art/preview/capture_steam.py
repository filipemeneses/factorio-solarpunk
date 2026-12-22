"""Capture the steam propulsion previews with the local Windows client and ffmpeg, as capture.py does.

python art/preview/capture_steam.py            both GIFs
python art/preview/capture_steam.py NAME ...   only the named files

They need Space Age: both machines work only on space platforms.
"""
import sys

import capture as base
import capture_biogas

# Frame prefix, frame count, frames per second, frame size, crop and GIF width: see encode() in capture.py.
GIFS = {
    "sun-boiler.gif": ("boiler", 54, 30, (960, 544), None, 640),
    "steam-thruster.gif": ("thruster", 64, 30, (704, 880), None, 360),
}

if __name__ == "__main__":
    wanted = sys.argv[1:] or [*GIFS]
    unknown = [name for name in wanted if name not in GIFS]
    if unknown:
        sys.exit(f"Unknown preview: {', '.join(unknown)}. Choose from {', '.join(GIFS)}.")
    base.frames = capture_biogas.film(True, "thruster063.png", base.HERE / "capture_steam.lua", "preview-steam")
    for name in wanted:
        prefix, *args = GIFS[name]
        base.encode(prefix, name, *args)
        (base.frames / name).replace(base.HERE / name)
        print(base.HERE / name)
