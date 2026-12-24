-- The hedge's looks: a shape on a foot. R on a hedge gives the whole connected run the next shape after that piece's, Shift+R that
-- tile alone; N and Shift+N do the same for the foot. The other half of each piece's look stays as it is, so a run of mixed feet
-- can change its shape and keep them. It costs nothing, and works on ghosts and from the map too. Driving through a hedge needs no script (prototypes/base/hedge.lua).
--
-- A hedge placed by hand keeps the look of the hedge or the ghost it is built over, or else takes that of one it touches.
-- What a blueprint or a robot builds stays as it was drawn.
--
-- Undo does not know of any of this, and passes over the building of a piece whose look was changed since: the game forgets
-- what a script replaces.

local built = require("scripts.built")
local STYLES = require("scripts.hedge-styles")

local HEDGE = "solarpunk-hedge"
local MOST = 1000 -- tiles of a run changed at once, the nearest ones first
local BESIDE = {{0, -1}, {-1, 0}, {1, 0}, {0, 1}}

local NAMES, LOOK = {}, {} -- the entities' names, and the look of each
local WITH = {} -- WITH[shape][foot]: the look with both
for i, look in ipairs(STYLES.looks) do
  NAMES[i], LOOK[look.name] = look.name, look
  WITH[look.shape] = WITH[look.shape] or {}
  WITH[look.shape][look.foot] = look
end

local function is_ghost(entity) return entity.type == "entity-ghost" end
local function look_of(entity) return LOOK[is_ghost(entity) and entity.ghost_name or entity.name] end

-- The hedge of a force on the tile around (x, y), or a ghost of one.
local function at(surface, force, x, y)
  local position = {math.floor(x) + 0.5, math.floor(y) + 0.5}
  return surface.find_entities_filtered{name = NAMES, force = force, position = position, limit = 1}[1]
    or surface.find_entities_filtered{ghost_name = NAMES, force = force, position = position, limit = 1}[1]
end

-- Gives a hedge or a ghost of one a look.
local function restyle(entity, look)
  if look_of(entity) == look then return end
  local surface, user = entity.surface, entity.last_user
  local spec =
  {
    name = look.name, position = entity.position, force = entity.force, quality = entity.quality,
    create_build_effect_smoke = false,
  }
  local health, marked
  if is_ghost(entity) then
    spec.name, spec.inner_name, spec.tags = "entity-ghost", look.name, entity.tags
  else
    health, marked = entity.health, entity.to_be_deconstructed()
  end
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return end
  if health then new.health = health end
  if user then new.last_user = user end
  if marked then new.order_deconstruction(new.force) end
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

-- `part`: "shape" or "foot".
local function press(event, part, whole)
  local player = game.get_player(event.player_index)
  local entity = player.selected
  if not (entity and look_of(entity) and entity.force == player.force) then return end
  if not (player.is_cursor_empty() or holds_hedge(player)) then return end -- R turns what is in the hand
  if player.controller_type ~= defines.controllers.remote and not player.can_reach_entity(entity) then return end
  local now = look_of(entity)
  local shape = part == "shape" and now.shape % #STYLES.shapes + 1
  local foot = part == "foot" and now.foot % #STYLES.feet + 1
  for _, piece in ipairs(whole and run_of(entity) or {entity}) do
    local look = look_of(piece)
    restyle(piece, WITH[shape or look.shape][foot or look.foot])
  end
  player.play_sound{path = "entity-build/wooden-chest", volume_modifier = 0.5}
end

-- What a player is about to place by hand: {tick, x, y, look}. The building follows at once.
local placed

local names = {"entity-ghost"}
for _, name in ipairs(NAMES) do names[#names + 1] = name end

local events = built.events(names, function(entity, event)
  if not (placed and event.player_index and look_of(entity)) then return end
  local position = entity.position
  local ours = placed.tick == event.tick and placed.x == math.floor(position.x) and placed.y == math.floor(position.y)
  local look = placed.look
  placed = nil
  if ours then restyle(entity, look) end
end)

events[defines.events.on_pre_build] = function(event)
  placed = nil
  local player = game.get_player(event.player_index)
  if not holds_hedge(player) then return end
  local surface, force = player.surface, player.force
  local x, y = math.floor(event.position.x), math.floor(event.position.y)
  local like = at(surface, force, x, y)
  for _, step in ipairs(BESIDE) do like = like or at(surface, force, x + step[1], y + step[2]) end
  if like then placed = {tick = event.tick, x = x, y = y, look = look_of(like)} end
end

events[HEDGE .. "-restyle-run"] = function(event) press(event, "shape", true) end
events[HEDGE .. "-restyle-one"] = function(event) press(event, "shape", false) end
events[HEDGE .. "-foot-run"] = function(event) press(event, "foot", true) end
events[HEDGE .. "-foot-one"] = function(event) press(event, "foot", false) end

return {events = events}
