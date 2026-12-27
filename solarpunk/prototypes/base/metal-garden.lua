-- Metal garden: plants with their roots in water draw the iron out of ordinary ground, and are pressed for it. A little iron ore that never
-- runs out, wherever there is water: half of what an electric mining drill gives, enough for one solar kiln (DESIGN.md).
--
-- It is a crafting machine with one fixed recipe, so the engine does it all and no script runs.
--
-- Art: factorio-art examples/metal-garden. How its pictures play together: solarpunk-metal-garden-graphics.lua.

local wires = require("prototypes.circuit-wires")

local name = "solarpunk-metal-garden"
local growing = "solarpunk-metal-growing"
local icon = "__solarpunk__/graphics/icons/metal-garden.png"
local ore = data.raw["item"]["iron-ore"]
local graphics = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")

local FAR = 0.5 -- how far one hears it, against the game's usual distance
local SECONDS, WATER = 4, 5 -- of one harvest, a second. Its pictures drop one lump every four seconds, and each is one ore

-- What one hears of it (factorio-art examples/metal-garden/sound): water runs all the time, the rest is in time with the pictures.
-- An accent's `frame` counts those of the state it names.
local function accent(during, frame, what, count, volume)
  local variations = {}
  for i = 1, count do variations[i] = {filename = "__solarpunk__/sound/metal-garden-" .. what .. "-" .. i .. ".ogg", volume = volume} end
  return {sound = {variations = variations, audible_distance_modifier = FAR}, play_for_working_visualisation = during, frame = frame}
end
local working_sound =
{
  main_sounds =
  {
    {
      sound = {filename = "__solarpunk__/sound/metal-garden-water.ogg", volume = 0.28, audible_distance_modifier = FAR},
      play_for_working_visualisations = {"starts", "step", "waits"},
      fade_in_ticks = 20,
      fade_out_ticks = 20,
    },
  },
  sound_accents =
  {
    accent("starts", 1, "roller", 2, 0.2), -- the roller comes down; it thumps half a second in, when it reaches the bed. Going up it is silent
    accent("step", 1, "press", 4, 0.25), -- the bed goes on by a row, and the roller presses the ripe flowers
    accent("step", 11, "mould", 3, 0.2), -- the wheel of moulds comes to rest
    accent("step", 20, "ore", 4, 0.2), -- a lump lands in the tray
  },
  max_sounds_per_prototype = 3,
}

local remnants = table.deepcopy(data.raw["corpse"]["assembling-machine-3-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name}
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.tile_width, remnants.tile_height = 5, 5
remnants.selection_box = {{-2.5, -2.5}, {2.5, 2.5}}
remnants.animation = graphics.remnants

data:extend({
  {type = "recipe-category", name = growing},
  {
    type = "recipe",
    name = growing,
    localised_name = {"entity-name." .. name},
    categories = {growing},
    icon = ore.icon,
    icon_size = ore.icon_size or 64,
    subgroup = "raw-resource",
    hidden = true,
    hidden_in_factoriopedia = false, -- so that the page of iron ore says where it comes from
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = SECONDS,
    ingredients = {{type = "fluid", name = "water", amount = WATER * SECONDS}},
    results = {{type = "item", name = "iron-ore", amount = 1}},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = name},
    max_health = 350,
    corpse = remnants.name,
    dying_explosion = "medium-explosion",
    collision_box = {{-2.3, -2.3}, {2.3, 2.3}},
    selection_box = {{-2.5, -2.5}, {2.5, 2.5}},
    drawing_box_vertical_extension = 1,
    crafting_categories = {growing},
    crafting_speed = 1,
    fixed_recipe = growing,
    show_recipe_icon = false,
    show_recipe_icon_on_map = false,
    energy_usage = "60kW",
    energy_source = {type = "electric", usage_priority = "secondary-input", drain = "0W"},
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    fluid_boxes =
    {
      {
        production_type = "input", filter = "water", volume = 2 * WATER * SECONDS,
        pipe_connections = {{flow_direction = "input", direction = defines.direction.north, position = {-2, -2}}},
      },
    },
    graphics_set = graphics.graphics_set,
    water_reflection = -- from art/reflection.py
    {
      pictures =
      {
        filename = "__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-reflection.png",
        priority = "extra-high",
        width = 40,
        height = 40,
        shift = {0.000, 2.500},
        variation_count = 1,
        scale = 5,
      },
      rotate = false,
      orientation_to_variation = false,
    },
    working_sound = working_sound,
    impact_category = "wood",
    circuit_connector = wires{26, -4.5, 63.5, 3}, -- on the basin, clear of the wheel
    circuit_wire_max_distance = default_circuit_wire_max_distance,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "extraction-machine",
    order = "z[solarpunk-metal-garden]",
    place_result = name,
    stack_size = 10,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "solarpunk-planter-box", amount = 6},
      {type = "item", name = "steel-plate", amount = 20},
      {type = "item", name = "pipe", amount = 20},
      {type = "item", name = "electronic-circuit", amount = 10},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
