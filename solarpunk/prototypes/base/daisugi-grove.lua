-- Daisugi grove: old cedars whose straight poles are cut in turn, while the trees live on (see DESIGN.md). Its numbers
-- and recipe are proposals.
--
-- It is a crafting machine with one fixed recipe, a cut, so the engine does the water, the power, the wood and the
-- waiting. scripts/daisugi-grove.lua only draws the trees and the arm.
local layout = require("prototypes.base.daisugi-layout")

local name = "solarpunk-daisugi-grove"
local cutting = "solarpunk-daisugi-cutting"
local icon = "__base__/graphics/icons/wood.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sheets = require(path .. "sheets")

local SECONDS, WATER, WOOD = 60, 5, 1 -- of one cut, a second, a cut

local function sheet(key, more)
  local made = table.deepcopy(sheets[key])
  made.filename = path .. key .. ".png"
  for k, v in pairs(more or {}) do made[k] = v end
  return made
end

-- A picture with its shadow.
local function both(key, more)
  local shadow = sheet(key .. "-shadow", more)
  shadow.draw_as_shadow = true
  return shadow, sheet(key, more)
end

-- The old trunks never change. They lie behind their own poles, which each have a picture of their own.
local function part(key, up)
  local layers = {both(key)}
  for _, layer in pairs(layers) do layer.shift[2] = layer.shift[2] + up end
  data:extend({{type = "animation", name = name .. "-" .. key, layers = layers}})
end
for i = 1, #layout.trees do part("stool-" .. i, layout.behind) end
for i = 1, layout.kinds do part("pole-" .. i, -layout.height) end

-- The arm's clips. It carries a pole back the way it came, so that turn plays backward.
local function clip(key, more)
  local layers = {both(key, more)}
  for _, layer in pairs(layers) do layer.shift[2] = layer.shift[2] - layout.front end
  data:extend({{type = "animation", name = name .. "-" .. key, layers = layers}})
end
clip("turn")
clip("turn-loaded", {run_mode = "backward"})
clip("strip")
for i = 1, #layout.trees do
  clip("reach-" .. i)
  clip("back-" .. i)
end

-- The water runs while the grove works and stands still while it does not: the engine plays all of this. The basin at
-- the foot of the arm is one animation, with the shed beside it, and the yard's pipes have small patches that move.
local LOOP, FLOW = sheets["mast"].frame_count, 1 -- pictures, and their speed: measured, a new one every second tick
local grounds = {}
for _, key in pairs({"mast", "shed"}) do
  for _, layer in pairs({both(key)}) do
    layer.repeat_count = LOOP / layer.frame_count
    layer.animation_speed = FLOW
    grounds[#grounds + 1] = layer
  end
end
local running = {}
while sheets["water-" .. #running + 1] do
  running[#running + 1] =
  {
    always_draw = true,
    render_layer = "ground-patch-higher",
    animation = sheet("water-" .. #running + 1, {animation_speed = FLOW}),
  }
end

data:extend({
  {type = "recipe-category", name = cutting},
  {
    type = "recipe",
    name = cutting,
    localised_name = {"entity-name." .. name},
    categories = {cutting},
    icon = icon,
    icon_size = 64,
    subgroup = "raw-resource",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = SECONDS,
    ingredients = {{type = "fluid", name = "water", amount = WATER * SECONDS}},
    results = {{type = "item", name = "wood", amount = WOOD}},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 1, result = name},
    max_health = 400,
    collision_box = {{-3.3, -3.3}, {3.3, 3.3}},
    selection_box = {{-3.5, -3.5}, {3.5, 3.5}},
    drawing_box_vertical_extension = 2,
    crafting_categories = {cutting},
    crafting_speed = 1,
    fixed_recipe = cutting,
    show_recipe_icon = false,
    show_recipe_icon_on_map = false,
    energy_usage = "30kW",
    energy_source = {type = "electric", usage_priority = "secondary-input", drain = "0W"},
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    fluid_boxes =
    {
      {
        production_type = "input", filter = "water", volume = 2 * WATER * SECONDS,
        pipe_connections = {{flow_direction = "input", direction = defines.direction.south, position = {0, 3}}},
      },
    },
    integration_patch = sheet("yard"),
    integration_patch_render_layer = "ground-patch",
    graphics_set = {animation = {layers = grounds}, working_visualisations = running},
    impact_category = "wood",
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    order = "z[solarpunk-daisugi-grove]",
    place_result = name,
    stack_size = 10,
  },
  {
    type = "recipe",
    name = name,
    enabled = true, -- while it is tried out; later by a deed, after Gardening
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "wood", amount = 40},
      {type = "item", name = "stone-brick", amount = 20},
      {type = "item", name = "steel-plate", amount = 10},
      {type = "item", name = "iron-gear-wheel", amount = 10},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
