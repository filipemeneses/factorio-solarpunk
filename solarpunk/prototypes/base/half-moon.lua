-- Half-moon: a curved bank of earth and stones, dug by hand, that holds the rain. The bare ground round it turns green by itself
-- (scripts/half-moon.lua). After the half-moons of the Sahel, and at their size: 4 metres wide and 2 deep. It is low, so people,
-- vehicles and animals go over it; only buildings don't fit on it. The ash hollow of Vulcanus (compat/vulcanus.lua) is its relative.
--
-- Art: factorio-art, examples/hollow-and-moon.
local shape = require("prototypes.base.half-moon-shape")

local name = "solarpunk-half-moon"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local gfx = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/half-moon.png"
local rock = data.raw["simple-entity"]["big-rock"]
local stone = data.raw["item"]["stone"]

local function picture(key, extra)
  local sprite = {filename = path .. key .. ".png", scale = 0.5}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

local ways = {}
for _, way in pairs(shape.WAYS) do
  ways[way] = {layers = {picture("shadow-" .. way, {draw_as_shadow = true}), picture("bank-" .. way)}}
  for stage = 1, shape.GROWTH do
    data:extend({picture("growth-" .. stage .. "-" .. way, {type = "sprite", name = name .. "-growth-" .. stage .. "-" .. way})})
  end
end

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = name},
    max_health = 100,
    damaged_trigger_effect = table.deepcopy(rock.damaged_trigger_effect),
    dying_trigger_effect = table.deepcopy(rock.dying_trigger_effect),
    impact_category = "stone",
    collision_box = {{-1.9, -0.9}, {1.9, 0.9}},
    selection_box = {{-2, -1}, {2, 1}},
    collision_mask = {layers = {object = true, meltable = true, water_tile = true}}, -- nobody is stopped by it
    render_layer = "lower-object", -- so that whoever walks over it is drawn on top
    picture = ways,
    -- The circle that turns green. The planter box's picture has a tile of margin round a circle of six.
    radius_visualisation_specification =
    {
      sprite = {filename = "__solarpunk__/graphics/entity/solarpunk-planter-box/reach.png", size = 448, scale = 1},
      distance = shape.REACH * 7 / 6,
    },
    custom_tooltip_fields =
    {
      {name = {"solarpunk.greens"}, value = {"solarpunk.tiles", "88"}},
      {name = {"solarpunk.takes"}, value = {"solarpunk.minutes", tostring(shape.MINUTES)}},
    },
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-t[solarpunk-planter-box]-b[" .. name .. "]", -- after the planter box
    inventory_move_sound = stone.inventory_move_sound,
    pick_sound = stone.pick_sound,
    drop_sound = stone.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "stone", amount = 5},
      {type = "item", name = "solarpunk-garden-grass", amount = 1},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
