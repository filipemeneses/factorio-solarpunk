-- Restoration port: a landing pool with its own small drones, which water and plant the desert within
-- 55 tiles (a roboport's construction area) until it is grassland. scripts/restoration-port.lua
-- picks the places, changes the ground and moves the drones.
--
-- Vanilla's roboport can't take a fluid, so the port is a crafting machine with one fixed recipe
-- that turns water into nothing: each craft is one drone taking off. That way the engine meters the
-- water, the power and the pace. Fertilizer is an ingredient only because the game gives a machine no
-- slot for anything else: the script pays each craft's bag, so the port never waits for one, and takes
-- a real bag when a drone uses it. The drones are projectiles while they fly, and animations while they
-- hover, so they are not robots and never join a robot network.
--
-- The pool is the game's own water: the port's picture has a hole there, and the script lays a water
-- tiles under it, but for the pool's rounded corners, which are painted. The empty basin is a picture
-- over the hole, which fades as the port fills.
--
-- Art: factorio-art examples/restoration-port and examples/restoration-drone (make_renders.py, then
-- make_sheets.py). The sheets' rows are the drone's 16 directions, clockwise from north.
local sounds = require("__base__.prototypes.entity.sounds")
local wires = require("prototypes.circuit-wires")

local name = "solarpunk-restoration-port"
local flight = "solarpunk-restoration-flight"
local drone = "solarpunk-restoration-drone"
local RADIUS = 55 -- also in scripts/restoration-port.lua
local HEIGHT = 1.5 -- the drones' flying height
local SHADOW = {1, 0.1} -- and how far it throws their shadow, beyond the sheet's own shift

local GRAPHICS = "__solarpunk__/graphics/entity/"
local sheets =
{
  [name] = require(GRAPHICS .. name .. "/sheets"),
  [drone] = require(GRAPHICS .. drone .. "/sheets"),
}

-- A sheet as a sprite or animation layer. `more` overrides or adds keys; its shift is added.
local function layer(entity, sheet, more)
  local size = sheets[entity][sheet]
  local made =
  {
    filename = GRAPHICS .. entity .. "/" .. sheet .. ".png",
    width = size.width, height = size.height, line_length = size.line_length, scale = 0.5,
    shift = {size.shift[1], size.shift[2]},
  }
  for key, value in pairs(more or {}) do
    if key == "shift" then made.shift = {made.shift[1] + value[1], made.shift[2] + value[2]} else made[key] = value end
  end
  return made
end

-- A drone in one direction (0 to 15): row `direction` of a sheet, at the height it flies at.
local function facing(direction, sheet, more)
  more.y = direction * sheets[drone][sheet].height
  more.animation_speed = 0.5
  return layer(drone, sheet, more)
end

-- first, last, and how often: {{1, 8}, {8, 8, 14}, {8, 1}}
local function sequence(runs)
  local frames = {}
  for _, run in pairs(runs) do
    for _ = 1, run[3] or 1 do
      for frame = run[1], run[2], run[1] > run[2] and -1 or 1 do frames[#frames + 1] = frame end
    end
  end
  return frames
end

-- One leg of a flight, out or home, or a short hop at the port. The script hears where it ends.
local function leg(suffix)
  return {
    type = "projectile", name = drone .. suffix,
    localised_name = {"entity-name." .. drone},
    flags = {"not-on-map"}, hidden = true,
    acceleration = 0, height = HEIGHT, rotatable = false, -- each direction has its own picture
    animation = layer(drone, "fly", {frame_count = 4, direction_count = 16, animation_speed = 0.5}),
    shadow = layer(drone, "fly-shadow", {direction_count = 16, frame_count = 1, repeat_count = 4, animation_speed = 0.5, shift = SHADOW, draw_as_shadow = true}),
    action =
    {
      type = "direct",
      action_delivery = {type = "instant", target_effects = {{type = "script", effect_id = drone .. suffix}}},
    },
  }
end

-- What a drone does in one place, drawn by the script. Frames last 2 ticks: the timings in
-- scripts/restoration-port.lua follow these sequences.
local clips = {}
for direction = 0, 15 do
  local up = {0, -HEIGHT}
  -- Rises for 24 ticks as the sprinkler head comes down, waters for 96, and settles again.
  local watering = sequence({{1, 12}, {13, 16, 12}, {12, 1}, {1, 1, 4}})
  local shadow = sequence({{1, 12}, {12, 12, 48}, {12, 1}, {1, 1, 4}})
  -- Waits 12 ticks for the hatch, comes out in 32, and hovers above it. The other way round to go in.
  local out = sequence({{1, 1, 6}, {2, 17}, {18, 20}, {17, 20}})
  local back = sequence({{17, 20}, {18, 19}, {17, 2}, {1, 1, 6}})
  local function clip(suffix, layers)
    clips[#clips + 1] = {type = "animation", name = drone .. suffix .. direction, layers = layers}
  end
  clip("-hovering-", {
    facing(direction, "fly-shadow", {frame_count = 1, repeat_count = 4, shift = SHADOW, draw_as_shadow = true}),
    facing(direction, "fly", {frame_count = 4, shift = up}),
  })
  clip("-watering-", {
    facing(direction, "water-shadow", {frame_count = 12, frame_sequence = shadow, shift = SHADOW, draw_as_shadow = true}),
    facing(direction, "water", {frame_count = 16, frame_sequence = watering, shift = up}),
  })
  clip("-leaving-", {facing(direction, "hatch", {frame_count = 20, frame_sequence = out})})
  clip("-entering-", {facing(direction, "hatch", {frame_count = 20, frame_sequence = back})})
end
data:extend(clips)

-- The port's moving parts: open or up in 16 ticks, stay, and back.
local hatch = sequence({{1, 8}, {8, 8, 14}, {8, 1}})
local tube = sequence({{1, 8}, {8, 8, 29}, {8, 1}})
data:extend({
  {
    type = "animation", name = name .. "-hatch",
    layers =
    {
      layer(name, "hatch", {frame_count = 8, frame_sequence = hatch, animation_speed = 0.5}),
      layer(name, "hatch-light", {frame_count = 8, frame_sequence = hatch, animation_speed = 0.5, draw_as_glow = true, blend_mode = "additive"}),
    },
  },
  layer(name, "tube", {type = "animation", name = name .. "-tube", frame_count = 8, frame_sequence = tube, animation_speed = 0.5}),
  layer(name, "drained", {type = "sprite", name = name .. "-drained"}),
})

-- The blue sparks of a charging robot, vanilla's.
local sparks = table.deepcopy(data.raw["roboport"]["roboport"].recharging_animation)
sparks.type, sparks.name, sparks.shift = "animation", drone .. "-charging", {0, -HEIGHT}
data:extend({sparks})

-- The spray: drops that leave a tiny ring where they land, a breath of mist, and damp ground that dries.
local WATER = GRAPHICS .. drone .. "/"
local drops, takes = {}, {}
for i = 0, 3 do drops[i + 1] = {filename = WATER .. "drop.png", width = 8, height = 12, x = i * 8, scale = 0.5} end
for i = 1, 5 do takes[i] = {filename = "__solarpunk__/sound/restoration-drone-spray-" .. i .. ".ogg", volume = 0.24} end
local few = {max_count = 3, remove = true, count_already_playing = true}
data:extend({
  {
    type = "optimized-particle", name = drone .. "-drop",
    life_time = 60, fade_away_duration = 1, vertical_acceleration = -0.01, -- also in the script
    pictures = drops, render_layer = "smoke", render_layer_when_on_ground = "lower-object",
    ended_on_ground_trigger_effect = {type = "create-trivial-smoke", smoke_name = drone .. "-splash"},
  },
  {
    type = "trivial-smoke", name = drone .. "-splash",
    duration = 16, fade_away_duration = 1, fade_in_duration = 0, spread_duration = 0, start_scale = 1, end_scale = 1,
    cyclic = false, affected_by_wind = false, movement_slow_down_factor = 0, show_when_smoke_off = true,
    render_layer = "lower-object", color = {1, 1, 1, 1},
    animation = {filename = WATER .. "splash.png", width = 20, height = 14, frame_count = 8, line_length = 8, scale = 0.5, animation_speed = 0.5},
  },
  {type = "animation", name = drone .. "-mist", filename = WATER .. "mist.png", width = 128, height = 128, frame_count = 25, line_length = 5, scale = 2, animation_speed = 0.25},
  {type = "animation", name = drone .. "-damp", filename = WATER .. "damp.png", width = 160, height = 160, frame_count = 40, line_length = 8, scale = 2, animation_speed = 1 / 6},
  {type = "sound", name = drone .. "-spray", category = "environment", variations = takes, audible_distance_modifier = 0.5, aggregation = few},
  {type = "sound", name = drone .. "-charge", category = "environment", variations = table.deepcopy(sounds.robot_charging.sound.variations), audible_distance_modifier = 0.5, aggregation = few},
  {
    type = "sound", name = name .. "-hatch", category = "environment", audible_distance_modifier = 0.5, aggregation = few,
    filename = "__base__/sound/roboport-door.ogg", volume = 0.2,
  },
})

-- The pool's water: vanilla's, but only to look at. You can build on it and nothing can be pumped from it.
local pool = table.deepcopy(data.raw["tile"]["water"])
pool.name = name .. "-pool"
pool.localised_name = {"tile-name.water"}
pool.collision_mask = table.deepcopy(data.raw["tile"]["stone-path"].collision_mask)
pool.fluid, pool.autoplace, pool.default_cover_tile, pool.ambient_sounds = nil, nil, nil, nil
pool.hidden, pool.hidden_in_factoriopedia = true, true
pool.layer_group, pool.layer = "ground-artificial", 110 -- above all ground and floors, so none creeps over the pool's edge
data:extend({pool})

local ICON = "__solarpunk__/graphics/icons/restoration-port.png"

data:extend({
  {type = "recipe-category", name = flight},
  {
    type = "recipe",
    name = flight,
    categories = {flight},
    icon = ICON,
    icon_size = 64,
    subgroup = "logistic-network",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = 3,
    raise_on_crafted = true,
    overload_multiplier = 20, -- inserters bring about this many bags
    ingredients =
    {
      {type = "fluid", name = "water", amount = 25},
      {type = "item", name = "solarpunk-fertilizer", amount = 1, ignored_by_stats = 1},
    },
    results = {},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = ICON,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.3, result = name},
    max_health = 400,
    corpse = name .. "-remnants",
    dying_explosion = "roboport-explosion",
    collision_box = {{-1.7, -1.7}, {1.7, 1.7}},
    selection_box = {{-2, -2}, {2, 2}},
    crafting_categories = {flight},
    crafting_speed = 1,
    fixed_recipe = flight,
    return_ingredients_on_change = false, -- or each port mined at work would give the script's bag away
    effect_receiver = {uses_beacon_effects = false},
    energy_usage = "200kW",
    energy_source = {type = "electric", usage_priority = "secondary-input"},
    fluid_boxes =
    {
      {
        production_type = "input",
        filter = "water",
        volume = 200,
        pipe_covers = pipecoverspictures(),
        -- Water runs through to whatever is on the other side.
        pipe_connections =
        {
          {flow_direction = "input-output", direction = defines.direction.east, position = {1.5, -0.5}},
          {flow_direction = "input-output", direction = defines.direction.west, position = {-1.5, -0.5}},
        },
      },
    },
    radius_visualisation_specification =
    {
      sprite =
      {
        filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-radius-visualization.png",
        size = 10,
        tint = {0.5, 1, 0.45},
      },
      distance = RADIUS,
    },
    drawing_box_vertical_extension = 0.6,
    graphics_set =
    {
      animation = {layers =
      {
        layer(name, "shadow", {draw_as_shadow = true}),
        layer(name, "base"),
        layer(name, "glow", {draw_as_glow = true, blend_mode = "additive"}),
      }},
      -- Water runs in at the spouts while the port works, and its rings cross the pool: a wave simulation, a loop of 24 pictures.
      working_visualisations = {{fadeout = true, constant_speed = true, animation = layer(name, "inflow", {frame_count = 24, animation_speed = 0.5})}},
      frozen_patch = layer(name, "frozen"),
      reset_animation_when_frozen = true,
    },
    impact_category = "metal",
    circuit_connector = wires{26, 11.5, 31.5, 5},
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    working_sound =
    {
      sound = {filename = "__base__/sound/roboport-working.ogg", volume = 0.4, audible_distance_modifier = 0.75},
      max_sounds_per_prototype = 3,
    },
  },
  {
    type = "corpse",
    name = name .. "-remnants",
    localised_name = {"remnant-name", {"entity-name." .. name}},
    icon = ICON,
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    hidden_in_factoriopedia = true,
    subgroup = "logistic-network-remnants",
    order = "a-h-b",
    selection_box = {{-2, -2}, {2, 2}},
    tile_width = 4,
    tile_height = 4,
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = {filename = GRAPHICS .. name .. "/wreck.png", width = 336, height = 300, direction_count = 1, scale = 0.5},
  },
  leg(""),
  leg("-home"),
  {
    type = "item",
    name = name,
    icon = ICON,
    icon_size = 64,
    subgroup = "logistic-network",
    order = "c[signal]-s[" .. name .. "]", -- after the roboport
    place_result = name,
    stack_size = 10,
  },
  -- Recipe confirmed by the user (DESIGN.md): the drones come with the port.
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "flying-robot-frame", amount = 10},
      {type = "item", name = "steel-plate", amount = 20},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "solarpunk-garden-grass", amount = 20},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
  {
    type = "technology",
    name = name,
    icon = "__solarpunk__/graphics/technology/restoration-port.png",
    icon_size = 256,
    effects = {{type = "unlock-recipe", recipe = name}},
    -- Gardening, as the port is made of garden grass. A prerequisite another mod removed is left out
    -- rather than breaking the load.
    prerequisites = data.raw["technology"]["robotics"] and {"robotics", "solarpunk-gardening"} or {"solarpunk-gardening"},
    unit =
    {
      count = 150,
      ingredients =
      {
        {"automation-science-pack", 1},
        {"logistic-science-pack", 1},
        {"chemical-science-pack", 1},
      },
      time = 30,
    },
  },
})

if feature_flags["freezing"] then -- Space Age: without the feature the game rejects heating_energy
  data.raw["assembling-machine"][name].heating_energy = "200kW"
end
