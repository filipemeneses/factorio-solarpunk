"""Takes pictures of this worktree's mod in the real game, on a throwaway profile.

  python dev/photo.py NAME SCENE.lua [--space-age] [--mod FOLDER] [--locale de]

SCENE.lua is the control.lua of a scenario. It sets its scene up in on_player_created, calls game.take_screenshot, and logs
"Capture complete" once they are written; dev/photo-scene.lua is one to copy. The pictures land in
dev/profiles/photos/NAME of this worktree. One game runs at a time (factorio-art's tools/slots.py); it is ended from outside and
never quits by itself, because quitting would write to the player's Steam record. Every save writes there too, so a scene must not
save, and the save on a platform's first trip is switched off. One that hangs is ended after four minutes.
"""
import argparse, json, shutil, subprocess, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "bench")]
from bench import FACTORIO
from refine import ART

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("name")
parser.add_argument("scene", type=Path)
parser.add_argument("--space-age", action="store_true")
parser.add_argument("--locale", help="the game's language, to see whether a text fits")
parser.add_argument("--mod", type=Path, default=HERE.parent / "solarpunk")
a = parser.parse_args()

for tools in (ART / ".claude/worktrees").glob("*/tools/slots.py"):      # any checkout that has it
    sys.path.insert(0, str(tools.parent))
import slots

prof = HERE / "profiles/photos" / a.name
(prof / "scenarios/photo").mkdir(parents=True, exist_ok=True)
(prof / "mods").mkdir(exist_ok=True)
shutil.copyfile(a.scene, prof / "scenarios/photo/control.lua")
link = prof / "mods/solarpunk"
subprocess.run(["cmd", "/c", "rmdir", str(link)], capture_output=True)
subprocess.run(["cmd", "/c", "mklink", "/J", str(link), str(a.mod.resolve())], check=True, stdout=subprocess.DEVNULL)
extra = ("quality", "space-age", "elevated-rails", "recycler")
(prof / "mods/mod-list.json").write_text(json.dumps({"mods": [{"name": n, "enabled": a.space_age or n not in extra} for n in ("base", "solarpunk", *extra)]}))
(prof / "config.ini").write_text(f"[path]\nread-data=__PATH__executable__/../../data\nwrite-data={prof.as_posix()}\n" + (f"[general]\nlocale={a.locale}\n" if a.locale else "") + "[graphics]\nfull-screen=false\n"
                                 "[other]\nautosave-interval=0\nautosave-when-platform-travels-to-new-location=false\nenable-blueprint-storage-cloud-sync=false\n")
(prof / "steam_appid.txt").write_text("427520")
out, log = prof / "script-output", prof / "factorio-current.log"
shutil.rmtree(out, ignore_errors=True)
RECORD = list(Path("C:/Program Files (x86)/Steam/userdata").glob("*/427520/remote/achievements*.dat"))
stamps = lambda: [p.stat().st_mtime_ns for p in RECORD]
with slots.hold("game"):
    untouched = stamps()
    log.unlink(missing_ok=True)
    game = subprocess.Popen([str(FACTORIO), "--config", str(prof / "config.ini"), "--disable-audio", "--window-size", "800x600", "--load-scenario", "photo"], cwd=prof,
                            creationflags=subprocess.BELOW_NORMAL_PRIORITY_CLASS)  # it loads its pictures on every core for half a minute
    start, text, failed = time.time(), "", "it hung for four minutes"
    try:
        while time.time() - start < 240:
            time.sleep(1)
            text = log.read_text(errors="replace") if log.exists() else ""
            if "Capture complete" in text:
                failed = None
                time.sleep(2)
                break
            if "stack traceback" in text or "Error Util.cpp" in text or "Error AtlasBuilder" in text:
                failed = "an error"
                break
            if game.poll() is not None:
                failed = f"it ended early ({game.returncode})"
                break
    finally:
        if game.poll() is None:
            game.kill()
            game.wait()
print("\n".join(l for l in text.splitlines() if "Script @" in l and "Capture complete" not in l)[-3000:])
if stamps() != untouched:
    sys.exit("This run wrote to the player's Steam achievement record. Stop taking photos and report it: refine.py blocked LANE --note ...")
if failed:
    sys.exit(f"{failed}\n{text[-2500:]}")
print(f"{time.time() - start:.0f} s: " + ", ".join(p.as_posix() for p in sorted(out.rglob("*.*"))))
