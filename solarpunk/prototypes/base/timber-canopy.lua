-- Timber canopy: one 6x6 section of a see-through lattice roof on a single post. Sections set 6 tiles
-- apart meet edge to edge. It is there for its look, and lights the ground softly at night.
--
-- Only the post is solid and selectable, so rails, trains, buildings and players all fit under the
-- roof and stay in reach of the mouse. One entity draws both parts: lower_pictures
-- (the post) sorts with the other buildings, and pictures (the roof) draws over trains, train stops
-- and inserters. Elevated rails still pass above it.
--
-- The lamps are the entity's own stateless visualisation: no hidden lamp, no power. Their light and
-- bulbs are drawn only into the light map, which shows nothing by day.
--
-- Art: factorio-art examples/timber-canopy (run.sh, then pack.py, which writes the -graphics.lua).

local unlock = require("prototypes.unlock")
local vines = require("scripts.canopy-vines")

local name = "solarpunk-timber-canopy"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local gfx = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/timber-canopy.png"
local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]

local function picture(key, extra)
  local sprite = {filename = path .. key .. ".png", scale = 0.5}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

-- Four vines, so that a row of sections does not repeat, each in four stages from a bare roof to a full one
-- (scripts/timber-canopy.lua). The timber is one picture, and the vines a layer over it.
-- The game shows the visualisation of the same number as the picture, so the lamps repeat too.
local roofs, posts, lamps = {}, {}, {}
for _, vine in ipairs(vines.names) do
  for stage = 1, vines.stages do
    local own = "-" .. vine .. "-" .. stage
    local shadow = stage < 3 and "shadow" or "shadow" .. own -- the first leaves are too few to change it
    local roof = {picture("roof")}
    if stage > 1 then roof[2] = picture("vines" .. own) end
    local i = #roofs + 1
    roofs[i] = {layers = roof}
    posts[i] = {layers = {picture(shadow, {draw_as_shadow = true}), picture(stage == 1 and "post-bare" or "post")}}
    lamps[i] =
    {
      count = 1,
      render_layer = "above-inserters",
      light = {intensity = 0.65, size = 18, color = {1, 0.72, 0.38}},
      animation = picture("lamps", {draw_as_light = true, blend_mode = "additive"}),
    }
  end
end

local wrecks = {}
for i = 1, 2 do
  wrecks[i] =
  {
    layers =
    {
      picture("remnants-shadow-" .. i, {draw_as_shadow = true, direction_count = 1}),
      picture("remnants-" .. i, {direction_count = 1}),
    },
  }
end

local remnants = table.deepcopy(data.raw["corpse"]["medium-electric-pole-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla pole's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.order = remnants.order .. "-u[" .. name .. "]"
remnants.animation = wrecks -- the game picks one
remnants.animation_overlay = nil

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.3, result = name},
    max_health = 200,
    corpse = name .. "-remnants",
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = chest.impact_category,
    collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 5.5,
    tall = true, -- "Toggle visibility of tall entities" shows what is under it
    render_layer = "above-inserters",
    lower_render_layer = "object",
    pictures = roofs,
    lower_pictures = posts,
    stateless_visualisation_variations = lamps,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-u[" .. name .. "]",
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  -- Recipe confirmed by the user (DESIGN.md).
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "wood", amount = 12},
      {type = "item", name = "steel-plate", amount = 4},
      {type = "item", name = "stone-brick", amount = 2},
      {type = "item", name = "small-lamp", amount = 2},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("railway", name)
