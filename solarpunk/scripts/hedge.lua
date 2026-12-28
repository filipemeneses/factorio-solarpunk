-- The hedge's looks: a shape on a foot. R on a hedge gives the whole connected run the next shape after that piece's, Shift+R that
-- tile alone; N and Shift+N do the same for the foot. The other half of each piece's look stays as it is, so a run of mixed feet
-- can change its shape and keep them. It costs nothing, and works on ghosts and from the map too. Driving through a hedge needs no script (prototypes/base/hedge.lua).
--
-- A hedge arch (scripts/hedge-arch.lua) is part of the hedge it stands in: the run goes on through it, and it takes the foot. It has
-- one shape only.
--
-- A hedge placed by hand keeps the look of the hedge or the ghost it is built over, or else takes that of one it touches. An arch
-- keeps the foot of the arch it is built over, or else takes that of a hedge it touches, and the other way round.
-- What a blueprint or a robot builds stays as it was drawn.
--
-- Undo does not know of any of this, and passes over the building of a piece whose look was changed since: the game forgets
-- what a script replaces.

local built = require("scripts.built")
local arches = require("scripts.hedge-arch")
local orders = require("scripts.orders")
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
  local health, ordered
  if is_ghost(entity) then
    spec.name, spec.inner_name, spec.tags = "entity-ghost", look.name, entity.tags
  else
    health, ordered = entity.health, orders.of(entity)
  end
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return end
  if health then new.health = health end
  if user then new.last_user = user end
  orders.give(new, ordered)
end

-- The tiles where a hedge or an arch joins others: its own, or those of both legs.
local function tiles_of(entity)
  if not arches.foot_of(entity) then return {{entity.position.x, entity.position.y}} end
  local tiles = {}
  for i, leg in ipairs(arches.ends(entity)) do tiles[i] = {leg[2], leg[3]} end
  return tiles
end

-- A hedge or an arch and all that hang together with it, ghosts too, from the nearest on.
local function run_of(entity)
  local surface, force = entity.surface, entity.force
  local run, tiles, seen = {}, {}, {}
  local function add(one)
    run[#run + 1] = one
    for _, tile in ipairs(tiles_of(one)) do
      tiles[#tiles + 1] = tile
      seen[tile[1] .. " " .. tile[2]] = true
    end
  end
  add(entity)
  local i = 1
  while tiles[i] and #run < MOST do
    for _, step in ipairs(BESIDE) do
      local x, y = tiles[i][1] + step[1], tiles[i][2] + step[2]
      local key = x .. " " .. y
      if not seen[key] and #run < MOST then
        seen[key] = true
        local one = at(surface, force, x, y) or arches.at(surface, force, x, y)
        if one then add(one) end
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

-- Whether a player holds the item, or its ghost.
local function holds(player, item)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name == item end
  return name_of(player.cursor_ghost) == item
end

-- `part`: "shape" or "foot".
local function press(event, part, whole)
  local player = game.get_player(event.player_index)
  local entity = player.selected
  local under = entity and arches.foot_of(entity) -- the foot, if it is an arch
  if not (entity and (under and part == "foot" or look_of(entity)) and entity.force == player.force) then return end
  if not (player.is_cursor_empty() or holds(player, HEDGE) or part == "foot" and holds(player, arches.ITEM)) then return end -- R turns what is in the hand
  if player.controller_type ~= defines.controllers.remote and not player.can_reach_entity(entity) then return end
  local shape = part == "shape" and look_of(entity).shape % #STYLES.shapes + 1
  local foot = part == "foot" and (under or look_of(entity).foot) % #STYLES.feet + 1
  for _, piece in ipairs(whole and run_of(entity) or {entity}) do
    local look = look_of(piece)
    if look then restyle(piece, WITH[shape or look.shape][foot or look.foot])
    elseif foot then arches.set_foot(piece, foot) end
  end
  player.play_sound{path = "entity-build/wooden-chest", volume_modifier = 0.5}
end

-- What a player is about to place by hand: {tick, x, y, look}, or {tick, arch = true, x, y, foot} with the place and the foot of the arch
-- that is there already. The building follows at once.
local placed

-- The foot of a hedge or an arch that this new arch touches.
local function foot_beside(arch)
  local surface, force = arch.surface, arch.force
  for _, leg in ipairs(arches.ends(arch)) do
    for _, step in ipairs(BESIDE) do
      local x, y = leg[2] + step[1], leg[3] + step[2]
      local hedge, other = at(surface, force, x, y), arches.at(surface, force, x, y)
      if hedge then return look_of(hedge).foot end
      if other and other ~= arch then return arches.foot_of(other) end
    end
  end
end

local names = {}
for _, list in ipairs({NAMES, arches.NAMES}) do
  for _, name in ipairs(list) do names[#names + 1] = name end
end

local events = built.events(names, function(entity, event)
  if not (placed and event.player_index) then return end
  if arches.foot_of(entity) then
    if placed.arch and placed.tick == event.tick then
      local at = entity.position
      local foot = placed.x == at.x and placed.y == at.y and placed.foot or foot_beside(entity)
      if foot then arches.set_foot(entity, foot) end
    end
    placed = nil
    return
  end
  if placed.arch or not look_of(entity) then return end
  local position = entity.position
  local ours = placed.tick == event.tick and placed.x == math.floor(position.x) and placed.y == math.floor(position.y)
  local look = placed.look
  placed = nil
  if ours then restyle(entity, look) end
end, names)

events[defines.events.on_pre_build] = function(event)
  placed = nil
  local player = game.get_player(event.player_index)
  if holds(player, arches.ITEM) then
    local old = player.surface.find_entities_filtered{name = arches.NAMES, force = player.force, position = event.position, limit = 1}[1]
    placed = {tick = event.tick, arch = true, x = old and old.position.x, y = old and old.position.y, foot = old and arches.foot_of(old)}
    return
  end
  if not holds(player, HEDGE) then return end
  local surface, force = player.surface, player.force
  local x, y = math.floor(event.position.x), math.floor(event.position.y)
  local like = at(surface, force, x, y)
  for _, step in ipairs(BESIDE) do like = like or at(surface, force, x + step[1], y + step[2]) end
  local look = like and look_of(like)
  for _, step in ipairs(BESIDE) do
    local arch = not look and arches.at(surface, force, x + step[1], y + step[2])
    if arch then look = WITH[1][arches.foot_of(arch)] end
  end
  if look then placed = {tick = event.tick, x = x, y = y, look = look} end
end

events[HEDGE .. "-restyle-run"] = function(event) press(event, "shape", true) end
events[HEDGE .. "-restyle-one"] = function(event) press(event, "shape", false) end
events[HEDGE .. "-foot-run"] = function(event) press(event, "foot", true) end
events[HEDGE .. "-foot-one"] = function(event) press(event, "foot", false) end

return {events = events}
