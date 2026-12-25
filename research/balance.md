# Balance: power and clean air

First round, 2026-12-22, on Factorio 2.1 with the mod as merged for 0.0.27. The tables show the mod as it was then.

**Decided on 2026-12-23:** the user approved the limit on planter boxes (proposal 2), which is in the mod for 0.0.28, and
turned down turbines that shelter each other (proposal 1): wind stays as it is. Proposal 3, optional, was not taken up.

- **Measured** (M): headless, with `dev/tests/balance.lua`. Its first lines list the tests and their ticks.
- **Calculated** (C): from the prototypes of a data dump and from the scripts' formulas.
- **Raw cost** is iron, copper, stone and coal together. Wood and fluids are named apart. One steel is 5 iron.

## In short

1. **Wind is too strong.** It beats solar on cost, land and night power at once, and turbines can stand wall to wall.
   This is the wave power complaint from the similar mods.
2. **Planter boxes packed together are an air filter.** 960 of them round a starter base shrink its cloud from 410 chunks
   to 61. This is the filter complaint. Boxes used for gardens are fine.
3. **Gardens clean no better than the dirt they replace,** and a flower carpet no better than plain garden grass.
4. **The rest is a fair sidegrade:** tracker, sun lily, wind pole, biogas and sun boiler.

## Power

### Each source by itself

| Source | Average kW | Lowest–peak kW | Full night kW | Tiles | kW a tile | Raw cost | Cost a kW | Red + green science to unlock |
|---|---|---|---|---|---|---|---|---|
| Solar panel | 42 M | 0–60 M | 0 M | 9 | 4.7 | 67.5 | 1.61 | 375 + 250 |
| Sunflower tracker, clear | 53.4 M | 0–60 M | 0 M | 9, or 18 with its room | 5.9, or 3.0 | 102.5 | 1.92 | 375 + 250 |
| Sunflower tracker, packed | 42 C, 45.8 M in a row of three | 0–60 M | 0 M | 9 | 4.7 | 102.5 | 2.44 | 375 + 250 |
| Sun lily | 126 M | 0–180 M | 0 M | 24, all water | 5.3 | 246.5 + 10 wood | 1.96 | 375 + 250 |
| Wind turbine | 165 C, 168 M | 30–300 M | 160 M | 9 | **18.3** | 163.5 | **0.99** | 820 + 685 |
| Timber wind turbine | 165 C, 168 M | 30–300 M | 160 M | 9 | **18.3** | 97.5 + 60 wood | **0.59** | 820 + 685 |
| Wind turbine 2 | 550 C, 560 M | 100–1000 M | 532 M | 16 | **34.4** | 330 | **0.60** | 2170 + 2035 + 475 blue |
| Wind pole | 16.5 C, 16.8 M | 3–30 M | 16 M | 4 | 4.1 | 15 on top of the pole | 0.91 | 245 + 120 |
| Biogas generator + 2 digesters | 540 net C | any, on demand | 540 C | 41 | 13.2 | 313.5 | 0.58, and 18 wood a minute | 425 + 290 |
| Steam: 20 boilers, 40 engines, 1 pump | 36,000 C | any, on demand | 36,000 C | 722 | 50 | 1,427 | 0.04, and coal | from the start |
| Nuclear: 2×2 reactors, no heat pipes counted | 480,000 C | any, on demand | 480,000 C | 1,633 | 294 | about 52,000 | 0.11, and fuel cells | 2275 + 2140 + 900 blue |

- The measured wind is 2% above the calculated one because nine days hold no whole number of its waves.
- Science is the total for the technology and all it needs, from an empty start.

### With the accumulators for steady power

Storage is calculated from each source's curve. Wind is loaded to 95% of its average: the last 5% would need almost twice the storage.

| Source | Accumulators each | Steady kW | Raw cost a kW | kW a tile, accumulators included |
|---|---|---|---|---|
| Solar panel | 0.84 | 42 | 1.89 | 3.4 |
| Sunflower tracker | 0.48 | 53.4 | 2.05 | 2.7; 4.1 in turns with solar panels |
| Sun lily | 2.5 | 126 | 2.23 | 12.5 of land, only for the accumulators |
| Wind turbine | 3.1 | 157 | **1.32**, timber 0.90 | **7.4** |
| Wind turbine 2 | 10.2 | 522 | **0.91** | **9.2** |

- Wind needs storage too. It is below 30% of full for 14% of the time, for up to 109 seconds at once.
- With steam as a backup it needs none, and its lead grows to that of the first table.

### Quality

Every source gains the same: ×1.3, 1.6, 1.9 and 2.5 (M for wind, tracker and solar panel; the lily holds a real solar panel).
Quality changes no ranking.

### The sun boiler, in orbit

One boiler makes 600 kW of steam over Nauvis, for a sixth of a turbine (C).

| | kW a tile | Raw cost a kW |
|---|---|---|
| Sun boiler + turbine | 21.8 | 0.36, and 1 water/s |
| Solar panel | 20 | 0.38 |

They stay level at every planet, as both follow the sunlight.

### Verdicts

| Source | Verdict | Why |
|---|---|---|
| Wind turbines, all three | **Too strong** | 4 to 7 times solar's power on the same land, at 37 to 61% of its cost, and at night. Nothing makes the player leave room |
| Sunflower tracker | Fair | Dearer than a panel, for 43% fewer accumulators. Only trackers shade, so a solar panel fits its gap |
| Sun lily | Fair | 18% dearer than panels with storage, and saves the land. The numbers can be confirmed |
| Wind pole | Fair | A small extra on a pole you need anyway. As a power field it is poor |
| Biogas | Fair, weak as power | Burns wood for what a boiler gives, minus 10% for the digesters. Its gain is fertilizer, no water, and a fifth of the pollution |
| Sun boiler | Fair | Level with panels in orbit |

## Clean air

### What one chunk takes up

A chunk is 32×32 tiles. Rates are calculated; the measured ones agree, 7% lower for tiles and trees because a
measured minute held 56 of the game's updates.

| A full chunk of | Pollution a minute | Against grass |
|---|---|---|
| Refined concrete, stone brick path, landfill | 0 | 0 |
| Overgrown refined concrete | 0.14 | 0.13× |
| Overgrown concrete | 0.28 | 0.25× |
| Grass pavers | 0.55 | 0.5× |
| Sand, red desert | 0.92 | 0.83× |
| **Grass, dirt, garden tiles of all five tiers, flagstone lawn** | **1.11** | **1×** |
| Water | 1.54 | 1.4× |
| Restored desert: grass and 19 trees (M) | 2.3 | 2× |
| Wild Nauvis, trees only (M, 1,024 chunks) | 1.8 on average, 5.5 in one of ten, 15.6 at most | |
| A garden with planter boxes just close enough to fill it: 16, one every 8 tiles | 9.1 | 8× |
| **240 planter boxes and 16 sprinklers** | **120** (118 M) | **108×** |

- One planter box takes 0.5 a minute, as much as 8.3 healthy trees or 463 tiles of grass.
- **It clears a chunk outright.** 240 boxes emptied a chunk of 50 pollution in under a minute (M).
- **Trees above 60 pollution** take far more for a while, as each loss of leaves eats pollution: about 300 a minute for
  256 trees at 400 (M). That is vanilla. Our healing lets a forest do it again after about 2 hours of clean air.
  How much that adds over a whole game is not measured.

### Does anything clean without its inputs?

| Check | Result |
|---|---|
| Boxes without water | Stop after 2 minutes (M) |
| Boxes above 60 pollution | Stop after 2 minutes, even with water (M). Since 2026-12-24 they clean nothing there from the start |
| Boxes in air that is already clean | Take nothing, and the statistics count nothing (M) |
| Boxes from saves before 0.0.26, never watered | **Still clean without water,** on purpose, until their first drink |
| Tiles and trees | Need nothing, as in vanilla |

### Against a base

| Machines (C) | Pollution a minute |
|---|---|
| Starter: 20 electric drills, 4 boilers, 35 stone furnaces, 15 assembling machines 1 | 450 |
| Mid-game: 60 drills, 22 boilers, 96 steel furnaces, 60 assembling machines 2, 4 refineries, 20 chemical plants, 7 pumpjacks | 2,000 |

To cancel all of it (C):

| | Starter | Mid-game |
|---|---|---|
| Chunks of garden, any tier | 407 | 1,808 |
| Planter boxes, if all stay green | 900 | 4,000 |

And how far the cloud reaches after 2 hours on grassland, with the boxes there from the start (M):

| Base | Round it | Polluted chunks | Boxes at the end | Boxes took a minute |
|---|---|---|---|---|
| Starter | Grass | 410 | | |
| Starter | 960 boxes, 4 chunks | **61** | All green | 376 |
| Starter | 1,440 boxes, 6 chunks | **29** | All green | 404 |
| Starter | 2,880 boxes, 12 chunks | **23** | All green | 423 |
| Mid-game | Grass | 1,475 | | |
| Mid-game | 2,880 boxes, touching the base | 1,454 | All dry | 51 |
| Mid-game | 4,800 boxes, a chunk further out | 1,396 | All dry | 212 |

960 boxes cost 7,680 wood and 3,840 stone bricks: much wood, no research, no power. The drying out is a good limit for a
big base. For a small one it never starts, as the boxes keep their own air clean.

### Worn land (2026-12-24)

What worn land did while it still ended in sand, and why it now ends in pale soil. The starter base on grassland for 3 hours,
the land worn as far as its air asks for (M):

| Land | Polluted chunks | Chunks above 60 |
|---|---|---|
| Never wears | 412 | 44 |
| Wears to sand, as it did | 413 | 44 |
| All of it sand, the most it could ever matter | 496 | 52 |

For bigger bases (C, a model that comes within 7% of the runs above): 2,000 a minute for 6 hours reach 1,708 chunks instead of
1,700, and 8,000 a minute for 8 hours 5,552 instead of 5,472. With Alien Biomes' values, wearing to soil leaves the starter base's cloud at 920 chunks.

| Top speed, km/h (M) | Grass | Soil | Sand |
|---|---|---|---|
| Car | 91.1 | 97.0 | 86.9 |
| Solar rover | 74.3 | 79.3 | 70.9 |
| On foot | 32.1 | 32.1 | 32.1 |

Alien Biomes also slows walking on sand to 80%.

### Can the player see it?

Yes, checked in the game's client:

- Factoriopedia shows "Pollution absorption: 1.11/m per chunk" for our tiles, as for vanilla's.
- The planter box shows "Absorbs pollution: 0.5/m".
- The pollution statistics list planter boxes with what they really took.

Since added: in the box's tooltip a limit for a whole chunk, what the box takes right now and whether its chunk is at the limit, and a table for clean air in `COMPARISONS.md`. Still missing: the flagstone lawn's "still cleans the air" doesn't say how little that is.

### With the limit in the mod

Measured again on 2026-12-23 (M), with at most 8 pollution a minute for each chunk's boxes:

| | Before | With the limit |
|---|---|---|
| One box, a minute | 0.5 | 0.5 |
| 16 boxes in a chunk | 8 | 8.0 |
| 240 boxes in a chunk | 118 | 8.0 |
| Starter base, 960 boxes in 4 chunks: polluted chunks | 61 | 410, as with grass alone |
| Starter base, 1,440 boxes in 6 chunks | 29 | 410 |
| Starter base, 2,880 boxes in 12 chunks | 23 | 408 |
| Mid-game base, 2,880 boxes | 1,454 | 1,473 |
| Mid-game base, 4,800 boxes a chunk further out | 1,396 | 1,470 |

Beside a base the boxes now end up dry, since they no longer keep their own air clean. So planter boxes start
gardens and no longer replace trees and distance.

### Gardens in a factory, since 2026-12-24

Gardens stopped above 60 pollution, and so did all gardens in a factory. Now they grow half as fast in air twice as dirty,
and so on (`scripts/garden-air.lua`). Both bases after 2 hours on treeless grass, everything built at the start (M). The
garden is what one watered box grew, of 112 tiles; the lawn is 256 tiles of garden grass, and how many of them bloomed;
pond and vines count their stages, of 4.

| Base | Where | Pollution | Garden, before → now | Lawn | Pond | Vines |
|---|---|---|---|---|---|---|
| Starter, 450 a minute | In it | 173 | 0, box dry → 112 | 0 → 256 | 1 → 3 | 1 → 3 |
| | Next chunk | 107 | 44, dry → 112 | 22 → 256 | 1 → 3 | 1 → 3 |
| | 2 chunks away | 79 | 112, dry → 112 | 150 → 256 | 2 → 3 | 2 → 3 |
| | 3 or more | below 60 | 112 | 256 | 3 | 3 |
| Mid-game, 2,000 a minute | In it | 880 | 0, dry → 109 | 0 → 54 | 1 → 2 | 1 → 2 |
| | Next chunk | 588 | 0, dry → 112 | 0 → 53 | 1 → 2 | 1 → 2 |
| | 3 chunks away | 371 | 24, dry → 112 | 13 → 219 | 1 → 2 | 1 → 3 |
| | 6 chunks away | 212 | 112, dry → 112 | 139 → 256 | 2 → 3 | 2 → 3 |

Boxes stay green in dirty air now, so they had to be kept from cleaning it again. The starter base's cloud (M), with boxes
packed in its four chunks and the 12 round them:

| | Polluted chunks | Boxes took a minute |
|---|---|---|
| Grass alone | 410 | |
| Boxes that clean as much slower as they grow (tried, dropped) | 331 | 95 |
| **Boxes that clean only up to 60 pollution, as before (in the mod)** | **409** | 10 |

## Proposed changes, in order

### 1. Turbines shelter each other (turned down)

A natural limit, like the tracker's shade: real wind farms space their turbines too. Recipes and ratings stay.

| | Now | Proposed |
|---|---|---|
| Wind turbine, steel or timber | Full wind anywhere | Each other turbine within 8 tiles takes 10%, down to 40% at least |
| Wind turbine 2 | Full wind anywhere | The same, within 12 tiles |
| Wind poles | | No change, and they shelter nothing |

Distances are from middle to middle. What that gives (C):

| Layout | Wind turbine | Wind turbine 2 | Solar panel |
|---|---|---|---|
| Spread out, 8 or 12 tiles apart | 165 kW, cost 0.99 a kW | 550 kW, cost 0.60 | |
| One row, side by side | 99 kW, cost 1.65 | 330 kW, cost 1.00 | |
| Packed field | 66 kW, cost 2.48 | 220 kW, cost 1.50 | 42 kW, cost 1.61 |
| Packed field, kW a tile | 7.3 (now 18.3) | 13.8 (now 34.4) | 4.7 |

- Turbines dotted through a base keep all their power, and the land between them stays free.
- Hovering a turbine would say how open its air is, as the tracker does for its sun.
- **Old saves:** a packed field would lose up to 60% overnight. I propose that turbines already standing keep full wind
  until they are rebuilt.

### 2. Planter boxes share the dirt in the air (approved, in the mod)

| | Now | Proposed |
|---|---|---|
| One box | 0.5 a minute | No change |
| Boxes in one chunk, together | No limit: 120 with 240 boxes | At most 8 a minute, as 16 boxes |

- A garden that fills a whole chunk needs a box every 8 tiles, so 16. It loses nothing.
- Eight a minute lies between a leafy wild chunk (5.5) and the densest forest found (15.6). The starter base's 12 chunks
  of boxes would take at most 96 of its 450 instead of 423.
- Everything else about the box stays: water, garden, looks and recipe.

### 3. Richer gardens clean a little more (optional, not taken up)

| Tier | Now, a minute for a chunk | Proposed |
|---|---|---|
| Garden grass | 1.11 | 1.11 |
| Flower meadow | 1.11 | 1.66 (1.5×) |
| Cottage garden | 1.11 | 2.21 (2×) |
| Flower garden | 1.11 | 2.76 (2.5×) |
| Flower carpet | 1.11 | 3.32 (3×) |

So 13 hours of growing show in the air, but a starter base would still need 136 chunks of flower carpet.
It is optional because pillar 3 says that beauty is the reward.

### Leave as they are

Tracker, sun lily (its numbers can be confirmed), wind pole, biogas, sun boiler, all paths and concretes, restored land and healed trees.
