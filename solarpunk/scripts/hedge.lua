-- The hedge's styles. R on a hedge gives the whole connected run the next one, Shift+R that tile alone. It costs nothing, and
-- works on ghosts and from the map too. Driving through a hedge needs no script (prototypes/base/hedge.lua).
--
-- A hedge placed by hand keeps the style of the hedge or the ghost it is built over, or else takes that of one it touches.
-- What a blueprint or a robot builds stays as it was drawn.
--
-- Undo does not know of any of this, and passes over the building of a piece whose style was changed since: the game forgets
-- what a script replaces.

local built = require("scripts.built")
local STYLES = require("scripts.hedge-styles")

local HEDGE = "solarpunk-hedge"
local MOST = 1000 -- tiles of a run changed at once, the nearest ones first
local BESIDE = {{0, -1}, {-1, 0}, {1, 0}, {0, 1}}

local NAMES, STYLE = {}, {} -- the entities' names, and the number of each one's style
for i, style in ipairs(STYLES) do
  NAMES[i] = HEDGE .. style.coat
  STYLE[NAMES[i]] = i
end

local function is_ghost(entity) return entity.type == "entity-ghost" end
local function style_of(entity) return STYLE[is_ghost(entity) and entity.ghost_name or entity.name] end

-- The hedge of a force on the tile around (x, y), or a ghost of one.
local function at(surface, force, x, y)
  local position = {math.floor(x) + 0.5, math.floor(y) + 0.5}
  return surface.find_entities_filtered{name = NAMES, force = force, position = position, limit = 1}[1]
    or surface.find_entities_filtered{ghost_name = NAMES, force = force, position = position, limit = 1}[1]
end

-- Puts a style on a hedge or a ghost of one. True if that changed anything.
local function restyle(entity, style)
  if not entity.valid then return false end
  local now = style_of(entity)
  if not now or now == style then return false end
  local surface, user = entity.surface, entity.last_user
  local spec =
  {
    name = NAMES[style], position = entity.position, force = entity.force, quality = entity.quality,
    create_build_effect_smoke = false,
  }
  local health, marked
  if is_ghost(entity) then
    spec.name, spec.inner_name, spec.tags = "entity-ghost", NAMES[style], entity.tags
  else
    health, marked = entity.health, entity.to_be_deconstructed()
  end
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return true end
  if health then new.health = health end
  if user then new.last_user = user end
  if marked then new.order_deconstruction(new.force) end
  return true
end

-- A hedge and all that hang together with it, ghosts too, from the nearest on.
local function run_of(entity)
  local surface, force = entity.surface, entity.force
  local run, seen = {entity}, {[entity.position.x .. " " .. entity.position.y] = true}
  local i = 1
  while run[i] and #run < MOST do
    local here = run[i].position
    for _, step in ipairs(BESIDE) do
      local x, y = here.x + step[1], here.y + step[2]
      local key = x .. " " .. y
      if not seen[key] and #run < MOST then
        seen[key] = true
        run[#run + 1] = at(surface, force, x, y)
      end
    end
    i = i + 1
  end
  return run
end

local function name_of(held)
  local name = held and held.name
  return type(name) == "userdata" and name.name or name -- a ghost in the hand has a prototype for its name
end

-- Whether a player holds the hedge's item, or its ghost.
local function holds_hedge(player)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name == HEDGE end
  return name_of(player.cursor_ghost) == HEDGE
end

local function press(event, whole)
  local player = game.get_player(event.player_index)
  local entity = player.selected
  if not (entity and style_of(entity) and entity.force == player.force) then return end
  if not (player.is_cursor_empty() or holds_hedge(player)) then return end -- R turns what is in the hand
  if player.controller_type ~= defines.controllers.remote and not player.can_reach_entity(entity) then return end
  local style = style_of(entity) % #STYLES + 1
  for _, piece in ipairs(whole and run_of(entity) or {entity}) do restyle(piece, style) end
  player.play_sound{path = "entity-build/wooden-chest", volume_modifier = 0.5}
end

-- What a player is about to place by hand: {tick, x, y, style}. The building follows at once.
local placed

local names = {"entity-ghost"}
for _, name in ipairs(NAMES) do names[#names + 1] = name end

local events = built.events(names, function(entity, event)
  if not (placed and event.player_index and style_of(entity)) then return end
  local position = entity.position
  local ours = placed.tick == event.tick and placed.x == math.floor(position.x) and placed.y == math.floor(position.y)
  local style = placed.style
  placed = nil
  if ours then restyle(entity, style) end
end)

events[defines.events.on_pre_build] = function(event)
  placed = nil
  local player = game.get_player(event.player_index)
  if not holds_hedge(player) then return end
  local surface, force = player.surface, player.force
  local x, y = math.floor(event.position.x), math.floor(event.position.y)
  local like = at(surface, force, x, y)
  for _, step in ipairs(BESIDE) do like = like or at(surface, force, x + step[1], y + step[2]) end
  if like then placed = {tick = event.tick, x = x, y = y, style = style_of(like)} end
end

events[HEDGE .. "-restyle-run"] = function(event) press(event, true) end
events[HEDGE .. "-restyle-one"] = function(event) press(event, false) end

return {events = events}
