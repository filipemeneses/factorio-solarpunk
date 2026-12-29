-- Wind turbines. Every two seconds each turbine's output is set from the shared wind (scripts/wind.lua),
-- between a tenth of its rating in a calm and its full rating in a strong wind, and less on planets with a weaker wind. A twelfth of them take
-- their turn every UPDATE_TICKS, so a big wind farm never updates in one tick. A better turbine makes
-- more, by quality's usual multiplier, as a solar panel does: the engine doesn't do it for this type.

local built = require("scripts.built")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local wind = require("scripts.wind")

local TURBINES =
{
  ["solarpunk-wind-turbine"] = true,
  ["solarpunk-timber-wind-turbine"] = true,
  ["solarpunk-wind-turbine-2"] = true,
  ["solarpunk-offshore-wind-turbine"] = "sea", -- where the wind is steadier (scripts/wind.lua)
}
local UPDATE_TICKS = 10
local ROUND = 12 -- updates for every turbine to have its turn: two seconds, as for wind poles

-- storage.wind_turbines: a queue of {turbine, peak, sea = true for those at sea}, by unit number. The peak is what it
-- makes in full wind at its quality and on its planet, in joules per tick, kept because looking it up costs more than setting the output.
local function add(turbine)
  local peak = prototypes.entity[turbine.name].get_max_energy_production() * turbine.quality.default_multiplier
    * wind.share(turbine.surface)
  local sea = TURBINES[turbine.name] == "sea" or nil
  queue.add(storage.wind_turbines, turbine.unit_number, {turbine = turbine, peak = peak, sea = sea})
  local now = wind.strength(game.tick)
  turbine.power_production = peak * (sea and wind.at_sea(now) or now)
end

-- Finds every turbine: after a mod update, or when the mod is added to a save.
local function rebuild()
  storage.turbines = nil -- up to 0.0.12
  storage.wind_turbines = queue.new()
  local names = {}
  for name in pairs(TURBINES) do names[#names + 1] = name end
  for _, surface in pairs(game.surfaces) do
    for _, turbine in pairs(surface.find_entities_filtered{name = names}) do add(turbine) end
  end
end

local strength, at_sea -- the wind now, worked out at each update
local function visit(record)
  if not record.turbine.valid then return false end
  record.turbine.power_production = record.peak * (record.sea and at_sea or strength)
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(TURBINES, function(entity)
  if not TURBINES[entity.name] then return end
  if storage.wind_turbines then add(entity) else rebuild() end
end)

lib.on_nth_tick = own_turn.add(UPDATE_TICKS, 2, function(event)
  local turbines = storage.wind_turbines
  if not turbines then return rebuild() end
  if not turbines.list[1] then return end
  strength = wind.strength(event.tick)
  at_sea = wind.at_sea(strength)
  queue.step(turbines, queue.share(turbines, ROUND), visit)
end)

return lib
