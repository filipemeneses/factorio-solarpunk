"""Record what a player hears in and beside a garden, silently, and say which voices sang and how loud.

Starts the game in a throwaway profile (dev/profiles/listen-<name>) with its sound written to a file
instead of the speakers, on a small stage: the five garden tiers side by side round the player, with a
lake at their edge if asked. Music is off, vanilla's wind and trees are on. A small game window opens
for as long as the recording lasts.

    python dev/listen.py night --from 0.5 --seconds 120             # a frozen moment: midnight
    python dev/listen.py dusk --from 0.18 --seconds 160 --run       # the clock runs from there
    python dev/listen.py forest --from 0.5 --stage forest           # vanilla alone, to compare with

Stages: tiers (all five and a lake), lawn (garden grass alone), carpet, forest (vanilla trees on
vanilla grass), wood (the tiers in a forest), shore (vanilla grass by the lake).
Writes listen.wav and listen.json (the darkness each second) to the profile, then finds the
mod's calls in the recording by comparing spectrograms (likeness 0 to 1; short chirps under 0.75 are often false).
Needs numpy, scipy and ffmpeg.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import fftconvolve, resample_poly, stft

DEV = Path(__file__).resolve().parent
MOD = DEV.parent / "solarpunk"
EXE = Path(os.environ.get("FACTORIO_EXE", r"D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe"))
RATE = 44100
SLIDERS = ("master-volume=1", "music-volume=0")


def profile(args, mod):
    work = DEV / "profiles" / f"listen-{args.name}"
    # The profile stays between runs for its sprite cache; only what a run writes is cleared.
    link = work / "mods" / "solarpunk"
    if link.exists():
        os.rmdir(link)                                      # the link, not the mod behind it
    for old in ("script-output", "scenarios"):
        shutil.rmtree(work / old, ignore_errors=True)
    (work / "mods").mkdir(parents=True, exist_ok=True)
    scenario = work / "scenarios" / "listen"
    shutil.copytree(DEV / "scenarios" / "listen", scenario)
    (scenario / "settings.lua").write_text(
        f'return {{stage = "{args.stage}", from = {args.start}, seconds = {args.seconds}, '
        f'run = {str(args.run).lower()}}}\n', encoding="utf-8")
    subprocess.run(["cmd", "/c", "mklink", "/J", str(link), str(mod)], check=True,
                   capture_output=True)
    space_age = args.setup == "space-age"
    mods = {"base": True, "elevated-rails": space_age, "quality": space_age, "recycler": space_age,
            "space-age": space_age, "solarpunk": True}
    (work / "mods" / "mod-list.json").write_text(json.dumps(
        {"mods": [{"name": k, "enabled": v} for k, v in mods.items()]}))
    (work / "config.ini").write_text(
        f"[path]\nread-data=__PATH__executable__/../../data\nwrite-data={work.as_posix()}\n"
        "[general]\nlocale=en\n[other]\ncheck-updates=false\n[sound]\n" + "\n".join(SLIDERS) +
        "\n[graphics]\nfull-screen=false\nminimize-on-focus-loss=false\ngraphics-quality=low\nvideo-memory-usage=low\ncache-sprite-atlas=true\n",
        encoding="utf-8")
    (work / "steam_appid.txt").write_text("427520")
    return work


def record(args, mod):
    work = profile(args, mod)
    raw = work / "listen.raw"
    env = dict(os.environ, SDL_AUDIO_DRIVER="disk", SDL_AUDIO_DISK_OUTPUT_FILE=str(raw), SteamAppId="427520")
    game = subprocess.Popen([str(EXE), "-c", str(work / "config.ini"), "--load-scenario", "listen",
                             "--window-size", "640x480"], cwd=work, env=env,
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    done, start = work / "script-output" / "listen.json", None
    limit = time.time() + args.seconds + 180
    try:
        while not done.exists():
            if game.poll() is not None or time.time() > limit:
                raise SystemExit(f"The game stopped early. Log: {work / 'factorio-current.log'}")
            if start is None and (work / "script-output" / "start").exists():
                start = raw.stat().st_size
            time.sleep(.05)
        time.sleep(.5)
    finally:
        if game.poll() is None:
            game.terminate()
            game.wait()
    x = np.fromfile(raw, np.float32)[start // 4 // 2 * 2:].reshape(-1, 2)
    raw.unlink()
    wavfile.write(work / "listen.wav", RATE, x)
    shutil.copy(done, work / "listen.json")
    return work


# --- listening -----------------------------------------------------------------------------------

LOW = 11025                                                 # enough for all but the bush cricket's top
HOP, SIZE = 256, 512


def load(path):
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32)


def picture(x):
    """Loudness over time and pitch, each pitch against its own quiet, so a steady wind counts for nothing."""
    s = np.abs(stft(x, 2 * LOW, nperseg=SIZE, noverlap=SIZE - HOP, boundary=None)[2])[8:]
    return np.sqrt(s)


def find(x, floor=.6):
    """[(second, call, likeness)] of the mod's calls in x, strongest first where several fit."""
    scene = picture(resample_poly(x, 1, 2))
    scene = scene - np.median(scene, axis=1, keepdims=True)
    width = scene.shape[1]
    power = np.concatenate([[0], np.cumsum((scene ** 2).sum(axis=0))])
    hits = []
    for path in sorted((MOD / "sound").glob("garden-*.ogg")):
        call = load(path)
        best = np.zeros(width)
        for speed in (.93, .95, .97, .985, 1.0, 1.015, 1.03, 1.05):
            size = int(len(call) / speed)
            sped = np.interp(np.linspace(0, len(call) - 1, size), np.arange(len(call)), call)
            shape = picture(resample_poly(sped, 1, 2))
            rows = np.argsort((shape ** 2).sum(axis=1))[-24:]        # the pitches it lives in
            shape = shape[rows] - np.median(shape[rows], axis=1, keepdims=True) * .5
            span = shape.shape[1]
            if span >= width:
                continue
            part = scene[rows]
            energy = np.concatenate([[0], np.cumsum((part ** 2).sum(axis=0))])
            there = energy[span:] - energy[:-span]
            match = sum(fftconvolve(p, s[::-1], "valid") for p, s in zip(part, shape))
            likeness = match / np.sqrt((shape ** 2).sum() * np.maximum(there[:len(match)], 1e-9))
            best[:len(likeness)] = np.maximum(best[:len(likeness)], likeness)
        while best.max() > floor:
            at = int(best.argmax())
            hits.append((at * HOP / (2 * LOW), path.stem[7:], float(best[at]), len(call) / RATE))
            best[max(0, at - 40):at + 40] = 0
    hits.sort(key=lambda h: -h[2])
    kept = []
    for t, name, likeness, length in hits:                   # one sound, one name: the best of its family
        family = re.sub(r"-\d+$", "", name)
        if not any(re.sub(r"-\d+$", "", k[1]) == family and t < k[0] + k[3] and k[0] < t + length for k in kept):
            kept.append((t, name, likeness, length))
    return sorted((round(t, 1), name, round(likeness, 2)) for t, name, likeness, _ in kept)


def lufs(x):
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                          "-af", "ebur128", "-f", "null", "-"], input=x.astype(np.float32).tobytes(),
                         capture_output=True).stderr.decode(errors="replace")
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])


def report(work, every):
    rate, x = wavfile.read(work / "listen.wav")
    clock = json.loads((work / "listen.json").read_text())
    calls = find(x.mean(axis=1))
    print(f"{work.name}: {len(x) / rate:.0f} s, {lufs(x):.1f} LUFS overall")
    for t in range(0, len(x) // rate - 4, every):
        dark = clock["darkness"][min(t, len(clock["darkness"]) - 1)]
        here = [c for c in calls if t <= c[0] < t + every]
        print(f"  {t:4}-{t + every:<4} s  darkness {dark:.2f}  {lufs(x[t * rate:(t + every) * rate]):6.1f} LUFS  "
              + ", ".join(f"{name}@{at:.0f}({like})" for at, name, like in here))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("name")
    p.add_argument("--from", dest="start", type=float, default=.5, help="time of day, 0 noon, 0.5 midnight")
    p.add_argument("--seconds", type=int, default=60)
    p.add_argument("--run", action="store_true", help="let the clock run (a day is 420 s)")
    p.add_argument("--stage", default="tiers", choices=["tiers", "lawn", "carpet", "forest", "wood", "shore"])
    p.add_argument("--setup", default="base", choices=["base", "space-age"])
    p.add_argument("--mod", type=Path, default=MOD, help="another copy of the mod folder")
    p.add_argument("--every", type=int, default=20, help="seconds to a line of the report")
    p.add_argument("--again", action="store_true", help="only report on the last recording")
    args = p.parse_args()
    work = DEV / "profiles" / f"listen-{args.name}" if args.again else record(args, args.mod.resolve())
    report(work, args.every)


if __name__ == "__main__":
    main()
