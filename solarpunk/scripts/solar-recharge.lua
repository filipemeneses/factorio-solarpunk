-- Solar trains that recharge by themselves: the low battery interrupt.
--
-- The game's conditions can't see our battery. So the player adds an interrupt with a charging post's icon in its name,
-- without conditions, to the trains that should look after themselves. Such an interrupt never goes off by itself
-- (measured), and the script sets it off when a locomotive that pulls falls below LOW. The game then adds the visit to
-- the schedule as temporary stops, for that train alone, and not for the rest of its group.
--
-- A train without the interrupt is never touched, nor is any stop the player set. To keep the train on its way:
--   it only goes if a stop with room can be reached now, and asks again later if not
--   it goes once between two stops of its route, so a post without power can't keep it from its work
--   it gives the visit up when the stop is lost or fills while it is under way
--
-- The visit's stop needs no wait conditions either: the script gives the visit one of its own, IDLE seconds without
-- activity, and counts charging as activity. If the mod goes, or the power, the train leaves by itself.

-- In the interrupt's name, as [item=...] or [entity=...], in any language.
local MARK, QUICK_MARK = "solarpunk-charging-post", "solarpunk-quick-charging-post"
local LOW = 0.30           -- of capacity: 10 MJ above the crawl, some 900 tiles with three wagons (measured)
local FULL = 0.99          -- of capacity
local IDLE = 600           -- ticks without charging before a train leaves: no post in reach, or no power
local LONGEST = 7200       -- ticks at the post, where the power is weak
local ASK_TICKS = 60       -- between two looks at the schedule of a train with a low battery
local RETRY_TICKS = 300    -- and between two searches for a way to a stop

local state = defines.train_state
local GIVE_UP = {[state.no_path] = true, [state.destination_full] = true}

-- The schedule's low battery interrupt and its index.
local function interrupt_of(schedule)
  if schedule.interrupt_count == 0 then return end
  for i, interrupt in ipairs(schedule.get_interrupts()) do
    local name = interrupt.name
    if name:find(MARK, 1, true) or name:find(QUICK_MARK, 1, true) then return interrupt, i end
  end
end

local function target_at(interrupt, station)
  for _, target in pairs(interrupt.targets) do
    if target.station == station then return target end
  end
end

local function current_of(schedule)
  local at = schedule.current
  return at > 0 and at <= schedule.get_record_count() and schedule.get_record{schedule_index = at} or nil, at
end

-- The train's schedule and its current stop's index, if that stop is a visit to the charging stop, and whether the visit
-- waits for the battery: it does unless the player gave the interrupt's stop wait conditions. The visit may also be one
-- that the player set off with the button in the train's window.
local function visit_of(train)
  local schedule = train.get_schedule()
  local interrupt = interrupt_of(schedule)
  local record, at = current_of(schedule)
  if interrupt and record and record.temporary and record.created_by_interrupt and record.station then
    local target = target_at(interrupt, record.station)
    if target then return schedule, at, #target.wait_conditions == 0 end
  end
end

local function each_record(train, run)
  for _, movers in pairs(train.locomotives) do
    for _, loco in pairs(movers) do
      local record = storage.solar_locomotives[loco.unit_number]
      if record then run(record) end
    end
  end
end

local function can_reach(train, target)
  local loco = train.front_stock
  local stops = game.train_manager.get_train_stops
  {
    station_name = target.station, surface = loco.surface, force = loco.force, is_full = false, is_connected_to_rail = true,
  }
  return #stops > 0 and game.train_manager.request_train_path{train = train, goals = stops}.found_path
end

-- Lets the visit wait for the battery, before the train arrives: it runs straight through a stop without conditions.
-- Gives the schedule if it is on a visit, and whether that waits.
local function hold(train)
  local schedule, at, waits = visit_of(train)
  if waits then
    local position = {schedule_index = at}
    if schedule.get_wait_condition_count(position) == 0 then
      schedule.add_wait_condition(position, 1, "inactivity")
      schedule.change_wait_condition(position, 1, {type = "inactivity", ticks = IDLE})
    end
  end
  return schedule, waits
end

local lib = {}

-- For a locomotive on the move: sends its train to charge if its battery is low.
function lib.look(record, joules, capacity, tick)
  if joules >= capacity * LOW or record.visited or tick < (record.next_look or 0) then return end
  local loco = record.entity
  if loco.speed <= 0 then return end -- pulled backwards, it uses nothing
  local train = loco.train
  if train.state ~= state.on_the_path then return end -- braking for a stop, waiting or driven by hand
  record.next_look = tick + ASK_TICKS
  local schedule = train.get_schedule()
  local interrupt, index = interrupt_of(schedule)
  if not interrupt then return end
  local target = interrupt.targets[1]
  local heading, at = current_of(schedule)
  if not (target and target.station and heading) then return end
  -- As in the game, it leaves a player's own trip alone, and another interrupt unless it may interrupt those.
  if heading.temporary and not (heading.created_by_interrupt and interrupt.inside_interrupt) then return end
  if heading.station and target_at(interrupt, heading.station) then return end
  if not can_reach(train, target) then
    record.next_look = tick + RETRY_TICKS
    return
  end
  schedule.activate_interrupt(index)
  -- The game puts the visit after the stop the train was on its way to, which it would skip. Bring it forward.
  local moved = schedule.current - at
  if moved > 0 then
    for i = 0, #interrupt.targets - 1 do schedule.drag_record(at + moved + i, at + i) end
  end
  each_record(train, function(other) other.visited = true end)
  hold(train)
  if GIVE_UP[train.state] then lib.train_changed_state(train) end
end

-- For a train with a solar locomotive whose schedule has changed: the player may have set the interrupt off.
lib.schedule_changed = hold

-- For a train with a solar locomotive that has just changed state.
function lib.train_changed_state(train)
  local now = train.state
  if now == state.on_the_path then
    hold(train) -- the next one of several stops
  elseif now == state.wait_station then
    local schedule, waits = hold(train)
    if waits then
      each_record(train, function(other) other.charging = true end)
    elseif not schedule then -- a stop of its route: it may look for a post again
      each_record(train, function(other) other.visited = nil end)
    end
  elseif GIVE_UP[now] then
    local visited = false
    each_record(train, function(other) visited = visited or other.visited end)
    if not visited then return end
    local schedule, at = visit_of(train)
    if schedule then schedule.remove_record{schedule_index = at} end
  end
end

-- For a locomotive at a post, after each turn of charging: keeps its train there, or lets it go when all are full.
function lib.charged(record, capacity, moved)
  local train = record.entity.train
  local schedule = visit_of(train)
  if train.state ~= state.wait_station or not schedule then
    record.charging = nil
    return
  end
  if schedule.ticks_in_station > LONGEST then return end
  if record.entity.burner.remaining_burning_fuel < capacity * FULL then
    if moved then schedule.tick_of_last_activity = game.tick end
    return
  end
  local full = true
  each_record(train, function(other)
    if other.post and other.entity.burner.remaining_burning_fuel < capacity * FULL then full = false end
  end)
  if full then schedule.tick_of_last_activity = 0 end
end

return lib
