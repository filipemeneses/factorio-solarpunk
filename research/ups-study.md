# Where the mod's UPS goes, and how to measure the rest

Written on 25 December 2026 for version 0.17.0 and Factorio 2.1.28. It builds on [lua-performance.md](lua-performance.md) and [mod-optimizations.md](mod-optimizations.md), and does not repeat them.

**No benchmark was run for this study**, as asked. The code of the mod is unchanged. Every number says where it comes from:

- **Measured before**: from the two earlier studies, on an i7-8700, with the mod as it was just before 0.0.29.
- **Read**: seen in the code or in the game's own files.
- **Estimated**: worked out from the two above. It may be wrong by a factor of two or more.

## 1. Verdict

**The average is already low. A large gain in UPS is only likely in very large bases, or in parts nobody has measured.**

- The large test base takes 830 µs a tick with everything in it, against 102 µs for an empty map (measured before). So all of the mod, with its rails and trains, is about 0.73 ms. In a game that is already at its limit, removing *everything* would give back less than 3 UPS (calculated).
- The fixes below would save an estimated 0.1 ms in that base. That is less than half a UPS. With five times as many trains and machines it could be nearly 2 UPS.
- **The clearer gain is in stutter.** Some work grows with the number of buildings and still falls in one tick. With thousands of solar furnaces or trackers, a single tick may take several milliseconds.
- **About 230 µs a tick is unexplained.** It is spent in the engine, not in our scripts, and it is larger than any one script. Look there first.
- The scripts have grown by about 2,700 lines since 0.0.29, and several features were never in the test base.

So: measure first (part 5), then fix the spikes, then the trains.

## 2. What is known, and what is not

Large base: 1,000 wind lamp posts, 300 turbines, 500 trackers, 300 solar furnaces and kilns, 360 planter boxes, 30 trains with 60 solar locomotives, 120 charging posts, 16 restoration ports.

| Part of the tick | µs | From |
|---|---|---|
| Whole game | 830 | Measured before |
| All our scripts | 470 | Measured before |
| of that, restoration ports | 127 | Measured before |
| of that, solar locomotives and charging posts | 99 | Measured before |
| An empty map | 102 | Measured before, on another map |
| Power interfaces of posts, turbines and trackers | about 26 | Measured before |
| **Left over** | **about 230** | Subtraction |

The rows come from different runs, so the last line is rough.

What may be in the left-over part. All of these are guesses until part 5 is done:

- The 30 moving trains themselves. They cost the same with vanilla locomotives.
- Crafting machines. Collectors, sprinklers, ports, groves, furnaces, kilns and digesters may all be updated every tick.
- The hidden water tank of each planter box. A box that touches no other box or collector is a fluid system of its own.
- Electric networks. A Factorio developer says many separate networks are slow and one large one is fast. **A wind lamp post that is not wired to anything is a network of its own**, with a generator in it. Along a road there can be hundreds. The test base never had this case.

### Not covered by the test base

| Gap | Why it matters |
|---|---|
| Solar furnaces switching at dusk and dawn | By calculation at about ticks 4,190 and 10,810. The base is measured from 600 to 1,800 |
| The ports' count of restored land | Every 1,800 ticks. The first falls before tick 600, the next after about 1,800 |
| Night, dawn, and the petals opening | Same window |
| Space Age, several planets, other mods' ground | Never measured |
| Sprinklers, hot springs, warm engines, biogas generators, canopies, topiaries, weather vanes, hedges, garden clutter, sun boilers | Not in the base |
| Digesters that work | They are placed empty |
| Low battery stops, and researched electric traction | The base has neither |
| Ports at rest | In a long game nearly every port ends like this |
| **The mod in a big vanilla base with little of it built** | Probably the most common case of all |

## 3. What grows with what

| Cost | Grows with | Average for each | Worst tick |
|---|---|---|---|
| Solar locomotives | Every locomotive, parked or not, and its posts | 1.65 µs a tick (measured before: 99 / 60) | Spread over 10 ticks |
| Restoration ports | Every working port and its drones | 7.9 µs a tick (measured before: 127 / 16) | Land count: 0.5 to 1 ms (project notes from 0.12.0) |
| Posts, turbines, trackers | Each one, in the engine | 0.02 µs a tick (measured before) | |
| Trackers at dusk and dawn | All trackers of a surface | Small | A list of them all, built in one tick, once a second |
| Solar furnaces | All furnaces of a surface | About nothing on Nauvis | **All of them in one tick**, twice a day |
| Digesters, collectors | Up to 50 at a time | Small | 0.56 and 0.25 ms (measured before) |
| Gardens | One 16x16 plot at a time | 35 to 45 µs a tick in all | 0.72 ms (measured before) |
| Planter boxes, land, trees | Nothing: a fixed number of looks | Small | Bounded |
| Pets, birds, insects, frogs | Players | About 100 µs for four players (measured before) | Bounded |
| Fences, hedges, signposts, benches, brushes | Nothing: they only react to events | None | |

## 4. Fixes, ranked

Ranked by what they are likely to give for the work and risk. File names are in `solarpunk/scripts/`.

| | Fix | Helps | Expected | Effort | Risk |
|---|---|---|---|---|---|
| 1 | Spread the furnace switch over a second or two | Stutter | Estimated 1 to 3 ms less in one tick for every 1,000 furnaces, at 1 to 3 µs for two writes | Small | Low |
| 2 | Visit locomotives and posts less often, and keep the traction level | Average | Estimated -40 to -50 µs in the large base, more with more trains | Medium | Medium |
| 3 | Wind posts and trackers as hidden solar panels | Average and stutter | Measured before: -4 to -5% of the tick; trackers' 99% line 0.37 to 0.03 ms | Medium | Medium |
| 4 | Count the ports' land in strips | Stutter | Estimated 0.5 to 1 ms less in one tick | Small | Low |
| 5 | Digesters and collectors take turns by share | Stutter | Estimated 0.2 to 0.4 ms less in one tick | Very small | Low |
| 6 | Read a garden plot in two halves, or half as often | Stutter | Half as often was measured before at about -2% of the tick | Small | Low |
| 7 | Leave train events early if no solar locomotive exists | Average, in big vanilla railways | Unknown, probably a few µs | One line | Very low |

### 1. Solar furnaces: `solar-furnace.lua`

Read:

- When the sun comes or goes, the handler writes every furnace of the surface in the same tick (lines 153 to 168).
- `apply` (32 to 39) writes `disabled_by_script` and `custom_status` each time, without asking whether they changed.
- Where the sun is weaker than on Nauvis, a fifth of the furnaces is written every second by day, all in one tick.

Fix: put the furnaces in a queue and work through it in one to two seconds. Remember what each was told last, and write only what differs. On planets with a weak sun, the fifth that is due can be spread over the 60 ticks of its second.

Players would see the furnaces go dark one after another instead of all at once, which may even look better.

**Settles it:** scene "furnaces" in part 5. If 1,000 furnaces take less than 0.5 ms, leave it.

### 2. Solar locomotives: `solar-locomotive.lua`, `solar-recharge.lua`

Read:

- `update_locomotives` (618 to 650) visits every locomotive every 10 ticks, also one parked with a full battery.
- In every tick it works out the sun again, with about eight reads from the surface. It also looks up the traction level again, with one joined name and one technology lookup for each researched level (92 to 99). The test base has researched nothing, so **the measured 99 µs leave this out**.
- `update_posts` (652 to 666) checks and charges for every plugged train every 10 ticks, also when it is full. For a train on a low battery stop, `recharge.charged` (150 to 167) also reads the schedule each time.

Fix, in steps that can each be measured alone:

1. Keep sun and traction level for 60 ticks, in `storage`. Research can clear the level at once.
2. Visit a parked, full locomotive every 60 ticks. Any change of the train's state brings it back.
3. Visit a train on its way every 30 ticks, and give it the sun of the time that passed.
4. Look at a full train at a post every 60 ticks.

Watch out for:

- **Braking energy.** It follows the speed lost between two visits, so longer gaps give nearly the same. But a train that brakes *and* stops between two visits is no longer in a braking state, and would lose that energy. It needs one visit when the state changes.
- **The post's buffer.** It holds 200 kJ, which is 12 ticks at 1 MW. Charging itself can't be visited less often without a larger buffer in `prototypes/base/charging-post.lua`.
- Trains must still crawl home on a flat battery.

**Settles it:** `--inside solar-locomotive`, then `--scale 3`. The tests for locomotives, energy and charging must pass unchanged.

### 3. Wind posts and trackers as panels: `wind-pole.lua`, `sunflower-tracker.lua`

This is variant A of [mod-optimizations.md](mod-optimizations.md), where it was built and measured but not chosen. Its cautions still hold: old saves must swap hidden parts, the power is drawn together with solar panels, and the power window lists trackers under up to 16 names.

New since then:

- **The sun lily already works this way** (hidden panel and hidden pole, no script), so there is a pattern to follow.
- The tracker's list is built with `queue[#queue + 1]` over all trackers (324 to 326). Past 1,024 entries `#` is slow: 478 ns at 5,000 (measured before). For 5,000 trackers that alone is an estimated 1 to 2.5 ms, once a second for 40% of the day.
- A player reported panels giving the wrong power on planets in 2.1.11. The report was still open when read, and a developer could not reproduce it. Check the power on every planet before trusting this.

If the change is too large, two small ones get most of the spike and some of the average:

- Count the entries in a local instead of asking `#queue`. Two lines.
- Write the wind every 3 seconds instead of every second (`ROUND` 18). By calculation the wind then moves by at most 4.5% of full strength between two writes, and 1.7% on average. Now it is 1.5% and 0.6%.

**Settles it:** scenes "trackers" and "lone posts".

### 4. Restoration ports: `restoration-port.lua`

Read:

- `land_progress` (838 to 850) counts 12,100 tiles up to three times in one tick, every 30 seconds for each working port. Alien Biomes makes the lists of names longer. Whether that matters is unknown.
- The handler for every tick (1280 to 1295) walks all drones, guests and ports to pick those whose turn it is.
- With Space Age, `has_room` (812) walks all drones of all ports each time a port wants to replace trees.

Fix: count the land in 11 strips of 10 rows, one at each visit, and show the sum when it is done. A percentage that is two seconds old hurts nobody.

A port costs more on average than anything else we have, and the earlier numbers do not say why. Run `--inside restoration-port` before changing more.

A port at rest looks cheap: an estimated 0.2 to 0.3 µs a tick. Not worth a list of its own unless the scene "ports at rest" says otherwise.

### 5. Digesters and collectors: `biogas-digester.lua`, `rainwater-collector.lua`

Both look at up to 50 machines in one tick (lines 147 to 150 and 123 to 126). With fewer than 50, they look at *all* of them every time. `queue.share` spreads a round evenly and is used everywhere else.

What the collector's loop does is only for the eye, so it could also skip machines nobody sees, with `in-view.lua`. The digester's loop also handles spoiled items, which must go on.

### 6. Gardens: `garden-growth.lua`

One visit reads 324 tiles (127 to 142), which is an estimated 130 µs, plus the growing. Nothing here grows with the base. Do it last, if at all.

### 7. Train events: `solar-locomotive.lua`

`train_changed_state` (678 to 692) walks the locomotives of *every* train in the game, also when no solar locomotive was ever built. One check at the top ends it.

### Not worth doing

- **Turbines as panels**, handlers switched off when idle, filters on build events, more locals: turned down before, with numbers.
- **`LuaNotificationQueue` instead of `.valid`.** New in 2.1, and neat. But `.valid` costs 149 ns, so the most it could save is a few µs.
- **Fewer planter box visits.** Already limited to 4 boxes every 2 ticks.
- **Rewriting pets, birds or insects.** They cost per player, not per building.

## 5. Profiling plan

### Tools

| Tool | Answers | State |
|---|---|---|
| **`dev/bench/bench.py`** | Which script, handler and function; new against old | Ours. Reads only 3 of the game's columns |
| **`--benchmark-verbose all`** | Which part of the *engine*, and since 2.1.8 **which kind of entity** | In the game. We don't use it yet. **The most useful step** |
| **Native debug adapter (`--dap`)** | Which line of Lua, as a flame graph | New in 2.1, in the game. Writes a profile file to `script-output` |
| [FMTK](https://github.com/justarandomgeek/vscode-factoriomod-debug) 2.1 | The same, from VS Code, with "Start Profile" and "Stop Profile" | Uses the game's own adapter since 2.1.2 |
| **Native sampling with `factorio.pdb`** | Which function *inside* the game | The symbols ship in `bin/x64`. Players have used Very Sleepy and Visual Studio this way. Windows' own recorder, `wpr`, is on this computer; the viewer is not |
| [BELT](https://github.com/florishafkenscheid/BELT) 4.4 | Many saves in one go, as a check on our own tool | Free. Comparing two mod folders is not documented |
| F4: `show-time-usage`, `show-entity-time-usage` | A first look in a real save | In the game |

Not useful: the old Lua Profiler mod (made for 0.17 and 0.18), and Tracy (no trace of it in the game).

### Rules

Those of [lua-performance.md](lua-performance.md), and:

- **Don't add up the engine's columns.** By their names, some contain others: `electricHeatFluidCircuitUpdate` and `electricNetworkUpdate`, for example.
- Look at the average, the 99% line and the worst tick. Players feel the last two.
- Write down the game version, the mod's commit and the computer with every result.
- A profiler that times each line or entity slows the game. Use it to find *where*, and a plain run to say *how much*.

### Step 1. What works today

Nothing to build. **None of these has been run.**

From dusk through the night past dawn. At the measured speed each run takes about 12 seconds, plus loading:

```powershell
python dev/bench/bench.py base --fresh --first 600 --ticks 14000
```

The furnace switch at dusk, and which handlers run then:

```powershell
python dev/bench/bench.py base --first 4000 --ticks 400 --by-handler
```

Inside the two largest scripts:

```powershell
python dev/bench/bench.py base --inside solar-locomotive
```

```powershell
python dev/bench/bench.py base --inside restoration-port
```

What grows, and what Space Age adds:

```powershell
python dev/bench/bench.py base --scale 3
```

```powershell
python dev/bench/bench.py base --space-age --fresh
```

Keep `--by-handler` to short stretches: it keeps a timer for every call until the end.

### Step 2. Teach `bench.py` three things

1. **`base --engine`**: run with `--benchmark-verbose all`, and list every engine column and every kind of entity by time. This explains the 230 µs.
2. **`unit NAME`**: the cost of one building. An empty map against the same map with 1,000 and 3,000 copies. It gives µs for each 1,000, for the whole tick, for scripts and for entities. If 3,000 don't cost three times as much as 1,000, something grows faster than it should.
3. **`census`**: how many of our entities the engine updates, from `LuaEntity.is_updatable` and `active`. It shows at once which hidden parts are for free.

### Step 3. Scenes to add

| Scene | Built of | Question |
|---|---|---|
| Furnaces | 1,000 and 3,000 solar furnaces, ticks 4,000 to 4,400 | How long is the tick of the switch? |
| Trackers | 2,000 and 5,000, spaced and packed, at dusk | How long is the tick that builds the list? |
| Trains | 300 locomotives: a third driving, a third charging, a third parked full. Traction researched | What does each state cost? |
| Lone posts | 1,000 wind lamp posts wired together, and 1,000 not wired | Do single networks cost more? |
| Lone boxes | 1,000 planter boxes apart, and 1,000 in rows with collectors | The same for water |
| Machines | Collectors, sprinklers, digesters: working, full and starved | Do they sleep when they have nothing to do? |
| Ports | 50 at work past tick 3,600, and 50 at rest | The land count, and the cost of a finished port |
| Planets | Space Age, each building on the planets where it stands | Furnaces with a weak sun; many surfaces |
| **A vanilla megabase** | A large save, with the mod and without it | What does the mod cost someone who has hardly built any of it? |

For the last one, players share large saves on [Factorio Bench](https://factoriobench.com). One of your own old saves would do as well.

### Step 4. Only if step 2 leaves a question

- **Lua**: record a flame graph with FMTK in a save of the scene in question.
- **Engine**: record the benchmark with `wpr` or Very Sleepy and the game's symbols. Good for one question, such as "what does it do with 1,000 lone posts?".

### Step 5. Keep it that way

`dev/check.py` has no speed check. Before each release, compare with the last one. The limits already agreed on stay: more than 10% in the average or 20% in the 99% line deserves a look. New scenes make sure that a new feature is in the base at all.

### When to fix something

Suggested limits, to change as you like. Fix it if it takes:

- more than 2% of the whole tick in the large base, or
- more than 1 ms in one tick, at a number of buildings that a real base may have.

Otherwise leave it, and write down that it was measured.

## 6. Suggested order

1. Run step 1 as it is.
2. Build `--engine` and `unit`, and find the 230 µs. **The ranking in part 4 may change after this.**
3. Fix the furnace switch, the land count, and digesters and collectors. They are small and safe.
4. Fix the locomotives, one step at a time, with a measurement after each.
5. Decide on the hidden panels, with the results of "trackers" and "lone posts" on the table.

One branch for each fix, with a `compare` against `main`.

## 7. Limits of this study

- Nothing was run, so no claim about speed is newer than 23 December 2026.
- All scripts that do regular work were read. Of the prototypes, a few passive ones were only searched for settings that cost time.
- Costs for each building were taken as even. The first few trains or ports may cost more than the next ones.
- How the engine treats sleeping machines and single networks is from the wiki and from developers' posts, some of them from before 2.0.
- One computer. A server or a laptop may give another ranking.

## Sources

- Game files, 2.1.28: `doc-html/runtime-api.json` (`LuaDebugAdapter`, `LuaNotificationQueue`, `is_updatable`), `data/changelog.txt` (entity timings in 2.1.8), texts in `factorio.exe`
- [Command line parameters](https://wiki.factorio.com/Command_line_parameters), [debug mode](https://wiki.factorio.com/Debug_mode) and [diagnosing performance issues](https://wiki.factorio.com/Tutorial:Diagnosing_performance_issues) on the wiki
- [Instrument mode](https://lua-api.factorio.com/latest/auxiliary/instrument.html) and [LuaProfiler](https://lua-api.factorio.com/latest/classes/LuaProfiler.html)
- [FMTK changelog](https://github.com/justarandomgeek/vscode-factoriomod-debug/blob/current/CHANGELOG.md)
- [BELT 4.4](https://docs.rs/crate/belt/latest) and the [3.8 readme](https://docs.rs/crate/belt/3.8.0/source/README.md)
- Developers: [separate electric networks](https://forums.factorio.com/viewtopic.php?p=431255), [poles in 2.0](https://forums.factorio.com/viewtopic.php?p=594498), [what a panel gives with its own property](https://forums.factorio.com/viewtopic.php?p=675089)
- [Report on panels on planets, 2.1.11](https://forums.factorio.com/viewtopic.php?p=699561)
- [Profiling the game with its symbols](https://forums.factorio.com/viewtopic.php?t=72080) and [how one player benchmarks](https://mulark.github.io/tests/test-000001/test-000001.html)
- [Factorio Bench](https://forums.factorio.com/viewtopic.php?p=702842)
- [Windows performance tools](https://learn.microsoft.com/en-us/windows/apps/performance/choose-between-tools)
