-- Beehive: an empty hive that a wild swarm moves into, once there are flowers in clean air near it. Its
-- bees make honey and a little beeswax, and gardens round it bloom faster. scripts/beehive.lua does it all.
-- Art: factorio-art examples/beehive.

local unlock = require("prototypes.unlock")
local wires = require("prototypes.circuit-wires")
local hive = "solarpunk-beehive"
local forage = require("prototypes.base.forage")
local honey = "solarpunk-honey"
local wax = "solarpunk-beeswax"
local icons = "__solarpunk__/graphics/icons/"
local path = "__solarpunk__/graphics/entity/" .. hive .. "/"

-- The hive is white. The script lays a cyan or yellow front over some of its boxes: the super and the brood body.
for column, paint in ipairs{"cyan", "yellow"} do
  for box, rows in ipairs{{0, 19}, {19, 29}} do -- the first row in the sheet, and how many
    data:extend({{
      type = "sprite", name = hive .. "-" .. paint .. "-" .. box, filename = path .. "boxes.png",
      x = (column - 1) * 76, y = rows[1], width = 76, height = rows[2], scale = 0.5,
      shift = util.by_pixel(0, (rows[1] + rows[2] / 2) / 2 - 12),
    }})
  end
end

-- What holds the lid down, twelve stones and bricks in one sheet: the script picks one for each hive.
for number = 0, 11 do
  data:extend({{
    type = "sprite", name = hive .. "-weight-" .. number + 1, filename = path .. "weights.png",
    x = number % 4 * 64, y = math.floor(number / 4) * 58, width = 64, height = 58, scale = 0.5, shift = util.by_pixel(3, -3),
  }})
end

-- Honey heals as much as one and a half fish, but slowly.
local spoonful = table.deepcopy(data.raw["capsule"]["raw-fish"].capsule_action)
for _, effect in pairs(spoonful.attack_parameters.ammo_type.action.action_delivery.target_effects) do
  if effect.type == "damage" then
    for key in pairs(effect) do effect[key] = nil end
    effect.type, effect.sticker, effect.show_in_tooltip = "create-sticker", honey .. "-sticker", true
  end
end

-- The most honey a hive makes. The script multiplies it by quality, so the game can't tell by itself.
local function per_minute(multiplier) return {"solarpunk.per-minute", string.format("%.4g", multiplier)} end
local output = {name = {"solarpunk.beehive-honey"}, value = per_minute(1), quality_header = "quality-tooltip.increases", quality_values = {}}
for quality, spec in pairs(data.raw["quality"]) do
  output.quality_values[quality] = per_minute(spec.default_multiplier or 1 + 0.3 * spec.level)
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
    drawing_box_vertical_extension = 0.3,
    radius_visualisation_specification =
    {
      sprite = {filename = path .. "survey-grid.png", size = forage.side * 96},
      distance = forage.side, draw_on_selection = false, -- the script colours the same cells on hover
    },
    inventory_size = 2,
    inventory_type = "with_filters_and_bar", -- the script keeps a slot for honey and one for beeswax
    quality_affects_inventory_size = false,
    custom_tooltip_fields = {output},
    open_sound = data.raw["container"]["wooden-chest"].open_sound,
    close_sound = data.raw["container"]["wooden-chest"].close_sound,
    impact_category = "wood",
    circuit_connector = {wires{18, 8, -0.5, 3}[1]},
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    picture = {layers =
    {
      {filename = path .. "shadow.png", width = 176, height = 72, scale = 0.5, shift = util.by_pixel(24, 10), draw_as_shadow = true},
      {filename = path .. "hive.png", width = 96, height = 136, scale = 0.5, shift = util.by_pixel(0, -7)},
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
    enabled = false, -- prototypes/steps.lua opens it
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
    flags = {"always-show"}, -- no recipe makes it, so the game would leave it out of filters and requests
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
    flags = {"always-show"},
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
    energy_required = 8, -- as fast as lubricant from heavy oil
    ingredients = {{type = "item", name = wax, amount = 1}},
    results = {{type = "fluid", name = "lubricant", amount = 80}},
    main_product = "",
    crafting_machine_tint = table.deepcopy(data.raw["recipe"]["lubricant"].crafting_machine_tint),
  },
})
unlock("lubricant", "solarpunk-lubricant-from-beeswax")
