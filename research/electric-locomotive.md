# Electric energy source for the solar locomotive

Studied 2026-12-23 on Factorio 2.1.28. Since 2.1.26 a locomotive can have an electric energy source, with a real battery. Could it replace the hidden charge item?

**No. Keep the hidden charge item.** The electric source can't tell a charging post from any other pole, has nothing in place of the Electric traction items, and saves almost no script time.

## What was measured

Throwaway copies of the locomotive, and two electric copies of the whole mod:

- **Sealed**: takes nothing from the grid. The script charges it at a post, as today.
- **Native**: takes up to 1 MW from the grid by itself.

| Question | Result |
| --- | --- |
| **Charging posts only?** | **No.** It charges at 1 MW from any powered pole whose supply area touches any part of it, even just the nose. It charges while moving too: 1.6 MJ on a 960-tile trip past nine small poles. No prototype setting picks the poles, and scripts can't change its input limit or battery size. Only the sealed version keeps the posts special, and then the script still does the charging |
| **Battery shown?** | **Yes, in the panel when you point at the train**: an "Electricity" bar. The status says "Low power" whenever the battery isn't full, unless the script sets its own. The train window keeps its Fuel tab, but its contents were not seen |
| **Quality** | **Works.** Legendary: 298 km/h and the same 20.7 s trip as the burner version. The battery doesn't grow with quality, as today |
| **Electric traction** | **Not without swapping trains.** There are no fuel multipliers, and scripts can't change a locomotive's power. Each level needs its own prototype. A script swap on a moving train emptied the battery, cut the speed to a third, set it to manual and gave the train a new id. The levels also lose their saving: a trip at level 3 takes 12.0 MJ, against 6.0 today (measured 2026-12-21) |
| **Braking recovery** | **Works, still by script.** 33% given back, as today |
| **Crawl on a flat battery** | **Works, still by script.** With an empty battery the train stands still. Fed a quarter of its power every tick, it moves exactly as today's does |
| **Old saves** | **They open.** Trains keep their id, speed, schedule, wagons and colour. **The charge is lost**: 30 MJ became 0, and old saves don't store it anywhere else, so a script could only guess a new one |

The battery comes out 1/15 larger than written: `40MJ` gives 42.7 MJ, and `37.5MJ` gives 40.

## Script cost

Milliseconds a tick with 30 moving trains (60 locomotives), without other Factorios running. The first row is the busy base of [lua-performance.md](lua-performance.md), 3 runs. The others are the trains alone, 5 runs. All take the least of the runs for each tick.

| | Today | Sealed | Native |
| --- | --- | --- | --- |
| Solar locomotive script, busy base | 0.099 | 0.094 | 0.092 |
| Whole game, no poles along the track | 0.238 | 0.237 | 0.244 |
| Whole game, a pole every 7 tiles | 0.240 | 0.271 | 0.278 |

Today's script is no longer at 0.24 ms: the changes in [mod-optimizations.md](mod-optimizations.md) brought it to about 0.10. An electric source saves at most 0.008 ms of that, since the roof, the brakes, the crawl and the cable still need the script. Beside poles, the engine loses about 0.03 ms joining and leaving their networks, even for the sealed version.

## What would change the answer

A way to limit which poles feed a train, or a script-writable power or efficiency for locomotives. With both, the engine could do the charging and the levels. Until then the change would cost players their charge and the levels their saving, for no gain.

## Found on the way

- **A flat battery all but stranded a long train.** At night, with the real mod, distance covered in 60 seconds:

  | Wagons | 0 | 1 | 2 | 3 | 4 | 8 |
  | --- | --- | --- | --- | --- | --- | --- |
  | Tiles | 819 | 436 | 102 | 1.2 | 1.0 | 0.6 |

  A quarter of the motor's power barely beats the friction of three wagons. Fixed the same day: a flat train keeps its pull and only its top speed drops to a quarter. The test `flat-trains` checks up to eight wagons. The crawl in the table above is the old one.

## Not tested

Passengers during a prototype swap, multiplayer, elevated rails, and how trains share a grid that is short of power.
