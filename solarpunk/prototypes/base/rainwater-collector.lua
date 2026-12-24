-- Average rainfall fills the connected network without a weather script.
local unlock = require("prototypes.unlock")
local wires = require("prototypes.circuit-wires")
local name = "solarpunk-rainwater-collector"
local collection = "solarpunk-rainwater-collection"
local joins = {"default", require("prototypes.base.planter-garden").connection} -- pipes, and planter boxes right beside it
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
          {direction = defines.direction.north, position = {-0.5, -0.5}, connection_category = joins},
          {direction = defines.direction.east, position = {0.5, -0.5}, connection_category = joins},
          {direction = defines.direction.south, position = {-0.5, 0.5}, connection_category = joins},
          {direction = defines.direction.west, position = {-0.5, -0.5}, connection_category = joins},
        },
      },
    },
    icon_draw_specification = {shift = {0, -0.8}}, -- on the funnel: Alt mode leaves the gauge in view
    -- The gauge follows the vanilla storage tank's: its empty glass is the tank's window_background.
    integration_patch =
    {
      filename = "__base__/graphics/entity/storage-tank/window-background.png",
      priority = "extra-high",
      width = 34,
      height = 48,
      scale = 0.5,
      shift = {0, 0.25},
    },
    integration_patch_render_layer = "lower-object-above-shadow",
    circuit_connector = wires{27, 17, -2, 3},
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    graphics_set =
    {
      animation = {layers =
      {
        {filename = path .. "shadow.png", width = 232, height = 104, scale = 0.5, shift = {0.71875, 0.265625}, draw_as_shadow = true},
        -- The gauge's window is see-through: the empty glass (integration_patch) and the water
        -- (scripts/rainwater-collector.lua) are drawn behind it.
        {filename = path .. "collector.png", width = 142, height = 176, scale = 0.5, shift = {0, -0.3125}},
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
-- The water in the gauge, drawn to the real level by scripts/rainwater-collector.lua: the storage
-- tank's fluid_background, and light streaks that rise while water flows.
data:extend({
  {
    type = "sprite",
    name = "solarpunk-rainwater-gauge-water",
    filename = "__base__/graphics/entity/storage-tank/fluid-background.png",
    priority = "extra-high",
    width = 32,
    height = 15,
  },
  {
    type = "animation",
    name = "solarpunk-rainwater-gauge-flow",
    filename = path .. "flow.png",
    priority = "extra-high",
    width = 20,
    height = 32,
    frame_count = 32,
    line_length = 8,
    scale = 0.5,
    animation_speed = 32 / 120, -- the streaks rise the window in 2 s, about the pace of the storage tank's
  },
})
unlock("steam-power", name) -- with the pipes
