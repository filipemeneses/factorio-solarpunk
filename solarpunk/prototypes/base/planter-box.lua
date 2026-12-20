-- Four taps on one water manifold let neighbouring beds share a supply.
local unlock = require("prototypes.unlock")
local name = "solarpunk-planter-box"
local irrigation = "solarpunk-irrigation"
local icon = "__solarpunk__/graphics/icons/planter-box.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"

data:extend({
  {type = "recipe-category", name = irrigation},
  {
    type = "recipe",
    name = irrigation,
    categories = {irrigation},
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = 1,
    ingredients = {{type = "fluid", name = "water", amount = 2}},
    results = {},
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
    crafting_categories = {irrigation},
    crafting_speed = 1,
    fixed_recipe = irrigation,
    effect_receiver = {uses_beacon_effects = false},
    energy_usage = "15kW",
    energy_source =
    {
      type = "electric",
      usage_priority = "secondary-input",
      drain = "0W",
      emissions_per_minute = {pollution = -1},
    },
    fluid_boxes =
    {
      {
        production_type = "input",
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
        {filename = path .. "planter.png", width = 144, height = 144, scale = 0.5},
      }},
      working_visualisations =
      {
        {
          animation =
          {
            filename = path .. "water.png",
            width = 80, height = 40, scale = 0.5, shift = {0, -0.18},
            frame_count = 24, line_length = 6, animation_speed = 0.4,
          },
        },
      },
    },
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    order = "z[solarpunk-planter-box]",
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
      {type = "item", name = "wood", amount = 8},
      {type = "item", name = "stone-brick", amount = 4},
      {type = "item", name = "pipe", amount = 2},
      {type = "item", name = "electronic-circuit", amount = 2},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("automation-2", name)
