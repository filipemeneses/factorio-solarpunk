-- Biogas: a digester turns wood, fish and honey into gas and a little fertilizer, and a generator burns the
-- gas. Spoilage joins the feedstock with Space Age (prototypes/compat/space-age.lua).
-- Art: factorio-art examples/biogas-digester (through art/make_digester_levels.py) and
-- examples/biogas-generator. Recipes confirmed by the user (DESIGN.md).

require("sound-util")
local wires = require("prototypes.circuit-wires")

local fluid = "solarpunk-biogas"
local digester = "solarpunk-biogas-digester"
local generator = "solarpunk-biogas-generator"
local fertilizer = "solarpunk-fertilizer"
local digestion = "solarpunk-digestion"
local haze = "solarpunk-biogas-haze"
local icons = "__solarpunk__/graphics/icons/"

-- Space Age: both buildings freeze on Aquilo unless heated. (Without the feature the game rejects
-- heating_energy.) The generator's frozen pictures fit any frame of its flywheel.
local freezes = feature_flags["freezing"]

local function sheets(name, frames, speed)
  local path = "__solarpunk__/graphics/entity/" .. name .. "/" .. name
  return function(sheet, extra)
    extra.priority = "high"
    extra.scale = require(path .. sheet).scale or 0.5 -- sheets shrunk by art/shrink_sheets.py say so
    extra.animation_speed = speed
    extra.allow_forced_downscale = (extra.frame_count or 1) > 1 -- as vanilla's big animations: weak GPUs may halve them
    if not (extra.frame_count or extra.variation_count) then extra.repeat_count = frames end
    return util.sprite_load(path .. sheet, extra)
  end
end

-- What is left of a destroyed building, for 15 minutes as in vanilla.
local function remnants(name, size, subgroup, order, animation)
  return
  {
    type = "corpse",
    name = name .. "-remnants",
    icon = icons .. name:gsub("^solarpunk%-", "") .. ".png",
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    hidden_in_factoriopedia = true,
    subgroup = subgroup,
    order = order,
    selection_box = {{-size / 2, -size / 2}, {size / 2, size / 2}},
    tile_width = size,
    tile_height = size,
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = animation,
  }
end

-- The digester's four pictures, by the suffix of their sheets. All four share one stirrer.
local ways = {north = "", east = "-east", south = "-south", west = "-west"}

data:extend({
  {type = "recipe-category", name = digestion},
  {
    type = "fluid",
    name = fluid,
    icon = icons .. "biogas.png",
    icon_size = 64,
    subgroup = "fluid",
    order = "a[fluid]-b[oil]-c[biogas]",
    default_temperature = 25,
    base_color = {0.79, 0.83, 0.42}, -- the band painted on every biogas pipe, #c9d36a
    flow_color = {0.93, 0.95, 0.72},
    fuel_value = "100kJ",
  },
})

-- Digester ------------------------------------------------------------------------------------------

local STIR = 48 -- pictures in a turn of the stirrer, which takes 4 seconds
local pit = sheets(digester, STIR, 0.2)

local digester_animation = {}
for direction, way in pairs(ways) do
  digester_animation[direction] = {layers =
  {
    pit(way .. "-shadow", {frame_count = 1, repeat_count = STIR, draw_as_shadow = true}),
    pit(way .. "-base", {}),
    pit("-anim", {frame_count = STIR}),
    -- The drum at its lowest, for previews and ghosts. scripts/biogas-digester.lua draws the drum's
    -- real height over it, with the two animations below: frame 1 is empty, frame 16 full.
    pit(way .. "-empty", {}),
  }}
  local level = pit(way .. "-level", {frame_count = 16})
  level.type, level.name = "animation", digester .. way .. "-level"
  local shadow = pit(way .. "-shadow", {frame_count = 16, draw_as_shadow = true})
  shadow.type, shadow.name = "animation", digester .. way .. "-level-shadow"
  data:extend({level, shadow})
  if freezes then
    -- The frost on the drum at each height, which scripts/biogas-digester.lua draws last.
    local frost = pit(way .. "-level-frozen", {frame_count = 16})
    frost.type, frost.name = "animation", digester .. way .. "-level-frozen"
    data:extend({frost})
  end
end

-- The frost on the stirrer fits its first frame.
local digester_graphics =
{
  animation = digester_animation,
  reset_animation_when_frozen = true,
  -- Vapour off the warm slurry, while it works. Nothing rises behind the drum, so one sheet lies over all its heights,
  -- in the layer above the drum that scripts/biogas-digester.lua draws. Half the usual sharpness: steam is soft.
  working_visualisations =
  {
    {
      fadeout = true,
      constant_speed = true,
      render_layer = "smoke",
      animation =
      {
        filename = "__solarpunk__/graphics/entity/solarpunk-biogas-digester/steam.png",
        width = 168, height = 116, frame_count = 48, line_length = 8, scale = 1, shift = {0.375, 0.0625},
        animation_speed = 0.25,
      },
    },
  },
}
if freezes then
  digester_graphics.frozen_patch = {}
  for direction, way in pairs(ways) do digester_graphics.frozen_patch[direction] = pit(way .. "-frozen", {}) end
end

local wreck = sheets(digester, 1)
data:extend({remnants(digester, 4, "production-machine-remnants", "z[solarpunk-biogas-digester]",
  {wreck("-remnants", {}), wreck("-remnants-2", {}), wreck("-remnants-3", {})})}) -- the game picks one

local stirring = {}
for i = 1, 3 do
  stirring[i] = {filename = "__base__/sound/chemical-plant-" .. i .. ".ogg", volume = 0.2, speed = 0.7}
end

data:extend({
  {
    type = "furnace",
    name = digester,
    icon = icons .. "biogas-digester.png",
    icon_size = 64,
    flags = {"placeable-neutral", "placeable-player", "player-creation"},
    minable = {mining_time = 0.5, result = digester},
    max_health = 350,
    corpse = digester .. "-remnants",
    dying_explosion = "medium-explosion",
    collision_box = {{-1.7, -1.7}, {1.7, 1.7}},
    selection_box = {{-2, -2}, {2, 2}},
    drawing_box_vertical_extension = 0.5,
    crafting_categories = {digestion},
    crafting_speed = 1,
    source_inventory_size = 1,
    result_inventory_size = 1,
    cant_insert_at_source_message_key = "inventory-restriction.solarpunk-cant-be-digested",
    module_slots = 0,
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = true},
    energy_usage = "30kW",
    energy_source = {type = "electric", usage_priority = "secondary-input", drain = "0W"},
    fluid_boxes =
    {
      {
        production_type = "output",
        filter = fluid,
        volume = 200,
        pipe_covers = pipecoverspictures(),
        pipe_connections = {{flow_direction = "output", direction = defines.direction.west, position = {-1.5, -0.5}}},
      },
    },
    graphics_set = digester_graphics,
    heating_energy = freezes and "100kW" or nil, -- as vanilla's chemical plant and storage tank
    icon_draw_specification = {shift = {0, -0.3}},
    impact_category = "metal",
    circuit_connector = wires{27, 27.5, 46, 3}, -- the same whichever side the pipe is on
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    open_sound = data.raw["storage-tank"]["storage-tank"].open_sound,
    close_sound = data.raw["storage-tank"]["storage-tank"].close_sound,
    water_reflection = -- from art/reflection.py, with the drum half way up
    {
      pictures =
      {
        filename = "__solarpunk__/graphics/entity/" .. digester .. "/" .. digester .. "-reflection.png",
        priority = "extra-high",
        width = 32,
        height = 28,
        shift = {-0.156, 1.719},
        variation_count = 1,
        scale = 5,
      },
      rotate = false,
      orientation_to_variation = false,
    },
    working_sound =
    {
      main_sounds =
      {
        -- slow bubbles: the seep of a crude oil patch
        {sound = {filename = "__base__/sound/world/resources/crude-oil-1.ogg", volume = 0.5, audible_distance_modifier = 0.4}, fade_in_ticks = 10, fade_out_ticks = 40},
        -- the stirrer: the churn of the chemical plant, slowed down and quiet
        {sound = {variations = stirring, audible_distance_modifier = 0.4}, fade_in_ticks = 10, fade_out_ticks = 40},
      },
      max_sounds_per_prototype = 3,
    },
  },
  {
    type = "item",
    name = digester,
    icon = icons .. "biogas-digester.png",
    icon_size = 64,
    subgroup = "production-machine",
    order = "z[solarpunk-biogas-digester]",
    place_result = digester,
    stack_size = 20,
  },
  {
    type = "recipe",
    name = digester,
    enabled = false,
    energy_required = 3,
    ingredients =
    {
      {type = "item", name = "steel-plate", amount = 10},
      {type = "item", name = "stone-brick", amount = 20},
      {type = "item", name = "pipe", amount = 5},
      {type = "item", name = "iron-gear-wheel", amount = 5},
    },
    results = {{type = "item", name = digester, amount = 1}},
  },
})

-- Every feedstock gives 3 biogas/s and one fertilizer to about 50 biogas. One item to a batch: a furnace
-- takes no second kind of item while it holds the first, so on a mixed belt a part of a larger batch
-- would jam it.
local function digest(item, icon, gas)
  return
  {
    type = "recipe",
    name = "solarpunk-biogas-from-" .. item,
    localised_name = {"recipe-name.solarpunk-biogas-from", {"item-name." .. item}},
    icons =
    {
      {icon = icons .. "biogas.png", icon_size = 64},
      {icon = icon, icon_size = 64, scale = 0.25, shift = {-8, -8}},
    },
    categories = {digestion},
    subgroup = "fluid-recipes",
    order = "z[solarpunk-biogas]-" .. string.format("%03d", 100 - gas),
    enabled = false,
    hide_from_player_crafting = true,
    always_show_made_in = true,
    allow_productivity = false,
    allow_decomposition = false,
    auto_recycle = false,
    energy_required = gas / 3,
    ingredients = {{type = "item", name = item, amount = 1}},
    results =
    {
      {type = "fluid", name = fluid, amount = gas},
      -- Always of normal quality: another quality would not fit in the slot beside it, and stop the gas.
      {type = "item", name = fertilizer, amount = 1, independent_probability = gas / 50, quality_max = "normal"},
    },
    main_product = fluid,
  }
end

data:extend({
  digest("wood", "__base__/graphics/icons/wood.png", 20),
  digest("raw-fish", "__base__/graphics/icons/fish.png", 50),
  digest("solarpunk-honey", icons .. "honey.png", 30),
})

-- Refining: a chemical plant makes petroleum gas of the output of two digesters, for plastic, sulfur and
-- the rest. Six biogas to one, since 20 petroleum gas makes a solid fuel of 12 MJ, and 120 biogas burn as
-- much: the detour through solid fuel gains nothing.
data:extend({
  {
    type = "recipe",
    name = "solarpunk-petroleum-gas-from-biogas",
    icons =
    {
      {icon = "__base__/graphics/icons/fluid/petroleum-gas.png", icon_size = 64},
      {icon = icons .. "biogas.png", icon_size = 64, scale = 0.25, shift = {-8, -8}},
    },
    categories = {"chemistry"},
    subgroup = "fluid-recipes",
    order = "z[solarpunk-biogas]-z[petroleum-gas]",
    enabled = false,
    allow_productivity = true, -- as cracking
    allow_decomposition = false, -- raw material totals keep counting petroleum gas as such
    auto_recycle = false,
    energy_required = 5,
    ingredients = {{type = "fluid", name = fluid, amount = 30}},
    results = {{type = "fluid", name = "petroleum-gas", amount = 5}},
    main_product = "",
    crafting_machine_tint =
    {
      primary = {0.79, 0.83, 0.42}, -- biogas
      secondary = {0.768, 0.631, 0.768}, -- vanilla's petroleum gas
      tertiary = {0.93, 0.95, 0.72},
      quaternary = {0.564, 0.364, 0.564},
    },
  },
  {
    type = "technology",
    name = "solarpunk-biogas-refining",
    icons =
    {
      {icon = "__solarpunk__/graphics/technology/biogas.png", icon_size = 256},
      {icon = "__base__/graphics/icons/fluid/petroleum-gas.png", icon_size = 64, scale = 0.8, shift = {38, 38}},
    },
    effects = {{type = "unlock-recipe", recipe = "solarpunk-petroleum-gas-from-biogas"}},
    prerequisites = {fluid, "oil-processing"},
    research_trigger = {type = "craft-fluid", fluid = fluid, amount = 5000}, -- the game counts it
  },
})

-- Generator -----------------------------------------------------------------------------------------

local pictures, speed = 64, 0.6 -- one turn of the wheel, in 107 ticks at full power
local engine = sheets(generator, pictures, speed)

local function engine_picture(way)
  return
  {
    animation = {layers =
    {
      engine(way .. "-base", {}),
      engine("-anim", {frame_count = pictures}), -- the flywheel looks the same in both
      engine(way .. "-shadow", {draw_as_shadow = true}),
    }},
    frozen_patch = freezes and engine(way .. "-frozen", {}) or nil,
  }
end

-- The cylinder fires once a turn, and each time a puff leaves the exhaust: vanilla's smoke, by reference, but paler and gone sooner.
local puff = table.deepcopy(data.raw["trivial-smoke"]["light-smoke"])
puff.name = haze
puff.color = {0.5, 0.5, 0.47, 0.55}
puff.duration = 240
puff.fade_in_duration = 4
puff.fade_away_duration = 230
puff.spread_duration = 240
puff.start_scale = 0.22
puff.end_scale = 0.9

data:extend({
  puff,
  remnants(generator, 3, "energy-remnants", "a-b-b", sheets(generator, 1)("-remnants", {direction_count = 4})),
  {
    type = "generator",
    name = generator,
    icon = icons .. "biogas-generator.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = generator},
    max_health = 350,
    corpse = generator .. "-remnants",
    dying_explosion = "medium-explosion",
    alert_icon_shift = util.by_pixel(0, -12),
    collision_box = {{-1.2, -1.2}, {1.2, 1.2}},
    selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
    drawing_box_vertical_extension = 1.2,
    fluid_box =
    {
      production_type = "input",
      filter = fluid,
      volume = 100,
      pipe_covers = pipecoverspictures(),
      pipe_connections =
      {
        {flow_direction = "input-output", direction = defines.direction.north, position = {0, -1}},
        {flow_direction = "input-output", direction = defines.direction.south, position = {0, 1}},
      },
    },
    burns_fluid = true,
    scale_fluid_usage = true,
    fluid_usage_per_tick = 0.1, -- of 100 kJ each: 600 kW
    max_power_output = "600kW",
    maximum_temperature = 25,
    energy_source =
    {
      type = "electric",
      usage_priority = "secondary-output",
      emissions_per_minute = {pollution = 2},
    },
    two_direction_only = true,
    pictures = {north = engine_picture(""), east = engine_picture("-east")},
    smoke =
    {
      {
        name = haze,
        -- the exhaust pipe's mouth, in the same place in both pictures
        north_position = {-0.46, -2.52},
        east_position = {-0.46, -2.52},
        frequency = speed / pictures, -- a puff a turn
        starting_vertical_speed = 0.04,
        starting_frame_deviation = 60,
      },
    },
    heating_energy = freezes and "50kW" or nil, -- as the steam engine and turbine
    impact_category = "metal-large",
    working_sound =
    {
      -- the steam engine's 90 beats a minute, slowed to two for each turn of the wheel
      sound = {filename = "__base__/sound/steam-engine-90bpm.ogg", volume = 0.45, speed = 2 * 3600 * speed / pictures / 90, speed_smoothing_window_size = 60, audible_distance_modifier = 0.6},
      match_speed_to_activity = true,
      max_sounds_per_prototype = 3,
      fade_in_ticks = 4,
      fade_out_ticks = 20,
    },
    perceived_performance = {minimum = 0.25, performance_to_activity_rate = 2},
    water_reflection = -- from art/reflection.py
    {
      pictures =
      {
        filename = "__solarpunk__/graphics/entity/" .. generator .. "/" .. generator .. "-reflection.png",
        priority = "extra-high",
        width = 24,
        height = 36,
        shift = {0, 1.875},
        variation_count = 1,
        scale = 5,
      },
      rotate = false,
      orientation_to_variation = false,
    },
  },
  {
    type = "item",
    name = generator,
    icon = icons .. "biogas-generator.png",
    icon_size = 64,
    subgroup = "energy",
    order = "b[steam-power]-d[biogas-generator]",
    place_result = generator,
    stack_size = 10,
  },
  {
    type = "recipe",
    name = generator,
    enabled = false,
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "engine-unit", amount = 4},
      {type = "item", name = "steel-plate", amount = 10},
      {type = "item", name = "pipe", amount = 5},
      {type = "item", name = "electronic-circuit", amount = 5},
    },
    results = {{type = "item", name = generator, amount = 1}},
  },
})

-- Fertilizer ---------------------------------------------------------------------------------------

-- Thrown like the seed bomb, with no damage. scripts/fertilizer.lua feeds the garden where it lands.
local capsule = table.deepcopy(data.raw["capsule"]["grenade"])
capsule.name = fertilizer
capsule.icon = icons .. "fertilizer.png"
capsule.order = "s[solarpunk]-b[fertilizer]"
capsule.capsule_action.attack_parameters.ammo_type.action[1].action_delivery.projectile = fertilizer

local function scatter(particle, count, speed, lift)
  return
  {
    type = "create-particle", particle_name = particle, repeat_count = count,
    initial_height = 0.3, initial_vertical_speed = lift, initial_vertical_speed_deviation = 0.04,
    speed_from_center = speed, speed_from_center_deviation = speed * 0.6,
    offset_deviation = {{-0.3, -0.3}, {0.3, 0.3}}, only_when_visible = true,
  }
end

local throw = "__solarpunk__/graphics/fertilizer/"

local function crumbs(file, extra)
  extra.filename, extra.size, extra.scale, extra.animation_speed = throw .. file, 14, 0.5, 0.5
  extra.frame_count, extra.line_length, extra.variation_count = 12, 12, 10
  return {sheet = extra}
end

data:extend({
  capsule,
  {
    type = "optimized-particle",
    name = fertilizer .. "-crumb",
    life_time = 90,
    fade_away_duration = 30,
    movement_modifier = 0.97,
    pictures = crumbs("crumbs.png", {}),
    shadows = crumbs("crumbs-shadow.png", {draw_as_shadow = true, shift = util.by_pixel(1, 0)}),
  },
  {
    type = "explosion",
    name = fertilizer .. "-puff",
    flags = {"not-on-map"},
    hidden = true,
    height = 0,
    render_layer = "higher-object-above",
    animations = {{filename = throw .. "puff.png", size = 96, frame_count = 16, line_length = 8, scale = 0.5, animation_speed = 0.4}},
  },
  {
    type = "projectile",
    name = fertilizer,
    flags = {"not-on-map"},
    hidden = true,
    acceleration = 0.005,
    animation = {filename = throw .. "pouch.png", size = 60, frame_count = 16, line_length = 8, scale = 0.5, animation_speed = 0.25},
    shadow =
    {
      filename = throw .. "pouch-shadow.png", width = 75, height = 60, frame_count = 16, line_length = 8, scale = 0.5,
      animation_speed = 0.25, draw_as_shadow = true, shift = util.by_pixel(2, 6),
    },
    action =
    {
      type = "direct",
      action_delivery =
      {
        type = "instant",
        target_effects =
        {
          -- the thud of a tile of landfill going down
          {type = "play-sound", sound = {variations = sound_variations("__core__/sound/landfill-small", 6, 0.8)}},
          {type = "create-entity", entity_name = fertilizer .. "-puff", only_when_visible = true},
          scatter(fertilizer .. "-crumb", 28, 0.06, 0.06),
          scatter("solarpunk-seed-bomb-leaf", 6, 0.08, 0.1),
          {type = "script", effect_id = fertilizer},
        },
      },
    },
  },
  {
    type = "technology",
    name = fluid,
    icon = "__solarpunk__/graphics/technology/biogas.png",
    icon_size = 256,
    effects =
    {
      {type = "unlock-recipe", recipe = digester},
      {type = "unlock-recipe", recipe = "solarpunk-biogas-from-wood"},
      {type = "unlock-recipe", recipe = "solarpunk-biogas-from-raw-fish"},
      {type = "unlock-recipe", recipe = "solarpunk-biogas-from-solarpunk-honey"},
      {type = "unlock-recipe", recipe = generator},
    },
    prerequisites = {"fluid-handling"},
    unit =
    {
      count = 100,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}},
      time = 30,
    },
  },
})

return {digest = digest}
