# What famous mods did to run faster

Researched and measured on 23 December 2026 with Factorio 2.1.28 on an i7-8700. The user then chose changes 1 and 2 of [part 5](#5-changes-worth-making-ranked), and they are in the mod. Read with [lua-performance.md](lua-performance.md), which holds the rules for fast scripts and the changes made before.

**There is little left to gain, and no player would notice it today.** In a large, busy base the whole game takes about 1 ms a tick, of the 16.7 ms a tick has at 60 UPS. The four changes below would save about a quarter of that together (estimated). They matter only for very large bases, slow computers and servers.

**The best lesson is about drawing.** Our charging cables and the drones' water are drawn even where nobody looks. Skipping that saved up to 14% of the whole tick. **The best lesson from other mods' engine use is about power:** a hidden solar panel costs nothing, while a power interface costs a little every tick. Pyanodon moved from one to the other, and 2.1 lets a panel follow our wind.

The mod with changes 1 and 2, against the mod before them, five quiet runs each, taking turns. Nothing that moves was in view of the four stand-in players, so this is the best case:

| Microseconds a tick | before | after |
|---|---|---|
| Whole game | 1,011 | 830 (-18%) |
| 99% of ticks under | 1,756 | 1,521 (-13%) |
| All scripts | 619 | 470 (-24%) |
| Solar locomotives | 204 | 99 (-51%) |
| Restoration ports | 161 | 127 (-21%) |

## 1. What was read

The full commit history of 84 public repositories, 62,944 commits: Pyanodon, Krastorio 2, Cybersyn 1 and 2, LTN, Bob's and Angel's, Rampant, Klonan's drones, Cerys, Muluna, Rubia, LunarLandings, Power Overload, YARM, Bottleneck, RedMew, Biter Battles and others. 871 messages spoke of performance. The diffs that looked useful were opened and read.

- **Not covered**: Space Exploration, Maraxsis, Factorissimo 3 and Jetpack. No public repository was found under the names tried.
- A commit whose message does not mention speed was missed.
- **A stated gain is a claim** unless the authors show numbers. Few do.

## 2. Done or turned down before

These came up again in other mods. We already do them, or measured them and said no.

| Lesson | Seen in | Here |
|---|---|---|
| Spread work over ticks, a few records each | [LunarLandings](https://github.com/tburrows13/LunarLandings/commit/4ad07f4f), [YARM](https://github.com/narc0tiq/YARM/commit/0dd574f2), [Cerys](https://github.com/danielmartin0/Cerys-Moon-of-Fulgora/commit/b54c62bf), [Cybersyn](https://github.com/mamoniot/project-cybersyn/commit/ebcb906f) | `queue.lua` and `own-turn.lua` |
| Reuse argument tables | [Rampant](https://github.com/veden/Rampant/commit/d1eeee02) | Done in the hot loops |
| Read a property once | [Biter Battles](https://github.com/Factorio-Biter-Battles/Factorio-Biter-Battles/commit/3489f4f5), measured at about 7%; [Renai Transportation](https://github.com/Kiplacon/RenaiTransportation/commit/054dc85b) | Done |
| Keep the birth tick, don't count an age up | [Cerys](https://github.com/danielmartin0/Cerys-Moon-of-Fulgora/commit/40965e23) | Done |
| Update only what changed, with a budget a tick | [Power Overload](https://github.com/tburrows13/PowerOverload/commit/ca317da5), measured with 25,000 poles: 7.46 to 5.67 ms at rest, worst tick 850 to 33 ms | Done: dirty sets in trackers and gardens |
| Filters on build events | [PlanetsLib](https://github.com/danielmartin0/PlanetsLib/commit/5152250a) | No gain could be measured |
| Stop an idle `on_tick` handler | [Muluna](https://github.com/nicholasgower/planet-muluna/commit/741ad738) | No gain, and it risks desyncs. EditorExtensions did it and [took it back](https://github.com/raiguard/EditorExtensions/commit/2515843a) |

Two useful warnings: Subspace Storage [removed](https://github.com/clusterio/subspace_storage/commit/7830c5c5) its small tricks as pointless, and AbandonedRuins [found no benefit](https://github.com/Bilka2/AbandonedRuins/commit/0b1fda55) in keeping a stored table in a local.

## 3. Lessons that are new to us

| Lesson | What was slow, what they did | Their gain | For us |
|---|---|---|---|
| **Let the engine add up generators** | A power interface is updated one by one every tick. Solar panels are only counted for each network. Pyanodon turned its [tidal plants](https://github.com/pyanodon/pyalternativeenergy/commit/0ee8478e) and [anti-solar panels](https://github.com/pyanodon/pyalternativeenergy/commit/514d4d26) into panels, after a [player with 11,000 of them](https://github.com/pyanodon/pybugreports/issues/983) complained | "Greatly", no numbers. Another player [reported](https://github.com/pyanodon/pybugreports/issues/1404) 0.6 ms from the interfaces of 7,700 buildings | `wind-pole.lua`, `sunflower-tracker.lua`, `wind-turbine.lua`. Variant A |
| One interface for each network and kind | The same, for [flying turbines](https://github.com/pyanodon/pyalternativeenergy/pull/57) | "0.3 ms now with 10k turbines", no before | The older way. Networks must be followed as they split and join; panels need none of that |
| **Draw only what someone looks at** | [Display panels](https://github.com/Quezler/glutenfree/commit/70f06db3) are updated only on surfaces and in views that a player has open | None given | The charging cable, and the drones' water. Birds and pets do it already. Variant B |
| **Let the one in need ask** | [Muluna](https://github.com/nicholasgower/planet-muluna/commit/51fd60e1) runs its footsteps only for characters that walk on the moon, and [drops](https://github.com/nicholasgower/planet-muluna/commit/9c0a014c) empty machines from its list | None given | Free charging posts look for trains twice a second; the parked train could look instead. Variant C |
| Keep an index by content | [Alien Life](https://github.com/pyanodon/pyalienlife/commit/f0f40070) finds suppliers by item, not by trying all | "10X" | Nothing here matches supply to demand. Keep in mind |
| Keep inventory objects | [Transport Drones](https://github.com/Klonan/Transport_Drones/commit/cc92705e) | None given | `slots` in `restoration-port.lua`: too small to matter |

Wube's own notes follow the same ideas: since 2.0.7 robots are not all updated every tick, and since 2.0.33 far demolishers stand still.

## 4. Measured here

The variants were copies of the mod outside the repo.

### Power interfaces against solar panels

5,000 machines alone on a map, 4 runs, nearly quiet computer. Microseconds a tick for the whole game:

| | µs a tick |
|---|---|
| Nothing | 102 |
| 5,000 power interfaces, never written | 177 |
| The same, each written once a second, as now | 200 |
| 5,000 hidden solar panels | 97 |
| The same, following the wind | 99 |

So today a wind post costs about 0.02 µs a tick, and as a panel **about nothing**. The saving is about 20 µs for every 1,000.

A panel can follow our wind because 2.1 lets a prototype name the surface property that drives it (`solar_coefficient_property`). The script writes that one number for each surface once a second. A test with 100 panels gave exactly their power times the property. In the large base, a tracker built this way gave the same power through a whole day, to within half a percent, with the difference at dusk.

### In the large base

The base of [lua-performance.md](lua-performance.md): 1,000 posts, 300 turbines, 500 trackers, 30 trains, 16 ports.

Ticks 600 to 1,800, four runs each, taking turns, with no other Factorio running. Runs that were disturbed were thrown away and repeated. Microseconds a tick, with the script profiler on:

| | now | A | B | C |
|---|---|---|---|---|
| **Whole game** | 1,020 | 966 (-5%) | 877 (-14%) | 816 (-20%) |
| 99% of ticks under | 1,848 | 1,801 | 1,590 | 1,537 |
| All scripts | 628 | 594 | 510 | 465 |
| Solar locomotives | 208 | 203 | 135 | 110 |
| Restoration ports | 165 | 163 | 127 | 125 |
| Gardens, wind and others with their own tick | 84 | 72 | 87 | 69 |
| Trackers, 99% line | 374 | 31 | 376 | 383 |
| Power interfaces (engine) | 27 | 5 | 26 | 26 |
| Particles (engine) | 12 | 12 | 0 | 0 |

A was run again without the profiler, three runs: 922 to 881 µs (-4%). The averages of single runs of "now" lay up to 14% apart, so the least of all runs is used. Every single run of B and C was faster than every run of "now"; so was every run of A. Worst ticks jumped about too much to say anything.

**B and C show the best case.** The four stand-in players stand in the town, and no train or port was in their view. For what is on the screen B saves nothing.

- **A**: wind posts and trackers as hidden panels. Turbines were left as they are.
- **B**: cable and drone water are drawn only near a player's view.
- **C**: B, and the parked train asks the posts; garden plots also take their turn half as often. Growth counts the time passed, so it stays about the same.

## 5. Changes worth making, ranked

Gains are parts of the whole tick in the large base, from the tables above.

| | Change | Gain | Effort | Risk |
|---|---|---|---|---|
| 1 | **Draw the moving cable and the drones' water only near a player's view** | Measured: up to -14%, or 0.14 ms. Nothing for what is on screen | Small: one new file of about 25 lines, two small edits | Low. The view must be taken generously, or a cable may jump at the edge of the screen. Needs a look in the game with two players |
| 2 | **A parked train looks for a post, not every free post for a train** | Measured with 4: about -2.5% (25 µs). More with many free posts | Small, one file | Low. A train still plugs in within half a second. The charging tests must pass |
| 3 | **Wind posts and trackers as hidden solar panels** | Measured: -4 to -5% (about 0.05 ms), and the tracker spike at dawn and dusk goes from 0.37 to 0.03 ms. About 20 µs for each 1,000 posts | Medium: two scripts, two prototypes, their tests | Medium. Old saves must swap the hidden parts. The power is drawn together with solar panels, not before them. As built here, the power window lists the trackers under up to 16 names, not one. Each post gets one more hidden part, for the turning look |
| 4 | **Garden plots take turns half as often** | Measured with 2: about -2% (18 µs) | Very small, one number | Low. The average growth should stay the same, but this was not checked |

If only one is chosen, take 1. 2 goes well with it. 3 is the cleanest design, but wait until the wind posts are changed for another reason, or until someone has thousands of them. 4 is hardly worth a test.

**Changes 1 and 2 are done**, in `in-view.lua`, `solar-locomotive.lua` and `restoration-port.lua`. The view follows each player's window size and zoom, with half as much again on every side. All 138 tests pass, and so does the check of saving and reloading. Not yet seen in the game with real players. Scripts that take screenshots away from the player must call `remote.call("solarpunk-view", "always", true)`.

### Not worth doing

- **Splitting or rewriting anything because a famous mod did.** Most of their gains came from fixing something we never did: whole-surface searches, unbatched loops, counting again what was known.
- **Wind turbines as panels.** A panel can't turn its blades, so each needs a second entity for the look, new tooltips, and a migration that changes the type of what players built. An estimated 6 µs for 300.
- **Switching handlers off, more event filters, more locals**: see part 2.

## 6. Limits

- One computer, base game only, no real players or graphics.
- The mod's tests were not run on variants A to C. They are only good for timing.
- The solar furnaces all switch on one tick at dusk and dawn. This did not show in the ticks measured, so its cost is unknown.
