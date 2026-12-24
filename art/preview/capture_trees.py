"""Capture the dead tree previews with the local Windows client and ffmpeg, as capture.py does.

python art/preview/capture_trees.py            both GIFs
python art/preview/capture_trees.py alert      stills of the port's two alerts in Space Age, to look at only
"""
import shutil
import sys

import capture as base
import capture_biogas as client

GIFS = {
    "seed-bomb-dead-trees.gif": ("bomb", 60, 20, (640, 400), None, 560),
    "restoration-port-trees.gif": ("forest", 84, 12, (960, 544), None, 480),
}

if __name__ == "__main__":
    script = base.HERE / "capture_trees.lua"
    if sys.argv[1:] == ["alert"]:
        print(client.film(True, "trees-alert.png", script) / "trees-alert.png")
    else:
        base.frames = client.film(False, "forest083.png", script)
        for name, (prefix, *args) in GIFS.items():
            base.encode(prefix, name, *args)
            shutil.move(base.frames / name, base.HERE / name)
            print(base.HERE / name)
