-- The solar foundries' electric coils (prototypes/compat/solar-foundry.lua). By day a solar foundry melts with sunlight alone. While the sun is
-- away, its coils go on in its place wherever a pole reaches it. Without power it rests until the morning.
--
-- What draws the power is a hidden part under each foundry. While the foundry melts without the sun, it draws what the game's foundry would with
-- the same modules, and nothing at any other time: then the game doesn't even update it. Its buffer holds one tick's worth, so its charge is the share of that power the network can
-- spare. Measured in 2.1.28: 0.25 at a quarter of the power, 1 at all of it or more. The foundry works that share of the turns, so it
-- slows down with its network as every machine does.
--
-- scripts/solar-furnace.lua keeps the foundries with the other solar furnaces' suns and turns, and has each looked at here once in every turn
-- without full sun: at night, or under a weak sun. One with work and all its power is only looked at every second time. In full sun nothing is
-- looked at.

local built = require("scripts.built")

local FOUNDRY = "solarpunk-solar-foundry"
local COILS = FOUNDRY .. "-coils"
local FULL = 0.99 -- of the power: enough to work all the time

-- The coils are red hot for as long as they draw power, by day too, and the lenses above them stand still without light. Both take a second, in
-- HEATS pictures of PACE ticks each. PICTURES: which animation begins it, which ends it, and how the game lights it.
local HEATS, PACE = 8, 8
local PICTURES = {{on = FOUNDRY .. "-rests", off = FOUNDRY .. "-stirs", light = "occluder"}, {on = FOUNDRY .. "-heats", off = FOUNDRY .. "-cools", light = "glow"}}
local LONG = 100 -- pictures of the animation that heats up: it stays hot until the foundry is looked at again

local coils = {}

local NIGHT = {diode = defines.entity_status_diode.yellow, label = {"solarpunk.waiting-for-sunlight-or-power"}}
local LOW = {diode = defines.entity_status_diode.yellow, label = {"entity-status.low-power"}}

local full
local function full_power() -- joules a tick, without modules
  full = full or prototypes.entity[COILS].get_max_energy_usage()
  return full
end

-- storage.foundry_coils: the hidden part of each foundry, by the foundry's registration number
local function part_of(foundry)
  storage.foundry_coils = storage.foundry_coils or {}
  local id = script.register_on_object_destroyed(foundry)
  local part = storage.foundry_coils[id]
  if not (part and part.valid) then -- built twice: keep what it has
    part = foundry.surface.create_entity{name = COILS, position = foundry.position, force = foundry.force, create_build_effect_smoke = false}
    part.destructible = false
  end
  part.disabled_by_script = true
  storage.foundry_coils[id] = part
  return part
end

-- What scripts/solar-furnace.lua keeps of a foundry: {entity, part, draws = whether it draws power, rate = how much then, in joules a tick,
-- share = the share of that the network gave when it last drew any, shows = what its status says, or "" while it works, pictures = what lies over it while
-- its coils are red hot, warms = whether they still heat up}
function coils.record(foundry)
  return {entity = foundry, part = part_of(foundry), draws = false}
end

-- Before all records are made anew
function coils.forget(record)
  for _, picture in pairs(record.pictures or {}) do picture.destroy() end
  record.pictures = nil
end

local function glow(record, on)
  local start = 0.5 - game.tick / PACE -- the first picture now
  record.warms = on or nil
  if on then
    record.pictures = {}
    for i, picture in ipairs(PICTURES) do
      record.pictures[i] = rendering.draw_animation
      {
        animation = picture.on, animation_speed = 1 / PACE, animation_offset = start % LONG, light_mode = picture.light,
        surface = record.entity.surface, target = record.entity, render_layer = "object",
      }
    end
    return
  end
  for i, hot in pairs(record.pictures or {}) do
    if hot.valid then
      hot.animation = PICTURES[i].off
      hot.animation_speed, hot.animation_offset = 1 / PACE, start % (HEATS - 1)
      hot.time_to_live = (HEATS - 1) * PACE - PACE / 2
    end
  end
  record.pictures = nil
end

local function stay_hot(record)
  record.warms = nil
  for _, hot in pairs(record.pictures or {}) do
    if hot.valid then hot.animation_speed, hot.animation_offset = 0, HEATS - 1 end
  end
end

-- While it is off, the game leaves the part alone, and the network still fills its buffer. That tells that there is power.
local function draw(record, on)
  if on then
    local rate = full_power() * math.max(0.2, 1 + record.entity.consumption_bonus)
    if record.rate ~= rate then
      record.rate = rate
      record.part.electric_buffer_size, record.part.power_usage = rate, rate
    end
  end
  if record.draws ~= on then
    record.draws = on
    record.part.disabled_by_script = not on
    glow(record, on)
  elseif record.warms then
    stay_hot(record)
  end
end

local function show(record, shows, status)
  if record.shows == shows then return end
  record.shows = shows
  record.entity.disabled_by_script = status ~= nil
  record.entity.custom_status = status
end

-- Sun for the coming turn, or if not, power. `its_turn(unit, second, share)` tells whether this turn is one of that share of all turns, and
-- `resting` is what a foundry says that has to wait for its turn in weak sunlight, nil at night.
function coils.look(record, sun, resting, its_turn, unit, second)
  if record.steady and not sun then
    record.steady = nil
    return
  end
  local foundry, part = record.entity, record.part
  if not part.valid then
    if record.draws then glow(record, false) end
    part = part_of(foundry)
    record.part, record.draws, record.rate, record.share = part, false, nil, nil
  end
  local energy = part.energy
  if record.draws then record.share = energy / record.rate end
  if sun then
    record.steady = nil
    draw(record, false)
    return show(record, "")
  end
  if energy == 0 then
    draw(record, false)
    if resting then return show(record, "weak", resting) else return show(record, "night", NIGHT) end
  end
  local share = record.share or 1
  -- A foundry that is paused in the middle of its work wants power, so that its share can be seen.
  local busy
  if record.shows == "" then busy = foundry.status == defines.entity_status.working else busy = foundry.is_crafting() end
  draw(record, busy)
  if not busy then record.share = nil end
  record.steady = busy and record.share and share > FULL or nil
  if share > FULL or its_turn(unit, second, share) then show(record, "") else show(record, "low", LOW) end
end

if not prototypes.entity[FOUNDRY] then return coils end

-- The foundries themselves come from scripts/solar-furnace.lua. A cloned foundry gets a part of its own, so a cloned part goes.
coils.events = built.events(COILS, function(part, event)
  if event.name == defines.events.on_entity_cloned then part.destroy() end
end)

-- Another mod moved the foundry: its part comes along.
coils.events[defines.events.script_raised_teleported] = function(event)
  local foundry = event.entity
  if foundry.name ~= FOUNDRY or not storage.foundry_coils then return end
  local part = storage.foundry_coils[script.register_on_object_destroyed(foundry)]
  if part and part.valid then part.teleport(foundry.position) end
end

coils.events[defines.events.on_object_destroyed] = function(event)
  local parts = storage.foundry_coils
  local part = parts and parts[event.registration_number]
  if not part then return end
  if part.valid then part.destroy() end
  parts[event.registration_number] = nil
end

return coils
