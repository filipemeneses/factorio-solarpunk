-- Wind turbines. Every second each turbine's output is set from the shared wind (scripts/wind.lua),
-- between a tenth of its rating in a calm and its full rating in a strong wind.

local built = require("scripts.built")
local wind = require("scripts.wind")

local TURBINES = {["solarpunk-wind-turbine"] = true, ["solarpunk-wind-turbine-2"] = true}
local UPDATE_TICKS = 60

local function set_output(turbine, strength)
  -- power_production is in joules per tick; the prototype's energy_production is the full rating.
  turbine.power_production = prototypes.entity[turbine.name].get_max_energy_production() * strength
end

-- storage.turbines[unit_number] = turbine
local function add(turbine)
  storage.turbines = storage.turbines or {}
  storage.turbines[turbine.unit_number] = turbine
  set_output(turbine, wind(game.tick))
end

-- Finds every turbine: after a mod update, or when the mod is added to a save.
local function rebuild()
  storage.turbines = {}
  local names = {}
  for name in pairs(TURBINES) do names[#names + 1] = name end
  for _, surface in pairs(game.surfaces) do
    for _, turbine in pairs(surface.find_entities_filtered{name = names}) do add(turbine) end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(function(entity)
  if TURBINES[entity.name] then add(entity) end
end)

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function(event)
    local turbines = storage.turbines
    if not turbines then return end
    local strength = wind(event.tick)
    for unit, turbine in pairs(turbines) do
      if turbine.valid then
        set_output(turbine, strength)
      else
        turbines[unit] = nil
      end
    end
  end,
}

return lib
