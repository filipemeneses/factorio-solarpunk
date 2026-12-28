-- The feeding mycelium: a mound of fungus takes nutrients, and its threads creep over the ground to the biochambers within reach and feed them. Without
-- nutrients it makes some of its spoilage, as many as the game's own recipe does and just as old, for the few machines nearest to it.
--
-- It feeds whatever burns nutrients. Food keeps its age on the way, and only machines that run low get some, so that little lies about to rot. The nearest
-- come first. A tenth of what it hands on it eats itself.
--
-- Each mound is looked at every four seconds and then sees to all of its machines. The threads are drawn sprites, which cost nothing once they lie there.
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
local TREE = "solarpunk-journey-tree" -- large too, but its kind is that of many small things

-- The web ----------------------------------------------------------------------------------------

-- A tile, counted from the mound's middle, as one number.
local WIDTH = 64
local key = shape.key
local function place(k) return k % WIDTH - 32, math.floor(k / WIDTH) - 32 end

local WAY = {} -- [step from a tile to the next] = the way's name
for _, way in ipairs(shape.WAYS) do WAY[way[3] * WIDTH + way[2]] = way[1] end
local NEXT = {} -- the eight tiles round a tile
for step in pairs(WAY) do NEXT[#NEXT + 1] = {step = step, far = (step % WIDTH == 0 or math.abs(step) == 1) and 8 or 11} end
table.sort(NEXT, function(a, b) return a.step < b.step end)

local function root(k) -- under the mound itself
  local x, y = place(k)
  return x >= -1 and x <= 0 and y >= -1 and y <= 0
end

-- The picture of the piece of thread between a tile and the one it comes from. It is a cord if it feeds many or comes out of the mound, and splays out where it
-- is growing.
local function picture(web, k)
  local kind = k == web.tip and "tip-" or (web.load[k] >= shape.CORD or root(web.from[k])) and "cord-" or "thread-"
  return "solarpunk-mycelium-" .. kind .. WAY[k - web.from[k]] .. "-" .. shape.picture(k)
end

-- They are drawn sprites, under all that is built: decoratives lie up to half a tile beside their place, by chance, so that threads made of them never met.
local function lay(surface, at, web, k)
  local x1, y1 = place(k)
  local x2, y2 = place(web.from[k])
  web.drawn[k] = rendering.draw_sprite{sprite = picture(web, k), surface = surface, target = {at.x + (x1 + x2 + 1) / 2, at.y + (y1 + y2 + 1) / 2}, render_layer = "ground-patch-higher2"}
end

-- web = {from = {[a tile] = the one before it, seen from the mound}, load = {[a tile] = machines fed through it}, laid = the tiles in the order in which
-- they were laid, tip = the one where it is growing, drawn = {[a tile] = its sprite}}
local function new_web() return {from = {}, load = {}, laid = {}, drawn = {}} end

local function copy_of(web) -- not yet drawn
  local copy = new_web()
  copy.tip = web.tip
  for part, list in pairs{from = copy.from, load = copy.load, laid = copy.laid} do for k, v in pairs(web[part]) do list[k] = v end end
  return copy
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

local FAR_OUT = 3 -- what it costs to join a thread, for each tile that lies between there and the mound. A tile of new thread costs 8 and more
local function depth_of(from, k)
  local depth = 0
  while from[k] do k, depth = from[k], depth + 1 end
  return depth
end

-- The way from the web to a machine: the tile where it leaves the web, and the tiles from there on. Threads wander a little: some tiles are dearer than others, by
-- chance. The search goes out from the machine and stays between it and the mound, or goes everywhere if `wide`. Costs are whole numbers, and `open` has a list of
-- tiles for each.
local way_to
function way_to(surface, at, web, entity, wide)
  local from, price, cost, before, done, open, joined = web.from, {}, {}, {}, {}, {}, {}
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
  for _, filter in ipairs({{type = LARGE, area = area}, {name = TREE, area = area}}) do
    for _, large in ipairs(surface.find_entities_filtered(filter)) do
      if large ~= entity then for _, k in ipairs(under(at, large)) do price[k] = 2 end end
    end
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
        if from[k] and not joined[k] then -- it may join a thread, but the farther out the dearer: else all of them would hang on the first one
          local c, list = now + FAR_OUT * depth_of(from, k), nil
          joined[k], list = true, open[c]
          if list then list[#list + 1] = k else open[c] = {k} end
          if c > last then last = c end
          goto next
        end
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
      ::next::
    end
    now = now + 1
  end
  if not wide then return way_to(surface, at, web, entity, true) end
end

-- The mounds -------------------------------------------------------------------------------------

-- storage.mycelium = {mounds = a queue (scripts/queue.lua) by unit number, gone = webs that wither}. A mound:
--   {entity, food = its inventory, at = its middle, web, fed = its machines, the nearest first, waiting = those it has yet to get to, in the same order,
--    goal = the one its threads are on the way to, way = the tiles still to lay, start = the tile to go on from, grown = how much of the next tile,
--    owed = food it has yet to eat, flow = food handed on in a look, of late, shut = true if it has enough, told = its status, count = the number in it, look = what is seen of it, art = what is drawn for that, roots = {[a tile] = the thick beginning of its thread, drawn over the compost}, surface, multiplier = that of its quality, handed = true if another mound has its web now}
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

-- Where a thread leaves the mound, it lies on the compost too, or one wouldn't see that it comes from there. Its place is in the picture: with an offset the
-- game would sort those in the north behind the mound.
local function take_root(mound, k)
  local web = mound.web
  if k == web.tip or not root(web.from[k]) then return end
  mound.roots[k] = rendering.draw_sprite{sprite = "solarpunk-mycelium-root-" .. WAY[k - web.from[k]] .. "-" .. k, surface = mound.surface, target = mound.entity, render_layer = "object"}
end

-- web: what an older mound in its place had, or the one it is a copy of.
local function plant(entity, web)
  local position = entity.position
  local mound = {
    entity = entity, surface = entity.surface, food = entity.get_inventory(defines.inventory.chest), at = {x = math.floor(position.x + 0.5), y = math.floor(position.y + 0.5)},
    web = web or new_web(), fed = {}, waiting = {}, grown = 0, owed = 0, flow = 0, roots = {}, multiplier = entity.quality.default_multiplier,
  }
  for _, k in ipairs(mound.web.laid) do
    if not mound.web.drawn[k] then lay(mound.surface, mound.at, mound.web, k) end
    take_root(mound, k)
  end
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
    gone[#gone + 1] = mound.web
  end
end

local function forget_goal(mound) mound.goal, mound.way, mound.start = nil, nil, nil end

local function take_from(list, one)
  for i = #list, 1, -1 do if list[i] == one then table.remove(list, i) end end
end

-- What changes the look of a piece.
local function change(web, k, part, value)
  if part == "tip" then web.tip = nil else web.load[k] = value end
  local piece = web.drawn[k]
  if piece and piece.valid then piece.sprite = picture(web, k) end
end

-- Its threads have reached the machine they were on the way to, at this tile. Its load goes up all the way back to the mound, and what now feeds many
-- becomes a cord.
local function reach(mound, k)
  local web = mound.web
  if k == web.tip then
    change(web, k, "tip")
    take_root(mound, k)
  end
  while web.from[k] do
    local load = web.load[k] + 1
    if load == shape.CORD then change(web, k, "load", load) else web.load[k] = load end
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
  local last = web.tip
  if last then
    change(web, last, "tip")
    take_root(mound, last)
  end
  web.from[k], web.load[k] = mound.start, 0
  web.laid[#web.laid + 1] = k
  web.tip, mound.start = k, k
  lay(surface, mound.at, web, k)
  if not way[1] then reach(mound, k) end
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
    local start, way = way_to(surface, mound.at, mound.web, goal.entity)
    if not start then -- behind water: the others first
      goal.again = tick + AGAIN
      return
    end
    mound.goal, mound.start, mound.way = goal, start, way
    if not way[1] then return reach(mound, start) end -- threads on their way to another lie under it already
  end
  mound.grown = mound.grown + CYCLE / 60 / shape.PACE * multiplier
  while mound.grown >= 1 and mound.goal do
    mound.grown = mound.grown - 1
    grow(mound, surface)
  end
end

-- What is seen of it: what lies in the bowl, and the veins that swell while it feeds, slowly if it lives on spoilage. The empty mound is the entity's own picture.
local LOOKS =
{
  feeding = {lies = "food", pace = 1},
  full = {lies = "food"},
  spoilage = {lies = "rot", pace = 0.5},
  hungry = {},
}

local function show(mound, look)
  if mound.look == look then return end
  mound.look = look
  for _, object in ipairs(mound.art or {}) do object.destroy() end
  local part, entity = LOOKS[look], mound.entity
  mound.art = {}
  if part.pace then
    mound.art[1] = rendering.draw_animation{animation = NAME .. "-pulse", surface = mound.surface, target = entity, render_layer = "object", animation_speed = part.pace,
      animation_offset = entity.unit_number * 7 % 24} -- not all of them at the same time
  end
  if part.lies then mound.art[#mound.art + 1] = rendering.draw_sprite{sprite = NAME .. "-" .. part.lies, surface = mound.surface, target = entity, render_layer = "object"} end
  for _, thread in pairs(mound.roots) do thread.bring_to_front() end -- the veins have a little of the mound round them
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

-- One hears it when it hands food on.
local function swallow(mound) mound.surface.play_sound{path = NAME .. "-swallow", position = mound.at} end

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
      swallow(mound)
      mound.owed = mound.owed + given * shape.SHARE
      local own = mound.owed >= BITE and math.min(math.floor(mound.owed), has - given) or 0
      if own > 0 then
        mound.owed = mound.owed - own
        count_flow(entity, FOOD, quality, -own)
      end
      if given + own < has then stack.count = has - given - own else stack.clear() end
    end
    show(mound, mound.fed[1] and "feeding" or "full")
    if mound.fed[1] then tell(mound, "green", mound.waiting[1] and "feeding-growing" or "feeding", #mound.fed)
    else tell(mound, "green", mound.waiting[1] and "growing" or "alone") end
  else
    local few = math.floor(shape.FEW * multiplier + 0.5)
    local can = math.floor(rot / PRICE)
    if can > 0 then
      local quality = reserve.quality.name
      local given = feed(mound, can, few, quality, shape.ROT_SPOILT, 0.5) -- there is little, so that all of them get some
      if given > 0 then
        swallow(mound)
        local used = given * PRICE
        if used < rot then reserve.count = rot - used else reserve.clear() end
        count_flow(entity, ROT, quality, -used)
        count_flow(entity, FOOD, quality, given)
      end
      show(mound, "spoilage")
      if mound.fed[1] then tell(mound, "yellow", "spoilage", math.min(few, #mound.fed))
      else tell(mound, "yellow", mound.waiting[1] and "growing" or "alone") end
    else
      show(mound, "hungry")
      return tell(mound, "red", "hungry")
    end
  end
  creep(mound, surface, multiplier)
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
  local web = gone[1]
  for _ = 1, 2 do
    local k = table.remove(web.laid)
    local piece = k and web.drawn[k]
    if piece and piece.valid then piece.destroy() end
  end
  if not web.laid[1] then table.remove(gone, 1) end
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
    for _, list in pairs{mound.art or {}, mound.roots} do for _, object in pairs(list) do object.destroy() end end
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
