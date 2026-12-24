# Art

The mod uses **custom art from the start** (decided 2026-12-19). This folder is for art planning
and source files (Blender scenes, paint files), which don't ship with the mod. Exported sprites
go in `solarpunk/graphics/`.

See [DESIGN.md](../DESIGN.md) for the features these assets belong to.

## Style

**Factorio's own industrial look, mixed with solarpunk. No Art Nouveau** (decided 2026-12-20).

- **Start from Factorio:** practical, engineered shapes that look buildable with Nauvis tech.
  Riveted plates, flanges, bolts, pipes, hinges and lattice steel. Wear, soot and repairs, and
  vanilla's materials and value range.
- **Solarpunk comes from purpose and materials, not ornament:** solar glass, wind and sun
  machinery, plants growing on and around working structures, clean glows, patched and
  maintained parts.
- **Avoid** ornamental curves, whiplash lines, swan necks, filigree and anything that would need
  alien technology to make. A curve has to have an engineering reason.
- **Readability:** keep structures not green, so they read on grass. Greenery is an accent.

## MVP assets

Status: 💡 idea · 🚧 in progress · ✅ done

| Asset | Feature | Pieces | Effort | Status | Notes |
|---|---|---|---|---|---|
| Garden tiles, 5 tiers of rising variety | Garden tiles | One tile sheet per tier, in vanilla's layout | Medium | 🚧 | Made with the factorio-art soil kit, which reuses vanilla's transition masks. **All five tiers are in the mod**, from `examples/garden-grass`, `flower-meadow`, `cottage-garden`, `flower-garden` and `flower-carpet`. Known issues: a faint 4-tile rhythm in the cottage garden, and a faint greyer strip along the flower carpet's 4-tile seams at 1:1 (hard to find at default zoom). Not yet seen in game |
| Garden paths: gravel path | Garden paths | One tile sheet, edge sheets and icon, in vanilla's layout | Medium | 🚧 | Made with the factorio-art soil kit's paving (`blender/fakit/paving.py`), from `examples/gravel-path`. The chips repeat a base set on every tile, so they run on across tile edges, and the path draws its own edge (`blender/fakit/edges.py`: `gravel-path-edge.png` and `gravel-path-edge-mask.png`). Checked in game beside vanilla |
| Garden paths: flagstone lawn, stone brick path, grass pavers, hexagon pavers | Garden paths | Four 8×8-tile textures, a border sheet and an icon each; the same frozen (Aquilo); one mask for the flagstones, one empty mask for the others | Medium | 🚧 | Made in factorio-art, `examples/garden-floors` (`floors.py` renders, `pack.py` cuts the sheets, `shoot_tiles.py` shoots them in game). Method: its `docs/SOILS.md`, "Paved floors in 8 x 8-tile textures". Checked in game beside vanilla on Nauvis by day and night, and frozen on Aquilo |
| Timber boardwalk, timber pier | Timber boardwalk | Two plank textures (north-south, east-west), trim on land, trim with pilings over water, ripple mask, two icons; frozen planks and trim (Aquilo); 22 footstep sounds | Medium | 🚧 | Made in factorio-art, `examples/timber-boardwalk` (`boardwalk.py` renders, `pack.py` cuts the sheets). Checked in game with single tiles, rings, diagonals, other floors and a pond, and on Aquilo beside heat. Footsteps: ElevenLabs walking takes cut into steps by its `sound/make_sounds.py` |
| Timber fence, timber gate | Timber fence | Eight wall connections with variations, gate leaves of 1, 1.5 and 2 tiles that swing open, hung left and right, both ways, gate posts for walls, shadows, remnants, two icons; a snowy version of every piece (Aquilo) | Medium | 🚧 | Made in factorio-art, `examples/timber-fence` (`fence.py` renders, `pack.py` cuts the sheets). The paint is a layer of its own (`--mask`), as the wall's. Checked in game in every connection, beside stone walls and their gates, across rails with trains, and on Aquilo |
| Timber wall, tall timber gate | Timber wall | The same pieces as the timber fence, twice as tall, some with a climbing plant; a snowy version of every piece (Aquilo) | Medium | 🚧 | Made in factorio-art, `examples/timber-fence`, style `board`. The paint is a layer of its own (`--mask`), near white, which the game tints |
| Paint brush | Timber wall, timber fence | Shortcut icons at 56 and 24 px, white tool icon | Low | 🚧 | `art/icons/paint_brush.py` |
| Weather vane | Weather vane | Post, arrow in 64 directions, cups in 12 frames, shadows, 3 wrecks, icon; three signal icons | Low–medium | 🚧 | Made in factorio-art, `examples/weather-vane` (`build_vane.py` renders, `pack.py` cuts the sheets and draws the signals). Checked in game by day, by night and against drifting smoke. No frozen or space look: it can't be built below 400 hPa |
| Overgrown concrete, overgrown refined concrete | Overgrown concrete | One decal sheet (32 tile-sized sprites) and icon each | Medium | 🚧 | Made with the factorio-art soil kit's overgrowth (`blender/fakit/overgrowth.py`), from `examples/overgrown-concrete` and `overgrown-refined-concrete`: cracks, mould and moss painted, the grass in the cracks rendered, on a transparent ground, then cut into the richest tile-sized pieces. The game scatters them over vanilla's concrete material, which the mod references and never copies. Checked in game beside concrete |
| Seed bomb | Seed bomb capsule | Icon, thrown sprite, small burst | Low | 💡 | |
| Planter box (2×2) | Planter box | Building and shadow in three looks (green, wilting, dry) for each of six plantings, icon, a button picture per planting | Low–medium | 🚧 | **In the mod**, from factorio-art `examples/planter-box`: weathered cedar held by bolted steel corners, straps and an edge. The same box in every look, with leaves that droop and brown, then bare cracked soil and dry stalks. Mixed flowers came first; lavender, sunflowers, tulips, ferns and cabbages grow in the same box. For a new one, add it to `build_planter.py`, `export.cjs`, the end of `plantings.lua` and the locale. |
| Beehive (2×2) | Beehive | Building, shadow, sheet of coloured boxes, sheet of 12 lid weights, icon | Low–medium | 🚧 | **In the mod**, a Blender model from factorio-art `examples/beehive`: a brood body with two honey supers, white with some boxes cyan or yellow, flaking paint, a patched tin lid, moss in the seams and grass at the feet. The script lays one of twelve weights on the lid: stones and bricks modelled after the game's items, with their shadows. No frozen or space version: hives only go on Nauvis. |
| Beeswax lantern (1×1) | Warm light at night | Lantern, shadow, flame glow, icon | Low | 🚧 | **In the mod**, from factorio-art `examples/beehive` (`build_lantern.py`): timber posts, a moldy, slightly rusty tin hood with a wire handle, a thick dripping candle. The glow is one additive picture of the flame and its light on the wax and posts. |
| Rainwater collector | Rainwater collector | Building, shadow, water streaks, icon | Low | 🚧 | **In the mod**, from factorio-art `examples/rainwater-collector`. Weathered copper panels, a bolted steel rim and a drain grate above a tank with a gauge, handwheel and climbing plants. The gauge copies the storage tank's window: same size, riveted frame and dark-edged glass, see-through so the game can show the water behind it |
| Lamp-post pole | Warm light at night | Pole, shadow, lantern glow | Low | 🚧 | **In the mod**, from `examples/lamp-post-pole`. Timber pole with a caged amber lantern. Not yet seen in game |
| Wind pole | Wind pole | Pole in 4 directions, shadow, 24-frame rotor and its shadow, water reflection, 4 remnants | Medium | 🚧 | **In the mod**, from `examples/wind-pole`. Vanilla big pole's colours with four helical steel blades. Not yet seen in game |
| Solar kiln (2×2) | Solar kiln | Kiln, 64-frame lens animation, shadow, fire glow, fire flicker, ground light, frozen patch (Aquilo) | Medium | 🚧 | **In the mod**, from `examples/solar-kiln` (`mods/fa-solar-kiln`): the 3×3 stone kiln under a sun-tracking Fresnel lens, scaled by 2/3. Its fire flicker is baked by `art/make_furnace_fire.py` |
| Solar furnace (3×3) | Solar furnace | Cut-down tank, 64-frame lens animation, shadow, flickering glow and hot grate like the electric furnace's (no flames), its light on the body (`art/make_furnace_light.py`), ground light, frozen patch (Aquilo) | Medium | 🚧 | **In the mod**, from `examples/solar-furnace-steel` (`mods/fa-solar-furnace-steel`): an old storage tank cut down and patched with salvaged plate, its firebox in the same blue-grey, under the same lens. The user picked this look from three (patchwork plate, twin boilers, cut-down tank), then asked for it closer to the electric furnace: its blue-grey and pale grey, a studded door, riveted girders, studs and pipes round the edges |
| Bicycle | Bicycle | Parked (on its kickstand, wheel turned) ridden (8 pedalling frames) and fallen on its side, 64 directions each; player-colour mask for the frame and the rider; shadows; wreck in 16 directions; icons; 7 sounds | Medium | 🚧 | **In the mod**, from factorio-art `examples/bicycle`: a step-through in the player's colour with cream guards, a wicker basket of seedlings, a wooden rack and a little moss. The rider is Wube's own printable model of the engineer (CC BY-NC 4.0, credited in the sheets' `CREDITS.txt`), posed and painted after the game's sprites. The bell is synthesised and the other sounds are ElevenLabs takes, by `sound/make_sounds.py` there. No frozen look (vehicles don't freeze) and none for space (it needs gravity) |
| Solar rover | Solar rover | 64 directions, player-colour mask, shadow, glow, 4 electric-motor sounds | Medium | 🚧 | **In the mod**, from `mods/fa-solar-rover`. Open-frame buggy with a glass canopy, a seedling crate and eight wired battery cells between the wheels. Its 256 px technology icon is built from the packed sheets by `examples/solar-rover/battery/make_sheets.py`. Sounds are provisional picks. Not yet seen in game |
| Biogas digester (4×4) | Biogas digester | 16-frame stirrer; pit, drum and shadow at 16 heights, each in 4 directions; icon | Medium | 🚧 | **In the mod**, from factorio-art `examples/biogas-digester`, through `art/make_digester_levels.py`: a mouldy brick pit under a rusty steel drum that floats on the gas. The frost (over the building, and over the drum at each height) and three remnants come straight from the kit: `make_digester_levels.py` leaves them alone |
| Biogas generator (3×3) | Biogas generator | 32-frame flywheel and piston; base and shadow, each for two directions; icon | Medium | 🚧 | **In the mod**, from factorio-art `mods/fa-biogas-generator`: a one-cylinder gas engine over a flat, copper-ringed flywheel. Its haze is vanilla's smoke picture and its beat is vanilla's steam engine, slowed. Remnants in four directions, and a frozen patch for each picture that fits any frame of the flywheel |
| Fertilizer | Fertilizer | Icon, thrown sprite, small burst | Low | 🚧 | **In the mod**: icon, a tumbling pouch and its shadow, crumbs (a particle in 10 shapes) and a puff, in `graphics/fertilizer/`. The burst also throws a few of the seed bomb's leaves |
| Soil sprayer | Soil sprayer, soil tonic | 2 icons, water jet, mist, 3 sounds | Low | 🚧 | **In the mod**, from factorio-art `examples/soil-sprayer`: the jet (`burst.png`) and mist in `graphics/entity/soil-sprayer/`. The landing also uses the restoration drone's drops and rings |
| Solar locomotive, charging post | Solar locomotive | Locomotive in 256 directions with player-colour mask, shadow, wheels, headlight glow, charge lights and remnants; post with gauge, plug and cable; icons, technology picture, electric sounds | High | 🚧 | **In the mod**, from factorio-art `examples/solar-locomotive` and `examples/charging-post`. Moulded plastic body with a solar roof, battery cells along its side, mould and leaves. 160 more frames tilt it on Elevated Rails ramps (`render_slopes.sh`). The post's wreck is in 4 variations (`examples/charging-post/make_wreck.py`) |
| Sun boiler (5×5) | Sun boiler | Trembling 32-frame hexagon dish, base, floor plates, shadow, mirror shimmer, funnel glow; gauge steam and bubbles; boiling loop; icon | Medium | 🚧 | **In the mod**, from factorio-art `examples/sun-boiler` (branch `claude/space-buildings`). The dish's shape and lean come from a ray-traced simulation. Space platforms only, so no frozen patch. No remnants yet |
| Steam thruster (4×5) | Steam thruster | 32-frame shaking engine, base, floor plates, shadow, bell glow, bell rim drawn over the jet, steam jet, ice glints; roar, valve, start and stop sounds; icon | Medium | 🚧 | **In the mod**, from factorio-art `examples/steam-thruster` (branch `claude/space-buildings`). The jet's shape comes from a gas simulation. Space platforms only, so no frozen patch. No remnants yet |
| Restoration port (4×4) | Restoration port | Round pool in a thin ring, mouldy at its foot, with a spiral hatch, a rising refill tube and four charging arms; drained and frozen looks, shadow, glow; a drone in 16 directions (flight, watering, hatch) with shadows; spray drops, splashes, mist and damp ground; 5 spray sounds; item and technology icons | **High** | 🚧 | **In the mod**, from `examples/restoration-port` and `examples/restoration-drone` (factorio-art branch `claude/restoration-port`): `make_renders.py`, then `make_sheets.py`. The picture has a hole where the game's own water shows. Pipes connect on the west and east |
| Butterflies, bee, fireflies, songbird | Ambient life | Three butterflies and a bee on baked 240-frame flights with shadows, two clips of three fireflies, a bird in 16 flying directions with shadow and in three perched poses | Low | 🚧 | **In the mod**, from factorio-art `examples/ambient-life`. Drawn about 1.6 times larger than first modelled, to read at normal zoom |
| Timber canopy (6×6 roof, 1×1 post) | Timber canopy | One roof, four vines in three stages laid over it, two posts, nine shadows, lamps for the light map, two remnants, icon | Medium | 🚧 | **In the mod**, from factorio-art `examples/timber-canopy`: `run.sh`, then `pack.py`. The vines are only what differs from the bare roof, so the timber is stored once. Weathered glulam, silver-grey on top and honey on the sides, with short splits at the beam ends, moss at the joints and faint rust at the bolts, painted steel arms and glass skylights. The model is stretched north to south so that roofs meet tile to tile. Checked in game under a train, by day and night. No frozen art: it can't be built on Aquilo |
| Timber bench (2×1) | Timber bench | Bench and shadow in four directions, remnants in four directions, icon, two sitters in four directions with a mask and shadow each | Low | 🚧 | **In the mod**, from factorio-art `examples/timber-bench`: `run.sh`, then `pack.py`. The five other looks: `run_variants.sh`, then `pack_variants.py`, one sheet each; their window icons are `graphics/gui/bench-*.png`, the 64 px of `grade.py`. The siblings' silver-grey boards on round log posts, one honey board in the back, split ends, moss and grass at the feet, faint rust at the bolts. From the side its back reclines further, so that the boards show. Checked in game under the canopy, on the boardwalk, beside planter boxes and with players in front of and behind it. No frozen art: it can't be built on Aquilo. **The sitters** (`sitters.py`) are Wube's model without its backpack, which hid the bench: the first leans back, the second leans forward. They are cut to the bench, so the script draws them over it |
| Timber wind turbine | Timber wind turbine | Tower, animated rotor, animated shadow, hand-laid remnants | Medium | 🚧 | In the mod. The art is on factorio-art branch `claude/timber-wind-turbine`: `examples/timber-turbine` has the model, the other two concepts and the wreck. Kept off Aquilo by the pressure condition, so it needs no frozen variant |
| Sun lily | Sun lily | A loop of 48 frames on the waves, still shadow and remnants | Medium | 🚧 | In the mod. The art is in factorio-art `examples/sun-lily`: the model after the Hapcheon Dam flower, with the float pipes of Ocean Sun's solar rafts round its petals since 2026-12-24, and the three looks shown first. Nauvis and Gleba only, so it needs no frozen variant |
| Wind turbine | Wind turbine, Wind turbine 2 | Tower, animated rotor, animated shadow | **High** | 🚧 | Both tiers are in the mod and in the factory capture. The art is on factorio-art branch `claude/wind-turbine-93c95d`. The pressure condition keeps them off Aquilo, so they need no frozen variant |
| Living wall | Planter box / living wall | Full set of wall connection pieces (~10+) | **High** | 💡 | Candidate to move after the MVP |
| Icons | All of the above | ~15 item and technology icons | Low each | 💡 | Many of them, so budget time |

## Suggested order

1. **Style test:** a planter box on a garden tile, next to a vanilla assembler. It covers
   materials, greenery, readability and fitting in with vanilla.
2. Garden tiles and flower decoratives
3. Seed bomb, rainwater collector, lanterns
4. Biogas digester
5. Wind turbine
6. Living wall, if it stays in the MVP

## What every asset needs

- **Match vanilla's camera and sun direction**, so new buildings sit naturally next to vanilla ones.
- **High-res sprites drawn at `scale = 0.5`**, which is 64 px per tile, as vanilla does.
- **Shadows in a separate layer.** Add glow or light layers where something lights up at night.
- **Icons:** 64 px for items and 256 px for technologies.
- **Frozen variants** only for buildings that can be placed on Aquilo (Space Age). Use surface
  conditions to keep a building off Aquilo when the frozen art isn't worth drawing.

## Open questions

- Who makes the art? Options: Blender 3D for buildings, 2D painting for tiles, decoratives and
  icons, kitbashing free assets, or commissioning an artist.
- Which **signature motif** repeats on every building? It has to fit the Factorio style, for
  example a stencilled sun emblem, a standard solar-glass panel, or a planter bolted to the frame.
