-- Sunflower trackers. Each tracker (prototypes/base/sunflower-tracker.lua) gets a hidden power
-- interface at its position, which makes all its power. When a tracker goes, mined or destroyed,
-- its interface goes with it.
--
-- Power: a solar panel gets the share s of full sun that scripts/sunlight.lua works out. A
-- tracker faces the sun, so from first light to last it gets full sun, after a short soft start
-- (SOFT_START), unless other trackers shade it: in the morning one up to REACH tiles to its east,
-- in the evening one up to REACH tiles to its west. Each free tile gives back a third of the
-- extra, so a tracker packed in gives what a solar panel does. Only trackers shade, and only
-- those whose rows overlap its own: neighbours to the north and south never do.
--
-- Head: all trackers on a surface face the same way. Between first and last light they turn from
-- east to west; at night they swing back east and wait there for sunrise.
--
-- Updates: gaps are worked out when a tracker is built or removed, for it and its neighbours on
-- both sides, through a dirty set. Once a second each surface's targets are worked out (power for
-- each gap, head pose, time of day); when they change, its trackers are swept with a budget per
-- pass, writing only what changed. By day and at night nothing changes between head poses, so
-- nothing is written.

local built = require("scripts.built")
local sunlight = require("scripts.sunlight")

local TRACKER = "solarpunk-sunflower-tracker"
local POWER = "solarpunk-sunflower-tracker-power"
local UPDATE_TICKS = 60
local SOFT_START = 0.05    -- full sun once a solar panel gets 5%, so the grid sees no step
local REACH = 3            -- tiles: how far a tracker's shade reaches; free tiles for full sun
local SIZE = 3             -- tiles: a tracker's width
local NIGHT_RETURN = 0.5   -- share of the night the head takes to swing back east
local SWEEP_BUDGET = 1000  -- trackers per surface updated in one pass
local DIRTY_BUDGET = 200   -- trackers whose gaps are worked out in one pass
local BUFFER = 10000       -- joules: the interface's buffer in the prototype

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

local frames_cache
local function frames()
  if not frames_cache then
    local shared = prototypes.mod_data[TRACKER].data
    frames_cache = {count = shared.frames, sweep = shared.sweep_frames}
  end
  return frames_cache
end

local peak_cache
local function peak() -- joules per tick in full sun on Nauvis
  peak_cache = peak_cache or prototypes.entity[POWER].get_max_energy_production()
  return peak_cache
end

-- The head's pose (0-based frame) at `daytime`: frames 0..sweep turn it from east to west between
-- first and last light. Then it swings back east through the remaining frames in the first part
-- of the night, and waits there.
local function frame_at(surface, daytime)
  local f = frames()
  if surface.always_day then return math.floor(f.sweep / 2) end
  local morning = surface.morning
  local day = (surface.evening - morning) % 1 -- first light to last
  local since = (daytime - morning) % 1
  if since <= day then return math.floor(since / day * f.sweep + 0.5) end
  local back = (since - day) / ((1 - day) * NIGHT_RETURN)
  if back >= 1 then return 0 end
  return (f.sweep + math.floor(back * (f.count - f.sweep) + 0.5)) % f.count
end

-- What every tracker on a surface should do for the coming second: power for each gap on the
-- side the sun is low (levels[0..REACH], joules per tick), that side, the head's pose, and a key
-- that changes whenever any of them does.
local function targets(surface)
  local daytime = surface.daytime
  if not surface.freeze_daytime then
    daytime = (daytime + UPDATE_TICKS / 2 / surface.ticks_per_day) % 1 -- the middle of the second
  end
  local s, time = sunlight.daylight(surface, daytime)
  local full = s > 0 and math.min(1, s / SOFT_START) or 0
  local scale = peak() * sunlight.strength(surface)
  local levels = {}
  for gap = 0, REACH do
    levels[gap] = scale * (s + (full - s) * gap / REACH)
  end
  local frame = frame_at(surface, daytime)
  return
  {
    levels = levels,
    side = (time == "morning" and "east") or (time == "evening" and "west") or nil,
    night = time == "night",
    frame = frame,
    key = string.format("%s %d %.17g %.17g", time, frame, levels[0], levels[REACH]),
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
  local production = target.levels[gap]
  if record.production ~= production then
    local power = record.power
    if production * 2 > (record.buffer or BUFFER) then
      record.buffer = production * 2
      power.electric_buffer_size = record.buffer
    end
    power.power_production = production
    record.production = production
  end
  if record.frame ~= target.frame then
    record.entity.graphics_variation = target.frame + 1
    record.frame = target.frame
  end
  local key = target.night and "night" or record.sun
  if record.status ~= key then
    record.entity.custom_status = status(record, target.night)
    record.status = key
  end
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

-- storage.trackers[unit_number] = {entity, power, surface, x, y, east, west, sun, ...last written}
-- storage.surfaces[surface_index][unit_number] = true
-- storage.sweeps[surface_index] = {done = key} or, mid-sweep, {key, queue, next}
-- storage.dirty[unit_number] = true: gaps to work out
local function init()
  storage.trackers = storage.trackers or {}
  storage.surfaces = storage.surfaces or {}
  storage.sweeps = storage.sweeps or {}
  storage.dirty = storage.dirty or {}
end

local function add(entity)
  init()
  local known = storage.trackers[entity.unit_number]
  if known and known.power.valid then return end -- built twice: keep its one interface
  local position = entity.position
  local record =
  {
    entity = entity, surface = entity.surface.index, x = position.x, y = position.y,
    east = 0, west = 0, sun = "shaded shaded", -- worked out from the dirty set within a second
  }
  if not add_power(record) then return end
  local unit = entity.unit_number
  storage.trackers[unit] = record
  storage.surfaces[record.surface] = storage.surfaces[record.surface] or {}
  storage.surfaces[record.surface][unit] = true
  script.register_on_object_destroyed(entity)
  mark_neighbours(entity.surface, record.x, record.y)
  apply(record, targets_now(entity.surface))
end

local function remove(unit)
  local record = storage.trackers and storage.trackers[unit]
  if not record then return end
  storage.trackers[unit] = nil
  storage.dirty[unit] = nil
  local units = storage.surfaces[record.surface]
  if units then units[unit] = nil end
  if record.power and record.power.valid then record.power.destroy() end
  local surface = game.surfaces[record.surface]
  if surface then mark_neighbours(surface, record.x, record.y) end
end

-- Returns whether the record is still usable.
local function check(unit, record)
  if not record.entity.valid then
    remove(unit)
    return false
  end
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

local function sweep(index, units)
  local surface = game.surfaces[index]
  if not surface then
    storage.surfaces[index] = nil
    storage.sweeps[index] = nil
    return
  end
  local state = storage.sweeps[index] or {}
  storage.sweeps[index] = state
  local target = targets_now(surface)
  if not state.queue then
    if state.done == target.key then return end
    local queue = {}
    for unit in pairs(units) do queue[#queue + 1] = unit end
    state.key, state.queue, state.next = target.key, queue, 1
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
    storage.sweeps[index] = {done = state.key}
  else
    state.next = i
  end
end

-- Matches every tracker with exactly one power interface: after a mod update, or when added to a
-- save.
local function rebuild()
  storage.trackers, storage.surfaces, storage.sweeps, storage.dirty = {}, {}, {}, {}
  for _, surface in pairs(game.surfaces) do
    for _, power in pairs(surface.find_entities_filtered{name = POWER}) do power.destroy() end
    for _, tracker in pairs(surface.find_entities_filtered{name = TRACKER}) do add(tracker) end
  end
  process_dirty(math.huge)
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(function(entity, event)
  if entity.name == TRACKER then
    add(entity)
  elseif entity.name == POWER and event.name == defines.events.on_entity_cloned then
    entity.destroy() -- the cloned tracker gets its own fresh interface
  end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  if event.type == defines.target_type.entity then remove(event.useful_id) end
end

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function()
    if not storage.trackers then return end
    process_dirty(DIRTY_BUDGET)
    for index, units in pairs(storage.surfaces) do
      if next(units) then
        sweep(index, units)
      else
        storage.surfaces[index] = nil
        storage.sweeps[index] = nil
      end
    end
  end,
}

return lib
