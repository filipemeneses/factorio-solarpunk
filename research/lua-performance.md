# Faster Lua for the mod

Researched and measured on 23 December 2026 with Factorio 2.1.28 on an i7-8700. The user then chose changes 1 to 5 of [part 4](#4-changes-for-this-mod-ranked), and they are in the mod.

**The scripts are already cheap.** In a large, busy base they take 0.6 to 0.7 ms a tick on average, about 4% of the 16.7 ms a tick has at 60 UPS. In a base three times larger they take about 1.1 to 1.3 ms, or 7 to 8%. No script needs saving. What is left to gain is mostly in the *spikes*: several features do their batch on the same tick.

The mod with the five changes, measured against the mod before them on the same save:

| Script ms a tick | average | 95% of ticks under | 99% under | worst |
|---|---|---|---|---|
| Large base, before | 0.572 | 1.50 | 1.98 | 3.43 |
| Large base, after | 0.499 (-13%) | 0.87 (-42%) | 1.07 (-46%) | 1.51 (-56%) |
| Three times larger, before | 1.072 | 2.72 | 3.89 | 5.71 |
| Three times larger, after | 0.924 (-14%) | 1.93 (-29%) | 2.43 (-38%) | 2.61 (-54%) |

Four runs each at the normal size and three at the large size, taking turns. The averages of single runs lay within 4% of each other. A prototype measured earlier gave -8% and -17% for the average, and -35% and -38% for the 99% line. A worst tick is a single tick, so trust it least.

## 1. Checklist for a new script

1. Can a prototype do it? Animations, particles, trigger effects, power by sunlight and fluid boxes cost no script time.
2. Work in batches with `queue.lua`, a few records an update, however many there are.
3. Give the feature a tick of its own with `own-turn.lua`. `on_nth_tick[10]` always runs on the ticks that divide by 10, together with every other such feature.
4. Let players, flocks and machines take turns.
5. Read each engine value once and keep it in a local. One property read costs as much as 10 to 20 plain Lua steps.
6. Keep in `storage` what never changes: the position, the unit number, the surface index.
7. Write to the engine only when the value changed.
8. Never read `game.map_settings` for each record: it costs 26 µs.
9. Search small areas, by name or type. Use `limit = 1` if one is enough. Never pass hundreds of names.
10. In a loop that runs many times a tick, fill the same argument table again instead of making a new one.
11. Read `#list` once before the loop, not in it. Past 1,024 entries it becomes slow.
12. Remove from a list by moving the last entry into the gap, never with `table.remove(list, 1)`.
13. Use numbers as keys, not text joined from numbers, and never use an entity as a key.
14. Anything that changes and affects the game belongs in `storage`. A cache in a local breaks multiplayer when someone joins, because the new player's copy starts empty. Tables that are filled anew before each use are safe.
15. Measure before and after with the commands in part 3.

## 2. Techniques, ranked by gain

- **Measured**: measured here with `dev/bench`. Times are the least of three runs, without the cost of the loop.
- **Developers**: stated by a Factorio developer. The version says how old it is.
- **Claimed**: common advice from players, not tested here.

1 ms = 1,000 µs = 1,000,000 ns.

### Large gains

| Technique | Numbers | Source |
|---|---|---|
| Search a small area, not a whole surface | One 2x2 area 1.4 µs; a whole surface with no match 218 µs | Measured |
| Search with few names | 10 names 2.8 µs, 100 names 16 µs, 400 names 64 µs | Measured |
| `limit = 1` when one is enough | In a chunk with 256 matches: 76 µs for all, 1.4 µs for one. A developer said in 2017 (0.14) that it doesn't help; it does now | Measured, against [an old post](https://forums.factorio.com/viewtopic.php?p=237911) |
| Remove by swapping with the last entry | List of 1,000 to 2,000: 43 µs with `table.remove(t, 1)`, 0.7 µs with a swap | Measured |
| Read map settings rarely | 26 µs a read | Measured |
| Change tiles in one `set_tiles` call | 64 tiles: 50 µs in one call, 207 µs in 64 calls. Edge correction adds 15 µs | Measured |
| Take turns, or offset batches | 99% line down by about a third in the busy base | Measured; the way of doing it is old ([Klonan, 2016](https://forums.factorio.com/viewtopic.php?p=225080)) |
| Do nothing in Lua that the engine can do | The chain turret of Fulgora moved into the engine for this reason | Developers: [FFF-422](https://www.factorio.com/blog/post/fff-422), 2024 |

### Medium gains, in loops that run often

| Technique | Numbers | Source |
|---|---|---|
| Cross to the engine less often | `.valid` 149 ns, `.name` 187, `.position` 386, `.quality` 626, `.prototype` 692, `.bounding_box` 1,280. From a local or `storage`: 8 to 40 | Measured; [Klonan, 0.15](https://forums.factorio.com/viewtopic.php?p=300428) and [Rseding91, 0.17](https://forums.factorio.com/viewtopic.php?p=461714) say the same |
| Fill the same argument table again | New `{x, y}` 170 ns, filling a kept one 15. A search with a kept filter 1.7 µs, with a new one 3.9 µs | Measured; [DaveMcW, 2018](https://forums.factorio.com/viewtopic.php?p=389529) (player) |
| Number keys | Joining two or three numbers into a text key 3.9 µs; a number key 8 ns | Measured |
| Keep a method in a local | `surface.get_tile` fetched and called 210 ns; kept in a local 25 ns for the call | Measured |
| Read `#list` once | 1,000 entries 26 ns; 5,000 entries 478 ns. The game's Lua keeps only 1,024 entries in the fast part of a table | Measured; [Lua source](https://github.com/Rseding91/Factorio-Lua) for 2.1.7 |
| Take tiles by place, not by a tile search, when you need them all | 18x18 area: search and read positions 387 µs, `get_tile(x, y).name` 129 µs | Measured |
| Cheaper way to the same value | `event.tick` 8 ns, `game.tick` 122. `game.get_surface(1)` 371, `game.surfaces[1]` 783 | Measured |
| `next(t) == nil` to see if a table is empty | 35 ns; `table_size` of 1,000 entries 2.9 µs; counting them 40 µs | Measured |
| Keep settings and prototype facts | `settings.global[x].value` 773 ns; `prototypes.entity[name]` 915 | Measured; [Rseding91, 2026](https://forums.factorio.com/viewtopic.php?p=691878) |
| Don't keep many render objects | Every one is checked for each frame. That costs drawing time, not script time | Developers: [posila, 0.18](https://forums.factorio.com/viewtopic.php?p=502371) |

### Small gains: only in the very hottest loops

| Technique | Numbers | Source |
|---|---|---|
| `local sin = math.sin` | 42 ns global, 27 to 28 local. It saves 15 ns, the tenth part of one `.valid` | Measured |
| `x * x` for `x ^ 2`, `if` for `math.min`, `x - x % 1` for `math.floor` | Saves 3, 20 and 12 ns | Measured |
| `t[n] = v` with a counter for `table.insert` | 15 ns for 56 | Measured |
| Plain function calls instead of new closures | Call 17 ns, new closure 171 | Measured |

### Popular advice that turned out not to matter

| Advice | What we found |
|---|---|
| "Never use `on_tick`" | An empty `on_tick`, or 20 idle `on_nth_tick` handlers, can't be told apart from nothing. The work in the handler costs, not the handler. Stopping an idle handler is not needed |
| "Always filter build events" | Filters are fine, but turning away an event in Lua costs under 1 µs an entity plus 1.5 µs if it reads the name. No gain could be measured for building a chest |
| "`pairs` is slow, use a numeric loop" | 25 ns an entry, against 8 for a numeric loop. One property read inside hides the difference |
| "Avoid `string.format` and joining text" | True in a loop; in a rare event it doesn't matter |
| "One polygon instead of ten lines" | Making it is cheaper (9.5 against 14.1 µs), but it did not speed up our swinging cable and used more memory |
| LuaJIT advice (FFI, "traces", avoid `pairs`) | Factorio uses a changed Lua 5.2 without a compiler, so none of it applies |
| "Split every long job" | True for repeated work. For a rare big job, one short pause is simpler and doesn't desync ([Klonan, 0.17](https://forums.factorio.com/viewtopic.php?p=464384)) |

### Garbage

The game cleans memory a little each tick. In the busy base this took 0.04 ms a tick, so garbage by itself is no problem. Making the tables is what costs. Most came from restoration ports (5.3 MB a second in the triple base), then locomotives (1.5 MB) and gardens (0.6 MB).

### Save size and multiplayer

- 100,000 records of three short fields take about 5 to 6.5 MB in the save before zipping and 0.8 MB in the zipped save. Short field names or a plain list make little difference once zipped. One run each.
- Since 0.18 the saving of `storage` is quick ([FFF-349](https://www.factorio.com/blog/post/fff-349)). It is not a reason to use odd data structures.
- Don't store what can be worked out from a prototype.
- `register_on_object_destroyed` costs 0.24 µs, and it is safer than searching for lost entities.
- Never use an entity as a table key ([Rseding91, 0.17](https://forums.factorio.com/viewtopic.php?p=422307)).
- Rules for `storage`: [official page](https://lua-api.factorio.com/latest/auxiliary/storage.html).

Not tested: `LuaNotificationQueue`, new in 2.1. No published numbers for it, or any other careful 2.1 measurements, were found.

## 3. Workflow

1. **See if there is a problem.** In the game, press F4 and turn on `show-time-usage`, then look at the mod's line under scripts. `show-entity-time-usage` shows if entities are the cost instead.
2. **Find the script**, in a busy base that is always built the same way:

   ```powershell
   python dev/bench/bench.py base --by-handler
   ```

   It lists each script and handler, the 99% line, the worst ticks and what they were made of.
3. **Find the function.** The times include about 1 µs for each call, so compare them only with each other:

   ```powershell
   python dev/bench/bench.py base --inside restoration-port
   ```
4. **Change it in a branch or a copy, then compare** on the same save. The two take turns, so a slow moment of the computer hits both:

   ```powershell
   python dev/bench/bench.py compare M:\path\to\other\solarpunk --runs 4
   ```
5. **Test a larger base** with `--scale 3`, and test one operation alone:

   ```powershell
   python dev/bench/bench.py micro --only valid
   ```
6. **Before each release**, run `compare` with a checkout of the last release. It only works if both can load the same save: the base is built by the mod you run it from, and an older mod may lack new buildings. In that case compare the numbers of `base --fresh` in each. A rise of more than 10% in the average or 20% in the 99% line deserves a look.

Rules for numbers one can trust:

- The same save plays out the same way every time. The tool takes the least time of each tick over all runs, which removes most noise.
- Look at the average, the 99% line and the worst tick, not only the average.
- Close other Factorio games. Another one makes this one 2 to 3 times slower. The tool warns about it.
- Compare on the same save. Two new bases differ enough to hide a small gain.
- A benchmark has no players. `--by-handler` puts in four stand-in characters with pets.
- `helpers.create_profiler` is safe in multiplayer. `collectgarbage("count")` is not: only for measuring.

Tools: a linter does not find slow code. `luacheck` or `selene` can catch accidental globals, which are a bug first and slow second. For an interactive profiler, use the [FMTK](https://github.com/justarandomgeek/vscode-factoriomod-debug) extension for VS Code. [BELT](https://github.com/florishafkenscheid/belt) benchmarks many saves, but doesn't split time by handler.

## 4. Changes for this mod, ranked

### Where the time went, before the changes

Large base: 1,000 wind lamp posts, 300 turbines, 500 trackers, 360 planter boxes, 100 sun lilies, 60 hives, 60 digesters, 100 rainwater collectors, 30 moving solar trains, 16 restoration ports, gardens, ponds, groves and four players with pets. Ticks 600 to 1,800, with the profiler on, which adds a little.

| Script | average ms | 99% | worst |
|---|---|---|---|
| solar-locomotive | 0.240 | 0.75 | 1.26 |
| restoration-port | 0.207 | 0.84 | 1.46 |
| ambient-life | 0.054 | 0.28 | 0.55 |
| pets | 0.047 | 0.19 | 0.30 |
| garden-growth | 0.045 | 0.49 | 1.28 |
| wind-pole | 0.020 | 0.22 | 0.22 |
| biogas-digester | 0.016 | 0.26 | 0.56 |
| planter-box | 0.015 | 0.06 | 0.07 |
| beehive | 0.013 | 0.11 | 0.12 |
| rainwater-collector | 0.012 | 0.14 | 0.25 |
| each other script | under 0.009 | | |
| **All** | **0.73** | **2.48** | **4.65** |

Three quarters of it comes from two scripts, and only while trains charge or drones fly. The worst ticks all divide by 10: gardens, wind posts, trackers, digesters and rainwater then run together.

### What could change

Gains 1 to 6 were measured on prototypes with the same save, two to four runs each.

| | Change | Gain | Effort | Risk |
|---|---|---|---|---|
| 1 | **Give each batch feature its own tick**: wind posts, turbines, rainwater, digesters, rovers and gardens run on different ticks out of 10 or 15 | Of all scripts, on top of 2 to 5: 99% line -29%, slowest twentieth -26%. Average the same | Small, 6 files | Low. Work moves by less than a quarter second. Timing in the tests may need a look |
| 2 | **Reuse argument tables** in the charging cable and the drones' water | Locomotive average -11%, 99% line -21%. Ports average -15%, 99% line -19% | Very small, 2 files | Very low. The picture stays the same |
| 3 | **Read garden plots tile by tile** instead of three searches | Gardens average -24%, worst tick 1.45 to 0.72 ms | Small, 1 file | Low. The chances to grow are the same |
| 4 | **Keep the clean-air limit for 10 seconds**, in `storage` | Hives average -33%, gardens -11%, ponds -72% (from very little) | Very small, 1 file | Low. A changed map setting is noticed up to 10 seconds later |
| 5 | **Read the list length once** in `queue.lua` | Nothing up to 1,024 records. Wind posts -34% with 3,000 | Very small, 1 file | Very low |
| 6 | Charging posts look for trains every second, not every half second | Locomotive -6.5% | Tiny | Players may see it: a train can plug in half a second later |
| 7 | Number keys for garden plots and drone targets | A few µs per tile built | Medium | Old saves need a migration |

**Changes 1 to 5 are done.** All tests pass on both setups they are made for, and saves from eight older test profiles still load and run. 6 is left out, as it can be seen, and 7, as it gains too little.

Not worth doing either: the polygon cable, filters on build events, removing idle handlers, and swapping `math` functions for locals through the whole mod.

The Alien Biomes and power balance work may also touch `restoration-port.lua`, the garden scripts and the wind scripts. Watch for that when merging.

### Limits of these numbers

- One computer, Nauvis, without Space Age and without real players or graphics. Stand-in players don't cover open windows, bicycles or sitting on benches.
- Other programs, and at times another Factorio, were running during the separate tests of 2 to 6. The final comparison of 1 to 5 together ran without another Factorio.
- The first test of change 1 alone gave no clear answer. The later test, taking turns, showed the gain at both sizes.
