-- The culture tank: a tank with a mine culture in it, fed with nutrients, tends a whole patch of ore. The culture creeps over the patch from the tank, tile by tile. On
-- ground it covers, ore that no drill reaches moves under those that run low, from the far edge inwards, and drills dig faster, by the culture's quality. No ore is added.
-- When the patch is empty, the culture gets a level better.
--
-- A patch is found once, a few tiles a tick, and then remembered as squares of 4x4 tiles ("cells"). Everything else works with those: its squares are counted again
-- and again, one a tick, and put in order of their way to the nearest drill. So no tick has much to do, however large the patch or the number of drills.
--
-- Any ore will do that is dug as items and runs out, also those of other mods. A drill gets only what it digs already, so that its belt stays pure.
local built = require("scripts.built")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local shape = require("prototypes.compat.culture-tank-shape")
local upgrade = require("scripts.upgrade")

local NAME, CULTURE, REACH = shape.NAME, shape.CULTURE, shape.REACH
local LOOK = 60 -- ticks from one look at a tank to the next
local CYCLE = 120 -- and at a drill
local SCAN = 300 -- how often a tank looks for new drills
local AGAIN = 600 -- and, without a patch, for ore
local CELL = 4 -- tiles along a cell
local GAP = 3 -- ore this many tiles apart is one patch: two empty tiles between
local LARGEST = 8000 -- cells in a patch
local SURVEY = 4 -- cells looked at in a tick while a patch is being found
local HASTE = 16 -- and while somebody waits for it with a tank in the hand
local SORT = 120 -- and while they are put in order, which only takes counting
local STOCK = 240 -- ore under a drill, or it gets some
local SECONDS = 6 -- and no less than what it digs in so many seconds
local CRUMB = 40 -- a tile with less is left alone, unless a drill has nothing at all
local NEW = 4 -- drills that are new to a tank, taken on in a tick
local TRIES = 8 -- cells in which a drill's ore is looked for at a time
local STEP = 10 -- parts of a tile the culture's clock counts in
local SPREAD = 6 -- tiles it can take in a tick
local status = defines.entity_status
local RESTS = {[status.no_fuel] = true, [status.disabled_by_control_behavior] = true, [status.frozen] = true}

-- What is dug as items and runs out. [ore's name] = {its category, whether it takes a fluid}
local SOLID, ORES = {}, {}
for name, ore in pairs(prototypes.get_entity_filtered{{filter = "type", type = "resource"}}) do
  local dug = ore.mineable_properties
  local solid = dug.minable and not ore.infinite_resource and dug.products and #dug.products > 0
  for _, product in pairs(dug.products or {}) do solid = solid and product.type == "item" end
  if solid then
    SOLID[name] = {category = ore.resource_category, fluid = dug.required_fluid ~= nil, time = dug.mining_time}
    ORES[#ORES + 1] = name
  end
end
-- What a tank eats. What spoiled is none of it, though it is a fuel, too.
local FOOD = {}
for category in pairs(prototypes.entity[NAME].burner_prototype.fuel_categories) do
  for name in pairs(prototypes.get_item_filtered{{filter = "fuel-category", ["fuel-category"] = category}}) do FOOD[name] = true end
end
-- The drills that dig any of it. [drill's name] = {[ore it can dig] = true}
local DRILLS, DIGS, FARTHEST = {}, {}, 1
for name, drill in pairs(prototypes.get_entity_filtered{{filter = "type", type = "mining-drill"}}) do
  local digs
  for _, ore in ipairs(ORES) do
    if drill.resource_categories[SOLID[ore].category] and not (SOLID[ore].fluid and #drill.fluidbox_prototypes == 0) then
      digs = digs or {}
      digs[ore] = true
    end
  end
  if digs then
    DIGS[name], DRILLS[#DRILLS + 1] = digs, name
    FARTHEST = math.max(FARTHEST, math.ceil(drill.get_mining_drill_radius() + 1))
  end
end

-- storage.culture =
-- {
--   tanks = a queue of {entity, patch = the id of its patch, quality = its culture's, since = {[ore] = how much there was when this culture came}, again = when
--     to look for a patch or for drills, said = what its status says},
--   drills = a queue of {entity, patch, area = the tiles it digs {x1, y1, x2, y2}, kinds = the ores it gets, want, boost = how much faster it is through us},
--   patches = {[id] = {id, surface, force = its index, tank = the unit number of the one that tends it, fed = whether it does,
--     hand = the player for whose eyes it was found, until a tank tends it (scripts/culture-tank-placing.lua),
--     cells = {[a cell's key] = its tiles that belong to the patch, one bit each}, list = their keys, box = {x1, y1, x2, y2},
--     kinds = the ores there, ore = {[ore] = {[key] = amount when last counted}}, left = {[ore] = all of it}, most = {[ore] = the most there ever was},
--     done = {[ore] = true once there is none left}, over = true once all are,
--     drills = {[unit number] = its record}, count_of_drills, others = {[unit number] = true for drills near it that dig something else},
--     new = drills that nobody has looked at yet, boost = how much faster its drills are to be,
--     far = {[ore] = {n = their number, cells in which some of it is out of reach, the farthest last}}, near = the same for those under drills, at = the last one asked,
--     rest = {[ore] = until when nobody need ask for more}, count = the round of counting, sort = that of sorting, changed = true if drills came or went}},
--   In a patch that a tank tends, growth = how far its culture has come: {x, y = the tank's tile, clock = how long it has grown, at = the time it is worked out to,
--     open = {[time] = tiles it will reach then, as numbers, or below 0 those where an old web comes}, n = how many, made = {[key] = its tiles that are covered},
--     tiles = how many of the patch are, all = the number of its tiles, whole = true once there is nothing left to cover},
--   growing = the patches that are not covered yet, which take turns,
--   wither = {{surface, x, y, list = the cells in which its webs are still to go}},
--   last = the last patch's id, survey = the patch being found, turn = whose turn it is to be counted,
-- }

-- Cells ------------------------------------------------------------------------------------------

local WIDTH, HALF = 2 ^ 19, 2 ^ 18
local FULL = 2 ^ (CELL * CELL) - 1
local AROUND = {-WIDTH - 1, -WIDTH, -WIDTH + 1, -1, 1, WIDTH - 1, WIDTH, WIDTH + 1}
local floor, min, max = math.floor, math.min, math.max
local band, bor, lshift = bit32.band, bit32.bor, bit32.lshift

local function key_of(x, y) return (floor(y / CELL) + HALF) * WIDTH + floor(x / CELL) + HALF end
local function corner(key) return (key % WIDTH - HALF) * CELL, (floor(key / WIDTH) - HALF) * CELL end
local function area_of(key)
  local x, y = corner(key)
  return {{x, y}, {x + CELL, y + CELL}}
end

-- Calls each(key, mask) for every cell that an area of whole tiles {x1, y1, x2, y2} touches, the last ones included. mask: the tiles in both, one bit each.
local function cells_in(area, each)
  local x1, y1, x2, y2 = area[1], area[2], area[3], area[4]
  for cy = floor(y1 / CELL), floor(y2 / CELL) do
    for cx = floor(x1 / CELL), floor(x2 / CELL) do
      local mask, left, top = 0, cx * CELL, cy * CELL
      local row = 0
      for x = max(x1, left), min(x2, left + CELL - 1) do row = row + lshift(1, x - left) end
      for y = max(y1, top), min(y2, top + CELL - 1) do mask = mask + lshift(row, (y - top) * CELL) end
      if each((cy + HALF) * WIDTH + cx + HALF, mask) then return true end
    end
  end
end

-- The tiles whose middle a drill reaches.
local function dug_by(entity)
  local box = entity.mining_area
  local a, b = box.left_top, box.right_bottom
  return {math.ceil(a.x - 0.5), math.ceil(a.y - 0.5), math.ceil(b.x - 0.5) - 1, math.ceil(b.y - 0.5) - 1}
end
local function within(area, at) return at.x > area[1] and at.x < area[3] + 1 and at.y > area[2] and at.y < area[4] + 1 end
local function as_box(area) return {{area[1], area[2]}, {area[3] + 1, area[4] + 1}} end

local function new_storage() return {tanks = queue.new(), drills = queue.new(), patches = {}, growing = {}, wither = {}, last = 0, turn = 0} end

-- Finding a patch --------------------------------------------------------------------------------

-- The tiles of a cell that hold ore or lie under a drill, as a box. Two cells are one patch if their boxes are close.
local function wider(box, x1, y1, x2, y2)
  if not box then return {x1, y1, x2, y2}, true end
  local more = x1 < box[1] or y1 < box[2] or x2 > box[3] or y2 > box[4]
  box[1], box[2], box[3], box[4] = min(box[1], x1), min(box[2], y1), max(box[3], x2), max(box[4], y2)
  return box, more
end
local function close(a, b) return b[1] - a[3] <= GAP and a[1] - b[3] <= GAP and b[2] - a[4] <= GAP and a[2] - b[4] <= GAP end

-- `start`: the key of a cell with ore. `tank`: the key of the one that asks, or `hand`: a player who holds one.
local function begin_survey(all, surface, force, start, tank, hand)
  all.survey =
  {
    surface = surface, force = force, tank = tank, hand = hand, cells = {}, list = {}, kinds = {}, ore = {}, left = {}, most = {}, done = {},
    drills = {}, count_of_drills = 0, others = {}, far = {}, near = {}, rest = {}, changed = true, boost = 0, fed = false,
    search = {open = {start}, by = {false}, first = 1, last = 1, boxes = {}, under = {}, seen = {}},
  }
end

-- A cell's turn: what is in it, and if it belongs to the patch, its neighbours come next.
local function survey_cell(patch, search, key, by)
  local surface, boxes = patch.surface, search.boxes
  if patch.cells[key] then
    if by ~= true then return end
  elseif search.seen[key] == nil then
    local box, mask, found = nil, 0, {}
    local left, top = corner(key)
    for _, ore in ipairs(surface.find_entities_filtered{area = area_of(key), name = ORES}) do
      local at, name = ore.position, ore.name
      local x, y = floor(at.x), floor(at.y)
      if x >= left and y >= top and x < left + CELL and y < top + CELL then
        box = wider(box, x, y, x, y)
        mask = bor(mask, lshift(1, (y - top) * CELL + x - left))
        found[name] = (found[name] or 0) + ore.amount
      end
    end
    boxes[key], search.seen[key] = box, {mask = mask, found = found}
  end
  local seen, under = search.seen[key], search.under[key]
  local more = false
  if under then
    boxes[key], more = wider(boxes[key], under[1], under[2], under[3], under[4])
    seen.mask = bor(seen.mask, under.mask)
  end
  local box = boxes[key]
  if not box then return end
  if patch.cells[key] then
    patch.cells[key] = seen.mask
    if not more then return end
  elseif by and by ~= true and not close(box, boxes[by]) then
    return
  else
    patch.cells[key] = seen.mask
    patch.list[#patch.list + 1] = key
    for name, amount in pairs(seen.found) do
      if not patch.ore[name] then patch.ore[name], patch.left[name] = {}, 0 end
      patch.ore[name][key], patch.left[name] = amount, patch.left[name] + amount
    end
    -- Ground under a drill was ore once: what is left of a patch hangs together through its drills.
    for _, drill in ipairs(surface.find_entities_filtered{area = area_of(key), name = DRILLS}) do
      local unit = drill.unit_number
      if not search.seen[-unit] then
        search.seen[-unit] = true
        cells_in(dug_by(drill), function(k, mask)
          local x, y = corner(k)
          local a = dug_by(drill)
          local have = search.under[k]
          local wide = wider(have, max(a[1], x), max(a[2], y), min(a[3], x + CELL - 1), min(a[4], y + CELL - 1))
          wide.mask = bor(have and have.mask or 0, mask)
          search.under[k] = wide
          search.last = search.last + 1
          search.open[search.last], search.by[search.last] = k, true
        end)
      end
    end
  end
  for _, step in ipairs(AROUND) do
    search.last = search.last + 1
    search.open[search.last], search.by[search.last] = key + step, key
  end
end

local function end_survey(all, patch)
  all.survey, patch.search = nil, nil
  local x1, y1, x2, y2
  for _, key in ipairs(patch.list) do
    local x, y = corner(key)
    x1, y1, x2, y2 = min(x1 or x, x), min(y1 or y, y), max(x2 or x, x), max(y2 or y, y)
  end
  if not x1 then return end
  patch.box = {x1, y1, x2 + CELL - 1, y2 + CELL - 1}
  for _, name in ipairs(ORES) do
    if patch.left[name] then
      patch.kinds[#patch.kinds + 1] = name
      patch.most[name] = patch.left[name]
    end
  end
  all.last = all.last + 1
  patch.id, patch.tank = all.last, nil
  all.patches[patch.id] = patch
end

local function survey(all)
  local patch = all.survey
  local search = patch.search
  if not patch.surface.valid or not (patch.hand or all.tanks.index[patch.tank]) then all.survey = nil return end
  local budget = patch.hand and HASTE or SURVEY
  while budget > 0 and search.first <= search.last and #patch.list < LARGEST do
    local i = search.first
    local key, by = search.open[i], search.by[i]
    search.open[i], search.by[i], search.first = nil, nil, i + 1
    if search.seen[key] == nil then budget = budget - 1 else budget = budget - 0.1 end
    survey_cell(patch, search, key, by)
  end
  if search.first > search.last or #patch.list >= LARGEST then end_survey(all, patch) end
end

-- The culture's spreading ------------------------------------------------------------------------

-- It takes its time over some tiles and is quick over others, so it comes out of the tank in arms and bays. Each tile it takes says when its neighbours are due: in 12 parts of
-- STEP on average, but it finds the quickest ways, so that a tile takes it 10 after all.
local SIDES = {{-1, -1, 1.41}, {0, -1, 1}, {1, -1, 1.41}, {-1, 0, 1}, {1, 0, 1}, {-1, 1, 1.41}, {0, 1, 1}, {1, 1, 1.41}}
local WEBS = {shape.WEBS.young, shape.WEBS.old}
local BITS = {[0] = 0}
for i = 1, 255 do BITS[i] = BITS[floor(i / 2)] + i % 2 end
local function bits(mask) return BITS[mask % 256] + BITS[floor(mask / 256)] end

local function bit_of(x, y) return key_of(x, y), lshift(1, y % CELL * CELL + x % CELL) end
local function ours(patch, x, y)
  local key, bit = bit_of(x, y)
  return band(patch.cells[key] or 0, bit) ~= 0
end
-- It keeps to the patch and a tile round it, which is enough to get over its gaps, and to the ground round the tank.
local function can_cover(patch, growth, x, y)
  if ours(patch, x, y) or max(math.abs(x - growth.x), math.abs(y - growth.y)) <= REACH - 1 then return true end
  for _, side in ipairs(SIDES) do if ours(patch, x + side[1], y + side[2]) then return true end end
  return false
end
local function due(growth, at, entry)
  local list = growth.open[at]
  if not list then
    list = {}
    growth.open[at] = list
  end
  list[#list + 1], growth.n = entry, growth.n + 1
end
local function tile_number(x, y) return (y + 2 ^ 20) * 2 ^ 21 + x + 2 ^ 20 end

-- Takes the webs of a culture away that is gone: at once, or for the next ticks to do.
local function clear_webs(surface, area) surface.destroy_decoratives{area = area, name = WEBS} end
local function wither(all, patch)
  local growth = patch.growth
  if not growth then return end
  patch.growth = nil
  if not patch.surface.valid then return end
  local list = {}
  for i, key in ipairs(patch.list) do list[i] = key end
  all.wither[#all.wither + 1] = {surface = patch.surface, x = growth.x, y = growth.y, list = list}
end
local function wither_on(all)
  local gone = all.wither[1]
  local n = #gone.list
  if not gone.surface.valid then
    table.remove(all.wither, 1)
  elseif n == 0 then
    clear_webs(gone.surface, {{gone.x - REACH, gone.y - REACH}, {gone.x + REACH + 1, gone.y + REACH + 1}})
    table.remove(all.wither, 1)
  else
    local i = math.random(n)
    local x, y = corner(gone.list[i])
    gone.list[i] = gone.list[n]
    gone.list[n] = nil
    clear_webs(gone.surface, {{x - 1, y - 1}, {x + CELL + 1, y + CELL + 1}})
  end
end

local function begin_growth(all, patch, entity)
  local b, at = patch.box, entity.position
  for i = #all.wither, 1, -1 do if all.wither[i].surface == patch.surface then -- not that they take the new ones away
    local gone = all.wither[i]
    if gone.x >= b[1] - REACH - 1 and gone.x <= b[3] + REACH + 1 and gone.y >= b[2] - REACH - 1 and gone.y <= b[4] + REACH + 1 then table.remove(all.wither, i) end
  end end
  clear_webs(patch.surface, {{b[1] - REACH, b[2] - REACH}, {b[3] + 1 + REACH, b[4] + 1 + REACH}})
  local growth = {x = floor(at.x), y = floor(at.y), clock = 0, at = 0, open = {}, n = 0, made = {}, tiles = 0, all = 0}
  for _, mask in pairs(patch.cells) do growth.all = growth.all + bits(mask) end
  due(growth, 0, tile_number(growth.x, growth.y))
  patch.growth = growth
  all.growing[#all.growing + 1] = patch
end

-- Some of the patch was out of its reach: it goes on from a tile there, as if the wind had carried it.
local function leap(patch, growth)
  for _, key in ipairs(patch.list) do
    local left = band(patch.cells[key], FULL - (growth.made[key] or 0))
    if left ~= 0 then
      local i, x, y = 0, corner(key)
      while band(left, lshift(1, i)) == 0 do i = i + 1 end
      due(growth, growth.at, tile_number(x + i % CELL, y + floor(i / CELL)))
      return true
    end
  end
end

local function spread(patch)
  local growth, budget, webs = patch.growth, SPREAD, {}
  while budget > 0 and growth.at <= growth.clock do
    local list = growth.open[growth.at]
    local entry = list and list[#list]
    if not entry then
      growth.open[growth.at], budget = nil, budget - 0.05
      if growth.n > 0 then
        growth.at = growth.at + 1
      elseif not leap(patch, growth) then
        growth.whole, growth.open, growth.made = true, nil, nil
        break
      end
    else
      list[#list], growth.n = nil, growth.n - 1
      local number = math.abs(entry)
      local x, y = number % 2 ^ 21 - 2 ^ 20, floor(number / 2 ^ 21) - 2 ^ 20
      if entry < 0 then
        webs[#webs + 1], budget = {name = WEBS[2], position = {x, y}, amount = 1}, budget - 1
      else
        local key, bit = bit_of(x, y)
        local made = growth.made[key] or 0
        if band(made, bit) == 0 then
          budget = budget - 1
          growth.made[key] = made + bit
          if band(patch.cells[key] or 0, bit) ~= 0 then
            growth.tiles = growth.tiles + 1
            if math.random() < 0.1 then due(growth, growth.at + math.random(2, 5) * STEP, -entry) end
          end
          if (x + y) % 2 == 0 then webs[#webs + 1] = {name = WEBS[1], position = {x, y}, amount = 1} end
          for _, side in ipairs(SIDES) do
            local u, v = x + side[1], y + side[2]
            local next_key, next_bit = bit_of(u, v)
            if band(growth.made[next_key] or 0, next_bit) == 0 and can_cover(patch, growth, u, v) then
              due(growth, growth.at + max(1, floor(side[3] * math.random(6, 19))), tile_number(u, v))
            end
          end
        end
      end
    end
  end
  if webs[1] then patch.surface.create_decoratives{check_collision = false, decoratives = webs} end
end

-- One patch a tick, however many tanks there are: a new one in a large base is as quick as the first.
local function spread_next(all)
  local list = all.growing
  local at = game.tick % #list + 1
  local patch = list[at]
  if patch.growth and not patch.growth.whole and patch.surface.valid then
    spread(patch)
  else
    list[at] = list[#list]
    list[#list] = nil
  end
end

-- How much of the patch's ground under a drill is covered, in twentieths of it.
local function covered(patch, area)
  local growth = patch.growth
  if not growth then return 0 elseif growth.whole then return 1 end
  local all, made = 0, 0
  cells_in(area, function(key, mask)
    local there = band(patch.cells[key] or 0, mask)
    if there ~= 0 then all, made = all + bits(there), made + bits(band(there, growth.made[key] or 0)) end
  end)
  return all > 0 and floor(20 * made / all + 0.5) / 20 or 0
end
-- Whether all of a cell is, so that its ore can go elsewhere.
local function cell_covered(patch, key)
  local growth = patch.growth
  return growth and (growth.whole or band(patch.cells[key], FULL - (growth.made[key] or 0)) == 0)
end

-- The drills of a patch --------------------------------------------------------------------------

-- How much faster a drill digs through us. Other mods may use the same lever, so ours is added and taken off again.
local function boost(record, to)
  if record.boost == to then return end
  local entity = record.entity
  if entity.valid then
    local effect = entity.local_effect or {}
    local speed = (effect.speed or 0) - record.boost + to
    effect.speed = math.abs(speed) > 1e-4 and speed or nil
    entity.local_effect = effect
  end
  record.boost = to
end

-- What a player has chosen for a drill: a set of ores it may dig, or one it may not. Nil if nothing was chosen.
local function chosen(entity)
  local set
  for i = 1, entity.filter_slot_count do
    local filter = entity.get_filter(i)
    local name = filter and (type(filter) == "string" and filter or filter.name)
    if name then
      set = set or {}
      set[type(name) == "string" and name or name.name] = true
    end
  end
  return set, set and entity.mining_drill_filter_mode == "blacklist"
end

-- The ores a drill gets: what it digs, or, if there is nothing under it any more, what was there. Only one then, or a belt that was pure wouldn't be.
local function kinds_for(patch, entity, area, had)
  local digs, kinds = DIGS[entity.name], {}
  local set, without = chosen(entity)
  if set and not without then
    for _, name in ipairs(patch.kinds) do if digs[name] and set[name] then kinds[#kinds + 1] = name end end
    return kinds
  end
  if had and had[1] and not set then return had end
  local box = as_box(area)
  for _, name in ipairs(patch.kinds) do
    if digs[name] and not (set and set[name]) and patch.surface.count_entities_filtered{area = box, name = name, limit = 1} > 0 then kinds[#kinds + 1] = name end
  end
  if kinds[1] or patch.surface.count_entities_filtered{area = box, name = ORES, limit = 1} > 0 then return kinds end
  local best, most = nil, 0
  for _, name in ipairs(patch.kinds) do
    if digs[name] and not (set and set[name]) then
      local there = 0
      cells_in(area, function(key) if patch.ore[name][key] then there = there + 1 end end)
      if there > most then best, most = name, there end
    end
  end
  return {best}
end

-- How much ore a drill should have under it, so that it lasts until well after the next look.
local function want_of(entity, kinds)
  local prototype, quick = entity.prototype, 60
  for _, name in pairs(kinds) do quick = min(quick, SOLID[name].time) end
  local pace = prototype.mining_speed * (1 + 0.3 * entity.quality.level) * (1 + max(0, entity.speed_bonus)) / quick
  return max(STOCK, math.ceil(pace * SECONDS))
end

local function forget_drill(all, record)
  local patch = record.patch and all.patches[record.patch]
  if patch and patch.drills[record.key] then
    patch.drills[record.key], patch.count_of_drills, patch.changed = nil, patch.count_of_drills - 1, true
  end
  boost(record, 0)
end

-- Drills that the tank doesn't know yet, for take_on.
local function find_drills(all, patch, force)
  local b, others, new = patch.box, {}, {}
  local area = {{b[1] - FARTHEST, b[2] - FARTHEST}, {b[3] + 1 + FARTHEST, b[4] + 1 + FARTHEST}}
  for _, entity in ipairs(patch.surface.find_entities_filtered{area = area, name = DRILLS, force = force}) do
    local unit = entity.unit_number
    if patch.others[unit] then others[unit] = true elseif not all.drills.index[unit] then new[#new + 1] = entity end
  end
  patch.others, patch.new = others, new[1] and new or nil
end

-- A few of them at a time: does it stand on ground of the patch, and what does it dig?
local function take_on(all, patch)
  local new = patch.new
  for _ = 1, NEW do
    local entity = table.remove(new)
    if not entity then
      patch.new = nil
      return
    end
    if entity.valid and not all.drills.index[entity.unit_number] then
      local unit, dug = entity.unit_number, dug_by(entity)
      local ours = cells_in(dug, function(key, mask) return band(patch.cells[key] or 0, mask) ~= 0 end)
      local kinds = ours and kinds_for(patch, entity, dug)
      -- On ground of ours, but it may stand on ore of another patch: that one is none of this tank's business.
      if kinds and (kinds[1] or patch.surface.count_entities_filtered{area = as_box(dug), name = ORES, limit = 1} == 0) then
        local record = {entity = entity, patch = patch.id, area = dug, kinds = kinds, want = want_of(entity, kinds), boost = 0}
        queue.add(all.drills, unit, record)
        patch.drills[unit], patch.count_of_drills, patch.changed = record, patch.count_of_drills + 1, true
        boost(record, patch.boost > 0 and patch.boost * covered(patch, dug) or 0)
      else
        patch.others[unit] = true
      end
    end
  end
end

-- How much faster the drills are to dig from now on: 0 if the tank doesn't tend its patch. Each one hears of it when it is looked at next.
local function feed(patch, by) patch.boost, patch.fed = by, by > 0 end

-- The tank is gone, or tends another patch now. So are its drills then, when they are looked at next.
local function leave(all, patch)
  feed(patch, 0)
  wither(all, patch)
  for _, record in pairs(patch.drills) do record.patch = nil end
  patch.drills, patch.count_of_drills, patch.others, patch.new, patch.tank = {}, 0, {}, nil, nil
  patch.far, patch.near, patch.sort, patch.count, patch.changed = {}, {}, nil, nil, true
  if patch.over then all.patches[patch.id] = nil end
end

-- Carrying ---------------------------------------------------------------------------------------

-- Takes up to `want` of an ore from where no drill reaches it, the farthest first. If there is none, half of what lies on a tile under another drill. A drill that has nothing
-- at all (`dry`) gets whatever there is.
local function take(patch, name, want, record, dry)
  local surface, got = patch.surface, 0
  local far = patch.far[name]
  local tries = TRIES
  while far and got < want and tries > 0 and far.n > 0 do
    tries = tries - 1
    local key, emptied = far[far.n], true
    for _, ore in ipairs(surface.find_entities_filtered{area = area_of(key), name = name}) do
      if not within(record.area, ore.position) then
        local amount = ore.amount
        local part = min(want - got, amount)
        got = got + part
        if part == amount then ore.destroy() else ore.amount, emptied = amount - part, false end
        if got >= want then emptied = false break end
      end
    end
    if emptied then far[far.n], far.n = nil, far.n - 1 end
  end
  local near = patch.near[name]
  if got == 0 and near then
    for _ = 1, min(TRIES, near.n) do
      near.at = near.at % near.n + 1
      local best, most = nil, dry and 0 or 2 * CRUMB
      for _, ore in ipairs(surface.find_entities_filtered{area = area_of(near[near.at]), name = name}) do
        if ore.amount > most and not within(record.area, ore.position) then best, most = ore, ore.amount end
      end
      if best then
        got = most <= CRUMB and most or min(want, floor(most / 2))
        if got == most then best.destroy() else best.amount = most - got end
        break
      end
    end
  end
  return got
end

-- A tile under a drill where ore can be put: one of the patch's own, with nothing on it.
local function free_tile(patch, area)
  local mx, my = floor((area[1] + area[3]) / 2), floor((area[2] + area[4]) / 2)
  local best, least
  cells_in(area, function(key, mask)
    local ours = band(patch.cells[key] or 0, mask)
    if ours == 0 then return end
    local x0, y0 = corner(key)
    for i = 0, CELL * CELL - 1 do
      if band(ours, lshift(1, i)) ~= 0 then
        local x, y = x0 + i % CELL, y0 + floor(i / CELL)
        local far = (x - mx) ^ 2 + (y - my) ^ 2
        if (not least or far < least) and patch.surface.count_entities_filtered{position = {x + 0.5, y + 0.5}, type = "resource", limit = 1} == 0 then
          best, least = {x + 0.5, y + 0.5}, far
        end
      end
    end
  end)
  return best
end

local function look_at_drill(record, all)
  local entity = record.entity
  local patch = record.patch and all.patches[record.patch]
  if not entity.valid or not patch then
    forget_drill(all, record)
    return false
  end
  local share = patch.boost > 0 and covered(patch, record.area) or 0
  boost(record, patch.boost * share)
  if share == 0 or not patch.fed or patch.over then return end
  local surface, box, want = patch.surface, as_box(record.area), record.want
  local sum, first = 0, nil
  if record.kinds[1] then
    for limit = 1, 2 do -- a few tiles nearly always hold enough. If not, all of them are asked
      local ores = surface.find_entities_filtered{area = box, name = record.kinds, limit = limit == 1 and TRIES or nil}
      sum, first = 0, ores[1]
      for _, ore in ipairs(ores) do
        sum = sum + ore.amount
        if sum >= want then break end
      end
      if sum >= want or #ores < TRIES then break end
    end
  end
  local idle = entity.status == defines.entity_status.no_minable_resources
  if sum >= want and not idle then return end

  -- It runs low, or finds nothing to dig. By now somebody may have told it what it may dig.
  local had = record.kinds
  record.kinds = kinds_for(patch, entity, record.area, had)
  if sum >= want then
    if table.concat(had, " ") == table.concat(record.kinds, " ") then return entity.update_connections() end -- it sleeps on ore that came after it
    sum, first = 0, nil
  end
  record.want = want_of(entity, record.kinds)
  local n, tick = #record.kinds, game.tick
  for i = 1, n do
    local name = record.kinds[(floor(tick / CYCLE) + i) % n + 1] -- in turn, if it digs several
    if not patch.done[name] and tick >= (patch.rest[name] or 0) and patch.ore[name] then
      local got = take(patch, name, want, record, sum == 0)
      if got > 0 then
        local onto = first and first.valid and first.name == name and first or surface.find_entities_filtered{area = box, name = name, limit = 1}[1]
        if onto then
          onto.amount = onto.amount + got
          if idle then entity.update_connections() end
        else
          local at = free_tile(patch, record.area) or entity.position
          surface.create_entity{name = name, position = at, amount = got, enable_tree_removal = false, enable_cliff_removal = false}
          entity.update_connections()
        end
        if patch.count then patch.count.moved = true end
        return
      end
      patch.rest[name], patch.hurry = tick + LOOK, true -- nothing to be had: is it all gone?
    end
  end
end

-- Counting and sorting ---------------------------------------------------------------------------

local give_level

local function count(all, patch)
  local round = patch.count
  if not round then
    round = {at = 0, sums = {}, moved = false}
    patch.count = round
  end
  for _ = 1, patch.hurry and TRIES or 1 do
    round.at = round.at + 1
    local key = patch.list[round.at]
    if not key then break end
    local found = {}
    for _, ore in ipairs(patch.surface.find_entities_filtered{area = area_of(key), name = patch.kinds}) do
      local name = ore.name
      found[name] = (found[name] or 0) + ore.amount
    end
    for _, name in ipairs(patch.kinds) do
      local amount, before = found[name], patch.ore[name]
      if amount then
        before[key], round.sums[name] = amount, (round.sums[name] or 0) + amount
      elseif before[key] then
        before[key] = 0 -- there was some once
      end
    end
  end
  if patch.list[round.at + 1] then return end
  -- Once round. Ore that was carried meanwhile may have slipped through, so "none" only counts if none was.
  patch.count, patch.hurry, patch.changed = nil, nil, true
  local over = true
  for _, name in ipairs(patch.kinds) do
    local sum = round.sums[name] or 0
    patch.left[name], patch.most[name] = sum, max(patch.most[name], sum)
    if sum > 0 then
      patch.done[name], over = nil, false
    elseif round.moved then
      over = false
    elseif not patch.done[name] then
      patch.done[name] = true
      give_level(all, patch, name)
    end
  end
  patch.over = over or nil
end

-- Puts the cells in order for each ore that a drill digs: by their way to the nearest of those drills. What lies under them wholly is left to them.
local function sort(patch)
  local work = patch.sort
  if not work then
    work = {kind = 1, units = {}, unit = 0, mask = {}, order = {}, far = {}, near = {}}
    for unit in pairs(patch.drills) do work.units[#work.units + 1] = unit end
    patch.sort, patch.changed = work, nil
  end
  local name = patch.kinds[work.kind]
  if not name then
    patch.far, patch.near, patch.sort = work.far, work.near, nil
    return
  end
  local mask, order = work.mask, work.order
  if work.unit < #work.units then -- first what the drills cover
    for _ = 1, SORT / 8 do
      work.unit = work.unit + 1
      local record = patch.drills[work.units[work.unit]]
      if record then
        for _, kind in pairs(record.kinds) do
          if kind == name then cells_in(record.area, function(key, tiles) if patch.cells[key] then mask[key] = bor(mask[key] or 0, tiles) end end) end
        end
      end
      if work.unit >= #work.units then break end
    end
    return
  end
  if not work.seen then
    work.seen, work.at, work.n = {}, 0, 0
    for key in pairs(mask) do
      work.n = work.n + 1
      order[work.n], work.seen[key] = key, true
    end
    return
  end
  for _ = 1, SORT do -- then outwards from there, step by step
    if work.at >= work.n then break end
    work.at = work.at + 1
    local key = order[work.at]
    for _, step in ipairs(AROUND) do
      local next_one = key + step
      if patch.cells[next_one] and not work.seen[next_one] then
        work.n = work.n + 1
        order[work.n], work.seen[next_one] = next_one, true
      end
    end
  end
  if work.at < work.n then return end
  local ore, far, near = patch.ore[name], {n = 0}, {n = 0, at = 0}
  for i = 1, work.n do
    local key = order[i]
    if (ore[key] or 0) > 0 and cell_covered(patch, key) then
      local list = mask[key] == FULL and near or far
      list.n = list.n + 1
      list[list.n] = key
    end
  end
  work.far[name], work.near[name] = far, near
  work.kind, work.unit, work.mask, work.order, work.seen = work.kind + 1, 0, {}, {}, nil
end

-- The tanks --------------------------------------------------------------------------------------

local function say(tank, key, diode, label)
  if tank.said == key then return end
  tank.said = key
  tank.entity.custom_status = label and {diode = defines.entity_status_diode[diode], label = label} or nil
end

-- The known patch a cell belongs to. `alive`: not one that was emptied, as new ore there (the map editor, other mods) is a new patch.
local function patch_at(all, surface, force, key, alive)
  for _, patch in pairs(all.patches) do
    if patch.cells[key] and patch.force == force and patch.surface == surface and not (alive and patch.over) then return patch end
  end
end

-- Whether a tank stands for a patch already, other than the one with this unit number.
local function tended(all, patch, unit)
  local at = patch.tank and patch.tank ~= unit and all.tanks.index[patch.tank]
  return at and all.tanks.list[at].entity.valid or false
end

-- The ore nearest to a place, as its cell's key, and the patch that is known there. One of a patch that another tank tends counts only if there is no other: between two
-- patches a tank takes the free one. Nil if there is none within a tank's reach.
local function nearest_ore(all, surface, force, at, unit)
  local best, least, patches = nil, nil, {}
  for _, ore in ipairs(surface.find_entities_filtered{area = {{at.x - REACH, at.y - REACH}, {at.x + REACH, at.y + REACH}}, name = ORES}) do
    local p = ore.position
    local key = key_of(p.x, p.y)
    if patches[key] == nil then
      local patch = patch_at(all, surface, force, key, true)
      patches[key] = {patch = patch, far = patch and tended(all, patch, unit) and 10000 or 0}
    end
    local far = (p.x - at.x) ^ 2 + (p.y - at.y) ^ 2 + patches[key].far
    if not least or far < least then best, least = key, far end
  end
  if best then return best, patches[best].patch end
end

-- The patch for a tank: a known one, or it is looked for. Without ore, the ground of a known patch will do.
local function find_patch(all, tank)
  local entity = tank.entity
  local at, surface, force = entity.position, entity.surface, entity.force_index
  for id, patch in pairs(all.patches) do if not patch.surface.valid then all.patches[id] = nil end end
  local best, patch = nearest_ore(all, surface, force, at, tank.key)
  if patch then return patch end
  if best then
    if not all.survey then begin_survey(all, surface, force, best, tank.key) end
    return nil, true
  end
  cells_in({floor(at.x - REACH), floor(at.y - REACH), math.ceil(at.x + REACH) - 1, math.ceil(at.y + REACH) - 1}, function(key)
    patch = patch_at(all, surface, force, key)
    return patch
  end)
  return patch
end

local function culture_in(entity)
  local stack = entity.get_module_inventory()[1]
  if stack.valid_for_read and stack.name == CULTURE then return stack end
end

-- Whether what spoiled has filled both its places, that for food and that for leavings. The game itself goes on calling such a tank "working", although it burns nothing.
local function clogged(entity)
  if entity.burner.remaining_burning_fuel > 1e5 then return false end -- a second of food
  local stack = entity.get_fuel_inventory()[1]
  return stack.valid_for_read and not FOOD[stack.name]
end

local function copy_of(list)
  local copy = {}
  for k, v in pairs(list) do copy[k] = v end
  return copy
end

local function speed_of(quality) return shape.SPEED * (1 + shape.BETTER * prototypes.quality[quality].level) end

-- An ore is gone from a patch. A culture that was there for half of it gets a level better.
function give_level(all, patch, name)
  local at = all.tanks.index[patch.tank]
  local tank = at and all.tanks.list[at]
  if not (tank and tank.entity.valid) then return end
  local entity = tank.entity
  local culture = culture_in(entity)
  if not culture then return end
  local better = culture.quality.next
  local since = tank.since and tank.since[name] or 0
  if not better or patch.most[name] < shape.LEAST or since < patch.most[name] / 2 then
    entity.force.print({"solarpunk.culture-patch-empty", entity.gps_tag, name})
    return
  end
  culture.set_stack{name = CULTURE, quality = better.name}
  tank.quality = better.name
  entity.force.print({"solarpunk.culture-better", entity.gps_tag, name, better.name})
end

local function look_at_tank(tank, all)
  local entity = tank.entity
  local patch = tank.patch and all.patches[tank.patch]
  if not entity.valid then
    if patch and patch.tank == tank.key then leave(all, patch) end
    return false
  end
  local tick = game.tick
  if patch and not patch.surface.valid then patch, tank.patch = nil, nil end

  if not patch or patch.over and tick >= tank.again then
    local found, looking = nil, all.survey and all.survey.tank == tank.key
    if not looking and tick >= tank.again then
      found, looking = find_patch(all, tank)
      if not looking then tank.again = tick + AGAIN end
    end
    if found and found ~= patch or looking and patch then
      if patch and patch.tank == tank.key then leave(all, patch) end
      patch, tank.patch, tank.since = found, found and found.id, nil
      tank.again = 0
    end
    if not patch then
      entity.disabled_by_script = true
      if looking then return say(tank, "looking", "yellow", {"solarpunk.culture-looking"}) end
      return say(tank, "no ore", "red", {"solarpunk.culture-no-ore"})
    end
  end

  if patch.tank ~= tank.key then
    local other = patch.tank and all.tanks.index[patch.tank]
    if other and all.tanks.list[other].entity.valid then
      entity.disabled_by_script, tank.since = true, nil
      return say(tank, "other", "yellow", {"solarpunk.culture-other"})
    end
    patch.tank, patch.hand, tank.again = tank.key, nil, 0
  end
  if patch.over then
    feed(patch, 0)
    wither(all, patch)
    entity.disabled_by_script = true
    return say(tank, "over", "yellow", {"solarpunk.culture-over"})
  end
  if tick >= tank.again then
    find_drills(all, patch, entity.force)
    tank.again = tick + SCAN
  end

  local culture = culture_in(entity)
  local quality = culture and culture.quality.name
  if tank.quality ~= quality or not tank.since then tank.quality, tank.since = quality, quality and copy_of(patch.left) end
  if not culture then
    feed(patch, 0)
    entity.disabled_by_script = true
    return say(tank, "no culture", "red", {"solarpunk.culture-none"})
  end
  if not patch.growth then begin_growth(all, patch, entity) end
  local growth = patch.growth
  if patch.count_of_drills == 0 and growth.whole then -- until then it gets the ground ready
    feed(patch, 0)
    entity.disabled_by_script = true
    if patch.new then return say(tank, "looking", "yellow", {"solarpunk.culture-looking"}) end
    return say(tank, "no drills", "yellow", {"solarpunk.culture-no-drills"})
  end
  if clogged(entity) then
    feed(patch, 0)
    entity.disabled_by_script = true
    return say(tank, "clogged", "red", {"solarpunk.culture-clogged"})
  end
  entity.disabled_by_script = false
  if entity.frozen or RESTS[entity.status] then
    -- Hungry, frozen or switched off by a circuit: the game itself says so.
    feed(patch, 0)
    return say(tank, "", nil, nil)
  end
  feed(patch, speed_of(quality))
  if not growth.whole then growth.clock = growth.clock + STEP * LOOK / 60 / shape.TILE * entity.crafting_speed * (1 + shape.BETTER * prototypes.quality[quality].level) end
  local left, most = 0, 0
  for _, name in ipairs(patch.kinds) do left, most = left + patch.left[name], most + patch.most[name] end
  local share = math.ceil(100 * left / most)
  if not growth.whole then
    local grown = floor(100 * growth.tiles / growth.all)
    return say(tank, patch.count_of_drills .. " " .. share .. " " .. grown, "green", {"solarpunk.culture-growing", grown, patch.count_of_drills, share})
  end
  say(tank, patch.count_of_drills .. " " .. share, "green", {"solarpunk.culture-at-work", patch.count_of_drills, share})
end

-- Events -----------------------------------------------------------------------------------------

local lib = {}

-- Every tick, and only a little of each.
lib.on_nth_tick = own_turn.add(1, 0, function(event)
  local all = storage.culture
  local tanks, drills, tick = all.tanks, all.drills, event.tick
  local n = #tanks.list
  if drills.list[1] then queue.step(drills, queue.part(drills, tick, CYCLE), look_at_drill, all) end -- also once the last tank is gone: they get slow again
  if all.survey then survey(all) end
  if all.wither[1] then wither_on(all) end
  if n == 0 then return end
  if all.growing[1] then spread_next(all) end
  queue.step(tanks, queue.part(tanks, tick, LOOK), look_at_tank, all)
  all.turn = all.turn % n + 1
  local tank = tanks.list[all.turn]
  local patch = tank and tank.patch and all.patches[tank.patch]
  if not patch or patch.tank ~= tank.key or patch.over or not patch.surface.valid then return end
  if patch.new then take_on(all, patch) elseif patch.sort or patch.changed then sort(patch) else count(all, patch) end
end)

local function add(entity, kept)
  local all = storage.culture
  local tank = {entity = entity, again = 0}
  if kept then
    tank.patch, tank.quality, tank.since = kept.patch, kept.quality, kept.since
    local patch = all.patches[kept.patch]
    if patch and patch.tank == kept.key then patch.tank = entity.unit_number end
  end
  if not kept then
    entity.disabled_by_script = true -- or it would eat before it knows whether there is anything to do
    -- If its patch was found while it was in somebody's hand, it takes it at once: the next one they set down must not go there.
    local key, patch = nearest_ore(all, entity.surface, entity.force_index, entity.position)
    if key and patch and not tended(all, patch) then tank.patch, patch.tank, patch.hand = patch.id, entity.unit_number, nil end
  end
  queue.add(all.tanks, entity.unit_number, tank)
end

upgrade.remember(NAME, function(entity)
  local tanks = storage.culture.tanks
  local at = tanks.index[entity.unit_number]
  local tank = at and tanks.list[at]
  return tank and {key = tank.key, patch = tank.patch, quality = tank.quality, since = tank.since}
end)

lib.events = built.events({NAME}, function(entity) add(entity, upgrade.taken(entity)) end)

-- Another mod moved it: a tank looks for its patch again, and a drill is found again by the tank it now belongs to.
lib.events[defines.events.script_raised_teleported] = function(event)
  local all, entity = storage.culture, event.entity
  if not entity.valid or not entity.unit_number then return end
  local unit = entity.unit_number
  if entity.name == NAME and all.tanks.index[unit] then
    local tank = all.tanks.list[all.tanks.index[unit]]
    local patch = tank.patch and all.patches[tank.patch]
    if patch and patch.tank == unit then leave(all, patch) end
    tank.patch, tank.since, tank.again = nil, nil, 0
  elseif all.drills.index[unit] then
    forget_drill(all, all.drills.list[all.drills.index[unit]])
    queue.drop(all.drills, unit)
  end
end

-- For scripts/culture-tank-placing.lua.
lib.ORES, lib.CELL = ORES, CELL
lib.corner, lib.key_of = corner, key_of
-- `unit`: of a tank that doesn't count.
function lib.nearest_ore(surface, force, at, unit) return nearest_ore(storage.culture, surface, force, at, unit) end
function lib.tended(patch, unit) return tended(storage.culture, patch, unit) end
function lib.known(patch) return storage.culture.patches[patch.id] == patch end
function lib.patch_at(surface, force, key) return patch_at(storage.culture, surface, force, key, true) end
function lib.patch_of(tank)
  local all = storage.culture
  local at = all.tanks.index[tank.unit_number]
  return at and all.patches[all.tanks.list[at].patch]
end
-- Looks for a patch for somebody with a tank in the hand, unless another is being looked for.
function lib.look_for(surface, force, key, player)
  if not storage.culture.survey then begin_survey(storage.culture, surface, force, key, nil, player) end
end
-- Nobody needs it any more, if no tank tends it.
function lib.forget(player)
  local all = storage.culture
  if all.survey and all.survey.hand == player then all.survey = nil end
  for id, patch in pairs(all.patches) do if patch.hand == player then all.patches[id] = nil end end
end

function lib.on_init() storage.culture = new_storage() end

-- Ores may have gone with their mod.
function lib.on_configuration_changed()
  local all = storage.culture
  if not all then
    storage.culture = new_storage()
    return
  end
  all.survey = nil
  for id, patch in pairs(all.patches) do
    local kinds = {}
    for _, name in ipairs(patch.kinds) do if SOLID[name] then kinds[#kinds + 1] = name end end
    if not patch.surface.valid or not kinds[1] then
      leave(all, patch)
      all.patches[id] = nil
    elseif #kinds < #patch.kinds then
      patch.kinds, patch.count, patch.sort, patch.changed = kinds, nil, nil, true
      for _, record in pairs(patch.drills) do record.kinds = kinds_for(patch, record.entity, record.area) end
    end
  end
end

return lib
