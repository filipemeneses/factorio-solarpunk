# Solarpunk with Krastorio 2 Spaced Out (K2SO)

Study and plan, 2026-12-25. **The user approved every number and name in it that day.** The solar locomotive's numbers are a
start that the train tests may still move; tell the user if they do. Section 5 is ideas, not part of it. Read from the source of K2SO 2.0.19 and Krastorio 2 2.1.4 and from our 0.17.0.

**Built the same day** on branch `krastorio-2`, as planned. Tested with stand-ins for both mods (`dev/stand-ins`), then with the
mods themselves: Krastorio 2 2.1.4 and Spaced Out 2.0.19. What building it showed is in the last section before the sources.

**Changed the same day, after the user played** a map with both mods side by side. Where it differs from the plan below, this holds:

| What | What the user said | Now |
|---|---|---|
| **Solar locomotive** | "Ours make theirs pointless" | 45% of a locomotive's power (900 kW) and 78% of its speed. Battery 90 MJ, charging post 2.25 MW |
| **Fertilizer** | Compost and Fertilizer feel like the same thing, "we could use theirs" | Only K2's. Digesters make it, ports take it, and it can be thrown at gardens. No compost, and no recipe of ours in the greenhouse |
| **Daisugi grove** | Less relevant. Its only advantage is that it needs no seeds, so it should come early | With the first rainwater collector, and 10 iron beams instead of 10 steel. Still 16 wood a minute |
| **Wind on Vulcanus** | Fine. Change it only if it is easy | One more line in the tooltip: the most a machine makes on the windiest planet. The blades stay: turning them faster needs a script for every turbine |

Left as they were: choosing the recipe of a kiln, which isn't clear but is expected in K2; the two wind turbines, which look
different enough; saplings with Gardening; and the looks: our buildings don't fit between K2's, but neither do K2's own.

Why the locomotive was too strong: K2 grades its fuels. Coal gives a locomotive half its power and 60% of its speed, solid fuel
three quarters of both, K2's Fuel all of both, biofuel 110% and advanced fuel 125%. Electric traction doubles our power and adds
15% to our speed. From two thirds of a locomotive that came to 133% and 115%, above everything but advanced fuel.

| Electric traction | None | 1 | 2 | 3 |
|---|---|---|---|---|
| Power, against a locomotive on Fuel | 45% | 56% | 68% | 90% |
| Top speed | 78% | 82% | 86% | 90% |

Raced on the real mods, 677 tiles from a standstill, in seconds:

| | Coal | Solid fuel | Fuel | Advanced fuel | Ours, new | 1 | 2 | 3 |
|---|---|---|---|---|---|---|---|---|
| 3 wagons | 26.9 | 22.3 | 19.3 | 17.8 | 26.0 | 23.6 | 22.0 | 20.1 |
| 8 wagons | 33.5 | 26.7 | 23.4 | 21.4 | 34.7 | 30.4 | 27.6 | 24.1 |

K2's fertilizer, made throwable, survives adding and removing Solarpunk: in a chest, on a belt, in a greenhouse, on the ground and
in an inserter's filter (tried on the real mods).

## What K2SO is now

For Factorio 2.1, K2SO is a layer on top of Krastorio 2 (K2), which it requires. Most clashes come from K2 itself, so support has two parts:

- **K2**: solar, trains, steam, biogas, furnaces, names. Also helps people who play K2 without Space Age.
- **K2SO only**: saplings and the wind on the planets.

## The one cause behind most of it

We copy the game's buildings, or set numbers against them, in `data.lua`. K2 changes those buildings later, in `data-updates.lua`.
So our copies keep the old numbers while everything around them moves.

**Rule for the whole plan:** a number of ours that was set against a game building is set against it again, after every mod has had its say.

## 1. Broken today

| What | Why | Plan |
|---|---|---|
| **Saplings and seed bombs can't be reached** (K2SO) | We hang both on Tree seeding. K2SO hides that technology and gives tree seeds early, with the greenhouse | If Tree seeding is hidden, saplings go back to Gardening, as without Space Age, and seed bombs follow the sapling. The recipes stay |
| **Solar kiln and solar furnace pollute** (K2) | K2 turns every smelting furnace into an assembling machine and gives each 2 pollution a minute, ours too | Take the pollution off again. Keep the conversion: K2's steel needs two ingredients, which only an assembling machine takes |
| **Load order is left to chance** | We don't name K2 or K2SO in `info.json` | Two hidden optional dependencies, `(?) Krastorio2` and `(?) Krastorio2-spaced-out` |

Early saplings are also the best gift K2SO gives us: replanting starts before the first rocket instead of after Gleba.

## 2. Numbers that no longer fit

| What | Today with K2 | Plan |
|---|---|---|
| **Sunflower tracker** | 60 kW peak, but made from a panel that K2 raises to 100 kW: about 53 kW on average against the panel's 70 | Peak follows the panel: 100 kW |
| **Sun lily** | 180 kW from three panels worth 300 kW | 300 kW |
| **Solar locomotive** | 400 kW against 2 MW, with wagons twice as heavy. It was two thirds of a locomotive and is now a fifth. Its top speed is above K2's locomotive | Weight, brakes and top speed from K2's locomotive. Everything else × 3.3: 1,333 kW, 133 MJ battery, 3.3 MW charging post. Roof at a third of a panel: 33 kW |
| **Biogas from wood** | K2 lowers wood to 1.25 MJ, but a digester still makes 2 MJ of gas from it | 12 biogas instead of 20. The fertilizer chance stays at 40% |
| **Petroleum from biogas** | K2 lets petroleum burn at 900 kJ, so 3 MJ of biogas becomes 4.5 MJ | 36 biogas → 4 petroleum: 3.6 MJ on both sides |
| **Sun boiler** | K2's steam holds 2.5 times the heat: 55 kW a tile against 33 for panels in orbit. It was 22 against 20 | Two thirds of the steam, and a thruster that needs two thirds as much for the same push |
| **Daisugi grove** | 2 wood a minute. K2's greenhouse makes 40 on the same 7×7 | 16 a minute: 40% of a greenhouse, for a fifth of its power |

The locomotive numbers are a start. The train tests we have should settle them.

## 3. Fitting in

- **Two things called Fertilizer.** Ours becomes **Compost** when K2 is on. The greenhouse gets a recipe that takes compost, with the numbers of K2's own "Wood with fertilizer".
- **Two things called Wind turbine.** Ours becomes **Steel wind turbine**, beside our Timber wind turbine.
- **Glass for lenses.** Solar kiln: 5 glass instead of 5 copper plates. Solar furnace: 10 instead of 10. Both open after K2's glass. All our other recipes stay: their ingredients still exist, and K2's prices pass through them.
- **Cats by the fire.** Pets look for furnaces, which K2 turns into assembling machines. They should look for what smelts.
- **Texts.** The two new names, the recipe and a changelog line, in every language we ship.

### Wind on the planets: milder K2SO winds (chosen by the user, 2026-12-25)

K2SO gives each planet a wind, and its turbine follows it. Ours said the opposite on Fulgora and Aquilo. With K2SO on, ours
follow the **square root** of its winds, so both mods agree on which planet is windy. Without K2SO our own winds stay.

| | Nauvis | Gleba | Fulgora | Aquilo | Vulcanus |
|---|---|---|---|---|---|
| Ours, without K2SO | 100% | 60% | 40% | 30% | 100% |
| K2SO's turbine | 100% | 33% | 233% | 200% | 533% |
| **Ours, with K2SO** | 100% | 58% | 153% | 141% | 231% |

Our big turbine would average about 1.3 MW on Vulcanus, near the 1.1 MW of K2SO's advanced solar panel on the same 4×4.
K2SO's own numbers would have given 2.9 MW. Turbines still can't stand on Aquilo, so its wind is for wind poles.

What this needs:

- **Room for more than full wind.** Our turbines can't send out more than their rating (`output_flow_limit`), so anything above 100% would be lost without a word. Raise the limit and the buffer. The wind pole already has room.
- **Other mods' planets.** Read the wind from the planet itself, so planets K2SO knows work by themselves. At most 250%, which only the storm planet Rubia passes.
- **Planets with no wind.** K2SO sets 0 on some, such as Muluna. Our turbines, wind pole and vane should be refused there, as K2SO's turbine is.
- **Weather vane.** Its signal goes above 100, up to 231 on Vulcanus. The cups' speed stops rising at 100%, or they would seem to flicker.
- **Texts.** The three lines about wind by planet name only the weaker ones. They need a version for K2SO.

K2SO's percentages are its wind divided by its default of 15. The game's documentation implies this but doesn't say it: check in the game.

## 4. Fine as it is

- **Pipes:** K2 lets its steel pipes join every building, ours too.
- **Biogas in K2's gas power station:** burns at 600 kW, like our generator.
- **Warm engine:** has its own fluid, so K2's steam doesn't touch it. 900 kW against K2's steam engine at 750 kW.
- **Steam thruster:** already allows for changes to steam. It gains: K2SO's thruster fuel needs hydrogen and oxygen, and ours only water.
- **Rainwater collector:** gains too, as K2's offshore pump needs power.
- **Research costs:** K2 drops the early science packs from technologies that need space science. That makes Steam propulsion and the beetle suit cheaper, by the same rule as K2SO's own.
- **Gardens against air purifiers:** a purifier takes 50 pollution a minute, for power and filters. A chunk of planter boxes takes up to 8, for nothing. Different jobs, so leave both.
- **Biter creep:** no longer in K2.

## 5. Later, if wanted

- Biomass from biter nests in the digester.
- K2's vehicle equipment in the solar rover and the solar locomotive.
- Steam propulsion before K2SO's advanced chemistry, as a simple first engine.

## How it would be built

- `prototypes/compat/krastorio.lua`, loaded from `data-final-fixes.lua` behind `if mods["Krastorio2"]`, before the tooltips and the sapling file, which read its results. The K2SO parts sit in the same file behind a second check.
- Four scripts change: the locomotive's roof reads the panel's power, `scripts/wind.lua` reads the planets' wind, the weather vane limits its cups, and pets look for what smelts.
- Without K2, nothing changes.

### Order

1. **What is broken** (section 1). Small enough for a fix release.
2. **Numbers** (section 2), each with a test.
3. **Fitting in** (section 3), then translations and a line on the mod page.

### Tests

`dev/check.py` gets a setup with K2SO on. It should show that:

- the game loads with K2 alone and with K2SO;
- every technology of ours can be reached, and every recipe has a technology you can see;
- kiln and furnace make no pollution, and still smelt K2's steel;
- tracker and lily beat the panels they are made of;
- wood → biogas → petroleum never gains energy;
- the solar locomotive pulls K2's wagons as our train tests ask;
- a turbine on Vulcanus really delivers 231% to the network, and K2SO's turbine beside it 533%;
- a save made without K2 opens with it. Vanilla furnaces change type there too, so placed kilns may be lost: find out, and tell players.

This needs the mods from the portal, with your login: Krastorio2-spaced-out, Krastorio2, Krastorio2Assets, Krastorio2MenuSimulations, k2so-assets and flib.

## What building it showed

Measured with the stand-ins, and the same with the mods themselves.

- **Solar locomotive:** with three of K2's wagons it does 960 tiles in 31.7 s, against 32.1 s without K2, and in 25.0 s with all
  research. The post charges at 2.25 MW and the roof gives 33 kW. Braking gives back a third, as before. The first numbers, two
  thirds of a locomotive, gave 26.3 and 21.3 s and were too strong.
- **Sun:** over a day a panel averages 70 kW, a tracker 89 and a lily 210.
- **Wind:** K2SO's percentages are its wind divided by 15. In full wind on Vulcanus its turbine gives 107 kW (533%), and ours 693, 693 and
  2,309 kW, and 69 for a pole (231%). Legendary ones give 2.5 times that, so nothing is lost at a limit.
- **Sun boiler:** with its share of a turbine it gives 37 kW a tile above Nauvis, against 33 for panels there. Without K2 it is 22 against 20.
- **Saplings needed one thing more:** K2SO gives tree seeds only with its greenhouse, so Gardening now brings their recipe too.
- **Technologies needed an order:** K2's engines need no steel, so Fluid handling comes early. Biogas and Hot springs now wait for
  Steel processing, and the soil sprayer for Steam power. The stand-ins had missed it, and now repeat it.
- **Restoration port:** K2 stacks wood to 200, but inserters bring no seeds once 20 wood lie in a port. With the 40 seeds it had
  loaded it stopped at 80 wood, as without K2, but asked for seeds. It now says that there is no room for wood. The same wrong
  message came without K2, in ports with a little wood inside, up to 0.17.2.
- **Start-up settings** of both mods change none of the numbers we read.
- **A legendary bicycle is faster than K2's car:** 146 km/h against 124, as K2's cars are slower.
- **Adding K2 to a running game:** placed kilns stay, and stop at night as before. But like every vanilla furnace they come back
  empty and without a recipe, as the game puts another building in their place.
- **Biogas is weaker beside the greenhouse:** a grove's 16 wood a minute make about 320 kW of gas, half of what a generator burns.
- **The solar rover's roof** stays at 200 kW. It was not in the plan, and is two of K2's panels where it was more than three.

## Sources

- [K2SO source](https://github.com/Polka37/Krastorio2-spaced-out), [K2 source](https://codeberg.org/raiguard/Krastorio2)
- [K2SO on the portal](https://mods.factorio.com/mod/Krastorio2-spaced-out), [K2 on the portal](https://mods.factorio.com/mod/Krastorio2)
- Our numbers: [balance.md](balance.md), [how-it-works.md](how-it-works.md), [ITEMS.md](../ITEMS.md)
