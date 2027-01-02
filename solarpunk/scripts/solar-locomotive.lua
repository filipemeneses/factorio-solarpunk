-- The solar locomotive's battery, and the charging posts that fill it.
--
-- The motor burns a hidden charge item (prototypes/base/solar-locomotive.lua), so the engine drains
-- the battery exactly as the train pulls and the fuel bar shows it. It gains charge three ways:
--   the roof      a third of a solar panel in full sun, enough to slow the drain, not to run a busy line
--   braking       RECOVERY of the energy the train loses when it brakes
--   a post        whatever the post's hidden interface drew from the network: up to 1 MW, 4 MW at a quick charging post, or more with Krastorio 2
--
-- A flat battery never strands a train: it is held at FLOOR and burns the "-flat" item, whose top
-- speed multiplier brings it down to a crawl, until it is charged to FLAT_EXIT.
--
-- Electric traction research gives a force a better charge item, for more acceleration and top speed.
-- Every update looks up the force's level, so undone research or merged forces need no events.
--
-- A post takes the nearest parked solar locomotive with a socket inside its supply area. One post
-- charges one locomotive and one locomotive uses one post: a quick one, if there is a free one in reach.
-- The script draws the cable: it swings from its hook to the socket, the charging starts when the plug
-- lands, and it swings back when the train sets off, without holding the train up.
--
-- A train with the low battery interrupt goes to charge by itself: solar-recharge.lua.
--
-- Every locomotive and post has its turn once in UPDATE_TICKS ticks, a tenth of them each tick, so a
-- big railway costs a little all the time and never stutters. Most of them let turns pass: the game tells
-- whenever a train that runs by itself changes state, so one on its way is visited every DRIVE_TICKS, and one
-- that waits every REST_TICKS, as is its post once it is full. What the sun gave in the meantime is added up
-- at the visit, and what braking gave when the braking ends. A train driven by hand sets off without a word, so it
-- lets no turn pass while it moves, and few while it stands. Only a swinging cable moves every tick, and only where
-- a player may see it.
--
-- A train that has stopped looks for a post once, and a post looks for a train when it is built and whenever its
-- cable is back on its hook. So neither has to go on looking.

local built = require("scripts.built")
local in_view = require("scripts.in-view")
local recharge = require("scripts.solar-recharge")
local sunlight = require("scripts.sunlight")

local LOCO = "solarpunk-solar-locomotive"
local CHARGE, FLAT = LOCO .. "-charge", LOCO .. "-flat"
local TRACTION = "solarpunk-electric-traction-"
-- The posts, the best first, as a train takes them. Each has a hidden "-power" and "-hum" of its own, and pictures and sounds under its name.
--   top     how high the cable leaves it, in metres
--   hook    the cable on its hook, from the post, in tiles on screen: where it enters the plug in the holster, and the
--           curve's two handles, which let it hang in a slack loop
--   strong  the share of its power from which its gauge blinks twice as fast, so one can see whether the network gives it enough
--   claw    pictures of its claw at work, and how many go by in a tick: "-ready" shows it held up, "-working" its blows, and "-lit" the
--           light of its cans between the blows, while they hold something. An entity's own pictures go by the game's clock, so the
--           script draws them: the first blow falls, and is heard, when the charging starts
local POSTS =
{
  -- With Space Age: prototypes/compat/quick-charging-post.lua
  {name = "solarpunk-quick-charging-post", top = 2.745, strong = 0.9, claw = {pictures = 30, speed = 0.5},
   hook = {b = {x = -0.499, y = -0.546}, c = {x = -0.911, y = -2.325}, d = {x = -0.525, y = 0.516}}},
  {name = "solarpunk-charging-post", top = 2.08,
   hook = {b = {x = -0.345, y = -0.517}, c = {x = -0.774, y = -2.228}, d = {x = -0.375, y = 1.012}}},
}
if not prototypes.entity[POSTS[1].name] then table.remove(POSTS, 1) end
local KINDS, NAMES, HUMS = {}, {}, {} -- a post's kind by its name, and the names of them all
for i, kind in ipairs(POSTS) do
  kind.power, kind.hum = kind.name .. "-power", kind.name .. "-hum"
  KINDS[kind.name], NAMES[i], HUMS[i] = kind, kind.name, kind.hum
end

local UPDATE_TICKS = 10
local DRIVE_TICKS = 30       -- between two visits to a train on its way, or parked by hand
local REST_TICKS = 60        -- and to one that waits
local SEARCH_AGAIN = 300     -- to twice that, until a standing train looks again: another mod may have moved it or a post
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
local LIFT = 0.2 -- tiles on screen, as in the prototype
local CABLE_STEPS = 18       -- pieces of a cable at rest
local SWING_STEPS = 10       -- and of a swinging one: moving a piece is most of the cost
local REACH_TICKS = 36       -- the plug's way to the train
local RETURN_TICKS = 24      -- and back to its hook
local CABLE = -- the hose: dark edge, body, highlight (width in px at zoom 1, shift in tiles)
{
  {width = 2.8, shift = 0, color = {0.20, 0.15, 0.03}},
  {width = 2.0, shift = -0.005, color = {0.66, 0.51, 0.10}},
  {width = 0.6, shift = -0.02, color = {0.96, 0.84, 0.38}},
}

local on_reserve =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.battery-flat"},
}

local state = defines.train_state
local MOVING = {[state.on_the_path] = true, [state.arrive_signal] = true, [state.arrive_station] = true}
-- An automatic train that stands: it can't move before the game tells of its next state.
local WAITING = {[state.wait_signal] = true, [state.wait_station] = true, [state.no_schedule] = true, [state.no_path] = true,
                 [state.destination_full] = true}
local BRAKING = {[state.arrive_signal] = true, [state.arrive_station] = true, [state.manual_control_stop] = true}

local capacity_cache
local function capacity()
  capacity_cache = capacity_cache or prototypes.item[CHARGE].fuel_value
  return capacity_cache
end

local roof_cache
local function roof_power() -- watts in full sun on Nauvis
  roof_cache = roof_cache or prototypes.mod_data[LOCO].data.roof
  return roof_cache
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
-- `burner` and what it holds now, `before`, if the caller has them already.
local function set_charge(record, joules, burner, before)
  local full = capacity()
  joules = math.min(joules, full)
  local flat = record.flat
  if joules <= full * FLOOR then
    joules, flat = full * FLOOR, true
  elseif joules >= full * FLAT_EXIT then
    flat = false
  end
  burner = burner or record.entity.burner
  local item = flat and FLAT or charge_name(record.level or 0)
  -- An item with energy left is burning: asking the engine for it is slow.
  if item ~= record.item or not (before and before > 0 or burner.currently_burning) then
    burner.currently_burning = item
    record.item = item
    record.entity.custom_status = flat and on_reserve or nil
    record.flat = flat
  end
  burner.remaining_burning_fuel = joules
end

-- What braking gave back since the last visit, `ticks` ago. The train's locomotives share it. `doing` is the train's
-- state in that time.
local function recovered(record, speed, train, doing, ticks)
  local last = record.speed or 0
  record.speed = speed
  if speed >= last then return 0 end
  local braking = BRAKING[doing]
  if not braking and not train.manual_mode then return 0 end
  local weight = train.weight
  -- By hand there is no state to tell braking from rolling, but the brakes slow a train far harder
  -- than friction does (0.5 a carriage against 10).
  if not braking and (last - speed) * weight <= ticks * 1.5 * #train.carriages then return 0 end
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

-- The train's art is drawn longer the closer it runs to north or south, as vanilla's locomotive is (measured).
local function stretch(orientation)
  local along = math.cos(2 * math.pi * orientation)
  return 1 + 0.25 * along * along
end

-- The turn of the picture the game shows for a train: on a 45 degree track it is the one at 35 degrees,
-- which looks like 45 on the slanted view.
local function pictured(orientation)
  local a = orientation * 2 * math.pi
  return math.atan2(math.sin(a) * TILT, math.cos(a)) / (2 * math.pi)
end

-- Where a plug's cable end is on screen, from the train's middle: right and down, in tiles.
local function plug_offset(side, orientation)
  orientation = pictured(orientation)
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
  local kind, orientation = KINDS[post.name], loco.orientation
  -- The game draws a train up to half a tile from its position, unless it faces east or west.
  local at, from = loco.draw_data.position, post.position
  local px, py = plug_offset(side, orientation)
  local a = {x = from.x, y = from.y - TILT * kind.top}
  local b = {x = at.x + px, y = at.y + py}
  local length = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
  local pull = 0.40 * math.min(length, 1.6)
  local east, north = turned(side * PLUG_AXIS.x, PLUG_AXIS.y, pictured(orientation))
  local hook = {}
  for key, point in pairs(kind.hook) do hook[key] = {x = from.x + point.x, y = from.y + point.y} end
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

local FROM, TO = {0, 0}, {0, 0} -- used again for every piece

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
      local from, to = FROM, TO
      from[1], from[2], to[1], to[2] = p.x, p.y + stroke.shift, q.x + ex, q.y + ey + stroke.shift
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
  local at, drawn = loco.position, loco.draw_data.position
  return rendering.draw_sprite
  {
    sprite = LOCO .. "-lights-" .. eighth_of(orientation),
    surface = loco.surface,
    target = {entity = loco, offset = {drawn.x - at.x, drawn.y - at.y}},
    render_layer = "higher-object-under",
  }
end

-- Posts --------------------------------------------------------------------------------------------

-- The gauge shows the train's battery. It blinks while charging and is steady when full. With no power it stays dark.
-- `power` is what the train got in this turn, in joules.
local function show_charge(record, joules, power)
  local share = joules / capacity()
  if power <= 0 and share < 1 then
    destroy(record.gauge)
    record.gauge, record.bars, record.blink = nil, nil, nil
    if record.lights and record.lights.valid then record.lights.visible = false end
    return
  end
  local bars = math.max(1, math.min(4, math.ceil(share * 4)))
  local blink = share >= 1 and 0 or record.strong and power >= record.strong and 15 or 30
  if record.bars == bars and record.blink == blink then return end
  record.bars, record.blink = bars, blink
  if not (record.gauge and record.gauge.valid) then
    record.gauge = rendering.draw_sprite
    {
      sprite = record.entity.name .. "-gauge-" .. bars,
      surface = record.entity.surface,
      target = record.entity,
      render_layer = "object",
    }
  end
  record.gauge.sprite = record.entity.name .. "-gauge-" .. bars
  record.gauge.blink_interval = blink
  if record.lights and record.lights.valid then
    record.lights.visible = true
    record.lights.blink_interval = blink
  end
end

-- The claw at work, or held up by its spring. The post's own picture has it down on its poles.
local function set_claw(record, working)
  if not record.strong then return end -- only a quick post has one
  destroy(record.claw)
  record.claw = nil
  local entity = record.entity
  if not entity.valid then return end
  local claw = KINDS[entity.name].claw
  local what = {surface = entity.surface, target = entity, render_layer = "object"}
  if working then
    what.animation, what.animation_offset = entity.name .. "-working", -(game.tick * claw.speed) % claw.pictures
    record.claw = rendering.draw_animation(what)
  else
    what.sprite = entity.name .. "-ready"
    record.claw = rendering.draw_sprite(what)
  end
end

-- The light of the cans under a claw that rests. The engine would light it in every network, also in one without power.
local function set_light(record)
  local on = not record.hum and record.power.valid and record.power.energy > 0
  if on == (record.light ~= nil) then return end
  destroy(record.light)
  record.light = on and rendering.draw_sprite
  {
    sprite = record.entity.name .. "-lit", surface = record.entity.surface, target = record.entity, render_layer = "object",
  } or nil
end

-- The hum of power flowing: an entity that is there only while it does.
local function set_hum(record, on)
  if on == (record.hum ~= nil and record.hum.valid) then return end
  destroy(record.hum)
  set_claw(record, on)
  record.hum = on and record.entity.surface.create_entity
  {
    name = record.entity.name .. "-hum", position = record.entity.position, create_build_effect_smoke = false,
  } or nil
  if record.hum then record.hum.destructible = false end
end

local function click(record, kind)
  record.entity.surface.play_sound{path = record.entity.name .. "-" .. kind, position = record.entity.position}
end

local function hang_cable(record)
  if record.cable and record.cable.valid then return end
  if not record.claw then set_claw(record, false) end
  record.cable = rendering.draw_sprite
  {
    sprite = record.entity.name .. "-cable",
    surface = record.entity.surface,
    target = record.entity,
    render_layer = "object",
  }
end

-- When to visit something again, `pause` ticks from now at most: each at its own moment, so that trains that stopped
-- together are not all visited together from then on.
local function next_visit(tick, unit, pause) return tick + pause - (tick - unit) % pause end

-- Something has changed for the locomotive: it and its post are visited at their next turn, and it looks for a post
-- if it stands and has none.
local function wake(record)
  record.due, record.search_at, record.waiting = nil, nil, nil
  local post = record.post and storage.charging_posts[record.post]
  if post then post.due = nil end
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
  if loco then
    loco.post = nil
    wake(loco)
  end
  record.due = nil
  destroy(record.lights)
  destroy(record.gauge)
  if record.hum then set_hum(record, false) end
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
  record.cable, record.due = nil, nil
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
  show_charge(record, charge_of(loco), record.power.valid and record.power.energy or 0)
end

-- Where a post looks for trains. Kept out of storage: it is worked out again after a load.
local searches = {}
local function search_of(post, unit)
  local search, at = searches[unit], post.position
  if not search or search.x ~= at.x or search.y ~= at.y then -- new, or moved by another mod
    local reach = post.prototype.get_supply_area_distance(post.quality) + 3 -- the sockets are 2.8 tiles from the middle
    search = {x = at.x, y = at.y, filter = {name = LOCO, area = {{at.x - reach, at.y - reach}, {at.x + reach, at.y + reach}}}}
    searches[unit] = search
  end
  search.filter.force = post.force_index -- it may change hands
  return search.filter
end

local function look_for_train(record, unit)
  local post = record.entity
  local best, best_record, best_side
  for _, loco in pairs(post.surface.find_entities_filtered(search_of(post, unit))) do
    local loco_record = storage.solar_locomotives[loco.unit_number]
    if loco_record and not loco_record.post and parked(loco) then
      local side, distance = socket_in_reach(post, loco)
      if side and (not best or distance < best) then best, best_record, best_side = distance, loco_record, side end
    end
  end
  if best then reach_for(record, best_record, best_side) end
end

-- Moves what the interface holds into the train's battery. Gives whether that is full.
local function charge(record, loco_record)
  local power, burner, full = record.power, loco_record.entity.burner, capacity()
  local before = burner.remaining_burning_fuel
  local given = 0
  if before < full and power.valid then
    local held = power.energy
    given = math.min(held, full - before)
    if given > 0 then
      power.energy = held - given
      set_charge(loco_record, before + given, burner, before)
      before = before + given
    end
  end
  if loco_record.charging then recharge.charged(loco_record, full, given > 0) end
  show_charge(record, before, given)
  set_hum(record, given > 0 and before < full)
  if record.strong then set_light(record) end
  return before >= full
end

-- Bookkeeping --------------------------------------------------------------------------------------

-- The records again, in UPDATE_TICKS lists: those whose turn comes in the same tick.
local function new_turns()
  local turns = {}
  for i = 0, UPDATE_TICKS - 1 do turns[i] = {} end
  return turns
end

-- One that comes with a charge, as an upgraded or a cloned one, keeps it.
local function add_locomotive(entity)
  local unit = entity.unit_number
  local record = storage.solar_locomotives[unit] or {entity = entity}
  storage.solar_locomotives[unit] = record
  storage.locomotive_turns[unit % UPDATE_TICKS][unit] = record
  script.register_on_object_destroyed(entity)
  wake(record)
  record.level = traction_of(entity.force)
  if not entity.burner.currently_burning then
    record.flat, record.item = nil, nil
    set_charge(record, capacity() * START)
  end
end

-- A post just built makes an interface of its own, even if there is one in its place: that belongs to the post it is an
-- upgrade of, and goes with it at the end of the tick, or is the clone of one (see lib.events). Only a post that stood
-- there before takes the one it finds.
local function add_post(entity, new)
  local unit = entity.unit_number
  local record = storage.charging_posts[unit] or {entity = entity}
  storage.charging_posts[unit] = record
  storage.post_turns[unit % UPDATE_TICKS][unit] = record
  local kind = KINDS[entity.name]
  if not (record.power and record.power.valid) then
    record.power = not new and entity.surface.find_entity(kind.power, entity.position) or entity.surface.create_entity
    {
      name = kind.power, position = entity.position, force = entity.force, create_build_effect_smoke = false,
    }
    record.power.destructible = false
  end
  if kind.strong then
    record.strong = kind.strong * prototypes.entity[kind.power].electric_energy_source_prototype.get_input_flow_limit() * UPDATE_TICKS
  end
  script.register_on_object_destroyed(entity)
  if not record.lines then hang_cable(record) end
  if not (record.loco or record.lines) then look_for_train(record, unit) end
end

local function remove_post(unit)
  local record = storage.charging_posts[unit]
  if not record then return end
  unplug(record)
  clear_cable(record) -- it may have been on its way back
  destroy(record.power)
  searches[unit] = nil
  storage.charging_posts[unit] = nil
  storage.post_turns[unit % UPDATE_TICKS][unit] = nil
  swinging_cables()[unit] = nil
end

local function remove_locomotive(unit)
  local record = storage.solar_locomotives[unit]
  if not record then return end
  local post = record.post and storage.charging_posts[record.post]
  if post then unplug(post) end
  storage.solar_locomotives[unit] = nil
  storage.locomotive_turns[unit % UPDATE_TICKS][unit] = nil
end

local function swing_cables(tick)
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
        look_for_train(record, unit)
      elseif progress == 1 or in_view(tick, record.entity.surface_index, record.path.a) then -- it always lands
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
  -- Afresh, with every record: one whose entity is gone is dropped at its turn.
  storage.locomotive_turns, storage.post_turns = new_turns(), new_turns()
  for unit, record in pairs(storage.solar_locomotives) do storage.locomotive_turns[unit % UPDATE_TICKS][unit] = record end
  local hums = {} -- the posts' own, by place
  local function place(hum) return hum.surface_index .. ":" .. hum.position.x .. ":" .. hum.position.y end
  for unit, record in pairs(storage.charging_posts) do
    storage.post_turns[unit % UPDATE_TICKS][unit] = record
    if record.hum and record.hum.valid then hums[place(record.hum)] = record.hum end
  end
  for _, surface in pairs(game.surfaces) do
    -- Up to 0.14.0 a post cloned while it charged left a hum behind for good, even right over its own.
    for _, hum in pairs(surface.find_entities_filtered{name = HUMS}) do
      if hums[place(hum)] ~= hum then hum.destroy() end
    end
    for _, loco in pairs(surface.find_entities_filtered{name = LOCO}) do add_locomotive(loco) end
    for _, post in pairs(surface.find_entities_filtered{name = NAMES}) do add_post(post, false) end
  end
end

-- A train that stands tells the free posts round it to look for trains, the quick ones first.
local round = {name = NAMES, area = {{0, 0}, {0, 0}}}
local widest -- how far from a train's middle a post can reach it, at the best quality
local function call_posts(loco_record)
  if not widest then
    widest = 0
    for _, name in ipairs(NAMES) do
      for _, quality in pairs(prototypes.quality) do
        widest = math.max(widest, prototypes.entity[name].get_supply_area_distance(quality))
      end
    end
    widest = widest + 3 -- the sockets are 2.8 tiles from the middle
  end
  local loco = loco_record.entity
  local at, area = loco.position, round.area
  area[1][1], area[1][2], area[2][1], area[2][2] = at.x - widest, at.y - widest, at.x + widest, at.y + widest
  round.force = loco.force_index
  local posts = loco.surface.find_entities_filtered(round)
  if not posts[1] then return end
  for _, name in ipairs(NAMES) do
    for _, post in ipairs(posts) do
      local unit = post.unit_number
      local record = storage.charging_posts[unit]
      if record and not record.loco and not record.lines and (not NAMES[2] or post.name == name) then
        look_for_train(record, unit)
        if loco_record.post then return end
      end
    end
  end
end

-- What is the same for many locomotives, worked out once a second: the watts of a roof by surface, and the level of
-- electric traction by force. In storage, as a player who joins has to go on with the same numbers.
local function this_second(tick)
  local second, now = math.floor(tick / 60), storage.locomotive_second
  if not now or now.second ~= second then
    now = {second = second, roofs = {}, levels = {}}
    storage.locomotive_second = now
  end
  return now
end

local function visit(record, unit, tick, now)
  local loco = record.entity
  local surface_index, force_index = loco.surface_index, loco.force_index
  local roof, level = now.roofs[surface_index], now.levels[force_index]
  if not roof then
    local surface = loco.surface
    roof = roof_power() * sunlight.daylight(surface) * sunlight.strength(surface)
    now.roofs[surface_index] = roof
  end
  if not level then
    level = traction_of(loco.force)
    now.levels[force_index] = level
  end
  record.level = level
  local ticks = tick - (record.seen or tick - UPDATE_TICKS)
  record.seen = tick
  local train, burner, speed = loco.train, loco.burner, math.abs(loco.speed)
  local doing, before = train.state, burner.remaining_burning_fuel
  set_charge(record, before + roof * ticks / 60 + recovered(record, speed, train, doing, ticks), burner, before)
  record.waiting = speed == 0 and WAITING[doing] or nil
  record.due = next_visit(tick, unit, record.waiting and REST_TICKS or (speed == 0 or MOVING[doing]) and DRIVE_TICKS or UPDATE_TICKS)
  if speed > 0 then
    record.search_at = nil
    recharge.look(record, before, capacity(), tick)
  elseif not record.post and tick >= (record.search_at or 0) and next(storage.charging_posts) then
    record.search_at = tick + SEARCH_AGAIN + unit % SEARCH_AGAIN
    call_posts(record)
  end
end

local function update_locomotives(turn, tick)
  local now
  for unit, record in pairs(turn) do
    if tick >= (record.due or 0) then
      if record.entity.valid then
        now = now or this_second(tick)
        visit(record, unit, tick, now)
      else
        remove_locomotive(unit)
      end
    end
  end
end

local function update_posts(turn, tick)
  local locomotives, swinging = storage.solar_locomotives, swinging_cables()
  for unit, record in pairs(turn) do
    if tick >= (record.due or 0) then
      if not record.entity.valid then
        remove_post(unit)
      elseif record.loco then
        local loco_record = locomotives[record.loco]
        if loco_record and loco_record.entity.valid and (loco_record.waiting or parked(loco_record.entity)) then
          if not swinging[unit] and charge(record, loco_record) and loco_record.waiting then
            record.due = next_visit(tick, unit, REST_TICKS)
          end
        else
          unplug(record)
        end
      else
        record.due = next_visit(tick, unit, REST_TICKS) -- a free post has nothing to do: trains call it
        if record.strong then set_light(record) end
      end
    end
  end
end

local function update(event)
  if not storage.locomotive_turns then rebuild() end -- a save from before the turns, at the same mod version
  local tick = event.tick
  local turn = tick % UPDATE_TICKS
  update_locomotives(storage.locomotive_turns[turn], tick)
  update_posts(storage.post_turns[turn], tick)
  swing_cables(tick)
end

-- A train that sets off is let go at once, not at the next visit. One that starts to brake has its speed noted, and
-- gets its energy when it is done.
local function train_changed_state(event)
  local train, before = event.train, event.old_state
  local now, solar = train.state, false
  for _, movers in pairs(train.locomotives) do
    for _, loco in pairs(movers) do
      local record = storage.solar_locomotives[loco.unit_number]
      if record then
        solar = true
        wake(record)
        local post = MOVING[now] and record.post and storage.charging_posts[record.post]
        if post then unplug(post) end
        if BRAKING[before] then
          local gain = recovered(record, math.abs(train.speed), train, before, 0)
          if gain > 0 then set_charge(record, charge_of(loco) + gain) end
        elseif BRAKING[now] then
          record.speed = math.abs(train.speed)
        end
      end
    end
  end
  if solar then recharge.train_changed_state(train) end
end

-- Coupled or parted: a train that ran by itself may be driven by hand now.
local function train_created(event)
  for _, movers in pairs(event.train.locomotives) do
    for _, loco in pairs(movers) do
      local record = storage.solar_locomotives[loco.unit_number]
      if record then wake(record) end
    end
  end
end

local lib = {traction_of = traction_of} -- for scripts/bonuses.lua

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

local ours = {[LOCO] = true}
for _, kind in ipairs(POSTS) do ours[kind.name], ours[kind.power], ours[kind.hum] = true, true, true end
lib.events = built.events(ours, function(entity, event)
  if entity.name == LOCO then
    add_locomotive(entity)
  elseif KINDS[entity.name] then
    add_post(entity, true)
  elseif event.name == defines.events.on_entity_cloned then
    entity.destroy() -- a hidden part of a post: the cloned post gets its own
  end
end)
lib.events[defines.events.on_train_changed_state] = train_changed_state
lib.events[defines.events.on_train_created] = train_created
lib.events[defines.events.on_train_schedule_changed] = function(event)
  for _, movers in pairs(event.train.locomotives) do
    for _, loco in pairs(movers) do
      if storage.solar_locomotives[loco.unit_number] then return recharge.schedule_changed(event.train) end
    end
  end
end
lib.events[defines.events.on_object_destroyed] = function(event)
  -- Other mods' objects come here too, and a drawing or a train can have the number of a post.
  if event.type ~= defines.target_type.entity then return end
  remove_post(event.useful_id)
  remove_locomotive(event.useful_id)
end

-- Another mod moved a post: its interface comes along, and it lets go of its train, which may be out of reach now.
lib.events[defines.events.script_raised_teleported] = function(event)
  local post = event.entity
  local record = KINDS[post.name] and storage.charging_posts[post.unit_number]
  if not record then return end
  unplug(record)
  clear_cable(record) -- at once: its way back starts from the old place
  swinging_cables()[post.unit_number] = nil
  hang_cable(record)
  if record.power.valid then record.power.teleport(post.position) end
  look_for_train(record, post.unit_number)
end

lib.events[defines.events.on_tick] = update

return lib
