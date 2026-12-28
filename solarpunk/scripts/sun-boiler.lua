-- The sun boiler: its speed follows the sunlight where the platform is, and its window shows the water.
--
-- A crafting machine's speed can't be written, but its progress can. The boiler's recipe runs at the
-- speed for the strongest sun it can use, and each visit takes back the part of the progress that the
-- light since the last one didn't pay for. Measured in 2.1.25: exact from 10% to 100%.

local built = require("scripts.built")
local queue = require("scripts.queue")

local NAME, ENGINE = "solarpunk-sun-boiler", "solarpunk-steam-thruster"
local FULL = 600 -- the sunlight, in percent, that the recipe's full speed stands for: Vulcanus's
local LEAST = 0.001 -- the progress always left: at 0 the game drops the craft, and its water with it
local UPDATE_TICKS, ROUND = 5, 3 -- every boiler is looked at once in ROUND updates
-- The window in the sprite, in tiles from the boiler's centre, and the pictures' scales in it.
local X, TOP, HEIGHT, SPRITE = -0.531, 1.516, 0.5, 0.281
local AMBER = {0.3, 0.12, 0.015, 0.5} -- the water lit by the working boiler
local BUBBLES = {1, 0.75, 0.4, 0.6}
local STEPS = 32 -- the level moves a pixel at a time

local working = defines.entity_status.working
local green = defines.entity_status_diode.green

-- Sunlight where a platform is, in percent. On the way it slides from one planet's to the next's.
local function sunlight(platform)
  local place, way = platform.space_location, platform.space_connection
  if way then
    local from, to = way.from.solar_power_in_space, way.to.solar_power_in_space
    return from + (to - from) * (platform.distance or 0.5)
  end
  place = place or platform.last_visited_space_location
  return place and place.solar_power_in_space or 0
end

-- Ticks of one craft at full speed: 120, and more with Krastorio 2.
local craft_cache
local function craft_ticks()
  craft_cache = craft_cache or prototypes.recipe["solarpunk-sun-boiling"].energy * 60
  return craft_cache
end

-- What every boiler of one step shares: the tick, and the light at each platform, worked out once.
local now, light = 0, {}

local function draw(record)
  local boiler = record.boiler
  local function part(kind, name, layer, x, y)
    return rendering["draw_" .. kind]
    {
      [kind] = NAME .. "-" .. name, surface = boiler.surface, target = {entity = boiler, offset = {X, TOP + SPRITE}},
      x_scale = x, y_scale = y, render_layer = layer, visible = false,
    }
  end
  record.parts =
  {
    glass = part("sprite", "glass", "lower-object-above-shadow", 1.08, 0.78),
    steam = part("animation", "steam", "lower-object-above-shadow", 0.5, 0.5),
    water = part("sprite", "water", "lower-object-overlay", 0.56, 1.2),
    bubbles = part("animation", "bubbles", "object-under", 0.5, 0.5),
  }
  record.parts.bubbles.color = BUBBLES
  record.step, record.lit = nil, nil
end

local function erase(record)
  for _, part in pairs(record.parts or {}) do
    if part.valid then part.destroy() end
  end
end

local function redraw(record)
  erase(record)
  draw(record)
end

local function show(record, works)
  local boiler = record.boiler
  local step = math.floor(math.min(1, boiler.get_fluid_count("water") / record.capacity) * STEPS + 0.5)
  if step == record.step and works == record.lit then return end
  for _, part in pairs(record.parts) do
    if not part.valid then
      redraw(record)
      break
    end
  end
  local parts = record.parts
  if works ~= record.lit then
    parts.steam.visible, parts.glass.visible = works, not works
    parts.water.sprite = NAME .. (works and "-water-lit" or "-water")
    parts.water.color = works and AMBER or prototypes.fluid["water"].base_color
  end
  parts.water.visible, parts.bubbles.visible = step > 0, works and step > 0
  local target = {entity = boiler, offset = {X, TOP + HEIGHT * (1 - step / STEPS) + SPRITE}}
  parts.water.target, parts.bubbles.target = target, target
  record.step, record.lit = step, works
end

local function visit(record)
  local boiler = record.boiler
  if not boiler.valid then return false end
  if not record.parts.glass.valid then redraw(record) end -- another mod or a command cleared the gauge
  local works = boiler.status == working
  local ticks, sun = now - record.tick
  record.tick = now
  if works then
    sun = light[record.place]
    if not sun then
      sun = record.platform and sunlight(record.platform) or 0
      light[record.place] = sun
    end
  end
  if works and record.lit then
    -- What the light didn't pay for, taken back now or, at the start of a craft, next time.
    local owed = record.owed + (1 - math.min(1, sun / FULL)) * ticks * record.speed / craft_ticks()
    local progress = boiler.crafting_progress
    local take = math.min(owed, progress - LEAST)
    if take > 0 then boiler.crafting_progress = progress - take end
    record.owed = math.min(1, owed - take)
  end
  -- Its light is the reason it is fast or slow, so say so.
  local percent = works and math.floor(sun + 0.5) or nil
  if percent ~= record.sun then
    boiler.custom_status = percent and {diode = green, label = {"solarpunk.boiler-sunlight", tostring(percent)}} or nil
    record.sun = percent
  end
  show(record, works)
end

-- storage.sun_boilers: a queue of records, by the boiler's unit number
local function add(boiler)
  local boilers, unit = storage.sun_boilers, boiler.unit_number
  if boilers.index[unit] then return end
  -- A boiler never changes surface or quality, so these are asked once.
  local surface = boiler.surface
  local record =
  {
    boiler = boiler, tick = game.tick, owed = 0, capacity = boiler.get_fluid_capacity(1),
    speed = boiler.crafting_speed, platform = surface.platform, place = surface.index,
  }
  now, light = game.tick, {}
  draw(record)
  queue.add(boilers, unit, record)
  visit(record)
end

local function rebuild()
  for _, record in pairs(storage.sun_boilers and storage.sun_boilers.list or {}) do erase(record) end
  storage.sun_boilers = queue.new()
  if not prototypes.entity[NAME] then return end -- only with Space Age
  for _, surface in pairs(game.surfaces) do
    for _, boiler in pairs(surface.find_entities_filtered{name = NAME}) do add(boiler) end
  end
end

-- In 0.25.0 a steam thruster began to push two and a half times as hard. Ships with two or four turrets that had come through before
-- were often lost at the new speed (tried with a save of 0.21.0), so whoever has such engines is told once.
local function tell(old)
  if not old or helpers.compare_versions(old, "0.25.0") >= 0 or not prototypes.entity[ENGINE] then return end
  local fly = {}
  for _, surface in pairs(game.surfaces) do
    if surface.platform then
      for _, engine in pairs(surface.find_entities_filtered{name = ENGINE}) do fly[engine.force_index] = engine.force end
    end
  end
  for _, force in pairs(fly) do force.print({"solarpunk.steam-thrusters-stronger"}) end
end

local lib = {}

lib.on_init = rebuild

function lib.on_configuration_changed(event)
  rebuild()
  local ours = event.mod_changes[script.mod_name]
  tell(ours and ours.old_version)
end

lib.events = built.events(NAME, function(entity)
  if entity.name ~= NAME then return end
  if storage.sun_boilers then add(entity) else rebuild() end
end)

-- The boiler's created_effect: it also reports the boilers another mod builds without telling anyone.
lib.events[defines.events.on_script_trigger_effect] = function(event)
  local boiler = event.effect_id == NAME and event.target_entity
  if not (boiler and boiler.valid) then return end
  if storage.sun_boilers then add(boiler) else rebuild() end
end

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function()
    local boilers = storage.sun_boilers
    if not (boilers and boilers.list[1]) then return end
    now, light = game.tick, {}
    queue.step(boilers, queue.share(boilers, ROUND), visit)
  end,
}

return lib
