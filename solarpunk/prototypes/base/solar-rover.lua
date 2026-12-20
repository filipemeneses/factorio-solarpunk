-- Solar rover: an open-frame buggy under a solar shade. Slower than a car and with a smaller cargo
-- bed, but it never needs fuel. It carries no gun.
--
-- A car with a void energy source, 64 directions, the player's colour on its mask. Its sounds are
-- an electric motor (provisional picks, candidate 1 of each in factorio-art examples/solar-rover).
--
-- Art: factorio-art mods/fa-solar-rover (graphics.lua there, copied with its paths renamed).

local unlock = require("prototypes.unlock")
local graphics = require("__solarpunk__/graphics/entity/solarpunk-solar-rover/solarpunk-solar-rover-graphics")

local name = "solarpunk-solar-rover"
local icon = "__solarpunk__/graphics/icons/solar-rover.png"
local sound = "__solarpunk__/sound/solar-rover-"

local rover = table.deepcopy(data.raw["car"]["car"])
rover.name = name
rover.icon = icon
rover.icon_size = 64
rover.icons = nil
rover.minable = {mining_time = 0.4, result = name}
rover.animation = graphics.animation
rover.turret_animation = nil
rover.light_animation = nil
rover.water_reflection = nil
rover.guns = nil
rover.energy_source = {type = "void"}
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

local item = table.deepcopy(data.raw["item-with-entity-data"]["car"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

-- Placeholder recipe (DESIGN.md): a steel frame, gears, circuits and two solar panels.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 4,
  ingredients =
  {
    {type = "item", name = "steel-plate", amount = 10},
    {type = "item", name = "iron-gear-wheel", amount = 10},
    {type = "item", name = "electronic-circuit", amount = 10},
    {type = "item", name = "solar-panel", amount = 2},
  },
  results = {{type = "item", name = name, amount = 1}},
}

data:extend({rover, item, recipe})
unlock("solar-energy", name)
