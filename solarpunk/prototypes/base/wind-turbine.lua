-- Wind turbines: two tiers, and tier 1's timber twin. Each is an electric energy interface whose output scripts/wind-turbine.lua
-- sets from the shared wind every second, between a tenth of its rating and the full rating.
-- Tier 1 stands on 3x3, the solar panel's grid; tier 2 on 4x4, so the two don't fast-replace.
-- The timber turbine has tier 1's size, power and technology: only its look and its recipe differ.
-- The turbine at sea is one of them too (prototypes/base/offshore-wind.lua), so this hands on what makes one.
-- Art: factorio-art examples/wind-turbine, examples/wind-turbine-2 and examples/timber-wind-turbine.

local function turbine(spec)
  local name = spec.name
  local path = "__solarpunk__/graphics/entity/" .. name .. "/" .. name
  local graphics = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
  local remnants = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-remnants-graphics")
  local icon = "__solarpunk__/graphics/icons/" .. name:sub(11) .. ".png"
  local half = spec.size / 2

  local entity = table.deepcopy(data.raw["electric-energy-interface"]["electric-energy-interface"])
  entity.name = name
  entity.icon, entity.icon_size, entity.icons = icon, 64, nil
  entity.hidden = nil
  entity.flags = {"placeable-neutral", "player-creation"}
  entity.subgroup = "energy"
  entity.order = spec.order
  entity.minable = {mining_time = 0.5, result = name}
  entity.next_upgrade = nil
  entity.max_health = spec.health
  entity.corpse = name .. "-remnants"
  entity.impact_category = spec.impact or entity.impact_category
  entity.dying_explosion = "medium-explosion"
  entity.collision_box = {{-half + 0.2, -half + 0.2}, {half - 0.2, half - 0.2}}
  entity.selection_box = {{-half, -half}, {half, half}}
  entity.drawing_box_vertical_extension = spec.height
  entity.tall = true -- "Toggle visibility of tall entities" shows what is behind it
  entity.gui_mode = "none"
  entity.allow_copy_paste = false
  entity.picture, entity.pictures, entity.animations = nil, nil, nil
  entity.animation = graphics.animation
  -- Packed as 4x4 pieces: the empty space between the blades stays out of video memory.
  for _, layer in pairs(entity.animation.layers) do layer.dice = 4 end
  entity.continuous_animation = true
  entity.stateless_visualisation = graphics.stateless_visualisation -- the foam round the one at sea
  entity.rotated_sound = require("prototypes.quiet-turn") -- all of them face the wind
  entity.energy_source =
  {
    type = "electric",
    usage_priority = "primary-output",
    buffer_capacity = spec.power:gsub("W$", "J"),
    input_flow_limit = "0W",
    output_flow_limit = spec.power,
    -- The network takes all a turbine makes, so its buffer is empty in normal use and the engine would
    -- flash "low power" over it. The "not connected" icon stays.
    render_no_power_icon = false,
  }
  entity.energy_production = spec.power
  entity.energy_usage = "0W"
  entity.water_reflection =
  {
    pictures = util.sprite_load(path .. "-reflection", {priority = "extra-high", variation_count = 1, scale = 5}),
    rotate = false,
    orientation_to_variation = false,
  }

  local wreck = table.deepcopy(data.raw["corpse"]["solar-panel-remnants"])
  wreck.name = name .. "-remnants"
  wreck.localised_name = {"entity-name." .. wreck.name} -- the copy carries the solar panel's
  wreck.icon, wreck.icon_size, wreck.icons = icon, 64, nil
  wreck.animation = remnants.animation
  wreck.animation_overlay = nil

  local item = table.deepcopy(data.raw["item"]["solar-panel"])
  item.name = name
  item.icon, item.icon_size, item.icons = icon, 64, nil
  item.place_result = name
  item.order = spec.order
  item.stack_size = 10

  local recipe =
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 10,
    ingredients = spec.ingredients,
    results = {{type = "item", name = name, amount = 1}},
  }

  data:extend({entity, wreck, item, recipe})
  if spec.technology == false then return end -- prototypes/steps.lua opens it
  local unlock = {type = "unlock-recipe", recipe = name}
  if spec.technology then -- another turbine's
    table.insert(data.raw["technology"][spec.technology].effects, unlock)
    return
  end

  local technology =
  {
    type = "technology",
    name = name,
    localised_description = {"technology-description." .. name}, -- or tier 2 shows tier 1's
    icon = "__solarpunk__/graphics/technology/" .. name:sub(11) .. ".png",
    icon_size = 256,
    effects = {unlock},
    prerequisites = spec.prerequisites,
    unit = {count = spec.research, ingredients = spec.science, time = 30},
  }

  data:extend({technology})
end

turbine{
  name = "solarpunk-wind-turbine",
  size = 3, height = 6, health = 400, power = "300kW",
  order = "b[steam-power]-c[wind-turbine]-a",
  ingredients =
  {
    {type = "item", name = "steel-plate", amount = 20},
    {type = "item", name = "iron-gear-wheel", amount = 15},
    {type = "item", name = "copper-cable", amount = 20},
    {type = "item", name = "electronic-circuit", amount = 5},
    {type = "item", name = "concrete", amount = 10},
  },
  prerequisites = {"electric-energy-distribution-1", "concrete"},
  research = 200,
  science = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}},
}

turbine{
  name = "solarpunk-timber-wind-turbine",
  size = 3, height = 7, health = 400, power = "300kW", impact = "wood",
  order = "b[steam-power]-c[wind-turbine]-a[timber]",
  ingredients =
  {
    {type = "item", name = "wood", amount = 60},
    {type = "item", name = "steel-plate", amount = 5},
    {type = "item", name = "iron-gear-wheel", amount = 15},
    {type = "item", name = "copper-cable", amount = 20},
    {type = "item", name = "electronic-circuit", amount = 5},
    {type = "item", name = "stone-brick", amount = 10},
  },
  technology = "solarpunk-wind-turbine",
}

turbine{
  name = "solarpunk-wind-turbine-2",
  size = 4, height = 10, health = 500, power = "1MW",
  order = "b[steam-power]-c[wind-turbine]-b",
  ingredients =
  {
    {type = "item", name = "steel-plate", amount = 30},
    {type = "item", name = "iron-gear-wheel", amount = 20},
    {type = "item", name = "electric-engine-unit", amount = 4},
    {type = "item", name = "advanced-circuit", amount = 5},
    {type = "item", name = "concrete", amount = 40},
  },
  prerequisites = {"solarpunk-wind-turbine", "electric-energy-distribution-2", "electric-engine"},
  research = 200,
  science = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}},
}

return turbine
