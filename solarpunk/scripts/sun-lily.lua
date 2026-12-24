-- The hidden parts of the sun lilies (prototypes/base/sun-lily.lua): each gets a solar panel, which makes its power, and
-- an electric pole on its hub, as poles can't stand in water. The game wires a new pole to those in reach, as it does
-- for one placed by hand: the next lily, or a pole on the shore. When the lily goes, mined or destroyed, so do its parts.

local built = require("scripts.built")
local swell = require("prototypes.base.swell")

local LILY = "solarpunk-sun-lily"
local POWER = "solarpunk-sun-lily-power"
local POLE = "solarpunk-sun-lily-pole"

-- storage.sun_lilies: {pole, power} of each lily, by the lily's registration number
local function add_parts(lily)
  local id = script.register_on_object_destroyed(lily)
  local parts = storage.sun_lilies[id] or {}
  storage.sun_lilies[id] = parts
  for key, name in pairs({pole = POLE, power = POWER}) do
    if not (parts[key] and parts[key].valid) then -- built twice: keep what it has
      local part = lily.surface.create_entity{
        name = name, position = lily.position, force = lily.force, quality = key == "power" and lily.quality or nil,
        create_build_effect_smoke = false,
      }
      if part then part.destructible = false end
      parts[key] = part
    end
  end
  lily.graphics_variation = swell.variation(lily.position)
end

-- Gives every lily its parts. Poles that stand are kept, and so their wires.
local function rebuild()
  storage.sun_lilies = storage.sun_lilies or {}
  for _, surface in pairs(game.surfaces) do
    for _, lily in pairs(surface.find_entities_filtered{name = LILY}) do add_parts(lily) end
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

local handled = {LILY, POWER}
for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = "electric-pole"}}) do handled[#handled + 1] = name end

lib.events = built.events(handled, function(entity, event)
  local name = entity.name
  if name == LILY then
    if storage.sun_lilies then add_parts(entity) else rebuild() end
  elseif name == POLE or name == POWER then
    if event.name == defines.events.on_entity_cloned then entity.destroy() end -- the cloned lily gets its own
  else
    reach_out(entity)
  end
end)

-- Another mod moved the lily: its parts come along, wires and all.
lib.events[defines.events.script_raised_teleported] = function(event)
  local lily = event.entity
  if lily.name ~= LILY or not storage.sun_lilies then return end
  for _, part in pairs(storage.sun_lilies[script.register_on_object_destroyed(lily)] or {}) do
    if part.valid then part.teleport(lily.position) end
  end
  lily.graphics_variation = swell.variation(lily.position)
end

lib.events[defines.events.on_object_destroyed] = function(event)
  local lilies = storage.sun_lilies
  local parts = lilies and lilies[event.registration_number]
  if not parts then return end
  for _, part in pairs(parts) do if part.valid then part.destroy() end end
  lilies[event.registration_number] = nil
end

return lib
