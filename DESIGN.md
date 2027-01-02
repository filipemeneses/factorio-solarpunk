# Solarpunk — design

A Vanilla+ mod that gives Factorio a hopeful, green, solarpunk layer: gardens, wind and sun, repair and reuse.
It begins on Nauvis and, with Space Age, goes on to the other planets and to ships.

This file says why the mod is as it is, what was turned down, and what is still open.
*The user* is the person whose mod this is, and who decides.

| Looking for | Go to |
|---|---|
| What each thing does, its numbers, recipe and unlock | [ITEMS.md](ITEMS.md) |
| How our things compare with the game's | [COMPARISONS.md](COMPARISONS.md) |
| The real things behind them | [SOURCES.md](SOURCES.md) |
| What changed when | [the changelog](solarpunk/changelog.txt) |
| What we measured, and how the game behaves | [research/how-it-works.md](research/how-it-works.md) |
| The long version of this file, as of 0.32.0 | [DESIGN.md of 0.32.0](https://github.com/filipemeneses/factorio-solarpunk/blob/0.32.0/DESIGN.md) |

[Philosophy](#philosophy) · [Decisions](#decisions) · [Not confirmed yet](#not-confirmed-yet) · [Backlog](#backlog) ·
[Dropped, and why](#dropped-and-why) · [Compatibility](#compatibility) · [Code conventions](#code-conventions)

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

### Non-goals

- Changing biters, adding pollution penalties, or adding any moral scoring. (Worn land is only a look, and can be
  turned off.)
- Changing or removing vanilla recipes and technologies.
- New planets or a full overhaul.

## Decisions

Each line says what was decided, why, and what was turned down, with the date of the decision that holds now. What is
still only suggested stands under [Not confirmed yet](#not-confirmed-yet).

### Rules for everything

- **A layer on vanilla.** Add to its chains, never replace them. Biters keep their behaviour, expansion and evolution.
  *(2026-12-19)*
- **The base game is enough.** Space Age and the other mods are optional and unlock extras. *(2026-12-19)*
- **Art of our own, not tinted vanilla,** in Factorio's own industrial look. Everything should look like something the
  engineer could build with Nauvis tech. Ornate Art Nouveau would read as alien. See
  [art/README.md](art/README.md#style). *(2026-12-20)*
- **The main menu stays as it is:** no theme song, music or scenes. Changing it is for overhauls. A theme was made and
  dropped. *(2026-12-20)*
- **No limit on the number of things.** The first plan was 10 to 15 buildings. Now each idea has to pass the
  [test](#the-test-for-any-new-idea). *(2026-12-22)*
- **Nothing changes the player's land unasked.** *(2026-12-23)*
- **Nothing of ours makes ore, brings it back or makes a patch last longer.** The user: "cleaning ore patches, to me,
  feels as a progression in the gameplay". *(2027-01-01)*
- **Gleba's balance is left alone:** spoiling, spores, harvests and attacks. The user finds it risky to touch.
  *(2026-12-28)*
- **Steam propulsion and the daisugi grove are balanced from real figures,** at the ratio the game's own thruster has
  to real engines, about 45 times. *(2026-12-21)*
- **What looks the same from every side can be turned,** as a single thing that can't stops a whole blueprint from
  turning. Port, sun boiler, pond and sun lily stay as they are at the user's word, though the first two were ready
  and tested (branches `item/turn-all` and `item/turn-pond-lily`). *(2026-12-28)*

### Unlocks, help and settings

- **What helps the factory costs science,** about as much as the game's nearest neighbour. What is only nice to look
  at costs a little, and opens in small groups. Free is what comes with a new place: the first hot spring, the first
  thing made of a planet's ground. All of it is on the research screen. The user chose this over opening things by
  making others, which the mod did from 0.17.0 to 0.21.0, as it is closer to the game: a craft that unlocks something
  is a lesson for the first hour. *(2026-12-28)*
- **Retired machines** are the exception: too many for the research screen, each opens once its machine has been made.
  *(2026-12-28)*
- **No technology asks for a pack that can't be made when it comes up,** and what it unlocks can be made.
  *(2026-12-28)*
- **An update never closes what was open.** *(2026-12-28)*
- **Gardening costs 10 red packs** and opens the planter box, sprinkler, garden grass and sapling. The rainwater
  collector comes after it, for 10 more. Before, one had to grow 50 tiles first, and a player couldn't find out how.
  *(2026-12-30)*
- **The sunflower tracker costs 50 rounds,** half of its neighbours, as it saves a factory little. *(2026-12-28)*
- **Strong things need a planet.** With Space Age, offshore wind asks for Gleba and Fulgora. *(2026-12-31)*
- **Hardy plants is the endless research,** paid with science packs. It was first built by deeds, with planted trees
  filling the bar. With Space Age it asks for Gleba's science. It doesn't make boxes clean more, or it would be an
  endless filter, and bees, deer and wild trees still want clean air. Slower spoiling and stronger solar panels are
  left to other mods. *(2027-01-01)*
- **Everything of ours has one crafting tab,** in the order of the game's tabs, with the retired machines last. Turned
  down: a tab for gardens and decoration only, with the machines beside the game's, and all decoration at the end.
  *(2027-01-01)*
- **No switches that turn technologies off.** A player asked; the user wanted none. *(2027-01-01)*
- **Hot springs only for whoever asks for them,** as they change a world. Older saves keep theirs if somebody has
  earned the technology or built a tap. *(2027-01-01)*
- **Help is pages in Tips and tricks:** seven, listed from the start and never suggested. They bring no alert or
  warning. The user turned down a notification after an hour, and left out pages on sun and wind and on biogas, which
  the items' texts cover, and on night life, which is nicer to discover. *(2026-12-22)*
- **Achievements celebrate firsts, not totals.** The first plan was "plant 1,000 trees" and "100 MW". One is secret.
  *(2026-12-24)*

### Land, trees and air

- **One rule for clean air:** up to 60 pollution, where vanilla trees start to lose leaves. So players can read it off
  the trees. *(2026-12-20)*
- **Gardens grow in dirty air too, only slower:** half as fast in air twice as dirty, until they stop at 1,200.
  Before, they stood still just where the factory is, against pillar 4. The user chose this over an even fall to a
  stop at 300, which would have left a mid-game base without gardens. Wild things still want clean air: it is what a
  clean corner is worth. *(2026-12-24)*
- **The restoration port turns desert into grassland for good,** with drones of its own that join no robot network.
  Real ground, in a mix of green and dry. It never fells a tree it can't replace. Considered first: fog nets, a spray
  cannon and real roboport robots. *(2026-12-20)*
- **"Restored land needs its port" is a setting, off by default.** A player asked for desert that takes land back. It
  is slow, and any standing port counts, as rules about lakes, rain or power would be hard to read. *(2026-12-21)*
- **Fertilizer in the port turns sand straight into grass, and stays a bonus.** Chosen over twice as many drones, as
  the difference shows on the ground. *(2026-12-22)*
- **The port washes away the slime of destroyed nests,** which the game leaves for good. Never near a living nest.
  *(2026-12-23)*
- **The seed bomb heals, the port replaces.** Without Space Age a replaced tree gives no wood, or pollution would make
  free wood. With it, each takes a seed, after Gleba. A burnt tree stays dark in the game whatever a script does, so
  the bomb plants a new one. *(2026-12-25)*
- **The soil sprayer is the flamethrower's shape, turned to greening.** It does no damage, plants no trees and heals
  none. Its recipes use vanilla items only. *(2026-12-22)*
- **It waters planter boxes too,** as that is what players try first. A box only uses that water while it has no
  other. *(2026-12-23)*
- **Land wears out in heavy pollution and heals by itself.** The user asked for it. It softens pillar 1, so it is only
  a look: nothing is counted, and a setting turns it off. It ends in the game's pale soil and not in sand, which
  absorbs less and slows cars. *(2026-12-24)*
- **Trees heal in clean air, dead ones don't,** so bomb and port keep their job. It has a setting apart from the
  land's. *(2026-12-22)*
- **Trees can be planted on garden tiles,** but not on bare landfill or paved floors: the garden comes first.
  *(2026-12-22)*
- **Trees reach blueprints as saplings,** as the game bars trees from blueprints. One sapling item with and without
  Space Age, over tree seeds there. It costs the wood its tree gives, so no wood comes from nothing. Only Nauvis's
  forest trees count. *(2026-12-25)*
- **They stay out of blueprints until a player switches them on.** On by default, one tree without room stopped a
  whole paste. The Copy trees button went, as the switch makes it needless. *(2027-01-01)*
- **A tree copied out of paving grows back in paving,** though no sapling can be planted there by hand. The game makes no
  blueprint in which a floor lies under something that can't stand on it, and leaving those trees out would spoil the copy.
  *(2027-01-02)*
- **The pocket forest** is Akira Miyawaki's: trees planted close together make a wood sooner. Only a planted sapling
  starts one, so wild woods never change. *(2026-12-27)*
- **The half-moon** is the demi-lune of the Sahel, the first way to green a desert. It is slow and dear enough that
  the port stays the way to green a whole land. *(2026-12-27)*
- **Dry start** is a map to choose, made by map generation alone, and the mod page should recommend it. A small wood
  at the first lake keeps the start possible. Sliders could only give a large green field, and a script would not show
  in the preview. *(2026-12-25)*
- **It has more pollution:** the land takes up half as much, as in the game's death world, on every planet of that
  game. Left out: faster spreading, which also makes the land look cleaner, and cheaper attacks: the user asked for
  pollution and not for more biters. *(2026-12-28)*

### Gardens and water

- **Gardens start with a planter box, not with crafted tiles.** The box drinks water and turns the ground round it
  into garden, and richer tiers grow from there. A mined tile gives its own tier. *(2026-12-22)*
- **Thirst makes a box wait and never destroys it.** *(2026-12-22)*
- **The player picks what grows in a box,** from six plantings, at any time, for free. It is only for show.
  *(2026-12-22)*
- **Boxes in one chunk share the dirt in its air,** 8 pollution a minute at most. Wall to wall they were an air filter
  for a whole base. *(2026-12-23)*
- **No pipe joins a planter box.** It drinks in the rain of a sprinkler, near a pond, or right beside a collector or
  another box. The user saw pipes sprout into the boxes and wanted that impossible. *(2026-12-22)*
- **The sprinkler is a woven rain tower** of copper on a concrete block, picked from seven concepts. It rains in
  bursts, and a bamboo tube that fills and tips shows why. The water is drunk evenly all the same. *(2026-12-22)*
- **The rainwater collector stays, as a trickle of water inland,** and stays a crafting machine: changing its type
  would delete every one in older saves. Its pipes turn, which a player asked for. *(2026-12-28)*
- **The garden pond is one building with a concrete rim.** A painted pond of the game's water was tried and dropped:
  laid like a floor, but nothing could stand on it and no pump could draw from it. A stone ring with a jet, a village
  fountain and running channels took too much attention. *(2026-12-22)*
- **The pond waters boxes within 8 tiles, and with lilies gardens there grow 1.5 times as fast.** Two ponds add
  nothing, and no pipe or pump can draw from it, so it is no free water. *(2026-12-23)*
- **Vines climb the timber canopy** in four stages, by the garden's rule. Only for looks. A blueprint builds it bare.
  *(2026-12-23)*
- **Gardens have a night of their own:** crickets, a nightjar, a nightingale, an owl and frogs. Different from day,
  not better, so it is only sound. *(2026-12-22)*
- **An orchard: fruit to eat and to feed machines.** One fruit makes one nutrient; at three from one, nutrients rotted
  in a machine that eats little. The recipe costs science, Gleba's among it. Fruit spoils, but slowly, and stays fresh
  on the tree. Everybody still goes to Gleba, for its science and the biochamber. The tree is an open goblet without
  poles. *(2027-01-01)*

### Animals and people

- **Animals move in by themselves.** Nobody catches them, and they never starve or die. In dirty air they stay home.
  Only the beehive makes things, in small amounts, and faster gardens are its main reward. *(2026-12-21)*
- **Bees live off garden tiles,** not off flowers in a planter box. *(2026-12-22)*
- **Birds sit on the timber furniture and on retired machines,** at most four flocks in a view, and fly from whoever
  comes near on foot. Birds also rise from healthy woods, never from dead ones, so silent woods are ill. They are rare
  and make no sound. Fish swim in the pond; letting a raw fish go there was left out. All are only to look at.
  *(2026-12-24)*
- **A pet cat or dog comes to your garden as a stray,** one for each player, with an off switch. Chosen over one that
  stands beside you from the start, so that it rewards growing something. Its name shows only in its window.
  *(2026-12-22)*
- **It rides along on the bicycle, the rover and the game's own car.** The user thought about all vehicles and kept to
  these. *(2026-12-23)*
- **It waits by the body of a player who died,** for 15 minutes. *(2026-12-25)*
- **You can sit on the timber bench, and the birds come back.** Two fit, each in a pose of their own. There is no
  bonus, so nobody has to sit. Chosen over a plain seat, a lookout where the camera drifts, and an engineer who sits
  down when left idle. *(2026-12-22)*

### Power

- **All wind machines share one wind,** and rise and fall together. It is weaker on some planets: Gleba 60%, Fulgora
  40%, Aquilo 30%. At full strength, a turbine on Fulgora skipped much of that planet's puzzle. *(2026-12-24)*
- **Wind turbines keep full power side by side.** *(2026-12-23)*
- **The timber turbine is a stave tower,** after the real one in Skara, picked over a lattice and a shingled mill.
  Same power as the steel one: it trades steel and concrete for wood. A porch and a flower bed were tried and dropped.
  *(2026-12-21)*
- **Quality raises wind and sun power as it raises a solar panel's.** *(2026-12-22)*
- **Tooltips tell the average power,** as whoever plans wind needs it. *(2026-12-25)*
- **Sun lilies: solar power that floats,** after the floating flower on Hapcheon Dam, from the user's photo. Chosen
  over swell arms, a lake battery and a floating sea turbine. *(2026-12-22)*
- **The solar canopy** is three panels on the timber canopy's post. What it saves is ground, so a field stays the
  cheap way where there is room. Plants under it gain nothing. *(2026-12-27)*
- **Offshore wind** was suggested by a player from the industry. Turbines stand in the water, and one line goes from a
  substation at sea to land. Its calms are shallower. It comes after nuclear power, as a turbine that good would be
  absurd before. The look is approved, without a landing deck, as Factorio has no helicopters. *(2026-12-28)*
- **Hot springs are borrowed heat:** the engine stops without a use for the warm water. Each is worth 900 kW for good.
  Chosen over a steam cap, which another mod has, and over springs that only warm gardens. Study:
  [research/hot-springs.md](research/hot-springs.md). *(2026-12-23)*
- **A weather vane** sends wind, daylight and pollution to circuits, so wind, sun and biogas can work together.
  *(2026-12-23)*
- **Machines take circuit wires** where the game can wire their kind. The lantern and the fence stay without by
  choice. *(2026-12-23)*

### Smelting, wood and machines

- **A solar kiln and a solar furnace,** like the game's stone and steel pair, and on Vulcanus a solar foundry. They
  rest at night and do less under a weak sun, as solar panels do. *(2026-12-24)*
- **The solar furnace has one module slot,** not two, as modules cost it neither power nor pollution. The kiln has
  none. *(2026-12-24)*
- **The solar foundry** has half the foundry's slots, no beacons, and looks as heavy as the game's, with lenses over a
  tilting pot. In the hours without sun it can melt with electric coils, the user's idea, and they glow exactly while
  they draw power. Not on ships: without a night it would be far too cheap. *(2026-12-28)*
- **The retrofit workbench** makes an old machine into one of ours. The old machine takes the place of the parts it is
  made of, and the rest is paid as usual. It is no small recycler and brings no new items. Boilers, steam engines and
  cars would save too little. *(2026-12-27)*
- **A solar kiln from a stone furnace takes 5 stone bricks more,** or the normal recipe would be a trap.
  *(2026-12-27)*
- **The daisugi grove gives slow wood** from cedars that are never felled, as other mods' players complain about
  chopping. Chosen over a glasshouse for saplings, a woodkeeper's lodge and a tree that seeds a wood. The game's tower
  fells and replants, so the two stay apart. *(2026-12-22)*
- **A daisugi pole gives 2 wood.** At 1, the groves drew all the power they fed. Turned down: 1 wood for 10 kW, which
  kept the long waits, and 3 for 30 kW, which beat the tower on its own land. *(2026-12-24)*
- **The culture tank empties a whole patch of ore,** from drills placed anywhere on it. The user's points: any ore
  works, the tank pollutes, and it eats nutrients and not bioflux. So it can run on fruit from Nauvis, but starting it
  needs Gleba, as with the biochamber. The culture gets better with every patch it empties. Its dome is pale ochre, as
  anything pink looks like holmium. *(2027-01-01)*
- **It makes ore come faster, and not more of it.** Each drill gets only ore it already digs, or two ores would mix on
  a belt. One tank a patch, on the ore only. The culture spreads 4 seconds a tile and helps only where it is. Quality
  modules work only where a biochamber makes one, or it would get better for free. *(2027-01-01)*

### Vehicles and trains

- **The solar rover never strands you.** When its battery is flat it drives on at half speed until the sun is back.
  Running dry would be a penalty. *(2026-12-20)*
- **It carries a soil sprayer,** so that it has a job a car lacks. A bar of five jets on the bumper, over a nozzle on
  the roof, which would have shaded its panel. *(2026-12-24)*
- **A legendary bicycle is as fast as a car, as a joke.** *(2026-12-22)*
- **The solar locomotive runs on charged stops,** as a roof could never pull a train. Slower than the locomotive,
  without fuel and smoke. A flat battery means a crawl. Its look is the "moulded kingfisher", round shapes in the
  player's colour. *(2026-12-21)*
- **Electric traction** makes it quicker in three levels and ends a little behind rocket fuel, so it stays a
  sidegrade. Considered and left out: battery packs, launch posts, an equipment grid and a second locomotive.
  *(2026-12-21)*
- **Solar trains recharge by themselves** through an interrupt that the player adds, marked by the charging post's
  icon. An interrupt made by a script would change a schedule unasked. *(2026-12-25)*
- **A solar locomotive can be placed over a locomotive.** Changing a railway over meant taking every train apart. The
  user approved that the game's locomotive gets a replaceable group for it. *(2026-12-25)*
- **A quick charging post from Fulgora** charges in 10 s in place of 40. It saves time at busy stops and little else,
  and its texts say so. *(2026-12-31)*

### Floors, fences and furniture

- **Overgrown concrete is a floor of its own.** Concrete that greens everywhere would take something from vanilla.
  *(2026-12-20)*
- **Paths and pavers have large textures and edges of their own,** as vanilla's concrete has: sunken, cracked and
  missing pieces, and whole stones at the edge. Small repeating tiles with straight edges looked new. *(2026-12-22)*
- **Hexagon pavers are modelled from photographs** of old streets: plain concrete, thin joints with moss and short
  grass. A first version with a mosaic came from a description, and the user knew better. *(2026-12-22)*
- **Every floor cuts its corners at 45 degrees,** new ones too, as the game's concrete does. A player asked.
  *(2026-12-27)*
- **The timber boardwalk** is silver-grey, mended with honey-coloured boards, as that shows care and doesn't read as
  concrete. Over water nothing can be built on it, or 1 wood would do the work of landfill. *(2026-12-21)*
- **The timber canopy** stands on one post and is a diagonal lattice, after Melbourne's Anzac Station. Chosen over
  Osaka's Grand Ring and Seville's Metropol Parasol, as it hides the least. Aged, but nothing is broken.
  *(2026-12-21)*
- **The timber fence** is post and rail, weak on purpose, so stone walls keep their job. Chosen over pickets and a
  woven hurdle. Its gate swings on hinges, as a wooden gate doesn't drop to the floor. A wide one is several gates
  side by side, over longer leaves. *(2026-12-22)*
- **The timber wall** is tall and of upright boards, as in post-apocalyptic films. Chosen over a mended brick wall, a
  fruit fence, a hedge and fences of salvage. Doors were turned down, as they look like a way in. *(2026-12-23)*
- **The paint brush** paints both, as they join up. *(2026-12-23)*
- **The bench** is slatted and has a back, over half a split log and a seat with a flower box. Five more looks are
  picked by a click: painted palings, iron scrolls, an old pipe, living willow and solar glass. Turned down: cob, and
  gears among pipes. *(2026-12-23)*
- **The signpost** has up to four boards on one post, in ten old paints, with a dark patch behind each icon. It points
  one of six ways, or nowhere. Chosen over a hanging sign, a notice board and a garden marker. Bare timber made the
  icons hard to see. *(2026-12-22)*
- **Hedges stop walkers and not cars.** A car breaks through, one that only rolls is stopped, and a bicycle never gets
  through. *(2026-12-24)*
- **The topiary** has eighteen shapes, changed at once by a click. The user dropped slow growth into a shape:
  pollution withers it down to twigs, clean air brings it back. *(2026-12-24)*
- **Garden clutter** is one item with many looks, as the simplest way to make a place look lived in. Passed over: a
  gnome, a biter pumpkin, a biter skull with flowers, a fish in a bucket and fish on a grill. *(2026-12-24)*
- **Retired machines** cost the machine and 5 wood, and are as big as in the game. Left out: beacon, power switch and
  lightning collector. One item for each size, with a picker, was built and taken out. *(2026-12-24)*
- **The living wall** is a stone wall that mends itself in clean air, slowly and never in the middle of a fight, so
  repair packs and robots keep their job. *(2026-12-27)*
- **The green bridge** comes down to the ground on both sides, so a garden cut by a railway is one again.
  *(2026-12-27)*

### Other planets

- **Figures repeat from planet to planet,** not arches or floors: six looks, one tile, made of what the planet has too
  much of, and only to look at. Each set has one thing that only its planet can: lava glows in its cracks, Gleba's
  figures grow. *(2026-12-27)*
- **Vulcanus:** each thing has a reason besides its looks. Basalt paving needs no water, which is dear there. The
  ember lantern needs no wire. The ash hollow is the first thing that lives there without water, as the vines of
  Lanzarote. The looks are approved. *(2026-12-27)*
- **Gleba:** the spore garden is our garden's rule turned round, growing where the air is full of spores, and it takes
  in no more of them than the ground did. The mycelium lamp marks a way and lights no workplace. The root arch follows
  the living bridges of Meghalaya. *(2026-12-27)*
- **The feeding mycelium** hands food to machines. Its limits make it a choice: 7 tiles, a slow start and a tenth for
  itself. *(2026-12-28)*
- **Fulgora:** the electric launcher is a smaller rocket, not a cheaper one: it saves fuel and takes power. It throws
  up to 200 kg, so a foundry or a locomotive just goes in, and that is meant so. It packs in 60 s and takes what a
  silo takes, modules, beacons and research. It charges first and whirls only at the throw. *(2027-01-01)*
- **Lightning flowers** glow after a bolt and draw none, or they would be a cheap lightning rod. The figures have the
  same exemption. *(2026-12-27)*
- **Aquilo:** the lit ice path is one sheet without joints, after rectangles, triangles and hexagons were turned down.
  Footsteps leave an aurora light. Nothing can be built on it, or it would replace the concrete that is flown in.
  Figures show what isn't there. *(2026-12-28)*

### Ships and the journey

- **Steam propulsion runs on water and sunlight,** chosen over a sun sail, which gives 4% of a thruster at best. It
  comes after Aquilo, at the user's wish, and each machine takes lithium. *(2026-12-28)*
- **A steam thruster has half of a thruster's push.** With a fifth, nobody would build one that late. *(2026-12-28)*
- **Those in older saves keep their old push,** as faster ships with few turrets would be lost. They are their own
  early model, and can be upgraded. *(2026-12-28)*
- **The sun boiler's steam is 315 °C, not 500,** or nobody would build solar panels in space. *(2026-12-22)*
- **The beetle suit stops less than the mech armor** it is made from, and has a larger grid. Before, nothing about it
  was worse, against pillar 2. Chosen over making it a paid next step and over a milder cut. *(2026-12-24)*
- **The journey tree** grows in a dome on a ship, from a light of every planet and promethium, and then stands on
  Nauvis. Machines near it get 10% more out of what they use, only in clean air. It is the one piece of beauty that
  also helps the factory, so its price is the whole journey. Two don't add up on one machine. The story behind it is
  the Moon trees of Apollo 14. *(2026-12-27)*
- **It gives in full from its first flowers,** after half an hour, and grows on for looks. In dirty air it closes its
  flowers, and its status says why. *(2026-12-27)*
- **The dome's water makes no sound,** as nobody expects to hear it, and nothing loose lies outside the glass, where
  it would freeze. *(2026-12-29)*
- **Without Space Age the dome itself makes the journey,** in place of a satellite, for 4,000 space science packs. At
  1,000 it was worth too much. *(2026-12-27)*
- **Looking back:** sit on a bench under the journey tree at dusk, and the game shows your own journey. No reward and
  no achievement. *(2026-12-27)*
- **Abandoned places** are few, made by hand, and each once on a map, on land that nobody has seen. One part is
  missing, and repairing or taking apart is as good a choice. Nothing needs them, and a setting turns them off. No
  text says who was there, and what each is about stands nowhere outside the scripts, as the user wants to find out
  alone. *(2026-12-28)*

### Other mods, languages and releases

- **Alien Biomes:** restored land always turns green. Snow, ice and volcanic ground are healthy landscapes and stay.
  Trees are kinds that grow wild on that ground, and with Space Age none grow on snow and volcanic ground. All three
  are the user's choice, who also accepted that its pale soil absorbs a third less than its grass. *(2026-12-24)*
- **Krastorio 2 and Spaced Out** are supported. The user approved every number in
  [research/krastorio-2.md](research/krastorio-2.md), and after playing chose a weaker solar locomotive, one
  fertilizer and an early grove. *(2026-12-25)*
- **Fifteen languages in all.** Thai is left for later, as it writes without spaces and long texts may wrap badly.
  *(2026-12-25)*
- **Version numbers:** the last one is for fixes, translations, speed and small graphics, the middle one for new
  content or balance. The first becomes 1 when the user calls the mod complete. *(2026-12-23)*

### Confirmed recipes and numbers

- **Every recipe up to 0.0.26,** and Electric traction's costs. *(2026-12-22)* The user changed one: the lamp-post
  pole also takes 2 steel plates.
- **The timber fence and gate, the timber wall and gate, and garden clutter:** the recipes, and of the clutter also
  its size, turning and that it blocks walking. *(2026-12-22 to 24)*
- **The wording of two tooltips:** the average power, and what a planter box absorbs. *(2026-12-25)*
- **The tech tree's fixes:** 10 wood for a seed bomb, an iron plate for the bench, and three prerequisites.
  *(2026-12-22)*
- **The daisugi grove's** numbers, recipe and unlock, and its 2 wood a pole. *(2026-12-24)*
- **The garden pond's** growth times, its 8 tiles and the 1.5, and no pond on Aquilo and ships. *(2026-12-23)*
- **The soil sprayer on planter boxes:** 5 minutes of water from one second. *(2026-12-23)*
- **The winds of the planets.** *(2026-12-24)*
- **The low battery interrupt:** below 30%, one visit between two stops. *(2026-12-25)*
- **The orchard's** effect of eating a fruit, 10 minutes as a sapling, 10 minutes a crop, and two saplings for a tree.
  *(2027-01-01)*
- **The electric launcher's** 60 s, four modules, beacons, and its unlock after Fulgora. *(2027-01-01)*
- **The garden dome and the journey tree:** every number. *(2026-12-28)*

## Not confirmed yet

These were suggested and are in the mod, but the user hasn't confirmed them. This is the list to go through before the
mod is called complete. Take one out when the user has decided it, and write the decision above.

### Looks

- Retrofit workbench, and the solar canopy
- Half-moon, living wall, pocket forest and green bridge
- Gleba: spore garden, mycelium lamp, root arch and the six fungus figures
- Fulgora: electric launcher, lightning flowers, scrap mosaic and scrap figures
- Aquilo: lit ice path, ice lantern and ice figures
- The icon of Hardy plants

### Numbers and names

- **Gardening:** ten rounds of 10 s, for it and for the rainwater collector.
- **Hardy plants:** all numbers and steps.
- **Orchard:** 15 fruit a crop and 30 with bees, 45 at most, 20 red packs, 4 hours until fruit spoils, and the prices.
- **Garden pond:** the 1,000 water to fill it.
- **Tree healing:** the pace, about 2 hours for the worst living tree.
- **Birdsong:** the pauses, 40 s over garden grass down to 18 s over the flower carpet, are first guesses.
- **Dry start:** all numbers, the halved absorption among them.
- **Half-moon, living wall, pocket forest, green bridge:** all numbers.
- **Topiary:** the times, 10 wood and 2 garden grass, 100 health.
- **Hedge:** 2 wood is a placeholder. N and Shift+N change its foot, each piece keeps the other half of its look, a
  new one is flat on steel, and none below 400 hPa.
- **Hedge arch:** 4 hedges and 1 iron plate is a placeholder, and so are 50 health. N counts it as part of the hedge,
  and by hand it takes the foot of the hedge it touches.
- **Garden clutter:** only from 400 hPa.
- **Paint brush:** the signpost's ten colours, for free, from the start, and a wide gate always in one colour.
- **Signpost:** 2 wood and 1 iron plate a board, text and map tag as on the game's panel, no circuit wires, birds on
  the topmost board, no light, only from 400 hPa, and that the rest close up when a board goes.
- **Weather vane:** recipe and unlock were shown to the user, without objection.
- **Sun lily:** size, power, recipe, unlock and planets.
- **Solar canopy:** the name and all numbers.
- **Sunflower tracker:** its average is that of one that nothing shades.
- **Hot springs:** recipes, rarity and unlock.
- **Retrofit workbench:** all numbers.
- **Offshore wind:** reach, room, wind, both recipes, the price of the research, the names, and 20 carbon fiber and 20
  superconductors.
- **Solar rover:** the sounds of idling, starting and stopping are first picks. Its sprayer is built into every rover,
  with 10 s a canister and a range of 15 tiles.
- **Locomotive swap:** only a click within a tile of the middle swaps, a click stops a slow train for it, robots come
  only to trains at a stop or in manual mode, and the new one starts with a tenth of a charge.
- **Quick charging post:** 4 MW, 5 supercapacitors, 200 packs, and that a train which reaches both kinds takes the
  quick one.
- **Pets:** the pet hops on a vehicle from within 12 tiles. It goes to your body from up to 45 tiles away and gets up
  when you are within 12. Only your newest body counts. No text mentions it, so that players discover it.
- **Looking back:** a box asks first, Tab starts and ends it, once until the next dusk. The journey is the whole
  team's, and each player watches alone. Five seconds a place, or three when there are many, always by day. What is
  gone isn't shown.
- **Abandoned places:** each next one stands 120 tiles farther out.
- **Solar foundry:** 200 packs of 60 s.
- **Vulcanus decor:** all numbers.
- **Gleba's decoration:** all numbers, and for the figures the price, 15 minutes and an hour.
- **Feeding mycelium:** all numbers, the price, the unlock and the name.
- **Culture tank:** the price, 500 packs, 3 nutrients and 10 pollution a minute, +40%, the 10,000 ore for a better
  culture, the 2 tiles beside a patch, and the names.
- **Storm and scrap:** all numbers but the launcher's that are confirmed above. Its 20 MW is open.
- **Light in the ice:** all numbers. Also that only feet wake the aurora, that it lasts 7 seconds, and that it makes
  no sound.

### Still to try

- **Nobody has played** the dry start, the start with Gardening for 10 red packs, or the science prices of 0.22.0.
- **Two real players:** on one bench, and looking back together. Looking back also with real keys.
- **Solar trains** in multiplayer, charging posts that robots build from a blueprint, and the low battery interrupt
  set up by hand.
- **Signpost:** real clicks and keys, robots, undo and multiplayer. Pointing at a post shows only the topmost board's
  text, and a text set to always show covers the boards above.
- **Daisugi grove:** whether quality should speed it up, and how tall trees in front can keep from hiding the crane
  and shed.

## Backlog

Ideas that aren't built. None is decided, and none has been tested in the game. They are from the brainstorms of
2026-12-19 to 2026-12-22.

### Open questions

| Topic | Question | Suggestion |
|---|---|---|
| Fungi in Nauvis's gardens | Decoration, or a job in the factory? | Decoration: mushrooms that glow softly at the edges of mature gardens, and a rare fairy ring. Pocket forests have mushrooms already. Earthly species in cream, ochre and russet, so they don't read as Gleba |
| Cargo over water and cliffs | Airship or ropeway? | Ropeway first: two stations, a line of towers and buckets on a cable. The airship could be a slow, late showpiece |
| Sunworks | Which design? | Three sun-powered assemblers, chosen as a direction over planted, salvage and mixed-power lines. The first two rest at night, the third works through it. Concepts exist, none is picked |
| Off-world systems | Merge with the separate eco mod? | Keep them apart. Its planet limits are meters with consequences, which breaks pillar 1 |

### Energy and heat

- **Brick heat store:** soaks up sun by day and keeps neighbouring solar kilns and furnaces smelting after dark. The
  user wants to keep it for later.
- **Gravity battery:** a tower that lifts blocks with spare power. Holds much, releases slowly, and its stack shows
  the charge.
- **Rust battery:** spare power turns rust into iron pellets, and a generator burns them back.
- **Spare-power machines:** run only on power that would be wasted.
- **Sun tower and salt store:** mirrors heat vanilla turbines, at night too. A showpiece with expensive art.
- **Termite chimney:** needs no power and cuts the energy use of machines around it.

### Care, water and growing

- **Mending post:** small drones repair nearby buildings before robots.
- **Repair and reuse recipes:** worn-out buildings of ours recycle back into most of their parts.
- **Bio-cement vats:** stone bricks without fire, slower than a stone furnace.
- **Reed shallows:** walkable shallows laid on deep water, where reeds and lilies spread.
- **Reed bed:** plants that clean the air when given water, and whose cuttings feed the digester.
- **Reef frame:** on water at the shore. Absorbs pollution, grows stone and brings fish.
- **Leaf raft:** on water. Makes biogas by daylight.
- **Plant fuels:** oil-free recipes for solid fuel and lubricant.
- **Restoration ports** that show their areas together.
- **Hot springs:** a mineral rim that grows on the pool, and people who sit in it.
- **Better seed bomb:** a second bomb, bound with honey, that plants more trees.
- **Trees you plant never wither:** a setting, as in the No Dead Trees mod.
- **Products of Gleba's biochamber:** better compost, bioplastic planters.

### Animals

They come by themselves, never starve or die, and are drawn rather than real units.

- **Geese and bats:** mostly reuse the bird flight code.
- **Dragonflies and a heron** at the garden pond, and songbirds at the hot springs.
- **Birdhouse, owl box and bat box:** small homes that something moves into.
- **Ducks and swans:** on vanilla lakes near clean land.
- **Deer and hares:** arrive as restored land matures. The most art of all. So far a roe deer crosses the green
  bridge.
- **Chickens and grazing sheep:** a coop, and sheep under the solar panels.
- **A beehive modelled after the BeeHome 4.**

### Decoration

- **Greenery:** ivy that climbs any building, a pergola, seasonal garden colours, planted roofs for cargo wagons.
- **Furniture and light:** picnic table, festival lights and bunting, solar garden lantern, murals, wind sculptures,
  stained-glass solar panel, fountain, sun medallion for a floor.
- **From scrap:** a sundial, an overgrown hull plate from the crash site.
- **For gardens:** a low trellis, a moss screen with pipes, mosaic tiles.
- **Lookout:** the interface fades and the camera drifts over the gardens.
- **Paths worn by walking:** routes used often turn to gravel, unused ones grow back.

### Other

- **Garden journal:** a window that celebrates trees planted, flowers grown and green power. It never shows harm done.
- **Garden trike, velomobile:** kept for later. The user wants no vehicle between bicycle and car now, as the bicycle
  covers the idea and players go from it straight to the car.

### Nuclear leftovers

Always optional: spent cells stay harmless, and vanilla reprocessing doesn't change.

- **Cooling pool:** spent cells glow blue in water and give gentle heat.
- **Night bricks:** the brick heat store, topped up by a reactor's spare heat.
- **Winter garden:** a glasshouse warmed by the pool.
- **Uranium battery:** a big, slow accumulator from spare U-238.
- **Uranium glass:** lanterns and path inlays that glow soft green.
- **Atomic garden:** a ring of rare flowers around a gravel centre.
- **Smaller or later:** cloud tower, quiet mound, second-life reactor, sea braids that collect uranium.

### Space and other planets

- **Living hull:** overgrown platform floor, made as the overgrown concrete is.
- **Orbital solar furnace:** smelts asteroid ore by sunlight that never sets. The solar foundry was kept off ships
  because that is too cheap.
- **Gleba: a seed bomb of its own.**
- **Aquilo: a heated garden dome.**
- **Smaller or later:** patchwork hull, seed rain onto Nauvis, night mirror, folding tracker, lantern rails, cupola.

### Dropped, and why

- **Pollution meters, caps, waste handling, meltdowns, biter changes:** break pillar 1 or the non-goals.
- **Lightning on Nauvis:** changes the vanilla planet, and damages buildings.
- **Quarry pond:** a worked-out mine that fills with water. Built, and it worked, but the user found it invasive, and
  in Factorio a mine leaves no hole. On branch `quarry-pond`.
- **Metal garden:** plants that draw iron out of ordinary ground. Built and tested, but it isn't clear what it is for:
  its ore came out of nothing, far below a mine's price, and the other planets have cheaper iron. On branch
  `metal-garden`.
- **Leaching well:** would have made ore patches last, and emptying them is progress.
- **Windpump:** its art stays in the art repository only.
- **Fog tower:** the rainwater collector and restoration port cover it.
- **Grove mister, garden irrigator:** the port plants groves, and only planter boxes need water.
- **Tide mill, shoal turbines:** wind and sun cover them.
- **Sun sail:** about 4% of a thruster each. Steam propulsion was chosen over it.
- **Sunberries:** needed a planter box that produces things. It grows gardens instead.
- **Kingfisher locomotive:** its look went into the solar locomotive.
- **Pollen, propolis, royal jelly:** three more items for little gain.

## Compatibility

Needs Factorio 2.1.28. Optional: Space Age, Recycler, Elevated Rails, Alien Biomes, Krastorio 2 and Krastorio 2 Spaced
Out.

- **Alien Biomes** (0.8, tested with 0.8.1) swaps Nauvis's ground for about 130 tiles, which
  `scripts/alien-ground.lua` tells apart by name.
  - It changes tiles and trees in its data-final-fixes, so ours run after it: `prototypes/compat/alien-biomes.lua`.
  - Its settings can remove any tile, so check that one exists before naming it.
  - Saves keep old ground by its place in `MEMORY` (`scripts/bare-ground.lua`). Add names only at the end.
  - The dry start isn't offered with it, as the first lake can lie in snow or lava.
- **Krastorio 2** (2.1.4) and **Spaced Out** (2.0.19): all of it is in `prototypes/compat/krastorio.lua`, the reasons
  in [research/krastorio-2.md](research/krastorio-2.md).
  - A new building that is measured against one of the game's belongs there too.
  - It makes an assembling machine of every furnace that smelts. In a running game placed furnaces stay, but empty.
  - Scripts read what differs from the prototypes. `scripts/bag.lua` tells them which fertilizer there is.
  - Texts that tell a changed number have a second version, whose key ends in `-krastorio`. `dev/krastorio_texts.py`
    makes them.
  - The checks use small copies of our own (`dev/stand-ins`). Run the tests with the mods themselves when either gets
    a big update.
- **Bottleneck Lite** (never a dependency) puts a status light on machines. Garden pieces and the spring tap go
  without, as it breaks the mood there, and machines that make things keep theirs. A new garden piece belongs in the
  list in `prototypes/compat/bottleneck-lite.lua`. Checked with a stand-in of its version 1.4.

## Code conventions

- Base files never name a Space Age or Recycler prototype. Anything optional goes in `prototypes/compat/<mod>.lua`,
  loaded behind `if mods["<mod>"]`. At runtime, check `script.active_mods`.
- Prefix every prototype name with `solarpunk-`.
- Every new item needs a technology in `prototypes/steps.lua`, a row in `prototypes/tab-list.lua`, and its texts in
  every language.
- No `on_tick`, but for what has to move on every tick: charging cables, pets and looking back. These do nothing while
  nothing moves. All else works in batches on `on_nth_tick`, on ticks of its own (`scripts/own-turn.lua`). See
  [research/lua-performance.md](research/lua-performance.md) for a checklist and how to measure.
- Runtime code uses the game's `event_handler`: each file in `scripts/` returns a table with its events.
  `scripts/built.lua` maps every build event to one handler.
- Don't change vanilla prototypes, apart from adding to them where a feature clearly needs it. So far: a fuel value
  for steam, a replaceable group for the locomotive, garden tiles as ground for the game's plants, a collision layer
  on the ground where trees grow, hot springs in Nauvis's map generation, and on characters the beetle suit's pictures
  and the footsteps of the lit ice path. Lightning also sets off the flowers.
- `python dev/check.py` runs all tests.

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
