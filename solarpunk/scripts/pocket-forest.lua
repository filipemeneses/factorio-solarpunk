-- Pocket forests, after Akira Miyawaki: trees planted close together make a small wood of their own. When a sapling is planted and
-- TREES trees or more then stand within a square of SIDE tiles, the ground among them turns into a forest floor, and ferns, wood
-- flowers, mushrooms and now and then a fallen log come up, in ten minutes of clean air and slower in dirty air (scripts/garden-air.lua).
-- Woodland birds come and go there (scripts/ambient-life.lua).
--
-- Only a planted sapling makes anyone look (scripts/sapling.lua), and only at the trees round it. Nothing is kept about trees, so wild
-- woods stay as they are, and trees planted long ago count too. The undergrowth is of decoratives: once it is up the wood is
-- forgotten, and costs nothing. It stays when the trees are felled, as the game's own plants do, until something is built there. Of a wood that
-- is felled while it still comes up, the floor goes, so that new trees there start afresh.
local dead_trees = require("scripts.dead-trees")
local garden_air = require("scripts.garden-air")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")

local TREES, SIDE = 9, 5
local TYPES = {"tree", "plant"} -- Space Age's planted trees are plants
local REACH = 4.5 -- tiles from the middle to the outermost fern
local APART = 4 -- from the middle to another wood's floor: there it goes on by itself
local LOOKS, EVERY = 20, 1800 -- so many looks until all is up, and ticks from one to the next
local UPDATE = 10
local SPEED = "solarpunk-garden-growth-speed"
local FLOOR = "solarpunk-forest-floor"
-- What comes up: how many pieces, from which look to which, and how far out at the last one.
local PLAN =
{
  {name = FLOOR, count = 16, from = 1, to = 12, over_trees = true},
  {name = "solarpunk-fern", count = 14, from = 4, to = 16},
  {name = "solarpunk-mossy-log", count = 1, from = 8, to = 8},
  {name = "solarpunk-wood-flowers", count = 16, from = 9, to = 20},
  {name = "solarpunk-wood-mushrooms", count = 5, from = 12, to = 20},
}

local lib = {floor = FLOOR}

local function box(x, y, reach) return {{x - reach, y - reach}, {x + reach, y + reach}} end

-- Ground that the map itself lays: no floor, no garden, no landfill and no water.
local natural = {}
for name, tile in pairs(prototypes.tile) do
  if tile.autoplace_specification and not tile.collision_mask.layers["water_tile"] then natural[name] = true end
end

-- One more piece somewhere in reach, or none if the spot it falls on isn't free.
local function sow(surface, record, kind, reach)
  local angle, far = math.random() * 2 * math.pi, reach * math.sqrt(math.random())
  local x, y = math.floor(record.x + math.cos(angle) * far), math.floor(record.y + math.sin(angle) * far)
  local tile = surface.get_tile(x, y)
  if not (tile.valid and natural[tile.name]) then return end
  local there = {area = {{x, y}, {x + 1, y + 1}}, limit = 1}
  if kind.over_trees then there.type, there.invert = TYPES, true end
  if surface.count_entities_filtered(there) > 0 then return end
  return {name = kind.name, position = {x, y}, amount = 1}
end

-- storage.pocket_forests = the woods still coming up (scripts/queue.lua): {surface, x, y, grown = looks done, with a fraction}
local function look(record)
  local surface = record.surface
  if not surface.valid then return false end
  local speed = settings.global[SPEED].value * garden_air(surface, record)
  if speed == 0 then return end
  if surface.count_entities_filtered{area = box(record.x, record.y, REACH), type = TYPES, limit = SIDE} < SIDE then -- felled
    surface.destroy_decoratives{area = box(record.x, record.y, REACH), name = FLOOR}
    return false
  end
  local first = math.floor(record.grown) + 1
  record.grown = math.min(LOOKS, record.grown + speed)
  local new = {}
  for step = first, math.floor(record.grown) do
    for _, kind in ipairs(PLAN) do
      if step >= kind.from and step <= kind.to then
        local length = kind.to - kind.from + 1
        local done = step - kind.from
        for _ = 1, math.floor((done + 1) * kind.count / length) - math.floor(done * kind.count / length) do
          new[#new + 1] = sow(surface, record, kind, REACH * math.min(1, 0.4 + 0.8 * done / length))
        end
      end
    end
  end
  if new[1] then surface.create_decoratives{check_collision = true, decoratives = new} end
  return record.grown < LOOKS
end

-- A tree was planted here. If that makes a wood, the first bit of forest floor shows it at once.
function lib.planted(surface, position)
  local x, y, half = position.x, position.y, SIDE / 2
  if surface.count_entities_filtered{area = box(x, y, SIDE), type = TYPES, limit = TREES} < TREES then return end
  if surface.find_decoratives_filtered{area = box(x, y, APART - half), name = FLOOR, limit = 1}[1] then return end -- it covers all of these
  local floors = surface.find_decoratives_filtered{area = box(x, y, APART + half), name = FLOOR}
  -- The square is laid round each tree that has the new one in its square and no floor near, and the fullest counts.
  local xs, ys = {}, {}
  for _, tree in pairs(surface.find_entities_filtered{area = box(x, y, SIDE), type = TYPES}) do
    if not dead_trees.is_bare(tree) then
      local at = tree.position
      xs[#xs + 1], ys[#ys + 1] = at.x, at.y
    end
  end
  local most, middle = TREES - 1, nil
  for i = 1, #xs do
    local cx, cy = xs[i], ys[i]
    local free = math.abs(cx - x) <= half and math.abs(cy - y) <= half
    for _, floor in pairs(free and floors or {}) do
      local at = floor.position
      if math.abs(at.x + 0.5 - cx) <= APART and math.abs(at.y + 0.5 - cy) <= APART then free = false break end
    end
    if free then
      local count = 0
      for j = 1, #xs do
        if math.abs(xs[j] - cx) <= half and math.abs(ys[j] - cy) <= half then count = count + 1 end
      end
      if count > most then most, middle = count, i end
    end
  end
  if not middle then return end
  x, y = xs[middle], ys[middle]
  local tile = surface.get_tile(x, y)
  if not natural[tile.name] or surface.count_entities_filtered{position = {x, y}, type = "resource", limit = 1} > 0 then return end
  surface.create_decoratives{check_collision = false, decoratives = {{name = FLOOR, position = {math.floor(x), math.floor(y)}, amount = 1}}}
  storage.pocket_forests = storage.pocket_forests or queue.new()
  storage.pocket_forest_count = (storage.pocket_forest_count or 0) + 1
  queue.add(storage.pocket_forests, storage.pocket_forest_count, {surface = surface, x = x, y = y, grown = 0})
end

lib.on_nth_tick = own_turn(UPDATE, 4, function(event)
  local all = storage.pocket_forests
  if not all or not all.list[1] then return end
  queue.step(all, queue.part(all, (event.tick - 4) / UPDATE, EVERY / UPDATE), look)
end)

return lib
