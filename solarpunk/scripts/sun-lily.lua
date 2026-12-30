-- The hidden parts of the sun lilies (prototypes/base/sun-lily.lua): each gets a solar panel, which makes its power, and
-- an electric pole on its hub, as poles can't stand in water. The game wires a new pole to those in reach, as it does
-- for one placed by hand: the next lily, or a pole on the shore. When the lily goes, mined or destroyed, so do its parts.

local built = require("scripts.built")
local swell = require("prototypes.base.swell")

local LILY = "solarpunk-sun-lily"
local POWER = "solarpunk-sun-lily-power"
local POLE = "solarpunk-sun-lily-pole"
local COPPER = defines.wire_connector_id.pole_copper

-- With Electric Grid a lily is wired as its small pole is: to small and medium ones. The game knows nothing of such rules, so it leaves lilies alone
-- then (prototypes/compat/electric-grid.lua), and all their wires are laid here. The game's own poles stand in abandoned places and older parts of a base.
local SMALL, allowed = nil, {} -- their names, as a list and as keys
if script.active_mods["electric-grid"] then
  SMALL = {}
  for _, name in pairs({
    POLE, "solarpunk-lamp-post-pole", "solarpunk-charging-post", "eg-small-electric-pole", "eg-small-iron-electric-pole", "eg-ugp-small-electric-pole",
    "eg-medium-electric-pole", "small-electric-pole", "small-iron-electric-pole", "medium-electric-pole",
  }) do
    if prototypes.entity[name] then SMALL[#SMALL + 1], allowed[name] = name, true end
  end
end

-- storage.sun_lily_shore, only with Electric Grid: {surface, position} of each pole near a lily, by the pole's registration number
local function remember(pole)
  storage.sun_lily_shore = storage.sun_lily_shore or {}
  storage.sun_lily_shore[script.register_on_object_destroyed(pole)] = {surface = pole.surface_index, position = pole.position}
end

-- Lays the wires that Electric Grid allows between a pole and those of `names` in reach, as the game does it: the nearest first, and none to a pole
-- that a neighbour of this one is wired to already.
local function wire(pole, names)
  local at, from, others = pole.position, pole.get_wire_connector(COPPER, true), {}
  for i, other in ipairs(pole.surface.find_entities_filtered{
    name = names, force = pole.force, position = at, radius = pole.prototype.get_max_wire_distance(pole.quality),
  }) do
    local there = other.position
    if other ~= pole then others[#others + 1] = {far = (there.x - at.x) ^ 2 + (there.y - at.y) ^ 2, i = i, to = other.get_wire_connector(COPPER, true)} end
  end
  table.sort(others, function(a, b) return a.far < b.far or a.far == b.far and a.i < b.i end)
  for _, other in ipairs(others) do
    if from.can_wire_reach(other.to) then
      if not from.have_common_neighbour(other.to) then from.connect_to(other.to, true) end
      for _, one in pairs({pole, other.to.owner}) do if one.name ~= POLE then remember(one) end end
    end
  end
end

-- Where Electric Grid was added to a game under way, a lily may still be wired to a big pole. Nobody can cut that by hand, as its pole is hidden.
local function rewire(lily)
  local from = lily.get_wire_connector(COPPER, true)
  for _, old in pairs(from.connections) do
    if not allowed[old.target.owner.name] then from.disconnect_from(old.target, old.origin) end
  end
  wire(lily, SMALL)
end

-- A lily or a pole near one is gone, and its wires with it. The game would wire its neighbours to each other, but for lilies.
local function mend(surface, position)
  for _, pole in ipairs(surface.find_entities_filtered{name = POLE, position = position, radius = prototypes.entity[POLE].get_max_wire_distance()}) do
    rewire(pole)
  end
end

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
  if SMALL and parts.pole then rewire(parts.pole) end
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
  if SMALL then
    if allowed[pole.name] then wire(pole, POLE) end
    return
  end
  local surface = pole.surface
  local lilies = surface.find_entities_filtered{
    name = POLE, force = pole.force, position = pole.position, radius = pole.prototype.get_max_wire_distance(pole.quality),
  }
  local lily = surface.get_closest(pole.position, lilies)
  if not lily or lily.electric_network_id == pole.electric_network_id then return end
  local from, to = pole.get_wire_connector(COPPER, true), lily.get_wire_connector(COPPER, true)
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
  local lilies, shore, id = storage.sun_lilies, storage.sun_lily_shore, event.registration_number
  local parts, gone = lilies and lilies[id], shore and shore[id]
  if gone then
    shore[id] = nil
    local surface = game.get_surface(gone.surface)
    if SMALL and surface then mend(surface, gone.position) end
  end
  if not parts then return end
  lilies[id] = nil
  local pole = parts.pole
  local surface, position = nil, nil
  if SMALL and pole and pole.valid then surface, position = pole.surface, pole.position end
  for _, part in pairs(parts) do if part.valid then part.destroy() end end
  if surface then mend(surface, position) end
end

return lib
