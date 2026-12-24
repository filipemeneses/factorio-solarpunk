# Suit study: from real flight hardware

A suit unlocked by Fulgora's science, beside the mech armour. 2026-12-22. Only the
direction below is decided. The photo-like pictures are FLUX concepts, the first
pictures are renders of a rough model, and every number under "Proposal" is a first guess.

## Current direction

Decided by the user on 2026-12-22: **no solar panels, no water jets**, and an endgame feel. The suit flies by
default, and the gear the player puts in its grid should feel like part of what flies it.

![The rough model: folded on the ground, open in the air](suit-model.png)

At game size, all eight directions:

![At game size](suit-game-size.png)

The model is Wube's own engineer, "Factorio Player Character"
([CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/)), without his backpack and wearing the suit.

- **Body:** Yale's Nomad Suit ([below](#the-nomad-suit-up-close)): plain panels, here of undyed wool, that open over bright weaving.
- **Flight:** three small ducted fans on each side, in a folding wing. On the ground the wings lie flat against the
  back. For take-off they swing out beside the shoulders and blow down past the arms. This is the layout of the
  [EJ-1H](https://evtol.news/electric-jet-aircraft-ej-1h-jetpack), which has three fans a side above the shoulders.
  An earlier version had the fans at the hips; no real pack does that, and the air would hit the legs.
- **Coat:** seven tails. Closed, only a bright hem shows. In flight they part and trail behind.
- **Motors:** superconducting, which is why the suit comes after Fulgora. NASA's
  [HEMM](https://technology.nasa.gov/patent/LEW-TOPS-140) is designed for over 16 kW/kg and 98% efficiency. That is a design
  goal and not a measured result.
- **Power:** whatever the player installs, on an open rack between the wings.

**Why it convinces:** electric jet packs fail on their batteries. SkyPak V2 uses 84 kW and empties its 1.82 kWh battery
in about two minutes. The game's endgame gear removes that limit even with real numbers:

| In the grid | Real-size flight at 84 kW |
|---|---|
| Personal battery MK2 (100 MJ) | about 20 minutes |
| Personal battery MK3 (250 MJ) | about 50 minutes |
| Portable fission reactor (750 kW) | endless, 9 times what is needed |
| Portable fusion reactor (2.5 MW) | endless, 30 times what is needed |

Not chosen: [ion wind](https://news.mit.edu/2018/first-ionic-wind-plane-no-moving-parts-1121), MIT's plane without moving
parts. It is silent and very Fulgora, but it has only carried a small plane and needs wide rows of wires.

### Biological, without leaves

The first model was grey metal ([picture](suit-metal.png)). This one is grown and mended:

- **Wings after a dragonfly's:** a spar of bent silver timber along the front, a few ribs where they carry load, and flax
  skin between them. On the ground they lie under a beetle's wing covers (see below).
- **Broad, swept fan blades**, after the owl, whose wings are known for quiet flight. How much quieter is untested.
- **Materials:** undyed wool coat with patches, mushroom leather belt, honey resin where wood was repaired.
- **Pack:** the reactor glows amber behind honeycomb, and mushrooms and moss grow in the greenhouse.

**How the wings fold.** With the fans facing out, the pack between them looked like a face from behind: a round reactor,
a row of bright batteries as teeth, and fans for eyes. Five answers, tried at game size:

![Five ways to fold the wings](suit-folding.png)

The user chose the **loose beetle covers**, opened lower and wider than at first: they then follow the wings instead of
standing up beside his head. On the ground they meet down his back in the player's colour, with pale timber ribs. For
take-off they part and lift, and the wings swing out from under them.

![Take-off, hover and landing](suit-takeoff.gif)

Take-off is 24 frames: covers, wings, a short crouch, then he rises and leans into flight. The small figures run at
the speed of the game's own take-off, the large ones at half of it. Landing is the same film backwards.

![Running](suit-run.gif)

The run has the game's own 22 frames and stride (0.13 tiles a frame), so his feet stay where they land. The coat flies
open in front, and his heels kick up the tails.

![Mining](suit-mining.gif)

He mines with a pickaxe of silver timber, its steel head curved like a beetle's horn and bound on with honey resin. The
loop has 26 frames and strikes on frame 19, when the game throws its chips.

### Beside the mech, in the game

![Mech and suit, day and night](suit-beside-mech.png)

![Before and after](suit-render-before-after.png)

Drawn by the game (`ingame.py` in factorio-art). The wool and timber are darker and warmer, the coat hangs in folds, the covers
have deep ridges and chipped paint, and he has pouches, buckles and rivets big enough to see. At night only his headlamp,
gauge, batteries and reactor shine. These are single pictures in eight directions, not yet the animations.

**In flight he glows like a firefly** ([film](suit-night.mp4), the mech above, the suit below): the wing veins and fan rings light
up and beat slowly, amber light falls on the water, sparks drift behind him instead of smoke, and the air under the fans
wavers. That is drawn: no sprite can bend the scenery in Factorio. Closed, a line of light shows down his back. No script.

### Icons and sounds

![Inventory icon](solarpunk-suit.png) ![Technology icon](solarpunk-suit-technology.png)

As the game's armours: the inventory icon is an empty helmet and torso from the front, the technology icon the whole suit
with its shadow. Suits up to the MK2 lie in pieces there; the mech stands, so this one flies.

[Hear them with the animations](suit-sounds.mp4). Flight and eight strides are made with ElevenLabs. Take-off and
landing are put together from ElevenLabs parts at the moments of the animation: claps of the covers, a whoosh, a footfall, and
the flight sound itself played slower for the fans. Each is as loud as the mech's sound it replaces. The user chose to keep them;
they have not been heard in the game yet. An earlier, calculated set can still be made with `make_sounds.py` in factorio-art.

### How the game improves its armours

| Armour | Physical resistance | Grid | Extra slots | Research | What is new |
|---|---|---|---|---|---|
| Light | 3 / 20% | none | 0 | from the start | armour |
| Heavy | 6 / 30% | none | 0 | 30 red | more armour |
| Modular | 6 / 30% | 5x5 = 25 | +10 | 100, green | **a grid** |
| Power | 8 / 30% | 6x8 = 48 | +20 | 200, blue | twice the grid |
| Power MK2 | 10 / 40% | 10x10 = 100 | +30 | 400, military and utility | twice the grid again |
| Mech | 10 / 50% | 10x12 = 120 | +50 | 5,000, space and electromagnetic | **flight** |

- No step makes any number worse.
- The grid is the real upgrade: speed, shields, robots and power all come from what the player puts in it.
- A new ability comes rarely, twice in six armours, and then the other numbers barely grow: modular armour resists hits no
  better than heavy armour, and the mech's grid is only 20% larger.
- Resistance has nearly stopped: from MK2 to mech, acid and explosion do not change.
- Only the mech is built from the armour before it (one MK2). Quality adds a row and a column to the grid per level.
- An armour can carry only these things: resistances, grid, slots, flight, sounds and looks. Not speed or health.

### In the mod: 12x12, made from the mech

`prototypes/compat/beetle-suit.lua`: the mech's 50 slots and flight, the modular armor's resistances, a 12x12 grid, its own
icons and sounds.
Made from a mech armor and researched after it. The user confirmed the name, recipe and research cost.

He has pictures of his own for everything ([film, by day and by night](suit-in-the-mod.mp4), [digging](suit-digging.mp4)):
standing, running, shooting, digging, take-off, flight, landing and fallen, with lights that grow as the wings open. The game
shows a gun only while he shoots, so he holds a small rifle then, whatever weapon he has; in flight his hands stay on the grips.
About 1,700 renders make 14 MB of sprites.

Measured in the game (`dev/tests/beetle-suit.lua`). All carry 2 fusion reactors, 4 exoskeletons, 4 roboports, 4 batteries and
toolbelts up to 50 slots, then as many MK2 shields as fit. Hits are of 100 damage, shields full, down to 60 health.

| | MK2 | Mech | Beetle suit |
|---|---|---|---|
| Shields that fit | 0 | 8 | 14 |
| Physical hits | 4 | 31 | 35 |
| Acid hits | 7 | 47 | 46 |

It was first tried beside the mech, made from an MK2 with the MK2's resistances and slots. At 12x12 it still outlasted the
mech (37 physical hits to 31), so it became the step after, with the mech's
resistances (51 and 77 hits). That made the mech obsolete, so on 2026-12-24 the user chose softer armor for it.

The pack is no longer symmetrical either: batteries stand up one side, and nothing bright sits in a row. It is hidden on
the ground and open to see in flight.

### Would it really fly?

Simulated from the model's own shape, at 1.85 m tall and 137 kg: an 80 kg man, a 25 kg pack, 20 kg of wings and 12 kg of
coat and vest. The kit's masses are guesses. The scripts are in factorio-art, `examples/solarpunk-suit/simulate`.

![Air speed round the suit before and after the changes](suit-airflow.png)

| Question | Result |
|---|---|
| Are the fans big enough? | Yes, just. They are 19 to 22 cm wide and must lift 23 kg each. A [195 mm fan on sale](https://www.turbines-rc.com/en/schubeler/2117-schubeler-ds-215-dia-hst-195mm-carbon-edf-ducted-fan-motor.html) claims 25 kg |
| How much power? | About 80 to 100 kW, close to the 84 kW of SkyPak V2 |
| How fast is the air? | About 280 km/h under the fans, and mostly spent by the height of his feet |
| Does he balance? | Only if he leans 23 degrees forward with the wings level, so that his weight hangs under them |
| A 12 m/s gust? | Leans 4 more degrees, drifts 30 cm |
| One fan stops? | Holds if every fan can push 1.6 times its hover share. At 1.3 times he falls |
| A whole wing stops? | Falls. The two wings need separate power lines and motors that never share a fault |
| Does the coat get in the way? | No, it takes less than 1% of the push |

The table is for the first, metal wings. The flax wings balance the same, and 96% of the push became lift against 83% for
metal on the same 22 mm grid. With the beetle covers open it is 91%: the air
rushing into the fans pulls the covers down, but does not run short.

What it changed: he leans forward with level wings, and holds two control sticks. With his arms spread, the inner fans
blew on them and lost over 3% of the lift; now it is under 1%.

What is still weak in reality: **noise**, which small fast fans make a lot of. Fans half as wide again would need about
a third less power and be roughly 10 dB quieter, but would not fold onto his back.

Limits: the airflow grid (18 and 22 mm) is too coarse for blades and for the wings' own drag, which came out as 10 to 17%
of the push depending on the grid. The pilot is a rigid body, and the controller knows its position perfectly. Take-off,
landing and air thrown back by the ground were not simulated.

### How the player's gear takes part

| Gear | What it does in flight | How it shows |
|---|---|---|
| Nothing | Flies as fast as the mech on the suit's own cell | Fans turn slowly, gauge dim |
| Batteries | Feed the fans: faster flight until they run out | Lit cells on the rack, gauge falling |
| Reactor | Feeds them for good | Glowing core, full fan sound |
| Exoskeletons | Already speed up flight in the game | Leg braces, if the art allows |
| Greenhouse or hive | Their own work, see [Modules](#modules) | In the lower half of the rack |

Running out never stops a flight: it only takes the extra speed away. So nobody is dropped or stranded.

## What the real designs give us

| Source | What it is | What we take |
|---|---|---|
| [Electric Jet Aircraft EJ-1H](https://evtol.news/electric-jet-aircraft-ej-1h-jetpack) | Six ducted fans just above the shoulders, three a side; U strut on the back; batteries in the pack; two upright handlebars; roll bar | Suit A |
| [SkyPak V2](https://evtol.news/ascend-dynamics-skypak-v2) | Twelve 7 kW motors (84 kW), welded aluminium frame, about 2 minutes of flight | Why batteries alone are a poor way to fly |
| [Martin Jetpack](https://en.wikipedia.org/wiki/Martin_Jetpack) | Two big carbon and Kevlar ducted fans, 2.4 m wide, 200 kg, petrol, about 30 minutes | Suit B |
| [Bell Rocket Belt](https://en.wikipedia.org/wiki/Jet_pack) | Hydrogen peroxide turned to steam and oxygen, about 30 seconds | Steam nozzles (suit C) |
| [NASA Manned Maneuvering Unit](https://en.wikipedia.org/wiki/Manned_Maneuvering_Unit) | White backpack over the life support, with fold-down control arms | Pack shape and arms (suit C) |
| [Lunar Jetpack Mobility, IAC 2025](https://dl.iafastro.directory/event/IAC-2025/paper/100405/) | Clip-on pack flying on stored water, with electric steam jets and water-splitting thrusters | Water as the thing you refill (suit C) |
| [Draper's V2Suit and jet pack](https://spectrum.ieee.org/tomorrows-space-suit-personal-gravity-pack-comes-standard) | Four baseball-sized gyroscopes steady the wearer; two thirds less fuel in simulation | Gyroscope belt (suit C) |
| [MIT's printed solar cells](https://news.mit.edu/2022/ultrathin-solar-cells-1209) | Paper-thin cells on Dyneema, about 370 W/kg, over 90% left after 500 rollings | Dropped with the solar panels; it led us to Dyneema |
| [MIT Space Nomad Suit](https://www.media.mit.edu/projects/mechanical-artifact-ultra-space-nomad-suit-1/overview/) | Layered Dyneema, cotton and a reworked coverall | The body: see [below](#the-nomad-suit-up-close) |
| [Cornell's urine recycler, 2024](https://www.frontiersin.org/articles/10.3389/frspt.2024.1391200/full) | Water recovery in a 38 x 23 x 23 cm, 8 kg backpack | A water plant does fit on a back |
| [NASA Veggie](https://en.wikipedia.org/wiki/Vegetable_Production_System) | Plants in fabric pillows under red and blue light, under 8 kg, 90 W | Greenhouse module |
| [Boxed bumblebees](https://www.biobees.co.nz/products/standard-hive) | A queen and about 80 workers in a 345 x 240 x 210 mm box | Hive module: a real one is backpack-sized |

Not read, as the sites refused: the Augmented Jump paper (a backpack of 16 electric fans, known only from a
search summary) and MIT's thesis on a gyroscope jet pack. Cornell's and the bee box's figures also come from
search summaries. Of the IAC 2022 paper on a wearable algae life support, only the abstract was available.

## Earlier concepts

Kept for the record. The water suit was turned down as unconvincing.

**A. Six fans** (EJ-1H)

![Six fans](a-six-fans.jpg)

**B. Twin duct** (Martin)

![Twin duct](b-twin-duct.jpg)

**C. Water suit** (MMU, Bell, IAC 2025, Draper)

![Water suit](c-water.jpg)

In the pictures the fans of A and B tilt forward. The real ones blow down.

## The Nomad Suit up close

Yale students made it in the course "The Mechanical Artifact: Ultra Space", and it flew on a zero-gravity
flight on 20 May 2022. Facts from [Yale News](https://news.yale.edu/2022/08/10/yale-project-brings-creative-expression-space-flight)
and the [MIT page](https://www.media.mit.edu/projects/mechanical-artifact-ultra-space-nomad-suit-1/overview/); looks from their photos and drawings.

**Its main idea:** grey outside, bright inside. The skirt is layers of colourful woven cotton under a grey
Dyneema skin. A pull on the chest spreads the layers and shows the weaving, which Yale compares to a peacock's
tail. In the air the layers floated open as hoped. The first concepts here missed this: they were plain coveralls.

| Real part | How it was made | On our suit |
|---|---|---|
| Vest | Dickies coveralls cut at the waist, sleeves off, worn back to front | A vest that is visibly a reused engineer's coverall |
| Skirt | Uneven grey panels, silver edges, thick woven checks and stripes beneath | Seven short coat tails, closed on the ground and open in flight. The weave takes the player's colour |
| Chest plate | Carbon-fibre telescopic pull in a four-lobed plate with a round fixing at each corner, two tubes running down | The flight control: pulling it opens the panels and starts the fans. Its ring shows the charge |
| Headpiece | Silicone crowned with moss, about 40 lb by one account; tied to the cabin in flight | The engineer's own helmet in the player's colour, with the moss on one shoulder. No tall horns: at game size they would look like an animal's ears |
| Sleeve | Inflatable, from an aeroplane life vest, so two people can sense each other | A life-vest collar, orange when inflated |
| Amulet | Titanium and plastic capsule; spinning in weightlessness opens it, and lenses show a picture from home | A small capsule at the collar |
| Pockets and ties | Leftovers of the coveralls | Seed pockets, mismatched on purpose |

What this gives the game, all still ideas:

- **Flight changes the outline and the colour**, so everyone can see who is flying. The engine has separate
  animations for take-off, flight and landing, so the panels can open and close in them.
- **The tails open for the camera.** The game looks down from above, so the weaving shows between the grey panels as
  they part. Weaving under raised panels would never be seen.
- **Broad patterns only.** The plain engineer's sprite is only about 100 pixels tall (the mech's about 155), so fine weaving would turn to noise.
- **Nothing ornamental.** The weave is plain hand weaving and the panels are patched work cloth, which keeps
  to the mod's rule of no Art Nouveau.

To avoid copying: this is the work of named students, so ours takes the principle and not their
shapes, weave pattern or drawings. If it goes into the mod, credit the inspiration.

## Modules

Optional equipment, one or both, limited only by the space in the grid.

- **Greenhouse:** while switched on, bare ground you walk over turns green as the soil sprayer does it. It holds
  its own charge and refills from the suit's reactor or batteries.
- **Hive:** garden plots around you bloom faster, as they do near a beehive. It takes no electricity: the bees
  recover near flowers.

![An earlier picture of both, on the water suit](c-modules.jpg)

## Proposal

First guesses, to be tuned in play:

- The fans draw 600 kW in flight, so one fission reactor (750 kW) is enough and a fusion reactor leaves 1.9 MW for
  other gear. Batteries alone give the extra speed for about 3 minutes (MK2) or 7 (MK3).
- With power, flight is 40% faster than the mech's.
- Smaller grid and weaker resistances than the mech, which stays the fighter's suit.

## What the engine does (measured headless in the installed 2.1)

- A module of type `electric-energy-interface-equipment` holds its own charge, never feeds other equipment, and
  a script can spend it. With `input_flow_limit = "0W"` only a script fills it (the hive).
- A module with its own equipment category doesn't fit in vanilla armour.
- Swapping the worn suit for another item by `set_stack` changes its look or ability. Equipment and its charge have to be copied over by
  script; a full inventory of 120 slots stayed whole.
- **The fans can be real equipment.** Script sets `power_usage` of an `electric-energy-interface-equipment` to 1.5 MW (for the test) in
  flight and 0 on the ground, and the game draws it from the grid. An MK2 battery fell from 100 to 88 MJ in about 8 seconds.
  A fusion reactor kept the fans' buffer full, a fission reactor left it almost empty, so a script can tell them apart.
- Speed in the air: 8.9 tiles/s bare, 12.4 with `character_running_speed_modifier` at 0.4, 14.3 with two exoskeletons.
  That modifier is shared with other mods, so add to it and take the same amount off.
- No longer needed: `provides_flight` belongs to the item, so a grounded suit is a second item without it, which may have no
  `collision_box` or `drawing_box`.
- **Swapping to it over water kills the character on the next tick.** On land after landing it is safe.

Still to test: a real player's open armour window during a swap, quality, and multiplayer.

## Art

The mech uses about 1,570 body frames, each with a colour mask and a shadow. Parts on the rack can be extra layers
over the same body frames, but every combination is an item of its own. Three power looks (none, batteries, reactor)
are affordable; showing every piece of gear is not. Lights and sound can carry the rest. The body can start from Wube's engineer model, already posed for the
bicycle (CC BY-NC 4.0, with credit). The concepts and their prompts are in factorio-art,
`examples/solarpunk-suit` (branch `solarpunk-suit`).
