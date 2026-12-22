-- Sprinkler: a woven bamboo tower with a turning copper ring that rains over the planter boxes round it, so they need no pipes.
--
-- It is a crafting machine without power, whose one recipe turns water into nothing. So the engine does
-- the running: the water, the turning ring, the rain and its sound, all of which stop when it runs dry
-- and cost no script. A box in the rain only asks whether the machine is working (scripts/planter-box.lua).
-- Art and sound come from factorio-art, examples/sprinkler.
local garden = require("prototypes.base.planter-garden")

local name = "solarpunk-sprinkler"
local raining = "solarpunk-sprinkling"
local icon = "__solarpunk__/graphics/icons/sprinkler.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sheets = require(path .. "sheets")

local SECONDS = 2 -- of rain in a craft
local TURN = 64   -- ticks in a quarter turn of the ring, which is one loop of its sheet and of the rain's

local function layer(sheet, more)
  local made = table.deepcopy(sheets[sheet])
  made.filename, made.scale = path .. sheet .. ".png", 0.5
  for k, v in pairs(more or {}) do made[k] = v end
  return made
end

local connections = {}
for _, side in pairs({"north", "east", "south", "west"}) do -- water runs through, as through a pipe
  connections[#connections + 1] = {flow_direction = "input-output", direction = defines.direction[side], position = {0, 0}}
end

data:extend({
  {type = "recipe-category", name = raining},
  {
    type = "recipe",
    name = raining,
    localised_name = {"entity-name." .. name},
    categories = {raining},
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = SECONDS,
    ingredients = {{type = "fluid", name = "water", amount = garden.sprinkles * SECONDS}},
    results = {},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.2, result = name},
    max_health = 150,
    corpse = "pipe-remnants",
    dying_explosion = "pipe-explosion",
    collision_box = {{-0.29, -0.29}, {0.29, 0.29}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 1.8,
    crafting_categories = {raining},
    crafting_speed = 1,
    fixed_recipe = raining,
    show_recipe_icon = false,
    show_recipe_icon_on_map = false,
    energy_usage = "1W",
    energy_source = {type = "void"},
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    fluid_boxes = {{production_type = "input", filter = "water", volume = 50, pipe_connections = connections}},
    graphics_set =
    {
      animation = {layers =
      {
        layer("shadow", {draw_as_shadow = true, repeat_count = sheets.head.frame_count, animation_speed = sheets.head.frame_count / TURN}),
        layer("post", {repeat_count = sheets.head.frame_count, animation_speed = sheets.head.frame_count / TURN}),
        layer("head", {animation_speed = sheets.head.frame_count / TURN}),
      }},
      working_visualisations =
      {
        {
          fadeout = true, render_layer = "ground-patch",
          animation = {filename = path .. "damp.png", size = 224, scale = 2},
        },
        {
          fadeout = true, render_layer = "higher-object-under",
          animation =
          {
            filename = path .. "rain.png", width = 448, height = 480, line_length = 6, frame_count = 24,
            animation_speed = 24 / TURN, shift = {0, -0.5},
          },
        },
      },
    },
    impact_category = "metal",
    working_sound =
    {
      sound = {filename = "__solarpunk__/sound/sprinkler-rain.ogg", volume = 0.35, audible_distance_modifier = 0.5},
      max_sounds_per_prototype = 2, fade_in_ticks = 20, fade_out_ticks = 30,
    },
    custom_tooltip_fields =
    {
      {name = {"solarpunk.rain-reach"}, value = {"solarpunk.tiles", tostring(garden.rain)}},
      {name = {"solarpunk.drinks-water"}, value = {"solarpunk.per-second", tostring(garden.sprinkles)}},
    },
    radius_visualisation_specification =
    {
      sprite = {filename = path .. "reach.png", size = 480, scale = 1},
      distance = garden.rain + 1, -- the picture has a tile of margin
    },
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-t[solarpunk-planter-box]-b[sprinkler]",
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- unlocked by Gardening
    energy_required = 1,
    ingredients =
    {
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "pipe", amount = 4},
      {type = "item", name = "copper-plate", amount = 4},
      {type = "item", name = "stone-brick", amount = 4},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
