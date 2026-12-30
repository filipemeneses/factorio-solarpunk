# Hot springs

A study for the backlog's "Hot springs", written 2026-12-22. Nothing here is decided or built.
**Measured** means tested in Factorio 2.1.28 with a throwaway mod. **Proposal** means a guess at a good number.

## In short

- **Recommended: B, Borrowed heat.** A rare spring gives hot water. An engine takes some of its heat for power, and
  the warm water has to flow on: to a bathing pool, sprinklers or anything else that uses water.
- One spring gives 900 kW day and night, as much as one steam engine. You can't build more springs.
- It needs no script for the power or the water, and springs can be added without moving anyone's ore.
- **The gap is smaller than we thought:** another mod already brings geothermal steam to 2.1.

## What exists already

| Mod | State | How it works |
|---|---|---|
| [Geothermal](https://mods.factorio.com/mod/Geothermal) | 29,500 downloads, last release May 2026, for 2.0 | Patches, wells and heat exchangers |
| [VTK Geothermal Vents](https://mods.factorio.com/mod/vtk-geothermal-vents) | 335 downloads, **for 2.1**, September 2026, works without Space Age | Fissures near ore give 165 °C steam. A pressurizer makes it 500 °C, for 23 MW |
| [All Da Power](https://mods.factorio.com/mod/AllDaPower) | 1,000 downloads, for 2.1 | A 3 MW building that needs nothing |
| [Geothermal Vents](https://mods.factorio.com/mod/Geothermal-Vents) | 28 downloads, for 0.18 | Vents and taps, 510 kW each |

- The ["bit too common" complaint](https://mods.factorio.com/mod/Geothermal/discussion/5a8657563af2a2000bc40778) is eight
  years old and came from Alien Biomes' huge volcanic areas. It is weak evidence about rarity.
- A player of VTK's mod [listed planets](https://mods.factorio.com/mod/vtk-geothermal-vents/discussion/6a5fe337295e9f5b3a085380)
  where free steam would take the challenge away: Fulgora (water) and Aquilo (heat, power and water).
- So plain steam from a hole is taken. What nobody offers is a spring worth visiting, and a use for the warm water.

## What real springs do

| Place | Figures |
|---|---|
| **Tsuchiyu, Japan** | 350 kW from 620 L a minute at 139 °C. The spring water then goes on **to the baths at 65 °C**. Its cooling water, warmed to 21 °C, raises shrimp and melts snow ([Environment Ministry sheet](https://www.env.go.jp/nature/onsen/pdf/jirei/07_tsuchiyu_onsen.pdf)) |
| **Chena, Alaska** | Power from water at only 74 °C, first 200 kW, later 400 ([OpenEI](https://openei.org/wiki/Chena_Hot_Springs), [US Energy Department](https://www.energy.gov/node/1032916)) |
| **Friðheimar, Iceland** | Greenhouses on 95 °C water, about 100,000 tonnes a year ([the farm](https://fridheimar.is/sustainability/)) |
| **Wairakei, New Zealand** | The warning: its geysers had [vanished by 1958](https://teara.govt.nz/en/geothermal-energy/page-5), after drilling (search excerpt) |
| **Rotorua, New Zealand** | Bores near the geyser were closed in the 1980s. Water levels rose again, though some geysers never came back (search excerpts) |

These small plants are **binary**: hot water boils a second liquid, which turns the turbine. The water itself is only
borrowed. The same heat is used again and again as it cools.

**Our usual ratio** of 45 times would make Tsuchiyu 16 MW, far too much for one spring. 900 kW matches a real unit of
20 kW, a very small one. *(Our arithmetic.)*

### What they look like

From about 25 photos on Wikimedia Commons:

- **The pool:** deep blue in the middle, turquoise, then a thin yellow-green ring and a wide **rust-orange** one, on
  cracked pale grey crust. [Example](https://commons.wikimedia.org/wiki/File:00_652_Hot_spring_in_Yellowstone_National_Park.jpg),
  [edge close up](https://commons.wikimedia.org/wiki/File:A_corner_of_Grand_Prismatic_Spring-1.jpg).
  The rings are living mats of microbes, and their colour follows the temperature.
- **Steam** is low, wide and white, and drifts sideways. It is no column.
- **Green grass comes right up to it**, as at [Deildartunguhver](https://commons.wikimedia.org/wiki/File:Deildartunga11.JPG),
  beside plain timber rails.
- **The machinery is humble:** a small shed, white lagged pipes with a mineral crust, rusty handwheels.

The orange and blue would stand out on Nauvis without looking alien. Our boardwalk and fence already suit it.

## What the game allows

| Question | Measured |
|---|---|
| Does a new resource move the ore in people's maps? | **Yes, if added the usual way:** iron went from 4,925 to 8,670 tiles on one seed. **No, in a placement set of its own:** ore, oil and uranium stayed identical, with and without Space Age |
| Do old saves get springs? | **Not by themselves**, not even in new land. Adding the setting when the mod updates fixes it, and only in unexplored land |
| Vanilla steam engine, by steam temperature | 95 °C nothing, 100 °C 510 kW, 110 °C 570, 120 °C 630, 165 °C and up 900 |
| Vanilla steam turbine | 110 °C 1,140 kW, 165 °C 1,800 |
| Can an engine run on hot water and give warm water back? | **Yes, new in 2.1, without a script.** 30/s at 90 °C went in, 30/s at 40 °C came out |
| What if the warm water has nowhere to go? | The engine stops and says its output is full |
| Does mining productivity raise a spring? | It would (30 → 45/s), but a tap can opt out. Tested |
| Space Age | Same results on Nauvis |

**Rarity**, on three seeds of 2.9 km² each, with a first guess at the setting:

| Seed | Springs | Places | Nearest to the start | Oil wells |
|---|---|---|---|---|
| 2002 | 2 | 2 | 410 tiles | 39 |
| 3003 | 2 | 2 | 490 tiles | 71 |
| 4004 | 8 | 3 | 560 tiles | 39 |

That is about one place per km², with one to five springs. It feels right, but three seeds are few. The map screen would
have the usual sliders, down to none.

**Not tested:** Alien Biomes, the map preview, other planets, and what hot water does in a vanilla boiler.

## Chosen: B, and what changed while building it

The user chose B on 2026-12-23. Measured with the real mod (tests `hot-springs` and `hot-springs-boiler`, and maps made
with and without it):

- **Ore:** the same in every tile with and without springs, on both setups, near the start and 2,400 tiles away.
- **Old saves:** springs come in unexplored land. A map made with springs switched off stays without them.
- **Rarity:** on seven seeds, one to three places within about 900 tiles, the nearest 381 to 561 tiles from the start.
- **Quality doesn't help a spring.** A legendary engine has room for the water of two and a half springs (2,250 kW), but
  on one it still makes 900 kW. So the proposal below of 30% more a level from the same water is dropped: the engine
  allows no such thing, and the spring stays the limit.
- **The warm engine goes before steam engines** (`primary-output`), after solar panels. Otherwise it would share the
  load with them and burn coal while the spring runs to waste.
- **Warm water saves fuel:** a boiler makes a fifth more steam from it for the same coal.
- **The pool is 7×7,** not 6×6: only an odd size has a middle for the pipe, so the engine lines up with it.
- **Cold water doesn't run the pool.** It would hide a mistake in the pipes.

## Three designs

### A. Steam cap

- **Find:** a steaming pool. **Build:** a 3×3 cap on it, then vanilla steam engines.
- **Gives:** 60 steam/s at 110 °C, so two engines at 570 kW: 1.1 MW a spring.
- **Limit:** gentle steam, so engines never reach full power. The place is fixed.
- **Leaves behind:** little. It is a pumpjack for steam.
- **Joins up:** hardly. Steam also serves coal liquefaction.
- **Art:** spring and cap. No script for the power.
- **For it:** the simplest, and all vanilla. **Against it:** VTK's mod does this already.

### B. Borrowed heat (recommended)

**Hot spring → spring tap → warm engine → warm pool, sprinklers or any other use of water**

- **Find:** a coloured pool in the land, with steam, seen on the map. It stays visible round the tap, and is as it was
  when the tap goes.
- **Build:**
  1. **Spring tap** (3×3): 30 hot water/s at 90 °C. No power needed.
  2. **Warm engine** (3×5): 900 kW from those 30/s. Out comes the same amount of ordinary water at 40 °C.
  3. **Warm pool** (about 6×6): stone and silver timber, steaming. It lets 30 warm water/s seep back into the ground.
- **Limit:** the engine stops if the water can't flow on. One engine per spring, and speed modules, beacons and mining
  research don't help. The spring itself never weakens.
- **Leaves behind:** a pale mineral rim that builds up on the pool over hours, as lilies come to the garden pond.
- **Joins up:** sprinklers take the warm water, so a spring can start a garden inland. Songbirds, benches, the boardwalk
  and the fence belong round the pool. You might sit in it, as on the bench.
- **By itself:** the rim grows and birds come.
- **Clear to set up:** hot spring water is a fluid of its own, so it can't mix with cold water by mistake.
- **Art:** four pieces, the most of the three. Scripts only for the rim, birds and sitting.

### C. Leave it be

- **Find:** the same spring. **Build:** nothing on it.
- **Gives:** warm ground. Gardens within 12 tiles grow 1.5 times as fast, as near a beehive.
- **Limit:** only there, and no power.
- **Joins up:** gardens, birds, benches. **Leaves behind:** the greenest garden on the map.
- **Art:** the spring alone. A small script.
- **For it:** the gentlest and cheapest. **Against it:** it doesn't answer the wish for power. It could be added to B later.

### The four questions

| | Joins up | Good limit | Leaves a trace | Acts by itself |
|---|---|---|---|---|
| **A. Steam cap** | No | Partly | No | No |
| **B. Borrowed heat** | Yes | Yes | Yes | Partly |
| **C. Leave it be** | Yes | Partly | Yes | Yes |

### Power beside the rest

| Source | Average | Pollution | Where |
|---|---|---|---|
| Solar panel | 42 kW | None | Anywhere |
| Wind turbine | 165 kW | None | Anywhere |
| Wind turbine 2 | 550 kW | None | Anywhere |
| Biogas generator | 600 kW | 2/min | Needs wood, fish or honey |
| **B: one spring** | **900 kW** | None | About one place per km² |
| Steam engine on coal | 900 kW | 15/min | Needs coal and water |
| **A: one spring** | **1,140 kW** | None | About one place per km² |

A place with three springs gives 2.7 MW with B: as much as 16 wind turbines or 64 solar panels. It suits an outpost or an
early base, and can't replace a power plant.

## Unlock and recipes for B (proposals)

- **Hot springs**, a technology after Fluid handling, earned by **walking up to your first spring**, not with science
  packs. It fits the wish for technologies by deeds, and the engine already allows it, as Gardening did until 0.27.0.
- **Spring tap:** 10 steel, 10 stone brick, 10 pipe, 5 gears.
- **Warm engine:** 8 engine units, 10 steel, 20 copper plate, 10 pipe, 5 green circuits.
- **Warm pool:** 30 stone brick, 10 wood, 5 pipe.
- **Quality:** more power from the same water, 30% a level like the biogas generator. Not tested.
- **Space Age:** Nauvis only. Free heat and water would spoil Aquilo and Fulgora.

## Build order, if B is chosen

1. Springs in the world, with old saves, and tests for ore that doesn't move.
2. Tap, engine and pool with placeholder pictures, so the setup can be played. *(Done.)*
3. The spring's look, then tap, engine and pool, in factorio-art. *(Done 2026-12-23, look and sounds approved. The tap's pipe moved to the middle, so all of it stands in one row. The first spring was flat and five tiles wide; vanilla's fluid resources are about 2.2 tiles with real relief, so it was made again in 3D. The engine follows small binary plants, which warm a closed loop of another fluid: evaporator, turbine with gearbox and generator, fan-cooled condenser, no flywheel and no steam let out.)*
4. Rim, birds and sitting.
