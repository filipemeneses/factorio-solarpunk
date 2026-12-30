-- Bicycle: an early vehicle with no fuel, a small basket and no gun. It is quicker than walking
-- anywhere, and quick on floors: the script (scripts/bicycle.lua) doubles its drag on rough ground.
--
-- A car hides its driver and has one picture, so there are three prototypes: the parked bicycle, which
-- is the item's, the ridden one, with the rider pedalling, and one lying on its side, for a rider who
-- jumps off at speed. The script swaps them as a player gets on and off. The
-- ridden one's 8 frames are a turn of the cranks and advance with the distance it covers.
--
-- Measured top speeds (km/h): grass 39, gravel path 62, stone path 67, concrete 79. Walking is 32.
-- A legendary one: 73, 116, 125 and 147.
--
-- Art and sounds: factorio-art examples/bicycle (bicycle.py, make_sheets.py, sound/make_sounds.py). The
-- script plays the sounds of getting on and off and of crashes. The frame has the rider's colour. The rider is Wube's own model of the engineer, under
-- CC BY-NC 4.0: see graphics/entity/solarpunk-bicycle/CREDITS.txt.

local name = "solarpunk-bicycle"
local ridden_name = "solarpunk-bicycle-ridden"
local fallen_name = "solarpunk-bicycle-fallen"
local icon = "__solarpunk__/graphics/icons/bicycle.png"
local path = "__solarpunk__/graphics/entity/solarpunk-bicycle/"
local sound = "__solarpunk__/sound/bicycle-"

-- A layer of one of the sheets: parked, ridden, fallen or wreck. The sheet's sidecar has its size and shift.
local function layer(sheet, extra)
  extra.scale = require(path .. "solarpunk-bicycle-" .. sheet).scale or 0.5
  extra.priority = "low" -- as vanilla's car: big sheets stay out of the shared atlas
  extra.direction_count = extra.direction_count or 64
  extra.allow_forced_downscale = true
  extra.animation_speed = 0.7 -- frames per tile covered: 90 turns of the cranks a minute on gravel path
  extra.max_advance = 0.5
  return util.sprite_load(path .. "solarpunk-bicycle-" .. sheet, extra)
end

-- One thin trail, not the car's two: its particles, from the back wheel
-- and fewer of them.
local function thin_trail(trigger)
  if trigger.offsets then
    trigger.offsets = {{0, 0.55}} -- the back wheel: the front one's dust would cover the rider
    trigger.offset_deviation = {{-0.06, -0.15}, {0.06, 0.15}}
    trigger.repeat_count = math.max(1, math.floor((trigger.repeat_count or 1) / 2))
    trigger.speed_from_center = 0.004
    trigger.speed_from_center_deviation = 0
  end
  for _, action in pairs(trigger.actions or {}) do thin_trail(action) end
end

-- Its wreck, in 16 directions.
local remnants =
{
  type = "corpse",
  name = "solarpunk-bicycle-remnants",
  icon = icon,
  flags = {"placeable-neutral", "not-on-map"},
  hidden_in_factoriopedia = true,
  subgroup = "transport-remnants",
  order = "a-b[solarpunk-bicycle]",
  selection_box = {{-0.6, -0.8}, {0.6, 0.8}},
  tile_width = 2,
  tile_height = 2,
  selectable_in_game = false,
  time_before_removed = 60 * 60 * 15, -- 15 minutes, as every vanilla wreck
  final_render_layer = "remnants",
  remove_on_tile_placement = false,
  animation =
  {
    layers =
    {
      layer("wreck-main", {direction_count = 16, frame_count = 1}),
      layer("wreck-mask", {direction_count = 16, frame_count = 1, apply_runtime_tint = true}),
      layer("wreck-shadow", {direction_count = 16, frame_count = 1, draw_as_shadow = true}),
    }
  },
}

local parked = table.deepcopy(data.raw["car"]["car"])
parked.name = name
parked.icon = icon
parked.icon_size = 64
parked.icons = nil
parked.minable = {mining_time = 0.15, result = name}
parked.next_upgrade = nil
parked.max_health = 100
parked.collision_box = {{-0.3, -0.75}, {0.3, 0.75}}
parked.selection_box = {{-0.45, -0.85}, {0.45, 0.85}}
parked.corpse = remnants.name
parked.dying_explosion = "iron-chest-explosion"
-- Weight, power and friction are a set: friction_force and power together set how quickly it
-- gathers speed, power over weight and friction its top speed.
parked.energy_source = {type = "void"}
parked.consumption = "9.2kW"
parked.effectivity = 1
parked.weight = 100
parked.friction_force = 4e-3
parked.braking_force = 500
parked.rotation_speed = 0.018
parked.has_belt_immunity = true -- for riding about inside a factory; the other two copy it
parked.inventory_size = 10
parked.guns = nil
parked.turret_animation = nil
parked.light_animation = nil
parked.water_reflection = -- narrow, and turned with it, as the car's
{
  pictures = {filename = path .. "solarpunk-bicycle-reflection.png", priority = "extra-high", width = 8, height = 14, shift = util.by_pixel(0, 26), variation_count = 1, scale = 5},
  rotate = true,
  orientation_to_variation = false,
}
parked.working_sound = nil
parked.sound_no_fuel = nil
parked.stop_trigger = nil -- the car's screech and tyre smoke
parked.light = nil
for _, trigger in pairs(parked.track_particle_triggers or {}) do thin_trail(trigger) end
-- A crash hurts the bicycle and nothing else. The game gives both sides the same damage, so this makes
-- it too small to count, and the script takes the bicycle's health and plays the sound.
parked.energy_per_hit_point = 1e8
parked.resistances = {{type = "fire", percent = 50}, {type = "acid", percent = 20}}
parked.impact_speed_to_volume_ratio = 0
parked.animation =
{
  layers =
  {
    layer("parked-main", {frame_count = 1}),
    layer("parked-mask", {frame_count = 1, apply_runtime_tint = true}),
    layer("parked-shadow", {frame_count = 1, draw_as_shadow = true}),
  }
}

local function variant(variant_name)
  local bicycle = table.deepcopy(parked)
  bicycle.name = variant_name
  bicycle.localised_name = {"entity-name." .. name}
  bicycle.localised_description = {"entity-description." .. name}
  bicycle.placeable_by = {item = name, count = 1}
  bicycle.hidden = true
  bicycle.hidden_in_factoriopedia = true
  return bicycle
end

local ridden = variant(ridden_name)
ridden.animation =
{
  layers =
  {
    layer("ridden-main", {frame_count = 8, dice = 4}), -- packed as 4x4 pieces: the empty space round rider and wheels stays out of video memory
    layer("ridden-mask", {frame_count = 8, apply_runtime_tint = true, dice = 4}),
    layer("ridden-shadow", {frame_count = 1, repeat_count = 8, draw_as_shadow = true}),
  }
}
ridden.working_sound = -- tyres and chain: silent at rest, louder and quicker with speed
{
  main_sounds =
  {
    {
      sound = {filename = sound .. "riding.ogg", volume = 0.7},
      match_volume_to_activity = true,
      activity_to_volume_modifiers = {multiplier = 3, offset = 1}, -- full at 72 km/h
      match_speed_to_activity = true,
      activity_to_speed_modifiers = {multiplier = 1.6, minimum = 1, maximum = 1.5, offset = 0.475},
    },
  },
}

local fallen = variant(fallen_name)
fallen.deconstruction_alternative = name -- a planner that is to pick up bicycles picks up those that lie on their side too
fallen.animation =
{
  layers =
  {
    layer("fallen-main", {frame_count = 1}),
    layer("fallen-mask", {frame_count = 1, apply_runtime_tint = true}),
    layer("fallen-shadow", {frame_count = 1, draw_as_shadow = true}),
  }
}

-- Without a rider it soon stops: rolling on its wheels, and sooner skidding on its side.
parked.friction_force = 2e-2
fallen.friction_force = 9e-2

-- One lamp on the handlebars, where the car has two headlights.
local lamp = table.deepcopy(data.raw["car"]["car"].light[1])
lamp.shift = {0, -10.2} -- the cone is 20 tiles long at this size, so it starts at the bicycle
lamp.size = 1.6
lamp.intensity = 0.5
ridden.light = {lamp}
ridden.light_animation = layer("ridden-glow", {frame_count = 1, repeat_count = 8, draw_as_glow = true, blend_mode = "additive"}) -- its lens, lit with that light

local item = table.deepcopy(data.raw["item-with-entity-data"]["car"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = "b[personal-transport]-_[" .. name .. "]" -- before the car

-- Recipe confirmed by the user (DESIGN.md): nothing beyond red science, so no steel and no engine.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 2,
  ingredients =
  {
    {type = "item", name = "iron-gear-wheel", amount = 5},
    {type = "item", name = "iron-stick", amount = 8},
    {type = "item", name = "iron-plate", amount = 4},
    {type = "item", name = "wood", amount = 4},
  },
  results = {{type = "item", name = name, amount = 1}},
}

local technology =
{
  type = "technology",
  name = name,
  icon = "__solarpunk__/graphics/technology/bicycle.png",
  icon_size = 256,
  effects =
  {
    {type = "unlock-recipe", recipe = name},
    {type = "unlock-recipe", recipe = "iron-stick"}, -- vanilla first unlocks it later
  },
  prerequisites = data.raw["technology"]["logistics"] and {"logistics"} or nil,
  unit =
  {
    count = 30,
    ingredients = {{"automation-science-pack", 1}},
    time = 15,
  },
}

local function click(file)
  return {type = "sound", name = name .. "-" .. file, category = "game-effect", filename = sound .. file .. ".ogg", volume = 0.5}
end

local crash = click("crash-1")
crash.name, crash.filename, crash.volume, crash.variations = name .. "-crash", nil, nil, {}
for i = 1, 3 do crash.variations[i] = {filename = sound .. "crash-" .. i .. ".ogg", volume = 0.7} end

data:extend({parked, ridden, fallen, remnants, item, recipe, technology})
data:extend({click("getting-on"), click("getting-off"), click("falling"), crash})
