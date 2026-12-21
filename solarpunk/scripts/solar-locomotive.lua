-- The solar locomotive's battery, and the charging posts that fill it.
--
-- The motor burns a hidden charge item (prototypes/base/solar-locomotive.lua), so the engine drains
-- the battery exactly as the train pulls and the fuel bar shows it. It gains charge three ways:
--   the roof      SOLAR_POWER in full sun, enough to slow the drain, not to run a busy line
--   braking       RECOVERY of the energy the train loses when it brakes
--   a post        whatever the post's hidden interface drew from the network, up to 1 MW
--
-- A flat battery never strands a train: it is held at FLOOR and burns the "-flat" item, whose fuel
-- multipliers bring it down to a crawl, until it is charged to FLAT_EXIT.
--
-- Electric traction research gives a force a better charge item, for more acceleration and top speed.
-- Every update looks up the force's level, so undone research or merged forces need no events.
--
-- A post takes the nearest parked solar locomotive with a socket inside its supply area. One post
-- charges one locomotive and one locomotive uses one post. Plugged in, the script draws the cable.

local built = require("scripts.built")
local sunlight = require("scripts.sunlight")

local LOCO = "solarpunk-solar-locomotive"
local CHARGE, FLAT = LOCO .. "-charge", LOCO .. "-flat"
local TRACTION = "solarpunk-electric-traction-"
local POST = "solarpunk-charging-post"
local POWER = POST .. "-power"
local HUM = POST .. "-hum"

local UPDATE_TICKS = 10
local SEARCH_TICKS = 30      -- how often a free post looks for a train
local SOLAR_POWER = 20000    -- watts in full sun on Nauvis: a third of a solar panel, for a third of its area
local RECOVERY = 1 / 3       -- of the energy lost in braking
local JOULES = 1000          -- the motor spends per weight * tile per tick gained (measured: dev/tests); not squared
local START = 0.10           -- of capacity: what a new locomotive holds, so replacing one is no way to charge it
local FLOOR = 0.05           -- of capacity: where a flat battery is held
local FLAT_EXIT = 0.10       -- of capacity: charge that ends the crawl

-- The model, in metres: x to the right, y forward, z up. The game looks down at 45 degrees.
local TILT = math.sqrt(0.5)
local SOCKET = {x = 0.836, y = -2.72}                  -- on the ground, for the reach
local PLUG = {x = 1.208, y = -2.723, z = 1.784}        -- where the cable enters the plug
local PLUG_AXIS = {x = 0.809, y = -0.007, z = 0.588}
local POST_TOP = 2.08
local LIFT = 0.2 -- tiles on screen, as in the prototype
local CABLE_STEPS = 18
local CABLE = -- the hose: dark edge, body, highlight (width in px at zoom 1, shift in tiles)
{
  {width = 3.2, shift = 0, color = {0.05, 0.05, 0.045}},
  {width = 2.2, shift = -0.005, color = {0.22, 0.21, 0.19}},
  {width = 0.8, shift = -0.02, color = {0.60, 0.57, 0.53}},
}

local on_reserve =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.battery-flat"},
}

local state = defines.train_state
local MOVING = {[state.on_the_path] = true, [state.arrive_signal] = true, [state.arrive_station] = true}
local BRAKING = {[state.arrive_signal] = true, [state.arrive_station] = true, [state.manual_control_stop] = true}

local capacity_cache
local function capacity()
  capacity_cache = capacity_cache or prototypes.item[CHARGE].fuel_value
  return capacity_cache
end

-- Battery ------------------------------------------------------------------------------------------

local function charge_of(loco)
  local burner = loco.burner
  return burner.currently_burning and burner.remaining_burning_fuel or 0
end

-- The highest level of electric traction the force has researched, 0 for none.
local function traction_of(force)
  local technologies, level = force.technologies, 0
  while true do
    local technology = technologies[TRACTION .. level + 1]
    if not (technology and technology.researched) then return level end
    level = level + 1
  end
end

local function charge_name(level)
  return level > 0 and CHARGE .. "-" .. level or CHARGE
end

-- Sets the charge, and burns the item that goes with it: whether the train crawls, and its force's level.
local function set_charge(record, joules)
  local full = capacity()
  joules = math.min(joules, full)
  local flat = record.flat
  if joules <= full * FLOOR then
    joules, flat = full * FLOOR, true
  elseif joules >= full * FLAT_EXIT then
    flat = false
  end
  local burner = record.entity.burner
  local item = flat and FLAT or charge_name(record.level or 0)
  if item ~= record.item or not burner.currently_burning then
    burner.currently_burning = item
    record.item = item
    record.entity.custom_status = flat and on_reserve or nil
    record.flat = flat
  end
  burner.remaining_burning_fuel = joules
end

-- What braking gave back since the last update. The train's locomotives share it.
local function recovered(record, train, speed)
  local last = record.speed or 0
  record.speed = speed
  if speed >= last then return 0 end
  local weight = train.weight
  local braking = BRAKING[train.state]
  -- By hand there is no state to tell braking from rolling, but the brakes slow a train far harder
  -- than friction does (0.5 a carriage against 10).
  if not braking and train.manual_mode then
    braking = (last - speed) * weight > UPDATE_TICKS * 1.5 * #train.carriages
  end
  if not braking then return 0 end
  local locomotives = train.locomotives
  local share = #locomotives.front_movers + #locomotives.back_movers
  -- Better traction gains the same speed for less energy, so there is less to give back.
  local traction = prototypes.item[charge_name(record.level)].fuel_acceleration_multiplier
  return RECOVERY * JOULES / traction * weight * (last - speed) / share
end

-- Geometry -----------------------------------------------------------------------------------------

-- A model point of a train at `orientation`, as east and north of its middle.
local function turned(x, y, orientation)
  local a = orientation * 2 * math.pi
  local c, s = math.cos(a), math.sin(a)
  return x * c + y * s, y * c - x * s
end

-- The train's art is drawn longer the closer it runs to north or south, as vanilla's is.
local function stretch(orientation)
  local along = math.max(0, math.cos(4 * math.pi * orientation))
  return 1 + 0.25 * along * along
end

-- Where a plug's cable end is on screen, from the train's middle: right and down, in tiles.
local function plug_offset(side, orientation)
  local east, north = turned(side * PLUG.x, PLUG.y * stretch(orientation), orientation)
  return east, -TILT * (north + PLUG.z) - LIFT
end

-- The nearer socket inside the post's square supply area: its side (-1 left, 1 right) and distance.
local function socket_in_reach(post, loco)
  local reach = post.prototype.get_supply_area_distance(post.quality)
  local at, from = loco.position, post.position
  local best, best_side
  for side = -1, 1, 2 do
    local east, north = turned(side * SOCKET.x, SOCKET.y, loco.orientation)
    local dx, dy = at.x + east - from.x, at.y - north - from.y
    if math.abs(dx) <= reach and math.abs(dy) <= reach then
      local distance = dx * dx + dy * dy
      if not best or distance < best then best, best_side = distance, side end
    end
  end
  return best_side, best
end

-- Cable --------------------------------------------------------------------------------------------

local function draw_cable(post, loco, side)
  local orientation = loco.orientation
  local at, from = loco.position, post.position
  local px, py = plug_offset(side, orientation)
  local a = {x = from.x, y = from.y - TILT * POST_TOP}
  local b = {x = at.x + px, y = at.y + py}
  local length = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
  local pull = 0.40 * math.min(length, 1.6)
  local east, north = turned(side * PLUG_AXIS.x, PLUG_AXIS.y, orientation)
  -- A curve that leaves the post straight up and enters the plug along its axis, sagging a little.
  local c = {x = a.x + (b.x - a.x) * 0.12, y = a.y + (b.y - a.y) * 0.12 - TILT * math.min(0.55, 0.4 * length)}
  local d = {x = b.x + east * pull, y = b.y - TILT * (north + PLUG_AXIS.z) * pull + TILT * 0.18}
  local points = {}
  for i = 0, CABLE_STEPS do
    local t = i / CABLE_STEPS
    local u = 1 - t
    local k1, k2, k3, k4 = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
    points[i] = {x = k1 * a.x + k2 * c.x + k3 * d.x + k4 * b.x, y = k1 * a.y + k2 * c.y + k3 * d.y + k4 * b.y}
  end
  local lines = {}
  for _, stroke in ipairs(CABLE) do
    for i = 1, CABLE_STEPS do
      local p, q = points[i - 1], points[i]
      -- each piece runs a little into the next, so the joints show no gaps
      local ex, ey = (q.x - p.x) * 0.15, (q.y - p.y) * 0.15
      if i == CABLE_STEPS then ex, ey = 0, 0 end
      lines[#lines + 1] = rendering.draw_line
      {
        surface = post.surface,
        color = stroke.color,
        width = stroke.width,
        from = {p.x, p.y + stroke.shift},
        to = {q.x + ex, q.y + ey + stroke.shift},
      }
    end
  end
  return lines
end

local function draw_plug(loco, side)
  local orientation = loco.orientation
  local eighth = math.floor(orientation * 8 + 0.5) % 8
  -- The sprite is drawn for the nearest eighth of a turn; on a curve it moves to the real socket.
  local x, y = plug_offset(side, orientation)
  local x0, y0 = plug_offset(side, eighth / 8)
  local plug = rendering.draw_sprite
  {
    sprite = LOCO .. "-plug-" .. (side > 0 and "r" or "l") .. "-" .. eighth,
    surface = loco.surface,
    target = {entity = loco, offset = {x - x0, y - y0}},
    render_layer = "higher-object-under",
  }
  local lights
  if math.abs(orientation * 8 - math.floor(orientation * 8 + 0.5)) < 0.05 then
    lights = rendering.draw_sprite
    {
      sprite = LOCO .. "-lights-" .. eighth,
      surface = loco.surface,
      target = loco,
      render_layer = "higher-object-under",
    }
  end
  return plug, lights
end

local function destroy(object)
  if object and object.valid then object.destroy() end
end

-- Posts --------------------------------------------------------------------------------------------

-- The gauge shows the train's battery. It blinks while charging and is steady when full.
-- With no power it stays dark.
local function show_charge(record, joules, powered)
  local share = joules / capacity()
  if not powered and share < 1 then
    destroy(record.gauge)
    record.gauge, record.bars, record.blink = nil, nil, nil
    if record.lights and record.lights.valid then record.lights.visible = false end
    return
  end
  local bars = math.max(1, math.min(4, math.ceil(share * 4)))
  local blink = share < 1 and 30 or 0
  if record.bars == bars and record.blink == blink then return end
  record.bars, record.blink = bars, blink
  if not (record.gauge and record.gauge.valid) then
    record.gauge = rendering.draw_sprite
    {
      sprite = POST .. "-gauge-" .. bars,
      surface = record.entity.surface,
      target = record.entity,
      render_layer = "object",
    }
  end
  record.gauge.sprite = POST .. "-gauge-" .. bars
  record.gauge.blink_interval = blink
  if record.lights and record.lights.valid then
    record.lights.visible = true
    record.lights.blink_interval = blink
  end
end

-- The hum of power flowing: an entity that is there only while it does.
local function set_hum(record, on)
  if on == (record.hum ~= nil and record.hum.valid) then return end
  destroy(record.hum)
  record.hum = on and record.entity.surface.create_entity
  {
    name = HUM, position = record.entity.position, create_build_effect_smoke = false,
  } or nil
  if record.hum then record.hum.destructible = false end
end

local function click(record, kind)
  record.entity.surface.play_sound{path = POST .. "-" .. kind, position = record.entity.position}
end

local function hang_cable(record)
  if record.cable and record.cable.valid then return end
  record.cable = rendering.draw_sprite
  {
    sprite = POST .. "-cable",
    surface = record.entity.surface,
    target = record.entity,
    render_layer = "object",
  }
end

local function unplug(record)
  if not record.loco then return end
  local loco = storage.solar_locomotives[record.loco]
  if loco then loco.post = nil end
  for _, line in pairs(record.lines or {}) do destroy(line) end
  destroy(record.plug)
  destroy(record.lights)
  destroy(record.gauge)
  destroy(record.hum)
  record.hum = nil
  record.loco, record.lines, record.plug, record.lights, record.gauge = nil, nil, nil, nil, nil
  record.bars, record.blink = nil, nil
  if record.entity.valid then
    hang_cable(record)
    click(record, "unplug")
  end
end

local function parked(loco)
  local train = loco.train
  if train.speed ~= 0 or MOVING[train.state] then return false end
  return loco.draw_data.height == 0 -- not up on elevated rails
end

local function plug_in(record, loco_record, side)
  local loco = loco_record.entity
  destroy(record.cable)
  record.cable = nil
  record.loco = loco.unit_number
  loco_record.post = record.entity.unit_number
  record.lines = draw_cable(record.entity, loco, side)
  record.plug, record.lights = draw_plug(loco, side)
  click(record, "plug")
  show_charge(record, charge_of(loco), record.power.valid and record.power.energy > 0)
end

local function look_for_train(record)
  local post = record.entity
  local reach = post.prototype.get_supply_area_distance(post.quality) + 3 -- the sockets are 2.8 tiles from the middle
  local best, best_record, best_side
  for _, loco in pairs(post.surface.find_entities_filtered
  {
    name = LOCO,
    area = {{post.position.x - reach, post.position.y - reach}, {post.position.x + reach, post.position.y + reach}},
    force = post.force,
  }) do
    local loco_record = storage.solar_locomotives[loco.unit_number]
    if loco_record and not loco_record.post and parked(loco) then
      local side, distance = socket_in_reach(post, loco)
      if side and (not best or distance < best) then best, best_record, best_side = distance, loco_record, side end
    end
  end
  if best then plug_in(record, best_record, best_side) end
end

-- Moves what the interface holds into the train's battery.
local function charge(record, loco_record)
  local loco, power = loco_record.entity, record.power
  local before = charge_of(loco)
  local powered = false
  if power.valid then
    local moved = math.min(power.energy, capacity() - before)
    if moved > 0 then
      powered = true
      power.energy = power.energy - moved
      set_charge(loco_record, before + moved)
      before = before + moved
    end
  end
  show_charge(record, before, powered)
  set_hum(record, powered and before < capacity())
end

-- Bookkeeping --------------------------------------------------------------------------------------

local function add_locomotive(entity, new)
  local record = storage.solar_locomotives[entity.unit_number] or {entity = entity}
  storage.solar_locomotives[entity.unit_number] = record
  record.level = traction_of(entity.force)
  if new or not entity.burner.currently_burning then
    record.flat, record.item = nil, nil
    set_charge(record, capacity() * START)
  end
end

local function add_post(entity)
  local record = storage.charging_posts[entity.unit_number] or {entity = entity}
  storage.charging_posts[entity.unit_number] = record
  if not (record.power and record.power.valid) then
    record.power = entity.surface.find_entity(POWER, entity.position) or entity.surface.create_entity
    {
      name = POWER, position = entity.position, force = entity.force, create_build_effect_smoke = false,
    }
    record.power.destructible = false
  end
  script.register_on_object_destroyed(entity)
  if not record.loco then hang_cable(record) end
end

local function remove_post(unit)
  local record = storage.charging_posts[unit]
  if not record then return end
  unplug(record)
  destroy(record.power)
  storage.charging_posts[unit] = nil
end

local function rebuild()
  storage.solar_locomotives = storage.solar_locomotives or {}
  storage.charging_posts = storage.charging_posts or {}
  for _, surface in pairs(game.surfaces) do
    for _, loco in pairs(surface.find_entities_filtered{name = LOCO}) do add_locomotive(loco, false) end
    for _, post in pairs(surface.find_entities_filtered{name = POST}) do add_post(post) end
  end
end

local function update(event)
  local locomotives, posts = storage.solar_locomotives, storage.charging_posts
  local suns, levels = {}, {} -- per surface and force index, worked out once an update
  for unit, record in pairs(locomotives) do
    local loco = record.entity
    if not loco.valid then
      locomotives[unit] = nil
    else
      local surface = loco.surface
      local sun = suns[surface.index]
      if not sun then
        sun = sunlight.daylight(surface) * sunlight.strength(surface)
        suns[surface.index] = sun
      end
      local force = loco.force
      local level = levels[force.index]
      if not level then
        level = traction_of(force)
        levels[force.index] = level
      end
      record.level = level
      local train = loco.train
      local before = charge_of(loco)
      local after = before + SOLAR_POWER * sun * UPDATE_TICKS / 60 + recovered(record, train, math.abs(train.speed))
      set_charge(record, after)
    end
  end
  for unit, record in pairs(posts) do
    if not record.entity.valid then
      remove_post(unit)
    elseif record.loco then
      local loco_record = locomotives[record.loco]
      if loco_record and parked(loco_record.entity) then
        charge(record, loco_record)
      else
        unplug(record)
      end
    elseif event.tick % SEARCH_TICKS == 0 and next(locomotives) then
      look_for_train(record)
    end
  end
end

-- A train that sets off is let go at once, not at the next update.
local function train_changed_state(event)
  local train = event.train
  if not MOVING[train.state] then return end
  for _, movers in pairs(train.locomotives) do
    for _, loco in pairs(movers) do
      local record = storage.solar_locomotives[loco.unit_number]
      local post = record and record.post and storage.charging_posts[record.post]
      if post then unplug(post) end
    end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(function(entity)
  if entity.name == LOCO then
    add_locomotive(entity, true)
  elseif entity.name == POST then
    add_post(entity)
  end
end)
lib.events[defines.events.on_train_changed_state] = train_changed_state
lib.events[defines.events.on_object_destroyed] = function(event) remove_post(event.useful_id) end

lib.on_nth_tick = {[UPDATE_TICKS] = update}

return lib
