-- Planter boxes drink water, clean a little air and start gardens.
--
-- Water comes through a hidden tank on the box's spot (prototypes/base/planter-box.lua), from a rainwater
-- collector or box right beside it but never by pipe, as rain from a sprinkler (prototypes/base/sprinkler.lua), or from a
-- garden pond nearby, which never runs dry. Boxes find sprinklers and ponds once, when either is built, and neither
-- needs a script for it: a box in reach of a sprinkler just asks whether it is running. Each box has some vigour, from 1 to 0. Thirst uses it up, and
-- so does air too dirty for any garden (scripts/garden-air.lua). Water in better air brings it back, so a box always
-- recovers by itself. It shows as three looks: green, wilting and dry.
--
-- Once a green box has had SETTLE_SECONDS of water it grows a garden, slower in dirty air: the ground within
-- reach turns into garden grass, a tile at a time, outwards in uneven patches. It takes natural ground
-- and landfill, under buildings too, and leaves water, ore, every floor the player laid, the soil that
-- Gleba's fruit trees need and the pool of a restoration port. The garden stays, whatever becomes of the
-- box, and blooms on by itself (scripts/garden-growth.lua). A box goes on looking for bare ground in its
-- reach, so what is mined there grows back.
--
-- The boxes in one chunk clean the same air, so together they take at most garden.chunk_absorbs. That is as
-- much as 16 boxes, enough for a garden that fills the chunk; more boxes share it, by how green they are. In dirty
-- air they grow their garden but clean nothing, or they would be an air filter for the factory (research/balance.md).
-- The tooltip tells how much a box cleans, and when its chunk has all the boxes its air can use.
--
-- The soil sprayer (scripts/soil-sprayer.lua) wets a box by hand: record.soaked is how many seconds its soil still
-- holds. The box uses that only while nothing else waters it.
--
-- Boxes from saves up to 0.0.25, when they needed no water, stay green without it until they are given
-- some for the first time.
--
-- What grows in the box is up to the player (scripts/planter-window.lua) and only for show.

local built = require("scripts.built")
local garden = require("prototypes.base.planter-garden")
local garden_air = require("scripts.garden-air")
local gardening = require("scripts.gardening")
local own_tiles = require("scripts.own-tiles")
local queue = require("scripts.queue")
local planting = require("scripts.planting")
local upgrade = require("scripts.upgrade")

local BOX = "solarpunk-planter-box"
local TANK = "solarpunk-planter-box-water"
local SPRINKLER, POND = "solarpunk-sprinkler", "solarpunk-garden-pond"
local OLD = "solarpunk-planter-box-irrigated" -- up to 0.0.8: see prototypes/base/planter-box.lua
local GRASS = "solarpunk-garden-grass"
local LANDFILL = "landfill"
local KEPT = -- ground that is of use as it is
{
  ["natural-yumako-soil"] = true, ["natural-jellynut-soil"] = true, -- nothing else grows Gleba's fruit
  ["solarpunk-restoration-port-pool"] = true,
}

local WORKING = defines.entity_status.working

local UPDATE_TICKS = 2     -- small batches often, as growing gardens is too much work for many boxes in one tick
local PER_UPDATE = 4      -- boxes looked at per update, so 120 a second
local MIN_TICKS = 60     -- but no box more than once a second

local SHARE = {1, 0.5, 0}          -- of what a green box absorbs, by a green, a wilting and a dry one
local FULL = garden.chunk_absorbs / garden.absorbs -- green boxes that a chunk has air for
local GREEN, WILTING, DRY = 1, 2, 3
local DRY_SECONDS = 120            -- from full to dry
local RECOVER_SECONDS = 240        -- from dry to full
local SETTLE_SECONDS = 120
local TILE_SECONDS = 5.5           -- for each tile of garden: about 10 minutes for them all
local LOOKS_PER_VISIT = 30         -- tiles looked at in a visit, at most
local REST_TICKS = 3600            -- before a box with nothing left to grow looks round again

-- The tiles in reach, in the order a box takes them: outwards, but further along some sides than others.
-- Boxes take turns with a few such orders. The numbers must be the same for every player, so they come
-- from sines and not from math.random.
local ORDERS = {}
for i = 1, 8 do
  local order = {}
  for x = -garden.reach, garden.reach - 1 do
    for y = -garden.reach, garden.reach - 1 do
      local dx, dy = x + 0.5, y + 0.5
      local distance = math.sqrt(dx * dx + dy * dy)
      if distance <= garden.reach then
        local lobes = math.sin(1.1 * dx + 2.4 * i) + math.sin(1.3 * dy + 1.7 * i)
        local grain = math.sin(12.9 * x + 78.2 * y + i) * 0.6
        order[#order + 1] = {x = x, y = y, rank = distance + lobes + grain}
      end
    end
  end
  table.sort(order, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
  end)
  ORDERS[i] = order
end

-- The gaps between the levels keep a box at the edge from flickering between two looks.
local function next_look(look, vigour)
  if vigour <= 0 then return DRY end
  if look == DRY and vigour < 0.1 then return DRY end
  if look == GREEN then return vigour < 0.45 and WILTING or GREEN end
  return vigour > 0.55 and GREEN or WILTING
end

local function add_tank(record)
  local box = record.box
  local tank = box.surface.create_entity{name = TANK, position = box.position, force = box.force}
  if tank then tank.destructible = false end
  record.tank = tank
  script.register_on_object_destroyed(box)
end

-- What waters boxes from a distance: how far it reaches, and where a box's record keeps those that reach it.
local SOURCES =
{
  [SPRINKLER] = {reach = garden.rain, list = "sprinklers"},
  [POND] = {reach = garden.pond_reach, list = "ponds"},
}

-- Both ways round: which boxes a new sprinkler or pond reaches, and which of those reach a new box.
local function near(entity, name, reach)
  local x, y = entity.position.x, entity.position.y
  local found = {}
  for _, other in pairs(entity.surface.find_entities_filtered{name = name, area = {{x - reach, y - reach}, {x + reach, y + reach}}}) do
    local dx, dy = other.position.x - x, other.position.y - y
    if dx * dx + dy * dy <= reach * reach then found[#found + 1] = other end
  end
  return found
end

local function link(record, source, list)
  record[list] = record[list] or {}
  record[list][source.unit_number] = source
end

local function add_source(entity)
  local planters, source = storage.planters, SOURCES[entity.name]
  if not planters then return end
  for _, box in pairs(near(entity, BOX, source.reach)) do
    local at = planters.index[box.unit_number]
    if at then link(planters.list[at], entity, source.list) end -- a box still to come finds the source itself
  end
end

local function find_sources(record)
  for name, source in pairs(SOURCES) do
    for _, entity in pairs(near(record.box, name, source.reach)) do link(record, entity, source.list) end
  end
end

local function by_pond(record)
  local ponds = record.ponds
  if not ponds then return false end
  for id, pond in pairs(ponds) do
    if pond.valid then return true end
    ponds[id] = nil
  end
  record.ponds = nil
  return false
end

local function rained_on(record)
  local sprinklers = record.sprinklers
  if not sprinklers then return false end
  for id, sprinkler in pairs(sprinklers) do
    if not sprinkler.valid then
      sprinklers[id] = nil
    elseif sprinkler.status == WORKING then
      return true
    end
  end
  if not next(sprinklers) then record.sprinklers = nil end
  return false
end

local function add(box, tick)
  storage.planters = storage.planters or queue.new()
  if storage.planters.index[box.unit_number] then return end
  local record = {box = box, vigour = 1, look = GREEN, tick = tick, settled = 0, next = 1, growth = 0}
  add_tank(record)
  local old = upgrade.taken(box)
  if old then
    box.graphics_variation = old.variation
    for key, value in pairs(old.record) do record[key] = value end
    if old.water > 0 and record.tank then record.tank.set_fluid(1, {name = "water", amount = old.water}) end
  else
    planting.set_look(box, GREEN) -- a blueprint remembers the look of the box it copied, as well as its planting
  end
  find_sources(record)
  queue.add(storage.planters, box.unit_number, record)
end

-- An upgraded box keeps its planting, its health, its water and how far it was. Its old tank goes at once, to make way
-- for the new one's connections.
upgrade.remember(BOX, function(box)
  local planters = storage.planters
  local at = planters and planters.index[box.unit_number]
  local old = at and planters.list[at] or {}
  local kept = {variation = box.graphics_variation, water = 0, record =
    {vigour = old.vigour, look = old.look, settled = old.settled, growth = old.growth, soaked = old.soaked, old = old.old}}
  local tank = old.tank
  if tank and tank.valid then
    kept.water = tank.get_fluid_count()
    tank.destroy()
  end
  return kept
end)

-- Drinks for some seconds. Returns whether the box got at least half of what it wanted.
local function drink(record, seconds)
  local tank, wanted = record.tank, garden.drinks * seconds
  if not (tank and tank.valid) then return false end
  local amount = math.min(tank.get_fluid_count(), wanted)
  if amount <= 0 then return false end
  tank.remove_fluid(1, amount)
  tank.force.get_fluid_production_statistics(tank.surface).on_flow("water", -amount)
  return amount >= wanted / 2
end

-- Uses up what the soil sprayer left in the soil. Returns whether it lasted at least half of these seconds.
local function use_soak(record, seconds)
  local soaked = record.soaked
  if not soaked then return false end
  record.soaked = soaked > seconds and soaked - seconds or nil
  return soaked >= seconds / 2
end

local grows_on = {} -- by tile name. Worked out from prototypes, so it needs no saving.
local function takes_grass(name)
  if grows_on[name] == nil then
    local prototype = prototypes.tile[name]
    grows_on[name] = name == LANDFILL
      or not KEPT[name]
      and not (prototype.items_to_place_this and prototype.items_to_place_this[1])
      and not prototype.mineable_properties.minable
      and not prototype.collision_mask.layers.water_tile
  end
  return grows_on[name]
end

local function on_ore(surface, x, y)
  return surface.count_entities_filtered{area = {{x, y}, {x + 1, y + 1}}, type = "resource", limit = 1} > 0
end

-- Grows the garden for some seconds. A pass goes once through the tiles in reach; after one that found
-- nothing to grow the garden is complete, until a later pass finds something.
local function grow(record, seconds)
  local tick = game.tick
  if record.rest and tick < record.rest then return end
  record.growth = record.growth + seconds
  local box, order = record.box, ORDERS[record.key % #ORDERS + 1]
  local surface, at = box.surface, box.position
  local left, top = math.floor(at.x + 0.5), math.floor(at.y + 0.5)
  local tiles = {}
  for _ = 1, LOOKS_PER_VISIT do
    if record.growth < TILE_SECONDS then break end
    local offset = order[record.next]
    local x, y = left + offset.x, top + offset.y
    local tile = surface.get_tile(x, y)
    if tile.valid and takes_grass(tile.name) and not on_ore(surface, x, y) then
      tiles[#tiles + 1] = {name = GRASS, position = {x, y}}
      record.growth = record.growth - TILE_SECONDS
      record.found, record.complete = true, nil
    end
    record.next = record.next + 1
    if record.next > #order then
      record.next = 1
      if not record.found then
        record.complete, record.rest, record.growth = true, tick + REST_TICKS, 0
        break
      end
      record.found = nil
    end
  end
  if not tiles[1] then return end
  own_tiles.set(surface, tiles, true)
  for _ = 1, #tiles do gardening.grew(box.force) end
end

local LIGHTS = {["needs-water"] = "yellow", ["dirty-air"] = "yellow", ["no-water-yet"] = "yellow"}
local function tell(record, key)
  if record.told == key then return end
  record.told = key
  record.box.custom_status =
  {
    diode = defines.entity_status_diode[LIGHTS[key] or "green"], label = {"solarpunk.planter-" .. key},
  }
end

-- storage.planters.chunks: the shares of a chunk's boxes added up, by surface and chunk. A record remembers
-- its chunk, to leave it when the box is gone. It joins at its first visit, in older saves too.
local function count(record, share)
  local planters = storage.planters
  planters.chunks = planters.chunks or {}
  local total = (planters.chunks[record.chunk] or 0) + share
  planters.chunks[record.chunk] = total > 0 and total or nil
end

local function absorb(record, seconds, clean)
  local surface, position, share = record.box.surface, record.box.position, SHARE[record.look]
  if not record.chunk then
    record.chunk = surface.index .. " " .. math.floor(position.x / 32) .. " " .. math.floor(position.y / 32)
    count(record, share)
  end
  if share == 0 or not clean then return end
  local crowd = math.max(1, storage.planters.chunks[record.chunk] / FULL)
  surface.pollute(position, -garden.absorbs / 60 * share * seconds / crowd, BOX)
end

-- Two rows in the tooltip of the box: what it cleans now, and that its chunk is at its limit. The game knows a row by a
-- number, so these are numbers that no other mod is likely to pick. Writing one costs as much as several visits, so
-- record.shown remembers what they say: hundredths of pollution a minute, and FULL_CHUNK more at the limit.
local CLEANS_ROW, LIMIT_ROW = 4201, 4202
local FULL_CHUNK, TOO_DIRTY, CLEAN = 1000, -1, -2
local TRACE = 1 -- pollution in the chunk: with less, its boxes keep up with all that comes
local function show_cleaning(record, clean, pollution)
  local shown
  if not clean then
    shown = TOO_DIRTY
  elseif pollution < TRACE then
    shown = CLEAN
  else
    local total = storage.planters.chunks[record.chunk] or 0
    local rate = garden.absorbs * SHARE[record.look] / math.max(1, total / FULL)
    shown = math.floor(rate * 100 + 0.5) + (total >= FULL and FULL_CHUNK or 0)
  end
  if record.shown == shown then return end
  record.shown = shown
  local box, full = record.box, shown >= FULL_CHUNK
  local value = shown == TOO_DIRTY and {"solarpunk.absorbs-too-dirty", {"solarpunk.per-minute", "0"}}
    or shown == CLEAN and {"solarpunk.absorbs-nothing-left"} or {"solarpunk.per-minute", tostring(shown % FULL_CHUNK / 100)}
  box.set_tooltip_field{id = CLEANS_ROW, order = 90, name = {"solarpunk.absorbs-now"}, value = value}
  if full then
    box.set_tooltip_field{id = LIMIT_ROW, order = 91, name = {"solarpunk.absorbs-limit"}, value = {"solarpunk.absorbs-limit-note"}}
  else
    box.clear_tooltip_field(LIMIT_ROW)
  end
end

local function visit(record)
  local tick = game.tick
  if tick - record.tick < MIN_TICKS then return end
  local box = record.box
  if not box.valid then
    if record.tank and record.tank.valid then record.tank.destroy() end
    if record.chunk then count(record, -SHARE[record.look]) end
    return false
  end
  local seconds = (tick - record.tick) / 60
  record.tick = tick

  local surface, position = box.surface, box.position
  local air, pollution = garden_air(surface, position)
  absorb(record, seconds, air == 1)

  local watered = by_pond(record) or rained_on(record) or drink(record, seconds) or use_soak(record, seconds)
  if watered then record.old = nil end
  if air > 0 and (watered or record.old) then
    record.vigour = math.min(1, record.vigour + seconds / RECOVER_SECONDS)
  else
    record.vigour = math.max(0, record.vigour - seconds / DRY_SECONDS)
  end
  local look = next_look(record.look, record.vigour)
  if look ~= record.look then
    count(record, SHARE[look] - SHARE[record.look])
    record.look = look
    planting.set_look(box, look)
  end
  show_cleaning(record, air == 1, pollution)

  if air == 0 then return tell(record, "dirty-air") end
  if record.old then return tell(record, "no-water-yet") end
  if not watered then return tell(record, "needs-water") end
  if look ~= GREEN then return tell(record, "recovering") end
  if record.settled < SETTLE_SECONDS then
    record.settled = record.settled + seconds
    return tell(record, "settling")
  end
  grow(record, seconds * air)
  tell(record, record.complete and "complete" or air < 1 and "slowed" or "growing")
end

-- An irrigated box from an older save, or from a blueprint of one, becomes today's box in place.
local function replace_old(old)
  local surface, health = old.surface, old.get_health_ratio()
  local doomed, last_user = old.to_be_deconstructed(), old.last_user
  local new = {
    name = BOX, position = old.position, force = old.force, quality = old.quality,
    raise_built = true, create_build_effect_smoke = false,
  }
  old.destroy()
  local box = surface.create_entity(new)
  if not box then return end
  if health then box.health = box.max_health * health end
  if last_user then box.last_user = last_user end
  if doomed then box.order_deconstruction(box.force) end
end

-- Finds the boxes the script doesn't know yet. In a save from before boxes drank, `old` spares them.
local function find_boxes(old)
  for _, surface in pairs(game.surfaces) do
    for _, box in pairs(surface.find_entities_filtered{name = OLD}) do replace_old(box) end
    for _, ghost in pairs(surface.find_entities_filtered{ghost_name = OLD}) do
      local new = {name = "entity-ghost", inner_name = BOX, position = ghost.position, force = ghost.force,
        quality = ghost.quality}
      ghost.destroy()
      surface.create_entity(new)
    end
    for _, box in pairs(surface.find_entities_filtered{name = BOX}) do add(box, game.tick) end
  end
  if not (old and storage.planters) then return end
  for _, record in pairs(storage.planters.list) do record.old = true end
end

-- Up to 0.7.0 ponds watered nothing, so boxes that stood near one don't know it.
local function find_ponds()
  for _, surface in pairs(game.surfaces) do
    for _, pond in pairs(surface.find_entities_filtered{name = POND}) do add_source(pond) end
  end
end

local lib = {on_ore = on_ore, offsets = ORDERS[1]}

-- For the colours on the ground (scripts/garden-overlay.lua): the names of all tiles that a garden grows on.
function lib.open_ground()
  local names = {}
  for name in pairs(prototypes.tile) do
    if takes_grass(name) then names[#names + 1] = name end
  end
  return names
end

-- And what waters a box right now, by name. A box beside it only counts if it has water to pass on.
function lib.sources(box)
  local planters = storage.planters
  local at = planters and planters.index[box.unit_number]
  if not at then return {} end
  local record, names, seen = planters.list[at], {}, {}
  if by_pond(record) then names[1] = POND end
  if rained_on(record) then names[#names + 1] = SPRINKLER end
  local tank = record.tank
  if not (tank and tank.valid) then return names end
  for _, other in pairs(tank.fluidbox_neighbours[1] or {}) do
    local name = other.name == TANK and BOX or other.name
    if not seen[name] and (name ~= BOX or tank.get_fluid_count() > 0) then
      seen[name], names[#names + 1] = true, name
    end
  end
  return names
end

-- Water from the soil sprayer, as many drops as `drops`: wets every box it reaches a little more.
function lib.soak(surface, center, radius, drops)
  local planters = storage.planters
  if not (planters and planters.list[1]) then return end
  for _, box in pairs(surface.find_entities_filtered{name = BOX, position = center, radius = radius}) do
    local at = planters.index[box.unit_number]
    local record = at and planters.list[at]
    if record then record.soaked = math.min(garden.soak, (record.soaked or 0) + garden.soak / garden.soak_steps * drops) end
  end
end

-- For the scene in Tips and tricks: lets time pass for the boxes alone. They still need real water.
local HURRY =
{
  ["needs-water"] = function(record, seconds) record.vigour = math.max(0, record.vigour - seconds / DRY_SECONDS) end,
  recovering = function(record, seconds) record.vigour = math.min(1, record.vigour + seconds / RECOVER_SECONDS) end,
  settling = function(record, seconds) record.settled = record.settled + seconds end,
  growing = grow,
  slowed = grow,
}
function lib.add_remote_interface()
  remote.add_interface("solarpunk-planters", {
    hurry = function(seconds)
      for _, record in pairs(storage.planters and storage.planters.list or {}) do
        local act = record.box.valid and HURRY[record.told]
        if act then act(record, seconds) end
      end
    end,
  })
end

function lib.on_init()
  storage.planters = storage.planters or queue.new()
  storage.planters.drinks = true
  find_boxes(false)
end

local function update_boxes()
  local planters = storage.planters or queue.new()
  storage.planters = planters
  if planters.drinks then return find_boxes(false) end
  planters.drinks = true
  for _, record in pairs(planters.list) do -- up to 0.0.25 a record held only its water, now its vigour
    record.vigour, record.water = record.water, nil
    record.settled, record.next, record.growth = 0, 1, 0
    if record.box.valid then add_tank(record) end
  end
  find_boxes(true)
end

function lib.on_configuration_changed()
  update_boxes()
  find_ponds()
end

lib.events = built.events({BOX, SPRINKLER, POND, OLD, TANK}, function(entity, event)
  if entity.name == BOX then
    add(entity, event.tick)
  elseif SOURCES[entity.name] then
    add_source(entity)
  elseif entity.name == OLD then
    replace_old(entity)
  elseif entity.name == TANK then
    entity.destroy() -- a clone of a box's tank: the box's own clone brings its own
  end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  local planters = storage.planters
  local at = planters and event.type == defines.target_type.entity and planters.index[event.useful_id]
  local tank = at and planters.list[at].tank
  if tank and tank.valid then tank.destroy() end -- visit() drops the record
end

-- Another mod moved a box: its tank comes along with the water, and it looks round its new place for water and bare ground.
-- Or it moved a sprinkler or a pond: every box forgets it, and those in reach of its new place find it.
lib.events[defines.events.script_raised_teleported] = function(event)
  local box, planters = event.entity, storage.planters
  if not planters then return end
  local source = SOURCES[box.name]
  if source then
    for _, record in pairs(planters.list) do
      if record[source.list] then record[source.list][box.unit_number] = nil end
    end
    return add_source(box)
  end
  local at = box.name == BOX and planters.index[box.unit_number]
  if not at then return end
  local record = planters.list[at]
  if record.tank and record.tank.valid then record.tank.teleport(box.position) end
  if record.chunk then count(record, -SHARE[record.look]) end
  record.chunk, record.sprinklers, record.ponds = nil, nil, nil -- it joins its new chunk at its next visit
  record.next, record.found, record.complete, record.rest = 1, nil, nil, nil
  find_sources(record)
end

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function()
    local planters = storage.planters
    if not (planters and planters.list[1]) then return end
    queue.step(planters, PER_UPDATE, visit)
  end,
}

return lib
