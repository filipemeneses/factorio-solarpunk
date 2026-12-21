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
-- charges one locomotive and one locomotive uses one post. The script draws the cable: it swings from
-- its hook to the socket, the charging starts when the plug lands, and it swings back when the train
-- sets off, without holding the train up. Only a swinging cable costs anything every tick.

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
local CABLE_STEPS = 18       -- pieces of a cable at rest
local SWING_STEPS = 10       -- and of a swinging one: moving a piece is most of the cost
local REACH_TICKS = 36       -- the plug's way to the train
local RETURN_TICKS = 24      -- and back to its hook
-- The cable on its hook, from the post, in tiles on screen: where it enters the plug in the holster,
-- and the curve's two handles, which let it hang in a slack loop.
local HOOK = {b = {x = 0.40, y = -0.74}, c = {x = -0.30, y = 1.15}, d = {x = 0.80, y = -0.95}}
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

-- The cable is a curve from `a` on the post to `b` at the plug, with the handles `c` and `d`. A path
-- holds the curve at both ends of its swing: on the hook, and in the train's socket.
local function cable_path(post, loco, side)
  local orientation = loco.orientation
  local at, from = loco.position, post.position
  local px, py = plug_offset(side, orientation)
  local a = {x = from.x, y = from.y - TILT * POST_TOP}
  local b = {x = at.x + px, y = at.y + py}
  local length = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
  local pull = 0.40 * math.min(length, 1.6)
  local east, north = turned(side * PLUG_AXIS.x, PLUG_AXIS.y, orientation)
  local hook = {}
  for key, point in pairs(HOOK) do hook[key] = {x = from.x + point.x, y = from.y + point.y} end
  return
  {
    a = a,
    hook = hook,
    -- It leaves the post straight up and enters the plug along its axis, sagging a little.
    socket =
    {
      b = b,
      c = {x = a.x + (b.x - a.x) * 0.12, y = a.y + (b.y - a.y) * 0.12 - TILT * math.min(0.55, 0.4 * length)},
      d = {x = b.x + east * pull, y = b.y - TILT * (north + PLUG_AXIS.z) * pull + TILT * 0.18},
    },
    lift = math.min(0.5, 0.25 * length), -- how far the plug's way arches up
  }
end

-- The curve part of the way along its swing: 0 on the hook, 1 in the socket. It starts and ends slowly.
local function cable_curve(path, progress)
  local e = progress * progress * (3 - 2 * progress)
  local curve = {a = path.a}
  for _, key in ipairs{"b", "c", "d"} do
    local p, q = path.hook[key], path.socket[key]
    curve[key] = {x = p.x + (q.x - p.x) * e, y = p.y + (q.y - p.y) * e}
  end
  local lift = path.lift * 4 * e * (1 - e)
  curve.b.y, curve.d.y = curve.b.y - lift, curve.d.y - lift
  return curve
end

local function destroy(object)
  if object and object.valid then object.destroy() end
end

-- Lays the cable's lines along a curve, in so many steps. Draws them anew if the steps change.
local function lay_cable(record, curve, steps)
  local lines = record.lines
  local moving = lines and #lines == steps * #CABLE
  if moving and not lines[1].valid then return end -- wiped by another mod
  if not moving then
    for _, line in pairs(lines or {}) do destroy(line) end
    lines = {}
    record.lines = lines
  end
  local surface = record.entity.surface
  local a, b, c, d = curve.a, curve.b, curve.c, curve.d
  local points = {}
  for i = 0, steps do
    local t = i / steps
    local u = 1 - t
    local k1, k2, k3, k4 = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
    points[i] = {x = k1 * a.x + k2 * c.x + k3 * d.x + k4 * b.x, y = k1 * a.y + k2 * c.y + k3 * d.y + k4 * b.y}
  end
  local n = 0
  for _, stroke in ipairs(CABLE) do
    for i = 1, steps do
      local p, q = points[i - 1], points[i]
      -- each piece runs a little into the next, so the joints show no gaps
      local ex, ey = (q.x - p.x) * 0.15, (q.y - p.y) * 0.15
      if i == steps then ex, ey = 0, 0 end
      local from, to = {p.x, p.y + stroke.shift}, {q.x + ex, q.y + ey + stroke.shift}
      n = n + 1
      if moving then
        local line = lines[n]
        line.from, line.to = from, to
      else
        lines[n] = rendering.draw_line{surface = surface, color = stroke.color, width = stroke.width, from = from, to = to}
      end
    end
  end
end

-- The nearest eighth of a turn, for which the plug and the lights are drawn.
local function eighth_of(orientation)
  return math.floor(orientation * 8 + 0.5) % 8
end

-- Where the plug's sprite goes, from its cable end.
local function plug_target(record, curve)
  return {curve.b.x - record.plug_shift.x, curve.b.y - record.plug_shift.y}
end

local function draw_plug(record, loco, side, curve)
  local eighth = eighth_of(loco.orientation)
  -- The sprite's middle is the train's, in the nearest eighth of a turn.
  local x, y = plug_offset(side, eighth / 8)
  record.plug_shift = {x = x, y = y}
  record.plug = rendering.draw_sprite
  {
    sprite = LOCO .. "-plug-" .. (side > 0 and "r" or "l") .. "-" .. eighth,
    surface = loco.surface,
    target = plug_target(record, curve),
    render_layer = "higher-object-under",
  }
end

local function draw_lights(loco)
  local orientation = loco.orientation
  if math.abs(orientation * 8 - math.floor(orientation * 8 + 0.5)) >= 0.05 then return end
  return rendering.draw_sprite
  {
    sprite = LOCO .. "-lights-" .. eighth_of(orientation),
    surface = loco.surface,
    target = loco,
    render_layer = "higher-object-under",
  }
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

-- The posts whose cable is in motion, by unit number. A save from before the swing has no such table.
local function swinging_cables()
  local swinging = storage.swinging_cables
  if not swinging then
    swinging = {}
    storage.swinging_cables = swinging
  end
  return swinging
end

local function clear_cable(record)
  for _, line in pairs(record.lines or {}) do destroy(line) end
  destroy(record.plug)
  record.lines, record.plug, record.plug_shift, record.path = nil, nil, nil, nil
  record.progress, record.step = nil, nil
end

-- Lets the train go at once. The cable swings back to its hook on its own, from wherever it is.
local function unplug(record)
  if not record.loco then return end
  local loco = storage.solar_locomotives[record.loco]
  if loco then loco.post = nil end
  destroy(record.lights)
  destroy(record.gauge)
  destroy(record.hum)
  record.loco, record.lights, record.gauge, record.hum = nil, nil, nil, nil
  record.bars, record.blink = nil, nil
  if not record.entity.valid then return clear_cable(record) end
  local swinging = swinging_cables()
  if not swinging[record.entity.unit_number] then click(record, "unplug") end
  if record.path then
    record.step = -1 / RETURN_TICKS
    swinging[record.entity.unit_number] = true
  else -- plugged in by a version without the swing
    clear_cable(record)
    hang_cable(record)
  end
end

local function parked(loco)
  local train = loco.train
  if train.speed ~= 0 or MOVING[train.state] then return false end
  return loco.draw_data.height == 0 -- not up on elevated rails
end

-- Sends the plug to a train. The post and the train are taken from here on.
local function reach_for(record, loco_record, side)
  local post, loco = record.entity, loco_record.entity
  destroy(record.cable)
  record.cable = nil
  record.loco = loco.unit_number
  loco_record.post = post.unit_number
  record.path = cable_path(post, loco, side)
  record.progress, record.step = 0, 1 / REACH_TICKS
  local curve = cable_curve(record.path, 0)
  lay_cable(record, curve, SWING_STEPS)
  draw_plug(record, loco, side, curve)
  swinging_cables()[post.unit_number] = true
end

-- The plug is at the socket: the charging can start, if the train is still there.
local function land(record)
  local loco_record = storage.solar_locomotives[record.loco]
  local loco = loco_record and loco_record.entity
  if not (loco and loco.valid and parked(loco)) then return unplug(record) end
  swinging_cables()[record.entity.unit_number] = nil
  record.lights = draw_lights(loco)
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
  if best then reach_for(record, best_record, best_side) end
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
  if not record.lines then hang_cable(record) end
end

local function remove_post(unit)
  local record = storage.charging_posts[unit]
  if not record then return end
  unplug(record)
  clear_cable(record) -- it may have been on its way back
  destroy(record.power)
  storage.charging_posts[unit] = nil
  swinging_cables()[unit] = nil
end

local function swing_cables()
  local swinging = swinging_cables()
  for unit in pairs(swinging) do
    local record = storage.charging_posts[unit]
    if not record.entity.valid then
      remove_post(unit)
    else
      local progress = math.max(0, math.min(1, record.progress + record.step))
      record.progress = progress
      if progress == 0 then
        swinging[unit] = nil
        clear_cable(record)
        hang_cable(record)
      else
        local curve = cable_curve(record.path, progress)
        lay_cable(record, curve, progress == 1 and CABLE_STEPS or SWING_STEPS)
        if record.plug.valid then record.plug.target = plug_target(record, curve) end
        if progress == 1 then land(record) end
      end
    end
  end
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
        if not swinging_cables()[unit] then charge(record, loco_record) end
      else
        unplug(record)
      end
    elseif not record.lines and event.tick % SEARCH_TICKS == 0 and next(locomotives) then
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

lib.events[defines.events.on_tick] = swing_cables

lib.on_nth_tick = {[UPDATE_TICKS] = update}

return lib
