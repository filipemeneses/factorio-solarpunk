-- Timber bench: a 2x1 bench in four directions, there only for its look. No script and no power.
--
-- Art: factorio-art examples/timber-bench (run.sh, then pack.py, which writes the -graphics.lua).

local name = "solarpunk-timber-bench"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local gfx = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/timber-bench.png"
local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]

local function picture(key, extra)
  local sprite = {filename = path .. key .. ".png", scale = 0.5}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

local ways = {}
for _, way in pairs({"north", "east", "south", "west"}) do -- the way a sitter would face
  ways[way] = {layers = {picture("shadow-" .. way, {draw_as_shadow = true}), picture(way)}}
end

local remnants = table.deepcopy(data.raw["corpse"]["wooden-chest-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla chest's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.order = remnants.order .. "-u[" .. name .. "]"
remnants.selection_box = {{-1, -0.5}, {1, 0.5}}
remnants.tile_width = 2
remnants.tile_height = 1
remnants.animation =
{
  layers =
  {
    picture("remnants-shadow", {draw_as_shadow = true, direction_count = 4, line_length = 1}),
    picture("remnants", {direction_count = 4, line_length = 1}),
  },
}

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.2, result = name},
    max_health = 100,
    corpse = name .. "-remnants",
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = chest.impact_category,
    collision_box = {{-0.85, -0.35}, {0.85, 0.35}},
    selection_box = {{-1, -0.5}, {1, 0.5}},
    drawing_box_vertical_extension = 0.8,
    render_layer = "object",
    picture = ways,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-v[" .. name .. "]", -- after the planter box and the timber canopy
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = true, -- from the start, like the boardwalk
    energy_required = 1,
    ingredients =
    {
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "iron-stick", amount = 2},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
