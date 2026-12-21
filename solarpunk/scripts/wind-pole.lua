-- Wind pole rotors. Each wind pole gets a hidden generator, its rotor, at the pole's position (see
-- prototypes/base/wind-pole.lua). When the pole goes, mined or destroyed, the rotor goes with it.
--
-- All rotors follow the shared wind in scripts/wind.lua.

local built = require("scripts.built")
local wind = require("scripts.wind")

local POLE = "solarpunk-wind-pole"
local ROTOR = "solarpunk-wind-pole-rotor"
local UPDATE_TICKS = 60
local function max_production() -- joules per tick in full wind
  return prototypes.entity[ROTOR].get_max_energy_production()
end

local function add_rotor(pole)
  local rotor = pole.surface.create_entity{
    name = ROTOR, position = pole.position, force = pole.force, create_build_effect_smoke = false,
  }
  if not rotor then return end
  rotor.destructible = false
  rotor.power_production = max_production() * wind(game.tick)
  storage.rotors = storage.rotors or {}
  storage.rotors[script.register_on_object_destroyed(pole)] = rotor
end

-- Matches every pole with exactly one rotor: after a mod update, or when added to a save.
local function rebuild()
  for _, rotor in pairs(storage.rotors or {}) do
    if rotor.valid then rotor.destroy() end
  end
  storage.rotors = {}
  for _, surface in pairs(game.surfaces) do
    for _, rotor in pairs(surface.find_entities_filtered{name = ROTOR}) do rotor.destroy() end
    for _, pole in pairs(surface.find_entities_filtered{name = POLE}) do add_rotor(pole) end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(function(entity, event)
  if entity.name == POLE then
    add_rotor(entity)
  elseif entity.name == ROTOR and event.name == defines.events.on_entity_cloned then
    entity.destroy() -- the cloned pole gets its own fresh rotor
  end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  local rotors = storage.rotors
  local rotor = rotors and rotors[event.registration_number]
  if not rotor then return end
  rotors[event.registration_number] = nil
  if rotor.valid then rotor.destroy() end
end

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function(event)
    local rotors = storage.rotors
    if not (rotors and next(rotors)) then return end
    local production = max_production() * wind(event.tick)
    for id, rotor in pairs(rotors) do
      if rotor.valid then
        rotor.power_production = production
      else
        rotors[id] = nil
      end
    end
  end,
}

return lib
