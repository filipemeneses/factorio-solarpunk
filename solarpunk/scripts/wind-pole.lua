-- Wind pole rotors. Each wind pole gets a hidden generator, its rotor, at the pole's position (see
-- prototypes/base/wind-pole.lua). When the pole goes, mined or destroyed, the rotor goes with it.
--
-- All rotors follow the shared wind in scripts/wind.lua. Each is updated every two seconds, a twelfth of
-- them every UPDATE_TICKS, so a long line of poles never updates in one tick. A better
-- pole's rotor makes more, by quality's usual multiplier, as a solar panel does. On planets with a weaker wind it makes less.

local built = require("scripts.built")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local wind = require("scripts.wind")

local POLE = "solarpunk-wind-pole"
local ROTOR = "solarpunk-wind-pole-rotor"
local UPDATE_TICKS = 10
local ROUND = 12 -- updates for every rotor to have its turn: two seconds, in which the wind changes by 3% at most

local MAX_PRODUCTION = prototypes.entity[ROTOR].get_max_energy_production() -- joules per tick in full wind

-- storage.wind_poles: a queue of {rotor, multiplier}, the multiplier from the pole's quality and its planet's wind, by the pole's registration number
local function add_rotor(pole)
  local id = script.register_on_object_destroyed(pole)
  if storage.wind_poles.index[id] then return end -- built twice: keep its one rotor
  local rotor = pole.surface.create_entity{
    name = ROTOR, position = pole.position, force = pole.force, create_build_effect_smoke = false,
  }
  if not rotor then return end
  rotor.destructible = false
  local multiplier = pole.quality.default_multiplier * wind.share(pole.surface)
  rotor.power_production = MAX_PRODUCTION * multiplier * wind.strength(game.tick)
  queue.add(storage.wind_poles, id, {rotor = rotor, multiplier = multiplier})
end

-- Matches every pole with exactly one rotor: after a mod update, or when added to a save.
local function rebuild()
  storage.rotors = nil -- up to 0.0.12
  storage.wind_poles = queue.new()
  for _, surface in pairs(game.surfaces) do
    for _, rotor in pairs(surface.find_entities_filtered{name = ROTOR}) do rotor.destroy() end
    for _, pole in pairs(surface.find_entities_filtered{name = POLE}) do add_rotor(pole) end
  end
end

local production -- joules per tick of a normal rotor in Nauvis's wind now, worked out at each update
local function visit(record)
  if not record.rotor.valid then return false end
  record.rotor.power_production = production * record.multiplier
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events({POLE, ROTOR}, function(entity, event)
  if entity.name == POLE then
    if storage.wind_poles then add_rotor(entity) else rebuild() end
  elseif entity.name == ROTOR and event.name == defines.events.on_entity_cloned then
    entity.destroy() -- the cloned pole gets its own fresh rotor
  end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  local poles = storage.wind_poles
  local at = poles and poles.index[event.registration_number]
  if not at then return end
  local rotor = poles.list[at].rotor
  if rotor.valid then rotor.destroy() end -- its record goes at its next turn
end

-- Another mod moved the pole: its rotor comes along.
lib.events[defines.events.script_raised_teleported] = function(event)
  local pole, poles = event.entity, storage.wind_poles
  if pole.name ~= POLE or not poles then return end
  local at = poles.index[script.register_on_object_destroyed(pole)]
  local rotor = at and poles.list[at].rotor
  if rotor and rotor.valid then rotor.teleport(pole.position) end
end

lib.on_nth_tick = own_turn.add(UPDATE_TICKS, 1, function(event)
  local poles = storage.wind_poles
  if not poles then return rebuild() end
  if not poles.list[1] then return end
  production = MAX_PRODUCTION * wind.strength(event.tick)
  queue.step(poles, queue.share(poles, ROUND), visit)
end)

return lib
