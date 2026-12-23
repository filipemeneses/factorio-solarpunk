# How famous mods test, and what we can learn

Researched on 23 December 2026. The user then chose changes 1 to 4 of [part 6](#6-what-to-adopt-ranked), and they are now in [dev/check.py](../dev/check.py). Parts 1 to 5 describe the state before them. Read with [lua-performance.md](lua-performance.md), which covers how to write fast scripts; this page is about *keeping* the mod correct and fast.

**Fame says little about testing, and nothing about speed.** Most of the best-known mods have no public tests at all. Three groups were found that start the real game on every push: Factory Planner, PlanetsLib and Pyanodon. Only one mod, Project Cybersyn, publishes careful speed measurements. Some very popular mods schedule their work in ways we should not copy.

**Our own tests are already deeper than nearly all of them.** What we lack is not more tests but the habit around them: nothing runs them all, and nothing checks loading, saving and speed by itself. Two experiments made for this study found a useful desync test and 35 prototype fields the game ignores, some of them a real bug ([part 5](#5-two-experiments)).

## 1. Where we stand

| | Today |
|---|---|
| Feature tests | About 62 in [dev/tests](../dev/tests), plus 5 scenarios in [dev/scenarios](../dev/scenarios). They build real machines in the real game and check numbers |
| Setups | Base game, base with recycler, Space Age |
| Starting them | One at a time, by name, with [dev/run.ps1](../dev/run.ps1). No command runs them all |
| Time | From old logs: most take 1 to 10 seconds, a few 20 to 45, the dead trees port 89, plus creating a map each time. No full run was timed, as other sessions were using the computer |
| Speed | [dev/bench](../dev/bench): a large base, times by script, and comparison of two versions on one save. Run by hand, no pass or fail |
| Art | Sheet sizes of trains and the canopy. Headless runs never load pictures, so a wrong sheet passes |
| Old saves, reloading, multiplayer | By hand, following notes. No test in the repo does it |
| Linter, automatic runs | None |

Good and worth keeping:

- `run.ps1` asks for a PASS line. `--test-ticks` alone counts a test that never finished as passed. Factory Planner [avoids the option for that reason](https://github.com/ClaudeMetz/FactoryPlanner/blob/34475de920ff97b9769626b718dd6ac881e66afa/tests/README.md).
- [unlocks.lua](../dev/tests/unlocks.lua) proves that everything can be made when it is researched. Pyanodon's similar test is switched off, and Krastorio 2's only writes to the log.

Weak spots seen in the code:

- `run.ps1` creates its map without a seed, so every run differs. A failure may not come back. The benchmarks do fix the seed.
- It has no time limit, so a stuck game waits for ever.
- The crash found before 0.0.26 (a hive beside a charging cable in an old save) was fixed in `f2d149d` without a test for it.

## 2. Who tests

Download counts are from the [mod portal](https://mods.factorio.com/api/mods?page_size=max) on the day. The survey took the 120 most downloaded mods and 65 well-known others. 97 GitHub repositories could be listed, plus several on Codeberg. About 20 of them hold any test file, and many of those are old, tiny or run by hand. File names were searched, so a test with an unusual name may have been missed.

| Mod (rank) | Tests | Start the game? | Automatic | Honest verdict |
|---|---|---|---|---|
| [Factory Planner](https://github.com/ClaudeMetz/FactoryPlanner/tree/34475de920ff97b9769626b718dd6ac881e66afa/tests) (35) | Five suites: library, data, generator, solver, windows | Yes, `--test-scenario` | [Every push](https://github.com/ClaudeMetz/FactoryPlanner/blob/34475de920ff97b9769626b718dd6ac881e66afa/.github/workflows/ci.yml), own computer, 2 to 5 minutes | The best example for us. Says openly that it does not test migrations |
| [PlanetsLib](https://github.com/danielmartin0/PlanetsLib/tree/8f23939a6428684c6d20c7dd5ad8089d460123cd/test-mods) (120) | About 30 suites, with FUnit | Yes | [Every push](https://github.com/danielmartin0/PlanetsLib/blob/8f23939a6428684c6d20c7dd5ad8089d460123cd/.github/workflows/funit.yml): with and without Space Age, stable and experimental game, about 2 minutes | The most thorough, but heavy: the workflow is far bigger than we need |
| [Project Cybersyn](https://github.com/mamoniot/project-cybersyn/tree/73e9fd1a1793e67bb62d1aee07debcd30c46f69a/tests/unit) (266) | 555 by its own count, in under a second | No, imitates the game | No | Fast, and tests [migrations](https://github.com/mamoniot/project-cybersyn/blob/73e9fd1a1793e67bb62d1aee07debcd30c46f69a/tests/unit/migrations_test.lua). But an imitation only knows what its author believed about the game |
| [Pyanodon](https://github.com/pyanodon/pyanodontests/blob/c5b53cf627d87c18ac312eb7bf7b90a8f0f8cb15/.github/workflows/pytest.yml) (136 to 157) | Loads many combinations of its mods | Yes | Every push | Only checks that the game loads. The technology test is commented out, other [tests](https://github.com/pyanodon/pypostprocessing/blob/0975645a44746228e12995a8f51e25fe59ef459f/tests/control.lua) are started by a chat command, and the last five main branch runs of pypostprocessing were red |
| [Krastorio 2](https://codeberg.org/raiguard/Krastorio2/src/commit/4d1ffd402a64a3b301e6de9ba1e5bf95c4630583/tests) (28) | Two scripts that write to the log | By hand | No | Notes for the author, not tests: they can't fail |
| [flib](https://codeberg.org/raiguard/flib/src/commit/88a5e3b20e725c5a44383a4ced982d7ddbea76c3/tests) (1) | A few files, plain Lua | No | No | The most downloaded mod of all tests little more than its maths and helpers |
| [Angel's](https://github.com/Arch666Angel/mods/tree/57a8ea551c99169e1a5173e2f4e1fbb742766249/angelsdev-unit-test) (67) | 14 checks of the item tree | By hand | Only code layout | Good ideas, such as [every visible item has a source](https://github.com/Arch666Angel/mods/blob/57a8ea551c99169e1a5173e2f4e1fbb742766249/angelsdev-unit-test/unit-tests/unit-test-008.lua) |
| [Teleporters](https://github.com/Klonan/Teleporters/blob/c91859229d85526e6e1c41f77b8b6bbe17e941ab/script/self_test.lua) (171) | One walk through the mod | Yes, by hand | No | Must be switched on by editing the mod |
| [Todo List](https://github.com/jonasjurczok/factorio-todo-list/blob/253f6e3d3c884d367f2351af000cc6b6f497554d/.github/workflows/CI.yml) (53) | A `spec` folder | No | Linter only | The step called "Run tests" does not run them |

No tests found: Even Distribution, Bob's mods, Logistic Train Network, AutoDeconstruct, Picker Dollies, Milestones, Rate Calculator, Bottleneck, Cargo Ships, Mining Drones, Transport Drones, Squeak Through, YARM. **Space Exploration** and Earendel's other mods, 17 of the 20 most downloaded counting graphics packs, link to no public repository, so nobody outside can say how they are tested.

Two frameworks exist: [FactorioTest](https://github.com/GlassBricks/FactorioTest) (MIT) and [FUnit](https://gitlab.com/jfletcher94/funit) (LGPL). Both run tests in the real game.

## 3. How Wube tests the game

- Tests that build a small map, let it run and check the result, as ours do ([FFF-60](https://www.factorio.com/blog/post/fff-60), 2014).
- The whole suite also runs in **heavy mode**: save and load at every tick, and compare the map before and after. In 2019 that took 400 to 600 seconds, on servers, after each commit ([FFF-315](https://www.factorio.com/blog/post/fff-315)). It finds state that isn't saved, the usual cause of desyncs ([FFF-63](https://www.factorio.com/blog/post/fff-63)).
- Every bug gets a test before it is fixed ([FFF-366](https://www.factorio.com/blog/post/fff-366), 2021).
- They measure before they keep an optimization. Updating electric networks in several threads was dropped because it gained nothing ([FFF-421](https://www.factorio.com/blog/post/fff-421), 2024).

Modders get part of this: `--test-scenario`, `--test-save`, `--benchmark` and `--heavy` ([command line](https://wiki.factorio.com/Command_line_parameters)). `--heavy` needs graphics.

## 4. UPS, judged by the code

Only Cybersyn's row rests on published measurements. The rest is read from the code, with prices from our own report. None of these mods was run.

| Mod | What it does | Judgement |
|---|---|---|
| Cybersyn | Compares versions with runs that [take turns](https://github.com/mamoniot/project-cybersyn/blob/73e9fd1a1793e67bb62d1aee07debcd30c46f69a/README.md#performance) on a base of 2,082 stations: 5.51 against 5.50 ms. States a time limit for each window | The standard to follow, and the same method as our `compare`. By its author, not checked by us |
| [Mining Drones](https://github.com/Klonan/Mining_Drones/blob/2f943141829cb1a021ba043ddf135e0955ba72dc/script/mining_depot.lua#L1034) | Depots sorted into groups, one group a tick | Good. Each tick only touches what it updates |
| [Logistic Train Network](https://github.com/hgschmie/factorio-LogisticTrainNetwork/blob/b68d00649c5ea029a3da19db051549a8e0a993a1/script/dispatcher.lua#L91), [Bottleneck](https://github.com/troelsbjerre/Bottleneck/blob/c4efc73783003a965cd06452b4c0962c0c6bde86/control.lua#L163) | A fixed number of updates a tick | Safe for UPS, but reactions get slower as the base grows. Our `queue.share` keeps the round equally long instead, so the cost grows. Neither is free |
| [DiscoScience](https://github.com/danielbrauer/DiscoScience/blob/f1a1676418064d7f914cfbe9047ba4ffde3461ff/src/core/labColoring.lua#L98) | Updates a sixth or a twentieth of the labs each tick, but loops over **all** labs to pick them | Don't copy. The loop grows with every lab. It is pretty, popular and not free |
| [Pyanodon Alien Life](https://github.com/pyanodon/pyalienlife/blob/f370e013d4e8338a5107c3b0cbc4927ba92f53c8/control.lua#L105) | Asks another mod **every tick** which of its functions are due | Don't copy. The engine's own `on_nth_tick` needs no such call |
| [Transport Drones](https://github.com/Klonan/Transport_Drones/blob/15c42d1108ab3b8f04e7cf8e1e827d598694f36a/script/transport_drone.lua#L839) | Raises the path finder's limits for the whole game | Don't copy. It allows longer ticks for biters and every other mod too |
| [AutoDeconstruct](https://github.com/softmix/AutoDeconstruct/blob/a17e7f90a1/control.lua#L20) | Runs every 17 ticks, a prime, and switches itself off when idle | The prime helps to avoid others. Switching off gained nothing measurable in our tests, and doing it wrong in `on_load` causes desyncs |

[YARM](https://github.com/narc0tiq/YARM/blob/ab23d8dc8c/resmon.lua#L898) has a setting that lets a player log where its time goes. Useful for reports from bases we can't see, but F4's `show-time-usage` comes first.

**No mod was found that fails a build when it gets slower.** That is a gap everywhere, not only here.

## 5. Two experiments

Both ran in a scratch folder on a copy or link of the mod.

**A reload test that finds desyncs, without graphics.** Our busy base at a fifth of its size ran on a headless server to tick 900, saving at 600. A second server loaded that save and ran to 900 as well. Then everything in the mod's `storage`, and the number of every entity, were compared.

| | Values compared | Different |
|---|---|---|
| Same run twice | 7,342 | 0 |
| **Straight on, against reloaded** | 7,342 | **0** |
| Reloaded, with a bug planted: a counter kept outside `storage` | 7,343 | 1, exactly the planted one |

So the mod passes, and the test does catch the mistake. It takes about 75 seconds. Limits: one reload, not one each tick; no players, so no windows, pets or bicycles; positions, fluids and drawings are not compared; base game only. The checksum that `--benchmark` prints is **no use** for this: it ignored a changed `storage`, and differed between server and benchmark runs of a clean mod.

**Fields the game ignores.** `--check-unused-prototype-data` lists every prototype value that nothing reads. On Space Age it named 35 of ours in one short run:

- `fade_in_ticks` and `fade_out_ticks` of the **biogas digester** and the **daisugi grove** do nothing. They stand beside `main_sounds` but belong inside each sound ([biogas.lua:166](../solarpunk/prototypes/base/biogas.lua), [daisugi-grove.lua:132](../solarpunk/prototypes/base/daisugi-grove.lua)). Their sounds probably started and stopped abruptly. Fixed since, for 0.0.28.
- 16 icon flags of the pets, and 15 animation fields of frozen pictures and the grove. Probably harmless. Headless runs skip pictures, so the flags may be a false alarm.

Two quick checks came back clean: all nine translations have all 293 texts, and a rough search found no accidental globals.

## 6. What to adopt, ranked

| | Change | What it would catch here | Effort |
|---|---|---|---|
| 1 | **One command for all tests**: every setup, a few games side by side, a fixed seed, a time limit, one table at the end | A feature that breaks another one's test nobody thought to run. Failures that can't be repeated | Small |
| 2 | **Old save test before each release**: the last release builds the busy base, today's mod loads it and runs on | The crash before 0.0.26. Feature tests can't see it, as each starts a new map | Medium |
| 3 | **The reload test** from part 5 | Desyncs. We have some 30 scripts with state and caches, and no test for this | Small, the prototype works |
| 4 | **Ignored fields as a test**, with a list of accepted ones | Misspelled or misplaced fields, like the two sound fades | Very small |
| 5 | **A speed limit in the release check**: `compare` with the last release fails above +10% average or +20% at the 99% line | A slow feature slipping in. The limits are already in our report, but nobody is stopped by them | Small |
| 6 | **Each fixed bug gets a test first** | The same bug twice | None, a habit |
| 7 | **Run 1 and 4 on GitHub** on each push, with the stable and the experimental game | A Factorio update that breaks the mod before players tell us | Medium. Do it once 1 is solid, or it will be red and ignored, as at Pyanodon |

**Changes 1 to 4 are done**, with the sound fades. Next would be 5.

```powershell
python dev\check.py
```

What the building taught:

- The first full run could not be trusted: the mod's scripts changed half way, so its tests did not all run on the same code. The checks now run on a copy made at the start.
- Three tests need Space Age and failed on the base game. They now leave themselves out there.
- The reload test grew: Space Age too, 3,000 ticks, and also places, health and drawn objects. Over 10,000 values match, in about 25 seconds a setup.
- The full run on 23 December: 152 passed, none failed, in 24 minutes with six games at a time. 16 of those were long pollution measurements without a check. They are now left out unless named, which should bring it to roughly 8 to 10 minutes (calculated, not timed).

### Old saves

Checked on 23 December 2026: saves of 0.0.25, 0.0.26 and 0.0.27, on the base game and on Space Age. **All open and go on in today's mod, after one fix.**

- **How:** the old release builds a factory with everything it has, at work, and saves. Today's mod opens it, saves after 10 seconds, and opens that again. It runs for 3 minutes of play, through a night, and then everything is taken away. 6,300 to 11,300 checks a save: buildings, their direction, look and contents, tiles, technologies and recipes of each force, machines at every recipe, blueprints, and that each part still works.
- **Fast:** a release never changes, so its save is built once and kept. All six take about 20 seconds, side by side.
- **It found a crash in the released 0.0.27:** in multiplayer, with a pet in sight, the game stopped when any player joined or left. The game refuses `players = nil` on a drawing, though its documentation allows it. No test had a player join. Fixed for 0.0.28.
- **It can fail:** with the fix from before 0.0.26 taken out, the save of 0.0.25 crashes on opening as it did then. A renamed bicycle and planter boxes that skip their update are caught too. A hive that keeps its old drawing is **not**: looks are only checked for what is left over.
- **Known and accepted:** restoration ports, collectors and sprinklers lose the water inside them on every update, which the game does. In saves of 0.0.25, a force that never made garden grass must earn Gardening before it can make it, and without Space Age the seed bomb too.
- **Not covered:** open windows, hand crafting, a queue of research, several real players at once, and other mods beside ours. Research queues and half-made crafts were tested by hand for 0.0.27.

For 1, run once with a random seed now and then and print it: a fixed seed alone would hide faults that depend on the map. For 5, run it on this computer with other games closed. GitHub's shared computers are too uneven for timings.

The old save in 2 must hold **every building together and at work**. A save with one feature at a time would have missed the 0.0.26 crash.

### Not worth copying

- **FactorioTest or FUnit.** Good tools, but moving 62 working tests would gain little. Both rest on the same game options we use.
- **Imitating the game** as Cybersyn does. Our faults come from how the engine behaves, which an imitation can't show. It suits mods that are mostly calculation.
- **PlanetsLib's big workflow.** It serves many contributors. We need a tenth of it.
- **A linter first.** `luacheck` is cheap and may come with 7, but the rough search found nothing for it to catch today.
- **A coverage percentage.** No mod studied publishes one, and it would not have shown any of the faults above.

## 7. Limits of this study

- Repositories were read online on one day. Tests kept private, or on Discord, are invisible.
- For the smaller mods only the list of files was checked, not each file.
- No other mod's code was run, so the judgements in part 4 are about design, not measured cost.
- Licences were respected by describing methods only; no code was taken.
- Real multiplayer with two players stays untested, by us and, as far as could be seen, by every mod here.
