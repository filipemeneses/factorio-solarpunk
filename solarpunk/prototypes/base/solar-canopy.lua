-- Solar canopy: the timber canopy's roof (timber-canopy.lua) with solar panels for skylights. Same post, same 6x6 grid, so the
-- two meet edge to edge, and one placed over the other takes its place.
--
-- One tile of ground carries the power of three solar panels, so roofs must not overlap, or a wood of posts would make far more than
-- the sky over it gives. Only the post is solid, so scripts/solar-canopy.lua adds what the game needs to see to that by itself:
--   -power  a hidden solar panel as large as the roof. It makes the power, and an electric pole anywhere under the roof reaches it.
--   -edge   four hidden frames, two lying and two standing, that fill the roof's 11x11 tiles but for the post's own. They stop
--           nothing but the posts of canopies, through a collision layer of their own. The post's tile stays free, so that another
--           quality or the timber canopy can be swapped on the spot.
--
-- Art: factorio-art examples/solar-canopy (run.sh, then pack.py, which writes the -graphics.lua).

local name = "solarpunk-solar-canopy"
local timber = data.raw["simple-entity-with-owner"]["solarpunk-timber-canopy"]
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local gfx = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/solar-canopy.png"
local PANELS, WATTS = 3, 60 -- solar panels in it, and kW of each

local function picture(key, extra)
  local sprite = {filename = path .. key .. ".png", scale = 0.5}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

local layer = "solarpunk_canopy"
data:extend({{type = "collision-layer", name = layer}})
local mask = require("collision-mask-util").get_mask(timber)
mask.layers[layer] = true
timber.collision_mask = mask -- the game swaps only what stops at the same things
timber.fast_replaceable_group = "solarpunk-canopy"

local canopy = table.deepcopy(timber)
canopy.name = name
canopy.icon = icon
canopy.minable = {mining_time = 0.3, result = name}
canopy.max_health = 250
canopy.corpse = name .. "-remnants"
canopy.pictures = {layers = {picture("roof")}}
canopy.lower_pictures = {layers = {picture("shadow", {draw_as_shadow = true}), picture("post")}}
canopy.stateless_visualisation_variations = nil
canopy.stateless_visualisation = table.deepcopy(timber.stateless_visualisation_variations[1]) -- the same light
canopy.stateless_visualisation.animation = picture("lamps", {draw_as_light = true, blend_mode = "additive"})

local remnants = table.deepcopy(data.raw["corpse"]["solarpunk-timber-canopy-remnants"])
remnants.name = canopy.corpse
remnants.localised_name = {"entity-name." .. remnants.name}
remnants.icon = icon
remnants.order = remnants.order:gsub("timber", "solar")
for i = 1, 2 do
  remnants.animation[i] =
  {
    layers =
    {
      picture("remnants-shadow-" .. i, {draw_as_shadow = true, direction_count = 1}),
      picture("remnants-" .. i, {direction_count = 1}),
    },
  }
end

local hidden_flags =
{
  "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game", "not-upgradable",
  "not-in-kill-statistics", "placeable-off-grid", "hide-alt-info",
}
local function part(kind, suffix, box, layers, more)
  local made =
  {
    type = kind,
    name = name .. suffix,
    localised_name = {"entity-name." .. name}, -- in the electric stats, and in "is in the way"
    icon = icon,
    icon_size = 64,
    hidden = true,
    flags = hidden_flags,
    collision_box = box,
    collision_mask = {layers = layers},
  }
  for k, v in pairs(more) do made[k] = v end
  return made
end

local item = table.deepcopy(data.raw["item"]["solar-panel"])
item.name = name
item.icon, item.icon_size, item.icons = icon, 64, nil
item.place_result = name
item.order = "d[solar-panel]-c[solar-canopy]" -- after the sun lily
item.stack_size = 50

data:extend({
  canopy,
  remnants,
  part("solar-panel", "-power", {{-2.9, -2.9}, {2.9, 2.9}}, {},
  {
    energy_source = {type = "electric", usage_priority = "solar"},
    production = PANELS * WATTS .. "kW",
    picture = util.empty_sprite(),
  }),
  part("simple-entity-with-owner", "-edge-lying", {{-5.5, -2.45}, {5.5, 2.45}}, {[layer] = true}, {picture = util.empty_sprite()}),
  part("simple-entity-with-owner", "-edge-standing", {{-2.45, -0.45}, {2.45, 0.45}}, {[layer] = true}, {picture = util.empty_sprite()}),
  item,
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 10,
    ingredients =
    {
      {type = "item", name = "solarpunk-timber-canopy", amount = 1},
      {type = "item", name = "solar-panel", amount = PANELS},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
