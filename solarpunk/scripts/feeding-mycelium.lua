-- The feeding mycelium: a mound of fungus takes nutrients, and its threads creep over the ground to the biochambers within reach and feed them. Without
-- nutrients it makes some of its spoilage, as many as the game's own recipe does and just as old, for the few machines nearest to it.
--
-- It feeds whatever burns nutrients. Food keeps its age on the way, and only machines that run low get some, so that little lies about to rot. The nearest
-- come first. A tenth of what it hands on it eats itself.
--
-- Each mound is looked at every four seconds and then sees to all of its machines. The threads are decoratives, which cost nothing once they lie there.
local built = require("scripts.built")
local queue = require("scripts.queue")
local shape = require("prototypes.compat.feeding-mycelium-shape")
local upgrade = require("scripts.upgrade")

local NAME, FOOD, ROT, REACH = shape.NAME, shape.FOOD, shape.ROT, shape.REACH
local CYCLE = 240 -- ticks from one look at a mound to the next
local TURNS = {[15] = 0, [25] = 1} -- of every 30 ticks, see scripts/own-turn.lua
local STEPS = CYCLE / 15 -- turns in a cycle
local FOOD_VALUE = prototypes.item[FOOD].fuel_value
local MADE_FULL = 6 -- how many looks the food in a full machine lasts. It gets more when half of that is left
local STOCK = 6 -- how many looks its own store lasts. A full slot would be old before a few machines had eaten it
local LEAST = 4 -- but it keeps so much, and TASTE more for each machine
local TASTE = 1
local BITE = 5 -- it eats its own share so much at a time
local MEND = 3 -- in every how many looks it looks at a piece of its threads
local AGAIN = 3600 -- ticks until it looks once more for a way to a machine that it can't get to

-- All that burns nutrients and stays where it is.
local FED = {}
for name, prototype in pairs(prototypes.entity) do
  local burner = prototype.burner_prototype
  if burner and burner.fuel_categories[FOOD] and prototype.is_building then FED[#FED + 1] = name end
end

-- Threads don't cross water, lava or empty space.
local BLOCKED = {"water_tile", "lava_tile", "empty_space"}
-- They rather go round what is large than under it, where nobody sees them.
local LARGE = {"assembling-machine", "furnace", "storage-tank", "container", "logistic-container", "roboport", "beacon", "agricultural-tower", "generator", "lab", "rocket-silo"}

-- The web ----------------------------------------------------------------------------------------

-- A tile, counted from the mound's middle, as one number.
local WIDTH = 64
local function key(x, y) return (y + 32) * WIDTH + x + 32 end
local function place(k) return k % WIDTH - 32, math.floor(k / WIDTH) - 32 end

local WAY = {} -- [step from a tile to the next] = {the way's name, whether the piece lies on the other tile}
for _, way in ipairs(shape.WAYS) do
  local step = way[3] * WIDTH + way[2]
  WAY[step], WAY[-step] = {way[1], false}, {way[1], true}
end
local NEXT = {} -- the eight tiles round a tile
for step in pairs(WAY) do NEXT[#NEXT + 1] = {step = step, far = (step % WIDTH == 0 or math.abs(step) == 1) and 8 or 11} end
table.sort(NEXT, function(a, b) return a.step < b.step end)

-- The piece of thread between a tile and the one it comes from: its name, thin or a cord, and the tile it lies on.
local function piece(web, k)
  local from = web.from[k]
  local way = WAY[k - from]
  local x, y = place(way[2] and k or from)
  return (web.load[k] >= shape.CORD and "solarpunk-mycelium-cord-" or "solarpunk-mycelium-thread-") .. way[1], x, y
end

local function lay(surface, at, web, k)
  local name, x, y = piece(web, k)
  surface.create_decoratives{decoratives = {{name = name, position = {at.x + x, at.y + y}, amount = 1}}}
end

local function lift(surface, at, web, k)
  local name, x, y = piece(web, k)
  surface.destroy_decoratives{name = name, position = {at.x + x, at.y + y}}
end

-- web = {from = {[a tile] = the one before it, seen from the mound}, load = {[a tile] = machines fed through it}, laid = the tiles in the order in which
-- they were laid}
local function new_web() return {from = {}, load = {}, laid = {}} end

local function copy_of(web)
  local copy = new_web()
  for part, list in pairs(copy) do for k, v in pairs(web[part]) do list[k] = v end end
  return copy
end

local function root(k) -- under the mound itself
  local x, y = place(k)
  return x >= -1 and x <= 0 and y >= -1 and y <= 0
end

-- The tiles under a machine, as seen from the mound.
local function under(at, entity)
  local box, tiles = entity.bounding_box, {}
  for y = math.floor(box.left_top.y), math.ceil(box.right_bottom.y) - 1 do
    for x = math.floor(box.left_top.x), math.ceil(box.right_bottom.x) - 1 do
      local dx, dy = x - at.x, y - at.y
      if math.abs(dx) < 32 and math.abs(dy) < 32 then tiles[#tiles + 1] = key(dx, dy) end
    end
  end
  return tiles
end

local function touched(web, tiles)
  for _, k in ipairs(tiles) do if web.from[k] then return k end end
end

-- The way from the web to a machine: the tile where it leaves the web, and the tiles from there on. Threads wander a little: some tiles are dearer than others, by
-- chance. The search goes out from the machine and stays between it and the mound, or goes everywhere if `wide`. Costs are whole numbers, and `open` has a list of
-- tiles for each.
local way_to
function way_to(surface, at, web, entity, wide)
  local from, price, cost, before, done, open = web.from, {}, {}, {}, {}, {}
  local x1, y1, x2, y2 = -REACH - 1, -REACH - 1, REACH, REACH -- the first and last tiles
  if not wide then
    local box = entity.bounding_box
    x1, x2 = math.max(x1, math.min(-3, math.floor(box.left_top.x - at.x) - 1)), math.min(x2, math.max(2, math.ceil(box.right_bottom.x - at.x)))
    y1, y2 = math.max(y1, math.min(-3, math.floor(box.left_top.y - at.y) - 1)), math.min(y2, math.max(2, math.ceil(box.right_bottom.y - at.y)))
  end
  local area = {{at.x + x1, at.y + y1}, {at.x + x2 + 1, at.y + y2 + 1}}
  for _, tile in ipairs(surface.find_tiles_filtered{area = area, collision_mask = BLOCKED}) do
    local position = tile.position
    done[key(position.x - at.x, position.y - at.y)] = true
  end
  for y = y1 - 1, y2 + 1 do done[key(x1 - 1, y)], done[key(x2 + 1, y)] = true, true end
  for x = x1 - 1, x2 + 1 do done[key(x, y1 - 1)], done[key(x, y2 + 1)] = true, true end
  for _, large in ipairs(surface.find_entities_filtered{type = LARGE, area = area}) do
    if large ~= entity then for _, k in ipairs(under(at, large)) do price[k] = 2 end end
  end
  open[0] = {}
  for _, k in ipairs(under(at, entity)) do
    local x, y = place(k)
    if x >= x1 and x <= x2 and y >= y1 and y <= y2 then cost[k], open[0][#open[0] + 1] = 0, k end
  end
  local last, now = 0, 0
  while now <= last do
    for _, k in ipairs(open[now] or {}) do
      if not done[k] then
        if from[k] or root(k) then
          local way, n = {}, before[k]
          while n do
            way[#way + 1] = n
            n = before[n]
          end
          return k, way
        end
        done[k] = true
        for _, one in ipairs(NEXT) do
          local n = k + one.step
          if not done[n] then
            local each = price[n]
            if not each or each == 2 then
              local grain = (at.x * 12.9898 + at.y * 78.233 + n * 37.719) % 1
              each = (each or 0) + 1 + 1.2 * grain + 1e-6
              price[n] = each
            end
            local c = now + math.floor(one.far * each)
            if not cost[n] or c < cost[n] then
              cost[n], before[n] = c, k
              local list = open[c]
              if list then list[#list + 1] = n else open[c] = {n} end
              if c > last then last = c end
            end
          end
        end
      end
    end
    now = now + 1
  end
  if not wide then return way_to(surface, at, web, entity, true) end
end

-- The mounds -------------------------------------------------------------------------------------

-- storage.mycelium = {mounds = a queue (scripts/queue.lua) by unit number, gone = webs that wither}. A mound:
--   {entity, food = its inventory, at = its middle, web, fed = its machines, the nearest first, waiting = those it has yet to get to, in the same order,
--    goal = the one its threads are on the way to, way = the tiles still to lay, tip = the last one laid, grown = how much of the next tile,
--    owed = food it has yet to eat, flow = food handed on in a look, of late, shut = true if it has enough, told = its status, and count = the number in it, surface, multiplier = that of its quality, looks = how many, handed = true if another mound has its web now}
--   A machine: {entity, fuel = its inventory, far, full = how much food it is given, use = how much it eats from one look to the next, fills = how often it was given some,
--   wait = looks until it can run low, again = when to look once more for a way}
local function all()
  storage.mycelium = storage.mycelium or {mounds = queue.new(), gone = {}}
  return storage.mycelium
end

local function insert_by_distance(list, one)
  local i = #list
  while i > 0 and list[i].far > one.far do i = i - 1 end
  table.insert(list, i + 1, one)
end

local function measure(one)
  local entity = one.entity
  one.use = CYCLE * entity.prototype.get_max_energy_usage(entity.quality) * (1 + entity.consumption_bonus) / FOOD_VALUE
  one.full = math.max(2, math.ceil(MADE_FULL * one.use - 0.01))
end

local function take_in(mound, entity)
  for _, list in ipairs{mound.fed, mound.waiting} do for _, one in ipairs(list) do if one.entity == entity then return end end end
  local position, at = entity.position, mound.at
  local one = {entity = entity, fuel = entity.get_fuel_inventory(), far = (position.x - at.x) ^ 2 + (position.y - at.y) ^ 2, wait = 0, fills = 1}
  measure(one)
  insert_by_distance(touched(mound.web, under(at, entity)) and mound.fed or mound.waiting, one)
end

local function square(at, reach) return {{at.x - reach, at.y - reach}, {at.x + reach, at.y + reach}} end

local function look_round(mound)
  if not FED[1] then return end
  local entity = mound.entity
  for _, machine in ipairs(entity.surface.find_entities_filtered{name = FED, force = entity.force, area = square(mound.at, REACH)}) do take_in(mound, machine) end
end

-- Its two places. The bar closes the second one to inserters as soon as there is enough in it.
local IN_ROT, IN_FOOD = 1, 2

local function set_filters(food)
  food.set_filter(IN_ROT, {name = ROT})
  food.set_filter(IN_FOOD, {name = FOOD})
end

-- web: what an older mound in its place had, or the one it is a copy of.
local function plant(entity, web)
  local position = entity.position
  local mound = {
    entity = entity, surface = entity.surface, food = entity.get_inventory(defines.inventory.chest), at = {x = math.floor(position.x + 0.5), y = math.floor(position.y + 0.5)},
    web = web or new_web(), fed = {}, waiting = {}, grown = 0, owed = 0, flow = 0, multiplier = entity.quality.default_multiplier, looks = 0,
  }
  set_filters(mound.food)
  queue.add(all().mounds, entity.unit_number, mound)
  script.register_on_object_destroyed(entity)
  look_round(mound)
end

local function mound_of(entity)
  local mounds = storage.mycelium and storage.mycelium.mounds
  local at = mounds and mounds.index[entity.unit_number]
  return at and mounds.list[at]
end

local function wither(mound)
  if mound.web.laid[1] then
    local gone = all().gone
    gone[#gone + 1] = {surface = mound.surface, at = mound.at, web = mound.web}
  end
end

local function forget_goal(mound) mound.goal, mound.way, mound.tip = nil, nil, nil end

local function take_from(list, one)
  for i = #list, 1, -1 do if list[i] == one then table.remove(list, i) end end
end

-- Its threads have reached the machine they were on the way to, at this tile. Its load goes up all the way back to the mound, and what now feeds many
-- becomes a cord.
local function reach(mound, surface, k)
  local web = mound.web
  while web.from[k] do
    if web.load[k] == shape.CORD - 1 then
      lift(surface, mound.at, web, k)
      web.load[k] = shape.CORD
      lay(surface, mound.at, web, k)
    else
      web.load[k] = web.load[k] + 1
    end
    k = web.from[k]
  end
  take_from(mound.waiting, mound.goal)
  insert_by_distance(mound.fed, mound.goal)
  forget_goal(mound)
end

-- One more tile of thread.
local function grow(mound, surface)
  local web, way = mound.web, mound.way
  local k = table.remove(way, 1)
  web.from[k], web.load[k] = mound.tip, 0
  web.laid[#web.laid + 1] = k
  mound.tip = k
  lay(surface, mound.at, web, k)
  if not way[1] then reach(mound, surface, k) end
end

local searched -- in this turn: one search for a way is enough

local function creep(mound, surface, multiplier)
  local waiting = mound.waiting
  if not waiting[1] then return end
  if mound.goal and not mound.goal.entity.valid then
    take_from(waiting, mound.goal)
    forget_goal(mound)
  end
  if not mound.goal then
    if searched then return end
    for i = #waiting, 1, -1 do if not waiting[i].entity.valid then table.remove(waiting, i) end end
    local tick, goal = game.tick, nil
    for _, one in ipairs(waiting) do
      if not one.again or one.again <= tick then goal = one break end
    end
    if not goal then return end
    searched = true
    local tip, way = way_to(surface, mound.at, mound.web, goal.entity)
    if not tip then -- behind water: the others first
      goal.again = tick + AGAIN
      return
    end
    mound.goal, mound.tip, mound.way = goal, tip, way
    if not way[1] then return reach(mound, surface, tip) end -- threads on their way to another lie under it already
  end
  mound.grown = mound.grown + CYCLE / 60 / shape.PACE * multiplier
  while mound.grown >= 1 and mound.goal do
    mound.grown = mound.grown - 1
    grow(mound, surface)
  end
end

-- A piece that was built over or shot away grows back: a look at one of them each time.
local function mend(mound, surface)
  local web = mound.web
  local count = #web.laid
  if count == 0 then return end
  mound.mend = (mound.mend or 0) % count + 1
  local name, x, y = piece(web, web.laid[mound.mend])
  local at = {mound.at.x + x, mound.at.y + y}
  if not surface.find_decoratives_filtered{name = name, position = at, limit = 1}[1] then
    surface.create_decoratives{decoratives = {{name = name, position = at, amount = 1}}}
  end
end

local function tell(mound, light, text, count)
  if text == mound.told and count == mound.count then return end
  mound.told, mound.count = text, count
  mound.entity.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk.mycelium-" .. text, count}}
end

local function count_flow(entity, name, quality, count)
  entity.force.get_item_production_statistics(entity.surface).on_flow({name = name, quality = quality}, count)
end

-- What rotted in the place of the food goes to the spoilage, and what has no room there is eaten.
local function clear_rot(mound, stack, reserve)
  local count, quality = stack.count, stack.quality.name
  local kept = 0
  if not reserve.valid_for_read then
    kept = count
    reserve.set_stack{name = stack.name, count = count, quality = quality}
  elseif reserve.name == stack.name and reserve.quality.name == quality then
    kept = math.min(count, prototypes.item[ROT].stack_size - reserve.count)
    reserve.count = reserve.count + kept
  end
  stack.clear()
  if kept < count then count_flow(mound.entity, ROT, quality, kept - count) end
end

-- Hands food to the first `most` machines, to those that run low, up to `has` in all and up to this share of what a full machine has. Returns how much, and forgets
-- machines that are gone.
local function feed(mound, has, most, quality, spoilt, share)
  local fed, given, i = mound.fed, 0, 1
  while i <= most do
    local one = fed[i]
    if not one then break end
    if one.wait > 0 then
      one.wait = one.wait - 1
      i = i + 1
    elseif one.fuel.valid then
      local count = one.fuel.get_item_count()
      if count < one.full / 2 then
        if given == has then break end
        if count < one.full / 2 - one.use - 1 or one.fills % 4 == 0 then measure(one) end -- eats faster than before, or by chance less
        one.fills = one.fills + 1
        local more = one.fuel.insert{name = FOOD, count = math.min(math.ceil(one.full * share) - count, has - given), quality = quality, spoil_percent = spoilt}
        count, given = count + more, given + more
      end
      one.wait = math.min(MADE_FULL / 2, math.floor((count - one.full / 2) / one.use)) - 1
      i = i + 1
    else
      table.remove(fed, i)
    end
  end
  return given
end

local PRICE = math.floor(shape.ROT_FOR_FOOD * (1 + shape.SHARE) + 0.5) -- spoilage for a piece of food, its own share included

local function visit(mound)
  local entity = mound.entity
  if not entity.valid then return false end
  local food = mound.food
  local stack, reserve = food[IN_FOOD], food[IN_ROT]
  if stack.valid_for_read and stack.name == ROT then clear_rot(mound, stack, reserve) end
  local has = stack.valid_for_read and stack.name == FOOD and stack.count or 0
  local rot = reserve.valid_for_read and reserve.name == ROT and reserve.count or 0
  local multiplier, surface = mound.multiplier, mound.surface

  if has > 0 then
    local quality = stack.quality.name
    local given = feed(mound, has, #mound.fed, quality, stack.spoil_percent, 1)
    mound.flow = mound.flow * 0.8 + given * 0.2
    if given > 0 then
      mound.owed = mound.owed + given * shape.SHARE
      local own = mound.owed >= BITE and math.min(math.floor(mound.owed), has - given) or 0
      if own > 0 then
        mound.owed = mound.owed - own
        count_flow(entity, FOOD, quality, -own)
      end
      if given + own < has then stack.count = has - given - own else stack.clear() end
    end
    if mound.fed[1] then tell(mound, "green", mound.waiting[1] and "feeding-growing" or "feeding", #mound.fed)
    else tell(mound, "green", mound.waiting[1] and "growing" or "alone") end
  else
    local few = math.floor(shape.FEW * multiplier + 0.5)
    local can = math.floor(rot / PRICE)
    if can > 0 then
      local quality = reserve.quality.name
      local given = feed(mound, can, few, quality, shape.ROT_SPOILT, 0.5) -- there is little, so that all of them get some
      if given > 0 then
        local used = given * PRICE
        if used < rot then reserve.count = rot - used else reserve.clear() end
        count_flow(entity, ROT, quality, -used)
        count_flow(entity, FOOD, quality, given)
      end
      if mound.fed[1] then tell(mound, "yellow", "spoilage", math.min(few, #mound.fed))
      else tell(mound, "yellow", mound.waiting[1] and "growing" or "alone") end
    else
      return tell(mound, "red", "hungry")
    end
  end
  creep(mound, surface, multiplier)
  mound.looks = mound.looks + 1
  if mound.looks % MEND == 0 then mend(mound, surface) end
end

local function look(mound)
  if visit(mound) == false then return false end
  local stack = mound.food[IN_FOOD]
  local shut = stack.valid_for_read and stack.count >= LEAST + TASTE * #mound.fed + STOCK * mound.flow
  if shut ~= mound.shut then
    mound.shut = shut
    mound.food.set_bar(shut and IN_FOOD or nil)
  end
end

-- A web without its mound goes from the tips inwards.
local function fade(gone)
  local one = gone[1]
  local laid = one.web.laid
  if one.surface.valid then
    for _ = 1, 2 do
      local k = table.remove(laid)
      if not k then break end
      lift(one.surface, one.at, one.web, k)
    end
    if laid[1] then return end
  end
  table.remove(gone, 1)
end

-- Events -----------------------------------------------------------------------------------------

upgrade.remember(NAME, function(entity)
  local mound = mound_of(entity)
  return mound and {mound = mound}
end)

local lib = {}

lib.events = built.events(NAME, function(entity, event)
  if mound_of(entity) then return end -- told of twice
  local old = upgrade.taken(entity)
  local web
  if old then
    web, old.mound.handed = old.mound.web, true
  elseif event.source and event.source.valid then
    local source = mound_of(event.source)
    web = source and copy_of(source.web)
  end
  plant(entity, web)
end)

if FED[1] then
  built.events(FED, function(entity)
    local mounds = storage.mycelium and storage.mycelium.mounds
    if not (mounds and mounds.list[1]) then return end
    local box, reach = entity.bounding_box, REACH
    local area = {{box.left_top.x - reach, box.left_top.y - reach}, {box.right_bottom.x + reach, box.right_bottom.y + reach}}
    for _, near in ipairs(entity.surface.find_entities_filtered{name = NAME, force = entity.force, area = area}) do
      local mound = mound_of(near)
      if mound then look_round(mound) end
    end
  end)
end

lib.events[defines.events.on_object_destroyed] = function(event)
  local mounds = storage.mycelium and storage.mycelium.mounds
  local at = mounds and event.type == defines.target_type.entity and mounds.index[event.useful_id]
  if not at then return end
  local mound = mounds.list[at]
  if mound.entity.valid then return end
  queue.drop(mounds, event.useful_id)
  if not mound.handed then wither(mound) end
end

-- Another mod moved one. A mound grows a new web, a machine waits for new threads.
lib.events[defines.events.script_raised_teleported] = function(event)
  local entity = event.entity
  local mounds = storage.mycelium and storage.mycelium.mounds
  if not (mounds and entity.valid) then return end
  if entity.name == NAME then
    local mound = mound_of(entity)
    if not mound then return end
    queue.drop(mounds, entity.unit_number)
    wither(mound)
    plant(entity)
    return
  end
  if not entity.get_fuel_inventory() then return end
  for _, mound in ipairs(mounds.list) do
    if mound.goal and mound.goal.entity == entity then forget_goal(mound) end
    for _, list in ipairs{mound.fed, mound.waiting} do
      for i = #list, 1, -1 do if list[i].entity == entity then table.remove(list, i) end end
    end
    if mound.entity.valid and mound.entity.surface == entity.surface then look_round(mound) end
  end
end

-- Players may change the filters in its window, and paste a chest's onto it.
local function filters_back(event)
  local entity = event.entity or event.destination
  if entity and entity.valid and entity.name == NAME then
    local food = entity.get_inventory(defines.inventory.chest)
    set_filters(food)
    local mound = mound_of(entity)
    if mound then mound.shut = nil end
  end
end
lib.events[defines.events.on_gui_closed] = filters_back
lib.events[defines.events.on_entity_settings_pasted] = filters_back

-- Mods may have brought or taken machines.
function lib.on_configuration_changed()
  for _, mound in ipairs(storage.mycelium and storage.mycelium.mounds.list or {}) do
    if mound.entity.valid then look_round(mound) end
  end
end

lib.on_nth_tick =
{
  [1] = function(event)
    local turn = TURNS[event.tick % 30]
    if not turn then return end
    local mycelium = storage.mycelium
    if not mycelium then return end
    if mycelium.gone[1] then fade(mycelium.gone) end
    local mounds = mycelium.mounds
    if not mounds.list[1] then return end
    searched = false
    queue.step(mounds, queue.part(mounds, math.floor(event.tick / 30) * 2 + turn, STEPS), look)
  end,
}

-- For tests: the numbers of a mound, and threads that grow faster.
lib.add_remote_interface = function()
  remote.add_interface("solarpunk-mycelium",
  {
    of = function(entity)
      local mound = mound_of(entity)
      if not mound then return end
      local cords = 0
      for _, k in ipairs(mound.web.laid) do if mound.web.load[k] >= shape.CORD then cords = cords + 1 end end
      return {fed = #mound.fed, waiting = #mound.waiting, threads = #mound.web.laid, cords = cords, told = mound.told, count = mound.count}
    end,
    hurry = function(tiles)
      for _, mound in ipairs(storage.mycelium and storage.mycelium.mounds.list or {}) do mound.grown = mound.grown + tiles end
    end,
    counts = function() return {mounds = storage.mycelium and #storage.mycelium.mounds.list or 0, gone = storage.mycelium and #storage.mycelium.gone or 0} end,
  })
end

return lib
