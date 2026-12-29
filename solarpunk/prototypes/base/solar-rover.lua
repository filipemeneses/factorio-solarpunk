-- Solar rover: an open-frame buggy under a solar shade. Slower than a car and with a smaller cargo
-- bed. Instead of a gun it carries a soil sprayer (rover-sprayer.lua). Its canopy charges a battery by day (scripts/solar-rover.lua), so it
-- never needs fuel. Flat at night, it runs on reserve at reduced power: it never strands you.
--
-- A car with a burner that takes no items: no fuel slot, only a hidden "charge" item that the
-- script keeps burning. The engine drains it exactly as the car drives (100 kW when accelerating),
-- and the car's own fuel bar shows the battery. 64 directions, the player's colour on its mask.
-- Its sounds are an electric motor (candidate 6 for driving, 1 of each other, in factorio-art
-- examples/solar-rover). The driving one is shaped to the tone of the car's, with none of the car's sound in it.
--
-- Art: factorio-art examples/solar-rover (graphics.lua there, copied with its paths renamed). The
-- battery is the eight cells between the wheels, one per battery in the recipe. No smoke and no shaking engine,
-- which the car has: it is electric. Dust and splashes under its wheels are the car's.

local graphics = require("__solarpunk__/graphics/entity/solarpunk-solar-rover/solarpunk-solar-rover-graphics")

local name = "solarpunk-solar-rover"
local charge = "solarpunk-solar-rover-charge"
local sunlight = "solarpunk-sunlight"
local icon = "__solarpunk__/graphics/icons/solar-rover.png"
local sound = "__solarpunk__/sound/solar-rover-"

-- The battery's capacity: the charge item's fuel value, which the fuel bar shows as full. The
-- script reads it back from the item, so this is the only place to change it.
local CAPACITY = "12MJ"

local rover = table.deepcopy(data.raw["car"]["car"])
rover.name = name
rover.icon = icon
rover.icon_size = 64
rover.icons = nil
rover.minable = {mining_time = 0.4, result = name}
rover.next_upgrade = nil
rover.animation = graphics.animation
-- Packed as 4x4 pieces, as the locomotive: the empty space round it stays out of video memory.
for _, layer in pairs({graphics.animation.layers[1], graphics.animation.layers[2], graphics.light_animation}) do layer.dice = 4 end
rover.turret_animation = nil
rover.light_animation = graphics.light_animation -- the lamps, lit only while its headlights are on
for _, cone in pairs(rover.light) do cone.color, cone.intensity = {0.79, 0.86, 1}, 0.55 end -- cool white, where the car's are yellow: brown soil warms it
rover.water_reflection = {pictures = graphics.reflection, rotate = true, orientation_to_variation = false}
rover.corpse = name .. "-remnants"
rover.guns = {"solarpunk-solar-rover-sprayer"}
rover.turret_rotation_speed = 3 / 60 -- turns a tick: the jet follows the aim at once, where the car's gun takes a second or more
rover.energy_source =
{
  type = "burner",
  fuel_categories = {sunlight},
  fuel_inventory_size = 0, -- nothing to load: only the script's charge burns here
  auto_refuel = false,
  hide_from_stats = true, -- the charge is not an item anyone made or used up
}
rover.consumption = "100kW" -- the car has 150kW
rover.inventory_size = 40 -- the car has 80
rover.has_belt_immunity = true
rover.sound_no_fuel = nil
rover.working_sound =
{
  main_sounds =
  {
    {
      sound = {filename = sound .. "driving.ogg", volume = 0.6},
      match_volume_to_activity = true,
      activity_to_volume_modifiers = {multiplier = 1.8, offset = 0.95},
      match_speed_to_activity = true,
      activity_to_speed_modifiers = {multiplier = 0.6, minimum = 1.0, maximum = 1.25, offset = 0.1},
    },
    {
      sound = {filename = sound .. "idle.ogg", volume = 0.5},
      match_volume_to_activity = true,
      fade_in_ticks = 22,
      activity_to_volume_modifiers = {multiplier = 2.4, offset = 1.5, inverted = true},
    },
  },
  activate_sound = {filename = sound .. "start.ogg", volume = 0.6},
  deactivate_sound = {filename = sound .. "stop.ogg", volume = 0.6},
}

local remnants = table.deepcopy(data.raw["corpse"]["car-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}}
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.animation = graphics.remnants

local item = table.deepcopy(data.raw["item-with-entity-data"]["car"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

-- The battery's charge, burnt by the rover's motor. Nobody can hold or craft it.
local sunlight_category =
{
  type = "fuel-category",
  name = sunlight,
  fuel_value_type = {"description.solarpunk-charge-value"},
}
local charge_item =
{
  type = "item",
  name = charge,
  icon = "__base__/graphics/icons/battery.png",
  icon_size = 64,
  hidden = true,
  hidden_in_factoriopedia = true,
  fuel_categories = {sunlight},
  fuel_value = CAPACITY,
  stack_size = 1,
  subgroup = "other",
  order = "s[" .. charge .. "]",
}

-- Recipe confirmed by the user (DESIGN.md): a steel frame, a solar panel for the canopy, eight batteries
-- (one per cell on the model) and eight electric engine units (hub motors in place of the car's
-- eight engine units). It takes as long as the car.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 2,
  ingredients =
  {
    {type = "item", name = "steel-plate", amount = 5},
    {type = "item", name = "solar-panel", amount = 1},
    {type = "item", name = "battery", amount = 8},
    {type = "item", name = "electric-engine-unit", amount = 8},
  },
  results = {{type = "item", name = name, amount = 1}},
}

-- Its own small tech after the things it is made of. Electric engines need lubricant, so it costs
-- blue science too. A prerequisite another mod removed is left out rather than breaking the load.
local prerequisites = {}
for _, tech in pairs({"solar-energy", "battery", "electric-engine"}) do
  if data.raw["technology"][tech] then table.insert(prerequisites, tech) end
end
local technology =
{
  type = "technology",
  name = name,
  icon = "__solarpunk__/graphics/technology/solar-rover.png",
  icon_size = 256,
  effects = {{type = "unlock-recipe", recipe = name}},
  prerequisites = prerequisites,
  unit =
  {
    count = 100,
    ingredients =
    {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"chemical-science-pack", 1},
    },
    time = 30,
  },
}

data:extend({sunlight_category, charge_item, rover, remnants, item, recipe, technology})
