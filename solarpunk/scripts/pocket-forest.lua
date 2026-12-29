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
local APART = 4 -- from the middle to another wood's floor: there it goes on by itself
local LOOKS, EVERY = 20, 1800 -- so many looks until all is up, and ticks from one to the next
local UPDATE = 10
local SPEED = "solarpunk-garden-growth-speed"
local FLOOR, FERN, LOG = "solarpunk-forest-floor", "solarpunk-fern", "solarpunk-mossy-log"
local FLOWERS, MUSHROOMS = "solarpunk-wood-flowers", "solarpunk-wood-mushrooms"
-- What comes up: how many pieces, from which look to which, and how far from the middle, in tiles: `near` to `far` when all is up. The floor
-- lies all round. Ferns and flowers stand in three drifts, the first of them in the south and further out than most of the trees: in a wood
-- they grow where the light falls in, and drifts look wild where single plants look planted. Mushrooms and the log lie in the gaps between
-- them. The log waits until Space Age's trees, which take ten minutes to grow, are taller than it is long. `clear` = what may not be within
-- a tile of a piece: a mushroom on a fern looks like its fruit. `apart` = how far the next of its kind has to be: logs along the foot of a
-- long strip look like a kerb. `leaves` = how many pieces of floor it needs by it at least: brown mushrooms alone on a
-- lawn look like stones. `young` = from which look when the trees themselves still grow: for two minutes they are small tufts that would
-- be lost among leaves.
local PLAN =
{
  {name = FLOOR, count = 22, from = 1, young = 5, to = 16, near = 0, far = 4.2},
  {name = FERN, count = 14, from = 4, young = 7, to = 16, near = 2.4, far = 4.2, at = {0, 1.8, -1.8}, wide = 1, clear = {LOG, MUSHROOMS}},
  {name = LOG, count = 1, from = 12, to = 12, near = 3.1, far = 3.8, at = {0.9}, wide = 0.2, long = 1, apart = 8},
  {name = FLOWERS, count = 9, from = 9, to = 20, near = 2.8, far = 4.4, at = {0, 1.8, -1.8}, wide = 1, clear = {LOG, MUSHROOMS}},
  {name = MUSHROOMS, count = 6, from = 9, to = 18, near = 3, far = 4.6, at = {0.9, -0.9}, wide = 0.7, leaves = 2, clear = {FERN, FLOWERS, MUSHROOMS}},
}
local REACH = 4.5 -- as far as nearly all of it stands
local SOUTH = 0.8 -- all of it lies so far south of the trees' middle: their crowns hide what is north of them
local GOLDEN = 2.4 -- radians from one piece of floor to the next, as sunflowers set their seeds: no side stays bare
local TRIES = 8 -- to find a free spot for one piece
local ROWS = 4 -- of trees, two tiles each, that a piece may go on to the south

local lib = {floor = FLOOR}

local function box(x, y, reach) return {{x - reach, y - reach}, {x + reach, y + reach}} end

-- Ground that the map itself lays: no floor, no garden, no landfill and no water. The number is how many pieces of floor must lie by a plant:
-- on a lawn a stray one looks right, on sand it looks dropped there.
local natural = {}
for name, tile in pairs(prototypes.tile) do
  if tile.autoplace_specification and not tile.collision_mask.layers["water_tile"] then
    natural[name] = name:find("^grass") and 1 or 2
  end
end

-- Whether a piece of these names, or `count` of them, stand on this tile or within so many of it.
local function near(surface, x, y, reach, names, count)
  count = count or 1
  return #surface.find_decoratives_filtered{area = box(x + 0.5, y + 0.5, reach + 0.25), name = names, limit = count} >= count
end

-- One more piece somewhere in reach, unless the spot it falls on isn't free. grown: how much of its reach the wood has, up to 1.
-- True if it comes up: it is added to `new`, which is planted all at once, as one call for each costs three times as much. A spot that was tried is remembered, so that a wood that has filled up asks the game no more: of the tries for
-- mushrooms more than nine in ten fall on such spots.
local function sow(surface, record, kind, grown, new)
  local angle = record.turn
  if kind.at then -- radians from the first drift; the first gap is the one nearer to the south
    angle = angle + kind.at[math.random(#kind.at)] * (angle > math.pi / 2 and -1 or 1) + (math.random() - 0.5) * kind.wide
  else
    record.floors = record.floors + 1
    angle = angle + record.floors * GOLDEN
  end
  local out = kind.near + (kind.far - kind.near) * grown * math.sqrt(math.random())
  local x, y = math.floor(record.x + math.cos(angle) * out), math.floor(record.y + SOUTH + math.sin(angle) * out)
  local tried, spot = nil, nil
  if kind.at then
    tried = record.tried[kind.name]
    if not tried then
      tried = {}
      record.tried[kind.name] = tried
    end
    spot = (x - math.floor(record.x)) * 64 + y - math.floor(record.y)
    if tried[spot] then return end
    tried[spot] = true
  end
  -- In a larger planting this may be deep under the crowns. The southern drift goes on to where the trees end, and so does every other
  -- piece of floor. The other two drifts only come up at the sides of a planting, so that gaps stay between the drifts along a long one.
  if kind.at or record.floors % 2 == 0 then
    for _ = 1, ROWS do
      if surface.count_entities_filtered{area = {{x - 1, y + 1}, {x + 2, y + 3.5}}, type = TYPES, limit = 1} == 0 then break end
      if kind.at and math.sin(angle) < 0.3 then return end
      y = y + 2
    end
  end
  local tile = surface.get_tile(x, y)
  if not (tile.valid and natural[tile.name]) then return end
  local long = kind.long or 0
  local there = {area = {{x - long, y}, {x + 1 + long, y + 1}}, limit = 1}
  if surface.count_entities_filtered(there) > 0 then
    if kind.name ~= FLOOR then return end
    there.type, there.invert = TYPES, true -- it lies under the trees too
    if surface.count_entities_filtered(there) > 0 then return end
  end
  if kind.at then -- never two of a kind on a tile, and none on a bare lawn
    if not near(surface, x, y, 1, FLOOR, math.max(kind.leaves or 1, natural[tile.name])) then
      tried[spot] = nil -- the floor may still come
      return
    end
    if near(surface, x, y, 0, kind.name) then return end
    if kind.apart and near(surface, x, y, kind.apart, kind.name) then return end
    if kind.clear then
      if near(surface, x, y, 1, kind.clear) then return end
      for _, one in pairs(new) do -- floor aside, no two kinds side by side among those of this look either
        if one.name ~= FLOOR and math.abs(one.position[1] - x) <= 1 and math.abs(one.position[2] - y) <= 1 then return end
      end
    end
  end
  new[#new + 1] = {name = kind.name, position = {x, y}, amount = 1}
  return true
end

-- storage.pocket_forests = the woods still coming up (scripts/queue.lua): {surface, x, y, grown = looks done, with a fraction,
-- turn = which way its first drift lies, within 35 degrees of south, floors = pieces of floor sown,
-- young = its trees still grow, tried = the spots tried for each kind of plant}
local function look(record)
  local surface = record.surface
  if not surface.valid then return false end
  local speed = settings.global[SPEED].value * garden_air(surface, record)
  if speed == 0 then return end
  if surface.count_entities_filtered{area = box(record.x, record.y, REACH), type = TYPES, limit = SIDE} < SIDE then -- felled
    surface.destroy_decoratives{area = box(record.x, record.y + SOUTH, REACH), name = FLOOR}
    return false
  end
  local first = math.floor(record.grown) + 1
  record.grown = math.min(LOOKS, record.grown + speed)
  local new = {}
  for step = first, math.floor(record.grown) do
    for _, kind in ipairs(PLAN) do
      local from = record.young and kind.young or kind.from
      if step >= from and step <= kind.to then
        local length = kind.to - from + 1
        local done = step - from
        for _ = 1, math.floor((done + 1) * kind.count / length) - math.floor(done * kind.count / length) do
          for _ = 1, kind.at and TRIES or 1 do
            if sow(surface, record, kind, math.min(1, 0.4 + 0.8 * done / length), new) then break end
          end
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
  -- The wood's middle is that of its trees, which may stand close enough for one square to be as good as another.
  local xs, ys = {}, {}
  for _, tree in pairs(surface.find_entities_filtered{area = box(x, y, SIDE), type = TYPES}) do
    if not dead_trees.is_bare(tree) then
      local at = tree.position
      xs[#xs + 1], ys[#ys + 1] = at.x, at.y
    end
  end
  local most, mx, my = TREES - 1, nil, nil
  for i = 1, #xs do
    local cx, cy = xs[i], ys[i]
    local free = math.abs(cx - x) <= half and math.abs(cy - y) <= half
    for _, floor in pairs(free and floors or {}) do
      local at = floor.position
      if math.abs(at.x + 0.5 - cx) <= APART and math.abs(at.y + 0.5 - cy) <= APART then free = false break end
    end
    if free then
      local count, sx, sy = 0, 0, 0
      for j = 1, #xs do
        if math.abs(xs[j] - cx) <= half and math.abs(ys[j] - cy) <= half then count, sx, sy = count + 1, sx + xs[j], sy + ys[j] end
      end
      if count > most then most, mx, my = count, sx / count, sy / count end
    end
  end
  if not mx then return end
  x, y = mx, my
  local tile = surface.get_tile(x, y)
  if not natural[tile.name] or surface.count_entities_filtered{position = {x, y}, type = "resource", limit = 1} > 0 then return end
  surface.create_decoratives{check_collision = false, decoratives = {{name = FLOOR, position = {math.floor(x), math.floor(y)}, amount = 1}}}
  storage.pocket_forests = storage.pocket_forests or queue.new()
  storage.pocket_forest_count = (storage.pocket_forest_count or 0) + 1
  queue.add(storage.pocket_forests, storage.pocket_forest_count, {surface = surface, x = x, y = y, grown = 0, floors = 0, tried = {},
    turn = math.pi / 2 + (math.random() - 0.5) * 1.2, young = surface.count_entities_filtered{area = box(x, y, SIDE), type = "plant", limit = 1} > 0})
end

lib.on_nth_tick = own_turn.add(UPDATE, 4, function(event)
  local all = storage.pocket_forests
  if not all or not all.list[1] then return end
  queue.step(all, queue.part(all, (event.tick - 4) / UPDATE, EVERY / UPDATE), look)
end)

return lib
