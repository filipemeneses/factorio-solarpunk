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
| 2026-12-19 | **Scope: Vanilla+ layer.** Add to vanilla chains, never replace them. |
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
| 2026-12-20 | **Gardens grow.** (Since 2026-12-22 garden grass comes from planter boxes first.) Only garden grass is crafted; the four richer tiers grow from it in clean air, in patches, each tier three times slower than the last, so a garden keeps changing over a whole playthrough. In dirty air growth waits and never goes back. A mined tile gives its own tier, so players can still lay the flowers they like where they like. |
| 2026-12-20 | **The planter box is decoration that reacts to the air.** (Replaced 2026-12-22: it drinks and starts gardens.) It lost its pipes, water and power. It absorbs a little pollution, dries out in dirty air and always recovers by itself. This is the one place where pollution shows on something of ours: it follows how vanilla trees wither, costs the player nothing and has no meter or warning. |
| 2026-12-20 | **One rule for clean air: up to the pollution where vanilla trees start to lose leaves** (60, read from the map's settings). Planter boxes and gardens share it, so players can read it off the trees. |
| 2026-12-20 | **The rainwater collector stays, as a water source.** It used to feed the planter boxes. It now gives a trickle of water to any pipe inland. |
| 2026-12-20 | **The rainwater collector stays a crafting machine; a script draws its gauge.** The engine draws fluid windows only for storage tanks and pipes. As a storage tank the collector would get that window, but a script would have to make its water, and changing its type deletes every collector in existing saves (tested in 2.1.25). |
| 2026-12-20 | **The restoration port turns desert into grassland for good.** Its own drones water and plant a roboport-sized area (110×110). It is a new building that leaves the vanilla roboport alone, and its drones never join a robot network. The land becomes vanilla's own soil and grass, so it is real ground, in a natural mix of green and dry patches with small groves. Gardens stay the place for flowers. The green stays when the port moves on, and players keep desert by placing the port away from it. Fog nets, a spray cannon and real roboport robots were considered first. |
| 2026-12-21 | **"Restored land needs its port" is a map setting, off by default.** A player asked for desert that takes land back. By default the green still stays for good, so nobody loses land without asking for it. With the setting on, only a standing port counts, working or not: rules about lakes, rain or power would add many edge cases and be hard to read in the game. The loss is slow on purpose: an hour's wait, then about 10 hours for a full area, which takes a port 50 minutes to restore. |
| 2026-12-20 | **Leave the main menu alone: no theme song, menu music or menu scenes.** Changing the main menu takes something away from vanilla instead of adding to it, which is overhaul territory. A theme track was generated and then dropped. |
| 2026-12-21 | **The solar locomotive runs on charged stops, not on free sunlight.** A roof could never pull a train, so the grid does the work through charging posts and the 20 kW roof only stretches a charge. It is slower than the locomotive (400 kW against 600 kW, about 19% longer on a 960-tile trip with three wagons) in return for no fuel and no smoke. A flat battery means a crawl, never a stranded train. Chosen from concepts as the "moulded kingfisher": round plastic shapes that take the player's colour, worn and mossy like the rest of the mod. |
| 2026-12-21 | **The solar locomotive grows through research, called Electric traction.** Vanilla trains grow through better fuel and braking force research; ours has no fuel to improve, so three levels (blue, purple, yellow science) speed up every solar locomotive at once, up to 2× acceleration and 1.15× top speed. That ends a little behind rocket fuel, so it stays a sidegrade. The levels carry no extra drain: a fuel multiplier costs no energy in the engine (measured in 2.1.25), so a quicker train uses less for the same trip. Battery packs, launch posts, faster posts, an equipment grid and a second locomotive were considered. |
| 2026-12-21 | **Dead trees: the seed bomb heals, the restoration port replaces.** The bomb is the early tool by hand, the port automates it. Without Space Age replacing is free and gives no wood: the old tree pays for the new one, or pollution would make endless free wood. With Space Age each tree takes a seed and leaves its wood in the port, and both wait for Tree seeding, after Gleba, so the expansion keeps its progression. The port works in dirty air too, so a forest can be kept alive beside a factory. It never fells a tree it can't replace, and alerts only if it has been given seeds before. A tree counts as dead from 11 steps of withering (`scripts/dead-trees.lua`): fully withered trees often keep a few grey leaves. Ten ports replanting at once in a dead forest of 28,000 trees take 0.11 ms of script a tick, 2.2 ms at most (measured 2026-12-21). |
| 2026-12-21 | **Animals move in by themselves, and only the beehive makes things.** The player builds a home and the wild bees choose it, so nobody catches or keeps animals by force. They never starve or die: in dirty air they stay home. Honey and beeswax come in small amounts, and faster gardens are the main reward. |
| 2026-12-21 | **The timber canopy stands on one post.** The user picked a diagonal lattice with skylights, after Melbourne's Anzac Station, over a post-and-beam grid (Osaka's Grand Ring) and curved waffle parasols (Seville's Metropol Parasol): it covers the least of what is under it. One solid post per 6×6 section, instead of four at the corners, needs no script and no hidden obstacles, and lets the player choose whether the roof spans a track or stands beside it. Silver-grey on top, honey on the sides, and aged where real timber ages: short splits at the beam ends, moss at the joints and the foot of the post, faint rust at the bolts. Nothing is broken or missing, so it looks cared for. |
| 2026-12-21 | **Timber boardwalk and pier.** Chosen by its look from three concepts drawn over real ground in game (honey, silver-grey, silver-grey mended with new boards): the mended silver, which stands out from Nauvis's dirt, does not read as concrete and shows care and repair. The boards then got split ends, cupping and moss at the joints, since straight, even ones looked new; nothing is broken or missing. Over water it is a tile of its own that nothing can be built on, or 1 wood would do the work of landfill. Mining it gives the water back. |
| 2026-12-21 | **A timber wind turbine joins as a third turbine, chosen for its look.** The user picked the stave tower, a tube of curved laminated panels after the real one in Skara, over a timber lattice and a shingled mill. It has the Wind turbine's size and power and comes with the same technology: a sidegrade that trades steel and concrete for wood. The wood is one fixed weathered finish: mostly silver, still honey under the head, with a few newer boards as repairs. It doesn't age over time. A porch and a flower bed were tried and dropped. The existing turbines don't change. Its 400 hPa condition keeps it off Aquilo and out of space, so it needs no frozen or space art. |
| 2026-12-22 | **A timber bench, slatted and with a back.** The user picked it from three concepts shot in game, over half a split log, which was the easiest to take for a table, and a seat joined to a flower box. It is pure decoration for the canopy, the boardwalk and the planter boxes: no power, no script, and the character can't sit on it. Seen from the side its back is drawn more reclined, or it would be only a thin edge. |
| 2026-12-22 | **A low timber fence and gate, for looks before defence.** The user picked post and rail over a picket fence and a woven hurdle, from three styles rendered in game. It is weak on purpose: 50 health and no resistances, so stone walls keep their job, and biters walk up to it without attacking it. It is cheap and there from the start, like the paths it edges. It stands on Aquilo, under snow, but not on space platforms. |
| 2026-12-22 | **Songbirds use the furniture.** Benches, fences and canopies connected to nothing, and birds on them are seen at once. Someone on foot within 5 tiles now scares birds everywhere, from wind poles too; a bicycle still doesn't. At most 4 flocks of 1 to 3 birds in a view and none within 12 tiles of another, so a long fence is no row of birds. |
| 2026-12-22 | **The timber gate swings on hinges.** At first it lay down flat, which works at any width with one picture. The user saw it open and turned it down: a wooden gate doesn't drop to the floor. Now one leaf closes a single tile, and a pair hung on the outer posts closes two to four, so nothing stands in the middle. From five tiles on it is several gates side by side, with a hinge post between them that people and trains pass through: the user preferred that to leaves longer than 2 tiles. Leaves always open north or east, whichever side you come from. |
| 2026-12-21 | **Steam propulsion: a small thruster that runs on water and sunlight.** Chosen over a sun sail (4% of a thruster each, at best) because a steam jet can really push a platform of this size. It is a sidegrade: a fifth of the thruster's push for cheap parts and no carbon or iron ore. Real figures set the balance, at the ratio vanilla's own thruster has to real engines, about 45 times. The user approved the numbers. |
| 2026-12-22 | **The sun boiler's steam is 315 °C, not 500.** At 500 a boiler and its share of a turbine gave 35 kW a tile above Nauvis, against 20 for solar panels, so nobody would build panels in space. At 315 it is 22, and the thruster, which needs 300, pushes the same. |
| 2026-12-22 | **No limit on the number of entities or technologies.** The first plan aimed at 10–15 entities and 8–12 techs, which the mod has outgrown. Each idea is judged by the [test above](#the-test-for-any-new-idea), not by a count. Ideas not built yet are in the [backlog](#backlog). |
| 2026-12-22 | **The player picks what grows in a planter box.** The user asked for a window like the one for an assembling machine's recipe. It has six plantings and is only for show: every planting cleans the same, and any box can change at any time for free. |
| 2026-12-22 | **Flagstone lawn, stone brick path and grass pavers join the mod, as big textures.** The first versions matched vanilla's brightness but repeated on every tile, had no wear and ended in ruler-straight edges. They are now 8×8-tile textures, as vanilla concrete is, with sunken, cracked and missing pieces in patches. The flagstones first ended in a jagged line that cut slabs in half; the user found those edges off, and whole edge stones set in grass replaced them. |
| 2026-12-22 | **Fertilizer in the restoration port turns sand straight into grass, and stays a bonus.** The user chose it over sending twice as many drones: the difference shows on the ground, and it saves half the water as well as half the time. A bag lasts five flights, so a stack does a full desert, and one digester (3.6 a minute) nearly keeps up with one port (4 a minute). Soil and dead trees use none, so brown dirt gains nothing from it. Without fertilizer the port works exactly as before. |
| 2026-12-22 | **A soil sprayer: the flamethrower's shape, turned to greening.** The user asked for a gun like the flamethrower that sprays water, first with seeds, then only purifying the soil and turning it green. So it plants no trees (the seed bomb does) and heals none. Its recipes use vanilla items only, at the user's wish: landfill stands for the fresh earth. It does no damage at all. Its green is for good, even when "Restored land needs its port" is on: the port only takes back what its own drones restored. Grass that came up under the jet looked painted on, so the water only wets the soil and the land recovers by itself. |
| 2026-12-22 | **Land wears out in heavy pollution, and heals by itself.** The user asked for it. Grass dries to yellow grass, soil and then sand, and returns exactly as it was, twice as fast as it went. It softens pillar 1, so it stays a look: nothing is counted or warned about, floors, gardens and trees are left alone, and a map setting turns it off, which heals the land. It is on by default, as nothing is lost for good. Land within a restoration port's reach stays green. Spreading from tile to tile was considered first: it needs a saved state and constant work, where one number per chunk and a fixed pattern look as natural and cost about 0.003 ms a tick with 1,250 settled chunks under a cloud, 0.009 ms while all of them change (measured in 2.1.28). |
| 2026-12-22 | **Gardens start with a planter box.** This replaces two decisions of 2026-12-20: that the box is decoration without water, and that garden grass is crafted from the start. The user wanted a more practical, more solarpunk way to start a garden than crafting tiles. The box drinks water, and a flourishing one turns the ground round it into garden. It is there from the start and the rainwater collector comes with the pipes (Steam power), so nothing waits for Automation 2. |
| 2026-12-22 | **Garden grass is learned, not researched.** Gardening is earned by growing 50 tiles round planter boxes. Before that, grown tiles can already be mined and laid elsewhere, like transplants. |
| 2026-12-22 | **Thirst makes a box wait and never destroys it.** It dries, keeps its garden and recovers by itself. Boxes in saves from before this stay green without water until they get some for the first time, so nobody's decoration dies in an update. Forces that already made garden grass get Gardening. |
| 2026-12-22 | **A sprinkler waters a patch of planter boxes.** The user asked for one that rains over them and is light on the game. The engine runs it as a machine without power, and a box in its rain asks it one question when its turn comes. It drinks 5 water/s whatever it reaches, so it is thriftier than boxes beside a collector from six boxes on. |
| 2026-12-22 | **The sprinkler is a woven rain tower.** The user picked it from seven FLUX concepts (a copper allium, a turning flower, a cast-iron rain king, a rain lily, watering cans and orbiting hoops were the others), and asked for a concrete block for the pipes to join, with lots of mold and grass. Its four angled jets push the ring round, as on a lawn sprinkler, and its copper has turned brown, with patina where water hangs. |
| 2026-12-22 | **The sprinkler rains in bursts, and shows why.** After playing, the user asked for rain now and then instead of all the time, with a mechanism that explains it. A shishi-odoshi, the bamboo tube of Japanese gardens, hangs on the tower: a trickle fills it, it tips and empties, its tail lifts the ring's valve, and it swings back with a knock. It rains about 4 s in every 17. Only the look and sound come in bursts: a box's water lasts from one to the next, so the numbers stay as they were. The planter box no longer marks where its water comes in, also at the user's request. |
| 2026-12-22 | **No pipe joins a planter box.** The user saw pipes sprout into the boxes and wanted that impossible. A box drinks in the rain of a sprinkler, or from a rainwater collector or box right beside it. Those stay because the sprinkler comes with Gardening, which boxes earn: without them no garden could start. |
| 2026-12-22 | **Gardens have a night of their own.** They were quiet after dark on purpose until now. Night should feel different from day, not better, so it is only sound, and lamps don't scare it away. No new setting: like the birdsong, it follows the game's world ambience slider. |
| 2026-12-22 | **Bees live off garden tiles only.** Flowers in a planter box don't count for a hive. |
| 2026-12-22 | **Hexagon pavers, modelled from photographs.** The user asked for a hexagonal tile with a real model behind it. The first version copied the stone mosaic of the Polish trylinka from a description; the user knew such blocks as plain, with a little grass in the joints, and asked for real references. Photographs of old streets (Brazil's bloquete sextavado, weathered trylinka) show plain concrete blotched by lichen, a thin line of moss and short grass. The user then asked for more wear, so it has cracked and missing slabs and patches of mould. The six sides are Władysław Tryliński's reason of 1933: square slabs leave long straight joints, a road's weakest points. The pattern can't end on whole hexagons at a tile's edge, so a kerb covers the cut |
| 2026-12-22 | **The 0.0.26 recipes are confirmed as they were.** The user kept all eight after a comparison with vanilla: hexagon pavers, grass pavers, flagstone lawn, stone brick path, sprinkler, soil sprayer, soil tonic and planter box. Two points were raised and accepted: soil tonic needs an assembling machine 2, which Landfill does not require, and Concrete can unlock the pavers before Gardening, when garden grass can only be mined round planter boxes. |

### Non-goals

- Changing biters, adding pollution penalties, or adding any moral scoring. (Worn land is only a look, and can be turned off.)
- Changing or removing vanilla recipes and technologies.
- New planets or a full overhaul.

## Features

Status: 💡 idea · 🚧 in progress · ✅ done

### Base game (MVP)

| Feature | Status | What it does | Implementation notes |
|---|---|---|---|
| Seed bomb capsule | 🚧 | Throw it to bring dead trees on Nauvis back to life, or to plant trees on open ground, 5–10 in all. Unlocked by Gardening, for 2 wood and 5 garden grass. With Space Age it comes with Tree seeding, for 5 tree seeds and 5 garden grass | The impact scatters leaves and pollen and tries up to 40 positions within five tiles. Space Age uses the native tree seedling and growth cycle. Base and Recycler spawn mature trees. |
| Garden tiles, five tiers of rising variety: garden grass, flower meadow, cottage garden, flower garden, flower carpet | 🚧 | Floor you can lay down that absorbs pollution, looks solarpunk and grows. All five tiers are in the mod. Only garden grass is crafted (placeholder recipe: 10 from 1 wood, unlocked by Gardening); it also grows round planter boxes. The rest grow in clean air: a 16×16 lawn is mostly meadow after ½ hour, cottage garden after 2, flower garden after 5 and flower carpet after 13 | `scripts/garden-growth.lua` works by quarter chunk, one every 10 ticks (about 0.1 ms a tick at most, measured on 100 full chunks). A tile's chance to grow rises with each side that touches a richer tile, which makes the patches. `set_tiles` keeps the ground under the garden. Map setting `solarpunk-garden-growth-speed` (0 to 100), and a remote interface `solarpunk-gardens` that sets it. Birds sing over them: see Birdsong. Next: `walking_speed_modifier` |
| Garden paths: gravel path, flagstone lawn, stone brick path, grass pavers, hexagon pavers | 🚧 | Floors for walking and driving through a garden. All in the mod. Placeholder recipe: 1 stone for 2 gravel path. Recipes confirmed by the user, for 10 tiles: 10 garden grass + 5 stone (flagstones), 10 stone brick + 1 garden grass (bricks), 10 concrete + 10 garden grass (grass pavers), 10 concrete + 1 garden grass (hexagon pavers); Concrete unlocks both pavers. Gardening unlocks the flagstones and the bricks, as both need garden grass; the gravel path is there from the start. Flagstones absorb what grass does, pavers half | `TilePrototype.walking_speed_modifier`, `vehicle_friction_modifier`. The gravel path: its own transition (`overlay_layout` and `mask_layout` over the kit's edge sheets). Shore, sounds and layer group from `dirt-4`. Layer 92 (natural), used by no other tile, Space Age's included. The four paved floors: `material_background` with four 8×8-tile textures and their own border, layers 21–23 and 32 (artificial), sounds from stone path; on Aquilo a `frozen_variant` at 24–26 and 35 |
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
| Planter box | 🚧 | How a garden starts. A 2×2 raised bed, from the start, that drinks 1 water/s and dries out in 2 minutes without it. After 2 minutes of water and clean air it turns the ground within 6 tiles of its middle (112 tiles with its own spot) into garden grass, in uneven patches over about 10 minutes. It takes natural ground and landfill, under buildings too, and leaves water, ore and floors. Mined tiles grow back; the garden stays when the box goes. Absorbs 0.5 pollution/min. Above 60 pollution in its chunk it wilts (half as much) and after 2 minutes is dry (none); with water in clean air it is green again in about 2 minutes. Click it to choose between six plantings, which differ only in looks. Recipe confirmed by the user (8 wood, 4 stone brick) | A `simple-entity-with-owner` whose graphics variation holds its planting (`prototypes/base/plantings.lua`) and its look, so blueprints and ghosts keep the planting. That type has no fluids, so `scripts/planter-box.lua` puts a hidden storage tank on its spot, whose connections have a `connection_category` that only the collector and other boxes share: they pass water on side by side, and no pipe joins. The reach shows through `radius_visualisation_specification`. `scripts/planter-window.lua` draws the window and copies and pastes, through custom inputs linked to the game's own controls. `scripts/planter-box.lua` visits 120 boxes a second at most and looks at up to 30 tiles a visit. The numbers players see are in `prototypes/base/planter-garden.lua`. Boxes from saves up to 0.0.25 need no water until they first get some. Up to 0.0.8 it was an assembling machine: a JSON migration renames those to a hidden prototype and the script replaces them. Space Age requires pressure ≥ 400. Tests: `planter-garden`, `-Mode planter` |
| Sprinkler | 🚧 | A 1×1 tower woven of split bamboo on a mossy concrete block, with a socket for a pipe on each side and a copper ring of nozzles on top. A bamboo tube on its waist fills, tips and lets it rain for about 4 s in every 17. It rains on the planter boxes whose middle is within 6.5 tiles, uses 5 water/s however many there are, and needs no power. Water runs through it on all four sides. Unlocked by Gardening. Recipe confirmed by the user (4 wood, 4 stone bricks, 4 pipes, 4 copper plates) | An `assembling-machine` with a void energy source and one fixed recipe, 84 water in 16.8 s into nothing: one craft is one cycle of the tube, so the progress bar fills with it and ends with the rain. The input holds four crafts, so a pipe a quarter full is enough. So the engine does the water, tube, ring, rain and sounds, and stops them when it is dry. The water is drunk evenly; the bursts are animations that all play one cycle of 252 steps through `frame_sequence`, so few frames are stored, and the sounds are accents on two of its steps. Boxes and sprinklers find each other when either is built (`scripts/planter-box.lua`), and a box only reads its sprinkler's status. Quality adds health but not speed, which would only waste water (`data-final-fixes.lua`). Benchmark of 1,000 boxes, script time a tick: 35 µs while they settle, 0.19 ms while all grow gardens at once, no more than with a pipe to each. Space Age requires pressure ≥ 400. Test: `sprinkler` |
| Gardening | 🚧 | The technology for garden grass, the flagstone lawn, the stone brick path, the sprinkler and the seed bomb (with Space Age the bomb stays in Tree seeding). No science packs: a force earns it by growing 50 tiles round planter boxes, and the technology screen shows how far it is. Land restoration needs it, since the port is made of garden grass | A `scripted` research trigger. `scripts/gardening.lua` counts the tiles, writes `saved_progress` and calls `script_trigger_research`. In saves up to 0.0.25 a force that has made garden grass gets it at once |
| Timber canopy | 🚧 | A 6×6 section of see-through lattice roof on a 1×1 post, for train stops, charging posts and paths. Sections 6 tiles apart meet edge to edge. Its lamps glow softly at night without power. In the mod. Placeholder recipe (12 wood, 4 steel, 2 stone brick, 2 small lamps), unlocked by Railway | A `simple-entity-with-owner` without a script: `lower_pictures` (the post, layer `object`) and `pictures` (the roof, layer `above-inserters`, over trains and train stops, under elevated rails). The lamps are its `stateless_visualisation_variations`, drawn into the light map only. Four growths of plants, picked at random. Space Age: from 400 hPa, like the planter box, so not on Aquilo or in space, and no frozen art |
| Timber bench | 🚧 | A 2×1 bench in four directions, there only for its look. In the mod. Recipe from the start: 4 wood and 2 iron sticks | A `simple-entity-with-owner` with one `picture` per direction and no script. R turns a built one end for end, since its footprint isn't square. Space Age: from 400 hPa, like the planter box, so not on Aquilo or in space, and no frozen art. The boardwalk does work on Aquilo, but without benches |
| Living wall | 💡 | A planted wall that cleans the air when given water | Explore connected wall sections after the planter box |
| Wind turbine (2 tiers and a timber one) | 🚧 | Renewable power that varies over time. In the mod: Wind turbine (3×3, 30–300 kW) and Wind turbine 2 (4×4, 100 kW–1 MW), each with its own technology, and Timber wind turbine, the first one's twin in wood. Placeholder recipes | Electric energy interface whose `power_production` `scripts/wind-turbine.lua` sets every second from the shared wind in `scripts/wind.lua`. `surface_conditions` pressure ≥ 400 in the Space Age compat: off Aquilo and out of space |
| Biogas digester | 🚧 | A 4×4 brick pit under a floating steel drum: 1 wood → 20 biogas, 1 raw fish → 50, 1 honey → 30, and with Space Age 1 spoilage → 5, always at 3 biogas/s from 30 kW, with no pollution. In the mod. Placeholder recipe (10 steel, 20 stone brick, 5 pipe, 5 gears), unlocked by its own Biogas technology after Fluid handling (100 red and green) | A `furnace`, so it picks its recipe by item. Recipes take one item each: a furnace refuses a second kind while it holds the first, so part of a larger batch would jam a mixed belt. `scripts/biogas-digester.lua` draws the drum at one of 16 heights by how full the joined pipes and tanks are: the engine passes a machine's own output on at once, so its own fluid box stays empty until they are full. The prototype shows the empty digester, for ghosts and previews. A mirrored digester has no picture, so the script turns it half round instead |
| Biogas generator | 🚧 | A 3×3 gas engine: 600 kW from 6 biogas/s (100 kJ a unit), so two digesters run one. 2 pollution/min, against a steam engine's boiler at 30 for 1.8 MW. Gas passes through it. A faint haze from its exhaust follows its output. In the mod. Placeholder recipe (4 engine units, 10 steel, 5 pipe, 5 green circuits), unlocked by Biogas | Vanilla steam engines hold no fluid but steam, so the gas needs a generator of its own: `burns_fluid`, `scale_fluid_usage` and `max_power_output`. Its smoke is vanilla's `light-smoke` picture, paler and shorter-lived. Space Age requires pressure ≥ 10 for both buildings, since gas needs air to burn: every planet, no platforms. On Aquilo both freeze unless heated (`heating_energy` 100 kW for the digester, as the chemical plant, and 50 kW for the generator, as the steam engine) and show their `frozen_patch`. A frozen drum stands still, and the script draws frost over it at its height |
| Petroleum gas from biogas | 🚧 | 30 biogas → 5 petroleum gas in 5 s in a chemical plant, so one plant takes the output of two digesters. In the mod. Unlocked by its own Biogas refining technology after Biogas and Oil processing, by making 5,000 biogas | Six to one is even with vanilla's solid fuel: 20 petroleum gas make 12 MJ, and the 120 biogas behind them also burn as 12 MJ. Biogas stays a fluid of its own because petroleum gas has no fuel value, and the mod leaves vanilla's prototypes alone |
| Fertilizer | 🚧 | A by-product of the digester, 1 to about 50 biogas. Thrown at a garden it gives one 16×16 plot 10 minutes of growth, taken up over 3 to 4 minutes. A bag that would do nothing (no garden, full bloom, dirty air, growth switched off) goes back to the thrower | A probability product. A full output slot would stop the gas, so the digester's script keeps at most 50 and drops the rest. It also moves fish that spoil inside out of that slot. `scripts/garden-growth.lua` takes up the feed in 20-second passes, so new flowers spread as they do in slow growth. It also goes into the restoration port |
| Beehive | 🚧 | A 2×2 timber hive (10 wood, 2 iron plates, from the start). A wild swarm moves in after 2 to 4 minutes of daylight and clean air with flowers within 12 tiles, or in about 30 seconds if there is a beeswax in the empty hive, which is used up only once a swarm can come. By day it makes up to 1 honey a minute with 200 tiles of flower carpet or their worth, and a beeswax for every 20 honey. Growing gardens in reach grow 1.5× as fast while the bees are out. Honey heals 120 over 30 s or makes 30 biogas; a beeswax makes 80 lubricant, unlocked by Lubricant. At night and in dirty air the bees stay home; nothing is lost | A container with two filtered slots, filled by `scripts/beehive.lua`, which looks at each hive every 10 s. Meadow, cottage garden, flower garden and carpet count 1 to 4 nectar a tile. Hives in reach of each other divide the nectar by their overlap. Nauvis's air pressure only. One shape: a deep brood body under two honey supers. Each box is white (3 in 5), cyan or yellow (1 in 5 each), by chance. A redesign after the BeeHome 4 is an idea for later. Every hive has its own weight on the lid, one of twelve stones and bricks modelled after the game's items, at a random spot. Art: factorio-art `examples/beehive`. Tests: `beehive`, `beehive-lure`, `beehive-pollination`. Script time with many hives is not measured yet |
| Beeswax lantern | 🚧 | A candle under a tin hood that lights itself at dusk, with no power or wires, and never burns out. Warmer, dimmer and shorter in reach than a small lamp (0.65 at size 22 against 0.9 at 40), so lamps keep their place. 1 beeswax, 8 wood and 4 iron plates make 8, from the start: a good garden gives about one beeswax an hour, and it takes about three lanterns to light what one lamp does. Fireflies gather round it | A lamp with a void energy source and no circuit connector, so it needs no script. On platforms there is no air to burn (pressure 10 or more, as for furnaces); a flame doesn't freeze, so no Aquilo variant. Art: factorio-art `examples/beehive`. Test: `beeswax-lantern` |
| Rainwater collector | 🚧 | A 2×2 copper funnel that comes with Steam power. Enough for ten planter boxes. A small supply of water inland, without electricity. | Fixed recipe produces 10 water/s, averaging rainfall over time. The gauge is the storage tank's window: the sprite is see-through there, `integration_patch` draws the tank's empty glass behind it, and `scripts/rainwater-collector.lua` draws the water to the real level every 10 ticks in the layers just below buildings. Space Age requires pressure between 1000 and 2000 hPa. |
| Restoration port | 🚧 | A 4×4 port whose drones turn the desert within 55 tiles into soil, then grass, with tufts and small groves. A full desert takes about 50 minutes and 8.3 water/s, a little less than one rainwater collector gives. With fertilizer (optional, one bag for five flights) sand turns straight into grass: 25 minutes, half the water and 97 bags, measured. Then it rests. Leaves floors, water, gardens, ore, cliffs and buildings alone, and restores the ground under floors. Drones come up out of a spiral hatch, rise and water from a sprinkler beneath them, then refill at a rising tube and charge at four arms. Placeholder recipe (10 flying robot frames, 20 steel, 10 pipes, 20 garden grass) and its own technology after Robotics and Gardening | A roboport can't take a fluid, so it is an assembling machine whose fixed recipe turns 25 water into nothing every 3 s: `scripts/restoration-port.lua` sends one drone per finished craft. Drones are projectiles that report their landing with a script effect. Bare Nauvis tiles move on one step by name; ground under floors through `set_hidden_tile`. Test: `dev/run.ps1 -Mode restoration`. A machine has slots only for what its recipe asks for, so both recipes ask for a bag of fertilizer and the script lends one for each craft, just before the game takes it (`on_crafted_event`). The slot shows only the player's own bags. The info panel therefore names 0.33 fertilizer/s, five times the real use, which no setting corrects. Tests: `port-fertilizer`, `port-fertilizer-full`. Space Age: pressure 1000 only, like its trees. The pool is the game's own water: a tile (`-pool`) laid under the port and taken up with it, seen through a hole in the picture (it moves only as whole square tiles, so the two back corners of the round pool are painted to match), with the empty basin drawn over it as the port runs dry. A drone in flight is a projectile; at the port and over its spot it is a script-drawn clip, with each tick's movement baked into the sheets. It would freeze if unheated, but no vanilla planet where it can stand is cold. Next: showing neighbouring ports' areas together |
| Soil sprayer, soil tonic | 🚧 | A gun with the flamethrower's range (2–15 tiles) that turns desert to damp soil. Grass comes up 10 to 30 s later, in patches, then a few tufts. Puts out fires first, on the ground, on trees and on whoever is alight. No damage. A canister lasts 5 s and waters up to 150 tiles. Unlocked by Landfill. Recipes confirmed by the user: 10 copper plate, 5 gear wheel, 5 pipe for the gun; 1 landfill, 4 iron plate, 400 water for 2 canisters | A `stream` whose landings raise a script effect. `scripts/soil-sprayer.lua` waters the nearest bare tile within 2.6 tiles, one every 2 ticks for each shooter: a moving aim starts extra streams, which would otherwise water three times as much. It keeps a list of watered tiles by when they sprout, and lays the grass that is due in one call, at half the cost of tile by tile. About 0.04 ms a tick for each player spraying. A step near flames puts out two of them instead. Fires are known by their fire damage, as biters' acid puddles share the type. The soil's rules are shared with the port in `scripts/bare-ground.lua` |

### Optimism layer (base)

| Feature | Status | What it does | Implementation notes |
|---|---|---|---|
| Birdsong and ambience | 🚧 | Gardens sound alive. By day, birds sing now and then near a garden of 25 tiles (5×5) or more, and each tier brings its own bird: chirps over garden grass, a tit over the flower meadow, a warbler, a robin, and a blackbird over the flower carpet. Richer tiers sing a little more often. At night other voices take over: a field cricket over garden grass, a tree cricket, a bush cricket, a nightjar, and a nightingale over the flower carpet, an owl once in a long while, and frogs where a garden meets water. Recorded in game on both setups: birds stop as dusk starts (darkness 0.0 to 0.2), the first night voices come in at 0.3 to 0.4, and dawn runs the other way with some 20 to 30 s of quiet between. At midnight the crickets peak level with vanilla's night insects, and 7 to 8 dB under the day birds | `TilePrototype.ambient_sounds` on the garden tiles only, set like the daytime critters in vanilla's trees; `darkness_threshold` −0.3 silences the birds after dark, and 0.5 (crickets) and 0.8 (the birds of the night) bring in the night, with no script. Mean pauses from 40 s (garden grass) to 18 s (flower carpet) are first guesses. `art/sound/make_birdsong.py` synthesizes the 15 calls and levels them to those critters; `make_nightsong.py` beside it makes the 29 night calls. Their pitches keep clear of vanilla's night insects, which only live near 10 or more trees: plain grass has none. A tile can't tell that water is near, so `scripts/frogs.lua` tries 4 random spots round each player once a second, at night: 18 µs a look, so 0.3 µs a tick for each player, sound included (measured in the client), and nothing by day. Swapping shore tiles for a hidden twin, or a hidden entity on each, would need no timer but would change blueprints or grow with the base. Nauvis's air pressure (1000) only, for the frogs. Test: `night-sounds`; `dev/listen.py` records what is heard |
| Blooming | 🚧 | Gardens grow from seedling to full bloom over time | In the mod: see Garden tiles |
| Land health | 🚧 | Grass under heavy pollution (60 in its chunk and up, fully at 1,200) dries to soil and sand over about 4 hours, and grows back in about 2 hours of clean air | `scripts/land-health.lua`: one wear number per chunk, blended between chunks, against a fixed noise pattern. At most 16 tiles read per update, 11 ticks apart; settled chunks rest, chunks with no ground to change are passed over whole, and only tiles that should look otherwise than in the last round are read (2.3 times fewer updates on natural land, 4 times on mostly paved land). Every other update goes to land near a player, so the screen keeps up in a huge cloud. 9,800 chunks cost as much per tick as 1,250. The old ground is kept as the tile's hidden tile. `set_tiles` needs tile correction, or every edge is a row of squares |
| Trees you plant never wither (setting) | 💡 | They stay green even in pollution | Same idea as the No Dead Trees mod |
| Warm light at night | 🚧 | Lanterns in warm colours, fireflies over gardens. The lamp-post pole and the beeswax lantern | `LampPrototype.light`. Fireflies: see Ambient life |
| Ambient life (setting) | 🚧 | Butterflies and bees over flower carpet in clean air by day, fireflies over gardens and round lamp-posts and planter boxes at night, songbirds on wind poles and on the timber bench, fence, closed gate and canopy, that scatter from people on foot, trains and cars and return. No effect on the game | `scripts/ambient-life.lua`, all drawn with `rendering`: no entities. Insect flight is baked into 240-frame sheets, so the script only places and fades clips. Each view tries 8 random spots every 30 ticks, so cost doesn't grow with the base. Birds sit by the pole's picture, which the script works out from the wires. `scripts/perches.lua` holds the spots on each kind of perch. Furniture is found by one random spot for each kind every 30 ticks. The game sorts a drawing by its target, so birds on furniture aim at the ground before it, with a picture lifted to the spot. Fence pieces beside a gate stay empty, as the gatepost is drawn over them. 1,700 fence pieces, 272 benches and 96 canopies in one view: 0.026 ms a tick for all scripts, 0.022 before. Nauvis's air pressure (1000) only. Tests: `ambient-life`, `ambient-birds`, and `ambient-pole`, `-bench`, `-fence`, `-gate`, `-canopy` |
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
| Sun boiler | 🚧 | A 5×5 dish of hexagon mirrors over a funnel boiler, for space platforms: 1 water → 10 steam at 315 °C, 10 steam/s (0.6 MW) in Nauvis orbit's 300% sunlight, 20 at Vulcanus, 6.7 at Gleba, 4 at Fulgora, 2 at Aquilo. No power. 10 steel, 100 copper, 10 pipe, 10 green circuits (a heat exchanger, plus the circuits that aim the mirrors); 100 kg. In the mod | An `assembling-machine` with a fixed recipe that runs at Vulcanus's rate. `scripts/sun-boiler.lua` takes back the part of `crafting_progress` the light didn't pay for (measured exact at all five planets), but always leaves a sliver: at 0 the game drops the craft and its water. It reads `solar_power_in_space` of the place, and slides between two planets by `distance` on the way: a platform's own solar multiplier is always 1. It can't go above 600%. It pauses with a full tank, so it has no start or stop sound. The script draws the gauge. 500 boilers cost 0.57 ms a tick |
| Steam thruster | 🚧 | A 4×5 engine: 20.4 MN, a fifth of the thruster's, from 20 steam/s at 300 °C or more, through two inlets that pass steam on. 10 steel, 20 copper, 10 pipe, 5 engine units; 200 kg. In the mod | A `thruster` with both fluid boxes filtered to steam. **It needs steam to have a fuel value**, so with Space Age `compat/steam-propulsion.lua` gives vanilla steam 10 kJ, unless another mod already did, and scales the thruster to it. Steam engines and turbines ignore it. A thruster uses exactly its `fluid_usage` per inlet per tick. Same `effectivity` at every fill, since a steam jet leaves as fast at a trickle |
| Steam propulsion (technology) | 🚧 | Unlocks both, after Space platform thruster: 200 red, green, blue and white, 60 s | `compat/steam-propulsion.lua` |

### MVP build order

1. Garden tiles (proves tiles, items, recipes and tech)
2. Seed bomb capsule
3. Wind turbine (first script, `on_nth_tick`)
4. Planter box / living wall
5. Biogas digester and rainwater collector
6. ~~Birdsong~~ (in, as is blooming: see the optimism layer)

## Backlog

Ideas from the brainstorms of 2026-12-19 to 2026-12-22 that aren't built. None is decided, and none
has been tested in the game unless it says so. **Bold** marks the suggested first picks. Ideas that
already have a row under Features are not repeated, except where a choice is open.

### Waiting for a decision

| Topic | Question | Suggestion |
|---|---|---|
| Living wall | For defence or for gardens? | A real stone wall that plants climb in stages in clean air, slowly healing itself. It connects to stone walls and gates (tested in 2.1.25), but a wall can't change its look, so a script swaps each stage. A low trellis for gardens and a piped moss screen would be separate buildings |
| Fungi | Decoration, or a job in the factory? | Decoration: mushrooms that glow softly at the edges of mature gardens, and a rare fairy ring. Earthly species in cream, ochre and russet, so they don't read as Gleba |
| Cargo over water and cliffs | Airship or ropeway? | Ropeway first: two stations, a line of towers and buckets on a cable, all moved by a script. The airship could be a slow, late showpiece, perhaps a spidertron with hidden legs |
| Sunworks | Which design? | Three sun-powered assemblers, chosen as a direction over planted, salvage and mixed-power lines. The first two rest at night, the third works through it. Concepts exist, none is picked |
| Next vehicle | Build another? | A garden trike that lays garden tiles and paths from its basket. After it, a velomobile for long concrete roads |
| Off-world systems | Merge with the separate eco mod? | Keep them apart. Its planet limits are meters with consequences, which breaks pillar 1 |

### Energy and heat

- **Brick heat store:** soaks up sun by day and keeps neighbouring solar kilns and furnaces smelting after dark.
- **Gravity battery:** a tower that lifts blocks with spare power. Holds much, releases slowly, and its stack shows the charge.
- **Rust battery:** spare power turns rust into iron pellets, and a generator burns them back.
- **Spare-power machines:** run only on power that would be wasted.
- **Sun tower and salt store:** mirrors heat vanilla turbines, at night too. A showpiece with expensive art.
- **Raised solar canopy:** a panel on posts with gardens or belts under it. The sunflower tracker covers part of this.
- **Sun lilies:** round solar panels that float on lakes.
- **Termite chimney:** needs no power and cuts the energy use of machines around it.

### Care and repair

- **Retrofit recipes:** stone furnace + lens = solar kiln, electric furnace + lens = solar furnace, medium pole + timber = lamp-post pole. No new buildings.
- **Mending post:** small drones repair nearby buildings before robots. Could reuse the restoration port's drones.
- **Bio-cement vats:** stone bricks without fire, slower than a stone furnace.

### Water and land

- **Quarry pond:** turns a worked-out ore patch into a pond with reeds, lilies and dragonflies that offshore pumps can use.
- **Reed shallows:** walkable shallows laid on deep water, where reeds and lilies spread.
- **Reed bed:** plants that clean the air when given water, and whose cuttings feed the digester.
- **Reef frame:** on water at the shore. Absorbs pollution, grows stone and brings fish.
- **Leaf raft:** on water. Makes biogas by daylight.
- **Hot springs:** a rare pool of gentle, fuel-free steam. Existing maps would only get it in unexplored land.

### Growing

- **Glasshouse or tree nursery:** slow wood from water and sun, since the base game has no other renewable wood. Must not become endless free wood.
- **Plant fuels:** oil-free recipes for solid fuel and lubricant.
- **Better seed bomb:** a second bomb, bound with honey, that plants more trees.

### Animals

They come by themselves, never starve or die, and are drawn rather than real units.

- **Geese and bats:** mostly reuse the bird flight code.
- **Pond with frogs and dragonflies:** a heron visits in time.
- **Birdhouse, owl box and bat box:** small homes that something moves into.
- **Ducks and swans:** on vanilla lakes near clean land.
- **Factory cat:** sleeps on warm furnaces.
- **Deer and hares:** arrive as restored land matures. The most art of all.
- **Chickens and grazing sheep:** a coop, and sheep under the solar panels.

### Decoration

- **Floors:** flagstone lawn, stone brick path and grass pavers (drafted, not committed), mosaic tiles, a sun medallion.
- **Greenery:** ivy that climbs any building, a pergola, hedges, seasonal garden colours, planted roofs for cargo wagons.
- **Furniture and light:** signpost or notice board, picnic table, festival lights and bunting, solar garden lantern, murals, wind sculptures, stained-glass solar panel.
- **Water:** lily pond, fountain, bird bath.
- **From scrap:** a retired furnace as a planter, a sundial, an overgrown hull plate from the crash site.
- **Lookout:** the interface fades and the camera drifts over the gardens.
- **Paths worn by walking:** routes used often turn to gravel, unused ones grow back.

### Nuclear leftovers

Always optional: spent cells stay harmless, and vanilla reprocessing doesn't change.

- **Cooling pool:** spent cells glow blue in water and give gentle heat.
- **Night bricks:** the brick heat store, topped up by a reactor's spare heat.
- **Winter garden:** a glasshouse warmed by the pool.
- **Uranium battery:** a big, slow accumulator from spare U-238.
- **Uranium glass:** lanterns and path inlays that glow soft green.
- **Atomic garden:** a ring of rare flowers around a gravel centre.
- **Smaller or later:** cloud tower, quiet mound, second-life reactor, sea braids that collect uranium.

### Space platforms

- **Living hull:** overgrown platform floor, made as the overgrown concrete is.
- **Orbital solar furnace:** smelts asteroid ore by sunlight that never sets.
- **Garden dome:** a small tree, flowers and warm light. Each new planet visited could add something to it.
- **Sun sail:** about 4% of a thruster each, without fuel. Steam propulsion was chosen over it as the engine.
- **Smaller or later:** patchwork hull, seed rain onto Nauvis, night mirror, folding tracker, lantern rails, cupola.

### Other planets

- **Gleba: spore garden.** Garden tiles absorb no spores and stop growing above 60. A Gleba version from moss to glowing mushrooms would live on them. Also a Gleba seed bomb and a mycelium lamp.
- **Fulgora: lightning garden.** A rod whose glass flowers light up when struck. Also scrap mosaic floors.
- **Aquilo: heated garden dome.**

### Dropped, and why

- **Pollution meters, caps, waste handling, meltdowns, biter changes:** break pillar 1 or the non-goals.
- **Lightning on Nauvis:** changes the vanilla planet, and damages buildings.
- **Fog tower:** the rainwater collector and restoration port cover it.
- **Grove mister, garden irrigator:** the port plants groves, and only planter boxes need water.
- **Tide mill, shoal turbines:** wind and sun cover them.
- **Sunberries:** needed a planter box that produces things. It grows gardens instead.
- **Kingfisher locomotive:** its look went into the solar locomotive.
- **Pollen, propolis, royal jelly:** three more items for little gain.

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
