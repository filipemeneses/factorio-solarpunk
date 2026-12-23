"""Capture restoration-port-slime.gif with the local Windows client and ffmpeg, as capture.py does.

python art/preview/capture_slime.py

It also leaves two large stills, slime-before.png and slime-after.png, beside the frames, to look at only.
"""
import shutil

import capture as base
import capture_biogas as client

GIF = "restoration-port-slime.gif"

if __name__ == "__main__":
    base.frames = client.film(False, "slime-after.png", base.HERE / "capture_slime.lua", "preview-slime")
    base.encode("slime", GIF, 96, 12, (960, 544), None, 480)
    shutil.move(base.frames / GIF, base.HERE / GIF)
    print(base.HERE / GIF, base.frames, sep="\n")
