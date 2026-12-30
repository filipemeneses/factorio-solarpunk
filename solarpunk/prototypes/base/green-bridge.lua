-- Green bridge: a planted hill over the rails, 14 x 6 tiles, so that the green on both sides is one piece again. The ramps at its two ends are solid earth between
-- walls of stone, and the 8 tiles between them are free: two tracks with their signals, and everything else that fits under a timber canopy.
--
-- An entity has one collision box, so the bridge itself stops nothing but the posts of canopies and, as the game's own tall buildings do, elevated rails
-- with their ramps: its meadow is nearly as high as they are, and the game would draw them through it. scripts/green-bridge.lua puts a hidden solid end
-- under each ramp. The ends also draw what has to lie over a train: the bridge as a whole is drawn among the buildings, so that people stand in front of
-- its ramps and behind them, and an end draws the span again over it all, and the southern ramp in front of a train from west to east. The feet of the
-- bow at the far, northern end stand behind such a train: only the northern end draws them, so a bridge in the hand or as a ghost is without them.
--
-- Art: factorio-art, examples/green-bridge.
local shape = require("prototypes.base.green-bridge-shape")

local name = "solarpunk-green-bridge"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local gfx = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/green-bridge.png"
local rock, brick = data.raw["simple-entity"]["big-rock"], data.raw["item"]["stone-brick"]
local canopy_mask = data.raw["simple-entity-with-owner"]["solarpunk-solar-canopy-edge-lying"].collision_mask
local mask = table.deepcopy(canopy_mask)
mask.layers.elevated_rail = true -- a layer of the base game, there without Elevated Rails too

local function picture(key, x, y, extra)
  local sprite = {filename = not (extra and extra.filenames) and path .. key .. ".png" or nil, scale = 0.5, draw_as_shadow = key:find("%-shadow$") ~= nil}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  sprite.shift = {sprite.shift[1] - (x or 0), sprite.shift[2] - (y or 0)}
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

local lying, turned = path .. "wreck-ew.png", path .. "wreck-ns.png"
local half_long, half_wide = shape.LONG / 2, shape.WIDE / 2
local at = half_long - shape.RAMP / 2 -- from the middle of the bridge to that of each end
local across, along = {layers = {picture("ew-shadow"), picture("ew")}}, {layers = {picture("ns-shadow"), picture("ns")}}

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 1, result = name},
    max_health = 600,
    corpse = name .. "-remnants",
    damaged_trigger_effect = table.deepcopy(rock.damaged_trigger_effect),
    dying_trigger_effect = table.deepcopy(rock.dying_trigger_effect),
    impact_category = "stone",
    collision_box = {{-half_long + 0.1, -half_wide + 0.1}, {half_long - 0.1, half_wide - 0.1}},
    collision_mask = mask,
    -- Its ends don't stand on water.
    tile_buildability_rules =
    {
      {area = {{-half_long + 0.1, -half_wide + 0.1}, {-half_long + shape.RAMP, half_wide - 0.1}}, colliding_tiles = {layers = {water_tile = true}}},
      {area = {{half_long - shape.RAMP, -half_wide + 0.1}, {half_long - 0.1, half_wide - 0.1}}, colliding_tiles = {layers = {water_tile = true}}},
    },
    selection_box = {{-half_long, -half_wide}, {half_long, half_wide}},
    selection_priority = 1, -- whatever goes under it comes first
    drawing_box_vertical_extension = 4,
    tall = true, -- "Toggle visibility of tall entities" shows what is under it
    render_layer = "object",
    picture = {north = across, east = along, south = across, west = along},
  },
  {
    type = "corpse",
    name = name .. "-remnants",
    localised_name = {"remnant-name", {"entity-name." .. name}}, -- the game's own words
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    subgroup = "generic-remnants",
    order = "a-s[" .. name .. "]",
    hidden_in_factoriopedia = true,
    selectable_in_game = false,
    selection_box = {{-half_long, -half_wide}, {half_long, half_wide}},
    tile_width = shape.LONG,
    tile_height = shape.WIDE,
    time_before_removed = 60 * 60 * 15,
    final_render_layer = "remnants",
    -- It looks the same from north and south, as the bridge does, so two files serve its four directions. Its shadow is in them: the game draws shadows over remnants.
    animation = picture("wreck", 0, 0, {direction_count = 4, line_length = 1, lines_per_file = 1, filenames = {lying, turned, lying, turned}}),
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-u[solarpunk-timber-canopy]-b[" .. name .. "]", -- after the timber canopy
    inventory_move_sound = brick.inventory_move_sound,
    pick_sound = brick.pick_sound,
    drop_sound = brick.drop_sound,
    place_result = name,
    stack_size = 10,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 10,
    ingredients =
    {
      {type = "item", name = "solarpunk-timber-canopy", amount = 2},
      {type = "item", name = "stone-brick", amount = 20},
      {type = "item", name = "solarpunk-garden-grass", amount = 20},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})

-- side = where it is, what it draws there, and on which layer. The span lies over trains, train stops and inserters, as the canopy's roof does.
for side, spec in pairs({
  west = {x = -at, y = 0},
  east = {x = at, y = 0, draws = "ew-span", layer = "above-inserters"},
  north = {x = 0, y = -at, draws = "ns-span", layer = "above-inserters", behind = "ns-far"},
  south = {x = 0, y = at, draws = "ns-ramp", layer = "object"},
}) do
  local x, y = shape.RAMP / 2 - 0.1, half_wide - 0.1
  if spec.x == 0 then x, y = y, x end
  data:extend({{
    type = "simple-entity-with-owner",
    name = name .. "-end-" .. side,
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    flags =
    {
      "placeable-neutral", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "not-upgradable", "not-in-kill-statistics",
    },
    hidden = true,
    hidden_in_factoriopedia = true,
    selectable_in_game = false,
    max_health = 600,
    healing_per_tick = 1,
    collision_box = {{-x, -y}, {x, y}},
    impact_category = "stone",
    tall = true,
    render_layer = spec.layer or "object",
    picture = spec.draws and picture(spec.draws, spec.x, spec.y) or util.empty_sprite(),
    lower_pictures = spec.behind and {picture(spec.behind, spec.x, spec.y)} or nil,
    lower_render_layer = spec.behind and "object" or nil,
  }})
end
