-- A living wall mends itself: its plants hold it together and close the cracks. A wall with nothing left would be whole again after
-- WHOLE_TICKS in clean air, by the same rule as the gardens (scripts/garden-air.lua), and slower in dirty air. One that was hit
-- since the last look at it waits, so walls never heal in a fight.
--
-- Thousands of walls stand round a base, so only the damaged ones are in a list, and a whole wall costs nothing at all. Each in the list
-- is looked at once in EVERY ticks, a few at a time (scripts/queue.lua).
local built = require("scripts.built")
local garden_air = require("scripts.garden-air")
local hurt = require("scripts.hurt")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")

local WALL = "solarpunk-living-wall"
local WHOLE_TICKS = 10 * 3600 -- the tooltip says so too (prototypes/base/living-wall.lua)
local EVERY = 600
local UPDATE = 5

-- storage.damaged_walls = the walls that aren't whole (scripts/queue.lua), by unit number:
-- {entity, seen = the tick of the last look at it, hit = true if it was hit since then}
local function add(entity, tick)
  storage.damaged_walls = storage.damaged_walls or queue.new()
  queue.add(storage.damaged_walls, entity.unit_number, {entity = entity, seen = tick})
end

local function look(record, tick)
  local entity = record.entity
  if not entity.valid then return false end
  if record.hit then
    record.hit, record.seen = nil, tick
    return
  end
  local most = entity.max_health
  local health = entity.health + most * garden_air(entity.surface, entity.position) * (tick - record.seen) / WHOLE_TICKS
  record.seen = tick
  if health >= most then
    entity.health = most
    return false
  end
  entity.health = health
end

local lib = {}

function lib.add_remote_interface()
  remote.add_interface("solarpunk-living-wall", {waiting = function() return storage.damaged_walls and #storage.damaged_walls.list or 0 end}) -- for tests
end

-- Built from an item that was picked up damaged, or a copy of a damaged wall.
lib.events = built.events(WALL, function(entity, event)
  if entity.get_health_ratio() < 1 then add(entity, event.tick) end
end)

hurt.tell({WALL}, function(entity, event)
  if event.final_health <= 0 then return end
  local all = storage.damaged_walls
  if not (all and all.index[entity.unit_number]) then
    add(entity, event.tick)
    all = storage.damaged_walls
  end
  all.list[all.index[entity.unit_number]].hit = true
end, true)

lib.on_nth_tick = own_turn.add(UPDATE, 4, function(event)
  local all = storage.damaged_walls
  if not all or not all.list[1] then return end
  queue.step(all, queue.part(all, (event.tick - 4) / UPDATE, EVERY / UPDATE), look, event.tick)
end)

return lib
