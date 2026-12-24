"""Capture gameplay previews with the local Windows client and ffmpeg.

python capture.py            every GIF below
python capture.py NAME.gif   only the captures these GIFs need, and only they are rebuilt
python capture.py timber-bench.png   the timber bench, a still; timber-bench-looks.png for its six looks, canopy-vines.png for the canopy's vines
"""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
EXE = os.getenv("FACTORIO_EXE", r"D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe")
profile = ROOT / "dev/profiles/preview"
mods = profile / "mods"
scenario = profile / "scenarios/preview"
frames = profile / "script-output"


# Each capture: its script, the frames it writes, and the last of them.
CAPTURES = {
    "capture.lua": (("factory???.png", "lamp???.png", "collector???.png", "tracker???.png", "port???.png"), "port239.png"),
    "capture_train.lua": (("train???.png",), "solar-locomotives.png"),
    "capture_bicycle.lua": (("bicycle???.png",), "bicycle040.png"),
    "capture_canopy.lua": (("canopy???.png",), "canopy115.png"),
    "capture_boardwalk.lua": (("boardwalk???.png",), "boardwalk095.png"),
    "capture_bench.lua": ((), "timber-bench.png"),
    "capture_bench_looks.lua": ((), "timber-bench-looks.png"),
    "capture_vines.lua": ((), "canopy-vines.png"),
    "capture_retired.lua": ((), "retired-machines.png"),
    "capture_fence.lua": (("fence???.png",), "fence063.png"),
    "capture_wall.lua": (("wall???.png",), "wall063.png"),
    "capture_vane.lua": (("vane???.png", "vane-*.png"), "vane-smoke.png"),
    "capture_rover_sprayer.lua": (("rover-spray???.png",), "rover-green-1900.png"),
}


def capture(script):
    patterns, last = CAPTURES[script]
    scenario.mkdir(parents=True, exist_ok=True)
    mods.mkdir(exist_ok=True)
    shutil.copyfile(HERE / script, scenario / "control.lua")
    if not (mods / "solarpunk").exists():
        subprocess.run(["cmd", "/c", "mklink", "/J", mods / "solarpunk", ROOT / "solarpunk"], check=True)
    (mods / "mod-list.json").write_text(json.dumps({"mods": [
        dict(name=n, enabled=n in ("base", "solarpunk"))
        for n in ("base","solarpunk","quality","space-age","elevated-rails","recycler")]}))
    config = profile / "config.ini"
    config.write_text(f"""[path]
read-data=__PATH__executable__/../../data
write-data={profile.as_posix()}
[graphics]
full-screen=false
[other]
autosave-interval=0
enable-blueprint-storage-cloud-sync=false
""")
    for pattern in (*patterns, last):
        for path in frames.glob(pattern):
            path.unlink()
    (profile / "steam_appid.txt").write_text("427520")
    client = subprocess.Popen([EXE, "-c", config, "--disable-audio", "--window-size", "1024x768",
                               "--load-scenario", "preview"], cwd=profile)
    print("Client", client.pid, flush=True)
    log = profile / "factorio-current.log"
    try:
        for _ in range(240):
            time.sleep(1)
            if client.poll() is not None:
                raise RuntimeError(f"Factorio exited early ({client.returncode})")
            if log.exists() and log.stat().st_mtime >= config.stat().st_mtime:
                tail = log.read_text(errors="replace")[-2000:]
                if "Capture complete" in tail and (frames / last).exists():
                    print(tail)
                    time.sleep(2)
                    break
                if "stack traceback" in tail or "Error Util.cpp" in tail:
                    raise RuntimeError(tail)
        else:
            raise TimeoutError(log)
    finally:
        if client.poll() is None:
            client.terminate()
            client.wait()


def encode(prefix, filename, count, fps, size, crop=None, width=None, keep=None):
    count = count or len(list(frames.glob(f"{prefix}???.png")))
    for i in range(count):
        path = frames / f"{prefix}{i:03}.png"
        with path.open("rb") as image:
            header = image.read(24)
        if (header[:8] != b"\x89PNG\r\n\x1a\n" or
                tuple(int.from_bytes(header[k:k+4], "big") for k in (16, 20)) != size):
            raise ValueError(f"Unexpected screenshot: {path}")
    # One palette keeps stationary pixels stable between frames.
    filters = ("split[a][b];[a]palettegen[p];"
               "[b][p]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle")
    if width:  # the light changes every pixel of these frames: smaller and coarser, for a smaller file
        filters = (f"scale={width}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=160[p];"
                   "[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle")
    if keep:  # small colours the grass would crowd out: count this area as much as the whole frame
        filters = (f"scale={width}:-1:flags=lanczos,split=3[a][b][c];[c]crop={keep},scale={width}:338:flags=neighbor[k];"
                   "[a][k]vstack,palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle")
    if crop:
        filters = f"crop={crop},fps=15," + filters
    subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-y", "-framerate", str(fps),
                    "-i", frames / f"{prefix}%03d.png", "-vf", filters,
                    "-loop", "0", "-final_delay", str(round(100 / (15 if crop else fps))), frames / filename], check=True)


# Chapter details from the 960x540 factory frames, in width:height:x:y order.
details = {
    "tiles.gif": "576:226:0:203",
    "gardens.gif": "576:196:0:344",
    "wind.gif": "544:340:416:184",
    "solar.gif": "912:344:0:0",
}
# The mod portal's text column. It left-aligns images and ignores HTML, so margins centre the GIF.
PAGE_WIDTH = 1094
# Frame prefix, frame count (None: all there are), frames per second, frame size, optional crop, GIF width and area whose colours to keep.
gifs = {
    "factory.gif": ("factory", 96, 30, (960, 540)),
    "lamp-post-pole.gif": ("lamp", 36, 6, (768, 384)),
    "rainwater-collector.gif": ("collector", 60, 30, (1008, 384)),
    "sunflower-tracker.gif": ("tracker", 128, 12, (704, 352), None, 560),
    "restoration-port.gif": ("port", 240, 15, (704, 352), None, 640),
    "bicycle.gif": ("bicycle", None, 20, (704, 352), None, 640, "120:60:380:15"),
    "timber-boardwalk.gif": ("boardwalk", 96, 15, (768, 384), None, 640),
    "timber-fence.gif": ("fence", 64, 20, (768, 448), None, 640),
    "timber-wall.gif": ("wall", 64, 20, (768, 512), None, 640),
    "weather-vane.gif": ("vane", 80, 15, (768, 448), None, 640),
    "solar-locomotive.gif": ("train", None, 15, (1040, 440), None, 800, "60:125:310:40"),
    "timber-canopy.gif": ("canopy", 116, 15, (1040, 480), None, 600, "600:30:0:136"),
    **{name: ("factory", 96, 30, (960, 540), crop) for name, crop in details.items()},
}


def center_gif(path, width):
    """Widen the GIF's canvas to width with transparent margins, without re-encoding it."""
    data = bytearray(path.read_bytes())
    margin = (width - int.from_bytes(data[6:8], "little")) // 2
    data[6:8] = width.to_bytes(2, "little")

    def table(flags):  # bytes in a colour table
        return 3 << (flags & 7) + 1 if flags & 0x80 else 0

    def skip_blocks(i):
        while data[i]:
            i += data[i] + 1
        return i + 1

    i = 13 + table(data[10])
    while data[i] != 0x3B:
        if data[i] == 0x21:  # extension
            i = skip_blocks(i + 2)
        else:  # image: move it right by the margin
            left = int.from_bytes(data[i + 1:i + 3], "little") + margin
            data[i + 1:i + 3] = left.to_bytes(2, "little")
            i = skip_blocks(i + 11 + table(data[i + 9]))
    path.write_bytes(data)


def build_gifs(names):
    for name in names:
        prefix, *args = gifs[name]
        encode(prefix, name, *args)
        if name == "factory.gif":
            center_gif(frames / name, PAGE_WIDTH)
    for name in names:
        (frames / name).replace(HERE / name)
        print(HERE / name)


if __name__ == "__main__":
    stills = {"retired-machines.png": "capture_retired.lua", "canopy-vines.png": "capture_vines.lua", "timber-bench.png": "capture_bench.lua", "timber-bench-looks.png": "capture_bench_looks.lua"}
    asked = sys.argv[1:] or [*gifs, *stills]
    for name in stills.keys() & set(asked):
        capture(stills[name])
        shutil.copyfile(frames / name, HERE / name)
    wanted = [name for name in asked if name not in stills]
    unknown = [name for name in wanted if name not in gifs]
    if unknown:
        sys.exit(f"Unknown GIF: {', '.join(unknown)}. Choose from {', '.join([*gifs, *stills])}.")
    own = {"solar-locomotive.gif": "capture_train.lua", "timber-canopy.gif": "capture_canopy.lua",
           "timber-boardwalk.gif": "capture_boardwalk.lua", "bicycle.gif": "capture_bicycle.lua",
           "timber-fence.gif": "capture_fence.lua", "timber-wall.gif": "capture_wall.lua",
           "weather-vane.gif": "capture_vane.lua"}
    if set(wanted) - set(own):
        capture("capture.lua")
    for name, script in own.items():
        if name in wanted:
            capture(script)
    if "solar-locomotive.gif" in wanted:
        shutil.copyfile(frames / "solar-locomotives.png", HERE / "solar-locomotives.png")
    build_gifs(wanted)
