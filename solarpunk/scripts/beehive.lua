-- Beehives. A wild swarm moves into an empty hive after a few minutes of clean air and daylight with at
-- least SWARM_NECTAR of flowers in reach, or within LURE_SECONDS if there is beeswax in it: the smell of an old
-- hive draws swarms, and uses up one piece. From then on its bees forage by day:
--   - they make honey, faster the more and the richer the flowers, and a beeswax to every WAX honey;
--   - the garden plots in reach bloom faster (scripts/garden-growth.lua);
--   - the orchard trees in reach bear twice as much fruit (scripts/orchard.lua). In blossom they count as flowers.
-- At night, in dirty air or without flowers they stay home, and nothing is ever lost. A full store only
-- stops the honey.
--
-- Hives in reach of each other share the flowers between them, by how much of their ground overlaps, so a
-- garden gives about as much honey however many hives stand in it. A hive of better quality makes more of its share,
-- by quality's usual multiplier, and with the honey the beeswax. An upgraded hive keeps its bees.
--
-- Hives are looked at one by one, each about every ROUND_TICKS. How many share a hive's flowers is worked out
-- anew only after a swarm moved in or a hive was moved or lost: storage.beehives.changes counts those.

local achievements = require("scripts.achievements")
local built = require("scripts.built")
local clean_air_limit = require("scripts.clean-air")
local gardens = require("scripts.garden-growth")
local orchard = require("scripts.orchard")
local queue = require("scripts.queue")

local NAME, HONEY, BEESWAX = "solarpunk-beehive", "solarpunk-honey", "solarpunk-beeswax"
local SETTING = "solarpunk-ambient-life"
local UPDATE_TICKS, ROUND_TICKS = 1, 600
local forage = require("prototypes.base.forage")
local SIDE, NECTAR, SWARM_NECTAR = forage.side, forage.nectar, forage.threshold
local SWARM_SECONDS = {120, 240}
local LURE_SECONDS = 30
local FULL_NECTAR = 800     -- all that a hive can use: 200 tiles of flower carpet
local HONEY_PER_SECOND = 1 / 60 -- with that
local WAX = 20
local DAY = 0.3             -- darkness, as for butterflies (scripts/ambient-life.lua)
local STORE = 50            -- a stack of honey
local WEIGHTS = 12          -- pictures of what holds the lid down (prototypes/base/beehive.lua)
local PAINTS = {"white", "white", "white", "cyan", "yellow"} -- for each box, by chance
local LID = -0.81           -- the middle of the lid, in tiles from the hive's
local LOOK = 2              -- counts the changes to the art that the pictures on standing hives must follow

local function area_round(position)
  return {{position.x - SIDE, position.y - SIDE}, {position.x + SIDE, position.y + SIDE}}
end

-- The nectar in an area, and the orchard trees there.
local function nectar_in(surface, area)
  local total, trees = orchard.forage(surface, area)
  for tile, worth in pairs(NECTAR) do
    total = total + worth * surface.count_tiles_filtered{area = area, name = tile}
  end
  return total, trees
end

local function changed()
  storage.beehives.changes = (storage.beehives.changes or 0) + 1
end

-- How many hives' worth of bees work this hive's flowers, itself included.
local function crowd(record)
  local hives = storage.beehives
  if record.crowd_at == hives.changes then return record.crowd end
  local x, y, surface, reach, sum = record.x, record.y, record.surface, 2 * SIDE, 0
  for _, other in pairs(hives.list) do -- numbers only: asking the game for each hive in reach is far slower
    if other.settled and other.surface == surface then
      local wide, high = reach - math.abs(other.x - x), reach - math.abs(other.y - y)
      if wide > 0 and high > 0 then sum = sum + wide * high end
    end
  end
  record.crowd, record.crowd_at = sum / (reach * reach), hives.changes
  return record.crowd
end

-- Notes where a hive stands: other mods can move it.
local function locate(record)
  local at, surface = record.hive.position, record.hive.surface_index
  if record.x == at.x and record.y == at.y and record.surface == surface then return end
  record.x, record.y, record.surface = at.x, at.y, surface
  changed()
end

local function erase_bees(record)
  for _, bee in pairs(record.bees or {}) do bee.destroy() end
  record.bees = nil
end

-- A single scout circles the entrance while the swarm is on its way. Use a fixed phase
-- for her so scouting never draws from the random sequence that decides swarm times.
local function show_bees(record, busy, scouting)
  if not ((busy or scouting) and settings.global[SETTING].value) then return erase_bees(record) end
  if record.bees and record.bees[1].valid and #record.bees == (scouting and 1 or 2) then return end
  erase_bees(record)
  record.bees = {}
  local offsets = scouting and {{0, 0.55}} or {{-0.55, 0.5}, {0.65, 0.15}}
  for i, offset in ipairs(offsets) do
    record.bees[i] = rendering.draw_animation{
      animation = "solarpunk-bee", surface = record.hive.surface, target = {entity = record.hive, offset = offset},
      render_layer = "higher-object-above", animation_offset = scouting and record.hive.unit_number % 240 or math.random(0, 239),
      animation_speed = scouting and 0.75 or 1,
    }
  end
end

-- A stone or a brick somewhere on the lid, for good: every hive has its own.
local function lay_weight(hive)
  rendering.draw_sprite{
    sprite = NAME .. "-weight-" .. math.random(WEIGHTS), surface = hive.surface,
    -- Its shadow, to the right, stays on the lid.
    target = {entity = hive, offset = {math.random() * 0.6 - 0.37, LID + math.random() * 0.24 - 0.08}},
    render_layer = "higher-object-under", -- among objects, one drawn further up the screen goes behind the hive
  }
end

-- A hive is white, but some of its boxes got another paint.
local function paint_boxes(hive)
  for box = 1, 2 do
    local paint = PAINTS[math.random(#PAINTS)]
    if paint ~= "white" then
      rendering.draw_sprite{sprite = NAME .. "-" .. paint .. "-" .. box, surface = hive.surface, target = hive, render_layer = "object"}
    end
  end
end

-- Uses up a beeswax to bring the swarm sooner. Returns whether there was one.
local function lure(hive)
  if hive.get_inventory(defines.inventory.chest).remove{name = BEESWAX, count = 1} == 0 then return false end
  hive.force.get_item_production_statistics(hive.surface).on_flow(BEESWAX, -1)
  return true
end

local function tell(record, light, key, value)
  record.hive.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk.beehive-" .. key, value}}
end

-- Honey for some seconds of work. Returns false when the store is full.
local function make_honey(record, seconds, rate)
  local inventory = record.hive.get_inventory(defines.inventory.chest)
  if inventory.get_insertable_count(HONEY) < 1 then return false end
  record.honey = record.honey + seconds * rate
  local whole = math.floor(record.honey)
  if whole < 1 then return true end
  record.honey = record.honey - whole
  local made = inventory.insert{name = HONEY, count = whole}
  local statistics = record.hive.force.get_item_production_statistics(record.hive.surface)
  statistics.on_flow(HONEY, made)
  record.wax = record.wax + made
  if record.wax >= WAX then
    local cakes = inventory.insert{name = BEESWAX, count = math.floor(record.wax / WAX)} -- a full slot takes no more
    if cakes > 0 then statistics.on_flow(BEESWAX, cakes) end
    record.wax = record.wax % WAX
  end
  return true
end

-- Does the hive's work since its last visit. Returns whether the colony is out, or a scout is visiting.
local function work(record, seconds)
  local hive = record.hive
  local surface = hive.surface
  if surface.darkness > DAY then
    tell(record, "yellow", record.settled and "resting" or "empty-night")
    return false
  end
  if surface.get_pollution(hive.position) > clean_air_limit() then
    tell(record, "yellow", record.settled and "dirty-air" or "empty-dirty-air")
    return false
  end
  local area = area_round(hive.position)
  local nectar, trees = nectar_in(surface, area)
  if not record.settled then
    if nectar < SWARM_NECTAR then
      tell(record, "yellow", "empty")
      return false
    end
    record.swarm = record.swarm - seconds
    if record.swarm > LURE_SECONDS and lure(hive) then
      record.swarm, record.lured = LURE_SECONDS, true
    end
    if record.swarm > 0 then
      tell(record, "yellow", record.lured and "swarm-lured" or "swarm-coming")
      return false, true
    end
    record.settled = true
    achievements.force("solarpunk-moving-in", hive.force)
    changed()
    seconds = 0
  end
  if nectar == 0 then
    tell(record, "yellow", "no-flowers")
    return false
  end
  local rate = math.min(1, nectar / crowd(record) / FULL_NECTAR) * HONEY_PER_SECOND * hive.quality.default_multiplier
  gardens.pollinate(surface, area, game.tick + 2 * ROUND_TICKS)
  orchard.pollinate(trees)
  if make_honey(record, seconds, rate) then
    tell(record, "green", "foraging", string.format("%.2f", rate * 60))
  else
    tell(record, "yellow", "full")
  end
  return true
end

local function visit(record)
  local hive = record.hive
  if not hive.valid then -- its pictures went with it
    changed()
    return false
  end
  local tick = game.tick
  if tick - record.tick < ROUND_TICKS then return end
  local seconds = math.min(tick - record.tick, 2 * ROUND_TICKS) / 60
  record.tick = tick
  locate(record)
  local busy, scouting = work(record, seconds)
  record.busy = busy
  show_bees(record, busy, scouting)
end

-- An upgrade to another quality takes the hive away and puts a new one in its place in the same tick. The bees stay, with
-- the honey they had begun. Returns whether there was a hive just before.
local function take_over(record)
  for _, old in pairs(storage.beehives.list) do -- one that is gone stays listed until its next visit
    if old ~= record and old.x == record.x and old.y == record.y and old.surface == record.surface and not old.hive.valid then
      record.settled, record.swarm, record.lured = old.settled, old.swarm, old.lured
      record.honey, record.wax = old.honey, old.wax
      old.settled = false -- so the neighbours don't count both
      return true
    end
  end
  return false
end

local function add(hive)
  storage.beehives = storage.beehives or queue.new()
  if storage.beehives.index[hive.unit_number] then return end
  local inventory = hive.get_inventory(defines.inventory.chest)
  inventory.set_filter(1, HONEY)
  inventory.set_filter(2, BEESWAX)
  local record = {
    hive = hive, tick = game.tick, settled = false, swarm = math.random(SWARM_SECONDS[1], SWARM_SECONDS[2]),
    honey = 0, wax = 0,
  }
  queue.add(storage.beehives, hive.unit_number, record)
  locate(record)
  tell(record, "yellow", "empty")
  paint_boxes(hive)
  lay_weight(hive)
  if take_over(record) then
    local busy, scouting = work(record, 0)
    record.busy = busy
    show_bees(record, busy, scouting)
  end
end

-- Hives from before the art changed get new paint, a new weight and, at their next visit, new bees: the old
-- pictures don't fit the new hive.
local function redress()
  if storage.beehives.look == LOOK then return end
  storage.beehives.look = LOOK
  for _, object in pairs(rendering.get_all_objects("solarpunk")) do
    -- Lines, such as the charging cables, have no target to read.
    local on = (object.type == "sprite" or object.type == "animation") and object.target and object.target.entity
    if on and on.valid and on.name == NAME then object.destroy() end
  end
  for _, record in pairs(storage.beehives.list) do
    record.bees = nil
    if record.hive.valid then
      paint_boxes(record.hive)
      lay_weight(record.hive)
    end
  end
end

-- Adds hives the script doesn't know yet. The others keep their bees.
local function find_hives()
  storage.beehives = storage.beehives or queue.new()
  redress()
  for _, surface in pairs(game.surfaces) do
    for _, hive in pairs(surface.find_entities_filtered{name = NAME}) do add(hive) end
  end
end

return {
  area_round = area_round,
  nectar_in = nectar_in,
  on_init = find_hives,
  on_configuration_changed = find_hives,
  events = built.events(NAME, function(entity)
    if entity.name == NAME then add(entity) end
  end),
  on_nth_tick =
  {
    [UPDATE_TICKS] = function()
      local hives = storage.beehives
      if hives and hives.list[1] then queue.step(hives, queue.share(hives, ROUND_TICKS / UPDATE_TICKS), visit) end
    end,
  },
}
