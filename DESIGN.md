# Solarpunk — design

> Working title. Internal mod name: `solarpunk`. Prototype prefix: `solarpunk-`.

A Vanilla+ mod that gives Nauvis a hopeful, green, solarpunk layer: gardens, wind and sun,
repair and reuse. It runs on Factorio 2.1, with or without Space Age.

## Philosophy

**The mod makes the world more hopeful, and it never tells the player they are doing it wrong.**
It adds more ways to build and more beauty, and the player decides what kind of engineer to be.
Fighting biters, avoiding them, or playing in vanilla peaceful mode is the player's call. The mod
takes no side.

### Pillars

| Pillar | Design rule |
|---|---|
| **1. Hope, not guilt** | No new penalties, guilt meters or "damage done" stats. Every feedback loop is positive: things grow, bloom and light up. |
| **2. Every path is valid** | The vanilla path keeps working exactly as it does now. Solarpunk options are sidegrades with their own appeal, never mandatory. There is no moral score and no good or evil labels. |
| **3. Beauty is the reward** | Green building pays off mostly in how it looks and sounds, not in output numbers. |
| **4. Technology and nature together** | Buildings carry greenery, power is renewable and charming, and gardens are part of the factory. |
| **5. Care and repair** | Things last, get repaired and feed back into production, and nothing is wasted. |

### The test for any new idea

> Does it add beauty, hope or a new option, without taking anything away from players who ignore it?

## Decisions

| Date | Decision |
|---|---|
| 2026-12-19 | **Scope: Vanilla+ layer.** Add to vanilla chains, never replace them. Roughly 10–15 entities and 8–12 techs. |
| 2026-12-19 | **Base + Space Age.** The mod runs on base 2.1 alone. Space Age and Recycler are optional dependencies that unlock extra content. |
| 2026-12-19 | **Biters stay vanilla.** No changes to biter behaviour, expansion or evolution. |
| 2026-12-19 | **Optimistic philosophy with moral freedom** (see above). |
| 2026-12-19 | **Custom art from the start**, not tinted vanilla. Asset list in [art/README.md](art/README.md). |
| 2026-12-20 | **Art style: Factorio's own industrial look, mixed with solarpunk. No Art Nouveau.** Everything should look like something the engineer could build with Nauvis tech. Ornate Art Nouveau would read as alien technology. See [art/README.md](art/README.md#style). |
| 2026-12-20 | **The windpump stays out of the mod.** Its art lives on in the factorio-art repo only. |
| 2026-12-20 | **Four art pieces join the mod as working buildings:** lamp-post pole, wind pole, solar furnace and solar rover. Stats and recipes are placeholders, and each unlocks with the vanilla technology of the thing it extends. The lamp-post lantern is the pole's own light (no hidden lamp, no power draw). The solar furnace and rover need no fuel; the furnace rests at night. |
| 2026-12-20 | **The solar rover carries a battery that never strands you.** The canopy charges it by day and the rover drives on that charge. If it runs flat at night, the rover carries on at reduced power (about half speed) until the sun is back. A charge limit that stops the rover would be a penalty, so there is none. The rover gets its own small technology after Solar energy, Battery and Electric engine, so it arrives with blue science. |
| 2026-12-20 | **Both wind turbine tiers join the mod.** They follow the wind pole's one shared wind, so every wind machine rises and falls together, from a tenth of its rating in a calm to the full rating. Each tier has its own technology, because tier 1 needs concrete and tier 2 needs electric engines, which the vanilla power techs don't require. With Space Age they need 400 hPa, which keeps them off Aquilo, so they need no frozen art. |
| 2026-12-20 | **Gravel path.** Chosen from Gemini concepts fed vanilla tiles at game scale, with three more paths (flagstone lawn, stone brick path, grass pavers) still being tuned outside the mod. In game beside vanilla it first read flat and borrowed dirt's edge, so it draws its own: a ragged edge that spills chips onto the ground beside it, as an ore patch thins out. Beside vanilla it then lacked texture and thickness: vanilla's cobbles and concrete seams show height by a lit north-west rim and a dark south face over grainy, mid-tone ground (FFF-214, FFF-227). It now takes a harder light and finer grain, measured against dirt's and stone path's spread of light and dark. Art from the factorio-art soil kit's paving and edges. |
| 2026-12-20 | **Overgrown concrete and overgrown refined concrete, without changing vanilla concrete.** Each tile is vanilla's own concrete material with our decals (mould, cracks, moss, grass) scattered over it, and merges with concrete as hazard concrete does, so a base can let parts of its floor go green. A tile sprite over the material would have been simpler, but the game draws a floor's material alone (tested in 2.1.25), so the detail goes on as decoratives the tile binds, as Space Age's platforms do. Changing vanilla concrete itself (every concrete floor greening) stays the alternative; it would take something away from vanilla. |
| 2026-12-20 | **Two solar furnaces, like vanilla's stone and steel pair.** A new 2×2 solar kiln keeps the stone kiln under a lens: crafting speed 1, cheap, unlocked early by Lamp. The 3×3 solar furnace is rebuilt in reclaimed steel (an old storage tank cut down and patched, its firebox in the same blue-grey) and gains two module slots, no beacons, like the electric furnace. It keeps its prototype name and size, so saves that already have it need no migration. |
| 2026-12-20 | **Gardens grow.** Only garden grass is crafted; the four richer tiers grow from it in clean air, in patches, each tier three times slower than the last, so a garden keeps changing over a whole playthrough. In dirty air growth waits and never goes back. A mined tile gives its own tier, so players can still lay the flowers they like where they like. |
| 2026-12-20 | **The planter box is decoration that reacts to the air.** It lost its pipes, water and power. It absorbs a little pollution, dries out in dirty air and always recovers by itself. This is the one place where pollution shows on something of ours: it follows how vanilla trees wither, costs the player nothing and has no meter or warning. |
| 2026-12-20 | **One rule for clean air: up to the pollution where vanilla trees start to lose leaves** (60, read from the map's settings). Planter boxes and gardens share it, so players can read it off the trees. |
| 2026-12-20 | **The rainwater collector stays, as a water source.** It used to feed the planter boxes. It now gives a trickle of water to any pipe inland. |
| 2026-12-20 | **The rainwater collector stays a crafting machine; a script draws its gauge.** The engine draws fluid windows only for storage tanks and pipes. As a storage tank the collector would get that window, but a script would have to make its water, and changing its type deletes every collector in existing saves (tested in 2.1.25). |
| 2026-12-20 | **The restoration port turns desert into grassland for good.** Its own drones water and plant a roboport-sized area (110×110). It is a new building that leaves the vanilla roboport alone, and its drones never join a robot network. The land becomes vanilla's own soil and grass, so it is real ground, in a natural mix of green and dry patches with small groves. Gardens stay the place for flowers. The green stays when the port moves on, and players keep desert by placing the port away from it. Fog nets, a spray cannon and real roboport robots were considered first. |
| 2026-12-21 | **"Restored land needs its port" is a map setting, off by default.** A player asked for desert that takes land back. By default the green still stays for good, so nobody loses land without asking for it. With the setting on, only a standing port counts, working or not: rules about lakes, rain or power would add many edge cases and be hard to read in the game. The loss is slow on purpose: an hour's wait, then about 10 hours for a full area, which takes a port 50 minutes to restore. |
| 2026-12-20 | **Leave the main menu alone: no theme song, menu music or menu scenes.** Changing the main menu takes something away from vanilla instead of adding to it, which is overhaul territory. A theme track was generated and then dropped. |
| 2026-12-21 | **The solar locomotive runs on charged stops, not on free sunlight.** A roof could never pull a train, so the grid does the work through charging posts and the 20 kW roof only stretches a charge. It is slower than the locomotive (400 kW against 600 kW, about 19% longer on a 960-tile trip with three wagons) in return for no fuel and no smoke. A flat battery means a crawl, never a stranded train. Chosen from concepts as the "moulded kingfisher": round plastic shapes that take the player's colour, worn and mossy like the rest of the mod. |
| 2026-12-21 | **The solar locomotive grows through research, called Electric traction.** Vanilla trains grow through better fuel and braking force research; ours has no fuel to improve, so three levels (blue, purple, yellow science) speed up every solar locomotive at once, up to 2× acceleration and 1.15× top speed. That ends a little behind rocket fuel, so it stays a sidegrade. The levels carry no extra drain: a fuel multiplier costs no energy in the engine (measured in 2.1.25), so a quicker train uses less for the same trip. Battery packs, launch posts, faster posts, an equipment grid and a second locomotive were considered. |
| 2026-12-21 | **Dead trees: the seed bomb heals, the restoration port replaces.** The bomb is the early tool by hand, the port automates it. Without Space Age replacing is free and gives no wood: the old tree pays for the new one, or pollution would make endless free wood. With Space Age each tree takes a seed and leaves its wood in the port, and both wait for Tree seeding, after Gleba, so the expansion keeps its progression. The port works in dirty air too, so a forest can be kept alive beside a factory. It never fells a tree it can't replace, and alerts only if it has been given seeds before. A tree counts as dead from 11 steps of withering (`scripts/dead-trees.lua`): fully withered trees often keep a few grey leaves. Ten ports replanting at once in a dead forest of 28,000 trees take 0.11 ms of script a tick, 2.2 ms at most (measured 2026-12-21). |
| 2026-12-21 | **The timber canopy stands on one post.** The user picked a diagonal lattice with skylights, after Melbourne's Anzac Station, over a post-and-beam grid (Osaka's Grand Ring) and curved waffle parasols (Seville's Metropol Parasol): it covers the least of what is under it. One solid post per 6×6 section, instead of four at the corners, needs no script and no hidden obstacles, and lets the player choose whether the roof spans a track or stands beside it. Silver-grey on top, honey on the sides, and aged where real timber ages: short splits at the beam ends, moss at the joints and the foot of the post, faint rust at the bolts. Nothing is broken or missing, so it looks cared for. |
| 2026-12-21 | **Timber boardwalk and pier.** Chosen by its look from three concepts drawn over real ground in game (honey, silver-grey, silver-grey mended with new boards): the mended silver, which stands out from Nauvis's dirt, does not read as concrete and shows care and repair. The boards then got split ends, cupping and moss at the joints, since straight, even ones looked new; nothing is broken or missing. Over water it is a tile of its own that nothing can be built on, or 1 wood would do the work of landfill. Mining it gives the water back. |
| 2026-12-21 | **A timber wind turbine joins as a third turbine, chosen for its look.** The user picked the stave tower, a tube of curved laminated panels after the real one in Skara, over a timber lattice and a shingled mill. It has the Wind turbine's size and power and comes with the same technology: a sidegrade that trades steel and concrete for wood. The wood is one fixed weathered finish: mostly silver, still honey under the head, with a few newer boards as repairs. It doesn't age over time. A porch and a flower bed were tried and dropped. The existing turbines don't change. Its 400 hPa condition keeps it off Aquilo and out of space, so it needs no frozen or space art. |
| 2026-12-22 | **A timber bench, slatted and with a back.** The user picked it from three concepts shot in game, over half a split log, which was the easiest to take for a table, and a seat joined to a flower box. It is pure decoration for the canopy, the boardwalk and the planter boxes: no power, no script, and the character can't sit on it. Seen from the side its back is drawn more reclined, or it would be only a thin edge. |
| 2026-12-22 | **A low timber fence and gate, for looks before defence.** The user picked post and rail over a picket fence and a woven hurdle, from three styles rendered in game. It is weak on purpose: 50 health and no resistances, so stone walls keep their job, and biters walk up to it without attacking it. It is cheap and there from the start, like the paths it edges. It stands on Aquilo, under snow, but not on space platforms. |
| 2026-12-22 | **The timber gate swings on hinges.** At first it lay down flat, which works at any width with one picture. The user saw it open and turned it down: a wooden gate doesn't drop to the floor. Now one leaf closes a single tile, and a pair hung on the outer posts closes two to four, so nothing stands in the middle. From five tiles on it is several gates side by side, with a hinge post between them that people and trains pass through: the user preferred that to leaves longer than 2 tiles. Leaves always open north or east, whichever side you come from. |

### Non-goals

- Changing biters, adding pollution penalties, or adding any moral scoring.
- Changing or removing vanilla recipes and technologies.
- New planets or a full overhaul.

## Features

Status: 💡 idea · 🚧 in progress · ✅ done

### Base game (MVP)

| Feature | Status | What it does | Implementation notes |
|---|---|---|---|
| Seed bomb capsule | 🚧 | Throw it to bring dead trees on Nauvis back to life, or to plant trees on open ground, 5–10 in all. Available from the start for 2 wood and 5 garden grass. With Space Age it comes with Tree seeding, for 5 tree seeds and 5 garden grass | The impact scatters leaves and pollen and tries up to 40 positions within five tiles. Space Age uses the native tree seedling and growth cycle. Base and Recycler spawn mature trees. |
| Garden tiles, five tiers of rising variety: garden grass, flower meadow, cottage garden, flower garden, flower carpet | 🚧 | Floor you can lay down that absorbs pollution, looks solarpunk and grows. All five tiers are in the mod. Only garden grass is crafted (placeholder recipe: 10 from 1 wood, from the start). The rest grow in clean air: a 16×16 lawn is mostly meadow after ½ hour, cottage garden after 2, flower garden after 5 and flower carpet after 13 | `scripts/garden-growth.lua` works by quarter chunk, one every 10 ticks (about 0.1 ms a tick at most, measured on 100 full chunks). A tile's chance to grow rises with each side that touches a richer tile, which makes the patches. `set_tiles` keeps the ground under the garden. Map setting `solarpunk-garden-growth-speed` (0 to 100), and a remote interface `solarpunk-gardens` that sets it. Birds sing over them: see Birdsong. Next: `walking_speed_modifier` |
| Garden paths: gravel path | 🚧 | Floors for walking and driving through a garden. The gravel path is in the mod; a flagstone lawn, a stone brick path and grass pavers are still being tuned. Placeholder recipe: 1 stone for 2 gravel path, from the start | `TilePrototype.walking_speed_modifier`, `vehicle_friction_modifier`. Its own transition (`overlay_layout` and `mask_layout` over the kit's edge sheets). Shore, sounds and layer group from `dirt-4`. Layer 92 (natural), used by no other tile, Space Age's included |
| Timber boardwalk, timber pier | 🚧 | Plank floors with a raised dark trim: the boardwalk on land, the pier on water with pilings along its edge. Both walk and drive like stone path, and R turns the planks. Buildings stand on the boardwalk, not on the pier, which people, vehicles and biters can cross. In the mod. Recipes from the start, confirmed by the user: 1 wood for 2 boardwalk, 2 wood for 1 pier | Four tiles in the artificial group, layers 39–42 (frozen 43–44): a north-south and an east-west one each, linked by `next_direction` and joined without a seam by `transition_merges_with_tile`. Planks are `material_background` textures of 8×8 tiles, the trim an overlay-only transition, the pilings the transition toward water. The pier has shallow water's collision mask, landfill's `tile_condition` (copied in data-updates, after Space Age adds its own) and `fluid` water, so an offshore pump facing it still draws. On Aquilo the boardwalk freezes away from heat (`frozen_variant`, Space Age only): snow drifts over the boards and a frosted trim. The pier needs no frozen look, since like landfill it cannot be laid on that sea. Footsteps are its own: 11 on bare wood, 11 on frozen wood |
| Timber fence, timber gate | 🚧 | A low post and rail fence that stops people and vehicles, with a gate that opens for people, vehicles and trains. 50 health, no resistances. In the mod. Recipes from the start, chosen by the user: 1 wood for 2 fences, 2 wood and 1 iron plate for 1 gate | A `wall` and a `gate`. A `visual_merge_group` of its own keeps the fence from joining stone walls, while each gate joins both kinds. The game has one gate animation an axis, so each leaf is an entity of its own, drawn whole by the tile at its post; the tiles between draw nothing. `scripts/timber-fence.lua` deals out these parts again whenever a gate in the row is built or goes. The game draws open gates under people and vehicles. Every tile carries a post, since the game picks variations at random. Walls have no frozen state, so on planets where buildings freeze `scripts/timber-fence.lua` swaps each piece for a snowy twin, which mines back to the normal item; heat nearby doesn't melt the snow. Space Age requires pressure ≥ 10 |
| Overgrown concrete, overgrown refined concrete | 🚧 | Concrete and refined concrete with mould in their seams, cracks, moss and grass coming through. Each walks and drives like its floor and joins it seamlessly; the moss absorbs a quarter (an eighth for refined) of grass's pollution. Placeholder recipes: 10 concrete + 2 garden grass, 10 refined concrete + 1 garden grass, for 10; unlocked by Concrete `variants.material_background` is vanilla's own `concrete.png` / `refined-concrete.png`, referenced from `__base__`; `bound_decoratives` scatters our decal (an `optimized-decorative`, 32 tile-sized sprites, `target_count` 900 / 500 a chunk) as the tile is built. `scripts/overgrown-concrete.lua` clears the decals when the tile is mined or another floor is laid over it (only water clears them by itself). `transition` is hazard concrete's mask-only transition and `transition_merges_with_tile` the floor, so the floor's kerb frames both. Layers 14 and 18: one above their floor and under its kerb, as hazard concrete's |
| Lamp-post pole | 🚧 | A timber electric pole with medium-pole reach and a warm lantern that lights the ground at night. In the mod. Placeholder recipe (4 wood, 1 small lamp, 2 copper cable), unlocked by Electric energy distribution 1 | `ElectricPolePrototype.light` and `active_picture`, both drawn only into the light map, while the pole is wired to a network. No script and no power draw |
| Wind pole | 🚧 | A big electric pole with a small rotor that adds up to 30 kW, rising and falling with the wind. In the mod. Placeholder recipe (1 big electric pole, 5 gears, 10 copper cable), unlocked by Electric energy distribution 1 | `scripts/wind-pole.lua` places a hidden `electric-energy-interface` (the rotor, which draws the animation) on each pole and sets its output every second from one shared wind: three slow sine waves, no random numbers. Space Age compat adds a `pressure` condition, so none on platforms |
| Solar kiln | 🚧 | A 2×2 stone kiln under a sun-tracking lens that smelts by daylight at stone-furnace speed, with no fuel and no pollution, and rests at night. In the mod. Placeholder recipe (10 stone brick, 5 iron, 5 copper, 2 gears), unlocked by Lamp | Same as the solar furnace. Its art is the 3×3 stone kiln scaled by 2/3 (factorio-art `examples/solar-kiln`) |
| Solar furnace | 🚧 | A 3×3 furnace of reclaimed steel (a cut-down, patched storage tank) that smelts by daylight at crafting speed 2 with two module slots (no beacons), with no fuel and no pollution, and rests at night. In the mod. Placeholder recipe (10 steel, 10 stone brick, 10 copper, 5 gears), unlocked by Solar energy | Void energy source. `scripts/solar-furnace.lua` checks each surface once a second; at `darkness` 0.5 and above it sets `disabled_by_script` and a "Waiting for sunlight" `custom_status` on both furnaces. Space Age compat adds `solar-power` ≥ 1 and `pressure` ≥ 10 conditions: every planet, no platforms. On Aquilo both freeze unless heated (`heating_energy` 50 kW for the kiln, 100 kW for the furnace, as the electric furnace) and show their `frozen_patch` |
| Bicycle | 🚧 | An early vehicle with no fuel: 39 km/h on grass (walking is 32), 62 on gravel path, 79 on concrete. 10 basket slots, 100 health, no gun, a lamp, and it doesn't scare songbirds. The frame has the rider's colour. A crash hurts only the bicycle: 5 health at grass speed, 20 on concrete. Placeholder recipe (5 gears, 8 iron sticks, 4 iron plates, 4 wood, 2 s), unlocked by Cycling (Logistics, 30 red) | A car with a void energy source. Three prototypes: parked, ridden (so the rider shows) and fallen, for a rider who leaves at over 11 km/h. `scripts/bicycle.lua` swaps them as a player gets on or off. The fallen one has high friction, so it skids to a stop in under a second and lies there until someone gets on. The script also sets `friction_modifier` 2 on rough ground every 6 ticks. Any floor players can lay counts if its vehicle friction is below 1.35, landfill too. `energy_per_hit_point` 1e8 makes the game's crash damage, equal for both sides, too small to count. The script reads the crash's energy from `on_entity_damaged` (filtered to bicycles), takes the bicycle's health and plays the crash. It also plays getting on and off. All of them need gravity, so no space platforms, and vehicles have no frozen look on Aquilo. Test: `bicycle` |
| Solar rover | 🚧 | An open-frame buggy that never needs fuel: its canopy charges a 12 MJ battery by day. If the battery runs flat at night, it runs on reserve at a quarter of its power, about half speed. Slower than the car (100 kW against 150 kW), 40 trunk slots, no gun. In the mod. Placeholder recipe (5 steel, 1 solar panel, 8 batteries, 8 electric engine units, 2 s), unlocked by its own tech (Solar energy + Battery + Electric engine, 100 red, green and blue) | A car whose burner takes no items (`fuel_inventory_size = 0`). `scripts/solar-rover.lua` keeps a hidden charge item burning and, every 10 ticks, adds 200 kW times the sun: darkness, the surface's solar multiplier and the planet's `solar-power`. The motor drains it, and the car's fuel bar shows it. Charge never drops below 5%: there, `effectivity_modifier` 0.25 and an "On reserve power" status until the sun lifts it to 10%. Electric-motor sounds are provisional picks (candidate 1 of each) |
| Solar locomotive and charging post | 🚧 | A battery locomotive (400 kW, 40 MJ) that plugs into a charging post (up to 1 MW, also a medium pole) at each stop. Roof 20 kW, braking returns a third, and a flat battery crawls on. In the mod. Placeholder recipes (20 electric engine units, 20 batteries, 10 advanced circuits, 2 solar panels; and 1 medium pole, 5 plastic, 10 copper cable, 5 electronic circuits), unlocked by their own tech (Railway + Solar energy + Electric engine + Battery + Advanced circuit) | `scripts/solar-locomotive.lua` moves the charge as burning fuel, draws the cable, plug and gauge, swings the cable to the train and back (about 0.08 ms a tick for each cable in motion, nothing at rest), and gives each post a hidden power interface. Posts don't reach trains on elevated rails. Not tested yet: multiplayer, blueprints built by robots |
| Electric traction | 🚧 | Three research levels for every solar locomotive a force owns: 1.25×/1.05×, 1.5×/1.10× and 2×/1.15× acceleration and top speed. In the mod. Placeholder costs: 200 red, green and blue; 300 with purple; 500 with yellow | One hidden charge item a level, with its fuel multipliers. `scripts/solar-locomotive.lua` looks up each force's level every 10 ticks and swaps the item, keeping the charge. Braking gives back a third of what the motor spends at that level |
| Planter box | 🚧 | A 2×2 raised bed after Automation 2, with no water or power. Absorbs 0.5 pollution/min. Above 60 pollution in its chunk it wilts (half as much) and after 2 minutes is dry (none); in clean air it is green again in about 2 minutes. Placeholder recipe (8 wood, 4 stone brick) | A `simple-entity-with-owner` whose three looks are graphics variations. `scripts/planter-box.lua` keeps each box's water, absorbs with a negative `LuaSurface.pollute` and visits 120 boxes a second at most. Up to 0.0.8 it was an assembling machine: a JSON migration renames those to a hidden prototype and the script replaces them. Space Age requires pressure ≥ 400 |
| Timber canopy | 🚧 | A 6×6 section of see-through lattice roof on a 1×1 post, for train stops, charging posts and paths. Sections 6 tiles apart meet edge to edge. Its lamps glow softly at night without power. In the mod. Placeholder recipe (12 wood, 4 steel, 2 stone brick, 2 small lamps), unlocked by Railway | A `simple-entity-with-owner` without a script: `lower_pictures` (the post, layer `object`) and `pictures` (the roof, layer `above-inserters`, over trains and train stops, under elevated rails). The lamps are its `stateless_visualisation_variations`, drawn into the light map only. Four growths of plants, picked at random. Space Age: from 400 hPa, like the planter box, so not on Aquilo or in space, and no frozen art |
| Timber bench | 🚧 | A 2×1 bench in four directions, there only for its look. In the mod. Recipe from the start: 4 wood and 2 iron sticks | A `simple-entity-with-owner` with one `picture` per direction and no script. R turns a built one end for end, since its footprint isn't square. Space Age: from 400 hPa, like the planter box, so not on Aquilo or in space, and no frozen art. The boardwalk does work on Aquilo, but without benches |
| Living wall | 💡 | A planted wall that cleans the air when given water | Explore connected wall sections after the planter box |
| Wind turbine (2 tiers and a timber one) | 🚧 | Renewable power that varies over time. In the mod: Wind turbine (3×3, 30–300 kW) and Wind turbine 2 (4×4, 100 kW–1 MW), each with its own technology, and Timber wind turbine, the first one's twin in wood. Placeholder recipes | Electric energy interface whose `power_production` `scripts/wind-turbine.lua` sets every second from the shared wind in `scripts/wind.lua`. `surface_conditions` pressure ≥ 400 in the Space Age compat: off Aquilo and out of space |
| Biogas digester | 🚧 | A 4×4 brick pit under a floating steel drum: 1 wood → 20 biogas, 1 raw fish → 50, and with Space Age 1 spoilage → 5, always at 3 biogas/s from 30 kW, with no pollution. In the mod. Placeholder recipe (10 steel, 20 stone brick, 5 pipe, 5 gears), unlocked by its own Biogas technology after Fluid handling (100 red and green) | A `furnace`, so it picks its recipe by item. Recipes take one item each: a furnace refuses a second kind while it holds the first, so part of a larger batch would jam a mixed belt. `scripts/biogas-digester.lua` draws the drum at one of 16 heights by how full the joined pipes and tanks are: the engine passes a machine's own output on at once, so its own fluid box stays empty until they are full. The prototype shows the empty digester, for ghosts and previews. A mirrored digester has no picture, so the script turns it half round instead |
| Biogas generator | 🚧 | A 3×3 gas engine: 600 kW from 6 biogas/s (100 kJ a unit), so two digesters run one. 2 pollution/min, against a steam engine's boiler at 30 for 1.8 MW. Gas passes through it. A faint haze from its exhaust follows its output. In the mod. Placeholder recipe (4 engine units, 10 steel, 5 pipe, 5 green circuits), unlocked by Biogas | Vanilla steam engines hold no fluid but steam, so the gas needs a generator of its own: `burns_fluid`, `scale_fluid_usage` and `max_power_output`. Its smoke is vanilla's `light-smoke` picture, paler and shorter-lived. Space Age requires pressure ≥ 10 for both buildings, since gas needs air to burn: every planet, no platforms. On Aquilo both freeze unless heated (`heating_energy` 100 kW for the digester, as the chemical plant, and 50 kW for the generator, as the steam engine) and show their `frozen_patch`. A frozen drum stands still, and the script draws frost over it at its height |
| Petroleum gas from biogas | 🚧 | 30 biogas → 5 petroleum gas in 5 s in a chemical plant, so one plant takes the output of two digesters. In the mod. Unlocked by its own Biogas refining technology after Biogas and Oil processing (100 red and green) | Six to one is even with vanilla's solid fuel: 20 petroleum gas make 12 MJ, and the 120 biogas behind them also burn as 12 MJ. Biogas stays a fluid of its own because petroleum gas has no fuel value, and the mod leaves vanilla's prototypes alone |
| Fertilizer | 🚧 | A by-product of the digester, 1 to about 50 biogas. Thrown at a garden it gives one 16×16 plot 10 minutes of growth, taken up over 3 to 4 minutes. A bag that would do nothing (no garden, full bloom, dirty air, growth switched off) goes back to the thrower | A probability product. A full output slot would stop the gas, so the digester's script keeps at most 50 and drops the rest. It also moves fish that spoil inside out of that slot. `scripts/garden-growth.lua` takes up the feed in 20-second passes, so new flowers spread as they do in slow growth |
| Rainwater collector | 🚧 | A 2×2 copper funnel after Automation 2. A small supply of water inland, without electricity. | Fixed recipe produces 10 water/s, averaging rainfall over time. The gauge is the storage tank's window: the sprite is see-through there, `integration_patch` draws the tank's empty glass behind it, and `scripts/rainwater-collector.lua` draws the water to the real level every 10 ticks in the layers just below buildings. Space Age requires pressure between 1000 and 2000 hPa. |
| Restoration port | 🚧 | A 4×4 port whose drones turn the desert within 55 tiles into soil, then grass, with tufts and small groves. A full desert takes about 50 minutes and 8.3 water/s, a little less than one rainwater collector gives. Then it rests. Leaves floors, water, gardens, ore, cliffs and buildings alone, and restores the ground under floors. Drones come up out of a spiral hatch, rise and water from a sprinkler beneath them, then refill at a rising tube and charge at four arms. Placeholder recipe (10 flying robot frames, 20 steel, 10 pipes, 20 garden grass) and its own technology after Robotics | A roboport can't take a fluid, so it is an assembling machine whose fixed recipe turns 25 water into nothing every 3 s: `scripts/restoration-port.lua` sends one drone per finished craft. Drones are projectiles that report their landing with a script effect. Bare Nauvis tiles move on one step by name; ground under floors through `set_hidden_tile`. Test: `dev/run.ps1 -Mode restoration`. Space Age: pressure 1000 only, like its trees. The pool is the game's own water: a tile (`-pool`) laid under the port and taken up with it, seen through a hole in the picture (it moves only as whole square tiles, so the two back corners of the round pool are painted to match), with the empty basin drawn over it as the port runs dry. A drone in flight is a projectile; at the port and over its spot it is a script-drawn clip, with each tick's movement baked into the sheets. It would freeze if unheated, but no vanilla planet where it can stand is cold. Next: showing neighbouring ports' areas together |

### Optimism layer (base)

| Feature | Status | What it does | Implementation notes |
|---|---|---|---|
| Birdsong and ambience | 🚧 | Gardens sound alive. By day, birds sing now and then near a garden of 25 tiles (5×5) or more, and each tier brings its own bird: chirps over garden grass, a tit over the flower meadow, a warbler, a robin, and a blackbird over the flower carpet. Richer tiers sing a little more often. Quiet at night. Recorded in game: the blackbird and the chirps sing by day, and the carpet is silent at night | `TilePrototype.ambient_sounds` on the garden tiles only, set like the daytime critters in vanilla's trees; `darkness_threshold` −0.3 silences them after dark, with no script. Mean pauses from 40 s (garden grass) to 18 s (flower carpet) are first guesses. `art/sound/make_birdsong.py` synthesizes the 15 calls and levels them to those critters |
| Blooming | 🚧 | Gardens grow from seedling to full bloom over time | In the mod: see Garden tiles |
| Trees you plant never wither (setting) | 💡 | They stay green even in pollution | Same idea as the No Dead Trees mod |
| Warm light at night | 🚧 | Lanterns in warm colours, fireflies over gardens. The lamp-post pole is the first lantern | `LampPrototype.light`. Fireflies: see Ambient life |
| Ambient life (setting) | 🚧 | Butterflies and bees over flower carpet in clean air by day, fireflies over gardens and round lamp-posts and planter boxes at night, songbirds on wind poles that scatter from trains and cars and return. No effect on the game | `scripts/ambient-life.lua`, all drawn with `rendering`: no entities. Insect flight is baked into 240-frame sheets, so the script only places and fades clips. Each view tries 8 random spots every 30 ticks, so cost doesn't grow with the base. Birds sit by the pole's picture, which the script works out from the wires. Nauvis's air pressure (1000) only. Tests: `ambient-life`, `ambient-birds` |
| Garden journal | 💡 | Celebrates trees planted, flowers grown and renewable MW. Never shows harm done | Small GUI and counters in `storage` |
| Hopeful writing | 💡 | Tech text and Tips & Tricks entries with demo scenes | `TipsAndTricksItem.simulation` |
| Achievements about making things | 💡 | Plant 1,000 trees, reach 100 MW of wind and solar, and similar | Built-in achievement types, or `LuaPlayer.unlock_achievement` |

### Recycler layer (`? recycler`)

| Feature | Status | What it does |
|---|---|---|
| Repair and reuse recipes | 💡 | Worn-out solarpunk buildings recycle back into most of their parts |

### Space Age layer (`? space-age`)

| Feature | Status | What it does |
|---|---|---|
| Reforestation at scale | 💡 | Agricultural tower and tree seeds feed the green features |
| Gleba biochamber products | 💡 | Better compost and bioplastic planters |
| Spoilage as biogas feedstock | 🚧 | Gives spoilage a gentle use on Nauvis. In the mod: see Biogas digester |
| Agricultural-science techs | 💡 | Later solarpunk tiers need agricultural science |

### MVP build order

1. Garden tiles (proves tiles, items, recipes and tech)
2. Seed bomb capsule
3. Wind turbine (first script, `on_nth_tick`)
4. Planter box / living wall
5. Biogas digester and rainwater collector
6. ~~Birdsong~~ (in, as is blooming: see the optimism layer)

## Compatibility

- **Factorio:** 2.1 (developed against 2.1.25).
- **Required:** `base >= 2.1.0`.
- **Optional:** `space-age`, `recycler`. In 2.1, Recycler is its own built-in mod and depends only on base.
- **Later:** Alien Biomes. Its tile names differ from vanilla, so any tile checks must handle both.

## Technical notes (checked against the 2.1.25 data files and API docs)

- Surface properties are defined in **base**. `pressure` defaults to 1000, the same as Nauvis.
  Space Age values: Vulcanus 4000, Gleba 2000, Fulgora 800, Aquilo 300, space platforms 0.
  `surface_conditions` themselves need Space Age, though: base refuses to load an entity that has
  them ("Surface conditions require space-travel"). Set them in `prototypes/compat/space-age.lua`.
- Tiles absorb pollution through `absorptions_per_second`. Trees emit or absorb it through
  `emissions_per_second`.
- Runtime code uses the engine's `__core__/lualib/event_handler`. Each file in `scripts/` returns
  a library table with any of `on_init`, `on_load`, `on_configuration_changed`, `events` and
  `on_nth_tick`. `scripts/built.lua` maps every build event (players, robots, platforms, script
  raised, revive, clone) to one handler.
- 2.1 has a headless test runner (`--test-save` / `--test-scenario` plus `script.finish_test`).
  `dev/run.ps1 -Mode smoke` uses it.

## Code conventions

- Base files must never reference Space Age or Recycler prototypes. Anything optional goes in
  `prototypes/compat/<mod>.lua`, loaded behind `if mods["<mod>"]`. At runtime, check
  `script.active_mods`.
- Prefix every prototype name with `solarpunk-`.
- Never use `on_tick`. Use `on_nth_tick` and do work in batches.
- Don't change vanilla prototypes, apart from adding to them where a feature clearly needs it.

## Open questions

- **Art:** who makes it, whether it contrasts with vanilla or blends in, and the signature motif.
  See [art/README.md](art/README.md).
- **Name:** `solarpunk` is a working name. 2.1's `migrates_from` in info.json allows renaming
  after release, but renaming before the first release is simpler.
- **Balance:** recipe costs and power numbers for every MVP feature.
- **Thumbnail:** the mod portal needs a 144×144 `thumbnail.png`.

## Inspiration (existing mods, Dec 2026)

None of these is solarpunk as a whole; each is a reference for one mechanic.

- Trees: [No Dead Trees](https://mods.factorio.com/mod/NoDeadTrees),
  [Tree Healing](https://mods.factorio.com/mod/tree-healing),
  [Tree Regrowth & Saplings](https://mods.factorio.com/mod/TreeRegrow),
  [Diversitree](https://mods.factorio.com/mod/Diversitree),
  [Native Forest Cultivation](https://mods.factorio.com/mod/native-forest-cultivation)
- Power: [Wind Turbines relaunched](https://mods.factorio.com/mod/Wind-Turbines-relaunched),
  [K2 Wind Turbine fork](https://mods.factorio.com/mod/k2-wind-turbine-zars-fork),
  [Better Ecology](https://mods.factorio.com/mod/better-ecology)
- Farming: [Early Agriculture](https://mods.factorio.com/mod/early-agriculture),
  [Nauvis Bioengineering](https://mods.factorio.com/mod/nauvis-bioengineering),
  [GZ Ecology](https://mods.factorio.com/mod/gz-ecology)
- Overhauls and planets: [Lignumis](https://mods.factorio.com/mod/lignumis),
  [Planetaris: Tellus](https://mods.factorio.com/mod/planetaris-tellus)
