-- Uranium garden: plants in shallow water draw the trace of uranium out of ordinary ground, and are pressed for it. A start on nuclear
-- power without an outpost and without sulfuric acid: six of them and one centrifuge keep one reactor burning (DESIGN.md).
--
-- It is a crafting machine with one fixed recipe, so the engine does it all and no script runs. Its first ore opens the centrifuge:
-- scripts/uranium-garden.lua.
--
-- Art: factorio-art examples/uranium-garden.

local wires = require("prototypes.circuit-wires")

local name = "solarpunk-uranium-garden"
local growing = "solarpunk-uranium-growing"
local icon = "__solarpunk__/graphics/icons/planter-box.png" -- stand-in
local ore = data.raw["item"]["uranium-ore"]

local SECONDS, WATER, ORE = 40, 5, 5 -- of one harvest, a second, a harvest

local remnants = table.deepcopy(data.raw["corpse"]["assembling-machine-3-remnants"]) -- stand-in
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name}
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.tile_width, remnants.tile_height = 5, 5
remnants.selection_box = {{-2.5, -2.5}, {2.5, 2.5}}

local graphics = table.deepcopy(data.raw["assembling-machine"]["assembling-machine-3"].graphics_set) -- stand-in
for _, sheet in pairs(graphics.animation.layers) do
  sheet.scale = 0.5 * 5 / 3
  sheet.shift = {sheet.shift[1] * 5 / 3, sheet.shift[2] * 5 / 3}
end

data:extend({
  {type = "recipe-category", name = growing},
  {
    type = "recipe",
    name = growing,
    localised_name = {"entity-name." .. name},
    categories = {growing},
    icon = ore.icon,
    icon_size = ore.icon_size or 64,
    subgroup = "raw-resource",
    hidden = true,
    hidden_in_factoriopedia = false, -- so that the page of uranium ore says where it comes from
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = SECONDS,
    ingredients = {{type = "fluid", name = "water", amount = WATER * SECONDS}},
    results = {{type = "item", name = "uranium-ore", amount = ORE}},
  },
  {
    type = "assembling-machine",
    name = name,
    localised_description = {"", {"entity-description." .. name}, " ", {"solarpunk.six-uranium-gardens"}},
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = name},
    max_health = 350,
    corpse = remnants.name,
    dying_explosion = "medium-explosion",
    collision_box = {{-2.3, -2.3}, {2.3, 2.3}},
    selection_box = {{-2.5, -2.5}, {2.5, 2.5}},
    drawing_box_vertical_extension = 1,
    crafting_categories = {growing},
    crafting_speed = 1,
    fixed_recipe = growing,
    show_recipe_icon = false,
    show_recipe_icon_on_map = false,
    energy_usage = "60kW",
    energy_source = {type = "electric", usage_priority = "secondary-input", drain = "0W"},
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    fluid_boxes =
    {
      {
        production_type = "input", filter = "water", volume = 2 * WATER * SECONDS,
        pipe_connections = {{flow_direction = "input", direction = defines.direction.north, position = {-2, -2}}},
      },
    },
    graphics_set = graphics,
    impact_category = "wood",
    circuit_connector = wires{26, 40, 40, 8}, -- stand-in
    circuit_wire_max_distance = default_circuit_wire_max_distance,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "extraction-machine",
    order = "z[solarpunk-uranium-garden]",
    place_result = name,
    stack_size = 10,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "solarpunk-planter-box", amount = 6},
      {type = "item", name = "steel-plate", amount = 20},
      {type = "item", name = "pipe", amount = 20},
      {type = "item", name = "electronic-circuit", amount = 10},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
  -- The game opens uranium processing, and so the centrifuge, only to whoever mines uranium ore, which takes sulfuric acid. A machine's first
  -- ore opens this one, which nobody sees, and the script passes it on.
  {
    type = "technology",
    name = "solarpunk-grown-uranium",
    icon = ore.icon,
    icon_size = ore.icon_size or 64,
    hidden = true,
    hidden_in_factoriopedia = true,
    prerequisites = {name},
    effects = {},
    research_trigger = {type = "craft-item", item = "uranium-ore", count = 1},
  },
})
