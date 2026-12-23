-- Hot springs: rare warm pools in the land, and heat that is only borrowed.
--
--   spring -> spring tap (hot spring water, 90 °C) -> warm engine (power, water at 40 °C) -> warm pool, or any use of water
--
-- The engine does all of it without a script: generators give back what they have used since 2.1. The spring never
-- weakens, and nothing gets more out of it: no module, beacon or mining research. The limit is the warm water, since
-- the engine stops when it has nowhere to go. scripts/hot-springs.lua unlocks the technology and brings springs to
-- old saves. Study and measurements: research/hot-springs.md.
--
-- Still pictures, made in factorio-art, examples/hot-springs. PLACEHOLDERS: the icons and the technology's picture are
-- vanilla's, tinted, and the wrecks are vanilla's. Not for release.
local autoplace = require("resource-autoplace")

local spring, water = "solarpunk-hot-spring", "solarpunk-hot-spring-water"
local tap, engine, pool = "solarpunk-spring-tap", "solarpunk-warm-engine", "solarpunk-warm-pool"
local seeping = "solarpunk-warm-pool-seeping"
local FLOW = 30 -- a second, through all of the chain
local HOT, WARM = 90, 40 -- °C
local TINT = {0.55, 0.9, 0.85}
local STEADY = 300000 -- the size of every spring: the game calls it 100%

local function tinted(icon, size) return {{icon = "__base__/graphics/" .. icon .. ".png", icon_size = size or 64, tint = TINT}} end
-- A still picture and its shadow, both centred on the building, 64 pixels a tile.
local function still(name, file, size)
  local function layer(part, shadow)
    return {filename = "__solarpunk__/graphics/entity/" .. name .. "/" .. part .. ".png", width = size[1], height = size[2], scale = 0.5, draw_as_shadow = shadow}
  end
  return {layers = {layer(file), layer(file == "cold" and "shadow" or file .. "-shadow", true)}}
end
local function four_ways(name, sizes)
  local ways = {}
  for way, size in pairs(sizes) do ways[way] = still(name, way, size) end
  return ways
end

-- The spring ----------------------------------------------------------------------------------------

-- A placement set of its own: in the game's own set one more resource moves all the ore in land not yet seen (measured).
local placing = autoplace.resource_autoplace_settings
{
  name = spring, order = "c", autoplace_set_name = "solarpunk_hot_springs", seed1 = 777,
  base_density = 8.2, base_spots_per_km2 = 0.5, random_probability = 1 / 400,
  random_spot_size_minimum = 1, random_spot_size_maximum = 1,
  has_starting_area_placement = false, regular_rq_factor_multiplier = 1,
}
placing.richness_expression = tostring(STEADY)

local pumpjack, oil = data.raw["mining-drill"]["pumpjack"], data.raw["resource"]["crude-oil"]

data:extend({
  {type = "resource-category", name = spring},
  {type = "recipe-category", name = seeping},
  {type = "autoplace-control", name = spring, category = "resource", order = "a-z[" .. spring .. "]", richness = false,
   localised_name = {"", "[entity=" .. spring .. "] ", {"entity-name." .. spring}}},
  {
    type = "fluid",
    name = water,
    icons = tinted("icons/fluid/water"),
    subgroup = "fluid",
    order = "a[fluid]-a[water]-b[hot-spring-water]",
    default_temperature = 15, -- as water: the engine's power is counted from here
    max_temperature = 100,
    heat_capacity = data.raw["fluid"]["water"].heat_capacity,
    base_color = {0.05, 0.5, 0.55},
    flow_color = {0.55, 0.9, 0.85},
    auto_barrel = false, -- the heat is used where it comes up
  },
  {
    type = "resource",
    name = spring,
    icons = tinted("icons/crude-oil-resource"),
    flags = {"placeable-neutral"},
    category = spring,
    subgroup = "mineable-fluids",
    order = "a-b[" .. spring .. "]",
    infinite = true,
    highlight = true,
    minimum = STEADY,
    normal = STEADY,
    infinite_depletion_amount = 0,
    resource_patch_search_radius = 12,
    tree_removal_probability = 0.7,
    tree_removal_max_distance = 32 * 32,
    minable = {mining_time = 1, results = {{type = "fluid", name = water, amount = FLOW, temperature = HOT}}},
    walking_sound = oil.walking_sound,
    driving_sound = oil.driving_sound,
    working_sound = oil.working_sound,
    collision_box = {{-1.4, -1.4}, {1.4, 1.4}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    autoplace = placing,
    stage_counts = {0},
    stages = {sheet = {filename = "__solarpunk__/graphics/entity/" .. spring .. "/spring.png", priority = "extra-high",
      size = 320, frame_count = 4, variation_count = 1, scale = 0.5}},
    map_color = {0.2, 0.95, 0.9},
    map_grid = false,
    remove_decoratives = "true", -- no grass on the water
  },
})

local nauvis = data.raw["planet"]["nauvis"].map_gen_settings
nauvis.autoplace_controls[spring] = {}
nauvis.autoplace_settings.entity.settings[spring] = {}

-- The buildings --------------------------------------------------------------------------------------

local function item(name, icons, subgroup, order, stack)
  return {type = "item", name = name, icons = icons, subgroup = subgroup, order = order, place_result = name, stack_size = stack}
end
local function recipe(name, seconds, ingredients)
  for i, ingredient in ipairs(ingredients) do ingredients[i] = {type = "item", name = ingredient[1], amount = ingredient[2]} end
  return {type = "recipe", name = name, enabled = false, energy_required = seconds, ingredients = ingredients,
    results = {{type = "item", name = name, amount = 1}}}
end
local function pipe(flow, side, x, y) return {flow_direction = flow, direction = defines.direction[side], position = {x, y}} end

local tap_icons, engine_icons, pool_icons = tinted("icons/pumpjack"), tinted("icons/steam-engine"),
  {{icon = "__solarpunk__/graphics/icons/warm-pool.png", icon_size = 64}}

data:extend({
  {
    type = "mining-drill",
    name = tap,
    icons = tap_icons,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = tap},
    max_health = 200,
    corpse = "pumpjack-remnants",
    dying_explosion = "pumpjack-explosion",
    collision_box = {{-1.2, -1.2}, {1.2, 1.2}},
    selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
    drawing_box_vertical_extension = 1,
    resource_categories = {spring},
    mining_speed = 1,
    resource_searching_radius = 0.49,
    vector_to_place_result = {0, 0},
    energy_usage = "1W",
    energy_source = {type = "void"}, -- the spring rises by itself
    module_slots = 0,
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    uses_force_mining_productivity_bonus = false,
    output_fluid_box =
    {
      volume = 10 * FLOW,
      filter = water,
      pipe_covers = pipecoverspictures(),
      pipe_connections = {{flow_direction = "output", direction = defines.direction.north, position = {0, -1}}}, -- the middle: spring, engine and pool stand in one row
    },
    graphics_set = {animation = four_ways(tap, {north = {384, 320}, east = {384, 256}, south = {320, 320}, west = {320, 320}})},
    radius_visualisation_picture = pumpjack.radius_visualisation_picture,
    impact_category = "metal",
    working_sound = {sound = {filename = "__base__/sound/world/resources/crude-oil-1.ogg", volume = 0.5, audible_distance_modifier = 0.4}},
    circuit_connector = pumpjack.circuit_connector,
    circuit_wire_max_distance = pumpjack.circuit_wire_max_distance,
  },
  item(tap, tap_icons, "extraction-machine", "b[fluids]-b[" .. tap .. "]", 20),
  recipe(tap, 3, {{"steel-plate", 10}, {"stone-brick", 10}, {"pipe", 10}, {"iron-gear-wheel", 5}}),
})

local steam_engine = data.raw["generator"]["steam-engine"]
local engine_pictures = four_ways(engine, {north = {448, 512}, east = {512, 384}, south = {448, 512}, west = {512, 384}})
for way, picture in pairs(engine_pictures) do engine_pictures[way] = {animation = picture} end

data:extend({
  {
    type = "generator",
    name = engine,
    icons = engine_icons,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = engine},
    max_health = 400,
    corpse = "steam-engine-remnants",
    dying_explosion = "steam-engine-explosion",
    alert_icon_shift = util.by_pixel(0, -12),
    collision_box = {{-1.25, -2.35}, {1.25, 2.35}},
    selection_box = {{-1.5, -2.5}, {1.5, 2.5}},
    -- In at one end and out at the other, not through: a spring feeds one engine.
    fluid_box =
    {
      production_type = "input", filter = water, volume = 200,
      pipe_covers = pipecoverspictures(), pipe_connections = {pipe("input", "south", 0, 2)},
    },
    output_fluid_box =
    {
      production_type = "output", filter = "water", volume = 200,
      pipe_covers = pipecoverspictures(), pipe_connections = {pipe("output", "north", 0, -2)},
    },
    spent_fluid = {name = "water", amount = 1, temperature = WARM},
    fluid_usage_per_tick = FLOW / 60,
    minimum_input_temperature = 60,
    maximum_temperature = HOT,
    effectivity = 0.2, -- of 4.5 MW: 900 kW
    -- Before steam engines and turbines, after solar panels: the spring flows anyway, and fuel is saved.
    energy_source = {type = "electric", usage_priority = "primary-output"},
    pictures = engine_pictures,
    impact_category = "metal-large",
    open_sound = steam_engine.open_sound,
    close_sound = steam_engine.close_sound,
    working_sound =
    {
      sound = {filename = "__base__/sound/steam-engine-90bpm.ogg", volume = 0.35, speed = 0.75, speed_smoothing_window_size = 60, audible_distance_modifier = 0.6},
      match_speed_to_activity = true,
      max_sounds_per_prototype = 3,
      fade_in_ticks = 4,
      fade_out_ticks = 20,
    },
    perceived_performance = {minimum = 0.25, performance_to_activity_rate = 2},
  },
  item(engine, engine_icons, "energy", "b[steam-power]-e[" .. engine .. "]", 10),
  recipe(engine, 5, {{"engine-unit", 8}, {"steel-plate", 10}, {"copper-plate", 20}, {"pipe", 10}, {"electronic-circuit", 5}}),
})

-- The pool is a crafting machine without power, like the sprinkler, whose one recipe turns warm water into nothing.
local function picture(file) return {filename = "__solarpunk__/graphics/entity/" .. pool .. "/" .. file .. ".png", size = 512, scale = 0.5} end

data:extend({
  {
    type = "recipe",
    name = seeping,
    localised_name = {"entity-name." .. pool},
    categories = {seeping},
    icons = pool_icons,
    subgroup = "terrain",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = 1,
    ingredients = {{type = "fluid", name = "water", amount = FLOW, minimum_temperature = 30}},
    results = {},
  },
  {
    type = "assembling-machine",
    name = pool,
    icons = pool_icons,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = pool},
    max_health = 350,
    corpse = "big-remnants",
    dying_explosion = "big-explosion",
    collision_box = {{-3.2, -3.2}, {3.2, 3.2}},
    selection_box = {{-3.5, -3.5}, {3.5, 3.5}},
    crafting_categories = {seeping},
    crafting_speed = 1,
    fixed_recipe = seeping,
    show_recipe_icon = false,
    show_recipe_icon_on_map = false,
    energy_usage = "1W",
    energy_source = {type = "void"},
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    fluid_boxes =
    {
      { -- in the middle of any side, so an engine lines up with it, and the water runs on
        production_type = "input", filter = "water", volume = 10 * FLOW, pipe_covers = pipecoverspictures(),
        pipe_connections =
        {
          pipe("input-output", "north", 0, -3), pipe("input-output", "south", 0, 3),
          pipe("input-output", "west", -3, 0), pipe("input-output", "east", 3, 0),
        },
      },
    },
    graphics_set =
    {
      animation = still(pool, "cold", {512, 512}),
      working_visualisations = {{fadeout = true, always_draw = false, animation = picture("warm")}},
    },
    impact_category = "stone",
    custom_tooltip_fields = {{name = {"solarpunk.drinks-water"}, value = {"solarpunk.per-second", tostring(FLOW)}}},
  },
  item(pool, pool_icons, "terrain", "c[landfill]-w[" .. pool .. "]", 10),
  recipe(pool, 5, {{"stone-brick", 30}, {"wood", 10}, {"pipe", 5}}),
  {
    type = "technology",
    name = "solarpunk-hot-springs",
    icons = tinted("technology/steam-power", 256),
    prerequisites = {"fluid-handling"},
    effects =
    {
      {type = "unlock-recipe", recipe = tap},
      {type = "unlock-recipe", recipe = engine},
      {type = "unlock-recipe", recipe = pool},
    },
    research_trigger =
    {
      type = "scripted",
      icons = tinted("icons/crude-oil-resource"),
      trigger_description = {"solarpunk.hot-springs-trigger"},
    },
  },
})
