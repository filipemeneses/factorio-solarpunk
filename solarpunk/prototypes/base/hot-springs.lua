-- Hot springs: rare warm pools in the land, and heat that is only borrowed.
--
--   spring -> spring tap (hot spring water, 90 °C) -> warm engine (power, water at 40 °C) -> warm pool, or any use of water
--
-- The engine does all of it without a script: generators give back what they have used since 2.1. The spring never
-- weakens, and nothing gets more out of it: no module, beacon or mining research. The limit is the warm water, since
-- the engine stops when it has nowhere to go. scripts/hot-springs.lua unlocks the technology and brings springs to
-- old saves. Study and measurements: research/hot-springs.md.
--
-- Art and sounds: factorio-art, examples/hot-springs.
local autoplace = require("resource-autoplace")
local wires = require("prototypes.circuit-wires")

local spring, water = "solarpunk-hot-spring", "solarpunk-hot-spring-water"
local tap, engine, pool = "solarpunk-spring-tap", "solarpunk-warm-engine", "solarpunk-warm-pool"
local seeping = "solarpunk-warm-pool-seeping"
local FLOW = 30 -- a second, through all of the chain
local HOT, WARM = 90, 40 -- °C
local STEADY = 300000 -- the size of every spring: the game calls it 100%

local function own_icon(name) return {{icon = "__solarpunk__/graphics/icons/" .. name .. ".png", icon_size = 64}} end
local ENTITY = "__solarpunk__/graphics/entity/"

-- The four facings of a building made with factorio-art's kit: still parts, moving parts if it has any, shadow.
local function four_ways(name, frames, speed)
  local path = ENTITY .. name .. "/" .. name
  local function layer(sheet, extra)
    extra.scale, extra.animation_speed = 0.5, speed
    if extra.frame_count then extra.allow_forced_downscale = true else extra.repeat_count = frames end
    -- Packed as 4x4 pieces: the empty space between its moving parts stays out of video memory. The still part too, or the game crashes as one quits.
    if name == engine and not extra.draw_as_shadow then extra.dice = 4 end
    return util.sprite_load(path .. sheet, extra)
  end
  local ways = {}
  for way, suffix in pairs{north = "", east = "-east", south = "-south", west = "-west"} do
    ways[way] = {layers = {layer(suffix .. "-base", {}), layer(suffix .. "-shadow", {draw_as_shadow = true})}}
    if frames > 1 then table.insert(ways[way].layers, 2, layer(suffix .. "-anim", {frame_count = frames})) end
  end
  return ways
end

-- What is left of a destroyed building, for 15 minutes as in vanilla. `ways`: the pictures on its sheet, when it lies two ways.
local function wreck(name, width, height, subgroup, order, picture, ways)
  picture.scale, picture.direction_count = 0.5, ways and 4 or 1
  if ways then
    local both = {filename = ENTITY .. name .. "/wreck.png", width_in_frames = 1, height_in_frames = ways}
    picture.stripes = {both, both} -- north and south lie alike, and east and west
  else
    picture.filename = ENTITY .. name .. "/wreck.png"
  end
  return
  {
    type = "corpse",
    name = name .. "-remnants",
    icons = own_icon((name:gsub("^solarpunk%-", ""))),
    flags = {"placeable-neutral", "not-on-map"},
    hidden_in_factoriopedia = true,
    subgroup = subgroup,
    order = order,
    selection_box = {{-width / 2, -height / 2}, {width / 2, height / 2}},
    tile_width = width,
    tile_height = height,
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = picture,
  }
end

local function loop(name, volume, reach)
  return {filename = "__solarpunk__/sound/" .. name .. ".ogg", volume = volume, audible_distance_modifier = reach}
end

-- Steam from a gas simulation, a loop of 48 pictures at half the usual sharpness, as steam is soft.
local function steam(name, width, height, shift, strength)
  return
  {
    filename = ENTITY .. name .. "/steam.png", width = width, height = height, frame_count = 48, line_length = 8, scale = 1,
    animation_speed = 0.25, shift = shift, tint = {strength, strength, strength, strength},
  }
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

-- Springs are for whoever asks for them (the user, 2027-01-01). A box under Resources always begins ticked, whatever a mod says, so
-- the map generator has a choice of its own for them under Terrain, which begins at "No". The map setting of scripts/hot-springs.lua turns the same switch.
local choice = "solarpunk-hot-springs"
placing.probability_expression = "(" .. placing.probability_expression .. ") * var('" .. choice .. "')"

local pumpjack, oil = data.raw["mining-drill"]["pumpjack"], data.raw["resource"]["crude-oil"]

data:extend({
  {type = "noise-expression", name = choice, intended_property = choice, order = "a", expression = "0"},
  {type = "noise-expression", name = choice .. "-some", intended_property = choice, order = "b", expression = "1"},
  {type = "resource-category", name = spring},
  {type = "recipe-category", name = seeping},
  {type = "autoplace-control", name = spring, category = "resource", order = "a-z[" .. spring .. "]", richness = false,
   hidden = true, -- kept for maps of 0.30.0 and before, whose players had its sliders
   localised_name = {"", "[entity=" .. spring .. "] ", {"entity-name." .. spring}}},
  {
    type = "fluid",
    name = water,
    icons = own_icon("hot-spring-water"),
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
    icons = own_icon("hot-spring"),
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
    stages = {sheet = {filename = ENTITY .. spring .. "/spring.png", priority = "extra-high",
      width = 256, height = 192, frame_count = 4, variation_count = 1, scale = 0.5}},
    draw_stateless_visualisation_under_building = true, -- the tap is an open frame: the water shows and steams through it
    stateless_visualisation =
    {
      {count = 1, render_layer = "decorative", animation = {filename = ENTITY .. spring .. "/water.png", priority = "extra-high",
        width = 80, height = 64, frame_count = 32, line_length = 8, scale = 0.5, shift = {0, -0.0625}, animation_speed = 0.25}},
      {count = 1, render_layer = "smoke", animation = steam(spring, 112, 112, {0.625, -1.25}, 0.7)},
    },
    map_color = {0.2, 0.95, 0.9},
    map_grid = false,
    remove_decoratives = "true", -- no grass on the water
  },
})

local nauvis = data.raw["planet"]["nauvis"].map_gen_settings
nauvis.autoplace_controls[spring] = {}
nauvis.autoplace_settings.entity.settings[spring] = {}

-- The buildings --------------------------------------------------------------------------------------

local function item(name, icons, stack)
  return {type = "item", name = name, icons = icons, place_result = name, stack_size = stack}
end
local function recipe(name, seconds, ingredients)
  for i, ingredient in ipairs(ingredients) do ingredients[i] = {type = "item", name = ingredient[1], amount = ingredient[2]} end
  return {type = "recipe", name = name, enabled = false, energy_required = seconds, ingredients = ingredients,
    results = {{type = "item", name = name, amount = 1}}}
end
local function pipe(flow, side, x, y) return {flow_direction = flow, direction = defines.direction[side], position = {x, y}} end

local tap_icons, engine_icons, pool_icons = own_icon("spring-tap"), own_icon("warm-engine"), own_icon("warm-pool")

data:extend({
  {
    type = "mining-drill",
    name = tap,
    icons = tap_icons,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = tap},
    max_health = 200,
    corpse = tap .. "-remnants",
    dying_explosion = "storage-tank-explosion", -- dark scraps, not the green ones of a pumpjack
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
    graphics_set = {animation = four_ways(tap, 16, 0.4)}, -- the wheel in the flow glass turns while water runs
    radius_visualisation_picture = pumpjack.radius_visualisation_picture,
    impact_category = "metal",
    working_sound = {sound = loop("spring-tap", 0.6, 0.5), max_sounds_per_prototype = 2, fade_in_ticks = 60, fade_out_ticks = 180},
    circuit_connector = wires{27, 24, 15.5, 3}, -- the same whichever side the outlet is on
    circuit_wire_max_distance = default_circuit_wire_max_distance,
  },
  wreck(tap, 3, 3, "extraction-machine-remnants", "a-c-b", {width = 254, height = 220}),
  item(tap, tap_icons, 20),
  recipe(tap, 3, {{"steel-plate", 10}, {"stone-brick", 10}, {"pipe", 10}, {"iron-gear-wheel", 5}}),
})

local steam_engine = data.raw["generator"]["steam-engine"]
local engine_pictures = four_ways(engine, 32, 0.5) -- the fans over the cooler, the generator's poles in their cage, the turbine's governor and the feed pump's crank
for way, picture in pairs(engine_pictures) do engine_pictures[way] = {animation = picture} end

data:extend({
  {
    type = "generator",
    name = engine,
    icons = engine_icons,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = engine},
    max_health = 400,
    corpse = engine .. "-remnants",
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
    water_reflection = -- from art/reflection.py; one picture for each way it lies, as the steam engine's
    {
      pictures = {filename = ENTITY .. engine .. "/" .. engine .. "-reflection.png", priority = "extra-high", width = 40, height = 44, shift = {0.000, 2.656}, variation_count = 2, repeat_count = 2, scale = 5},
      rotate = false,
      orientation_to_variation = true,
    },
    impact_category = "metal-large",
    open_sound = steam_engine.open_sound,
    close_sound = steam_engine.close_sound,
    working_sound =
    {
      sound = loop("warm-engine", 0.6, 0.6),
      match_speed_to_activity = true,
      max_sounds_per_prototype = 3,
      fade_in_ticks = 4,
      fade_out_ticks = 20,
    },
    perceived_performance = {minimum = 0.25, performance_to_activity_rate = 2},
  },
  wreck(engine, 3, 5, "energy-remnants", "a-b-c", {width = 402, height = 420}, 2),
  item(engine, engine_icons, 10),
  recipe(engine, 5, {{"engine-unit", 8}, {"steel-plate", 10}, {"copper-plate", 20}, {"pipe", 10}, {"electronic-circuit", 5}}),
})

-- The pool is a crafting machine without power, like the sprinkler, whose one recipe turns warm water into nothing.
local function picture(file, extra)
  extra = extra or {}
  extra.filename, extra.scale = ENTITY .. pool .. "/" .. file .. ".png", extra.scale or 0.5
  extra.width, extra.height = extra.width or 512, extra.height or 512
  return extra
end

-- The pool takes a second's water at a time, so with less than a full flow it stops and starts, and a look that followed
-- it would jump every second. So it warms up in 26 s, stays warm for 19 s after the last water, and cools in 26 s.
-- The states hold that: `fadeout` would override them. A state lasts 2 * duration + 1 ticks (measured), and in it every
-- picture plays its loop once, whatever its `animation_speed`. So all have one duration, which gives steam of 193 ticks.
local STEPS, STAYS, LASTS = 8, 6, 96
local states, looks_warm = {{name = "cold", duration = 1, next_active = "warming-1", next_inactive = "cold"}}, {"warm"}
local function state(name, duration, active, inactive)
  table.insert(states, {name = name, duration = duration, next_active = active, next_inactive = inactive or active})
end
state("warm", LASTS, "warm", "resting-1")
for i = 1, STAYS do
  state("resting-" .. i, LASTS, "warm", i < STAYS and "resting-" .. i + 1 or "cooling-" .. STEPS)
  table.insert(looks_warm, "resting-" .. i)
end
for i = 1, STEPS do
  local warmer = i < STEPS and "warming-" .. i + 1 or "warm"
  state("warming-" .. i, LASTS, warmer)
  state("cooling-" .. i, LASTS, warmer, i > 1 and "cooling-" .. i - 1 or "cold")
end

-- Warm water: the shore stands still, the middle moves over it with the fall and its rings, and steam rises.
local warm = {}
local function show(when, animation, layer)
  table.insert(warm, {always_draw = true, draw_in_states = when, constant_speed = true, render_layer = layer, animation = animation})
end
local function warm_water(when, strength)
  local tint = {strength, strength, strength, strength}
  show(when, picture("warm", {tint = tint}))
  show(when, picture("water", {width = 328, height = 348, frame_count = 32, line_length = 16, shift = {0, -0.09375},
    animation_speed = 0.25, allow_forced_downscale = true, tint = tint, dice = 4}))
  show(when, steam(pool, 240, 256, {0.75, -0.875}, 0.95 * strength), "smoke")
end
warm_water(looks_warm, 1)
for i = 1, STEPS do warm_water({"warming-" .. i, "cooling-" .. i}, i / (STEPS + 1)) end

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
    corpse = pool .. "-remnants",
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
      animation = {layers = {picture("cold"), picture("shadow", {draw_as_shadow = true})}},
      working_visualisations = warm,
      states = states,
    },
    impact_category = "stone",
    circuit_connector = wires{26, -22.5, 93, 3},
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    working_sound =
    {
      sound = loop("warm-pool", 0.6, 0.5),
      max_sounds_per_prototype = 2,
      fade_in_ticks = 60,
      fade_out_ticks = 180, -- it drinks by the second: with little water the trickle ebbs rather than stops
    },
    custom_tooltip_fields = {{name = {"solarpunk.drinks-water"}, value = {"solarpunk.per-second", tostring(FLOW)}}},
  },
  wreck(pool, 7, 7, "production-machine-remnants", "z[" .. pool .. "]", {width = 536, height = 570, shift = util.by_pixel(-2, 1.5)}),
  item(pool, pool_icons, 10),
  recipe(pool, 5, {{"stone-brick", 30}, {"wood", 10}, {"pipe", 5}}),
  {
    type = "technology",
    name = "solarpunk-hot-springs",
    icon = "__solarpunk__/graphics/technology/hot-springs.png",
    icon_size = 256,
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
      icons = own_icon("hot-spring"),
      trigger_description = {"solarpunk.hot-springs-trigger"},
    },
  },
})
