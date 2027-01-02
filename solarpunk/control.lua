-- Runtime entry point. Each feature lives in scripts/ as an event_handler library: a table with
-- any of on_init, on_load, on_configuration_changed, events and on_nth_tick, and wants (scripts/event-filters.lua).
-- Check optional mods with script.active_mods["space-age"] / ["recycler"].
local handler = require("__core__/lualib/event_handler")

local libraries =
{
  require("scripts.in-view"),
  require("scripts.upgrade"),
  require("scripts.seed-bomb"),
  require("scripts.wind-pole"),
  require("scripts.sun-lily"),
  require("scripts.solar-canopy"),
  require("scripts.solar-furnace"),
  require("scripts.solar-foundry"),
  require("scripts.bicycle"),
  require("scripts.solar-rover"),
  require("scripts.solar-locomotive"),
  require("scripts.locomotive-swap"),
  require("scripts.wind-turbine"),
  require("scripts.offshore-substation"),
  require("scripts.weather-vane"),
  require("scripts.overgrown-concrete"),
  require("scripts.steps"),
  require("scripts.planter-box"),
  require("scripts.planter-window"),
  require("scripts.garden-growth"),
  require("scripts.garden-pond"),
  require("scripts.pond-window"),
  require("scripts.topiary"),
  require("scripts.topiary-window"),
  require("scripts.rainwater-collector"),
  require("scripts.restoration-port"),
  require("scripts.soil-sprayer"),
  require("scripts.half-moon"),
  require("scripts.ash-hollow"),
  require("scripts.sunflower-tracker"),
  require("scripts.biogas-digester"),
  require("scripts.fertilizer"),
  require("scripts.hot-springs"),
  require("scripts.beehive"),
  require("scripts.orchard").trunks,
  require("scripts.orchard"), -- after their trunks
  require("scripts.fruit"),
  require("scripts.garden-overlay"),
  require("scripts.ambient-life"),
  require("scripts.frogs"),
  require("scripts.pets"),
  require("scripts.pet-window"),
  require("scripts.timber-fence"),
  require("scripts.paint-brush"),
  require("scripts.hedge-arch").lib,
  require("scripts.hedge"),
  require("scripts.living-wall"),
  require("scripts.timber-signpost"),
  require("scripts.journey"),
  require("scripts.look-back"), -- before the bench: an attack ends the film first, then everyone gets up
  require("scripts.timber-bench"),
  require("scripts.timber-canopy"),
  require("scripts.growing").lib,
  require("scripts.green-bridge"),
  require("scripts.bench-window"),
  require("scripts.garden-clutter"),
  require("scripts.clutter-window"),
  require("scripts.sun-boiler"),
  require("scripts.early-thrusters"),
  require("scripts.garden-dome"),
  require("scripts.journey-tree"),
  require("scripts.land-health"),
  require("scripts.tree-health"),
  require("scripts.pocket-forest"),
  require("scripts.hardy-plants"),
  require("scripts.bonuses"), -- after Hardy plants, which counts its levels first
  require("scripts.daisugi-grove"),
  require("scripts.tree-blueprints"),
  require("scripts.tree-drag").library,
  require("scripts.abandoned-workshops"),
  require("scripts.achievements"), -- after the features it looks back at
  require("scripts.own-turn").library, -- gives those of the above that asked for one their turn
  require("scripts.hurt").library, -- tells the above what was hit
  require("scripts.sapling"), -- last: the building it is told of is gone afterwards
  require("scripts.built").library, -- tells all of the above what was built
}
if script.active_mods["space-age"] then
  for _, name in ipairs({"root-arch", "feeding-mycelium", "culture-tank", "culture-tank-placing", "lightning-flowers"}) do table.insert(libraries, 1, require("scripts." .. name)) end
  for _, library in ipairs(require("scripts.figures")) do table.insert(libraries, 1, library) end
end
libraries[#libraries + 1] = require("scripts.event-filters")(libraries)
handler.add_libraries(libraries)
