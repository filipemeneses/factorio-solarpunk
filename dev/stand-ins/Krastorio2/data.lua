-- A stand-in for Krastorio 2, written for our tests from its source and corrected against its release 2.1.4: only what touches Solarpunk, with K2's own
-- names and numbers, at the loading stage where K2 does it. The game's icons stand in for its art.
-- https://codeberg.org/raiguard/Krastorio2

local function item(name, icon)
  return {type = "item", name = name, icon = "__base__/graphics/icons/" .. icon .. ".png", icon_size = 64, subgroup = "raw-material", stack_size = 200}
end
local function recipe(name, category, seconds, ingredients, result, amount)
  local list = {}
  for i, row in ipairs(ingredients) do list[i] = {type = row[3] or "item", name = row[1], amount = row[2]} end
  return
  {
    type = "recipe", name = name, enabled = false, categories = {category}, energy_required = seconds, ingredients = list,
    results = {{type = "item", name = result, amount = amount}},
  }
end

local greenhouse = table.deepcopy(data.raw["assembling-machine"]["assembling-machine-2"])
greenhouse.name, greenhouse.minable, greenhouse.next_upgrade = "kr-greenhouse", {mining_time = 1, result = "kr-greenhouse"}, nil
greenhouse.fast_replaceable_group, greenhouse.crafting_speed, greenhouse.crafting_categories = "kr-greenhouse", 1, {"kr-growing"}
greenhouse.collision_box, greenhouse.selection_box = {{-3.25, -3.25}, {3.25, 3.25}}, {{-3.5, -3.5}, {3.5, 3.5}}
greenhouse.energy_usage = "144.8kW"
greenhouse.energy_source = {type = "electric", usage_priority = "secondary-input", emissions_per_minute = {pollution = -5}}
greenhouse.fluid_boxes =
{
  {
    production_type = "input", volume = 2000,
    pipe_connections = {{flow_direction = "input-output", direction = defines.direction.north, position = {0, -3}}},
  },
}

local turbine = table.deepcopy(data.raw["solar-panel"]["solar-panel"])
turbine.name, turbine.minable, turbine.fast_replaceable_group = "kr-wind-turbine", {mining_time = 0.25, result = "kr-wind-turbine"}, nil
turbine.energy_source = {type = "electric", usage_priority = "solar", buffer_capacity = "20kJ", output_flow_limit = "20kW"}
turbine.performance_at_day, turbine.performance_at_night, turbine.production = 1, 1, "20kW"

local function placed(name, icon)
  local made = item(name, icon)
  made.subgroup, made.stack_size, made.place_result = "energy", 50, name
  return made
end
local function technology(name, science, prerequisites, ...)
  local effects = {}
  for i, unlocked in ipairs({...}) do effects[i] = {type = "unlock-recipe", recipe = unlocked} end
  return
  {
    type = "technology", name = name, icon = "__base__/graphics/technology/automation-1.png", icon_size = 256, effects = effects,
    prerequisites = prerequisites, unit = {count = 50, ingredients = science, time = 30},
  }
end
local RED = {{"automation-science-pack", 1}}

local fuel = item("kr-fuel", "solid-fuel")
fuel.fuel_value, fuel.fuel_categories = "15MJ", {"kr-vehicle-fuel"}

data:extend({
  {type = "recipe-category", name = "kr-growing"},
  {type = "fuel-category", name = "kr-vehicle-fuel"}, fuel,
  item("kr-sand", "stone"), item("kr-glass", "iron-plate"), item("kr-coke", "coal"), item("kr-fertilizer", "sulfur"),
  item("kr-iron-beam", "iron-stick"),
  greenhouse, placed("kr-greenhouse", "assembling-machine-2"), turbine, placed("kr-wind-turbine", "solar-panel"),
  recipe("kr-iron-beam", "crafting", 2, {{"iron-plate", 2}}, "kr-iron-beam", 1),
  recipe("kr-sand", "crafting", 1, {{"stone", 2}}, "kr-sand", 2),
  recipe("kr-glass", "smelting", 16, {{"kr-sand", 16}}, "kr-glass", 8),
  recipe("kr-coke", "smelting", 16, {{"coal", 6}, {"wood", 6}}, "kr-coke", 6),
  recipe("kr-fertilizer", "crafting", 5, {{"sulfur", 1}, {"stone", 2}}, "kr-fertilizer", 5),
  recipe("kr-greenhouse", "crafting", 10, {{"wood", 20}, {"kr-glass", 20}}, "kr-greenhouse", 1),
  recipe("kr-wind-turbine", "crafting", 5, {{"iron-plate", 6}, {"copper-cable", 6}}, "kr-wind-turbine", 1),
  recipe("wood", "kr-growing", 60, {{"water", 200, "fluid"}}, "wood", 40),
  recipe("kr-wood-with-fertilizer", "kr-growing", 60, {{"water", 200, "fluid"}, {"kr-fertilizer", 1}}, "wood", 80),
  technology("kr-stone-processing", RED, {"automation-science-pack"}, "kr-sand", "kr-glass"),
  technology("kr-greenhouse", RED, {"kr-stone-processing"}, "kr-greenhouse", "wood"),
  technology("kr-bio-processing", RED, {"kr-greenhouse", "sulfur-processing"}, "kr-fertilizer", "kr-wood-with-fertilizer"),
})
for _, name in pairs({"kr-wind-turbine", "kr-iron-beam"}) do data.raw["recipe"][name].enabled = true end
data.raw["recipe"]["kr-wood-with-fertilizer"].main_product = ""
data.raw["recipe"]["kr-wood-with-fertilizer"].icon = "__base__/graphics/icons/wood.png"
data.raw["recipe"]["kr-wood-with-fertilizer"].subgroup = "raw-resource"
