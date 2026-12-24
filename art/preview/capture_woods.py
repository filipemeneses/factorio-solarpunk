"""Film birds rising from the woods, and the fish in the garden ponds, with the local Windows client and ffmpeg.

python art/preview/capture_woods.py    writes woods-felled.mp4, woods-car.mp4 and pond-fish.mp4, to look at only

They stay in dev/profiles/preview-woods/script-output: as GIFs the woods would take 10 to 25 MB, as every leaf moves.
"""
import subprocess

import capture as base
import capture_biogas as client

CLIPS = {"woods-felled.mp4": ("fell", 20), "woods-car.mp4": ("drive", 20), "pond-fish.mp4": ("swim", 10)}  # pictures, a second


def encode(folder):
    for name, (prefix, fps) in CLIPS.items():
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(fps), "-i", folder / f"{prefix}%03d.png",
                        "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", folder / name], check=True)
        print(folder / name)


if __name__ == "__main__":
    encode(client.film(False, "swim127.png", base.HERE / "capture_woods.lua", "preview-woods"))
