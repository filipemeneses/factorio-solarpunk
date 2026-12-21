-- Beehive: an empty hive that a wild swarm moves into, once there are flowers in clean air near it. Its
-- bees make honey and a little beeswax, and gardens round it bloom faster. scripts/beehive.lua does it all.
-- Art: factorio-art examples/beehive. All costs are placeholders.

local unlock = require("prototypes.unlock")
local hive = "solarpunk-beehive"
local honey = "solarpunk-honey"
local wax = "solarpunk-beeswax"
local icons = "__solarpunk__/graphics/icons/"
local path = "__solarpunk__/graphics/entity/" .. hive .. "/"

local function picture(boxes)
  return {filename = path .. "hive-" .. boxes .. ".png", width = 160, height = 224, scale = 0.5, shift = {0, -0.25}}
end

local function shadow(boxes)
  return {filename = path .. "shadow-" .. boxes .. ".png", width = 256, height = 128, scale = 0.5, shift = {1, 0}, draw_as_shadow = true}
end

-- One box higher for each third of the honey store: the script draws these over the hive.
for boxes = 2, 3 do
  local taller, longer = picture(boxes), shadow(boxes)
  taller.type, taller.name = "sprite", hive .. "-" .. boxes
  longer.type, longer.name = "sprite", hive .. "-" .. boxes .. "-shadow"
  data:extend({taller, longer})
end

-- Honey heals as much as one and a half fish, but slowly.
local spoonful = table.deepcopy(data.raw["capsule"]["raw-fish"].capsule_action)
for _, effect in pairs(spoonful.attack_parameters.ammo_type.action.action_delivery.target_effects) do
  if effect.type == "damage" then
    for key in pairs(effect) do effect[key] = nil end
    effect.type, effect.sticker, effect.show_in_tooltip = "create-sticker", honey .. "-sticker", true
  end
end

data:extend({
  {
    type = "container",
    name = hive,
    icon = icons .. "beehive.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = hive},
    max_health = 150,
    dying_explosion = "wooden-chest-explosion",
    collision_box = {{-0.85, -0.85}, {0.85, 0.85}},
    selection_box = {{-1, -1}, {1, 1}},
    drawing_box_vertical_extension = 0.6,
    inventory_size = 2,
    inventory_type = "with_filters_and_bar", -- the script keeps a slot for honey and one for beeswax
    quality_affects_inventory_size = false,
    open_sound = data.raw["container"]["wooden-chest"].open_sound,
    close_sound = data.raw["container"]["wooden-chest"].close_sound,
    impact_category = "wood",
    picture = {layers =
    {
      shadow(1),
      picture(1),
    }},
  },
  {
    type = "item",
    name = hive,
    icon = icons .. "beehive.png",
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-u[solarpunk-beehive]",
    place_result = hive,
    stack_size = 20,
  },
  {
    type = "recipe",
    name = hive,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "wood", amount = 10},
      {type = "item", name = "iron-plate", amount = 2},
    },
    results = {{type = "item", name = hive, amount = 1}},
  },
  {
    type = "sticker",
    name = honey .. "-sticker",
    flags = {"not-on-map"},
    hidden = true,
    single_particle = true,
    use_damage_substitute = false,
    duration_in_ticks = 30 * 60,
    damage_interval = 30,
    damage_per_tick = {type = "physical", amount = -2}, -- at each interval: 120 in all
  },
  {
    type = "capsule",
    name = honey,
    icon = icons .. "honey.png",
    icon_size = 64,
    subgroup = "raw-resource",
    order = "h[raw-fish]-b[solarpunk-honey]",
    capsule_action = spoonful,
    stack_size = 50,
  },
  {
    type = "item",
    name = wax,
    icon = icons .. "beeswax.png",
    icon_size = 64,
    subgroup = "raw-resource",
    order = "h[raw-fish]-c[solarpunk-beeswax]",
    stack_size = 50,
  },
  {
    type = "recipe",
    name = "solarpunk-lubricant-from-beeswax",
    icons =
    {
      {icon = "__base__/graphics/icons/fluid/lubricant.png", icon_size = 64},
      {icon = icons .. "beeswax.png", icon_size = 64, scale = 0.25, shift = {-8, -8}},
    },
    categories = {"chemistry"},
    subgroup = "fluid-recipes",
    order = "c[oil-products]-b[solarpunk-lubricant-from-beeswax]",
    enabled = false,
    allow_productivity = true, -- as lubricant
    allow_decomposition = false, -- raw material totals keep counting lubricant as such
    auto_recycle = false,
    energy_required = 2,
    ingredients = {{type = "item", name = wax, amount = 1}},
    results = {{type = "fluid", name = "lubricant", amount = 20}},
    main_product = "",
    crafting_machine_tint = table.deepcopy(data.raw["recipe"]["lubricant"].crafting_machine_tint),
  },
})
unlock("lubricant", "solarpunk-lubricant-from-beeswax")
