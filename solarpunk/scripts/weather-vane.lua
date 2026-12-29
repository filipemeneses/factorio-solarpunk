-- The weather vane reads the weather where it stands and sends it to the circuit network: the wind all wind machines
-- share, as strong as it blows on this planet (scripts/wind.lua), the daylight, and the pollution in its chunk. It tells what is true now, and forecasts
-- nothing. The game sends no signal for 0, and a circuit condition reads that as 0.
--
-- It is a constant combinator whose values this sets once a second. A vane can't be opened, nor take the settings of
-- another combinator: anything set by hand would be gone a second later.
--
-- Its arrow points into the wind, against the way the game's smoke drifts, and its cups spin with the wind's strength.
-- Both are drawings, moved only where a player may see them.

local built = require("scripts.built")
local in_view = require("scripts.in-view")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local sunlight = require("scripts.sunlight")
local wind = require("scripts.wind")

local NAME = "solarpunk-weather-vane"
local WIND, DAYLIGHT, POLLUTION = "solarpunk-signal-wind", "solarpunk-signal-daylight", "solarpunk-signal-pollution"
local UPDATE_TICKS, TURN = 10, 8 -- see scripts/own-turn.lua
local ROUND = 6 -- updates for every vane to have its turn: a second
local CUP_FRAMES = 12
local SPIN = 0.7 -- frames a tick in full wind: about 1.2 turns a second
local PARTS = {"cups_shadow", "vane_shadow", "cups", "vane"}

-- storage.vanes: a queue of {entity, cups, vane and their shadows = drawings, speed = frames a tick of the cups,
-- offset = theirs, share = how much of the wind its planet gets}, by unit number

local function erase(record)
  for _, part in pairs(PARTS) do
    if record[part] and record[part].valid then record[part].destroy() end
  end
end

local function draw(record)
  local entity = record.entity
  for _, part in pairs(PARTS) do
    record[part] = rendering.draw_animation
    {
      animation = NAME .. "-" .. part:gsub("_", "-"),
      surface = entity.surface,
      -- Just before the post, or it could be drawn on top. "object", so taller things in front still cover it.
      target = {entity = entity, offset = {0, part:find("vane") and 0.02 or 0.01}},
      render_layer = "object",
      animation_speed = 0,
    }
  end
  record.speed = 0
end

-- The one section a vane sends from. A blueprint someone edited, or another mod, may have given it others, or put it in a
-- logistic group: that is left, not written to, or every other member of the group would change too.
local function own_section(behavior)
  local section = behavior.get_section(1)
  if section and behavior.sections_count == 1 and section.group == "" and section.active and section.multiplier == 1 then
    return section
  end
  for i = behavior.sections_count, 1, -1 do behavior.remove_section(i) end
  return behavior.add_section()
end

local function sends(section, values)
  if section.filters_count ~= #values then return false end
  for i, value in ipairs(values) do
    local slot = section.get_slot(i)
    if not slot.value or slot.value.name ~= value[1] or slot.min ~= value[2] then return false end
  end
  return true
end

-- strength, here and below: the wind now, on Nauvis
local function send(record, strength)
  local entity = record.entity
  local surface = entity.surface
  local now_wind = math.floor(strength * record.share * 100 + 0.5)
  local now_daylight = math.floor(sunlight.daylight(surface) * 100 + 0.5)
  local pollutant = surface.pollutant_type
  local now_pollution = pollutant and math.floor(surface.get_pollution(entity.position) + 0.5) or 0
  local behavior = entity.get_or_create_control_behavior()
  if not behavior.enabled then behavior.enabled = true end
  local section = own_section(behavior)
  local values = {{WIND, now_wind}, {DAYLIGHT, now_daylight}, {POLLUTION, now_pollution}}
  if sends(section, values) then return end
  local filters = {}
  for i, value in ipairs(values) do
    filters[i] = {value = {type = "virtual", name = value[1], quality = "normal"}, min = value[2]}
  end
  section.filters = filters
end

-- Turns the arrow and sets the speed of the cups.
local function move(record, tick, strength)
  local entity = record.entity
  local surface = entity.surface
  if not in_view(tick, surface.index, entity.position) then return end
  strength = math.min(1, strength * record.share) -- a faster picture of the cups would seem to flicker
  -- Gusts: it swings a little, more in a stronger wind, each vane in its own time.
  local own = entity.unit_number * 1.7
  local gust = (math.sin(tick / 47 + own) + 0.6 * math.sin(tick / 19 + own * 2)) * 0.018 * strength
  local way = (surface.wind_orientation + 0.5 + gust) % 1
  record.vane.orientation, record.vane_shadow.orientation = way, way
  -- The picture is speed * tick + offset, so a new speed needs a new offset, or the cups would jump.
  local speed = math.floor(SPIN * strength * 50 + 0.5) / 50
  if speed ~= record.speed then
    local offset = (record.offset + tick * (record.speed - speed)) % CUP_FRAMES
    record.offset, record.speed = offset, speed
    for _, part in pairs({record.cups, record.cups_shadow}) do
      part.animation_speed = speed
      part.animation_offset = offset -- last: the game shifts it when the speed changes
    end
  end
end

local function add(entity)
  local id = entity.unit_number
  if storage.vanes.index[id] then return end
  local record = {entity = entity, offset = 0, share = wind.share(entity.surface)}
  entity.operable = false
  draw(record)
  queue.add(storage.vanes, id, record)
  send(record, wind.strength(game.tick))
end

local function rebuild()
  for _, record in pairs(storage.vanes and storage.vanes.list or {}) do erase(record) end
  storage.vanes = queue.new()
  for _, surface in pairs(game.surfaces) do
    for _, vane in pairs(surface.find_entities_filtered{name = NAME}) do add(vane) end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(NAME, function(entity)
  if storage.vanes then add(entity) else rebuild() end
end)

lib.on_nth_tick = own_turn.add(UPDATE_TICKS, TURN, function(event)
  local vanes = storage.vanes
  if not (vanes and vanes.list[1]) then return end
  local tick, strength = event.tick, wind.strength(event.tick)
  queue.step(vanes, queue.share(vanes, ROUND), function(record)
    if not record.entity.valid then return false end -- its drawings went with it
    send(record, strength)
  end)
  for _, record in pairs(vanes.list) do
    if record.entity.valid and record.vane.valid then move(record, tick, strength) end
  end
end)

return lib
