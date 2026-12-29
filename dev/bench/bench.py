"""Benchmarks for script time. See research/lua-performance.md.

  python dev/bench/bench.py micro              what single Lua and engine operations cost
  python dev/bench/bench.py micro --with-mod   the same with Solarpunk loaded
  python dev/bench/bench.py base               a large, busy base: script time a tick, without players
  python dev/bench/bench.py base --by-handler  which script and handler it goes to, with four stand-in players
  python dev/bench/bench.py base --newer --space-age  the same base with what came after 0.17 as well, and with --by-handler or --engine too
  python dev/bench/bench.py base --inside pets which functions of one script
  python dev/bench/bench.py base --engine      which part of the engine and which kind of entity it goes to
  python dev/bench/bench.py base --lines       which line of Lua and which function of the engine it goes to, without any timers:
                                               the game is sampled from outside (native.py), which slows it by a tenth or so
  python dev/bench/bench.py unit SCENE...      what one building costs: a scene of unit/control.lua, or the name of any building
  python dev/bench/bench.py unit SCENE --lines where the script time of that scene goes, with the largest of --counts
  python dev/bench/bench.py moments            what one blueprint, one building set down or many laid tiles cost, with and without us
  python dev/bench/bench.py crowd --counts 400 one more and one less of everything we make, among 400 of them
  python dev/bench/bench.py compare FOLDER...  this mod against other mod folders, on the same save
  python dev/bench/bench.py woods FOLDER...    the same where someone watches healthy woods with cars, trees are felled and many
                                               ponds are fully grown
  python dev/bench/bench.py start FOLDER...    the worst ticks of the map generator in the first half minute of new games, at a game's pace

Each run is a process of its own. Close other games first: another Factorio slows this one 2 to 3 times. A run that other
programs disturbed, such as a render in Blender, is thrown away and repeated; it waits while they are busy.
"""
import argparse, json, os, re, shutil, statistics as st, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import system
from system import FACTORIO

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
PROFILES = REPO / "dev" / "profiles"
BUSY = 3.0  # processor threads that other programs may use during a run, before it counts as disturbed


def junction(link, target):
    if link.exists() and link.resolve() != Path(target).resolve():  # left by a run of another folder
        system.drop_link(link)
    if not link.exists():
        system.make_link(link, target)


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
    (root / "config.ini").write_text(f"[path]\nread-data={system.READ_DATA}\nwrite-data={data}\n")
    return root


def factorio(root, *args):
    run = subprocess.run([FACTORIO, "-c", str(root / "config.ini"), "--disable-audio", *map(str, args)],
                         capture_output=True, text=True, errors="replace")
    if run.returncode:
        log = root / "factorio-current.log"
        sys.exit(f"Factorio failed ({run.returncode}):\n" + "\n".join(log.read_text(errors="replace").splitlines()[-15:]))
    return run.stdout


def full_check_lock():
    """The lock of dev/check.py, which keeps twelve threads busy: held for one run at a time, so that a check never waits long."""
    shared = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=REPO, stdout=subprocess.PIPE,
                            check=True, text=True).stdout.strip()
    lock = open(Path(shared) / "solarpunk-full-check.lock", "a+", encoding="utf8")
    while True:
        lock.seek(1 << 20)
        try: system.try_lock(lock)
        except OSError: time.sleep(2)
        else: return lock


def wait_for_quiet():
    """Waits until other programs leave the processor alone, for ten minutes at most."""
    told, until = False, time.monotonic() + 600
    while time.monotonic() < until:
        used, since = system.all_time(), time.monotonic()
        time.sleep(1)
        used = (system.all_time() - used) / (time.monotonic() - since)
        if used <= BUSY: return
        if not told: print(f"  waiting: other programs use {used:.1f} threads", flush=True)
        told = True


def measured(root, *args):
    """A benchmark whose times count: what it printed, once from a run that nothing disturbed."""
    for attempt in range(6):
        with full_check_lock():
            wait_for_quiet()
            used, before, since = system.all_time(), system.ended_time(), time.monotonic()
            run = subprocess.Popen([FACTORIO, "-c", str(root / "config.ini"), "--disable-audio", *map(str, args)],
                                   stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, errors="replace")
            output = run.communicate()[0]
            others = (system.all_time() - used - system.own_time(run, before)) / (time.monotonic() - since)
        if run.returncode:
            log = root / "factorio-current.log"
            sys.exit(f"Factorio failed ({run.returncode}):\n" + "\n".join(log.read_text(errors="replace").splitlines()[-15:]))
        if others <= BUSY: return output
        print(f"  thrown away: other programs used {others:.1f} threads during a run", flush=True)
    print("WARNING: the last six runs were all disturbed; these timings are not to be trusted.")
    return output


def table_of(output):
    """{column: {tick: milliseconds}} of --benchmark-verbose."""
    rows = [line.rstrip(",").split(",") for line in output.splitlines() if re.match(r"t(ick|\d+),", line)]
    ticks = [int(row[0][1:]) for row in rows[1:]]
    return {name: dict(zip(ticks, (float(row[at]) / 1e6 for row in rows[1:]))) for at, name in enumerate(rows[0]) if at}


def ticks_of(output, column="scriptUpdate"):
    """{tick: milliseconds} of one column of --benchmark-verbose."""
    return table_of(output)[column]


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
        out = measured(root, "--benchmark", save, "--benchmark-ticks", 700, "--benchmark-verbose", "scriptUpdate")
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


def shown(seen):
    """The engine's columns worth a line, the largest first. Some hold others: gameUpdate holds nearly all."""
    average = {name: st.mean(min(v) for v in ticks.values()) for name, ticks in seen.items() if ticks}
    return [name for name in sorted(average, key=average.get, reverse=True) if average[name] >= 0.0005]


def base(args):
    """Runs the busy base. The same save plays out the same way every time, so the least of a tick's times in several
    runs is the one with the least noise."""
    name = f"bench-base{'-sa' if args.space_age else ''}-{args.scale:g}" + (f"-p{args.players}" if args.players != 4 else "") + ("-newer" if args.newer else "") + (f"-{args.tag}" if args.tag else "")
    root = profile(name, {"solarpunk": Path(args.mod).resolve(), "solarpunk-bench-base": None}, args.space_age)
    copied(root, "solarpunk-bench-base", f"return {{scale = {args.scale}, players = {args.players}, newer = {str(args.newer).lower()}}}\n")
    save = root / "saves" / "base.zip"
    if args.fresh or not save.exists():
        factorio(root, "--create", save, "--map-gen-seed", 1)
        text = (root / "factorio-current.log").read_text(errors="replace")
        print("built:", ", ".join(re.findall(r"BENCHBASE solarpunk-(.*)", text)))
    last = args.first + args.ticks - 1
    if args.lines: return lines(args, root, save)
    extra = []
    if args.by_handler or args.inside:
        args.by_handler = True
        with_profile(root, f"return {{first = {args.first}, last = {last}, inside = {json.dumps(args.inside or '')}}}\n")
        extra = ["--instrument-mod", "solarpunk-bench-profile"] + (["--enable-unsafe-lua-debug-api"] if args.inside else [])
    columns = ["wholeUpdate", "scriptUpdate", "luaGarbageIncremental"]
    seen, handlers, garbage, inner, updated = {c: {} for c in columns}, {}, {}, {}, {}
    for _ in range(args.runs):
        out = measured(root, "--benchmark", save, "--benchmark-ticks", last + 10,
                       "--benchmark-verbose", "all" if args.engine else ",".join(columns), *extra)
        for column, ticks in table_of(out).items():
            if column == "timestamp": continue
            for tick, ms in ticks.items():
                if args.first <= tick <= last:
                    seen.setdefault(column, {}).setdefault(tick, []).append(ms)
        if args.by_handler:
            text = (root / "factorio-current.log").read_text(encoding="utf8", errors="replace")
            this = {}
            for file, ms in re.findall(r"BENCHU\|(.*?)\|.*?([\d.]+)ms", text):
                updated.setdefault(file, []).append(float(ms))
            for name, calls, ms in re.findall(r"BENCHI\|(.*?)\|(\d+)\|.*?([\d.]+)ms", text):
                inner.setdefault(name, (int(calls), []))[1].append(float(ms))
            for tick, file, what, kb, ms in re.findall(r"BENCHH\|(\d+)\|(.*?)\|(.*?)\|([-\d.]+)\|.*?([\d.]+)ms", text):
                key = (file, what, int(tick))
                garbage[file] = garbage.get(file, 0) + max(0, float(kb)) / args.runs
                this[key] = this.get(key, 0) + float(ms)
            for key, ms in this.items():
                handlers.setdefault(key, []).append(ms)
    if args.engine: columns = shown(seen)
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
    after = sorted(((min(ms), file) for file, ms in updated.items()), reverse=True)
    print(f"\nonce, on loading a save after the mod changed: {sum(ms for ms, _ in after):.1f} ms =",
          " + ".join(f"{ms:.1f} {file}" for ms, file in after[:12]))
    print("\nmemory taken, KB a second:", ", ".join(f"{file} {kb / n * 60:.0f}" for file, kb in
                                                 sorted(garbage.items(), key=lambda g: -g[1])[:8]))
    whole = {}
    for (file, what, tick), values in handlers.items():
        whole.setdefault(tick, []).append((min(values), f"{file}: {what}"))
    print("\nthe worst ticks, and what they were made of (ms)")
    for tick, parts in sorted(whole.items(), key=lambda t: -sum(p[0] for p in t[1]))[:8]:
        parts.sort(reverse=True)
        print(f"  {tick}: {sum(p[0] for p in parts):.2f} = " + " + ".join(f"{ms:.2f} {what}" for ms, what in parts[:4]))


def with_profile(root, config):
    """Adds the mod that times our scripts and stands in for players."""
    copied(root, "solarpunk-bench-profile", config)
    listed = json.loads((root / "mods" / "mod-list.json").read_text())
    listed["mods"].append({"name": "solarpunk-bench-profile", "enabled": True})
    (root / "mods" / "mod-list.json").write_text(json.dumps(listed))


def lines(args, root, save, players=True):
    """Samples the game's call stack and the running line of Lua, a thousand times a second."""
    import native
    if players: with_profile(root, "return {players_only = true, first = 0, last = 0}\n")
    taken, times = [], []
    for _ in range(args.runs):
        with full_check_lock():
            wait_for_quiet()
            said = root / "sampled.txt"  # a file, as nobody reads a pipe meanwhile, and a full one stops the game
            run = subprocess.Popen([FACTORIO, "-c", str(root / "config.ini"), "--disable-audio", "--benchmark", str(save),
                                    "--benchmark-ticks", str(args.first + args.ticks), *(["--instrument-mod", "solarpunk-bench-profile"] if players else [])],
                                   stdout=said.open("w"), stderr=subprocess.DEVNULL)
            samples = native.Samples(run, wait=1.0)
            lua, seen = native.LuaStates(samples), [0]
            def after(registers, stack, found):
                seen[0] += 1
                if seen[0] % (50 if found else 3) == 0: lua.find(stack)
            samples.take(extra=lua, after=after)
            run.wait()
            times.append(float(re.search(r"avg: ([\d.]+) ms", said.read_text(errors="replace"))[1]))
        stacks = samples.stacks()
        called = {one for _, _, found in samples.taken for calls in found or [] for one in calls if isinstance(one, int)}
        name = native.names(FACTORIO, samples.base, {one for stack in stacks for one in stack} | {one + 1 for one in called})
        for stack, (_, _, found) in zip(stacks, samples.taken):
            stack = [name[one] for one in stack]
            if "Map::runUpdateTick" not in stack: continue
            calls = [call for one in found or [] for call in one if not isinstance(call, int) and "__solarpunk__" in call[0]]
            taken.append((stack, calls))
    if args.save_samples: Path(args.save_samples).write_text(json.dumps(taken))
    each = st.mean(times) * 1000 / len(taken)
    print(f"{len(taken)} samples, {st.mean(times) * 1000:.0f} us a tick while sampled; one sample is {each:.2f} us a tick")
    source = {}
    def text(file, line):
        if file not in source:
            source[file] = (Path(args.mod) / "scripts" / file).read_text(encoding="utf8").splitlines()
        return source[file][line - 1].strip()[:100]
    def cleaning(stack): return any(one.startswith("luaC_") for one in stack)
    files, functions, rows, below, engine = ({} for _ in range(5))
    def add(table, key): table[key] = table.get(key, 0) + 1
    script = [(stack, calls) for stack, calls in taken if "luaV_execute" in stack]
    for stack, calls in script:
        if not calls: continue
        file, line, first = calls[0]
        file = file.rsplit("/", 1)[-1]
        add(files, file), add(functions, (file, first)), add(rows, (file, line))
        what = "clearing memory" if cleaning(stack) else "number to text" if "TrioFormat" in stack else next(
            (one for one in stack if one.startswith(("Lua", "Entity", "Surface")) and not any(
                part in one for part in ("Helper", "Binder", "GameScript"))), stack[0])
        add(below.setdefault((file, line), {}), what[:60])
    for stack, calls in taken:
        if "luaV_execute" in stack or cleaning(stack): continue
        for one in set(stack): add(engine, one)
    share = len(script) / len(taken)
    print(f"scripts {share:.0%}, clearing memory {sum(cleaning(stack) for stack, _ in taken) / len(taken):.0%}, of which "
          f"{sum(cleaning(stack) for stack, _ in script) / len(taken):.0%} inside scripts")
    def top(table, count): return sorted(table.items(), key=lambda row: -row[1])[:count]
    print("\nus a tick, by script: " + ", ".join(f"{file[:-4]} {n * each:.1f}" for file, n in top(files, 30)))
    print("\nus a tick, by function")
    for (file, line), n in top(functions, args.top): print(f"{n * each:7.1f}  {file}:{line}  {text(file, line)}")
    print("\nus a tick, by line, and what the game did for it")
    for (file, line), n in top(rows, args.top * 2):
        print(f"{n * each:7.1f}  {file}:{line}  {text(file, line)}  <- " + ", ".join(
            f"{what} {k * each:.1f}" for what, k in top(below[file, line], 3)))
    print("\nus a tick, in the engine, with all that each function calls")
    for one, n in top(engine, args.top * 2): print(f"{n * each:7.1f}  {one[:120]}")


def unit(args):
    """One building at a time: maps with none of it and with many, alike in all else."""
    counts = [int(n) for n in args.counts.split(",")]
    jobs = []
    for scene in args.folders:
        for count in counts[-1:] if args.lines else [0] + counts:
            mods = {"solarpunk-bench-unit": None} if args.without else {"solarpunk": Path(args.mod).resolve(), "solarpunk-bench-unit": None}
            root = profile(f"bench-unit-{scene}-{count}" + ("-without" if args.without else ""), mods, args.space_age)
            copied(root, "solarpunk-bench-unit", f'return {{scene = "{scene}", count = {count}, most = {max(counts)}}}\n')
            jobs.append((scene, count, root))
    def build(job):
        factorio(job[2], "--create", job[2] / "saves" / "unit.zip", "--map-gen-seed", 1)
        return (job[2] / "factorio-current.log").read_text(errors="replace")
    with ThreadPoolExecutor(3) as pool: logs = list(pool.map(build, jobs))
    if args.lines:
        for scene, count, root in jobs:
            print(f"\n{scene}, {count}")
            lines(args, root, root / "saves" / "unit.zip", players=False)
        return
    seen = [{} for _ in jobs]
    for _ in range(args.runs):  # in turns, so that a slow moment hits all alike
        for i, (scene, count, root) in enumerate(jobs):
            table = table_of(measured(root, "--benchmark", root / "saves" / "unit.zip", "--benchmark-ticks", args.first + args.ticks,
                                      "--benchmark-verbose", "all"))
            for column, ticks in table.items():
                if column == "timestamp": continue
                for tick, ms in ticks.items():
                    if tick >= args.first: seen[i].setdefault(column, {}).setdefault(tick, []).append(ms)
    def least(i, column): return [min(v) for v in seen[i][column].values()]
    print(f"{'us a tick':28}{'whole':>9}{'script':>9}{'worst':>9}   more than with none, us for each 1,000: whole, script; the largest parts")
    for i, (scene, count, root) in enumerate(jobs):
        if not count: none = i
        whole, script = st.mean(least(i, "wholeUpdate")), st.mean(least(i, "scriptUpdate"))
        line = f"{(scene + ' ' if not count else '') + str(count):>28}{whole * 1000:9.1f}{script * 1000:9.1f}{max(least(i, 'scriptUpdate')) * 1000:9.0f}"
        made = re.search(r"BENCHUNIT (\d+)", logs[i])
        if count:
            each = 1e6 / count
            more = {name: (st.mean(least(i, name)) - st.mean(least(none, name))) * each for name in seen[i]}
            parts = sorted((n for n in more if n not in ("wholeUpdate", "gameUpdate", "scriptUpdate")), key=lambda n: -more[n])[:5]
            line += f"   {more['wholeUpdate']:8.1f}{more['scriptUpdate']:8.1f}  " + ", ".join(f"{n} {more[n]:.1f}" for n in parts if more[n] >= 0.5)
            if made and int(made[1]) != count: line += f"  ONLY {made[1]} BUILT"
        print(line)
        log = (root / "factorio-current.log").read_text(errors="replace")
        if count == counts[0]:
            print(" " * 31 + "updated by the game: " + ", ".join(f"{name} {active} of {total}" for name, total, _, active in
                                                                re.findall(r"BENCHCENSUS\|(.*?)\|(\d+)\|(\d+)\|(\d+)", logs[i]) if active != "0"))
            print(" " * 31 + "at tick 599: " + ", ".join(f"{n} {status}" for status, n in re.findall(r"BENCHSTATUS\|(.*?)\|(\d+)", log)))


def moments(args):
    """Things that happen once: the least of all rounds and runs, with Solarpunk and without."""
    found, later, proof = {}, {}, {}
    roots = {True: profile("bench-moments", {"solarpunk": Path(args.mod).resolve(), "solarpunk-bench-moments": HERE / "moments"}, args.space_age),
             False: profile("bench-moments-without", {"solarpunk-bench-moments": HERE / "moments"}, args.space_age)}
    with ThreadPoolExecutor(2) as pool:
        list(pool.map(lambda root: factorio(root, "--create", root / "saves" / "moments.zip", "--map-gen-seed", 1), roots.values()))
    for _ in range(args.runs):
        for ours, root in roots.items():
            # The whole tick: what robots and projectiles tell our scripts is no part of scriptUpdate.
            whole = ticks_of(measured(root, "--benchmark", root / "saves" / "moments.zip", "--benchmark-ticks", 6610,
                                      "--benchmark-verbose", "wholeUpdate"), "wholeUpdate")
            text = (root / "factorio-current.log").read_text(encoding="utf8", errors="replace")
            for name, count, ms in re.findall(r"MOMENT\|(.*?)\|(\d+)\|.*?([\d.]+)ms", text):
                found.setdefault((name, int(count)), {}).setdefault(ours, []).append(float(ms))
            for name, count, first, last in re.findall(r"WATCH\|(.*?)\|(\d+)\|(\d+)\|(\d+)", text):
                ticks = [whole.get(t, 0) for t in range(int(first), int(last) + 1)]
                later.setdefault((name, int(count)), {}).setdefault(ours, []).append(ticks)
            for name, what in re.findall(r"PROOF\|(.*?)\|(.*)", text): proof[name, ours] = what
    print(f"{'ms for all of them, least and median':44}{'how many':>9}{'with us':>16}{'without':>16}{'us each, ours':>15}")
    for (name, count), by in found.items():
        both = [f"{min(by[o]):8.2f}{st.median(by[o]):8.2f}" if o in by else " " * 16 for o in (True, False)]
        least = min(by.get(True, [0])) - min(by.get(False, [0]))
        print(f"{name:44}{count:9}{both[0]}{both[1]}{least * 1000 / count:15.1f}")
    print(f"\n{'whole ticks in ms, beyond quiet ones':44}{'how many':>9}{'with us':>9}{'without':>9}{'us each, ours':>15}{'worst tick':>12}{'without':>9}   how it ended")
    least = {key: {ours: [min(tick) for tick in zip(*runs)] for ours, runs in by.items()} for key, by in later.items()}
    idle = {ours: st.mean(ticks) for ours, ticks in least["nothing", 1].items()}
    for (name, count), by in least.items():
        more = {ours: sum(ticks) - idle[ours] * len(ticks) for ours, ticks in by.items()}
        print(f"{name:44}{count:9}{more[True]:9.2f}{more[False]:9.2f}{(more[True] - more[False]) * 1000 / count:15.1f}"
              f"{max(by[True]):12.2f}{max(by[False]):9.2f}   {proof.get((name, True), '')}")


def crowd(args):
    """One more and one less of everything we make, where many stand already: whole ticks beyond the quiet ones next to them."""
    count = int(args.counts.split(",")[0])
    root = profile("bench-crowd" + (f"-{args.tag}" if args.tag else ""), {"solarpunk": Path(args.mod).resolve(), "solarpunk-bench-crowd": None}, args.space_age)
    copied(root, "solarpunk-bench-crowd", f"return {{count = {count}, only = {json.dumps(args.only or '')}}}\n")
    save = root / "saves" / "crowd.zip"
    factorio(root, "--create", save, "--map-gen-seed", 1)
    kinds, each = map(int, re.search(r"CROWDKINDS\|(\d+)\|(\d+)", (root / "factorio-current.log").read_text(errors="replace")).groups())
    least, said = {}, {}
    for _ in range(args.runs):
        out = measured(root, "--benchmark", save, "--benchmark-ticks", 80 + kinds * each * 2, "--benchmark-verbose", "wholeUpdate")
        for tick, ms in ticks_of(out, "wholeUpdate").items(): least[tick] = min(ms, least.get(tick, 1e9))
        text = (root / "factorio-current.log").read_text(encoding="utf8", errors="replace")
        for name, how, what, n, tick in re.findall(r"CROWD\|(.*?)\|(.*?)\|(.*?)\|(\d+)\|(\d+)", text): said[name, how, what] = int(n), int(tick)
    def cost(key):  # the game may tell our scripts in the next tick
        n, tick = said.get(key, (0, 0))
        return n, sum(least[t] for t in (tick, tick + 1)) - 2 * st.median(least[t] for t in range(tick - 5, tick)) if n else 0
    whats = ("build all", "one more", "one less", "all gone")
    rows = {name: [(cost((name, "told", what)), cost((name, "silent", what))) for what in whats] for name, _, _ in said}
    print(f"{'ms: with our scripts told, and without':44}" + "".join(f"{what:>18}" for what in whats) + f"{'how many':>10}")
    for name, row in sorted(rows.items(), key=lambda r: -max(t[1] - q[1] for t, q in r[1])):
        print(f"{name:44}" + "".join(f"{told[1]:10.2f}{quiet[1]:8.2f}" for told, quiet in row) + f"{row[0][0][0]:10}")


def start(args):
    """The first 2,000 ticks of new games, at the pace of a game: the main thread's time in the map generator. Our
    scripts ask the game for land then (scripts/abandoned-workshops.lua), and it makes all that is asked for at once.
    A benchmark has no players, so it leaves out that an abandoned place is built faster when somebody's map is near."""
    folders = [Path(args.mod).resolve()] + [Path(folder).resolve() for folder in args.folders]
    print("ms in the map generator, new game\n" f"{'seed':>8}{'worst':>7}{'ticks > 5':>10}{'sum':>7}{'tick pad':>10}   "
          f"{'the largest ticks':44}   mod")
    for seed in args.seeds.split(","):
        for i, folder in enumerate(folders):
            root = profile(f"bench-start-{i}", {"solarpunk": folder, "solarpunk-bench-pace": None}, args.space_age)
            copied(root, "solarpunk-bench-pace", f"return {{pad = {args.pad}}}\n")
            save = root / "saves" / "start.zip"
            save.unlink(missing_ok=True)
            factorio(root, "--create", save, "--map-gen-seed", seed)
            seen = {}
            for _ in range(args.runs):
                table = table_of(measured(root, "--benchmark", save, "--benchmark-ticks", 2000, "--benchmark-verbose",
                                          "scriptUpdate,mapGenerator"))
                for column, ticks in table.items():
                    if column == "timestamp": continue
                    for tick, ms in ticks.items():
                        if tick >= 2: seen.setdefault(column, {}).setdefault(tick, []).append(ms)
            made = {tick: min(v) for tick, v in seen["mapGenerator"].items()}
            pad = st.median(min(v) for v in seen["scriptUpdate"].values())
            worst = sorted(made.items(), key=lambda t: -t[1])[:4]
            print(f"{seed:>8}{max(made.values()):7.1f}{sum(v > 5 for v in made.values()):10}{sum(made.values()):7.0f}{pad:10.1f}   "
                  f"{', '.join(f'{t}: {ms:.1f}' for t, ms in worst):44}   {folder}", flush=True)


def compare(args):
    """Other mod folders against this one: the same save for all, taking turns so that a slow moment hits them alike."""
    scene = f"solarpunk-bench-{'woods' if args.what == 'woods' else 'base'}"
    config = f"return {{scale = {args.scale}}}\n"
    folders = [REPO / "solarpunk"] + [Path(folder).resolve() for folder in args.folders]
    roots = [profile(f"bench-{args.what}-{i}", {scene: None}) for i in range(len(folders))]
    for root, folder in zip(roots, folders):
        link = root / "mods" / "solarpunk"
        if link.exists():
            system.drop_link(link)
        profile(root.name, {"solarpunk": folder, scene: None})
        copied(root, scene, config)
    save = roots[0] / "saves" / "base.zip"
    factorio(roots[0], "--create", save, "--map-gen-seed", 1)
    for root in roots[1:]:
        shutil.copy(save, root / "saves")
    window = range(args.first, args.first + args.ticks)
    seen, means = [{} for _ in roots], [[] for _ in roots]
    for run in range(args.runs):
        for i in sorted(range(len(roots)), key=lambda i: (i + run) % len(roots)):
            ticks = ticks_of(measured(roots[i], "--benchmark", roots[i] / "saves" / "base.zip", "--benchmark-ticks",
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
    parser.add_argument("what", choices=["micro", "base", "unit", "moments", "crowd", "compare", "woods", "start"])
    parser.add_argument("folders", nargs="*", help="compare, start: the other mod folders; unit: the scenes")
    parser.add_argument("--seeds", default="1,3,5", help="start: map seeds")
    parser.add_argument("--pad", type=int, default=1_100_000, help="start: steps of the loop that fills each tick")
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--only", help="micro, crowd: just what has this in its name")
    parser.add_argument("--with-mod", action="store_true", help="micro: load Solarpunk too, to see what it adds to building")
    parser.add_argument("--scale", type=float, default=1, help="base: how many times the usual number of buildings")
    parser.add_argument("--first", type=int, default=600, help="base: the first tick measured, once things have settled")
    parser.add_argument("--ticks", type=int, default=1200)
    parser.add_argument("--by-handler", action="store_true", help="base: time each script and handler, with stand-in players")
    parser.add_argument("--inside", metavar="SCRIPT", help="base: time the functions inside one script, such as pets")
    parser.add_argument("--lines", action="store_true", help="base: sample which line and which engine function is running")
    parser.add_argument("--save-samples", metavar="FILE", help="--lines: keep the samples, for questions of your own")
    parser.add_argument("--engine", action="store_true", help="base: every part of the engine and every kind of entity too")
    parser.add_argument("--counts", default="1000", help="unit: how many copies, such as 1000,3000")
    parser.add_argument("--without", action="store_true", help="unit: without Solarpunk, for a scene of the game's own things")
    parser.add_argument("--top", type=int, default=25)
    parser.add_argument("--mod", default=str(REPO / "solarpunk"), help="base: the mod folder to measure, such as another worktree's")
    parser.add_argument("--tag", default="", help="base: a name for that folder's profile, so it keeps its own save")
    parser.add_argument("--space-age", action="store_true")
    parser.add_argument("--players", type=int, default=4, help="base: how many stand-in players walk about")
    parser.add_argument("--newer", action="store_true", help="base: what came after 0.17 as well")
    parser.add_argument("--fresh", action="store_true", help="base: build the base again")
    args = parser.parse_args()
    {"micro": micro, "base": base, "unit": unit, "moments": moments, "crowd": crowd, "compare": compare, "woods": compare,
     "start": start}[args.what](args)
