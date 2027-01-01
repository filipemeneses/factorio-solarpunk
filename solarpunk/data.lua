-- Prototypes: base content first, then optional-mod content behind mods[] checks.
-- Base files must never reference Space Age or Recycler prototypes (see DESIGN.md).

-- Base game. One file per feature under prototypes/base/.
require("prototypes.base.garden-tiles")
require("prototypes.base.frogs")
require("prototypes.base.seed-bomb")
require("prototypes.base.sapling")
require("prototypes.base.pocket-forest")
require("prototypes.base.hardy-plants")
require("prototypes.base.planter-box")
require("prototypes.base.sprinkler")
require("prototypes.base.daisugi-grove")
require("prototypes.base.timber-canopy")
require("prototypes.base.solar-canopy") -- after the timber one, which it copies
require("prototypes.base.roe-deer")
require("prototypes.base.green-bridge") -- after the canopies, whose collision layer it shares
require("prototypes.base.timber-bench")
require("prototypes.base.look-back")
require("prototypes.base.garden-clutter")
require("prototypes.base.rainwater-collector")
require("prototypes.base.garden-paths")
require("prototypes.base.garden-pond")
require("prototypes.base.topiary")
require("prototypes.base.timber-boardwalk")
require("prototypes.base.timber-fence")
require("prototypes.base.hedge")
require("prototypes.base.living-wall")
require("prototypes.base.hedge-arch")
require("prototypes.base.timber-signpost")
require("prototypes.base.retired-machines")
require("prototypes.base.abandoned-workshops")
require("prototypes.base.lost-engineer")
require("prototypes.base.lamp-post-pole")
require("prototypes.base.wind-pole")
require("prototypes.base.wind-turbine")
require("prototypes.base.weather-vane")
require("prototypes.base.sun-lily")
require("prototypes.base.offshore-wind") -- after the turbines and the lily, whose rules it shares
require("prototypes.base.solar-furnace")
require("prototypes.base.retrofit-workbench")
require("prototypes.base.retrofits") -- after what it makes
require("prototypes.base.bicycle")
require("prototypes.base.solar-rover")
require("prototypes.base.solar-locomotive")
require("prototypes.base.charging-post")
require("prototypes.base.restoration-port")
require("prototypes.base.soil-sprayer")
require("prototypes.base.rover-sprayer")
require("prototypes.base.half-moon")
require("prototypes.base.sunflower-tracker")
require("prototypes.base.biogas")
require("prototypes.base.hot-springs")
require("prototypes.base.ambient-life")
require("prototypes.base.pets")
require("prototypes.base.beehive")
require("prototypes.base.beeswax-lantern")
require("prototypes.base.orchard") -- after the sapling and the biogas
require("prototypes.base.dry-start")
require("prototypes.base.journey-tree")
require("prototypes.base.garden-dome")
require("prototypes.base.tips")
require("prototypes.base.achievements")
if mods["space-age"] then
  require("prototypes.compat.vulcanus")
  require("prototypes.compat.solar-foundry")
  require("prototypes.compat.gleba")
  require("prototypes.compat.feeding-mycelium")
  require("prototypes.compat.culture-tank")
  require("prototypes.compat.orchard")
  require("prototypes.compat.fulgora")
  require("prototypes.compat.electric-launcher")
  require("prototypes.compat.quick-charging-post")
  require("prototypes.compat.aquilo")
  require("prototypes.compat.figures")
end
require("prototypes.steps") -- after all that it opens

if mods["recycler"] then
  require("prototypes.compat.recycler")
end

if mods["space-age"] then
  require("prototypes.compat.space-age")
  require("prototypes.compat.steam-propulsion")
  require("prototypes.compat.beetle-suit")
  require("prototypes.compat.garden-dome")
end

if mods["BottleneckLite"] then
  require("prototypes.compat.bottleneck-lite")
end

require("prototypes.tab") -- last: it gives every item and recipe its place in our crafting tab
