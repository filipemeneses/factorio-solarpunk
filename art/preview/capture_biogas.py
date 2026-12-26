"""Capture the biogas previews with the local Windows client and ffmpeg, as capture.py does.

python art/preview/capture_biogas.py            everything below
python art/preview/capture_biogas.py NAME ...   only the named files

The GIFs come from the base game, the pictures of Aquilo from Space Age.
"""
import json
import shutil
import subprocess
import sys
import time

import capture as base

SCRIPT = base.HERE / "capture_biogas.lua"
# Frame prefix, frame count, frames per second, frame size, crop and GIF width: see encode() in capture.py.
GIFS = {
    "biogas-digester.gif": ("drum", 128, 15, (704, 440), None, 560),
    "biogas-generator.gif": ("power", 90, 30, (960, 544), None, 720),
    "fertilizer.gif": ("garden", 96, 12, (704, 352), None, 640),
}
STILLS = ("solar-furnaces-aquilo.png", "biogas-aquilo.png")


def film(space_age, last, script=SCRIPT, name=None, size="1024x768", started=None):
    profile = base.ROOT / "dev/profiles" / (name or ("preview-biogas-space-age" if space_age else "preview-biogas"))
    mods, scenario, frames = profile / "mods", profile / "scenarios/preview", profile / "script-output"
    for folder in (mods, scenario, frames):
        folder.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(script, scenario / "control.lua")
    if not (mods / "solarpunk").exists():
        subprocess.run(["cmd", "/c", "mklink", "/J", mods / "solarpunk", base.ROOT / "solarpunk"], check=True)
    expansion = ("quality", "space-age", "elevated-rails", "recycler")
    (mods / "mod-list.json").write_text(json.dumps({"mods": [
        dict(name=n, enabled=space_age or n not in expansion) for n in ("base", "solarpunk", *expansion)]}))
    config = profile / "config.ini"
    config.write_text(f"[path]\nread-data=__PATH__executable__/../../data\nwrite-data={profile.as_posix()}\n"
                      "[graphics]\nfull-screen=false\ncache-sprite-atlas=true\n[other]\nautosave-interval=0\n"
                      "enable-blueprint-storage-cloud-sync=false\n")
    (profile / "steam_appid.txt").write_text("427520")
    for old in frames.glob("*.png"):
        old.unlink()
    log = profile / "factorio-current.log"
    log.unlink(missing_ok=True)
    client = subprocess.Popen([base.EXE, "-c", config, "--disable-audio", "--window-size", size,
                               "--load-scenario", "preview"], cwd=profile)
    print("Client", client.pid, flush=True)
    if started:
        started(client)
    try:
        for _ in range(420):
            time.sleep(1)
            text = log.read_text(errors="replace") if log.exists() else ""
            if "Capture complete" in text and (frames / last).exists():
                time.sleep(2)
                break
            if client.poll() is not None or "stack traceback" in text or "Error Util.cpp" in text or "Error AtlasBuilder" in text:
                raise RuntimeError(text[-2000:])
        else:
            raise TimeoutError(log)
    finally:
        if client.poll() is None:
            client.terminate()
            client.wait()
    return frames


if __name__ == "__main__":
    wanted = sys.argv[1:] or [*GIFS, *STILLS]
    unknown = [name for name in wanted if name not in (*GIFS, *STILLS)]
    if unknown:
        sys.exit(f"Unknown preview: {', '.join(unknown)}. Choose from {', '.join((*GIFS, *STILLS))}.")
    if any(name in GIFS for name in wanted):
        base.frames = film(False, "garden095.png")
        for name in wanted:
            if name in GIFS:
                prefix, *args = GIFS[name]
                base.encode(prefix, name, *args)
                (base.frames / name).replace(base.HERE / name)
                print(base.HERE / name)
    if stills := [name for name in STILLS if name in wanted]:
        made = film(True, STILLS[-1])
        for name in stills:
            shutil.copyfile(made / name, base.HERE / name)
            print(base.HERE / name)
