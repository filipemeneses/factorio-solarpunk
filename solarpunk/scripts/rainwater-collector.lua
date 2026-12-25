-- The rainwater collector's gauge: a window like the vanilla storage tank's that fills to the real
-- water level. The engine draws fluid windows only for storage tanks and pipes, and a collector is a
-- crafting machine (a fixed recipe makes its water), so this script draws the water behind the
-- see-through glass in the collector's sprite, in render layers just below buildings: a fill in the
-- water's colour, and light streaks that rise while water flows. Each gauge has its turn every 10 ticks, a fifth
-- of them at a time, and in a big field a little less often: 300 a second at most. A gauge that nobody sees rests.

local built = require("scripts.built")
local in_view = require("scripts.in-view")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")

local NAME = "solarpunk-rainwater-collector"
local UPDATE_TICKS, ROUND = 2, 5
local PER_UPDATE = 10
-- The window in the sprite, in tiles from the collector's centre. It is the tank's size.
local WIDTH, BOTTOM, HEIGHT = 0.3125, 0.5, 0.5
local STEPS = 32 -- the window's height in pixels: the level moves one pixel at a time
local STREAK_SPEED = 32 / 120 -- animation_speed of solarpunk-rainwater-gauge-flow, in frames per tick
local STREAK_FRAMES = 32

-- Start or stop the streaks without a jump: go on from the frame shown now.
local function set_flowing(gauge, flowing)
  local moved = game.tick * STREAK_SPEED
  local frame = gauge.flow.animation_offset + (gauge.flowing and moved or 0)
  gauge.flowing = flowing
  gauge.flow.animation_speed = flowing and 1 or 0
  gauge.flow.animation_offset = (frame - (flowing and moved or 0)) % STREAK_FRAMES
end

local function update(gauge)
  local collector = gauge.collector
  local step = math.floor(collector.get_fluid_count() / gauge.capacity * STEPS + 0.5)
  if step ~= gauge.step then
    gauge.step = step
    local height = step / STEPS * HEIGHT
    for _, part in pairs{gauge.water, gauge.flow} do
      part.visible = step > 0
      if step > 0 then
        part.sprite_height = height
        part.target = {entity = collector, offset = {0, BOTTOM - height / 2}}
      end
    end
  end
  -- A full collector stops making water, so its streaks rest.
  local flowing = collector.status == defines.entity_status.working
  if flowing ~= gauge.flowing then set_flowing(gauge, flowing) end
end

local function erase(gauge)
  for _, part in pairs{gauge.water, gauge.flow} do
    if part.valid then part.destroy() end
  end
end

-- Draws a gauge's water and streaks, empty: update() then sets the level. The render objects vanish
-- with their collector.
local function draw(gauge)
  local collector, water = gauge.collector, prototypes.fluid["water"]
  gauge.step, gauge.flowing = 0, true
  gauge.water = rendering.draw_sprite
  {
    sprite = "solarpunk-rainwater-gauge-water",
    tint = water.base_color,
    surface = collector.surface,
    target = collector,
    sprite_width = WIDTH,
    render_layer = "lower-object-overlay",
    visible = false,
  }
  gauge.flow = rendering.draw_animation
  {
    animation = "solarpunk-rainwater-gauge-flow",
    tint = water.flow_color,
    surface = collector.surface,
    target = collector,
    sprite_width = WIDTH,
    render_layer = "object-under",
    visible = false,
  }
end

-- storage.rainwater: a queue of gauges, by the collector's unit number
local function add(collector)
  local gauges, unit = storage.rainwater, collector.unit_number
  if gauges.index[unit] then return end
  local gauge = {collector = collector, capacity = collector.get_fluid_capacity(1)}
  draw(gauge)
  queue.add(gauges, unit, gauge)
  update(gauge)
end

local function visit(gauge)
  local collector = gauge.collector
  if not collector.valid then return false end
  if not in_view(game.tick, collector.surface_index, collector.position) then return end
  if not (gauge.water.valid and gauge.flow.valid) then -- another mod or a command cleared them
    erase(gauge)
    draw(gauge)
  end
  update(gauge)
end

local function rebuild()
  local old = storage.rainwater_gauges or {} -- up to 0.0.12
  for _, gauge in pairs(storage.rainwater and storage.rainwater.list or old) do
    erase(gauge)
  end
  storage.rainwater_gauges = nil
  storage.rainwater = queue.new()
  for _, surface in pairs(game.surfaces) do
    for _, collector in pairs(surface.find_entities_filtered{name = NAME}) do add(collector) end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(NAME, function(entity)
  if entity.name ~= NAME then return end
  if storage.rainwater then add(entity) else rebuild() end
end)

lib.on_nth_tick = own_turn(UPDATE_TICKS, 1, function(event)
  if not storage.rainwater then return rebuild() end
  local part = queue.part(storage.rainwater, math.floor(event.tick / UPDATE_TICKS), ROUND)
  queue.step(storage.rainwater, math.min(part, PER_UPDATE), visit)
end)

return lib
