"""Benchmarks for script time. See research/lua-performance.md.

  python dev/bench/bench.py micro              what single Lua and engine operations cost
  python dev/bench/bench.py micro --with-mod   the same with Solarpunk loaded
  python dev/bench/bench.py base               a large, busy base: script time a tick, without players
  python dev/bench/bench.py base --by-handler  which script and handler it goes to, with four stand-in players
  python dev/bench/bench.py base --inside pets which functions of one script
  python dev/bench/bench.py compare FOLDER...  this mod against other mod folders, on the same save
  python dev/bench/bench.py woods FOLDER...    the same where someone watches healthy woods with cars, trees are felled and many
                                               ponds are fully grown

Each run is a process of its own. Close other games first: another Factorio slows this one 2 to 3 times.
"""
import argparse, json, os, re, shutil, statistics as st, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
FACTORIO = os.environ.get("FACTORIO_EXE", r"D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe")
PROFILES = REPO / "dev" / "profiles"


def junction(link, target):
    if not link.exists():
        subprocess.run(["cmd", "/c", "mklink", "/J", str(link), str(target)], check=True, capture_output=True)


def profile(name, mods, space_age=False):
    """A write-data folder of its own. mods: {name: folder}, linked unless the folder is already in place."""
    root = PROFILES / name
    (root / "mods").mkdir(parents=True, exist_ok=True)
    (root / "saves").mkdir(exist_ok=True)
    for mod, folder in mods.items():
        if folder:
            junction(root / "mods" / mod, folder)
    listed = [{"name": "base", "enabled": True}]
    listed += [{"name": m, "enabled": space_age} for m in ("elevated-rails", "quality", "recycler", "space-age")]
    listed += [{"name": m, "enabled": True} for m in mods]
    (root / "mods" / "mod-list.json").write_text(json.dumps({"mods": listed}))
    data = str(root).replace("\\", "/")
    (root / "config.ini").write_text(f"[path]\nread-data=__PATH__executable__/../../data\nwrite-data={data}\n")
    return root


def factorio(root, *args):
    run = subprocess.run([FACTORIO, "-c", str(root / "config.ini"), "--disable-audio", *map(str, args)],
                         capture_output=True, text=True, errors="replace")
    if run.returncode:
        log = root / "factorio-current.log"
        sys.exit(f"Factorio failed ({run.returncode}):\n" + "\n".join(log.read_text(errors="replace").splitlines()[-15:]))
    return run.stdout


def warn_if_busy():
    tasks = subprocess.run(["tasklist", "/FI", "IMAGENAME eq factorio.exe"], capture_output=True, text=True).stdout
    if "factorio.exe" in tasks:
        print("WARNING: another Factorio is running; these timings are not to be trusted.")


def ticks_of(output, column="scriptUpdate"):
    """{tick: milliseconds} of one column of --benchmark-verbose."""
    rows = [line.split(",") for line in output.splitlines() if re.match(r"t(ick|\d+),", line)]
    at = rows[0].index(column)
    return {int(row[0][1:]): float(row[at]) / 1e6 for row in rows[1:]}


def micro(args):
    mods = {"solarpunk-bench-micro": HERE / "micro"}
    if args.with_mod:
        mods["solarpunk"] = REPO / "solarpunk"
    root = profile("bench-micro-mod" if args.with_mod else "bench-micro", mods)
    save = root / "saves" / "micro.zip"
    save.unlink(missing_ok=True)
    factorio(root, "--create", save, "--map-gen-seed", 1)
    samples, phases = {}, {}
    for _ in range(args.runs):
        warn_if_busy()
        out = factorio(root, "--benchmark", save, "--benchmark-ticks", 700, "--benchmark-verbose", "scriptUpdate")
        text = (root / "factorio-current.log").read_text(encoding="utf8", errors="replace")
        this = {}
        for name, n, ms in re.findall(r"BENCH\|(.*?)\|(\d+)\|.*?([\d.]+)ms", text):
            this.setdefault(name, []).append(float(ms) * 1e6 / int(n))
        for name, values in this.items():
            samples.setdefault(name, []).append(values)
        script = ticks_of(out)
        for name, tick in re.findall(r"BENCHPHASE\|(.*?)\|(\d+)", text):
            # Tick names count from the start of the run, so keep away from the ends of a phase.
            values = [script[t] * 1e6 for t in range(int(tick) + 10, int(tick) + 90) if t in script]
            phases.setdefault(name, []).append(st.median(values))
    empty = min(min(run) for run in samples["loop: empty"])
    print(f"{'nanoseconds each, less the empty loop':48}{'min':>10}{'median':>10}   minimum of each run")
    for name, runs in samples.items():
        if args.only and args.only not in name:
            continue
        mins = [min(run) - empty for run in runs]
        print(f"{name:48}{min(mins):10.1f}{st.median(v for run in runs for v in run) - empty:10.1f}   "
              + " ".join(f"{m:.1f}" for m in mins))
    print("\nnanoseconds of script time a tick (median of 80 ticks), each run")
    for name, values in phases.items():
        print(f"{name:48}" + " ".join(f"{v:.0f}" for v in values))


def copied(root, name, config):
    """A mod folder copied into the profile, as it gets a config.lua of its own."""
    to = root / "mods" / name
    to.mkdir(parents=True, exist_ok=True)
    for file in (HERE / name.rsplit("-", 1)[1]).glob("*.*"):
        shutil.copy(file, to)
    (to / "config.lua").write_text(config)


def quantile(values, q):
    values = sorted(values)
    return values[min(len(values) - 1, int(q * len(values)))]


def base(args):
    """Runs the busy base. The same save plays out the same way every time, so the least of a tick's times in several
    runs is the one with the least noise."""
    name = f"bench-base{'-sa' if args.space_age else ''}-{args.scale:g}" + (f"-{args.tag}" if args.tag else "")
    root = profile(name, {"solarpunk": Path(args.mod).resolve(), "solarpunk-bench-base": None}, args.space_age)
    copied(root, "solarpunk-bench-base", f"return {{scale = {args.scale}}}\n")
    save = root / "saves" / "base.zip"
    if args.fresh or not save.exists():
        factorio(root, "--create", save, "--map-gen-seed", 1)
        text = (root / "factorio-current.log").read_text(errors="replace")
        print("built:", ", ".join(re.findall(r"BENCHBASE solarpunk-(.*)", text)))
    last = args.first + args.ticks - 1
    extra = []
    if args.by_handler or args.inside:
        args.by_handler = True
        copied(root, "solarpunk-bench-profile", f"return {{first = {args.first}, last = {last}, inside = {json.dumps(args.inside or '')}}}\n")
        extra = ["--instrument-mod", "solarpunk-bench-profile"] + (["--enable-unsafe-lua-debug-api"] if args.inside else [])
        listed = json.loads((root / "mods" / "mod-list.json").read_text())
        listed["mods"].append({"name": "solarpunk-bench-profile", "enabled": True})
        (root / "mods" / "mod-list.json").write_text(json.dumps(listed))
    columns = ["wholeUpdate", "scriptUpdate", "luaGarbageIncremental"]
    seen, handlers, garbage, inner = {c: {} for c in columns}, {}, {}, {}
    for _ in range(args.runs):
        warn_if_busy()
        out = factorio(root, "--benchmark", save, "--benchmark-ticks", last + 10,
                       "--benchmark-verbose", ",".join(columns), *extra)
        for column in columns:
            for tick, ms in ticks_of(out, column).items():
                if args.first <= tick <= last:
                    seen[column].setdefault(tick, []).append(ms)
        if args.by_handler:
            text = (root / "factorio-current.log").read_text(encoding="utf8", errors="replace")
            this = {}
            for name, calls, ms in re.findall(r"BENCHI\|(.*?)\|(\d+)\|.*?([\d.]+)ms", text):
                inner.setdefault(name, (int(calls), []))[1].append(float(ms))
            for tick, file, what, kb, ms in re.findall(r"BENCHH\|(\d+)\|(.*?)\|(.*?)\|([-\d.]+)\|.*?([\d.]+)ms", text):
                key = (file, what, int(tick))
                garbage[file] = garbage.get(file, 0) + max(0, float(kb)) / args.runs
                this[key] = this.get(key, 0) + float(ms)
            for key, ms in this.items():
                handlers.setdefault(key, []).append(ms)
    print(f"\n{'ms a tick':34}{'average':>9}{'median':>9}{'p99':>9}{'worst':>9}   average of each run")
    for column in columns:
        least = [min(v) for v in seen[column].values()]
        means = [st.mean(v[i] for v in seen[column].values()) for i in range(args.runs)]
        print(f"{column:34}{st.mean(least):9.3f}{st.median(least):9.3f}{quantile(least, .99):9.3f}{max(least):9.3f}   "
              + " ".join(f"{m:.3f}" for m in means))
    if not args.by_handler:
        return
    n = args.ticks
    def table(title, group):
        rows = {}
        for (file, what, tick), values in handlers.items():
            rows.setdefault(group(file, what), {}).setdefault(tick, 0)
            rows[group(file, what)][tick] += min(values)
        print(f"\n{title:46}{'average':>9}{'runs in':>9}{'when run':>9}{'p99':>9}{'worst':>9}  at tick")
        for key, ticks in sorted(rows.items(), key=lambda row: -sum(row[1].values()))[:args.top]:
            full = list(ticks.values()) + [0] * (n - len(ticks))
            at = max(ticks, key=ticks.get)
            print(f"{key:46}{sum(full) / n:9.4f}{len(ticks) / n:9.0%}{st.mean(ticks.values()):9.4f}"
                  f"{quantile(full, .99):9.3f}{ticks[at]:9.3f}  {at}")
    table("ms a tick, by script", lambda file, what: file)
    table("ms a tick, by handler", lambda file, what: f"{file}: {what}")
    if args.inside:
        print(f"\n{'inside ' + args.inside + ', with what it calls':46}{'ms a tick':>9}{'calls':>9}{'us each':>9}")
        for name, (calls, ms) in sorted(inner.items(), key=lambda row: -min(row[1][1])):
            if calls:
                print(f"{name:46}{min(ms) / n:9.4f}{calls / n:9.2f}{min(ms) / calls * 1000:9.1f}")
        return
    print("\nmemory taken, KB a second:", ", ".join(f"{file} {kb / n * 60:.0f}" for file, kb in
                                                 sorted(garbage.items(), key=lambda g: -g[1])[:8]))
    whole = {}
    for (file, what, tick), values in handlers.items():
        whole.setdefault(tick, []).append((min(values), f"{file}: {what}"))
    print("\nthe worst ticks, and what they were made of (ms)")
    for tick, parts in sorted(whole.items(), key=lambda t: -sum(p[0] for p in t[1]))[:8]:
        parts.sort(reverse=True)
        print(f"  {tick}: {sum(p[0] for p in parts):.2f} = " + " + ".join(f"{ms:.2f} {what}" for ms, what in parts[:4]))


def compare(args):
    """Other mod folders against this one: the same save for all, taking turns so that a slow moment hits them alike."""
    scene = f"solarpunk-bench-{'woods' if args.what == 'woods' else 'base'}"
    config = f"return {{scale = {args.scale}}}\n"
    folders = [REPO / "solarpunk"] + [Path(folder).resolve() for folder in args.folders]
    roots = [profile(f"bench-{args.what}-{i}", {scene: None}) for i in range(len(folders))]
    for root, folder in zip(roots, folders):
        link = root / "mods" / "solarpunk"
        if link.exists():
            os.rmdir(link)  # the link only: rmdir refuses a real folder with files in it
        profile(root.name, {"solarpunk": folder, scene: None})
        copied(root, scene, config)
    save = roots[0] / "saves" / "base.zip"
    factorio(roots[0], "--create", save, "--map-gen-seed", 1)
    for root in roots[1:]:
        shutil.copy(save, root / "saves")
    window = range(args.first, args.first + args.ticks)
    seen, means = [{} for _ in roots], [[] for _ in roots]
    for run in range(args.runs):
        warn_if_busy()
        for i in sorted(range(len(roots)), key=lambda i: (i + run) % len(roots)):
            ticks = ticks_of(factorio(roots[i], "--benchmark", roots[i] / "saves" / "base.zip", "--benchmark-ticks",
                                      window.stop, "--benchmark-verbose", "scriptUpdate"))
            for t in window:
                if t in ticks:
                    seen[i].setdefault(t, []).append(ticks[t])
            means[i].append(st.mean(v[-1] for v in seen[i].values()))
    print(f"{'script ms a tick':16}{'average':>9}{'median':>9}{'p95':>9}{'p99':>9}{'worst':>9}   average of each run")
    for folder, ticks, mean in zip(folders, seen, means):
        least = [min(v) for v in ticks.values()]
        print(f"{st.mean(least):25.3f}{st.median(least):9.3f}{quantile(least, .95):9.3f}{quantile(least, .99):9.3f}"
              f"{max(least):9.3f}   " + " ".join(f"{m:.3f}" for m in mean) + f"   {folder}")
    if args.what != "woods":
        return
    felled = {}
    for run in range(args.runs):
        for i in sorted(range(len(roots)), key=lambda i: (i + run) % len(roots)):
            factorio(roots[i], "--test-save", roots[i] / "saves" / "base.zip", "--test-ticks", 2000)
            text = (roots[i] / "factorio-current.log").read_text(encoding="utf8", errors="replace")
            for what, count, ms in re.findall(r"BENCHW\|(.*?)\|(\d+)\|.*?([\d.]+)ms", text):
                felled.setdefault((what, i), []).append(float(ms) * 1000 / int(count))
    print("\nmicroseconds for each tree, with what the game does for it: least and median of all rounds of 500")
    for (what, i), us in sorted(felled.items()):
        print(f"{what:16}{min(us):9.2f}{st.median(us):9.2f}   {folders[i]}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=["micro", "base", "compare", "woods"])
    parser.add_argument("folders", nargs="*", help="compare: the other mod folders")
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--only")
    parser.add_argument("--with-mod", action="store_true", help="micro: load Solarpunk too, to see what it adds to building")
    parser.add_argument("--scale", type=float, default=1, help="base: how many times the usual number of buildings")
    parser.add_argument("--first", type=int, default=600, help="base: the first tick measured, once things have settled")
    parser.add_argument("--ticks", type=int, default=1200)
    parser.add_argument("--by-handler", action="store_true", help="base: time each script and handler, with stand-in players")
    parser.add_argument("--inside", metavar="SCRIPT", help="base: time the functions inside one script, such as pets")
    parser.add_argument("--top", type=int, default=25)
    parser.add_argument("--mod", default=str(REPO / "solarpunk"), help="base: the mod folder to measure, such as another worktree's")
    parser.add_argument("--tag", default="", help="base: a name for that folder's profile, so it keeps its own save")
    parser.add_argument("--space-age", action="store_true")
    parser.add_argument("--fresh", action="store_true", help="base: build the base again")
    args = parser.parse_args()
    {"micro": micro, "base": base, "compare": compare, "woods": compare}[args.what](args)
