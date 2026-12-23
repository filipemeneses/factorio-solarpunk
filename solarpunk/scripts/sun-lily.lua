-- The cables of the sun lilies. Poles can't stand in water, so each lily gets a hidden electric pole on its hub (see
-- prototypes/base/sun-lily.lua). The game wires a new one to the poles in reach, as it does for a pole placed by hand:
-- the next lily, or a pole on the shore. When the lily goes, mined or destroyed, its pole goes too.

local built = require("scripts.built")

local LILY = "solarpunk-sun-lily"
local POLE = "solarpunk-sun-lily-pole"

-- storage.sun_lilies: the hidden pole of each lily, by the lily's registration number
local function add_pole(lily)
  local id = script.register_on_object_destroyed(lily)
  local old = storage.sun_lilies[id]
  if old and old.valid then return end -- built twice
  local pole = lily.surface.create_entity{
    name = POLE, position = lily.position, force = lily.force, create_build_effect_smoke = false,
  }
  if not pole then return end
  pole.destructible = false
  storage.sun_lilies[id] = pole
end

-- Gives every lily its one pole. Those that stand keep theirs, and so their wires.
local function rebuild()
  storage.sun_lilies = storage.sun_lilies or {}
  for _, surface in pairs(game.surfaces) do
    for _, lily in pairs(surface.find_entities_filtered{name = LILY}) do add_pole(lily) end
  end
end

-- A pole from a blueprint only gets the wires drawn there, and hidden poles are never in one. So it is wired
-- to the nearest lily here, unless they already share a network.
local function reach_out(pole)
  local surface = pole.surface
  local lilies = surface.find_entities_filtered{
    name = POLE, force = pole.force, position = pole.position, radius = pole.prototype.get_max_wire_distance(pole.quality),
  }
  local lily = surface.get_closest(pole.position, lilies)
  if not lily or lily.electric_network_id == pole.electric_network_id then return end
  local copper = defines.wire_connector_id.pole_copper
  local from, to = pole.get_wire_connector(copper, true), lily.get_wire_connector(copper, true)
  if from.can_wire_reach(to) then from.connect_to(to, true) end
end

local lib = {on_init = rebuild, on_configuration_changed = rebuild}

lib.events = built.events(function(entity, event)
  if entity.type ~= "electric-pole" and entity.name ~= LILY then return end
  if not storage.sun_lilies then rebuild() end
  if entity.name == LILY then
    add_pole(entity)
  elseif entity.name ~= POLE then
    reach_out(entity)
  elseif event.name == defines.events.on_entity_cloned then
    entity.destroy() -- the cloned lily gets its own
  end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  local poles = storage.sun_lilies
  local pole = poles and poles[event.registration_number]
  if not pole then return end
  if pole.valid then pole.destroy() end
  poles[event.registration_number] = nil
end

return lib
