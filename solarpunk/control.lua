-- Runtime entry point. Each feature lives in scripts/ as an event_handler library: a table with
-- any of on_init, on_load, on_configuration_changed, events and on_nth_tick.
-- Check optional mods with script.active_mods["space-age"] / ["recycler"].
local handler = require("__core__/lualib/event_handler")

handler.add_libraries({
  require("scripts.seed-bomb"),
  require("scripts.wind-pole"),
  require("scripts.sun-lily"),
  require("scripts.solar-furnace"),
  require("scripts.bicycle"),
  require("scripts.solar-rover"),
  require("scripts.solar-locomotive"),
  require("scripts.wind-turbine"),
  require("scripts.overgrown-concrete"),
  require("scripts.gardening"),
  require("scripts.planter-box"),
  require("scripts.planter-window"),
  require("scripts.garden-growth"),
  require("scripts.garden-pond"),
  require("scripts.pond-window"),
  require("scripts.pond-unlock"),
  require("scripts.rainwater-collector"),
  require("scripts.restoration-port"),
  require("scripts.soil-sprayer"),
  require("scripts.sunflower-tracker"),
  require("scripts.biogas-digester"),
  require("scripts.fertilizer"),
  require("scripts.hot-springs"),
  require("scripts.beehive"),
  require("scripts.ambient-life"),
  require("scripts.frogs"),
  require("scripts.pets"),
  require("scripts.pet-window"),
  require("scripts.timber-fence"),
  require("scripts.timber-signpost"),
  require("scripts.timber-bench"),
  require("scripts.sun-boiler"),
  require("scripts.land-health"),
  require("scripts.tree-health"),
  require("scripts.daisugi-grove"),
  require("scripts.tree-blueprints"),
  require("scripts.sapling"), -- last: the building it is told of is gone afterwards
})
