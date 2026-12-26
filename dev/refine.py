"""The checklist for refining the mod's art, shared by every session that works on it.

  python dev/refine.py claim LANE            take the next item (or the one this lane has already); prints what to do
  python dev/refine.py next LANE             where this lane is, and what its next step needs
  python dev/refine.py done LANE STEP ...    tick a step off: --picture FILE (again for more), --numbers "a=1 b=2", --note TEXT, --review FILE
  python dev/refine.py merge LANE            bring this lane's commits into the branch refine-all-art, and that branch into this lane
  python dev/refine.py rest LANE             waits while this lane is to rest; run it in the background, go on when it ends
  python dev/refine.py blocked LANE --note   give an item back with the reason
  python dev/refine.py status | board        everything at a glance; `board` writes board.html with all pictures
  python dev/refine.py lanes N               how many lanes work at once; the others rest
  python dev/refine.py say LANE|all TEXT     a note that lane sees at its next step; messages wait until a session ends its turn, this does not
  python dev/refine.py watch                 runs until stopped: fewer lanes when the computer is busy, more when it is idle
  python dev/refine.py wait                  ends at the next thing worth looking at, and says what

A step counts only with its evidence and in order. Pictures and notes go to dev/profiles/refine-art, which git ignores: they
hold pictures of the game's own art, which never go into a repository. How each step is done: factorio-art, docs/REFINING.md.
"""
import argparse, contextlib, html, json, msvcrt, os, shutil, subprocess, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
COMMON = Path(subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=HERE, capture_output=True, text=True).stdout.strip())
HOME = COMMON.parent / "dev/profiles/refine-art"
ART = Path("M:/code/factorio-art")
BRANCH, TOGETHER = "refine-all-art", COMMON.parent / ".claude/worktrees/warm-engine-refine"
STALE, FREE = 60, {"C:": 2.5, "M:": 30}      # minutes without a sign of life, GB

# item: (vanilla's machine to remake first, folder in factorio-art's examples)
ITEMS = {
    "biogas-generator": ("steam-turbine", "biogas-generator"),
    "restoration-port": ("roboport", "restoration-port"),
    "solar-rover": ("car", "solar-rover"),
    "biogas-digester": ("storage-tank", "biogas-digester"),
    "wind-pole": ("big-electric-pole", "wind-pole"),
    "steam-thruster": ("thruster", "steam-thruster"),
    "solar-kiln": ("stone-furnace", "solar-kiln"),
    "wind-turbine": ("radar", "wind-turbine"),
    "solar-locomotive": ("locomotive", "solar-locomotive"),
    "spring-tap": ("pumpjack", "hot-springs"),
    "charging-post": ("accumulator", "charging-post"),
    "wind-turbine-2": ("heating-tower", "wind-turbine-2"),
    "solar-furnace": ("electric-furnace", "solar-furnace-steel"),
    "sun-boiler": ("asteroid-collector", "sun-boiler"),
    "rainwater-collector": ("chemical-plant", "rainwater-collector"),
    "daisugi-grove": ("agricultural-tower", "daisugi-grove"),
    "sunflower-tracker": ("laser-turret", "sunflower-tracker"),
    "timber-wind-turbine": ("small-electric-pole, wooden-chest", "timber-wind-turbine"),
    "sun-lily": ("offshore-pump", "sun-lily"),
    "lamp-post-pole": ("medium-electric-pole", "lamp-post-pole"),
    "sprinkler": ("pump", "sprinkler"),
    "bicycle": ("inserter", "bicycle"),
    "warm-pool": ("huge-rock", "hot-springs"),
    "warm-engine": ("steam-engine", "hot-springs"),
}
READY = {"warm-engine": ["choose", "remake", "remake-2", "remake-3", "refit"]}      # done before this checklist began

# step: (what it is, pictures needed, numbers needed, a review needed, shortest note)
STEPS = {
    "choose": ("look at our item and at vanilla's machine: several frames, both or all four sides; plan what holds each part, and which smoke, "
               "movement, light or sound of vanilla's makes sense on ours too", 1, (), False, 200),
    "remake": ("vanilla's machine from scratch in the kit, measured with against.py (steps a part, outline overlap in %)", 1, ("steps", "outline"), False, 60),
    "remake-2": ("first refinement of the remake: the reviewer's three worst faults", 1, ("steps", "outline"), True, 60),
    "remake-3": ("second refinement of the remake, the same way with a new reviewer", 1, ("steps", "outline"), True, 60),
    "refit": ("our item rebuilt or refitted with what the remake taught, beside vanilla at the same scale", 1, ("before", "after"), False, 60),
    "refit-2": ("first refinement of our item: the reviewer's three worst faults", 1, ("before", "after"), True, 60),
    "refit-3": ("second refinement of our item, the same way with a new reviewer", 1, ("before", "after"), True, 60),
    "effects": ("smoke, movement, light and sound: added, simulated or left out, and why that is logical for this machine", 0, (), False, 120),
    "extras": ("wreck, icon, technology picture, snowy and other versions: redone, or why not needed. Page card, tile and README preview: not now, they are filmed for all "
               "items together at the end; write CARDS: and which of them show this item", 1, (), False, 80),
    "game": ("in the real game beside vanilla, every side, at work and idle, by day and by night; the mod's own tests of this item", 1, ("passed", "failed"), False, 60),
    "learned": ("lessons written down in factorio-art and pushed; mod committed and merged with `refine.py merge`", 0, (), False, 80),
}
ORDER = list(STEPS)


@contextlib.contextmanager
def ledger():
    """The whole state, locked while it is open, written back if it changed."""
    HOME.mkdir(parents=True, exist_ok=True)
    with open(HOME / "ledger.lock", "a+") as lock:
        lock.seek(0)
        for _ in range(600):
            try:
                msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
                break
            except OSError:
                time.sleep(0.1)
        else:
            sys.exit("the checklist is locked by another process")
        path = HOME / "ledger.json"
        text = path.read_text(encoding="utf-8") if path.exists() else ""
        state = json.loads(text) if text else {"items": {}, "lanes": {}, "events": [], "working": 3}
        for name in ITEMS:
            state["items"].setdefault(name, {"lane": None, "done": {s: {"note": "before this checklist"} for s in READY.get(name, [])}})
        yield state
        new = json.dumps(state, indent=1, ensure_ascii=False)
        if new != text:
            temp = HOME / "ledger.tmp"
            temp.write_text(new, encoding="utf-8")
            os.replace(temp, path)
        lock.seek(0)
        msvcrt.locking(lock.fileno(), msvcrt.LK_UNLCK, 1)


def event(state, text):
    state["events"].append([time.strftime("%Y-%m-%d %H:%M"), text])


def step_of(item):
    return next((s for s in ORDER if s not in item["done"]), None)


def mine(state, lane):
    return next((n for n, i in state["items"].items() if i["lane"] == lane and step_of(i)), None)


def resting(state, lane):
    """Lanes work in the order they came, as many as `working` says."""
    return list(state["lanes"]).index(lane) >= state["working"] if lane in state["lanes"] else False


def tell(state, lane):
    for note in state["lanes"].get(lane, {}).pop("notes", []):
        print(f"NOTE FOR YOU: {note}\n")
    name = mine(state, lane)
    if not name:
        return print(f"{lane} has no item: python dev/refine.py claim {lane}")
    item, (vanilla, folder) = state["items"][name], ITEMS[name]
    step = step_of(item)
    what, pictures, numbers, review, note = STEPS[step]
    print(f"{lane}: {name}, after vanilla's {vanilla}. Our source: factorio-art examples/{folder}; if it is not there, an older branch has it (art/README.md)")
    print(f"done: {', '.join(item['done']) or 'nothing yet'}\nnext: {step}: {what}")
    print("needs: " + ", ".join([f"--picture x{pictures}"] * bool(pictures) + [f'--numbers "{" ".join(n + "=.." for n in numbers)}"'] * bool(numbers)
                                + ["--review FILE (the reviewer's own words)"] * review + [f"--note (at least {note} letters)"]))
    if resting(state, lane):
        print(f"\nREST NOW: too much runs at once. Run `python dev/refine.py rest {lane}` in the background, end your turn, and go on when it ends.")


def git(*args, cwd, check=True):
    r = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if check and r.returncode:
        sys.exit(f"git {' '.join(args)}: {r.stdout}{r.stderr}")
    return r


def claim(a):
    with ledger() as state:
        state["lanes"].setdefault(a.lane, {})["seen"] = time.time()
        if not mine(state, a.lane):
            free = [n for n, i in state["items"].items() if not i["lane"] and step_of(i) and not i.get("blocked")]
            name = a.item or next((n for n in free if not any(i["lane"] and step_of(i) and ITEMS[o][1] == ITEMS[n][1]     # two never share a source folder
                                                              for o, i in state["items"].items())), None)
            if not name or name not in free:
                return print("nothing free to take: this lane is finished" if not free else f"not free now: {a.item or ', '.join(free)}")
            state["items"][name].update(lane=a.lane, since=time.strftime("%Y-%m-%d %H:%M"))
            event(state, f"{a.lane} took {name}")
        tell(state, a.lane)


def done(a):
    with ledger() as state:
        name = mine(state, a.lane) or sys.exit(f"{a.lane} has no item")
        item, lane = state["items"][name], state["lanes"].setdefault(a.lane, {})
        lane["seen"] = time.time()
        step = step_of(item)
        if a.step != step:
            sys.exit(f"the next step of {name} is {step}, not {a.step}")
        what, pictures, wanted, review, shortest = STEPS[step]
        numbers = dict(p.split("=", 1) for p in (a.numbers or "").replace(",", " ").split())
        missing = [f"{pictures} picture(s)"] * (len(a.picture) < pictures) + [n for n in wanted if n not in numbers] \
            + [f"a note of {shortest} letters or more (this has {len(a.note or '')})"] * (len(a.note or "") < shortest) \
            + ["the review"] * (review and not a.review) + [f"file {f}" for f in [*a.picture, *([a.review] if a.review else [])] if not Path(f).is_file()]
        if missing:
            sys.exit(f"{step} is not done yet. Missing: " + ", ".join(missing))
        numbers = {k: float(v.rstrip("%")) for k, v in numbers.items()}
        past = item["done"]
        if step == "remake-3" and (numbers["steps"] > 1.4 or numbers["outline"] < 93) and "BELOW THE BAR" not in a.note:
            sys.exit("the bar is 1.4 steps and 93% outline, what the first three studies reached. Do another round, or, after five rounds, "
                     "write BELOW THE BAR in the note with the reason")
        if step == "remake-3" or step == "remake-2":
            before = past[ORDER[ORDER.index(step) - 1]]["numbers"]
            if numbers["steps"] > before["steps"] + 0.02 and "KEPT THE EARLIER" not in a.note:
                sys.exit(f"worse than before ({before['steps']} steps): go back to the earlier version, or say KEPT THE EARLIER in the note")
        if step == "game" and numbers["failed"]:
            sys.exit("a test failed: mend it first")
        if step == "learned":
            head = git("rev-parse", "HEAD", cwd=HERE).stdout.strip()
            if git("status", "--porcelain", "--untracked-files=no", cwd=HERE).stdout.strip():
                sys.exit("uncommitted changes in this worktree of the mod")
            if git("merge-base", "--is-ancestor", head, BRANCH, cwd=HERE, check=False).returncode:
                sys.exit(f"this lane's commits are not in {BRANCH} yet: python dev/refine.py merge {a.lane}")
            art = numbers_hash = a.art and git("rev-parse", a.art, cwd=ART, check=False).stdout.strip()
            git("fetch", "-q", "origin", cwd=ART)
            if not art or git("merge-base", "--is-ancestor", numbers_hash, "origin/main", cwd=ART, check=False).returncode:
                sys.exit("give --art COMMIT, the last commit of this item in factorio-art; it must be on origin/main")
        folder = HOME / name
        folder.mkdir(exist_ok=True)
        kept = []
        for i, f in enumerate([*a.picture, *([a.review] if a.review else [])]):
            to = folder / f"{ORDER.index(step) + 1:02d}-{step}-{i + 1}{Path(f).suffix.lower()}"
            shutil.copyfile(f, to)
            kept.append(to.name)
        past[step] = {"at": time.strftime("%Y-%m-%d %H:%M"), "note": a.note, "numbers": numbers, "files": kept}
        if not step_of(item):
            event(state, f"FINISHED {name} ({a.lane})")
            print(f"{name} is finished. Tidy up first, drive M: is nearly full: delete what this item left behind and nobody needs again, only what you made yourself: "
                  f"dev/profiles/preview-* and check-* in your worktree of the mod, old folders of .cache/ and examples/*/build in your worktree of factorio-art, "
                  f"frames in your scratchpad. Then take the next one: python dev/refine.py claim {a.lane}")
        else:
            event(state, f"{a.lane} {name}: {step} " + " ".join(f"{k}={v:g}" for k, v in numbers.items()))
            tell(state, a.lane)
    board(None)


def blocked(a):
    with ledger() as state:
        name = mine(state, a.lane) or sys.exit(f"{a.lane} has no item")
        if len(a.note or "") < 40:
            sys.exit("say why, in at least 40 letters")
        state["items"][name].update(lane=None, blocked=a.note)
        event(state, f"BLOCKED {name} ({a.lane}): {a.note}")


def merge(a):
    """Under a lock, because all lanes merge into one worktree."""
    lane = git("branch", "--show-current", cwd=HERE).stdout.strip()
    if lane in ("main", BRANCH, ""):
        sys.exit("run this in the lane's own worktree")
    if git("status", "--porcelain", "--untracked-files=no", cwd=HERE).stdout.strip():
        sys.exit("commit first")
    HOME.mkdir(parents=True, exist_ok=True)
    with open(HOME / "merge.lock", "a+") as lock:
        for _ in range(300):
            try:
                lock.seek(0)
                msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
                break
            except OSError:
                time.sleep(1)
        else:
            sys.exit("another lane has been merging for five minutes")
        r = git("merge", "--no-edit", BRANCH, cwd=HERE, check=False)            # conflicts are the lane's to solve, in its own folder
        if r.returncode:
            sys.exit(f"conflicts with {BRANCH}: solve and commit them here, then run this again\n{r.stdout}")
        if git("branch", "--show-current", cwd=TOGETHER).stdout.strip() != BRANCH:
            sys.exit(f"{TOGETHER} is not on {BRANCH}")
        print(git("merge", "--ff-only", lane, cwd=TOGETHER).stdout.strip().splitlines()[-1])


def rest(a):
    while True:
        with ledger() as state:
            if not resting(state, a.lane):
                state["lanes"].setdefault(a.lane, {})["seen"] = time.time()
                return tell(state, a.lane) if mine(state, a.lane) else print(f"go on: python dev/refine.py claim {a.lane}")
        time.sleep(20)


def load_rows(minutes):
    try:
        rows = [l.split(",") for l in (ART / ".git/slots/load.csv").read_text().splitlines()[1:]][-minutes:]
    except OSError:
        return []
    return [[float(v) for v in r[1:]] for r in rows if len(r) == 10 and time.time() - time.mktime(time.strptime(r[0], "%Y-%m-%d %H:%M")) < 60 * (minutes + 3)]


def watch(a):
    """Lets more or fewer lanes work. Quick to add one when the computer idles, slow to take one away: renders come in bursts."""
    changed = time.time()
    while True:
        time.sleep(30)
        since = time.time() - changed
        rows, near = load_rows(12), load_rows(5)
        if len(near) < 4 or since < 330:
            continue
        cpu, ram, gpu, _, _, _, _, waiting, playing = (sum(c) / len(rows) for c in zip(*rows))
        with ledger() as state:
            n, lanes = state["working"], len(state["lanes"])
            busy = cpu > 88 or gpu > 88 or (waiting >= 3 and cpu > 70) or ram < 7000 or playing > 0.9
            now_cpu, now_gpu, now_waiting = (sum(r[i] for r in near) / len(near) for i in (0, 2, 7))
            new = max(n, min(2, lanes))                              # a lane mostly thinks, and the renders have a limit of their own (slots.py)
            if busy and since > 900 and len(rows) >= 10:
                new = max(min(2, lanes), n - 1)
            elif not busy and now_cpu < 75 and now_gpu < 75 and now_waiting < 1 and near[-1][8] < 1:
                new, cpu, gpu, waiting = min(lanes, n + (2 if now_cpu < 40 else 1)), now_cpu, now_gpu, now_waiting
            if new != n:
                state["working"] = new
                event(state, f"LANES {n} -> {new}: CPU {cpu:.0f}%, graphics card {gpu:.0f}%, {waiting:.1f} renders waiting" + (", the player's game runs" if playing > 0.9 else ""))
                changed = time.time()


def wait(a):
    """Ends when an item is finished or blocked, a lane fell silent or a drive runs low."""
    with ledger() as state:
        seen = state.setdefault("told", 0)
    told = set()
    while True:
        with ledger() as state:
            news = [f"{t} {e}" for t, e in state["events"][seen:] if e.startswith(("FINISHED", "BLOCKED"))]
            for lane, l in state["lanes"].items():
                if resting(state, lane):
                    l["seen"] = time.time()                  # a rest is not silence
                elif mine(state, lane) and lane not in told:
                    quiet = (time.time() - max(l.get("seen", 0), alive(lane))) / 60
                    if quiet > STALE:
                        news.append(f"SILENT for {quiet:.0f} minutes: {lane} on {mine(state, lane)}")
                        told.add(lane)
            for drive, least in FREE.items():
                free = shutil.disk_usage(drive + "/").free / 2 ** 30
                if free < least:
                    news.append(f"DRIVE {drive} has only {free:.1f} GB left")
            if news:
                state["told"] = len(state["events"])
                return print("\n".join(news))
        time.sleep(20)


def alive(lane):
    """When a lane last wrote a file: a build or render in its worktree of factorio-art, or the log of a game test in the mod's."""
    newest = 0.0
    for log in COMMON.parent.glob(f".claude/worktrees/refine-{lane}-*/dev/profiles/check-*/factorio-current.log"):
        with contextlib.suppress(OSError):
            newest = max(newest, log.stat().st_mtime)
    root = ART / ".claude/worktrees" / f"refine-{lane}" / "examples"
    for build in root.glob("*/**/build"):
        with contextlib.suppress(OSError):
            newest = max(newest, build.stat().st_mtime, *(f.stat().st_mtime for f in build.iterdir()))
    return newest


def say(a):
    with ledger() as state:
        for lane in state["lanes"] if a.lane == "all" else [a.lane]:
            state["lanes"][lane].setdefault("notes", []).append(a.text)


def lanes(a):
    with ledger() as state:
        state["working"] = max(1, a.count)
        event(state, f"working lanes set to {state['working']} by hand")


def status(a):
    with ledger() as state:
        finished = sum(not step_of(i) for i in state["items"].values())
        print(f"{finished} of {len(ITEMS)} finished; {state['working']} lanes work, of {len(state['lanes'])}")
        for name, i in state["items"].items():
            s = step_of(i)
            print(f"  {name:22}{ITEMS[name][0]:36}{'finished' if not s else 'BLOCKED' if i.get('blocked') else (i['lane'] or 'free'):10}"
                  + (f"{len(i['done'])}/{len(ORDER)} next {s}" if s else ""))
        for l in state["lanes"]:
            print(f"  lane {l}: {mine(state, l) or 'no item'}{', resting' if resting(state, l) else ''}")
        print("\n".join(f"  {t} {e}" for t, e in state["events"][-8:]))


def board(a):
    with ledger() as state:
        out = ["<!doctype html><meta charset=utf-8><title>Refining the art</title><style>body{font:15px system-ui;background:#1f1e1c;color:#e8e4da;margin:24px}"
               "img{max-width:520px;max-height:360px;display:block}figure{margin:0;width:max-content;max-width:520px}section{border-top:1px solid #555;padding:12px 0}"
               ".r{display:flex;gap:16px;flex-wrap:wrap}p{max-width:75ch}small{color:#b3ab9a}</style><h1>Refining the art</h1>",
               f"<p>{sum(not step_of(i) for i in state['items'].values())} of {len(ITEMS)} finished, {time.strftime('%Y-%m-%d %H:%M')}</p>"]
        for name, i in state["items"].items():
            shown = {s: d for s, d in i["done"].items() if d.get("files") or d.get("numbers")}
            if not shown:
                continue
            out.append(f"<section><h2>{name} <small>after {ITEMS[name][0]}, {'finished' if not step_of(i) else 'next: ' + step_of(i)}</small></h2><div class=r>")
            for s, d in shown.items():
                pics = "".join(f'<a href="{name}/{f}"><img loading=lazy src="{name}/{f}"></a>' for f in d.get("files", []) if f.endswith((".png", ".jpg", ".gif", ".webp")))
                numbers = " ".join(f"{k} {v:g}" for k, v in d.get("numbers", {}).items())
                out.append(f"<figure>{pics}<figcaption><b>{s}</b> {numbers}<br><small>{html.escape(d['note'])}</small></figcaption></figure>")
            out.append("</div></section>")
    (HOME / "board.html").write_text("\n".join(out), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="what", required=True)
    for name in ("claim", "next", "done", "merge", "rest", "blocked"):
        p = sub.add_parser(name)
        p.add_argument("lane")
        if name == "claim":
            p.add_argument("item", nargs="?")
        if name == "done":
            p.add_argument("step", choices=ORDER)
            p.add_argument("--picture", action="append", default=[])
            p.add_argument("--numbers")
            p.add_argument("--review")
            p.add_argument("--art", help="learned: the last commit of this item in factorio-art")
        if name in ("done", "blocked"):
            p.add_argument("--note")
    for name in ("status", "board", "watch", "wait"):
        sub.add_parser(name)
    sub.add_parser("lanes").add_argument("count", type=int)
    p = sub.add_parser("say")
    p.add_argument("lane")
    p.add_argument("text")
    a = parser.parse_args()
    if a.what == "next":
        with ledger() as state:
            state["lanes"].setdefault(a.lane, {})["seen"] = time.time()
            return tell(state, a.lane)
    globals()[a.what](a)


if __name__ == "__main__":
    main()
