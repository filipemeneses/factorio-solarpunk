-- The timber fence and wall and their gates: gives each tile of a gate its part of the leaves, and puts snow on both on Aquilo.
--
-- The tiles of a gate share one animation, so a leaf that swings needs an entity of its own (prototypes/base/timber-fence.lua).
-- Whenever a gate is built or goes, its row is dealt out again: one leaf for a single tile, a pair on the outer posts for
-- two to four. A wider row becomes several such gates side by side. A low gate and a tall one are never one row.
--
-- Walls and gates can't freeze in the engine either, so on a planet cold enough to freeze buildings (Aquilo) each piece
-- becomes its snowy twin, and a twin built anywhere else, from a blueprint, thaws. The snow stays beside heat.
--
-- The paints are twins too, with the paint at the end of the name; `paint` puts one on, for scripts/paint-brush.lua.
-- A row of gates is one colour. A piece built over a painted one takes its paint, as a gate set into a painted wall.

local built = require("scripts.built")
local orders = require("scripts.orders")

local KINDS =
{
  {wall = "solarpunk-timber-fence", frozen = "solarpunk-frozen-timber-fence"},
  {wall = "solarpunk-timber-wall", frozen = "solarpunk-frozen-timber-wall"},
}
local PAINTS = require("scripts.timber-signpost-paints")
local snow = script.active_mods["space-age"] ~= nil

-- What each tile of a gate is, by the gate's width, from west to east or north to south.
local PARTS =
{
  {""},
  {"", "-right-1"},
  {"-left-1-5", "-span", "-right-1-5"},
  {"-left-2", "-span", "-span", "-right-2"},
}
local WALLS, GATES = {}, {} -- the kind each entity is of
local PAINT, BARE = {}, {} -- of each painted entity, its paint and the name of its unpainted twin
local function coat(paint) return paint and "-paint-" .. paint or "" end
for _, kind in pairs(KINDS) do
  local function add(list, name)
    list[name] = kind
    for _, paint in pairs(PAINTS) do
      local twin = name .. coat(paint.name)
      list[twin], PAINT[twin], BARE[twin] = kind, paint.name, name
    end
  end
  for _, base in pairs{kind.wall, snow and kind.frozen or nil} do
    add(WALLS, base)
    for _, parts in pairs(PARTS) do
      for _, part in pairs(parts) do add(GATES, base .. "-gate" .. part) end
    end
  end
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
  local health, user, ordered = entity.health, entity.last_user, orders.of(entity)
  local open = entity.type == "gate" and not entity.is_closed()
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return end
  new.health = health
  if user then new.last_user = user end
  orders.give(new, ordered)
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
    for _, gate in pairs(surface.find_entities_filtered{type = "gate", position = {x, y}, force = force}) do
      if GATES[gate.name] == kind and across(gate) == horizontal then here = gate end
    end
    if not here then return found end
    found[#found + 1] = here
  end
end

local function paint_of(row)
  for _, gate in ipairs(row) do
    if PAINT[gate.name] then return PAINT[gate.name] end
  end
end

-- Deals out a row of gates, in order from west or north.
local function deal(row, base, paint)
  local first, left = 0, #row
  for gates = math.ceil(#row / #PARTS), 1, -1 do
    local width = math.ceil(left / gates) -- five tiles make 3 and 2, not 4 and 1
    for i = 1, width do swap(row[first + i], base .. PARTS[width][i] .. coat(paint)) end
    first, left = first + width, left - width
  end
end

-- Deals out the rows a gate stands in, or, when it is about to go, the two it leaves behind. `paint` is the row's new paint,
-- "bare" for none; without it the row keeps its own.
local function arrange(gate, leaving, paint)
  local kind, surface, x, y = GATES[gate.name], gate.surface, gate.position.x, gate.position.y
  local before = following(kind, surface, gate.force, x, y, across(gate), -1)
  local after = following(kind, surface, gate.force, x, y, across(gate), 1)
  local base = (cold(surface) and kind.frozen or kind.wall) .. "-gate"
  local row = {}
  for i = #before, 1, -1 do row[#row + 1] = before[i] end
  if leaving then
    deal(row, base, paint_of(row))
    deal(after, base, paint_of(after))
  else
    row[#row + 1] = gate
    for _, other in ipairs(after) do row[#row + 1] = other end
    if not paint then paint = PAINT[gate.name] or paint_of(row) end
    deal(row, base, paint ~= "bare" and paint or nil)
  end
end

local handled = {}
for name in pairs(WALLS) do handled[#handled + 1] = name end
for name in pairs(GATES) do handled[#handled + 1] = name end

-- What a player is about to build over: {tick, x, y, paint}. The building follows at once.
local covered

local events = built.events(handled, function(entity, event)
  local name, paint = entity.name, nil
  local kind = GATES[name] or WALLS[name]
  if covered and event.player_index and not PAINT[name] then
    local at = entity.position
    if covered.tick == game.tick and covered.x == at.x and covered.y == at.y then paint = covered.paint end
  end
  covered = nil
  if GATES[name] then
    arrange(entity, false, paint)
  elseif snow or paint then
    swap(entity, (cold(entity.surface) and kind.frozen or kind.wall) .. coat(paint or PAINT[name]))
  end
end)

events[defines.events.on_pre_build] = function(event)
  covered = nil
  local player = game.get_player(event.player_index)
  local stack = player.cursor_stack
  local held = stack and stack.valid_for_read and stack.name
  if not (held and prototypes.item[held].place_result) then return end
  if not (WALLS[held] or GATES[held]) then return end
  for _, piece in pairs(player.surface.find_entities_filtered{type = {"wall", "gate"}, position = event.position}) do
    local paint = PAINT[piece.name]
    if paint then
      local at = piece.position
      covered = {tick = event.tick, x = at.x, y = at.y, paint = paint}
    end
  end
end

local wants = {}
for _, id in pairs{defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity,
                   defines.events.on_entity_died, defines.events.script_raised_destroy} do
  wants[id] = {{filter = "type", type = "gate"}}
  events[id] = function(event)
    local entity = event.entity
    if not (entity.valid and GATES[entity.name]) then return end
    -- One that is being upgraded comes back at once: the rest of its row stays as it is.
    if id == defines.events.on_robot_mined_entity and entity.to_be_upgraded() then return end
    arrange(entity, true)
  end
end

-- Gates from a save made before the leaves, or built by a script that didn't say so.
local function deal_all()
  for _, surface in pairs(game.surfaces) do
    for _, gate in pairs(surface.find_entities_filtered{type = "gate"}) do
      if gate.valid and GATES[gate.name] then arrange(gate) end
    end
  end
end

-- Paints a piece, or a ghost of one, or takes its paint off. A gate's whole row goes with it. True if that changed anything.
local function paint(entity, colour)
  if not entity.valid then return false end
  local ghost = entity.type == "entity-ghost"
  local name = ghost and entity.ghost_name or entity.name
  local kind = WALLS[name] or GATES[name]
  if not kind or PAINT[name] == colour then return false end
  local wanted = (BARE[name] or name) .. coat(colour)
  if ghost then
    local spec =
    {
      name = "entity-ghost", inner_name = wanted, position = entity.position, direction = entity.direction,
      force = entity.force, quality = entity.quality, tags = entity.tags,
    }
    local surface, user = entity.surface, entity.last_user
    entity.destroy()
    local new = surface.create_entity(spec)
    if new and user then new.last_user = user end
  elseif GATES[name] then
    arrange(entity, false, colour or "bare")
  else
    swap(entity, wanted)
  end
  return true
end

return {events = events, wants = wants, on_configuration_changed = deal_all, paint = paint}
