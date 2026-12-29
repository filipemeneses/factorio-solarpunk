-- Steam propulsion (Space Age): the sun boiler boils water with mirrors, and the steam thruster pushes
-- a platform with nothing but that steam. Numbers and their reasons are in DESIGN.md.
local wires = require("prototypes.circuit-wires")
local technology = "solarpunk-steam-propulsion"
local boiler, thruster = "solarpunk-sun-boiler", "solarpunk-steam-thruster"
local boiling = "solarpunk-sun-boiling"
local steam = data.raw["fluid"]["steam"]

-- Vanilla steam has no fuel value, and a thruster gets its push from that. 10 kJ is a third of the heat
-- in even a coal boiler's steam, so no machine that burns fluids can gain by burning steam. Vanilla's
-- steam engines and turbines don't look at it. data-final-fixes.lua sees to another mod's changes to it.
steam.fuel_value = steam.fuel_value or "10kJ"

-- Sheets as factorio-art's kit packs them, at two pixels a screen pixel. `dice = 4` packs one as 4x4 pieces, so that the empty space in it
-- stays out of video memory. If one layer of an animation is, its first layer has to be as well, or the game crashes as one quits.
local function sheet(name, file, width, height, x, y, extra)
  local layer =
  {
    filename = "__solarpunk__/graphics/entity/" .. name .. "/" .. file .. ".png", priority = "high",
    width = width, height = height, shift = util.by_pixel(x, y), scale = 0.5,
  }
  for key, value in pairs(extra or {}) do layer[key] = value end
  if layer.frame_count then layer.line_length = layer.line_length or 8 end
  return layer
end

local function icon(name) return "__solarpunk__/graphics/icons/" .. name .. ".png" end

local function wreck(name, picture, order, tiles, box, ...)
  return
  {
    type = "corpse",
    name = name .. "-remnants",
    localised_name = {"remnant-name", {"entity-name." .. name}},
    icon = icon(picture),
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    hidden_in_factoriopedia = true,
    subgroup = "space-platform-remnants",
    order = order,
    selection_box = box,
    tile_width = tiles[1],
    tile_height = tiles[2],
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = sheet(name, "wreck", ...),
  }
end

-- The sun boiler -----------------------------------------------------------------------------------

local SPEED = 0.3 -- of its pictures
local function boiler_sheet(...)
  local layer = sheet(boiler, ...)
  layer.animation_speed = SPEED
  return layer
end

local breathing = {} -- picture 11 is empty
for frame = 1, 96 do breathing[frame] = math.min(frame, 11) end

local boiler_entity =
{
  type = "assembling-machine",
  name = boiler,
  icon = icon("sun-boiler"),
  icon_size = 64,
  flags = {"placeable-neutral", "player-creation", "not-rotatable"},
  minable = {mining_time = 0.3, result = boiler},
  max_health = 300,
  corpse = boiler .. "-remnants",
  dying_explosion = "medium-explosion",
  damaged_trigger_effect = table.deepcopy(data.raw["assembling-machine"]["chemical-plant"].damaged_trigger_effect),
  impact_category = "metal",
  circuit_connector = wires{26, -55.5, 57.5, 3},
  circuit_wire_max_distance = default_circuit_wire_max_distance,
  collision_box = {{-2.2, -2.2}, {2.2, 2.2}},
  selection_box = {{-2.5, -2.5}, {2.5, 2.5}},
  drawing_box_vertical_extension = 1.6,
  -- Only space platforms have neither air nor gravity: an airless moon of another mod still pulls.
  surface_conditions = {{property = "pressure", min = 0, max = 0}, {property = "gravity", min = 0, max = 0}},
  -- Tells scripts/sun-boiler.lua of every boiler, also one that another mod's script builds silently.
  created_effect = {type = "direct", action_delivery = {type = "instant", source_effects = {type = "script", effect_id = boiler}}},
  crafting_categories = {boiling},
  crafting_speed = 1,
  fixed_recipe = boiling,
  effect_receiver = {uses_module_effects = false, uses_beacon_effects = false},
  energy_usage = "1W",
  energy_source = {type = "void"},
  fluid_boxes =
  {
    {
      production_type = "input", filter = "water", volume = 200, pipe_covers = pipecoverspictures(),
      pipe_connections = {{flow_direction = "input", direction = defines.direction.west, position = {-2, 1}}},
    },
    {
      production_type = "output", filter = "steam", volume = 1000, pipe_covers = pipecoverspictures(),
      pipe_connections = {{flow_direction = "output", direction = defines.direction.east, position = {2, 1}}},
    },
  },
  graphics_set =
  {
    animation = {layers =
    {
      boiler_sheet("base", 356, 414, 0, -10, {repeat_count = 32, dice = 4}),
      boiler_sheet("anim", 198, 216, -14.5, 5.5, {frame_count = 32, dice = 4}),
      boiler_sheet("shadow", 470, 322, 36.5, 4.5, {repeat_count = 32, draw_as_shadow = true}),
    }},
    working_visualisations =
    {
      {fadeout = true, animation = boiler_sheet("glow", 250, 294, -6.5, -34.5, {repeat_count = 32, draw_as_glow = true, blend_mode = "additive"})},
      {fadeout = true, animation = boiler_sheet("shimmer", 156, 302, -4.5, -27, {frame_count = 32, draw_as_glow = true, blend_mode = "additive"})},
      { -- Now and then the drum's relief valve lets a breath of steam go. In vacuum it spreads freely and is gone at once.
        fadeout = true, constant_speed = true, render_layer = "higher-object-above",
        animation = boiler_sheet("relief", 80, 88, 56.75, -0.5, {frame_count = 11, line_length = 11, frame_sequence = breathing}),
      },
    },
    integration_patch = sheet(boiler, "patch", 380, 362, -1.5, 0.5),
    integration_patch_render_layer = "floor",
  },
  -- One loop that fades, as the vanilla boiler's. No start or stop sound: the boiler pauses whenever its
  -- tank is full, and they would go off again and again.
  working_sound =
  {
    sound = {filename = "__solarpunk__/sound/sun-boiler-boil.ogg", volume = 0.5, audible_distance_modifier = 0.3},
    fade_in_ticks = 30,
    fade_out_ticks = 60,
  },
  open_sound = table.deepcopy(data.raw["boiler"]["boiler"].open_sound),
  close_sound = table.deepcopy(data.raw["boiler"]["boiler"].close_sound),
}

-- The steam thruster -------------------------------------------------------------------------------

local function takes(sound, count, volume)
  local variations = {}
  for i = 1, count do variations[i] = {filename = "__solarpunk__/sound/steam-thruster-" .. sound .. "-" .. i .. ".ogg", volume = volume} end
  return variations
end

local function engine_sheet(...)
  local layer = sheet(thruster, ...)
  layer.animation_speed = 0.5
  return layer
end

local puffing = {} -- picture 11 is empty
for frame = 1, 32 do puffing[frame] = frame >= 13 and frame <= 22 and frame - 12 or 11 end

local vanilla = data.raw["thruster"]["thruster"]
local engine = table.deepcopy(vanilla)
engine.name = thruster
engine.icon, engine.icon_size, engine.icons = icon("steam-thruster"), 64, nil
engine.minable = {mining_time = 0.3, result = thruster}
engine.fast_replaceable_group, engine.next_upgrade = thruster, nil -- a group of its own, for the early one below
engine.factoriopedia_simulation = nil
engine.corpse = thruster .. "-remnants"
engine.localised_name, engine.localised_description = nil, nil
-- Half of vanilla's push, from 20 steam a second: 1/6 a tick is 10 a second at each of the two
-- inlets. A real steam jet leaves as fast at a trickle as at full flow, so running it lower saves nothing.
local function pushes(one, effectivity)
  one.min_performance = {fluid_volume = 0.1, fluid_usage = 1 / 60, effectivity = effectivity}
  one.max_performance = {fluid_volume = 0.5, fluid_usage = 1 / 6, effectivity = effectivity}
end
pushes(engine, 15.3)
engine.minimum_fuel_temperature, engine.minimum_oxidizer_temperature = 300, 300 -- a coal boiler's 165 °C is too cool
for _, key in pairs({"fuel_fluid_box", "oxidizer_fluid_box"}) do
  engine[key].filter = "steam"
  for _, connection in pairs(engine[key].pipe_connections) do connection.enable_working_visualisations = nil end
end
engine.graphics_set =
{
  animation = {layers =
  {
    engine_sheet("base", 262, 406, 0, 13.5, {repeat_count = 32, dice = 4}),
    engine_sheet("anim", 230, 488, 0, 39.5, {frame_count = 32, line_length = 32, dice = 4}),
  }},
  working_visualisations =
  {
    -- The jet runs between the inside of the bell and its rim, which is drawn again over it. It is painted
    -- from a simulated flow and reaches 27 tiles, at half the usual detail: steam is soft.
    {
      fadeout = true, render_layer = "higher-object-under",
      animation = engine_sheet("plume", 384, 448, 0, 543.7, {scale = 2, frame_count = 32, dice = 4}),
    },
    { -- The west piston blows its steam out with the clunk of `sound_accents`. In vacuum it spreads freely and is gone at once.
      render_layer = "higher-object-above",
      animation = engine_sheet("puff", 128, 96, -61, 41, {frame_count = 11, line_length = 11, frame_sequence = puffing}),
    },
    {always_draw = true, render_layer = "higher-object-above", animation = engine_sheet("hood", 262, 133, 0, 128.25, {frame_count = 32, line_length = 16, dice = 4})},
    {
      fadeout = true, render_layer = "higher-object-above",
      animation = engine_sheet("glow", 184, 300, 0, 85, {frame_count = 32, line_length = 32, draw_as_glow = true, blend_mode = "additive"}),
    },
  },
  integration_patch = sheet(thruster, "patch", 320, 350, 0.5, -5),
  integration_patch_render_layer = "floor",
}
engine.plumes = table.deepcopy(vanilla.plumes)
engine.plumes.min_y_offset, engine.plumes.max_y_offset = 0, 0
engine.plumes.min_probability, engine.plumes.max_probability = 0.2, 1
engine.plumes.stateless_visualisations =
{
  { -- glints of ice, as the steam freezes
    offset_x = {-0.744, 0.744}, offset_y = {5.851, 14.221}, offset_z = {0, 0},
    speed_x = {-0.045, 0.045}, speed_y = {0.12, 0.28}, speed_z = {0, 0},
    probability = 1, count = 9, period = 110,
    fade_in_progress_duration = 0.2, fade_out_progress_duration = 0.5,
    begin_scale = 0.205, end_scale = 0.419,
    affected_by_wind = false, render_layer = "higher-object-under", can_lay_on_the_ground = false,
    animation =
    {
      filename = "__solarpunk__/graphics/entity/" .. thruster .. "/ice.png", width = 32, height = 32, scale = 0.5,
      line_length = 8, frame_count = 16, animation_speed = 0.3, priority = "high", flags = {"smoke"},
      tint = {0.7, 0.82, 0.95, 0.7}, draw_as_glow = true, blend_mode = "additive",
    },
  },
}
engine.working_sound =
{
  main_sounds =
  {
    {
      sound =
      {
        filename = "__solarpunk__/sound/steam-thruster-jet.ogg", volume = 0.3, speed_smoothing_window_size = 60,
        advanced_volume_control = {attenuation = "exponential"}, audible_distance_modifier = 0.8,
      },
      match_volume_to_activity = true, activity_to_volume_modifiers = {multiplier = 2},
      match_speed_to_activity = true, activity_to_speed_modifiers = {multiplier = 1.2},
    },
  },
  sound_accents =
  {
    { -- the piston, once a loop of the picture
      sound =
      {
        variations = takes("valve", 3, 0.4), audible_distance_modifier = 0.3,
        advanced_volume_control = {fades = {fade_in = {curve_type = "S-curve", from = {control = 0.5, volume_percentage = 0}, to = {3, 100}}}},
      },
      frame = 13,
    },
  },
  max_sounds_per_prototype = 2, use_doppler_shift = false, extra_sounds_ignore_limit = true,
  activate_sound = {variations = takes("ignite", 3, 0.3)},
  deactivate_sound = {variations = takes("cutoff", 3, 0.3)},
}

-- The engine as it was before 0.25.0, with a fifth of vanilla's push. A migration gives this name to every one that stands in an older
-- save, so that its ships fly as they did: at the new speed those with few turrets are lost among asteroids. Any new one can be built
-- over it, and mined it gives the same item. scripts/early-thrusters.lua sees to its ghosts.
local early = table.deepcopy(engine)
early.name = thruster .. "-early"
early.hidden_in_factoriopedia, early.factoriopedia_alternative = true, thruster -- not hidden: the upgrade planner would pass it over
early.deconstruction_alternative = thruster
early.placeable_by = {item = thruster, count = 1}
early.next_upgrade = thruster
pushes(early, 6.12)

-- Items, recipes, research ---------------------------------------------------------------------------

local function item(name, picture, like, order, weight)
  local source = data.raw["item"][like]
  return
  {
    type = "item", name = name, icon = icon(picture), icon_size = 64,
    subgroup = "space-platform", order = order,
    inventory_move_sound = source.inventory_move_sound, pick_sound = source.pick_sound, drop_sound = source.drop_sound,
    place_result = name, stack_size = 10, weight = weight * kg,
  }
end

-- Both take lithium, so they are built once Aquilo is reached: liquid lithium carries heat in real solar and reactor boilers,
-- and an alloy of it with aluminium makes light rocket stages.
local function recipe(name, copper, last)
  return
  {
    type = "recipe", name = name, enabled = false, energy_required = 10,
    ingredients =
    {
      {type = "item", name = "steel-plate", amount = 10},
      {type = "item", name = "copper-plate", amount = copper},
      {type = "item", name = "pipe", amount = 10},
      last,
      {type = "item", name = "lithium-plate", amount = 10},
    },
    results = {{type = "item", name = name, amount = 1}},
  }
end

data:extend({
  {type = "recipe-category", name = boiling},
  { -- At this full speed it makes Vulcanus's 20 steam a second; the script slows it to the light there is.
    type = "recipe", name = boiling, categories = {boiling},
    icon = "__base__/graphics/icons/fluid/steam.png", icon_size = 64, subgroup = "fluid-recipes",
    hidden = true, hide_from_player_crafting = true, hide_from_stats = false,
    allow_productivity = false, allow_quality = false, auto_recycle = false,
    energy_required = 2,
    ingredients = {{type = "fluid", name = "water", amount = 4}},
    -- Just hot enough for the thruster. At a turbine's 500 °C it would give far more power than solar panels.
    results = {{type = "fluid", name = "steam", amount = 40, temperature = 315}},
  },
  boiler_entity, wreck(boiler, "sun-boiler", "d-t", {5, 5}, boiler_entity.selection_box, 528, 450, 0, 0, {direction_count = 1}),
  engine, early, wreck(thruster, "steam-thruster", "d-s", {4, 5}, {{-2, -2.5}, {2, 5.5}}, 420, 418, 0, 20, {direction_count = 1}), -- the bell hangs over the edge, as it did
  item(boiler, "sun-boiler", "thruster", "g[solarpunk-sun-boiler]", 100),
  item(thruster, "steam-thruster", "thruster", "f[thruster]-b[solarpunk-steam-thruster]", 200),
  -- A heat exchanger, and the circuits that aim the mirrors: with a turbine it costs about what solar panels do.
  recipe(boiler, 100, {type = "item", name = "electronic-circuit", amount = 10}),
  recipe(thruster, 20, {type = "item", name = "engine-unit", amount = 5}),
  {
    type = "technology", name = technology,
    icon = "__solarpunk__/graphics/technology/steam-propulsion.png", icon_size = 256,
    effects = {{type = "unlock-recipe", recipe = boiler}, {type = "unlock-recipe", recipe = thruster}},
    -- After Aquilo (the user, 2026-12-28). A prerequisite another mod removed is left out rather than breaking the load.
    prerequisites = data.raw["technology"]["cryogenic-science-pack"] and {"cryogenic-science-pack"} or nil,
    unit =
    {
      count = 200,
      ingredients =
      {
        {"automation-science-pack", 1},
        {"logistic-science-pack", 1},
        {"chemical-science-pack", 1},
        {"space-science-pack", 1},
        {"cryogenic-science-pack", 1},
      },
      time = 60,
    },
  },
  -- The boiler's gauge, drawn to the real level by scripts/sun-boiler.lua: the storage tank's glass and
  -- water at rest, and glowing steam over simmering water while it works.
  {type = "sprite", name = boiler .. "-glass", filename = "__base__/graphics/entity/storage-tank/window-background.png", priority = "extra-high", width = 34, height = 48, scale = 0.5},
  {type = "sprite", name = boiler .. "-water", filename = "__base__/graphics/entity/storage-tank/fluid-background.png", priority = "extra-high", width = 32, height = 15},
  {type = "sprite", name = boiler .. "-water-lit", filename = "__base__/graphics/entity/storage-tank/fluid-background.png", priority = "extra-high", width = 32, height = 15, draw_as_glow = true},
  {
    type = "animation", name = boiler .. "-steam", filename = "__solarpunk__/graphics/entity/" .. boiler .. "/gauge-steam.png", priority = "extra-high",
    size = 72, frame_count = 32, line_length = 8, scale = 0.5, animation_speed = SPEED, draw_as_glow = true,
  },
  {
    type = "animation", name = boiler .. "-bubbles", filename = "__solarpunk__/graphics/entity/" .. boiler .. "/gauge-bubbles.png", priority = "extra-high",
    size = 72, frame_count = 16, line_length = 8, scale = 0.5, animation_speed = 0.25, draw_as_glow = true, blend_mode = "additive",
  },
})
