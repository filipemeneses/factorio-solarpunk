-- Daisugi grove: old cedars whose straight poles are cut in turn, while the trees live on (see DESIGN.md).
--
-- It is a crafting machine with one fixed recipe, a cut, so the engine does the water, the power, the wood and the
-- waiting. scripts/daisugi-grove.lua only draws the trees and the arm.
local layout = require("prototypes.base.daisugi-layout")
local wires = require("prototypes.circuit-wires")

local name = "solarpunk-daisugi-grove"
local cutting = "solarpunk-daisugi-cutting"
local icon = "__solarpunk__/graphics/icons/daisugi-grove.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sheets = require(path .. "sheets")

local sound = "__solarpunk__/sound/daisugi-grove-"

-- Nine groves run a biogas generator, and with its digesters they draw 330 kW of its 600 kW (DESIGN.md).
local SECONDS, WATER, WOOD = 60, 5, 2 -- of one cut, a second, a cut

-- Not packed in pieces (`dice`), although that would save some 20 MB of video memory: the script draws trees and arm, and of what a script draws in
-- pieces the game shows nothing once the point it hangs on is a little out of view. The arm was gone from the screen as soon as its foot was.
local function sheet(key, more)
  local made = table.deepcopy(sheets[key])
  made.filename = path .. key .. ".png"
  for k, v in pairs(more or {}) do made[k] = v end
  return made
end

-- The grove upside down in the water at its foot, for the game to break up.
local function reflection(which)
  return {filename = path .. name .. "-reflection" .. which .. ".png", priority = "extra-high", width = 44, height = 32, shift = {0.094, 4.562}, scale = 5}
end

-- A picture with its shadow, and what moves over it if that has a sheet of its own (art/share_frames.py).
local function both(key, more)
  local shadow = sheet(key .. "-shadow", more)
  shadow.draw_as_shadow = true
  return shadow, sheet(key, more), sheets[key .. "-moving"] and sheet(key .. "-moving", more)
end

-- The old trunks never change. They lie behind their own poles, which each have a picture of their own.
local function part(key, up)
  local layers = {both(key)}
  for _, layer in pairs(layers) do layer.shift[2] = layer.shift[2] + up end
  data:extend({{type = "animation", name = name .. "-" .. key, layers = layers}})
end
local PLACES = #layout.trees + 1 -- for a tree, with the one that a tree has in a turned grove
for i = 1, PLACES do part("stool-" .. i, layout.behind) end
for i = 1, layout.kinds do part("pole-" .. i, -layout.height) end

-- The arm's clips. It carries a pole back the way it came, so that turn plays backward. The light of its work lamp is a
-- layer of its own, which the game shows only in the dark.
local function clip(key, more)
  local layers = {both(key, more)}
  local light = sheet("light-" .. key, more)
  light.draw_as_light = true
  light.blend_mode = "additive"
  layers[#layers + 1] = light
  for _, layer in pairs(layers) do layer.shift[2] = layer.shift[2] - layout.front end
  data:extend({{type = "animation", name = name .. "-" .. key, layers = layers}})
end
clip("turn")
do -- the arm at rest over the shed, its lamp off
  local layers = {both("turn", {frame_count = 1, line_length = 1})}
  for _, layer in pairs(layers) do layer.shift[2] = layer.shift[2] - layout.front end
  data:extend({{type = "animation", name = name .. "-rest", layers = layers}})
end
clip("turn-loaded", {run_mode = "backward"})
clip("strip")
for i = 1, PLACES do
  clip("reach-" .. i)
  clip("back-" .. i)
end

-- The water in the basin circles while the grove works and stands still while it does not: the engine plays it. The
-- basin at the foot of the arm is one animation, with the shed beside it. In the yard only the gauge's needle moves.
--
-- Turned, the grove has another yard: the inlet comes in from where one tree stood, and that tree stands in the south. The
-- basin's valves go with them, so the mast has a picture for each direction too. Its water is the same for all.
local LOOP, FLOW = sheets["mast-moving"].frame_count, 1 -- pictures, and their speed: measured, a new one every second tick
local WAYS = {north = "", east = "-east", south = "-south", west = "-west"} -- how a sheet's name ends, by where the grove faces
local yards, grounds, running = {}, {}, {always_draw = true, render_layer = "ground-patch-higher"}
for way, file in pairs(WAYS) do
  yards[way] = sheet("yard" .. file)
  running[way .. "_animation"] = sheet("water" .. file .. "-1", {animation_speed = FLOW})
  local shed_shadow, shed = both("shed")
  local mast_shadow, mast = both("mast" .. file)
  grounds[way] = {layers = {mast_shadow, mast, sheet("mast-moving"), shed_shadow, shed}}
  for _, layer in pairs(grounds[way].layers) do
    layer.repeat_count = LOOP / layer.frame_count
    layer.animation_speed = FLOW
  end
end

local wreck = require(path .. "remnants")
wreck.filename = path .. name .. "-remnants.png"
wreck.direction_count = 1

data:extend({
  {type = "recipe-category", name = cutting},
  {
    type = "corpse",
    name = name .. "-remnants",
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    hidden_in_factoriopedia = true,
    subgroup = "production-machine-remnants",
    order = "z[" .. name .. "]",
    selection_box = {{-3.5, -3.5}, {3.5, 3.5}},
    tile_width = 7,
    tile_height = 7,
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = wreck,
  },
  {
    type = "recipe",
    name = cutting,
    localised_name = {"entity-name." .. name},
    categories = {cutting},
    icon = "__base__/graphics/icons/wood.png",
    icon_size = 64,
    subgroup = "raw-resource",
    hidden = true,
    hidden_in_factoriopedia = false, -- so that the page of wood says where it comes from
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
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 1, result = name},
    max_health = 400,
    corpse = name .. "-remnants",
    dying_explosion = "big-explosion",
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
    integration_patch = yards,
    integration_patch_render_layer = "ground-patch",
    graphics_set = {animation = grounds, working_visualisations = {running}},
    water_reflection = -- from factorio-art examples/daisugi-grove/pack_reflection.py. Turned, one tree more stands in front, the same for all three.
    {
      pictures =
      {
        reflection(""), reflection("-turned"), reflection("-turned"), reflection("-turned"),
      },
      rotate = false,
      orientation_to_variation = true,
    },
    impact_category = "wood",
    circuit_connector = wires({4, -4.5, 63, 6}, {4, 37, 90, 4}, {4, 37, 90, 4}, {4, 37, 90, 4}), -- on the inlet; turned, at the foot of the shed's front post, where no pole passes
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    working_sound = -- the water; the arm's own sounds are played by the script, clip by clip
    {
      main_sounds = {{sound = {filename = sound .. "water.ogg", volume = 0.3, audible_distance_modifier = 0.4}, fade_in_ticks = 20, fade_out_ticks = 20}},
      max_sounds_per_prototype = 2,
    },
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
    enabled = false,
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

-- The arm's sounds. Each is as long as the clip it goes with, so a turn to each place of a tree has one of its own.
local function heard(key, volume, variations)
  local files = {}
  for i = 1, variations or 1 do files[i] = {filename = sound .. key .. (variations and "-" .. i or "") .. ".ogg", volume = volume} end
  return
  {
    type = "sound", name = name .. "-" .. key, category = "environment", variations = files,
    audible_distance_modifier = 0.6, aggregation = {max_count = 2, remove = true},
  }
end
data:extend({heard("cut", 0.5, 2), heard("strip", 0.5, 2)})
for i = 1, PLACES do data:extend({heard("turn-" .. i, 0.4)}) end
