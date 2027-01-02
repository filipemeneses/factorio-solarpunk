"""Checks the whole mod in the real game, without graphics. See "Check everything" in README.md.

  python dev/check.py                  everything below, with one table at the end
  python dev/check.py tests            every test of dev/tests and dev/scenarios, on the base game and on Space Age
  python dev/check.py tests beehive    only the tests with "beehive" in their name
  python dev/check.py reload           saves and loads a busy base half way: does the mod's state come out the same?
  python dev/check.py old-saves        opens saves of three earlier releases, full of machines at work: is anything lost or broken?
  python dev/check.py old-saves 0.4.0  the saves of that release; `old-saves all` for those of every release
  python dev/check.py fields           values in our prototypes that the game never reads, such as misspelled ones
  python dev/check.py locale           translations: lines missing or left over, lost numbers, placeholders and pictures; takes a second
  python dev/check.py art              files that nothing uses, pictures outside their sheet, vehicles drawn beside their hitbox, sheets that could be smaller

The first two, without names, are for preparing a release only: they keep the whole computer busy, everything for about seven minutes.
For any other change, name the tests it touches. Only one of these long runs goes at a time, whichever worktree starts it;
the next one waits for its turn by itself.

Add --commit HEAD to check a commit instead of the files in the folder, where other work may be half done.

Every map has the same seed, so a failure comes back. Now and then run `tests --seed random`: some faults depend on
the map. The seed is printed. Exits with 1 if anything failed; the logs of failures stay in dev/profiles/check-failed.
To run one test and read its log, dev/run.ps1 -Mode test is still the quicker way.
"""
import argparse, contextlib, functools, hashlib, io, itertools, json, os, queue, random, re, shutil, socket, subprocess, sys, tarfile, threading, time, zipfile
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "bench"))
import krastorio_texts
import system
from bench import FACTORIO, PROFILES, REPO, junction

# All checks run on a copy made at the start, so work that goes on in the folder can't change them half way.
COPY = PROFILES / "check-copy"
MOD, TESTS, SCENES, OTHERS = COPY / "solarpunk", COPY / "tests", COPY / "scenarios", COPY / "stand-ins"
FAILED = PROFILES / "check-failed"
SETUPS = {  # the built-in mods that are on
    "base": (),
    "recycler": ("recycler",),
    "space-age": ("elevated-rails", "quality", "recycler", "space-age"),
    "k2": (),
    "k2so": ("elevated-rails", "quality", "recycler", "space-age"),
}
# Krastorio 2 and Krastorio 2 Spaced Out: small mods of our own in dev/stand-ins that change the game as those do where it touches us.
# The real ones are other people's and stay out of the repository: dev/run.ps1 -ExtraMods, see README.md.
# Bob's Logistics, which gives upgrades to what we copy, comes along where only the recycler is on.
STAND_INS = {"recycler": ("boblogistics",), "k2": ("Krastorio2",), "k2so": ("Krastorio2", "Krastorio2-spaced-out")}
# These setups only get the tests named here, unless --setup asks for one. Krastorio 2 is no priority: does the mod load with it, are our
# numbers set against its own, can everything be made?
FEW = {"recycler": ("unlocks",), "k2": ("krastorio-numbers",), "k2so": ("krastorio-numbers", "unlocks")}
RELEASES = {"0.0.25": "0.0.25", "0.0.26": "c69cce6", "0.0.27": "0.0.27", "0.0.28": "0.0.28", "0.0.29": "0.0.29", "0.0.30": "0.0.30", "0.1.0": "0.1.0", "0.2.0": "0.2.0", "0.3.0": "0.3.0", "0.4.0": "0.4.0", "0.5.0": "0.5.0", "0.6.0": "0.6.0", "0.7.0": "0.7.0", "0.8.0": "0.8.0", "0.9.0": "0.9.0", "0.10.0": "0.10.0", "0.11.0": "0.11.0", "0.12.0": "0.12.0", "0.13.0": "0.13.0", "0.14.0": "0.14.0", "0.15.0": "0.15.0", "0.15.1": "0.15.1", "0.15.2": "0.15.2", "0.16.0": "0.16.0", "0.17.0": "0.17.0", "0.17.1": "0.17.1", "0.17.2": "0.17.2", "0.18.0": "0.18.0", "0.19.0": "0.19.0", "0.20.0": "0.20.0", "0.21.0": "0.21.0", "0.21.1": "0.21.1", "0.21.2": "b7694a33", "0.22.0": "0.22.0", "0.23.0": "0.23.0", "0.24.0": "0.24.0", "0.25.0": "0.25.0", "0.26.0": "0.26.0", "0.26.1": "0.26.1", "0.26.2": "0.26.2", "0.26.3": "0.26.3", "0.26.4": "0.26.4", "0.27.0": "0.27.0", "0.28.0": "0.28.0", "0.28.1": "0.28.1", "0.28.2": "0.28.2", "0.28.3": "0.28.3", "0.29.0": "0.29.0", "0.30.0": "0.30.0", "0.30.1": "0.30.1", "0.30.2": "0.30.2", "0.30.3": "0.30.3", "0.31.0": "0.31.0", "0.32.0": "0.32.0", "0.32.1": "0.32.1", "0.32.2": "0.32.2"}  # whose saves must open: version, tag or commit
# Opened unless others are named: the oldest, the last before recipes were unlocked step by step, with the most checks, and the newest.
OPENED = ("0.0.25", "0.16.0", list(RELEASES)[-1])
SCENARIOS = ("planter", "gardens", "restoration", "restoration-fade", "seed-bomb")
SLOW = ("restoration-fade", "planet-wind", "balance-power", "dead-trees-port", "port-fertilizer-full", "tree-health", "daisugi-grove", "beehive",
        "gardens", "land-health", "rough-play", "nest-slime", "restoration", "planter-garden", "hot-springs-map", "fertilizer")  # these start first, so none is left running alone at the end
MEASURES = ("balance-cloud", "balance-port", "balance-land", "balance-drive", "balance-garden")  # long measurements that check nothing: only run when named
TICKS = 3_000_000  # far more than any test needs: --timeout is what stops one that hangs
GAMES = system.JOBS  # at a time on this computer, whichever worktrees run them: each fills a core and more, and beyond that all of them only get slower

# Values the game never reads that do no harm, and why. Anything else fails the check.
HARMLESS = {
    r"sprite\.solarpunk-pet-.*\.flags\[0\]": "the layers have the flag too",
    r".*\.frozen_patch\.(\w+\.)?(animation_speed|repeat_count)": "a frozen picture stands still; shared with the moving one",
    r"assembling-machine\.solarpunk-daisugi-grove\.integration_patch\.\w+\.frame_count": "a still picture",
    r"locomotive\.solarpunk-solar-locomotive\.quality_affects_max_speed": "only read with the quality mod",
}


@functools.lru_cache
def shared():
    """The folder that all worktrees of this repository have in common."""
    return Path(subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=REPO, stdout=subprocess.PIPE,
                               check=True, text=True).stdout.strip())


@contextlib.contextmanager
def place():
    """One of the places for a game on this computer (GAMES), held while the block runs. The system frees it when the process ends."""
    folder = shared() / "solarpunk-games"
    folder.mkdir(exist_ok=True)
    while True:
        for i in range(GAMES):
            with open(folder / f"{i}.lock", "a+") as lock:
                lock.seek(0)
                try: system.try_lock(lock)
                except OSError: continue
                yield
                return
        time.sleep(0.5)


def take_turn():
    """Waits until no other worktree of this repository does a long run, and gives the open lock file. Two at once take about
    three times as long. The system frees the lock when the process ends, however it ends."""
    lock, told = open(shared() / "solarpunk-full-check.lock", "a+", encoding="utf8"), False
    while True:
        lock.seek(1 << 20)  # far past the text, which others can then still read
        try: system.try_lock(lock)
        except OSError:
            if not told:
                lock.seek(0)
                print(f"Waiting for another long check to end: {lock.read().strip() or 'just started'}", flush=True)
                told = True
            time.sleep(2)
            continue
        lock.truncate(0)
        lock.write(f"{REPO}, since {time.strftime('%H:%M')}, process {os.getpid()}")
        lock.flush()
        return lock


def link(at, folder):
    """Links a folder into a profile, instead of whatever that link led to before."""
    if os.path.lexists(at) and at.resolve() != folder.resolve(): system.drop_link(at)
    junction(at, folder)


def mirror(source, to):
    """Makes `to` the same as the folder, copying only files whose size or time differ: the mod is 225 MB, and reading it all
    from the disk can take longer than the test."""
    wanted = {path.relative_to(source): path for path in source.rglob("*") if path.is_file()}
    for path in list(to.rglob("*")) if to.exists() else ():
        if path.is_file() and path.relative_to(to) not in wanted: path.unlink()
    for name, path in wanted.items():
        copy, now = to / name, path.stat()
        if copy.exists():
            then = copy.stat()
            if (then.st_size, then.st_mtime_ns) == (now.st_size, now.st_mtime_ns): continue
        copy.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, copy)


def profile(name, setup, mods, cache=False):
    """A write-data folder of its own. mods: {name: folder to link, or None if it is already in place}. With `cache` the game keeps the
    prototypes it made and starts in two thirds of the time from then on. It makes them anew after any change to a mod's files, even one
    that leaves size and time as they were (tried in 2.1.28). Writing them costs two seconds, so not for a folder used once or twice."""
    root = PROFILES / name
    for folder in ("mods", "saves", "scenarios"):
        (root / folder).mkdir(parents=True, exist_ok=True)
    mods = {**mods, **{name: OTHERS / name for name in STAND_INS.get(setup, ())}}
    for mod, folder in mods.items():
        if folder:
            link(root / "mods" / mod, folder)
    listed = [{"name": "base", "enabled": True}]
    listed += [{"name": m, "enabled": m in SETUPS[setup]} for m in SETUPS["space-age"]]
    listed += [{"name": m, "enabled": True} for m in mods]
    (root / "mods" / "mod-list.json").write_text(json.dumps({"mods": listed}))
    data = str(root).replace("\\", "/")
    (root / "config.ini").write_text(f"[path]\nread-data={system.READ_DATA}\nwrite-data={data}\n"
        # One thread for each game: with six side by side, the twelve that each would start only get in each other's way.
        f"[other]\nupdate-runner-threads-count=1\ncache-prototype-data={str(cache).lower()}\n")
    return root


def own_copy(root):
    """The mod in a profile, with folders linked and loose files copied, so that those can be changed."""
    copy = root / "mods" / "solarpunk"
    copy.mkdir(exist_ok=True)
    for path in MOD.iterdir():
        if path.is_dir(): link(copy / path.name, path)
        else: shutil.copy(path, copy)
    return copy


def factorio(root, *args, timeout=300):
    """(exit code, output). The code is None when time ran out; the game is stopped then."""
    try:
        with place():
            run = subprocess.run([FACTORIO, "-c", str(root / "config.ini"), "--disable-audio", *map(str, args)], timeout=timeout,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, **system.LOW)
        return run.returncode, run.stdout.decode("utf8", "replace")
    except subprocess.TimeoutExpired as late:
        return None, (late.stdout or b"").decode("utf8", "replace")


def serve(root, save, until, timeout):
    """Runs a save on a server of our own until its log matches `until`, and gives the log. A server, as nothing else can save."""
    (root / "server-settings.json").write_text(json.dumps({
        "name": "check", "description": "", "visibility": {"public": False, "lan": False}, "max_players": 1,
        "require_user_verification": False, "auto_pause": False, "autosave_interval": 0}))
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.bind(("127.0.0.1", 0))
        port = s.getsockname()[1]
    log = root / "server.txt"
    with place(), open(log, "wb") as out:
        game = subprocess.Popen([FACTORIO, "-c", str(root / "config.ini"), "--start-server", str(save), "--server-settings",
                                 str(root / "server-settings.json"), "--bind", "127.0.0.1", "--port", str(port)],
                                stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, **system.LOW)
        end = time.time() + timeout
        try:
            while time.time() < end and game.poll() is None:
                time.sleep(0.3)
                text = log.read_text(encoding="utf8", errors="replace")
                if re.search(until, text) or re.search(r"\d Error ", text): break
        finally:
            game.kill()
            game.wait()
    return log.read_text(encoding="utf8", errors="replace")


def errors(output):
    """The lines that tell what went wrong: failed checks, else the error with the lines under it."""
    lines = output.splitlines()
    found = [re.sub(r"^.*TEST: ", "", line) for line in lines if "TEST: FAIL" in line]
    if not found:
        at = next((i for i, line in enumerate(lines) if re.search(r"\bError\b|error while|assertion failed", line)), None)
        found = lines[at:at + 6] if at is not None else lines[-3:]
    return [line.strip()[:200] for line in found[:8]]


class Results:
    def __init__(self):
        self.rows, self.lock = [], threading.Lock()
        shutil.rmtree(FAILED, ignore_errors=True)

    def add(self, ok, setup, name, seconds, note="", output="", why=()):
        with self.lock:
            self.rows.append((ok, setup, name, seconds, note, list(why)))
            print(f"{'PASS' if ok else 'FAIL'}  {setup:10}{name:26}{seconds:6.0f} s  {note}", flush=True)
            for line in why:
                print("        " + line, flush=True)
            if not ok and output:
                FAILED.mkdir(parents=True, exist_ok=True)
                (FAILED / f"{setup}-{name}.log").write_text(output, encoding="utf8")


class Queue:
    """Everything there is to do, side by side, the most urgent first (0). A job may add others. Each gets the number of its place, for a
    profile no other job uses meanwhile."""
    def __init__(self, places, results):
        self.places, self.results, self.waiting, self.order = places, results, queue.PriorityQueue(), itertools.count()

    def add(self, urgency, job, *args):
        self.waiting.put((urgency, next(self.order), job, args))

    def work(self, place):
        while True:
            _, _, job, args = self.waiting.get()
            if not job: return
            try: job(place, *args)
            except (Exception, SystemExit) as error:
                self.results.add(False, "-", job.__name__, 0, f"check.py: {error!r}, for {' '.join(a for a in args if isinstance(a, str))}")
            finally: self.waiting.task_done()

    def run(self):
        workers = [threading.Thread(target=self.work, args=(i,)) for i in range(self.places)]
        for t in workers: t.start()
        self.waiting.join()
        for t in workers: self.add(0, None)
        for t in workers: t.join()


# Tests --------------------------------------------------------------------------------------------

def one_test(root, setup, name, seed, args, results):
    start = time.time()
    if name in SCENARIOS:
        to = root / "scenarios" / name
        to.mkdir(exist_ok=True)
        shutil.copy(SCENES / name / "control.lua", to)
        code, output = factorio(root, "--test-scenario", name, "--test-ticks", TICKS, timeout=args.timeout)
        passed = re.search(rf"\bPASS {re.escape(name)}\b(?!-)", output)
    else:
        save, code, output = PROFILES / f"check-{setup}-0" / "saves" / "test.zip", 0, ""
        own = TESTS / "maps" / f"{name}.json"  # what the player would choose in the map generator, for a test that needs a map of its own
        if own.exists():
            save = root / "saves" / f"{name}.zip"
            save.unlink(missing_ok=True)
            code, output = factorio(root, "--create", save, "--map-gen-seed", seed, "--map-gen-settings", own, timeout=args.timeout)
        if code == 0:
            code, output = factorio(root, "--test-save", save, "--test-ticks", TICKS, "--test-arg", name, timeout=args.timeout)
        passed = re.search(rf"TEST: PASS {re.escape(name)} (\(.*\))", output)
    # A test that runs out of ticks also exits with 0, so ask for its own word.
    ok = code == 0 and bool(passed)
    note = passed[1] if ok and passed.groups() else ""
    if not ok:
        note = f"seed {seed}, " + (f"no end after {args.timeout} s" if code is None else f"exit {code}" if code else "no PASS line")
    results.add(ok, setup, name, time.time() - start, note, output, () if ok else errors(output))


def tests(args, results, todo):
    """Gives a list that fills with the tests found."""
    seed = random.randrange(1, 2**32) if args.seed == "random" else int(args.seed)
    print(f"tests, map seed {seed}, {args.jobs} games at a time", flush=True)
    mods, found = {"solarpunk": MOD, "solarpunk-tests": TESTS}, []

    def takes_part(setup):
        if args.setup: return setup == args.setup
        if setup not in FEW or not args.names: return True
        return any(part in name for part in args.names for name in FEW[setup]) or (
            setup in STAND_INS and any(part.startswith("krastorio") for part in args.names))

    def wanted(setup, name):
        if not (any(part in name for part in args.names) if args.names else not name.startswith(MEASURES)): return False
        return bool(args.setup) or setup not in FEW or name in FEW[setup] or bool(args.names) and name.startswith("krastorio")

    def prepare(place, setup):
        start = time.time()
        root, save = profile(f"check-{setup}-{place}", setup, mods), PROFILES / f"check-{setup}-0" / "saves" / "test.zip"
        save.parent.mkdir(parents=True, exist_ok=True)
        save.unlink(missing_ok=True)
        code, output = factorio(root, "--create", save, "--map-gen-seed", seed)
        if code == 0:
            code, output = factorio(root, "--test-save", save, "--test-ticks", 60, "--test-arg", "list")
        names = re.findall(r"TEST: NAME (\S+)", output)
        if code != 0 or not names:
            return results.add(False, setup, "load", time.time() - start, "the mod or its tests don't load", output, errors(output))
        names = [name for name in names + list(SCENARIOS) if wanted(setup, name)]
        found.extend(names)
        for name in names:
            todo.add(SLOW.index(name) if name in SLOW else len(SLOW) + 1, run, setup, name, len(names) > 3 * args.jobs)

    def run(place, setup, name, cache):
        one_test(profile(f"check-{setup}-{place}", setup, mods, cache), setup, name, seed, args, results)

    for setup in filter(takes_part, SETUPS): todo.add(0, prepare, setup)
    return found


# Reload -------------------------------------------------------------------------------------------

SAVE_AT, END = 1237, 3000  # the save falls on no feature's usual tick
AFTER = SAVE_AT + 10
# The faults it finds: state kept in a local that isn't saved, which also throws players out of a multiplayer game.
# Not covered: what a player does (windows, bicycles, sitting). The `windows` test presses the buttons.


def states_of(root, save, last, timeout):
    """Runs a save until tick `last`: ({tick: {key: value}}, output)."""
    dumps = root / "script-output"
    shutil.rmtree(dumps, ignore_errors=True)
    text = serve(root, save, f"PROBE {last}", timeout)
    states = {}
    for tick in (AFTER, last):
        file = dumps / f"probe-{tick}.txt"
        if f"PROBE {tick}" not in text or not file.exists(): return None, text
        states[tick] = dict(line.split("=", 1) for line in file.read_text(encoding="utf8").splitlines() if "=" in line)
    return states, text


def reload(place, setup, args, results):
    start = time.time()
    root = profile(f"check-reload-{setup}", setup, {"solarpunk": None, "solarpunk-bench-base": None}, cache=True)
    # The mod with one more library, which sees its storage. Everything but control.lua is linked.
    copy = own_copy(root)
    control = (MOD / "control.lua").read_text(encoding="utf8")
    hook = "handler.add_libraries(libraries)"
    if control.count(hook) != 1:
        results.add(False, setup, "reload", 0, "solarpunk/control.lua has changed: see reload() in dev/check.py")
        return
    (copy / "control.lua").write_text(control.replace(hook, 'handler.add_lib(require("probe"))\n' + hook), encoding="utf8")
    probe = (HERE / "bench" / "reload-probe.lua").read_text(encoding="utf8")
    (copy / "probe.lua").write_text(f"local SAVE_AT, AFTER, END, PLANT = {SAVE_AT}, {AFTER}, {END}, {str(args.plant).lower()}\n" + probe,
                                    encoding="utf8")
    town = root / "mods" / "solarpunk-bench-base"
    town.mkdir(exist_ok=True)
    for path in (HERE / "bench" / "base").glob("*.*"): shutil.copy(path, town)
    (town / "config.lua").write_text("return {scale = 0.2}\n")
    first, middle = root / "saves" / "first.zip", root / "saves" / "middle.zip"
    for save in (first, middle): save.unlink(missing_ok=True)
    code, output = factorio(root, "--create", first, "--map-gen-seed", 1)
    states = again = None
    if code == 0: states, output = states_of(root, first, END, args.timeout)
    if states and middle.exists(): again, output = states_of(root, middle, END, args.timeout)
    if not again:
        results.add(False, setup, "reload", time.time() - start, "the busy base didn't run to the end", output, errors(output))
        return
    why = []
    for tick in (AFTER, END):
        a, b = states[tick], again[tick]
        other = [key for key in sorted(a.keys() | b.keys()) if a.get(key) != b.get(key)]
        if other: why.append(f"tick {tick}: {len(other)} of {len(a)} values differ (straight on / after a reload)")
        why += [f"  {key[:100]}: {a.get(key, 'nothing')[:40]} / {b.get(key, 'nothing')[:40]}" for key in other[:12]]
    results.add(not why, setup, "reload", time.time() - start, f"{len(states[END])} values compared", "\n".join(why), why)


# Old saves ----------------------------------------------------------------------------------------

SAVED = r"Saving finished|TEST: FAIL not everything"  # the file is written in the background, some time after the script asks
OLD_SAVES = PROFILES / "old-saves"  # kept: a release never changes, so its saves are only built once


def extract(commit, folder, to):
    """The folder as it is in a commit."""
    packed = subprocess.run(["git", "archive", commit, folder], cwd=REPO, stdout=subprocess.PIPE, check=True).stdout
    with tarfile.open(fileobj=io.BytesIO(packed)) as tar: tar.extractall(to)


def old_saves(args, results, todo):
    versions = list(RELEASES) if args.names == ["all"] else args.names or OPENED
    if unknown := [v for v in versions if v not in RELEASES]:
        return results.add(False, "-", "old-saves", 0, f"not in RELEASES of dev/check.py: {' '.join(unknown)}")
    mod = HERE / "old-saves"
    recipe = b"".join((mod / f).read_bytes() for f in ("build.lua", "look.lua", "control.lua"))
    setups = [args.setup] if args.setup else ["base", "space-age"]
    kept = {(v, setup): OLD_SAVES / f"{v}-{setup}-{hashlib.sha1(recipe + RELEASES[v].encode()).hexdigest()[:10]}.zip" for v in versions for setup in setups}
    OLD_SAVES.mkdir(exist_ok=True)
    # A version of its own, so that the game takes it for an update even before info.json has the next number.
    new = json.loads((MOD / "info.json").read_text(encoding="utf8")) | {"version": "999.0.0"}
    releases = COPY / "releases"  # 140 MB each: main() removes them

    def unpack(place, version, setups):
        extract(RELEASES[version], "solarpunk", releases / version)
        for setup in setups: todo.add(0, build, version, setup)

    def build(place, version, setup):
        start, job = time.time(), (version, setup)
        root = profile(f"check-old-{setup}-{version}-build", setup, {"solarpunk": releases / version / "solarpunk", "solarpunk-old-saves": mod})
        first, save = root / "saves" / "first.zip", root / "saves" / "old.zip"
        for file in (first, save): file.unlink(missing_ok=True)
        code, output = factorio(root, "--create", first, "--map-gen-seed", 1, timeout=args.timeout)
        if code == 0: output = serve(root, first, SAVED, args.timeout)
        if "Saving finished" not in output or "TEST: FAIL" in output or not zipfile.is_zipfile(save):
            return results.add(False, setup, f"old-saves {version}", time.time() - start, "the old version didn't build its save", output, errors(output))
        for file in OLD_SAVES.glob(f"{version}-{setup}-*.zip"): file.unlink()
        shutil.copy(save, kept[job])
        print(f"built {setup:10}save of {version} {time.time() - start:12.0f} s  kept for the next time", flush=True)
        todo.add(len(SLOW), check, version, setup)

    def check(place, version, setup):
        start, job = time.time(), (version, setup)
        root = profile(f"check-old-{setup}-{place}", setup, {"solarpunk": None, "solarpunk-old-saves": mod}, cache=True)
        copy = own_copy(root)
        (copy / "info.json").write_text(json.dumps(new), encoding="utf8")
        again = root / "saves" / "again.zip"
        again.unlink(missing_ok=True)
        # Opened, saved by today's mod after ten seconds, and opened once more.
        output, code = serve(root, kept[job], SAVED, args.timeout), 1
        if "Saving finished" in output and again.exists():
            code, more = factorio(root, "--test-save", again, "--test-ticks", TICKS, timeout=args.timeout)
            output += more
        passed = re.search(r"TEST: PASS old-saves (\(.*\))", output)
        ok = code == 0 and bool(passed)
        results.add(ok, setup, f"old-saves {version}", time.time() - start, passed[1] if ok else "", output, () if ok else errors(output))

    for version in versions:
        missing = [setup for setup in setups if not kept[version, setup].exists()]
        if missing: todo.add(0, unpack, version, missing)
        for setup in setups:
            if setup not in missing: todo.add(len(SLOW), check, version, setup)


# Fields -------------------------------------------------------------------------------------------

def fields(place, setup, args, results):
    start = time.time()
    root = profile(f"check-fields-{setup}", setup, {"solarpunk": MOD})
    code, output = factorio(root, "--check-unused-prototype-data", "--create", root / "saves" / "fields.zip", "--map-gen-seed", 1)
    if code != 0:
        results.add(False, setup, "fields", time.time() - start, "the mod doesn't load", output, errors(output))
        return
    unread = [v for v in re.findall(r"Value ROOT\.(\S+) was not used", output) if "solarpunk" in v]
    new = [v for v in unread if not any(re.fullmatch(pattern, v) for pattern in HARMLESS)]
    results.add(not new, setup, "fields", time.time() - start, f"{len(unread) - len(new)} known to be harmless",
                output, ["the game never reads " + v for v in new])


# Locale -------------------------------------------------------------------------------------------

def texts(folder):
    """{file section key: text} of one language."""
    found = {}
    for path in sorted(folder.glob("*.cfg")):
        section = ""
        for line in path.read_text(encoding="utf8").splitlines():
            if line.startswith("["): section = line.strip()
            elif "=" in line and not line.startswith((";", "#")):
                key, text = line.split("=", 1)
                name = f"{path.name} {section} {key}"
                found[name] = "TWICE" if name in found else text
    return found


def marks(text):
    """What a translation must keep: placeholders, controls, pictures and line breaks; and its numbers, whatever their decimal mark."""
    text = re.sub(r"__plural_for_parameter__\d+__\{.*?\}__", "", text)
    kept = Counter(re.findall(r"__CONTROL__[\w-]+?__|__\d+__|\[(?:img|item)=[^]]+\]|\\n", text))
    text = re.sub(r"__CONTROL__[\w-]+?__|__\d+__|\[[^]]+\]", "", text)
    text = re.sub(r"(?<=\d)\s(?=\d{3}\b)", "", text)  # French writes 1 700
    return kept, Counter(re.sub(r"[.,]", "", number) for number in re.findall(r"\d+(?:[.,]\d+)*", text))


def locale(args, results):
    english = texts(MOD / "locale" / "en")
    start, old = time.time(), []
    for folder in sorted((MOD / "locale").iterdir()):
        path = folder / "krastorio.cfg"
        try: made = krastorio_texts.make(folder)
        except ValueError as error: old.append(str(error)); continue
        if not path.exists() or path.read_text(encoding="utf8") != made: old.append(f"{folder.name}: run python dev/krastorio_texts.py")
    results.add(not old, "both", "locale krastorio", time.time() - start, "made from the other texts", "\n".join(old), old)
    for folder in sorted((MOD / "locale").iterdir()):
        if folder.name == "en": continue
        start, other, why = time.time(), texts(folder), []
        why += [f"missing: {key}" for key in english.keys() - other.keys()]
        why += [f"not in English: {key}" for key in other.keys() - english.keys()]
        for key in english.keys() & other.keys():
            (kept, numbers), (its, its_numbers) = marks(english[key]), marks(other[key])
            if other[key] == "TWICE": why.append(f"written twice: {key}")
            elif bool(english[key]) != bool(other[key]): why.append(f"empty in one of the two: {key}")
            elif other[key] != other[key].strip(): why.append(f"space at an end: {key}")
            elif kept != its: why.append(f"{key}: lost {list((kept - its).elements())}, added {list((its - kept).elements())}")
            elif numbers - its_numbers: why.append(f"{key}: lost the numbers {list((numbers - its_numbers).elements())}")
        results.add(not why, "both", f"locale {folder.name}", time.time() - start, f"{len(other)} lines", "\n".join(why), sorted(why))


# Art ----------------------------------------------------------------------------------------------

def art(place, args, results):
    sys.path.insert(0, str(HERE.parent / "art"))
    import save_space
    start = time.time()
    data = save_space.dumps(MOD, "check-art")
    found = save_space.faults(MOD, data)
    results.add(not found, "both", "art files", time.time() - start, "", "\n".join(found), found)
    if save_space.pack_png.MISSING:
        print(f"      Not checked if sheets could be smaller: {', '.join(save_space.pack_png.MISSING)} missing. Pillow and numpy are in "
              "factorio-art's .venv: start this with its Python")
        return
    start = time.time()
    found = save_space.beside(MOD, data)
    results.add(not found, "both", "art places", time.time() - start, "vehicles stand on their hitbox", "\n".join(found), found)
    start = time.time()
    save_space.MOD = MOD
    found = [save_space.rows_advice(change) for change in save_space.plan(data, save_space.packed())]
    results.add(not found, "both", "art space", time.time() - start, "see art/save_space.py", "\n".join(found), found)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", nargs="?", choices=["all", "tests", "reload", "old-saves", "fields", "locale", "art"], default="all")
    parser.add_argument("names", nargs="*", help="tests: parts of the names to run; old-saves: releases, or all")
    parser.add_argument("--setup", choices=list(SETUPS), help="only this setup, with all its tests")
    parser.add_argument("--jobs", type=int, default=GAMES, help=f"games at a time, {GAMES} at most on the whole computer")
    parser.add_argument("--seed", default="1", help="tests: a map seed, or random")
    parser.add_argument("--timeout", type=int, default=900,
                        help="seconds one game may take. The longest needs about 100")
    parser.add_argument("--commit", help="check this commit instead of the files in the folder")
    parser.add_argument("--plant", action="store_true", help="reload: add a fault on purpose, to see that it is found")
    args = parser.parse_args()
    if args.names and args.what not in ("tests", "old-saves"): parser.error("only tests and old-saves take names")
    PROFILES.mkdir(exist_ok=True)
    with open(PROFILES / "check.lock", "w") as lock:
        try: system.try_lock(lock)
        except OSError: sys.exit("Another dev/check.py is running in this folder. Wait for it, or use a worktree.")
        turn = take_turn() if args.what in ("all", "tests") and not args.names else None  # held until the process ends
        start, results = time.time(), Results()
        if args.commit: shutil.rmtree(COPY, ignore_errors=True)  # plain files only, no links
        for folder, to in (("solarpunk", MOD), ("dev/tests", TESTS), ("dev/scenarios", SCENES), ("dev/stand-ins", OTHERS)):
            if args.commit:
                extract(args.commit, folder, COPY)
                if folder != "solarpunk": (COPY / folder).rename(to)
            else: mirror(REPO / folder, to)
        if args.what in ("all", "locale"): locale(args, results)
        todo, found = Queue(args.jobs, results), None
        for setup in [args.setup] if args.setup else ["base", "space-age"]:
            if args.what in ("all", "reload"): todo.add(0, reload, setup, args, results)
            if args.what in ("all", "fields"): todo.add(0, fields, setup, args, results)
        if args.what in ("all", "tests"): found = tests(args, results, todo)
        if args.what in ("all", "old-saves"): old_saves(args, results, todo)
        if args.what in ("all", "art"): todo.add(len(SLOW), art, args, results)
        todo.run()
        shutil.rmtree(COPY / "releases", ignore_errors=True)
        if found == [] and all(row[0] for row in results.rows):
            results.add(False, "-", "tests", 0, f"no test is called {' or '.join(args.names)}")
    failed = [row for row in results.rows if not row[0]]
    print(f"\n{len(results.rows) - len(failed)} passed, {len(failed)} failed, in {time.time() - start:.0f} s")
    for _, setup, name, _, note, _ in sorted(failed): print(f"  FAIL  {setup:10}{name:26}{note}")
    if failed and FAILED.exists(): print(f"Logs: {FAILED}")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
