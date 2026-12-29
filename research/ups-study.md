# Where the mod's UPS goes

Written on 25 December 2026 for version 0.17.0 (`0ac7c62`) and Factorio 2.1.28, **measured the same day** on an i7-8700 with 48 GB of memory. It builds on [lua-performance.md](lua-performance.md) and [mod-optimizations.md](mod-optimizations.md), and does not repeat them. Parts 2 to 4 describe 0.17.0 as it was released. **Fixes 1, 2, 3, 4 and 7 were made the same day** on this branch: see part 5. Part 8 is a **second round**, also of that day, on everything the first one had left out, and its fixes 8, 9 and 10 are made too. Part 9 is a **third**, which watched the game from outside and took another 17% off the tick. Part 12 is a **sixth**, of 29 December, on what was added from 0.18 to 0.26. Part 13 is a **seventh**, of the same day, on the start of a new game. Part 14 is an **eighth**, also of that day, on the colours round planter boxes and beehives.

Every number is measured unless it says otherwise. *Estimated* means worked out from measured numbers.

## 1. Verdict

**The mod is already light. No single fix gives a large gain in UPS, but three single ticks are worth fixing.**

- The large test base takes 0.80 ms a tick, and an empty map 0.11 ms. So the whole mod, with its trains and power, costs about 0.69 ms: **4% of the 16.7 ms a tick may take at 60 UPS**. Half of the tick is our scripts (0.42 ms).
- A base three times as large takes 1.71 ms. Cost grows evenly; nothing runs away.
- The fixes below would save an *estimated* 0.1 ms in the large base. In a game at its limit that is less than half a UPS. Of that, 0.04 ms is done.
- **Stutter is the better reason to act.** In 0.17.0, 5,000 trackers take 3.9 ms in one tick at dusk, 3,000 solar furnaces take 2.9 ms twice a day, and a working port takes 1 to 1.4 ms every 30 seconds. All three are mended now.
- **Of the things a base has by the hundred, solar locomotives cost the most**: in 0.17.0, 200 of them plugged into posts take 0.17 to 0.26 ms of script a tick. Now it is 0.03 to 0.09.
- **The second round found no building that costs too much, but two single moments that players can feel**: copying a very large area, and another mod laying thousands of tiles. Both are mended (part 8).
- The 230 µs that the first version of this study could not explain are power, trains, machines and garbage collection, each a little (part 2).

## 2. The large base

1,000 wind poles, 300 turbines, 500 trackers, 300 solar furnaces and kilns, 360 planter boxes, 100 rainwater collectors, 60 digesters, 20 groves, 30 trains with 60 solar locomotives, 120 charging posts, 16 restoration ports, 10 rovers, four stand-in players.

| ms a tick | Average | 99% line | Worst |
|---|---|---|---|
| Whole game | 0.80 | 1.5 | 3.9 |
| All our scripts | 0.42 | 1.06 | 2.1 |

That is from evening past dawn, ticks 600 to 14,600. Evening, night, morning and day each average 0.79 to 0.81 ms, so the night costs nothing extra. With Space Age on it is the same: 0.82 ms.

Where the engine's part goes. These columns partly contain one another, so don't add them up:

| Engine column | Large base, µs a tick | Empty map | What it is |
|---|---|---|---|
| `electricHeatFluidCircuitUpdate` | 102 | 37 | Power networks are 55 of it |
| `entityUpdate` | 92 | 5 | Power interfaces 28, furnaces 16, projectiles 12, characters 12, machines 10 |
| `transportLinesUpdate` | 58 | 36 | Neither has any belts |
| `trains` | 43 | 0 | The 30 trains |
| `luaGarbageIncremental` | 28 | 16 | Clearing up after scripts, up to 0.9 ms in one tick |
| `fluidFlowUpdate` | 1 | 0 | The planter boxes' hidden tanks cost nothing worth naming |

## 3. What each building costs

An empty map against the same map with 1,000 copies, three runs each. **µs a tick for 1,000 copies**; the game's own things for comparison.

| Building | Whole tick | Our scripts | Note |
|---|---|---|---|
| Beehives | 56 | 44 | |
| Charging posts, no trains | 69 | 44 | |
| Planter boxes, apart | 22 | 15 | In rows with shared water: 18 |
| Rainwater collectors, working | 75 | 12 | |
| Rainwater collectors, full | 71 | 11 | Never sleep |
| Digesters, working | 106 | 18 | *Stone furnaces: 90* |
| Digesters, empty | 58 | 14 | Never sleep |
| Sprinklers, working | 55 | 1 | |
| Sprinklers, dry | 62 | 1 | Never sleep |
| Daisugi groves | 109 | 45 | |
| Solar furnaces, working | 39 | 1 | *Stone furnaces: 90* |
| Solar furnaces, empty or at night | 0 | 0 | Sleep |
| Turbines | 27 | 9 | |
| Wind poles, wired | 21 | 9 | *Big poles: 0* |
| Wind poles, wired to nothing | 247 | 12 | *Big poles: 187* |
| Sunflower trackers, noon | 27 | 2 | At dusk 29, of which 14 script |
| Weather vanes | 534 | 437 | Nobody builds many |
| Canopies, benches, fences, topiaries, ponds | 0 to 10 | 0 to 1 | |

Trains and ports, **µs a tick for each one**:

| | Whole tick | Our scripts |
|---|---|---|
| Solar locomotive, driving | 1.1 | 0.46 |
| *Locomotive of the game, driving* | *0.6* | *0* |
| Solar locomotive, parked, no post near | 0.31 | 0.25 |
| Solar locomotive, plugged in and full | 1.0 | 0.87 |
| Solar locomotive, charging | 1.5 | 1.28 |
| Solar locomotive, beside a free post that can't reach it | 1.3 | 1.07 |
| Restoration port, working | 10 | 7.5 |
| Restoration port, land all green | 1.0 | 0.5 |

Each port has its own power supply and water pipe, which the first column includes.

What this settles:

- **Our scripts are not what keeps collectors, sprinklers and digesters awake.** Copies of them under another name, which no script knows, stay awake too. The game's chemical plants act the same: 91 µs while they lack a fluid, 62 µs when full. Assemblers, chemical plants and solar furnaces that lack a solid item do sleep. The digester doesn't, and why is open: it is the only furnace here with a gas output.
- **A pole wired to nothing is expensive, but any pole is.** A wind pole adds only its rotor. Few players leave hundreds unwired, so there is nothing to fix.
- **A full train at a post costs 3.5 times as much as one parked elsewhere**, for doing nothing.
- **For someone who has built nothing of ours the mod is nearly free**: 20 to 35 µs a tick on an untouched, polluted map, against the same map without the mod. That is 0.2% of what a tick may take. 20,000 trees made no difference.

## 4. The worst single ticks

| What | Size of the tick | How often |
|---|---|---|
| Trackers at dusk and dawn: a list of all of them | 1.1 ms for 2,000, **3.9 ms for 5,000** | Every 2 seconds with 2,000, every 5 with 5,000 |
| Solar furnaces: all switched at once | 1.0 ms for 1,000, **2.9 ms for 3,000** | Twice a day |
| Restoration port: counting its land | **1 to 1.4 ms** for each port, with timers on | Every 30 seconds while it works |
| Trains beside posts that can't reach them | 1.8 ms for 300 locomotives | Several times a second |
| Garbage collection | up to 0.9 ms | Now and then |

In the large base nearly all of the slowest script ticks are the ports' land count.

## 5. Fixes, ranked by measured gain

### Made: 1, 2, 3, 4 and 7

Worst script tick in ms, old version against new, least of three runs:

| Scene | 0.17.0 | Now |
|---|---|---|
| 3,000 furnaces at the switch | 3.0 | 0.17 |
| 5,000 trackers at dusk | 3.9 | 0.43 |
| 25 working ports | 2.2 | 0.93 |
| 50 digesters | 0.31 | 0.12 |
| 50 collectors | 0.15 | 0.10 |
| Large base, ticks 1,250 to 3,650 (seven runs) | 2.05 | 1.39 |

- From tick 600 to 7,400 the large base had 20 script ticks over 1.5 ms, and now has 2. Those of the land count went from about 2 ms to 1 or less.
- **These four did not make the average better.** More and smaller turns cost about 3 µs a tick in the large base: 0.418 ms of script against 0.415. The trains did.
- While 5,000 trackers are freshly built, single ticks still take up to 1.6 ms for the first 20 seconds, as before: their gaps are worked out then.

The trains, fix 4, in µs a tick for each locomotive, both versions measured on the same afternoon with 300 locomotives (100 driving):

| Solar locomotive | Whole tick, before | Now | Our scripts, before | Now |
|---|---|---|---|---|
| Driving | 1.2 | 0.83 | 0.50 | 0.23 |
| Waiting, no post near | 0.31 | 0.11 | 0.26 | 0.07 |
| Parked by hand, no post near | 0.32 | 0.17 | 0.26 | 0.12 |
| Plugged in and full | 1.3 | 0.19 | 1.04 | 0.13 |
| Charging | 1.7 | 0.52 | 1.35 | 0.43 |
| Beside a free post that can't reach it | 1.5 | 0.21 | 1.21 | 0.16 |

- **Large base: 0.374 ms of script a tick instead of 0.416**, 10% less (five runs each, ticks 600 to 1,800). It has 60 solar locomotives and 120 posts.
- The worst tick with 300 trains beside posts out of reach went from 2.2 to 0.36 ms, and with 300 full ones at posts from 1.2 to 0.19 ms.
- The four steps were measured together, not one by one.

### All of them

File names are in `solarpunk/scripts/`. The gains are *estimated* from the numbers above, except where it says "tried". Suggested limits: fix what takes more than 2% of the tick in the large base, or more than 1 ms in one tick at a number a real base may have. The first five pass.

| | Fix | Helps | Gain | Effort | Risk |
|---|---|---|---|---|---|
| 1 | Count the ports' land in strips | Stutter | 1 to 1.4 ms less in one tick, in every base with a working port | Small | Low |
| 2 | Spread the furnace switch over a second or two | Stutter | About 1 ms less in one tick for every 1,000 furnaces | Small | Low |
| 3 | Count while building the trackers' list | Stutter | **Tried**: 3.9 to 2.3 ms for 5,000 trackers, 1.1 to 0.8 for 2,000 | Two lines | Very low |
| 4 | Visit resting trains less often | Average | 40 to 50 µs in the large base (5 to 6%); 0.2 ms with 300 full locomotives at posts | Medium | Medium |
| 5 | Wind poles, turbines and trackers as hidden solar panels | Average | About 40 µs in the large base (5%), as measured in the older study | Medium | Medium |
| 6 | Visit a port's waiting drones only when their wait is over | Average | Perhaps 1 to 2 µs a tick for each working port | Medium | Medium |
| 7 | Digesters and collectors take turns by share | Stutter | 0.1 to 0.25 ms less in one tick | Very small | Low |

### 1. Restoration ports: `restoration-port.lua`

`land_progress` (838 to 850) counts 12,100 tiles up to three times in one tick, every 30 seconds for each working port. **Now** each visit counts one of 11 strips of 10 rows, and the sum shows when it is done, two seconds later.

### 2. Solar furnaces: `solar-furnace.lua`

- When the sun comes or goes, the handler writes every furnace of the surface in the same tick (153 to 168): about 1 µs each. In the large base, with 300 of them, that is 0.4 ms at tick 3,780.
- Where the sun is weaker than on Nauvis, a fifth of the furnaces is written every second by day, also in one tick.

**Now** the furnaces are in 30 groups, and each group has its own moment in the second. So they go dark one after another within a second, and each works as long as before.

### 3. Trackers: `sunflower-tracker.lua`

`sweep` puts all trackers of a surface in a list in one tick (324 to 326), and asks for `#queue` for each of them, which is slow in long lists. Counting in a local is two lines. Tried in a copy of the mod, the list took 1.1 ms instead of 2.9 for 5,000 trackers. **Now** it also keeps the list from one sweep to the next, and makes a new one only after a tracker was built or removed.

### 4. Solar locomotives: `solar-locomotive.lua`, `solar-recharge.lua`

Every locomotive was visited every 10 ticks, whatever it did. A visit took 2.5 µs for a parked one, and `update_posts` added 6 for a full one at a post. **Now**:

1. A train that runs by itself and stands is visited every 60 ticks, and so is its post once the battery is full. The game tells of every change of such a train's state, and that brings both back at their next turn.
2. A train that has stopped looks for a post once, and a post looks for a train when it is built, moved or let go of. Neither goes on looking. Every 5 to 10 seconds a standing train looks again, in case another mod moved something without telling.
3. A train on its way is visited every 30 ticks and gets the sun of the time that passed.
4. The strength of the sun and the level of electric traction are looked up once a second. They are in the save, so a player who joins goes on with the same numbers.

What was watched:

- **Braking energy** follows the speed lost between two visits. A train that brakes *and* stops between two visits would lose it, so its speed is noted when the braking starts, and it gets the energy when the braking ends.
- **Trains driven by hand** set off without an event, so they are still visited every 10 ticks while they move, and every 30 while they stand.
- **Trains that stop together** would be visited together from then on. So each has its own moment in the second.
- **The post's buffer** holds 200 kJ, which is 12 ticks at 1 MW. So a train that is charging is served as often as before. Changing that needs a larger buffer in `prototypes/base/charging-post.lua`.
- A new level of electric traction reaches every train within two seconds, where it took a sixth of a second.

### 5. Hidden solar panels: `wind-pole.lua`, `wind-turbine.lua`, `sunflower-tracker.lua`

This is variant A of [mod-optimizations.md](mod-optimizations.md), built and measured there but not chosen. Its cautions still hold: old saves must swap hidden parts, the power is drawn together with solar panels, and the power window lists trackers under up to 16 names. The sun lily already works this way. A player reported panels with the wrong power on planets in 2.1.11, so check every planet.

### 6. Ports' drones: `restoration-port.lua`

With timers on, drones that water take about 60% of the port's time, drones waiting or charging 25%, the port itself 20%. (The first version of this study gave other shares: its timer stopped as soon as a drone laid tiles.) The waiting ones know the tick they are waiting for, so they need no visits before it.

### 7. Digesters and collectors: `biogas-digester.lua`, `rainwater-collector.lua`

Both look at up to 50 machines in one tick (147 to 150 and 123 to 126). **Now** a fifth of them has its turn every 3 ticks (digesters) or 2 (collectors), at the same pace for each. `queue.share` would not do: a lone digester would be visited five times as often, and its drum would move five times as fast.

### Not worth doing

- **Leaving train events early when there is no solar locomotive** (fix 7 of the first version): 100 of the game's own locomotives cost the mod under 1 µs a tick.
- **Gardens in two halves.** They took under 0.05 ms on average in the older study and don't grow with the base.
- **Making idle machines sleep.** The game decides that, and its own machines cost the same.
- **Poles wired to nothing, weather vanes, beehives.** Too cheap, or too few of them.
- **Handlers switched off when idle, filters on build events (but see fixes 10 and 23), more locals, `LuaNotificationQueue`**: turned down before, or worth a few µs at most.
- **Rewriting pets, birds or insects.** They cost per player, not per building. (But see fix 25, for many players.)

## 6. How it was measured, and how to do it again

```powershell
python dev/bench/bench.py base --engine
```

```powershell
python dev/bench/bench.py unit locomotives-charged --counts 300
```

`unit` takes any scene of `dev/bench/unit/control.lua`, or the name of any building, and `--counts 1000,3000` to see how it grows. `base --by-handler` and `base --inside solar-locomotive` say which script and which function. Compare two versions with `compare`, or give a changed copy with `--mod`.

- **Other programs were running**, Blender at times. The tool now waits while others use more than 3 of the 12 threads, and throws a run away if they did so during it.
- Each number is the least of three runs, tick by tick, as the same save always plays out the same way.
- The empty map came out between 110 and 126 µs from one batch to the next. So a difference of less than about 5 µs means nothing. Each building was compared with an empty map from its own batch.
- `--mod` used to keep the mod folder of an earlier run without a word. That is mended, and no result here was affected.
- `unit` prints how many machines work, sleep or starve, and how many trains are plugged in. Look at that first: a scene that doesn't do what its name says gives a wrong number, as one of ours did.
- Timers slow the game. `--by-handler` and `--inside` say *where*, and a plain run says *how much*.
- Look at the 99% line and the worst tick too. Players feel those.
- **`scriptUpdate` leaves out what the game's own parts tell our scripts**: robots that build, projectiles that land, trains that stop. For those, compare whole ticks with and without the mod, or use `--by-handler`.
- With timers on, a single tick now and then holds a large cleanup of memory that the timer itself caused. Look at the same tick without them before believing it.

What happens once, such as a blueprint, a building or a bomb:

```powershell
python dev/bench/bench.py moments
```

Other tools, for questions these leave open:

| Tool | Answers |
|---|---|
| **`bench.py base --lines`** (part 9) | Which line of Lua and which function of the game, without timers in the mod |
| **Native debug adapter (`--dap`)**, or [FMTK](https://github.com/justarandomgeek/vscode-factoriomod-debug) 2.1 in VS Code | Which line of Lua, as a flame graph |
| [BELT](https://github.com/florishafkenscheid/BELT) 4.4 | Many saves in one go, as a check on our own tool |
| F4: `show-time-usage`, `show-entity-time-usage` | A first look in a real save |

`dev/check.py` still has no speed check. Before each release, compare with the last one: more than 10% in the average or 20% in the 99% line deserves a look.

## 7. Suggested order

1. Fixes 1, 2, 3 and 7. **Done.**
2. Fix 4. **Done.**
3. Fixes 8, 9 and 10 of part 8, and 13 to 18 of part 9. **Done.**
4. Decide on fix 5. It is the largest change for a gain of about 5%.

One branch for each fix, with a `compare` against `main`.

## 8. Second round: what had been left out

Every entity of the mod was made once, on the base game and on Space Age, to ask the game which of them it updates every tick. Those never measured before, the scripts not read before and everything that happens only once were then looked at one by one.

### Buildings

µs a tick for 1,000 of them. "Less pipes" means without the endless pipes that feed them, so it is *estimated*.

| | Whole tick | Our scripts | |
|---|---|---|---|
| Warm engine | 125 less pipes | 2 | *Steam engine of the game: 110* |
| Biogas generator | 70 less pipes | 1 | |
| Warm pool | 66 | 1 | |
| Spring tap | 60 less pipes | 0 | |
| Sun lily | 2.5 | 0 | *Solar panel: about the same* |
| Solar rover | 470 | 316 | *Car: 60.* Nobody has 1,000: ten cost 5 µs |
| Sun boiler (200 on a platform) | 280 | 185 | |
| Fence and wall gates | 0 | 0 | *Gates of the game: 0* |
| Hedges, arches, retired machines, signposts, benches, topiaries, lanterns, clutter | 0 | 0 | The game never updates them |

Driving solar locomotives cost 0.86 µs each, and 1.2 with all of electric traction researched (0.22 and 0.37 of script).

**No building needs work.** The hot spring and biogas chains run in the game itself and cost what its own machines cost.

### Single moments

What we add, in 0.17.0 and with fixes 8, 9 and 10, both measured on the same afternoon:

| | Without us | What we added | Now |
|---|---|---|---|
| Copying an area with 10,000 belts and **no trees** | 34 ms | **19 ms** | 1.0 ms |
| The same with 500 trees | 34 ms | 43 ms | 40 ms |
| Copying an area with 1,000 belts | 2.8 ms | 1.3 ms | 0.09 ms |
| **Another mod lays 10,000 tiles** | 2.7 ms | **70 ms** | 14 ms |
| Any ordinary thing is built: a belt, a wall, a chest | 4 to 5 µs | 4 to 5 µs | 2 to 2.7 µs |
| It is taken away again | 1 to 2 µs | 2 µs | |
| A tree is marked for removal | 0.4 µs | 1.2 µs | |
| A biter dies | 9 µs | 3.5 µs | |

At 60 UPS a tick has 16.7 ms, so 19 ms is a visible hitch, and 70 is a jolt. On a server every player gets it.

- **Real robots** agreed: 1,000 belts built by them added 4 to 8 µs each to the whole tick. That is little, but a base that builds 1,000 things a second paid about 0.08 ms a tick for it, as much script time as 180 solar locomotives take. Now it is half.
- Our own buildings take 10 to 60 µs to set down, and a daisugi grove 240. A gate at the end of a row of 60 takes about 0.2 ms, as the whole row is dealt out again. Nobody notices any of these.
- A seed bomb on 30 dead trees takes 0.5 ms, once. A soil sprayer takes 15 µs a tick while it sprays, stream included.
- A port's drone takes 0.2 ms in the tick it starts to water. In the test base all ports were built in the same tick and stay in step, so with 48 of them ten drones start at once and a tick takes 2 ms. Ports built one after another are not in step.
- **Loading after a mod update** adds 0.4 s in a base three times the size of the large one, once: 0.14 s for gardens, 0.08 for trackers, 0.06 for wind poles.
- **Saving:** all mods' own data, ours and the test's, is 57 KB in the large base's save and 147 KB in one three times as large.

### Fixes this suggests

**8, 9 and 10 are made**, and pass the 175 tests that touch them on both setups. Nobody has played them yet. "Tried" means built in a copy of the mod and measured there.

| | Fix | Helps | Gain | Effort | Risk |
|---|---|---|---|---|---|
| 8 | `tree-blueprints.lua`: look for trees first, and read the blueprint only if there are any | Stutter | **Made**: 19 to 1 ms for a copy of 10,000 things without trees | A few lines | Very low |
| 9 | `overgrown-concrete.lua`: ask once a chunk whether any of our leaves lie there, not twice for each tile | Stutter, with other mods | **Made**: 70 to 14 ms for 10,000 tiles | A few lines | Low |
| 10 | `built.lua`: one listener that knows which script wants which building, instead of 25 that each hear of everything | Average, while building | **Made**: 2 to 3 µs less for each thing built, half of what we added | Small | Low, but every building passes through it: needs the full check before a release |
| 11 | `restoration-port.lua`: a quicker list of the tiles a drone waters | Average | **Tried**: 0.144 to 0.137 ms with 16 ports | Small | Low |
| 12 | `solar-rover.lua`: rovers take turns | Stutter | About 0.05 ms less in one tick with ten rovers | Small | Low |

8 and 9 pass the limits of part 5, and 10 comes close for bases that build a lot. 11 and 12 don't.

With one listener, two scripts that want the same building still hear of it in the order of `control.lua`. Seven of the 734 names are wanted by more than one script, and the order was compared with the old one for each.

In a real copy the script also asks the game for a list of all things copied, which only happens with a player. Fix 8 saves that as well, so its gain is larger than the table says. None of it happens before saplings are unlocked, or while the switch that leaves trees out is on.

Few mods lay thousands of tiles in one tick, so fix 9 helps few players, but those a lot. It was measured on ground without tufts or pebbles, which may make both versions slower.

## 9. Third round: other ways of looking

Same day, on top of fixes 1 to 10. Instead of timing our scripts, this round watched the whole game from outside, and looked at what no benchmark shows.

### A sampler of our own

```powershell
python dev/bench/bench.py base --lines
```

It takes 15 seconds. The game that the tool starts is stopped about a thousand times a second for a few microseconds, and `dev/bench/native.py` notes which function of the game runs, and which line of our Lua. The names come from `factorio.pdb`, which ships with the game. Nothing in the mod is timed or changed, so cheap lines that run often show their real cost, which timers hide. Two things to know:

- The game merges functions that compile to the same code, so a few names are misleading, such as `EntityOrderList<LogisticRobot, …>`.
- It says *where* the time goes. `compare` still says *how much*.

### Looked at, and nothing to gain

- **Drawing.** Counted from the game's own data: our buildings draw 2 to 7 pictures each, and the kilns and furnaces 7 at work. An electric furnace of the game draws 7, a lab 7, a mining drill 9, an oil refinery 18. Only the warm pool draws many (29), and a base has few of those.
- **Autosaves.** In the large base all mods' own data is 0.4 MB before packing.
- **The other processor cores.** They wait 97% of the time in the large base. The game shares out its work by itself, and a script can't use them.

### Made

| | What | Why it was slow |
|---|---|---|
| 13 | Drums of digesters and gauges of collectors rest while nobody can see them, and are right at once when somebody can | They were kept up to date all over the map. Their places are remembered too, as asking the game for a place ate half of the gain. The output of a digester is looked at once a second, not four times |
| 14 | A drone's surface is looked up once a tick | Every look at a drone asked the game for it, which makes a new table for each answer |
| 15 | Wind machines follow the wind every 2 seconds, not every second | The wind changes by 3% at most in that time |
| 16 | Pets: clip names are made once | Putting a number into a text was the largest cost of a walking pet |
| 17 | Gardens look at a plot every 20 ticks, not 10 | Big gardens are visited half as often, and catch up. After 5 hours a simulated garden has grown 0.4% less |
| 18 | Free charging posts are visited once a second | They have nothing to do until a train calls them |

Large base, ticks 600 to 1,800, the least of three to five runs of each version on the same quiet evening:

| ms a tick | With fixes 1 to 10 | Now | |
|---|---|---|---|
| Whole game, average | 0.738 | 0.616 | **17% less** |
| Whole game, 99% line | 1.53 | 1.19 | 22% less |
| Our scripts, average | 0.372 | 0.290 | 22% less |
| Our scripts, median | 0.322 | 0.228 | 29% less |

- No two runs of the two versions overlap. 0.17.0 took 0.416 ms of script in the same ticks, measured earlier that day.
- All six were measured together. From the samples, 13 and 15 gave the most: about 18 and 12 µs a tick.
- **Tried and taken out again:** listing once every 5 ticks which drones are due in which tick, instead of going through all of them each time. It changed nothing.
- What changes for players: wind machines may lag up to 2 seconds behind the weather vane, instead of 1. Their output over an hour is the same (tested on every planet).

What is left is spread thin. The largest single line is the drones laying tiles, 2% of the tick, and all of that is the game's own work: borders between tiles, telling other mods, and a check for enemy bases.

## 10. Fourth round: what grows with the base

Measured on 25 December 2026 with 0.17.2 and Factorio 2.1.28. The average is nearly used up, so this round looked for costs that grow faster than the base, and for single slow ticks. All of it turned out to be in `restoration-port.lua`. What happens by the thousand in a big game, and never in a test base, is in [part 11](#11-fifth-round-what-is-not-ours).

### Made

| | What | Why it was slow |
|---|---|---|
| 19 | The drones out for dead trees are counted once a tick for all ports | With Space Age every port that replaces trees went through the drones of *all* ports, six times a second, and asked the game for its own number at each one. Twice the ports cost four times as much |
| 20 | A port that leaves passes over land without a memory whole | It asked about 17,424 tiles one by one, and about every other port for many of them. With drones in the air it also made a text for each of its 484 spots |
| 21 | Only ports near a place are asked about it | Tufts of grass, returning desert and a newly placed port went through all ports, or all land ever left |
| 22 | The port's status is compared as a number, its place is taken from its record | Each visit put the percentage into a text |

| | 0.17.2 | Now |
|---|---|---|
| 100 ports replacing trees, scripts, ms a tick | 1.08 | **0.64** |
| 16 ports replacing trees | 0.126 | 0.118 |
| 100 ports on bare ground | 0.72 | 0.69 |
| A port at work is mined, whole tick, ms | 8.3 | **1.1** |
| A port on green land is mined | 8.4 | **0.8** |
| Large base, scripts, ms a tick | 0.297 | 0.292, within the noise |

- A port that replaces trees now costs 6.2 µs a tick, whether there are 16 or 100. It was 6.7 and 10.6.
- With 25 ports whose land overlaps, listing the land of one that leaves took up to 19 ms, and now 2.3 at most. These two are rough, as tests ran at the same time.
- The new list of land is the same as the old one: compared for 62 ports of the moments scene and those 25, no difference.

### Measured, and not made

| Idea | Measured | Why not |
|---|---|---|
| Drones nobody sees lay their spot in one go | 17% less script for a working port, about 17 µs with 16 ports. That is the most it can give | The game would depend on where players look, which `in-view.lua` rules out. It also plants fewer trees, as each step has its own chance |
| Ports at rest sleep until something happens | 0.44 µs a tick for each, 7 with 16 ports | At most 1% |
| Emptied tables are replaced | 0.5 µs to go through one that held 5,000 keys, 0.06 for a new one | Nothing to gain. Only a table with a few keys left of thousands is slow: 39 µs with 3 of 5,000 |

- **The game's own Lua profiler** (`--dap`) gave no answer through a plain pipe on this computer, in two tries. `bench.py unit SCENE --lines` found everything above.
- Not measured again: hidden solar panels (fix 5), and switching off full collectors and dry sprinklers.
- New in `bench.py`: the scene `ports-replanting` (with `--space-age --first 3600`), `--lines` for `unit`, two mined ports in `moments`, and emptied tables in `micro`. Every 300 ticks `ports-replanting` brings seeds, which shows as a worst tick of 8 ms that is not ours.

## 11. Fifth round: what is not ours

Measured on the same day. A big game has things that no test base had: thousands of ghosts in one tick, forests marked for removal, battles, and many players.

### Made

| | What | Why it was slow |
|---|---|---|
| 23 | The game turns away events about things that aren't ours (`event-filters.lua`) | Every ghost, belt, felled tree and dead biter came to our Lua, only to be sent back |
| 24 | Ghosts are handed out by the name of what they will become (`built.lua`) | Hedges, saplings and signposts each looked at every ghost |
| 25 | Poles without birds are kept apart from the flocks, and a view goes through the flocks once (`ambient-life.lua`) | With 16 players it kept 545 "flocks", of which 485 were poles that have no birds. All were gone through several times every 3 ticks |

| Single tick, median, ms | 0.17.2 | Now | The game alone |
|---|---|---|---|
| Blueprint of 10,000 belts pasted as ghosts | 90 | **59** | 51 to 53 |
| 1,000 trees marked for removal | 1.7 | **0.6** | 0.4 |
| 200 biters die | 2.7 | **2.0** | 1.9 |

| Birds and insects, µs a tick | 0.17.2 | Now |
|---|---|---|
| 4 players | 61 | 60, within the noise |
| 16 players | 379 | **162** |

- The filters for building go by type and not by name. There are hundreds of names, and the game goes through a filter one by one: a filter with 60 names costs as much as a handler that reads the name.
- The mod can have only one filter for each event. A script says what it wants in `wants`, next to its events. If one script that listens says nothing, all of them hear of everything, so forgetting it costs time and breaks nothing.
- The birds are the same as before, tick for tick: number, places, times and birds in the air, compared six times in 1,500 ticks.
- This turns around what [part 5](#not-worth-doing) says about filters on build events. For one chest there is still nothing to gain. For 10,000 ghosts in one tick there is.

### Measured, and nothing to gain

| What | Measured |
|---|---|
| One more and one less of each building and floor, among 1,600 of them | Around 1 ms or less, and mostly under 0.3. A few took up to 2.8 ms once and not when repeated. Only one restoration port less took 2.5 ms, but nobody has 1,600 ports: with 400 it is under 1 |
| Charging posts in one block | Up to 0.8 ms for one less, but that is the game's work on the power network. Ours is 7 µs. With posts 8 tiles apart it takes 0.14 ms |
| Gates in one solid block | Several ms each. Nobody builds that: a row of 60 takes 0.2 ms |
| Beehives | One more takes 40 µs, and 87 with 1,600 of them, as each looks at all hives |
| Dirty air over 10,000 chunks and not 625 | No difference in script time worth the name: 20 to 23 µs a tick |
| 100 of the game's own trains | 1 to 2 µs a tick |
| Copying 10,000 belts and 500 trees | Still 42 ms on top of the game's own 35. The game has no way to add to a blueprint: all of it has to be read and written again |

- The large base takes the same as before: 0.298 ms of scripts a tick, and 0.301 with 0.17.2. Nothing of this round happens there.
- New in `bench.py`: `crowd`, `base --players 16`, the scene `wild-large`, and pasted blueprints in `moments`.

## 12. Sixth round: what came after 0.17

Measured on 29 December 2026 for 0.26.1. Nine versions had brought many new buildings since the last round, so the first question was whether the mod had become heavier.

**It has not.** The same large base takes 0.313 ms of scripts a tick, against 0.300 in 0.18.0. With 0.26's own things added to it, and Space Age, it is 0.518 ms *with the timers of `--by-handler`*, which cost a good part of that. No new script is among the first ten, and the slowest ticks still come from solar trains, trackers and pets.

### Made

| | What | Why |
|---|---|---|
| 26 | A new offshore turbine compares distances first, and asks the game only about substations in reach (`offshore-substation.lua`) | It asked every substation in the world for its surface, force and position |
| 27 | One schedule for all features with a turn of their own (`own-turn.lua`) | On every tick, 17 features were each asked whether it was their turn |
| 28 | The moving pictures of 14 more buildings and vehicles are packed in pieces (`dice = 4`): warm engine, sun boiler, steam thruster, electric launcher, solar foundry, rover, bicycle and others | Their empty space lay in video memory |
| 29 | The arm and trees of the daisugi grove are no longer packed so | **A bug since 0.1.0:** the arm vanished at the lower edge of the screen, see below |

| One more turbine, µs, among | 0.26.1 | Now |
|---|---|---|
| 10 substations | 53 | **41** |
| 50 | 122 | **47** |
| 200 | 370 | **75** |
| 400 | 806 | **132** |

- 26 matters most when the mod is updated, as then every turbine looks for its substation in one tick. *Estimated* for 400 of each: 0.32 s before, 0.05 s now. In a park of ten nobody feels it.
- 27 saves 1.4 µs a tick, measured by itself. That is under half a percent of our scripts and can't be seen in the large base. It stays because every game pays for it, and because it no longer grows with each new feature.

| Estimated video memory, by the game, MB | 0.26.1 | Now |
|---|---|---|
| Base game | 2,050 | 2,054 |
| Space Age | 4,556 | 4,542 |

- 28 and 29 cancel out. The grove whole again costs about 20 MB, and the others save about as much, or a little more with Space Age. So there is **no gain in memory to speak of**, only a bug fixed for free.

### What packing in pieces breaks

Found by photographing 0.26.1 against a copy with whole pictures. `dev/tests/data-final-fixes.lua` now checks the first three.

- **Pictures that a script draws** (`rendering.draw_animation`) are gone as soon as the point they hang on is a little out of view, if their *first* layer is in pieces, even where the picture itself is still in view. Buildings, their moving parts, explosions and foam are not affected. So the fireflies, pets, deer and the foundry's hot coils stay whole.
- Several frames together with `repeat_count` are drawn only in the first round. A single frame that repeats is fine.
- A sheet in pieces in one place and whole in another lies in memory twice.
- **If a later layer of an animation is in pieces and the first is not, the game crashes when it closes** ("Attempting to sweep SubSpritePool"). The tests see that by themselves: their games crash too. An invisible whole layer in front of the grove's arm would have cured its fault, but ran into this one.

### Measured, and left alone

| What | Measured |
|---|---|
| Thousands of our floor tiles laid in one tick by a script | About 2 µs a tile. Players and robots never do that |
| One charging post less among 400 | 0.74 ms, and as much without our scripts: the power network |
| One daisugi grove, one solar canopy | 0.22 and 0.14 ms each, for all the pictures they draw. Once, when built |
| A gate in a wall | 0.12 ms |
| Changing the mod in a very large base | 0.3 s once, half of it for the planter boxes, while the game loads |
| Loading our prototypes | 0.6 s |

- New in `bench.py`: `base --newer`, `crowd --only NAME`, and two cases in `micro`. `crowd` builds one kind at a time, so it never saw what turbines and substations cost each other. That took a scene of its own.

## 13. Seventh round: the first minutes of a new game

Measured on 29 December 2026 for 0.26.4. The average was looked at again, and there is still nothing in it worth changing: 0.43 ms of scripts a tick in the large base with `--newer --space-age --by-handler` (timers included), 0.85 ms for the whole tick. This round looked where no round had: a new map.

**A new game hitched.** The mod's own handlers were cheap (worst 1.9 ms), but `abandoned-workshops.lua` asked for a whole square of chunks in one call, to have land to look at, and the engine made all of it at once. With the workshops turned off, the map generator did nothing in those ticks.

### Made

| | What | Why |
|---|---|---|
| 30 | The land for an abandoned place is asked for a chunk a tick (`abandoned-workshops.lua`). The search itself keeps its own rhythm | Asked for at once, it was made at once |
| 31 | It is asked for from the side of the start on | Land beside land that is there takes the game less: this alone took the worst tick from 8.9, 8.9 and 9.9 ms to what is below |
| 32 | `land_on` reads Nauvis's map settings once | Reading them is slow |

| The first 2,000 ticks of a new game, in the map generator | Map seed 1 | 2 | 3 |
|---|---|---|---|
| Worst tick, ms, 0.26.3 | 27.6 | 23.7 | 27.7 |
| Worst tick, ms, now | **6.6** | **4.4** | **7.6** |
| Ticks over 5 ms, 0.26.3 | 3 | 4 | 6 |
| Ticks over 5 ms, now | **2** | **0** | **1** |
| All ticks together, ms, 0.26.3 and now | 78, 86 | 77, 85 | 112, 125 |

- All of it together takes the game about a tenth more. It is only spread out.
- What is left is the game's own: even one chunk asked for far out in untouched land takes it some milliseconds (a probe without the mod: 23 and 8 ms, at a benchmark's pace).
- A later place is looked for in the same way, so the gain comes back with each.
- The large base takes the same: 0.300 ms of scripts a tick before and 0.296 after (`compare`, three runs each), which is less than two runs differ.
- The workshop tests pass on seven map seeds. 0.26.3 fails `workshop-explored` on seeds 4 and 5, for a reason of its own: see below.

### A place that was seen while it was built

A place is built over up to three seconds, and a player's map could reach it in that time (seen by logging it: a town chosen on unseen land, on the map 35 ticks later, standing 114 ticks later). Then part of it appeared on land the player already knew.

Now it hurries: 3 bits in every tick while somebody's map is within 32 tiles, in place of one in every third tick, and 6 once their map has reached it. Building all that is left in one tick would be surer, but it took up to 61 ms.

| | A town: stands after | Longest tick of scripts | A city: stands after | Longest tick of scripts |
|---|---|---|---|---|
| Nobody near | 112 ticks | 1.9 ms | 157 ticks | 1.3 ms |
| Their map is near | 14 ticks | 3.9 ms | 18 ticks | 3.5 ms |
| Their map is on it | 9 ticks | 8.3 ms | 10 ticks | 8.1 ms |
| Their map is on it, all in one tick (tried) | 1 tick | 33 ms | 1 tick | 61 ms |

- The first tick is left out: the probe itself starts the place in it. For a city that takes up to 15 ms, 9 of them the probe's.
- **What is left:** where a map reaches a place in the middle of the work, the land can still change for up to a sixth of a second.
- A benchmark has no players, so nobody's map is ever near in one. These numbers come from a copy of the mod that was told that a map was there. `bench.py start` can't show them.
- 0.26.3's script fails `workshop-explored` on seeds 4 and 5. The new test `workshop-seen-while-built` covers both speeds.

Nearly all of the building is laying tiles: 17 ms for a town, 20 for a city. Clearing small plants by area saved a quarter but changed the look. Larger batches, no tile correction, and finding plants before clearing them saved 12% at most. None was worth its code.

### A lesson for measuring

- **A benchmark overstates chunk generation, here 1.6 to 1.8 times.** It runs its ticks back to back, so the game's other threads get no time to make the asked chunks before the main thread needs them. `bench.py start` fills each tick to about 16 ms first, and then reads the `mapGenerator` column.

```powershell
python dev/bench/bench.py start FOLDER... --seeds 1,2,3
```

### What did not work

- Two chunks every three ticks, asked again while they were still being made: the third place was never built within its time.
- Searching as soon as the land was there: a place could be built while a player charted that very land. The search is back on its look every 67 ticks, and only the asking is spread.

## 14. Eighth round: pointing at a planter box or a beehive

Measured on 29 December 2026, on `0de4779`, which colours the ground in reach of the planter box or beehive a player points at. The average is as before: 0.323 ms of scripts a tick in the large base, against 0.321 in 0.26.4 (`compare`, three runs each). But a base in a benchmark has nobody who points at anything, so this was timed in a test game, which has a player.

### Made

| | What | Why |
|---|---|---|
| 33 | Tiles are counted first. Which tile is which is only asked again when a number changed, and at every fourth look (`garden-overlay.lua`) | To count 676 tiles takes 10 µs, to get each of them with its place 570 |
| 34 | Only the tiles of the two rarer colours are asked for | Most views have one colour that fills the most of them |
| 35 | In a hive's grid, tiles of one colour that touch without a gap are one rectangle | Each rectangle takes about 3 µs. A garden in patches took 612 of them, now 207 |
| 36 | From one building straight to the next, the rectangles are moved | Half as much as new ones |
| 37 | Ore is only looked for tile by tile where there is any | It was asked for every free tile |
| 38 | What waters a box comes from the box's own record (`planter-box.lua`) | The script knows it already |

| µs | Before | Now |
|---|---|---|
| Pointing at a box on bare ground, and away | 980 | **490** |
| Its view, twice a second | 477 | **35** |
| Pointing at a hive in a grown garden, and away | 3,709 | **1,444** |
| Its view, twice a second | 768 | **122** |
| Pointing at a hive in a whole meadow, and away | 1,172 | **384** |
| Its view, twice a second | 829 | **61** |

- That is for each player who points at one. For everybody else it costs nothing.
- The grid looks the same: photographed in the game before and after, no pixel out of 2.4 million has another colour.
- Not worth changing: a box's own visits. 300 boxes take 0.02 ms a tick.

### The same day: every tile round a player, at once

The colours now also show on all the ground round a player with a box or a hive in the hand, instead of at one spot after a key. They are there in the same tick. All of it is one bitmap with a pixel for each tile (`draw_bitmap`, new in 2.1.26, which the mod asks for already). The game stretches it over the ground without a blur, and a line as wide as the ground, dashed, is all the lines of the grid one way. So the rectangles of 35 and 36 are gone.

| µs | Rectangles | Bitmap |
|---|---|---|
| Pointing at a box on bare ground, and away | 490 | **181** |
| Pointing at a hive in a grown garden, and away | 1,444 | **586** |
| Pointing at a hive in a whole meadow, and away | 384 | **229** |

| µs, for a player with one in the hand, in a grown garden | Box | Hive |
|---|---|---|
| Taking it: 40 × 40 tiles for a box, 56 × 56 for a hive | 1,431 | 2,339 |
| Each tick, standing still | 30 | 22 |
| The tick one walks into the next block of 8 tiles | 295 | 436 |
| Letting go | 10 | 11 |

- Dashed lines, one for each run of a colour in a row, were tried before the bitmap: 1,102 of them for a hive in a grown garden, 3.2 ms to draw. With them the ground was painted over 9 to 17 ticks, and one saw it.
- More pixels for each tile, with the grid in them, cost far more: 8 a side take 1.1 ms for the text alone, 16 take 7.3.
- What is left of the time is to ask which tile is which. After that the ground goes by blocks, one a tick, to see whether it changed. An empty hand costs nothing.

## 15. Limits

- **A real megabase was not measured.** That needs a large save, either a download from [Factorio Bench](https://factoriobench.com) or one of your own.
- Not measured: other planets' ground, other mods beside ours, and the time the graphics card takes. Our pictures were only counted.
- Benchmarks have no players. The large base uses stand-ins for them, so pets, birds and insects are only roughly right. In the scenes of single buildings nobody is looking, so what is drawn only in view is left out. Open windows of ours were not measured either.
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
