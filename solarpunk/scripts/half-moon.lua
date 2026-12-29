-- A half-moon holds the rain, and the bare ground round it turns green by itself: damp soil first, wild grass after it, from
-- the inside out, in 30 minutes. The green stays for good, also without the half-moon.
--
-- Each half-moon is looked at once in EVERY ticks, a few of them at a time (scripts/queue.lua), and each look does a few tiles.
-- After the last one it is forgotten, so a finished half-moon costs nothing. Nothing is looked up when one is built, so a
-- large blueprint of them doesn't stutter.
local bare_ground = require("scripts.bare-ground")
local built = require("scripts.built")
local own_tiles = require("scripts.own-tiles")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local restoration_port = require("scripts.restoration-port")
local shape = require("prototypes.base.half-moon-shape")
local upgrade = require("scripts.upgrade")

local HALF_MOON = "solarpunk-half-moon"
local TILES = 4 -- in one look
local DAMP = 2 -- looks from damp soil to grass, and TUFTED from damp soil to its tufts
local TUFTED = 3
local INSIDE, INSIDE_TUFTS = 14, 0.5 -- the first tiles lie within the bank, where it is greenest
local UPDATE = 2

-- The tiles in reach, as offsets, in the order in which they turn green, for each way the half-moon faces: the nearest to the
-- middle of its open side first, a little out of order so that the green has no round edge.
local ORDER = {}
for _, way in pairs({"north", "east", "south", "west"}) do
  local back, tiles, reach = shape.BACK[way], {}, shape.REACH
  for x = -math.ceil(reach), math.ceil(reach) do
    for y = -math.ceil(reach), math.ceil(reach) do
      local dx, dy = x + 0.5, y + 0.5 -- the half-moon's middle is a corner of four tiles
      if dx * dx + dy * dy <= reach * reach then
        local grain = math.sin(dx * 12.9898 + dy * 78.233) * 43758.5453
        local far = math.sqrt((dx + back.x * 0.75) ^ 2 + (dy + back.y * 0.75) ^ 2) + 1.6 * (grain - math.floor(grain))
        tiles[#tiles + 1] = {x = x, y = y, far = far}
      end
    end
  end
  table.sort(tiles, function(a, b)
    if a.far ~= b.far then return a.far < b.far end
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
  end)
  ORDER[defines.direction[way]] = tiles
end
local COUNT = #ORDER[defines.direction.north]
local LAST = math.ceil(COUNT / TILES) + TUFTED -- looks until all is done
local EVERY = math.floor(shape.MINUTES * 3600 / LAST / UPDATE) * UPDATE

-- How much grows on the bank after some looks: none, or a stage from 1 to shape.GROWTH.
local function growth_after(looks) return math.floor(looks / LAST * shape.GROWTH) end

-- storage.half_moon_growth = [unit number] = the picture of what grows on that half-moon. The game takes the picture away with the
-- half-moon.
local function dress(entity, stage)
  storage.half_moon_growth = storage.half_moon_growth or {}
  local all, id = storage.half_moon_growth, entity.unit_number
  if all[id] and all[id].valid then all[id].destroy() end
  all[id] = stage > 0 and rendering.draw_sprite{sprite = HALF_MOON .. "-growth-" .. stage .. "-" .. (shape.WAYS[entity.direction] or "north"),
    surface = entity.surface, target = entity, render_layer = "lower-object-overlay"} or nil
end

-- One look: the next tiles turn to damp soil, those from two looks ago to grass, and tufts come up on those before them.
local function look(record)
  local entity = record.entity
  if not entity.valid then return false end
  local surface, at, order = entity.surface, entity.position, ORDER[record.way]
  local STAGE = bare_ground.STAGE
  local left, top = math.floor(at.x), math.floor(at.y)
  local step = record.looks + 1
  record.looks = step

  local new = {}
  for i = (step - 1) * TILES + 1, math.min(step * TILES, COUNT) do
    local x, y = left + order[i].x, top + order[i].y
    local tile = surface.get_tile(x, y)
    local name = tile.valid and tile.name
    if STAGE[name] == 1 then new[#new + 1] = {name = bare_ground.next_tile(name, x, y), position = {x, y}} end
  end
  local sown = step - DAMP
  for i = math.max(1, (sown - 1) * TILES + 1), math.min(sown * TILES, COUNT) do
    local x, y = left + order[i].x, top + order[i].y
    local tile = surface.get_tile(x, y)
    local name = tile.valid and tile.name
    if STAGE[name] then
      new[#new + 1] = {name = bare_ground.grown(name, x, y), position = {x, y}}
      surface.destroy_decoratives{position = {x, y}, name = bare_ground.DESERT_DECALS}
    elseif name and STAGE[tile.hidden_tile] then -- a floor lies over it
      surface.set_hidden_tile({x, y}, bare_ground.grown(tile.hidden_tile, x, y))
    end
  end
  if new[1] then own_tiles.set(surface, new, true) end

  local tufts = {}
  sown = step - TUFTED
  for i = math.max(1, (sown - 1) * TILES + 1), math.min(sown * TILES, COUNT) do
    if math.random() < (i <= INSIDE and INSIDE_TUFTS or bare_ground.TUFT_CHANCE) then
      local x, y = left + order[i].x, top + order[i].y
      local tile = surface.get_tile(x, y)
      if tile.valid and bare_ground.GRASS[tile.name] and not restoration_port.under_port(surface, {x = x, y = y}) then
        tufts[#tufts + 1] = {name = bare_ground.TUFTS[math.random(#bare_ground.TUFTS)], position = {x, y}, amount = 1}
      end
    end
  end
  if tufts[1] then surface.create_decoratives{check_collision = true, decoratives = tufts} end

  local stage = growth_after(step)
  if stage ~= growth_after(step - 1) then dress(entity, stage) end
  return step < LAST
end

-- storage.half_moons = the half-moons still at work (scripts/queue.lua), by unit number:
-- {entity, way = the way it faced when it was built, looks = how many it has had}
local function start(entity, looks)
  if looks > 0 then dress(entity, growth_after(looks)) end
  if looks == 0 then entity.surface.destroy_decoratives{area = entity.bounding_box} end -- dug free: the taller shrubs would stand in the bowl
  if looks >= LAST then return end
  storage.half_moons = storage.half_moons or queue.new()
  queue.add(storage.half_moons, entity.unit_number, {entity = entity, way = entity.direction, looks = looks})
end

-- How many looks a half-moon has had. One that isn't in the list is finished.
local function looks_of(entity)
  local all = storage.half_moons
  local at = all and all.index[entity.unit_number]
  return at and all.list[at].looks or LAST
end

upgrade.remember(HALF_MOON, function(entity)
  if storage.half_moon_growth then storage.half_moon_growth[entity.unit_number] = nil end
  return looks_of(entity)
end)

local lib = {}

lib.events = built.events(HALF_MOON, function(entity, event)
  if storage.half_moons and storage.half_moons.index[entity.unit_number] then return end -- told of twice
  local source = event.source
  start(entity, source and source.valid and looks_of(source) or upgrade.taken(entity) or 0)
end)

-- Turned with R, it keeps its green and goes on where it was; only the picture on it turns.
local function turned(event)
  local entity = event.entity
  if entity and entity.valid and entity.name == HALF_MOON then dress(entity, growth_after(looks_of(entity))) end
end
lib.events[defines.events.on_player_rotated_entity] = turned
lib.events[defines.events.on_player_flipped_entity] = turned

-- Moved by another mod: new ground round it, so it starts anew there.
lib.events[defines.events.script_raised_teleported] = function(event)
  local entity = event.entity
  if not (entity.valid and entity.name == HALF_MOON) then return end
  dress(entity, 0)
  if storage.half_moons then queue.drop(storage.half_moons, entity.unit_number) end
  start(entity, 0)
end

-- The pictures of half-moons that were shot or taken away by another mod.
function lib.on_configuration_changed()
  for id, picture in pairs(storage.half_moon_growth or {}) do if not picture.valid then storage.half_moon_growth[id] = nil end end
end

lib.on_nth_tick = own_turn.add(UPDATE, 0, function(event)
  local all = storage.half_moons
  if not all or not all.list[1] then return end
  queue.step(all, queue.part(all, event.tick / UPDATE, EVERY / UPDATE), look)
end)

return lib
