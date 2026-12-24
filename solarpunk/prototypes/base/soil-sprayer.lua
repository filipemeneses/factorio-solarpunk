-- Soil sprayer: a gun like the flamethrower, but it sprays soil tonic and harms nothing. Where the water lands,
-- scripts/soil-sprayer.lua puts out fires, and turns desert into soil and soil into grass.
--
-- Art and sounds: factorio-art examples/soil-sprayer.
local unlock = require("prototypes.unlock")
local item_sounds = require("__base__.prototypes.item_sounds")

local gun, tonic = "solarpunk-soil-sprayer", "solarpunk-soil-tonic"
local stream = gun .. "-stream"
local ICONS = "__solarpunk__/graphics/icons/"
local GRAPHICS = "__solarpunk__/graphics/entity/soil-sprayer/"
local SOUND = "__solarpunk__/sound/soil-sprayer-"

local shadow = table.deepcopy(data.raw["stream"]["handheld-flamethrower-fire-stream"].shadow)
shadow.tint = {1, 1, 1, 0.2} -- water lets light through

data:extend({
  {
    type = "ammo-category", name = tonic,
    icon = ICONS .. "soil-tonic.png",
    subgroup = "ammo-category",
  },
  {
    type = "gun", name = gun,
    icon = ICONS .. "soil-sprayer.png",
    subgroup = "gun",
    order = "e[flamethrower]-s[" .. gun .. "]",
    inventory_move_sound = item_sounds.flamethrower_inventory_move,
    pick_sound = item_sounds.weapon_large_inventory_pickup,
    drop_sound = item_sounds.flamethrower_inventory_move,
    attack_parameters =
    {
      type = "stream",
      ammo_category = tonic,
      cooldown = 1,
      movement_slow_down_factor = 0.2,
      gun_barrel_length = 0.8,
      gun_center_shift = {0, -1},
      range = 15,
      min_range = 2,
      cyclic_sound =
      {
        begin_sound = {filename = SOUND .. "start.ogg", volume = 0.7, priority = 64},
        middle_sound = {filename = SOUND .. "mid.ogg", volume = 0.7, priority = 64},
        end_sound = {filename = SOUND .. "end.ogg", volume = 0.7, priority = 64},
      },
    },
    stack_size = 5,
  },
  {
    type = "ammo", name = tonic,
    icon = ICONS .. "soil-tonic.png",
    ammo_category = tonic,
    ammo_type =
    {
      {
        source_type = "default",
        target_type = "position",
        clamp_position = true,
        action = {type = "direct", action_delivery = {type = "stream", stream = stream}},
      },
      { -- from the solar rover (rover-sprayer.lua)
        source_type = "vehicle",
        target_type = "position",
        clamp_position = true,
        action = {type = "direct", action_delivery = {type = "stream", stream = "solarpunk-solar-rover-sprayer-stream"}},
      },
    },
    magazine_size = 300, -- five seconds, some 150 tiles of desert
    subgroup = "ammo",
    order = "e[flamethrower]-s[" .. tonic .. "]",
    inventory_move_sound = item_sounds.mechanical_inventory_move,
    pick_sound = item_sounds.mechanical_inventory_pickup,
    drop_sound = item_sounds.mechanical_inventory_move,
    stack_size = 100,
    weight = 10 * kg,
  },
  {
    type = "trivial-smoke", name = gun .. "-mist",
    duration = 50, fade_in_duration = 8, fade_away_duration = 36, spread_duration = 50, start_scale = 0.35, end_scale = 1,
    cyclic = true, affected_by_wind = true, movement_slow_down_factor = 0.95, show_when_smoke_off = true,
    color = {1, 1, 1, 1},
    animation = {filename = GRAPHICS .. "mist.png", size = 128, frame_count = 1, scale = 0.6},
  },
  {
    type = "trivial-smoke", name = gun .. "-steam", -- off a flame that goes out
    duration = 80, fade_in_duration = 6, fade_away_duration = 60, spread_duration = 80, start_scale = 0.4, end_scale = 1.3,
    cyclic = true, affected_by_wind = true, movement_slow_down_factor = 0.96, show_when_smoke_off = true,
    color = {1, 1, 1, 1}, render_layer = "higher-object-above",
    animation = {filename = GRAPHICS .. "mist.png", size = 128, frame_count = 1, scale = 0.8},
  },
  {
    type = "stream", name = stream,
    flags = {"not-on-map"},
    hidden = true,
    -- The flamethrower's flight, a little quicker. It has twice the particles and no spine_animation: that ribbon's last
    -- pieces stick out of the spray as pale bars.
    particle_buffer_size = 130,
    particle_spawn_interval = 1,
    oriented_particle = true,
    particle_spawn_timeout = 2,
    particle_vertical_acceleration = 0.005 * 0.8,
    particle_horizontal_speed = 0.3,
    particle_horizontal_speed_deviation = 0.02,
    particle_start_alpha = 0.7,
    particle_end_alpha = 1,
    particle_start_scale = 0.5,
    particle_loop_frame_count = 4,
    particle_fade_out_threshold = 0.9,
    particle_loop_exit_threshold = 0.45,
    target_position_deviation = 0.5,
    action =
    {
      type = "direct",
      action_delivery =
      {
        type = "instant",
        target_effects =
        {
          {type = "script", effect_id = stream},
          {
            type = "create-trivial-smoke", smoke_name = "solarpunk-restoration-drone-splash", repeat_count = 2,
            offset_deviation = {{-1.4, -1.1}, {1.4, 1.1}}, only_when_visible = true,
          },
          {
            type = "create-trivial-smoke", smoke_name = gun .. "-mist", probability = 0.1,
            offset_deviation = {{-0.8, -0.8}, {0.8, 0.4}}, only_when_visible = true,
          },
          {
            type = "create-particle", particle_name = "solarpunk-restoration-drone-drop", repeat_count = 1,
            initial_height = 0.1, initial_vertical_speed = 0.06, initial_vertical_speed_deviation = 0.03,
            speed_from_center = 0.04, speed_from_center_deviation = 0.03,
            offset_deviation = {{-0.4, -0.4}, {0.4, 0.4}}, only_when_visible = true,
          },
        },
      },
    },
    shadow = shadow,
    particle = {filename = GRAPHICS .. "burst.png", size = 128, frame_count = 24, line_length = 6, scale = 0.75, animation_speed = 1},
  },
  -- Recipes of vanilla items only, confirmed by the user (DESIGN.md).
  {
    type = "recipe", name = gun, enabled = false, energy_required = 10,
    ingredients =
    {
      {type = "item", name = "copper-plate", amount = 10},
      {type = "item", name = "iron-gear-wheel", amount = 5},
      {type = "item", name = "pipe", amount = 5},
    },
    results = {{type = "item", name = gun, amount = 1}},
  },
  {
    type = "recipe", name = tonic, enabled = false, energy_required = 3,
    categories = {"crafting-with-fluid"},
    ingredients =
    {
      {type = "item", name = "landfill", amount = 1},
      {type = "item", name = "iron-plate", amount = 4},
      {type = "fluid", name = "water", amount = 400},
    },
    results = {{type = "item", name = tonic, amount = 2}},
  },
})

unlock("landfill", gun)
unlock("landfill", tonic)
