-- Average rainfall fills the connected network without a weather script.
local unlock = require("prototypes.unlock")
local name = "solarpunk-rainwater-collector"
local collection = "solarpunk-rainwater-collection"
local icon = "__solarpunk__/graphics/icons/rainwater-collector.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"

data:extend({
  {type = "recipe-category", name = collection},
  {
    type = "recipe",
    name = collection,
    categories = {collection},
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = 1,
    ingredients = {},
    results = {{type = "fluid", name = "water", amount = 10}},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.3, result = name},
    max_health = 200,
    dying_explosion = "medium-explosion",
    collision_box = {{-0.85, -0.85}, {0.85, 0.85}},
    selection_box = {{-1, -1}, {1, 1}},
    crafting_categories = {collection},
    crafting_speed = 1,
    fixed_recipe = collection,
    effect_receiver = {uses_beacon_effects = false},
    energy_usage = "1W",
    energy_source = {type = "void"},
    fluid_boxes =
    {
      {
        production_type = "output",
        filter = "water",
        volume = 100,
        pipe_covers = pipecoverspictures(),
        pipe_connections =
        {
          {direction = defines.direction.north, position = {-0.5, -0.5}},
          {direction = defines.direction.east, position = {0.5, -0.5}},
          {direction = defines.direction.south, position = {-0.5, 0.5}},
          {direction = defines.direction.west, position = {-0.5, -0.5}},
        },
      },
    },
    graphics_set =
    {
      animation = {layers =
      {
        {filename = path .. "shadow.png", width = 256, height = 256, scale = 0.5, draw_as_shadow = true},
        {filename = path .. "collector.png", width = 144, height = 192, scale = 0.5, shift = {0, -0.375}},
      }},
    },
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    order = "z[solarpunk-rainwater-collector]",
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "iron-plate", amount = 6},
      {type = "item", name = "copper-plate", amount = 4},
      {type = "item", name = "pipe", amount = 2},
      {type = "item", name = "stone-brick", amount = 4},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("automation-2", name)
