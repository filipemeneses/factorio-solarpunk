# How it works

What we found out about the game while building the mod, what the numbers rest on, and what the scripts cost. Each Lua file
explains itself in its comments, so this page only holds what belongs to no single file, or what would be too long there.
Everything was tried in Factorio 2.1.25 to 2.1.28 unless it says otherwise. *Calculated* and *simulated* mean that it was not.

[What the game does](#what-the-game-does) · [Where the numbers come from](#where-the-numbers-come-from) ·
[What has no item of its own](#what-has-no-item-of-its-own) · [What the scripts cost](#what-the-scripts-cost)

See also [lua-performance.md](lua-performance.md), [ups-study.md](ups-study.md), [balance.md](balance.md),
[hot-springs.md](hot-springs.md) and [krastorio-2.md](krastorio-2.md).

## What the game does

### Planets and where things may stand

- `pressure` and the other surface properties are defined in **base**: 1000 by default, as on Nauvis. Vulcanus has
  4000, Gleba 2000, Fulgora 800, Aquilo 300, space platforms 0. But `surface_conditions` need Space Age: base refuses
  to load an entity that has them. So they are set in `prototypes/compat/space-age.lua`.
- **Our usual limits:** 1000 exactly is Nauvis alone, 400 and more keeps a thing off Aquilo and ships, so it needs no
  frozen picture, 10 and more means "there is air to burn", so every planet but no ship.
- A script can put anything anywhere, whatever its conditions. The sun boiler and the garden dome report it with
  `created_effect`. The dome is then switched off (`scripts/right-place.lua`), and the boiler finds no sunlight.
- A machine with a fixed recipe works before its technology is known. The garden dome's script holds the craft back
  until then.
- Walls have no frozen state, so the timber fence and wall have snowy twins that a script swaps in. Heat nearby
  doesn't melt them.
- The game refuses a place off the ore by itself only for mining drills. For the culture tank a script puts something
  unseen in the way for one tick, right before the game builds: it refuses, and nothing is used up.

### Turning, blueprints and undo

- **The flag `not-rotatable` stops the whole blueprint** that holds such a thing from turning or flipping. So what
  looks the same from every side goes without it, and turns without a sound (`prototypes/quiet-turn.lua`). The garden
  pond, restoration port, sun boiler, sun lily, steam thruster, garden dome and the oblong retired machines still have
  it. `dev/tests/turning.lua` fails for any other square building that does.
- What is longer than it is wide can be built in four directions, but once built the game only turns it half round:
  half-moon, hedge arch, bench.
- The extra joints by which a planter box drinks from a turned collector sit on the box, as the game would draw pipe
  covers at the collector's.
- `graphics_variation` and four directions don't go together. So each look of the bench is a prototype of its own,
  while garden clutter holds look and side in the variation, and turns neither in the hand nor inside a blueprint.
- **Trees and plants can't be in blueprints or ghosts,** whatever their flags. A ghost tree is therefore a sapling
  with its tree's name in a tag.
- The game fires no event for a blueprint when the area holds only trees. With the copy tool it reports the hand
  again, and that is how the script knows. A cut's event looks like a copy's, so the script remembers who holds the
  cut tool.
- `send_pre_selection_events` reports each step of a drag, and lists all that is selected: 90 ms for 200×200 tiles
  full of belts and concrete.
- What a script swaps drops out of undo: hedges, benches, painted fences, and probably signposts (not tried). Undo
  after planting a sapling does nothing, as the sapling is gone.
- Planners only take vehicles that are on their list. The fallen bicycle counts as the parked one
  (`deconstruction_alternative`).
- A map exchange string leaves out a map's formulas and keeps their names. So what the dry start's noise expressions
  are called must never mean anything else: changed formulas get new names.

### One entity, several jobs

- **An entity has one collision box.** What people pass under stands on hidden solid legs or ends: both arches and the
  green bridge (`scripts/hidden-parts.lua`). The game doesn't know of those while it is being placed, so a script
  gives the bridge back to whoever builds it by hand where one doesn't fit.
- The engine keeps canopies apart with a collision layer of their own (`solarpunk_canopy`): four hidden frames that
  stop nothing but canopies' posts.
- A floor is drawn as its material alone, without a sprite over it. Moss and cracks on overgrown concrete are
  decoratives that the tile binds, as Space Age's platforms do. Only water clears them by itself, so a script does it
  for every other floor.
- A wall can't change its look, and no script can colour a wall or a gate. So every hedge look and every paint is a
  twin.
- The game picks a wall's variations at random, so every tile of the fence carries a post. It has one gate animation
  an axis, so each leaf is an entity of its own.
- A roboport takes no fluid. So the restoration port is a machine whose recipe turns water into nothing, one drone for
  each craft. A machine has slots only for what its recipe asks for, so the script lends it a bag of fertilizer for
  each craft. The info panel therefore names five times the real use.
- A furnace refuses a second kind of item while it holds the first. So the digester's recipes take one item each, or a
  mixed belt would jam. A full output slot would stop the gas, so the script keeps at most 50 fertilizer there.
- The engine passes a machine's own output on at once. So the digester's drum goes by how full the joined pipes and
  tanks are.
- The game draws fluid windows only for tanks and pipes. The collector's gauge is drawn by a script: changing its type
  would delete every collector in existing saves.
- A machine only burns fuel while it makes something, so the culture tank has a hidden recipe that takes and gives
  nothing. Once spoilage fills both its places the game still calls it "working", so the script looks into the food
  slot itself.
- Its speed is the drill's `local_effect`, which the game keeps apart from modules and beacons. A clone doesn't copy
  it.
- An item that sets down a mining drill with the tank's looks does turn red off the ore. But its info box then tells
  of a mining speed and area, and a better tank set over an old one lost what was in it.
- `healing_per_tick` would mend the living wall without a script, but it knows neither air nor fights, and gives a
  better wall the same points and not the same share.
- The game can't wire generators, thrusters or simple entities to circuits. So the planter box, pond, tracker and wind
  turbines have no connectors.
- A vanilla steam engine holds no fluid but steam, so biogas has a generator of its own. Petroleum gas has no fuel
  value, so biogas stays a fluid of its own.
- The recycler names its recipes after the product. Without `auto_recycle = false` a retrofit would replace the normal
  recipe and give back old machines.
- What no recipe makes counts as never unlocked, and no filter or request lists it. Honey, beeswax and grown garden
  tiles carry the flag `always-show`.
- A quality doesn't raise an electric energy interface's power. The scripts multiply by the quality's
  `default_multiplier`.
- A line in a tooltip that changes while the game runs costs about 10 µs to write, so it is only written when it
  changes.

### Light, pictures and sound

- Lights must be plain `additive`: with any other blend mode the game paints by day what should only shine at night.
- Pets are drawn and are no entities: walking cats in another mod got stuck on belts and in the player's way.
- The game sorts a script's drawing by its target. Birds and pets on furniture aim at the ground before it, with a
  picture lifted to the spot.
- The game plays a picture of an entity by its own clock, so a blow that must fall on time is drawn by a script (the
  quick charging post's claw). It also lights a pole in a network without power.
- `rendering.draw_light` with `players` lights a place for one player alone, at midnight as at noon. Nobody's clock or
  solar panel changes.
- `tall` on a prototype makes it see-through with the game's "Toggle visibility of tall entities". Its lamps still
  light the ground.
- A particle without a picture crashes the game, and one that starts on the ground never lands.
- A tile can't tell that water is near. So frogs are looked for by a script, at 4 random spots round each player once
  a second, at night.
- Decoratives cost nothing once they lie, but the game lays each up to half a tile beside its place.
- A tree that burnt stays dark for good. Its stage, gray stage, colour and shape don't clear it, a clone has it too,
  and no script can see it. Only a new tree is green.
- `tree_gray_stage_index` above 0 is the only mark of pollution: one wild tree in eight is thin by nature, and fire
  takes leaves but no colour.

### People, vehicles and trains

- The game doesn't get into a seat made in the same key press, nor always out of it. It leaves people in the middle of
  the bench, and enemies ignore the seat unless it is a military target.
- A cutscene can begin from a seat. The body stays in it, goes on crafting and gets its item back in the hand, but not
  its zoom. A cutscene can't change planets, and whoever dies in one has no time to come back unless a script sets it.
- A crash does weight × speed² ÷ `energy_per_hit_point`. That alone decides which speeds break a hedge: a car breaks
  one piece from 27 km/h and rolls through from about 40 to 45. With a foot on the gas it pushes through from any
  speed.
- `LuaSchedule.activate_interrupt` works whatever the conditions say. It puts the visit behind the stop the train is
  heading for, which would be skipped. The game runs straight through a stop without wait conditions.
- The game's own swap of two locomotives leaves the train in manual mode, loses the schedule of one without wagons,
  and couples trains that stand close. A robot's swap does none of that.
- A fuel multiplier costs no energy. So Electric traction makes trains quicker and uses less for the same trip.

### Space

- A thruster's push is its fluid's fuel value times `effectivity`, and it uses exactly its `fluid_usage` per inlet per
  tick.
- A platform's own solar multiplier is always 1. The sun boiler reads `solar_power_in_space` of the place and slides
  between two planets on the way.
- The sun boiler gives back the part of `crafting_progress` that the light didn't pay for, but always leaves a sliver:
  at 0 the game drops the craft and its water.
- A rocket silo with a smaller `lift_weight` is a launcher without a script. With both ready the game gives light
  orders to the launcher and heavy ones to the rocket by itself. While the launcher still packs, a rocket takes
  everything. The game has no switch against a player riding in a parcel.
- The launcher's first parcel must have flown off before a spare one is set up, or the game stops with an error. So
  the shutter waits a second.
- The engine keeps an empty or switched-off beacon in its count. So a resting journey tree has no beacon at all, or it
  would halve what its neighbour gives. Beacons are weakened by how many reach a machine, not by what each adds, so a
  tree's gift can't grow with it.

### Poles and wires

- Only a script can lay a wire of any length, and players can neither see nor cut it (`defines.wire_origin.script`).
  So offshore turbines join their substation, and the game itself carries the power. A large supply area would not
  tell sea from shore, and would join farms by accident.

### Help pages and menus

- In a simulation no chunk counts as generated until `set_chunk_generated_status` says so.
- A page can load the mod's scripts (`mods`) and run them sped up through their remote interfaces. To see a page
  without the mouse, make it the only `main_menu_simulations` entry of a throwaway mod.
- The map generator's own box for a resource always begins ticked, and the game refuses settings in its "Default"
  preset. So hot springs are a drop-down: two noise expressions with an `intended_property` of ours.
- Migration files run in text order, not version order. When several technologies become one, the game keeps only the
  state of the first, and `scripts/steps.lua` sees to the rest.
- When an update gives a technology a prerequisite that a save lacks, the game drops the progress of the research that
  runs at that moment. No script can bring it back.

## Where the numbers come from

Costs "in ore", shares of "the best other way", what a tile gives and what a factory saves are calculated with the
balance model. Its first round is [balance.md](balance.md).

### Restoring land

- **Restoration port, a full desert of 110×110 tiles:** about 50 minutes and 8.3 water/s. With fertilizer 25 minutes,
  half the water and 97 bags. A bag lasts five flights. One digester (3.6 bags a minute) nearly keeps up with one port
  (4 a minute).
- **Ten ports in a dead forest** of 28,000 trees: 0.11 ms of script a tick, 2.2 ms at most.
- **Nest slime** lies up to 14.6 tiles from its nest, so the port keeps 15 tiles away from a living one.
- **Half-moon:** at 5 stone and 15 minutes a field of 166 greened a port's land three times as fast as the port, for
  twice its price. At 10 stone and 30 minutes it costs four times a port. For a small plot it is still cheaper than
  the soil sprayer: 10 stone against 16 ore of tonic.
- **Solar rover's sprayer:** at full speed a strip 8 tiles wide, 169 tiles a second against 30 by hand, about 1,700
  tiles a canister against 150. At the hand's rate it would empty 12 canisters a minute for a strip under 2 tiles
  wide.

### Gardens, trees and air

- A starter base has 173 pollution in its own chunks, a mid-game base 880.
- **Planter boxes** share 8 a minute in a chunk. Packed wall to wall, 960 of them shrank a starter base's cloud from
  410 chunks to 61. Boxes that also cleaned above 60, in proportion, shrank it to 331.
- **Hardy plants** at 173 pollution, with growth at 4×, in 7.5 minutes: 39 flower meadow tiles without it, 256 at
  level 4. Three levels bring 87% of full speed there, level 4 all of it. 880 takes level 28.
- **Trees heal** a step in 12 minutes. The worst living tree is 10 steps down, so about 2 hours, and a few take 3.
- **Worn land** ends in the game's pale soils, which absorb as much as grass. Sand absorbs 17% less and slows a car
  from 91 to 87 km/h. On pale soil a car does 97.
- **A seed bomb** gives 7.4 trees on average (441 bombs). At 2 wood it gave back 12 times what it cost, so it takes
  10, or 5 tree seeds with Space Age.
- **Journey tree, how near a factory:** after an hour of 6×6 chunks with 2,000 pollution a minute, 2 chunks from its
  edge on a usual map, 9 on the bare desert of a dry start, and 2 again there once the land is grassed and planted.

### Dry start

Measured on 12 maps, the same with and without Space Age. Every other map comes out as before: tiles, trees and
settings within 192 tiles compared on four maps.

- **What there is:** 53 to 123 living trees on a ring of grass at the first lake, 26 to 45 tiles from the landing, 32
  to 588 dead trees within 300 tiles, 44,000 to 216,000 coal within 150 tiles, nests from 228 tiles.
- **Why a noise expression makes the wood:** with the sliders of the first trial no living tree stood within 300 tiles
  on 12 maps, and the landing brings 1 wood while a planter box needs 8. The sliders could only give a round green
  field of up to 2,400 trees. A script would have to know the preset, wait for the land and dodge ore, and the preview
  would not show it.
- **How dry:** fully up to 300 tiles, less and less up to 900. The moisture bias alone left some starts green.
- **Starting area 1.5:** with the ordinary one the smoke fed 13 times as many biters in two hours on one map and twice
  as many on another.
- **Half the absorption (`ageing = 0.5`),** the game's own value for a death world, on every planet of that game. Two
  hours of a base that grows steadily, on two maps, as ordinary map / dry start without it / with it:

| | Map 1 | Map 2 |
|---|---|---|
| Chunks under the cloud | 136 / 288 / 397 | 152 / 278 / 410 |
| First nest reached, minutes | 60 / 70 / 59 | never / 83 / 69 |
| Biters fed | 261 / 156 / 496 | 0 / 156 / 224 |

- On 12 simulated maps 29 to 533 biters are fed after two hours, 342 on the middle one, and no nest is reached before
  minute 52. The simulation leaves out that nests spread. With those held still in the game too, it counts a tenth too
  many on one map and more than twice too many on another.
- **Faster spreading was left out:** it thins the smoke over the base, so the land there looks cleaner.
- **Planting is worth more:** trees take up half as well, like the land, but a planter box keeps its full 0.5, so one
  box doubles what a bare chunk takes up.
- **The small wood outlives it:** after two hours beside that base every tree still stood, with a tenth to a fifth of
  the leaves gone.
- **How long it stays brown:** a scripted player had the first box after 4 to 5 minutes, the first green tile after 6
  to 7 and Gardening after 11 to 12, before Gardening took science. With a half-moon a minute from minute 15 on, 36%
  of the land within 50 tiles is green after an hour and 57% after an hour and a half.

### Power

- **Real figures times 45** set the balance of steam propulsion and the daisugi grove. That is the ratio the game's
  own thruster has to real engines.
- **Wind at sea:** 40 to 100% where the land has 10 to 100%. 5.6 MW on average, 9 accumulators for a steady MW where a
  land turbine needs 20. Without Space Age the turbine costs 1,150 ore and the substation about as much. Its steady
  power costs 1.7 times what nuclear's does, and a seventh of the next clean way.
- **Solar canopy:** a quarter more material than three panels in the open. When it opens, its power by day costs 0.65
  of the best other way, steady power 0.90. All of that is ground.
- **Daisugi grove:** real willow coppice gives 7 to 12 dry tonnes a hectare a year. At 2 kg a wood and 45 times that
  is 0.4 wood a minute on 7×7 tiles. It gives 2. Nine groves run a biogas generator and, with its digesters, draw 330
  kW of its 600, so 270 are left: 0.6 kW a tile, against 4.7 for solar panels. On 21×21 tiles they give 18 wood a
  minute, an agricultural tower 19.2, or 9.6 after replanting.
- **Solar kilns and furnaces** follow the sun since 0.13.0. Before, they smelted about 70% of the time on all five
  planets.
- **Solar foundry, against the best other way to melt the same ore:** 0.82 in the first factory on Vulcanus, 0.93 on
  Nauvis where nothing burns, 1.00 beside nuclear power. With the electric coils for the night 0.94 in place of 0.82,
  for 43% more metal a day. With one module slot it would be 0.87, with speed 3 it would be 0.90. It stays worth it on
  Vulcanus under all fourteen assumptions tried. On ships it would melt for 0.43 of the game's price, so it can't
  stand there.
- **Solar kiln from a stone furnace:** 0.86 of the normal price since it takes 5 stone bricks, 0.56 before.

### Steam propulsion

- **The sun boiler's steam is 315 °C.** At 500 a boiler and its share of a turbine gave 35 kW a tile above Nauvis,
  against 20 for solar panels. At 315 it is 22, and the thruster needs 300.
- **Steam needs a fuel value,** so the mod gives the game's steam 10 kJ unless another mod already did. Steam engines
  and turbines ignore it.
- **51 MN, half of a thruster,** from 20 steam a second. Flown in the game:

| Ship and trip | Steam thrusters | Thrusters |
|---|---|---|
| 137 t, Nauvis to Vulcanus | 2.8 minutes with one, 1.8 with two | 1.8 with one |
| 500 t, the same trip | 2.2 with four | 1.5 |
| 500 t, Gleba to Aquilo | 4.3 with four | 3.0 |

- A reactor with four heat exchangers and 20 steam thrusters flies exactly as fast as its twin with ten thrusters.
- **Why old engines keep 20.4 MN:** ships of 0.21.0 with two engines, flown five trips there and back, without walls
  or repairs. With six turrets none was lost at either speed. With four, none of 24 at the old speed and 8 of 12 at
  the new. With two, 9 of 24 and all 12. 96 ships of a 0.21.0 save flown with both versions had the same times and
  losses to the last digit.

### Trains

- **Solar locomotive:** 400 kW against 600, about 19% longer on a 960-tile trip with three wagons. Three wagons use
  about 10 MJ over 960 tiles, so the low battery interrupt goes off at 12 MJ.
- **Quick charging post,** four wagons of ore between two locomotives, at night, round trips an hour:

| Stops this far apart | 1,000 tiles | 2,000 tiles |
|---|---|---|
| Charging posts, trains told to wait 14 s | 31 | 22 |
| Charging posts, a charging stop near each end | 32 | 20 |
| Quick posts, 6.5 s at each stop | 35 | 23 |

- Loading plates takes 13 s, and there it brings nothing. 2 MW still runs short at 2,000 tiles, 8 MW brings not one
  trip more. Trains that charge at a stop of their own stand there for 8 s in place of 30.
- When measuring trips, put charging stops near the ends of the line. Trains turn back for one in the middle, which
  spoils the count.
- **The low battery interrupt** costs nothing measurable with 100 trains.

### Space Age machines

- **Electric launcher:** a parcel lifts a fifth of a rocket for a fifth of its processing units and low density
  structures. With 8 of each in place of 10, five parcels would have been the cheaper rocket. 1,000 scrap give on
  average 20 processing units, 10 low density structures and 70 solid fuel, which is enough for one parcel. With
  launches, a parcel leaves every 71 s, so 1,000 kg every 354 s, where a silo takes 150. With four productivity
  modules 3 in each, 554 and 266. Three launchers cost 882 in the balance table, a silo 1,210, but draw 60 MW. With
  productivity a parcel can be done half way through the packing, and then the cells jump to full.
- **Lightning flowers** drew bolts off the chests beside them, which took 85 in place of 228, until the flowers got
  the game's own exemption. They rest four seconds after a flash, or a lightning collector nearby makes them flicker
  all night.
- **Feeding mycelium:** ten biochambers made as much as with a belt and an inserter each, also with four speed
  modules 3. A dead farm ran again after 4 minutes. A tenth for itself is about what a belt loses to rot when it runs
  full.
- **Culture tank:** 361,620 copper ore under 45 drills were gone in 3.2 hours in place of 10.1, before the culture had
  to spread, which takes two to three minutes. Without it, two starting patches gave less than half their first pace
  for 61 and 67% of their time. The +40% multiplies with mining research and adds to speed modules: beside three of
  level 3 it is worth 16%.
- **Nutrients from fruit:** one from one. At three from one a single machine eats so few that they rot in it until it
  stops for good. An orchard tree with bees feeds one culture tank, five feed a biochamber.

### The journey tree

Calculated, for a factory of 60 packs of each colour a minute:

- **What it saves:** one tree 7% of the factory's ore before its price, and 4% at 120 packs a minute. All trees that
  pay save 12%.
- **Without Space Age** the dome goes to orbit with 4,000 space science packs, about 279,000 ore or five launches. All
  trees that pay then save 14% by ore and 9% by room, against 12% and 7% with Space Age. One tree saves 12% before its
  price there, as nothing has productivity of its own. With 1,000 packs all trees saved 22% and 13%. 7,000 would match
  Space Age, but each launch after the fifth takes off only about 1%.

## What has no item of its own

[ITEMS.md](../ITEMS.md) describes everything that can be built. These have no item:

- **Land health:** from 60 pollution in its chunk on, grass dries to brown and then pale soil, in about 4 hours at
  1,200. It grows back in about 2 hours of clean air.
- **Tree health:** trees greyed by pollution get their colour and leaves back in about 2 hours of clean air,
  everywhere. Dead, burnt and naturally thin trees stay as they are.
- **Birdsong:** near a garden of 25 tiles or more, each tier has a bird of its own, and richer tiers sing a little
  more often. Birds stop as dusk starts, at darkness 0.0 to 0.2. The first night voices, the crickets, come in at 0.3
  to 0.4, the birds of the night once it is properly dark, and frogs where a garden meets water.
- **Low battery interrupt:** a train with an interrupt that has the charging post's icon in its name goes to charge
  below 30%, and then carries on with its route. It stays on its route when no stop is in reach or free.
- **Pets:** a stray comes to a player with 25 garden tiles near. It can't be hurt, blocks nobody, and stays on Nauvis.
- **Achievements:** a wild swarm moves into a beehive, a garden grows its first flower carpet, a stray becomes yours,
  a port restores all of its land (at least a quarter of it bare at first), and a secret one.

## What the scripts cost

Times are for a tick unless it says otherwise. A tick at full speed has 16.7 ms. The rounds of
[ups-study.md](ups-study.md) are newer where they overlap.

| What | Cost |
|---|---|
| 1,000 planter boxes with sprinklers | 35 µs in their first two minutes of water, 0.19 ms while all grow gardens at once |
| Garden growth, 100 full chunks | 0.1 ms at most |
| Land health, 1,250 or 9,800 chunks under a cloud | 3 µs settled, 9 µs while all change |
| Tree health, 1,600 chunks of dense forest all healing | 6 µs, 1 to 2 µs at rest, 58 bytes a chunk in the save |
| Birds on 1,700 fence pieces, 272 benches and 96 canopies in view | 4 µs |
| Birds in the woods, with cars about | 2 µs at most, and 4 µs for each tree felled by hand |
| Frogs, for each player, at night | 0.3 µs |
| A pet that runs | 0.03 ms |
| Spraying | 15 µs for each player, 40 µs for each rover |
| A charging cable in motion | 0.08 ms |
| 1,000 sun boilers | 0.19 ms |
| 500 living walls that mend | 4 µs |
| 30 feeding mycelia with 300 biochambers | 6 µs |
| 16 culture tanks with 1,600 drills | 0.15 ms, and 0.1 ms while a tank is in the hand |
| Looking back, for each film, measured on a Mac | 0.012 ms, and 0.33 ms once when it starts |
| 1,000 beehives | 44 µs, and 40 to 87 µs once for each new one |
