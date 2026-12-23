-- The timber fence and wall and their gates: gives each tile of a gate its part of the leaves, and puts snow on both on Aquilo.
--
-- The tiles of a gate share one animation, so a leaf that swings needs an entity of its own (prototypes/base/timber-fence.lua).
-- Whenever a gate is built or goes, its row is dealt out again: one leaf for a single tile, a pair on the outer posts for
-- two to four. A wider row becomes several such gates side by side. A low gate and a tall one are never one row.
--
-- Walls and gates can't freeze in the engine either, so on a planet cold enough to freeze buildings (Aquilo) each piece
-- becomes its snowy twin, and a twin built anywhere else, from a blueprint, thaws. The snow stays beside heat.

local built = require("scripts.built")

local KINDS =
{
  {wall = "solarpunk-timber-fence", frozen = "solarpunk-frozen-timber-fence"},
  {wall = "solarpunk-timber-wall", frozen = "solarpunk-frozen-timber-wall"},
}
local snow = script.active_mods["space-age"] ~= nil

-- What each tile of a gate is, by the gate's width, from west to east or north to south.
local PARTS =
{
  {""},
  {"", "-right-1"},
  {"-left-1-5", "-span", "-right-1-5"},
  {"-left-2", "-span", "-span", "-right-2"},
}
local WALLS, GATES, names = {}, {}, {} -- the kind each entity is of; the names of all gates
for _, kind in pairs(KINDS) do
  kind.names = {} -- of its own gates
  WALLS[kind.wall] = kind
  if snow then WALLS[kind.frozen] = kind end
  for _, parts in pairs(PARTS) do
    for _, part in pairs(parts) do
      GATES[kind.wall .. "-gate" .. part] = kind
      if snow then GATES[kind.frozen .. "-gate" .. part] = kind end
    end
  end
end
for name, kind in pairs(GATES) do
  names[#names + 1] = name
  kind.names[#kind.names + 1] = name
end

local function cold(surface)
  local planet = surface.planet
  return snow and planet ~= nil and planet.prototype.entities_require_heating
end

local function swap(entity, name)
  if entity.name == name then return end
  local surface = entity.surface
  local spec =
  {
    name = name,
    position = entity.position,
    direction = entity.direction,
    force = entity.force,
    quality = entity.quality,
    create_build_effect_smoke = false,
  }
  local health, user, marked = entity.health, entity.last_user, entity.to_be_deconstructed()
  local open = entity.type == "gate" and not entity.is_closed()
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return end
  new.health = health
  if user then new.last_user = user end
  if marked then new.order_deconstruction(new.force) end
  if open then new.request_to_open(new.force, 1) end
end

local function across(gate)
  return gate.direction == defines.direction.east or gate.direction == defines.direction.west
end

-- The gates that follow (x, y) along a row without a break, `step` tiles at a time.
local function following(kind, surface, force, x, y, horizontal, step)
  local found = {}
  while true do
    if horizontal then x = x + step else y = y + step end
    local here
    for _, gate in pairs(surface.find_entities_filtered{name = kind.names, position = {x, y}, force = force}) do
      if across(gate) == horizontal then here = gate end
    end
    if not here then return found end
    found[#found + 1] = here
  end
end

-- Deals out a row of gates, in order from west or north.
local function deal(row, base)
  local first, left = 0, #row
  for gates = math.ceil(#row / #PARTS), 1, -1 do
    local width = math.ceil(left / gates) -- five tiles make 3 and 2, not 4 and 1
    for i = 1, width do swap(row[first + i], base .. PARTS[width][i]) end
    first, left = first + width, left - width
  end
end

-- Deals out the rows a gate stands in, or, when it is about to go, the two it leaves behind.
local function arrange(gate, leaving)
  local kind, surface, x, y = GATES[gate.name], gate.surface, gate.position.x, gate.position.y
  local before = following(kind, surface, gate.force, x, y, across(gate), -1)
  local after = following(kind, surface, gate.force, x, y, across(gate), 1)
  local base = (cold(surface) and kind.frozen or kind.wall) .. "-gate"
  local row = {}
  for i = #before, 1, -1 do row[#row + 1] = before[i] end
  if leaving then
    deal(row, base)
    deal(after, base)
  else
    row[#row + 1] = gate
    for _, other in ipairs(after) do row[#row + 1] = other end
    deal(row, base)
  end
end

local handled = {}
for name in pairs(WALLS) do handled[#handled + 1] = name end
for name in pairs(GATES) do handled[#handled + 1] = name end

local events = built.events(handled, function(entity)
  local name = entity.name
  if GATES[name] then
    arrange(entity)
  elseif snow then
    local kind = WALLS[name]
    swap(entity, cold(entity.surface) and kind.frozen or kind.wall)
  end
end)

for _, id in pairs{defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity,
                   defines.events.on_entity_died, defines.events.script_raised_destroy} do
  events[id] = function(event)
    local entity = event.entity
    if entity.valid and GATES[entity.name] then arrange(entity, true) end
  end
end

-- Gates from a save made before the leaves, or built by a script that didn't say so.
local function deal_all()
  for _, surface in pairs(game.surfaces) do
    for _, gate in pairs(surface.find_entities_filtered{name = names}) do
      if gate.valid then arrange(gate) end
    end
  end
end

return {events = events, on_configuration_changed = deal_all}
