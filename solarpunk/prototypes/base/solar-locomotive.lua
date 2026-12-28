-- Solar locomotive: a moulded-plastic electric locomotive with a solar roof and a battery. The roof
-- only slows the drain; the battery fills at a charging post (charging-post.lua) while it stands at
-- a stop. Two thirds of a locomotive's power, no fuel and no smoke. scripts/solar-locomotive.lua.
--
-- Like the solar rover its motor burns a hidden charge item. An electric energy source would charge from
-- any pole and leave no room for research levels (research/electric-locomotive.md). A second item, burnt
-- when the battery is flat, slows it to a crawl through its top speed multiplier.
--
-- Art: factorio-art examples/solar-locomotive, written by its sheets.py and technology.py.
-- 256 directions, as vanilla has, and with Elevated Rails 160 more for ramps. The game draws the wheels;
-- prototypes/compat/elevated-rails.lua gives them their ramp pictures.

local name = "solarpunk-solar-locomotive"
local dir = "__solarpunk__/graphics/entity/" .. name .. "/" .. name
local gfx = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/solar-locomotive.png"
local sound = "__solarpunk__/sound/solar-locomotive-"

-- The battery's capacity: the script reads it back from the item, so change it only here.
local CAPACITY = "40MJ"
-- Of its top speed, when the battery is flat. It keeps its pull: a quarter of that barely beats the friction
-- of three wagons, and they would stand all but still (measured).
local FLAT = 0.25

-- Electric traction, the research that improves every solar locomotive. A level is a better charge item
-- for the motor to burn, as rocket fuel is for a locomotive. A quicker train takes less from the battery
-- for the same trip, as its motor runs for less time (measured). The script finds the levels by the
-- names of their items and technologies.
local TRACTION =
{
  {acceleration = 1.25, top_speed = 1.05, count = 200, science = "chemical-science-pack"},
  {acceleration = 1.5, top_speed = 1.10, count = 300, science = "production-science-pack"},
  {acceleration = 2, top_speed = 1.15, count = 500, science = "utility-science-pack"},
}

-- The body rides this many tiles higher than it was rendered, to show the game's wheels under it.
-- The script's LIFT is the same number.
local LIFT = 0.2
local function lifted(shift) return {shift[1], shift[2] - LIFT} end

local function rotated(kind, extra, sheets)
  local sheet = table.deepcopy((sheets or gfx)[kind] or require(dir .. "-" .. kind .. "-graphics"))
  if kind ~= "shadow" then sheet.shift = lifted(sheet.shift) end
  sheet.filenames = {}
  local file = dir .. (sheets and "-sloped-" or "-") .. kind .. "-"
  for i = 1, sheet.files do sheet.filenames[i] = file .. i .. ".png" end
  sheet.direction_count = sheet.files * sheet.line_length * sheet.lines_per_file
  sheet.files = nil
  sheet.priority = "very-low"
  sheet.allow_low_quality_rotation = not sheets
  sheet.usage = "train"
  sheet.dice = 4 -- packed as 4x4 pieces, as vanilla: the empty corners stay out of video memory (measured: 21 MB less)
  for k, v in pairs(extra or {}) do sheet[k] = v end
  return sheet
end

local train = table.deepcopy(data.raw["locomotive"]["locomotive"])
train.name = name
train.icon = icon
train.icon_size = 64
train.icons = nil
train.minable = {mining_time = 0.5, result = name}
train.next_upgrade = nil -- Bob's Logistics gives the locomotive one
train.max_power = "400kW" -- the locomotive has 600kW
-- The game only counts the front carriage's drag. The rounded nose makes up for the smaller motor: it
-- pulls away more slowly than a locomotive and cruises about as fast (measured: dev/tests).
train.air_resistance = 0.0045 -- the locomotive has 0.0075
train.quality_affects_max_speed = true -- as the quality mod gives the locomotive; power follows quality anyway
train.factoriopedia_simulation = nil
train.energy_source =
{
  type = "burner",
  fuel_categories = {"solarpunk-sunlight"},
  fuel_inventory_size = 0, -- nothing to load: only the script's charge burns here
  hide_from_stats = true,
}
train.icons_positioning = nil
local function body(sheets)
  return
  {
    layers =
    {
      rotated("body", nil, sheets),
      rotated("mask", {flags = {"mask"}, apply_runtime_tint = true, tint_as_overlay = true}, sheets),
      rotated("shadow", {flags = {"shadow"}, draw_as_shadow = true}, sheets),
    },
  }
end
train.pictures = {rotated = body()}
-- The lit headlamps, as a glow, as a light only shows the dark bulb under it; and the nose they light up,
-- as a light, which brings out its paint. The beams ahead are the locomotive's. The game lights all of
-- them as it does the locomotive's: in the dark, and only while the train runs nose first.
local function headlights(sheets)
  return
  {
    layers =
    {
      rotated("headlights", {blend_mode = "additive", draw_as_glow = true}, sheets),
      rotated("nose", {blend_mode = "additive", draw_as_light = true}, sheets),
    },
  }
end
train.front_light_pictures = {rotated = headlights()}
-- On ramps: 40 frames each for north, east, south and west, from 25 degrees nose up to 25 nose down,
-- as vanilla's. Without them the body stays level and comes away from its wheels.
if mods["elevated-rails"] then
  local sloped = require(dir .. "-sloped-graphics")
  for key, pictures in pairs({pictures = body, front_light_pictures = headlights}) do
    train[key].sloped = pictures(sloped)
    train[key].slope_angle_between_frames = 1.25
  end
end
train.corpse = name .. "-remnants"
-- The locomotive's own sounds with electric ones in their place, at the same levels: motors under load,
-- the hum of standing still, start and stop. The wheels stay, as steel on rail is the same. On top runs
-- the motor whine, whose pitch climbs with speed. The game works out both as
-- multiplier * (1 + tiles per tick - offset), and a pitch never drops below 1 (measured), so the
-- whine is recorded at its lowest.
local working = train.working_sound
local driving, idle = working.main_sounds[1], working.main_sounds[2]
driving.sound.filename = sound .. "driving.ogg"
driving.sound.volume = 0.45 -- the locomotive has 0.7: the whine carries this train
idle.sound.filename = sound .. "idle.ogg"
local whine = table.deepcopy(driving)
whine.sound.filename = sound .. "whine.ogg"
whine.sound.volume = 0.85
whine.activity_to_volume_modifiers = {multiplier = 1.6, offset = 0.84, maximum = 1} -- a quarter at first, full at 100 km/h
whine.activity_to_speed_modifiers = {multiplier = 2.4, offset = 0.583, maximum = 4} -- 1 + 2.4 * speed
table.insert(working.main_sounds, whine)
working.activate_sound = {filename = sound .. "start.ogg", volume = 0.4}
working.deactivate_sound = {filename = sound .. "stop.ogg", volume = 0.4}
-- As it comes to rest: the motors settling, for the hiss of compressed air. The braking itself is heard
-- in the whine falling with the speed.
for _, effect in pairs(train.stop_trigger) do
  if effect.type == "play-sound" and effect.sound.filename then
    effect.sound = table.deepcopy(effect.sound)
    effect.sound.filename = sound .. "brake.ogg"
    effect.sound.volume = 0.5
  end
end

local item = table.deepcopy(data.raw["item-with-entity-data"]["locomotive"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

local function charge_item(suffix, acceleration, top_speed, label)
  return
  {
    type = "item",
    name = name .. suffix,
    localised_name = label and {"item-name." .. name .. label},
    icon = "__base__/graphics/icons/battery.png",
    icon_size = 64,
    hidden = true,
    hidden_in_factoriopedia = true,
    fuel_categories = {"solarpunk-sunlight"},
    fuel_value = CAPACITY,
    fuel_acceleration_multiplier = acceleration,
    fuel_top_speed_multiplier = top_speed,
    stack_size = 1,
    subgroup = "other",
    order = "s[" .. name .. suffix .. "]",
  }
end

-- The locomotive's recipe, with electric engines for engines, advanced circuits for electronic ones,
-- and the batteries and panels on the model for the steel.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 4,
  ingredients =
  {
    {type = "item", name = "electric-engine-unit", amount = 20},
    {type = "item", name = "battery", amount = 20},
    {type = "item", name = "advanced-circuit", amount = 10},
    {type = "item", name = "solar-panel", amount = 2},
  },
  results = {{type = "item", name = name, amount = 1}},
}

local prerequisites = {}
-- Electric energy distribution 1: the charging post is made of a medium pole.
for _, tech in pairs({"railway", "solar-energy", "electric-engine", "battery", "advanced-circuit", "electric-energy-distribution-1"}) do
  if data.raw["technology"][tech] then table.insert(prerequisites, tech) end
end
local technology =
{
  type = "technology",
  name = name,
  icon = "__solarpunk__/graphics/technology/solar-locomotive.png",
  icon_size = 256,
  effects =
  {
    {type = "unlock-recipe", recipe = name},
    {type = "unlock-recipe", recipe = "solarpunk-charging-post"},
  },
  prerequisites = prerequisites,
  unit =
  {
    count = 150,
    ingredients =
    {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"chemical-science-pack", 1},
    },
    time = 30,
  },
}

-- The wreck, in 8 directions with its shadow baked in, as the locomotive's.
local remnants = table.deepcopy(data.raw["corpse"]["locomotive-remnants"])
local wreck_dir = "__solarpunk__/graphics/entity/" .. name .. "/remnants/" .. name .. "-remnants"
local wreck = require(wreck_dir .. "-graphics")
local function wreck_layer(kind, extra)
  local layer = table.deepcopy(wreck[kind])
  layer.filename = wreck_dir .. "-" .. kind .. ".png"
  layer.direction_count = 8
  layer.scale = 0.5
  for k, v in pairs(extra or {}) do layer[k] = v end
  return layer
end
remnants.name = name .. "-remnants"
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.order = remnants.order .. "-s[" .. name .. "]"
remnants.animation =
{
  layers =
  {
    wreck_layer("base"),
    wreck_layer("mask", {priority = "low", apply_runtime_tint = true, tint_as_overlay = true}),
  },
}

-- The watts of its roof in full sun, for the script: a third of a solar panel, for a third of its area.
data:extend({{type = "mod-data", name = name, data = {roof = 20000}}})

data:extend({train, remnants, item, charge_item("-charge", 1, 1), charge_item("-flat", 1, FLAT), recipe, technology})

-- What a level adds to the one before, as the technology screen words it.
local function effect(key, overlay, gain)
  return
  {
    type = "nothing",
    icons =
    {
      {icon = icon, icon_size = 64},
      {icon = "__core__/graphics/icons/technology/effect-constant/effect-constant-" .. overlay .. ".png", icon_size = 64},
    },
    effect_description = {"solarpunk." .. key, string.format("%.0f%%", gain * 100)},
  }
end

local traction = "solarpunk-electric-traction-"
local ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}
local before = {acceleration = 1, top_speed = 1}
for i, level in ipairs(TRACTION) do
  table.insert(ingredients, {level.science, 1})
  data:extend({
    charge_item("-charge-" .. i, level.acceleration, level.top_speed, "-charge"),
    {
      type = "technology",
      name = traction .. i,
      icons = util.technology_icon_constant_movement_speed("__solarpunk__/graphics/technology/electric-traction.png"),
      effects =
      {
        effect("traction-acceleration", "speed", level.acceleration - before.acceleration),
        effect("traction-top-speed", "movement-speed", level.top_speed - before.top_speed),
      },
      prerequisites = {i == 1 and name or traction .. i - 1, level.science},
      unit = {count = level.count, ingredients = table.deepcopy(ingredients), time = 30},
      upgrade = true,
    },
  })
  before = level
end

-- What the script draws over a parked train: the plug in its socket, and the lit charge lights.
-- One sprite for each of 8 directions, clockwise from north.
local function overlays(kind, key, extra)
  local sheet = gfx[key]
  for i = 0, 7 do
    local sprite =
    {
      type = "sprite",
      name = name .. "-" .. kind .. "-" .. i,
      filename = dir .. "-" .. kind .. ".png",
      width = sheet.width,
      height = sheet.height,
      x = i % sheet.line_length * sheet.width,
      y = math.floor(i / sheet.line_length) * sheet.height,
      shift = lifted(sheet.shift),
      scale = 0.5,
    }
    for k, v in pairs(extra or {}) do sprite[k] = v end
    data:extend({sprite})
  end
end
overlays("plug-l", "plug_l")
overlays("plug-r", "plug_r")
overlays("lights", "lights", {blend_mode = "additive", draw_as_glow = true, tint = {0.35, 0.9, 0.3}})
