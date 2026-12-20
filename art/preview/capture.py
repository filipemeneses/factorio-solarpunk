"""Capture gameplay previews with the local Windows client and ffmpeg."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
EXE = os.getenv("FACTORIO_EXE", r"D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe")
profile = ROOT / "dev/profiles/preview"
mods = profile / "mods"
scenario = profile / "scenarios/preview"
frames = profile / "script-output"


def capture():
    scenario.mkdir(parents=True, exist_ok=True)
    mods.mkdir(exist_ok=True)
    shutil.copyfile(HERE / "capture.lua", scenario / "control.lua")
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
    for pattern in ("factory???.png", "lamp???.png"):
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
                if "Capture complete" in tail and (frames / "lamp035.png").exists():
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


def encode(prefix, filename, count, fps, size, crop=None):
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
    if crop:
        filters = f"crop={crop},fps=15," + filters
    subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-y", "-framerate", str(fps),
                    "-i", frames / f"{prefix}%03d.png", "-vf", filters,
                    "-loop", "0", "-final_delay", str(round(100 / (15 if crop else fps))), frames / filename], check=True)


# Chapter details from the 960x540 factory frames, in width:height:x:y order.
details = {
    "tiles.gif": "576:264:0:203",
    "gardens.gif": "576:196:0:344",
    "wind.gif": "544:340:416:184",
    "solar.gif": "576:344:0:0",
}


def build_gifs():
    encode("factory", "factory.gif", 96, 30, (960, 540))
    encode("lamp", "lamp-post-pole.gif", 36, 6, (768, 384))
    for name, crop in details.items():
        encode("factory", name, 96, 30, (960, 540), crop)
    for name in ("factory.gif", "lamp-post-pole.gif", *details):
        (frames / name).replace(HERE / name)
        print(HERE / name)


if __name__ == "__main__":
    capture()
    build_gifs()
