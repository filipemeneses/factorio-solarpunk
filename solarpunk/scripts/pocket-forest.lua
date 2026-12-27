-- Pocket forests, after Akira Miyawaki: trees planted close together make a small wood of their own. When a sapling is planted and
-- TREES trees or more then stand within a square of SIDE tiles, the ground among them turns into a forest floor, and ferns, wood
-- flowers, mushrooms and now and then a fallen log come up, in ten minutes of clean air and slower in dirty air (scripts/garden-air.lua).
-- Woodland birds come and go there (scripts/ambient-life.lua).
--
-- Only a planted sapling makes anyone look (scripts/sapling.lua), and only at the trees round it. Nothing is kept about trees, so wild
-- woods stay as they are, and trees planted long ago count too. The undergrowth is of decoratives: once it is up the wood is
-- forgotten, and costs nothing. It stays when the trees are felled, as the game's own plants do, until something is built there.
local garden_air = require("scripts.garden-air")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")

local TREES, SIDE = 9, 5
local TYPES = {"tree", "plant"} -- Space Age's planted trees are plants
local APART = 4 -- from the middle to another wood's floor: there it goes on by itself
local LOOKS, EVERY = 20, 1800 -- so many looks until all is up, and ticks from one to the next
local UPDATE = 10
local SPEED = "solarpunk-garden-growth-speed"
local FLOOR, LOG = "solarpunk-forest-floor", "solarpunk-mossy-log"
-- What comes up: how many pieces, from which look to which, from how near the middle to how far at the last one, in tiles. The floor lies all
-- round. What is green stands in three drifts, the first of them in the south, further out than most of the trees: in a wood it grows
-- where the light falls in, and drifts look wild where single plants look planted.
local PLAN =
{
  {name = FLOOR, count = 20, from = 1, to = 12, near = 0, far = 4, over_trees = true},
  {name = "solarpunk-fern", count = 14, from = 4, to = 16, near = 2.4, far = 4.2, drift = true},
  {name = LOG, count = 1, from = 8, to = 8, near = 3, far = 3.8},
  {name = "solarpunk-wood-flowers", count = 9, from = 9, to = 20, near = 2.8, far = 4.6, drift = true},
  {name = "solarpunk-wood-mushrooms", count = 4, from = 12, to = 20, near = 2.4, far = 4.2, drift = true},
}
local REACH = 4.5 -- as far as nearly all of it stands
local SOUTH = 0.8 -- all of it lies so far south of the trees' middle: their crowns hide what is north of them
local GOLDEN = 2.4 -- radians from one piece of floor to the next, as sunflowers set their seeds: no side stays bare
local DRIFTS, WIDE = {0, 1.7, -1.7}, 0.9 -- radians from the first drift, and how wide each is

local lib = {floor = FLOOR}

local function box(x, y, reach) return {{x - reach, y - reach}, {x + reach, y + reach}} end

-- Ground that the map itself lays: no floor, no garden, no landfill and no water.
local natural = {}
for name, tile in pairs(prototypes.tile) do
  if tile.autoplace_specification and not tile.collision_mask.layers["water_tile"] then natural[name] = true end
end

-- One more piece somewhere in reach, or none if the spot it falls on isn't free. grown: how much of its reach the wood has, up to 1.
local function sow(surface, record, kind, grown)
  local angle
  if kind.drift then angle = record.turn + DRIFTS[math.random(#DRIFTS)] + (math.random() - 0.5) * WIDE
  elseif kind.name == LOG then angle = record.turn + (record.turn > math.pi / 2 and -0.9 or 0.9) -- beside the southern drift, not under it
  else
    record.floors = record.floors + 1
    angle = record.turn + record.floors * GOLDEN
  end
  local out = kind.near + (kind.far - kind.near) * grown * math.sqrt(math.random())
  local x, y = math.floor(record.x + math.cos(angle) * out), math.floor(record.y + SOUTH + math.sin(angle) * out)
  local tile = surface.get_tile(x, y)
  if not (tile.valid and natural[tile.name]) then return end
  local there = {area = {{x, y}, {x + 1, y + 1}}, limit = 1}
  if kind.over_trees then there.type, there.invert = TYPES, true end
  if surface.count_entities_filtered(there) > 0 then return end
  return {name = kind.name, position = {x, y}, amount = 1}
end

-- storage.pocket_forests = the woods still coming up (scripts/queue.lua): {surface, x, y, grown = looks done, with a fraction,
-- turn = which way its first drift lies, within 35 degrees of south, floors = pieces of floor sown}
local function look(record)
  local surface = record.surface
  if not surface.valid then return false end
  local speed = settings.global[SPEED].value * garden_air(surface, record)
  if speed == 0 then return end
  if surface.count_entities_filtered{area = box(record.x, record.y, REACH), type = TYPES, limit = SIDE} < SIDE then return false end -- felled
  local first = math.floor(record.grown) + 1
  record.grown = math.min(LOOKS, record.grown + speed)
  local new = {}
  for step = first, math.floor(record.grown) do
    for _, kind in ipairs(PLAN) do
      if step >= kind.from and step <= kind.to then
        local length = kind.to - kind.from + 1
        local done = step - kind.from
        for _ = 1, math.floor((done + 1) * kind.count / length) - math.floor(done * kind.count / length) do
          new[#new + 1] = sow(surface, record, kind, math.min(1, 0.4 + 0.8 * done / length))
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
  for i, tree in pairs(surface.find_entities_filtered{area = box(x, y, SIDE), type = TYPES}) do
    local at = tree.position
    xs[i], ys[i] = at.x, at.y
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
  if not natural[tile.name] then return end
  surface.create_decoratives{check_collision = false, decoratives = {{name = FLOOR, position = {math.floor(x), math.floor(y)}, amount = 1}}}
  storage.pocket_forests = storage.pocket_forests or queue.new()
  storage.pocket_forest_count = (storage.pocket_forest_count or 0) + 1
  queue.add(storage.pocket_forests, storage.pocket_forest_count, {surface = surface, x = x, y = y, grown = 0, floors = 0,
    turn = math.pi / 2 + (math.random() - 0.5) * 1.2})
end

lib.on_nth_tick = own_turn(UPDATE, 4, function(event)
  local all = storage.pocket_forests
  if not all or not all.list[1] then return end
  queue.step(all, queue.part(all, (event.tick - 4) / UPDATE, EVERY / UPDATE), look)
end)

return lib
