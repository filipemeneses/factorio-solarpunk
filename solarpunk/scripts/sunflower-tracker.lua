-- Sunflower trackers. Each tracker (prototypes/base/sunflower-tracker.lua) gets two hidden parts at
-- its position: a power interface, which makes all its power, and an obstacle that keeps players
-- and biters out of its cone. When a tracker goes, mined or destroyed, its parts go with it.
--
-- Power: a solar panel gets the share s of full sun that scripts/sunlight.lua works out. A
-- tracker's glass gathers low sunlight, so it gets full sun from first light to last, after a short
-- soft start, unless other trackers shade it: in the morning one up to REACH tiles to
-- its east, in the evening one up to REACH tiles to its west. Each free tile gives back a third of
-- the extra, so a tracker packed in gives what a solar panel does. Only trackers shade, and only
-- those whose rows overlap its own: neighbours to the north and south never do. A better tracker
-- makes more, by quality's usual multiplier, as a solar panel does.
--
-- Petals: they open at first light and fold at last light, all trackers on a surface together.
-- They only follow the power, and never change it. The game plays the fold on its own clock, so it
-- can only start every art.PERIOD ticks: the petals move within half a period of first or last
-- light. By day each tracker sways on one of a few loops, picked by its position.
--
-- Updates: gaps are worked out when a tracker is built or removed, for it and its neighbours on
-- both sides, through a dirty set. Once a second each surface's targets are worked out (power for
-- each gap, time of day); when they change, its trackers are swept, a slice every SLICE_TICKS,
-- writing only what changed. By day and at night nothing changes, so nothing is written. The petals can't
-- wait for a budget, as a late start would skip into the fold; they take one write per tracker at
-- first and last light, and another once they have moved.

local built = require("scripts.built")
local sunlight = require("scripts.sunlight")
local art = require("graphics.entity.solarpunk-sunflower-tracker.sunflower-tracker-frames")()

local TRACKER = "solarpunk-sunflower-tracker"
local POWER = "solarpunk-sunflower-tracker-power"
local CONE = "solarpunk-sunflower-tracker-cone"
local UPDATE_TICKS = 60
local SLICE_TICKS = 10
local REACH = 3            -- tiles: how far a tracker's shade reaches; free tiles for full sun
local SIZE = 3             -- tiles: a tracker's width
local SWEEP_BUDGET = 200   -- trackers per surface updated in one slice
local DIRTY_BUDGET = 40    -- trackers whose gaps are worked out in one slice
local BUFFER = 10000       -- joules: the interface's buffer in the prototype
local LOOPS = #art.variation.idle
local PETAL_TICKS = art.IDLE_TICKS / LOOPS -- the idle loops start this far apart

-- The petals hold their end pose from art.FOLD_TICKS after they start moving until half a period
-- after that. SETTLE is the moment in between when each idle loop passes its first frame, the
-- fully open pose, so the loop takes over from the unfolding without a jump.
local SETTLE = {}
local SETTLED = 0 -- the last of them
for loop = 1, LOOPS do
  local ticks = art.PERIOD / 2 - (loop - 1) * PETAL_TICKS
  if ticks < art.FOLD_TICKS then ticks = ticks + art.IDLE_TICKS end
  SETTLE[loop] = ticks
  SETTLED = math.max(SETTLED, ticks)
end

local waiting =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.waiting-for-sunrise"},
}

local function sun_word(gap)
  if gap >= REACH then return "clear" end
  if gap > 0 then return "partly-shaded" end
  return "shaded"
end

local peak_cache
local function peak() -- joules per tick in full sun on Nauvis
  peak_cache = peak_cache or prototypes.entity[POWER].get_max_energy_production()
  return peak_cache
end

-- The share of full sun on a surface `ticks` from now, and the time of day then.
local function daylight_in(surface, ticks)
  local daytime = surface.daytime
  if not surface.freeze_daytime then daytime = (daytime + ticks / surface.ticks_per_day) % 1 end
  return sunlight.daylight(surface, daytime)
end

-- What every tracker on a surface should do for the coming second: power for each gap on the
-- side the sun is low (levels[0..REACH], joules per tick), that side, and a key that changes
-- whenever any of them does.
local function targets(surface)
  local s, time = daylight_in(surface, UPDATE_TICKS / 2) -- the middle of the second
  local full = sunlight.tracked(s)
  local scale = peak() * sunlight.strength(surface)
  local levels = {}
  for gap = 0, REACH do
    levels[gap] = scale * (s + (full - s) * gap / REACH)
  end
  return
  {
    levels = levels,
    side = (time == "morning" and "east") or (time == "evening" and "west") or nil,
    night = time == "night",
    key = string.format("%s %.17g %.17g", time, levels[0], levels[REACH]),
  }
end

-- Targets are the same for every tracker on a surface within a tick.
local cache = {}
local function targets_now(surface)
  local cached = cache[surface.index]
  if not (cached and cached.tick == game.tick) then
    cached = {tick = game.tick, targets = targets(surface)}
    cache[surface.index] = cached
  end
  return cached.targets
end

local function status(record, night)
  if night then return waiting end
  local clear = record.east >= REACH and record.west >= REACH
  return
  {
    diode = clear and defines.entity_status_diode.green or defines.entity_status_diode.yellow,
    label =
    {
      "solarpunk.tracker-status",
      {"solarpunk.sun-" .. sun_word(record.east)},
      {"solarpunk.sun-" .. sun_word(record.west)},
    },
  }
end

local function apply(record, target)
  local gap = (target.side == "east" and record.east) or (target.side == "west" and record.west)
    or REACH
  local production = target.levels[gap] * record.multiplier
  if record.production ~= production then
    local power = record.power
    if production * 2 > (record.buffer or BUFFER) then
      record.buffer = production * 2
      power.electric_buffer_size = record.buffer
    end
    power.power_production = production
    record.production = production
  end
  local key = target.night and "night" or record.sun
  if record.status ~= key then
    record.entity.custom_status = status(record, target.night)
    record.status = key
  end
end

-- A surface's petals: whether they are open, or opening, and the tick they began to move (nil once
-- every tracker has settled).
local function petals_on(surface)
  local petals = storage.petals[surface.index]
  if not petals then
    petals = {open = daylight_in(surface, 0) > 0}
    storage.petals[surface.index] = petals
  end
  return petals
end

-- The variation that trackers on an idle loop show at `tick`.
local function variation_at(loop, petals, tick)
  if petals.since and tick - petals.since < SETTLE[loop] then
    return petals.open and art.variation.unfolding or art.variation.folding
  end
  return petals.open and art.variation.idle[loop] or art.variation.folded
end

local function show(record, variation)
  record.entity.graphics_variation = variation
  record.variation = variation
end

-- Which idle loop the tracker at (x, y) plays: neighbours seldom share one, however far apart a
-- field sets them, so it doesn't glint as one.
local function loop_at(x, y)
  return (8 * math.floor(x) + 6 * math.floor(y)) % 23 % LOOPS + 1
end

-- Free tiles between the tracker at (x, y) and the nearest tracker on its east (dir 1) or west
-- (dir -1) side whose rows overlap its own, up to REACH.
local function gap(surface, x, y, dir)
  local near = REACH
  local inner = x + dir * SIZE / 2
  local outer = inner + dir * REACH
  local area = {{math.min(inner, outer), y - 1.4}, {math.max(inner, outer), y + 1.4}}
  for _, other in pairs(surface.find_entities_filtered{name = TRACKER, area = area}) do
    local position = other.position
    local free = math.floor(dir * (position.x - x) - SIZE + 0.5)
    if free >= 0 and free < near and math.abs(position.y - y) < SIZE then near = free end
  end
  return near
end

-- Marks every tracker whose gaps a tracker at (x, y) can change: those within REACH to its east
-- and west, itself included.
local function mark_neighbours(surface, x, y)
  local area = {{x - SIZE / 2 - REACH, y - 1.4}, {x + SIZE / 2 + REACH, y + 1.4}}
  for _, other in pairs(surface.find_entities_filtered{name = TRACKER, area = area}) do
    storage.dirty[other.unit_number] = true
  end
end

local function set_gaps(record, surface)
  record.east = gap(surface, record.x, record.y, 1)
  record.west = gap(surface, record.x, record.y, -1)
  record.sun = sun_word(record.east) .. " " .. sun_word(record.west)
end

-- The cone moves any character in its way aside.
local function add_cone(record)
  local entity = record.entity
  local cone = entity.surface.create_entity{
    name = CONE, position = entity.position, force = entity.force,
    create_build_effect_smoke = false, move_stuck_players = true,
  }
  if cone then cone.destructible = false end
  record.cone = cone
end

local function add_power(record)
  local entity = record.entity
  local power = entity.surface.create_entity{
    name = POWER, position = entity.position, force = entity.force,
    create_build_effect_smoke = false,
  }
  if not power then return false end
  power.destructible = false
  power.power_production = 0
  record.power, record.production, record.buffer = power, 0, nil
  return true
end

-- storage.trackers[unit_number] = {entity, power, cone, surface, x, y, loop, multiplier, east, west, sun,
--   ...last written}
-- storage.surfaces[surface_index][unit_number] = true
-- storage.sweeps[surface_index] = {done = the last sweep's key, queue = its trackers' unit numbers, old = true if they are
--   no longer all, and mid-sweep key, next}. The next sweep goes through the same list: making one for 5,000 takes 1 ms
-- storage.petals[surface_index] = {open, since}
-- storage.dirty[unit_number] = true: gaps to work out
local function init()
  storage.trackers = storage.trackers or {}
  storage.surfaces = storage.surfaces or {}
  storage.sweeps = storage.sweeps or {}
  storage.petals = storage.petals or {}
  storage.dirty = storage.dirty or {}
end

local function list_is_old(index)
  local state = storage.sweeps[index]
  if state then state.old = true end
end

local function add(entity)
  init()
  if storage.trackers[entity.unit_number] then return end -- built twice: keep its one set of parts
  local position = entity.position
  local record =
  {
    entity = entity, surface = entity.surface.index, x = position.x, y = position.y,
    loop = loop_at(position.x, position.y), multiplier = entity.quality.default_multiplier,
    east = 0, west = 0, sun = "shaded shaded", -- worked out from the dirty set within a second
  }
  if not add_power(record) then return end
  add_cone(record)
  local unit = entity.unit_number
  storage.trackers[unit] = record
  storage.surfaces[record.surface] = storage.surfaces[record.surface] or {}
  storage.surfaces[record.surface][unit] = true
  list_is_old(record.surface)
  script.register_on_object_destroyed(entity)
  mark_neighbours(entity.surface, record.x, record.y)
  apply(record, targets_now(entity.surface))
  show(record, variation_at(record.loop, petals_on(entity.surface), game.tick))
end

local function remove(unit)
  local record = storage.trackers and storage.trackers[unit]
  if not record then return end
  storage.trackers[unit] = nil
  storage.dirty[unit] = nil
  local units = storage.surfaces[record.surface]
  if units then units[unit] = nil end
  list_is_old(record.surface)
  for _, part in pairs{record.power, record.cone} do
    if part.valid then part.destroy() end
  end
  local surface = game.surfaces[record.surface]
  if surface then mark_neighbours(surface, record.x, record.y) end
end

-- Returns whether the record is still usable.
local function check(unit, record)
  if not record.entity.valid then
    remove(unit)
    return false
  end
  if not (record.cone and record.cone.valid) then add_cone(record) end
  if not record.power.valid then return add_power(record) end
  return true
end

local function process_dirty(budget)
  local batch = {} -- removing a tracker marks others, so don't change the set while walking it
  for unit in pairs(storage.dirty) do
    if #batch >= budget then break end
    batch[#batch + 1] = unit
  end
  for _, unit in pairs(batch) do
    storage.dirty[unit] = nil
    local record = storage.trackers[unit]
    if record and check(unit, record) then
      local surface = record.entity.surface
      set_gaps(record, surface)
      apply(record, targets_now(surface))
    end
  end
end

local function forget(index)
  storage.surfaces[index] = nil
  storage.sweeps[index] = nil
  storage.petals[index] = nil
end

local function sweep(index, units)
  local surface = game.surfaces[index]
  if not surface then
    forget(index)
    return
  end
  local state = storage.sweeps[index] or {}
  storage.sweeps[index] = state
  local target = targets_now(surface)
  if not state.next then
    if state.done == target.key then return end
    if state.old or not state.queue then
      local queue, n = {}, 0 -- counted here: past 1024 entries #queue is slow
      for unit in pairs(units) do
        n = n + 1
        queue[n] = unit
      end
      state.queue, state.old = queue, nil
    end
    state.key, state.next = target.key, 1
  end
  local queue, trackers = state.queue, storage.trackers
  local i, last = state.next, math.min(#queue, state.next + SWEEP_BUDGET - 1)
  while i <= last do
    local unit = queue[i]
    local record = trackers[unit]
    if record and check(unit, record) then apply(record, target) end
    i = i + 1
  end
  if i > #queue then
    state.done, state.key, state.next = state.key, nil, nil
  else
    state.next = i
  end
end

local function move_petals(index, petals, tick)
  local surface = game.surfaces[index]
  if not surface then return end -- the next sweep forgets it
  if tick % art.PERIOD == 0 then
    local open = daylight_in(surface, art.PERIOD / 2) > 0
    if open ~= petals.open then petals.open, petals.since = open, tick end
  end
  if not petals.since then return end
  local variations = {}
  for loop = 1, LOOPS do variations[loop] = variation_at(loop, petals, tick) end
  local trackers = storage.trackers
  for unit in pairs(storage.surfaces[index] or {}) do
    local record = trackers[unit]
    local variation = variations[record.loop]
    if record.variation ~= variation and record.entity.valid then show(record, variation) end
  end
  if tick - petals.since >= SETTLED then petals.since = nil end
end

-- Matches every tracker with exactly one of each part: after a mod update, or when added to a save.
local function rebuild()
  storage.trackers, storage.surfaces, storage.sweeps = {}, {}, {}
  storage.petals, storage.dirty = {}, {}
  for _, surface in pairs(game.surfaces) do
    for _, part in pairs(surface.find_entities_filtered{name = {POWER, CONE}}) do part.destroy() end
    for _, tracker in pairs(surface.find_entities_filtered{name = TRACKER}) do add(tracker) end
  end
  process_dirty(math.huge)
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events({TRACKER, POWER, CONE}, function(entity, event)
  if entity.name == TRACKER then
    add(entity)
  elseif event.name == defines.events.on_entity_cloned
    and (entity.name == POWER or entity.name == CONE) then
    entity.destroy() -- the cloned tracker gets its own fresh parts
  end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  if event.type == defines.target_type.entity then remove(event.useful_id) end
end

-- Another mod moved the tracker: it gets new parts in its new place, and its old and new neighbours their gaps.
lib.events[defines.events.script_raised_teleported] = function(event)
  local entity = event.entity
  if entity.name ~= TRACKER then return end
  init()
  remove(entity.unit_number)
  add(entity)
end

lib.on_nth_tick =
{
  [SLICE_TICKS] = function(event)
    if not storage.trackers then return end
    process_dirty(DIRTY_BUDGET)
    local new_second = event.tick % UPDATE_TICKS == 0
    for index, units in pairs(storage.surfaces) do
      if next(units) then
        -- A sweep under way goes on; a new one can only start with the second.
        if new_second or (storage.sweeps[index] and storage.sweeps[index].next) then
          sweep(index, units)
        end
      else
        forget(index)
      end
    end
  end,
  [PETAL_TICKS] = function(event)
    for index, petals in pairs(storage.petals or {}) do move_petals(index, petals, event.tick) end
  end,
}

return lib
