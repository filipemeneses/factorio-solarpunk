-- The garden dome with Space Age: a building for space platforms that grows the journey tree and nothing else. It can stand
-- there from the first flight, and the journey fills it: every planet has a part in the recipe, and promethium is only found past
-- the edge of the solar system. scripts/garden-dome.lua shows what hangs and grows in it. Numbers and reasons are in DESIGN.md.
--
-- Art: factorio-art examples/garden-dome (run.sh, then export.py, which writes the -graphics.lua). A ring of lamps hangs under the glass and
-- climbs with the tree. In the empty dome it lies in a slot round the bare earth, so nothing is drawn there but the bed.
local wires = require("prototypes.circuit-wires")
local lights = require("prototypes.base.journey-lights")
local domes = require("scripts.dome-look")

local name, TREE = "solarpunk-garden-dome", "solarpunk-journey-tree"
local SPACE = {{property = "pressure", min = 0, max = 0}, {property = "gravity", min = 0, max = 0}}
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sizes = require(path .. name .. "-graphics")
local assembler = data.raw["assembling-machine"]["assembling-machine-3"]

local item, making = data.raw["item"][name], data.raw["recipe"][name]
item.subgroup, item.order = "space-platform", "h[" .. name .. "]" -- after the sun boiler
item.place_result = name
item.localised_description = {"entity-description." .. name}
item.rocket_launch_products, item.send_to_orbit_mode = nil, nil
-- What the tree takes goes into the dome itself here.
local parts = {}
for i = 1, 5 do parts[i] = making.ingredients[i] end
making.ingredients = parts

-- The journey tree belongs to Nauvis: the other planets have no smoke to rest from, so there it would ask for nothing.
data.raw["simple-entity-with-owner"][TREE].surface_conditions = {{property = "pressure", min = 1000, max = 1000}}

-- What hangs and grows in it -----------------------------------------------------------------------

local function picture(file, extra)
  local sprite = {filename = path .. file .. ".png", scale = 0.5, priority = "medium"}
  for key, value in pairs(sizes[file]) do sprite[key] = value end
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

-- What moves while a tree grows, all in one beat: the fan, the drive of the lamps' jacks and the light on the water. As layers of the bed
-- fan and drive stand still where they are while the dome waits, and cost nothing.
local BEAT = {animation_speed = 0.5}
local function still(file, extra) return picture(file, {repeat_count = sizes.fan.frame_count, animation_speed = BEAT.animation_speed, draw_as_shadow = extra}) end

local function drawn(sprite, file) data:extend({picture(file, {type = "sprite", name = sprite})}) end
drawn(domes.sapling, "sapling")
for stage = 1, domes.stages do
  local file = "growing-" .. stage
  drawn(domes.growing(stage), file)
  -- A tree doesn't jump from one size to the next: the bigger one comes into view over it, and the game does that by itself. It
  -- stays until the script has put the still picture in its place.
  data:extend({{
    type = "explosion",
    name = domes.appears(stage),
    localised_name = {"entity-name." .. name},
    icon = item.icon,
    icon_size = 64,
    flags = {"not-on-map", "placeable-off-grid"},
    hidden = true,
    subgroup = "explosions",
    animations = {picture(file, {animation_speed = 1 / 80})}, -- one picture, for as many ticks
    fade_in_duration = 50,
    height = 0,
    render_layer = domes.light_layer, -- what the script draws lies over an effect in the same layer: over the old tree, under the lights
  }})
end
for _, light in ipairs(lights) do drawn(domes.light(light.planet), "light-" .. light.planet) end -- on an arch over a planter box of its own

-- The dome -----------------------------------------------------------------------------------------

data:extend({
  {type = "recipe-category", name = name},
  {
    type = "corpse",
    name = name .. "-remnants",
    localised_name = {"remnant-name", {"entity-name." .. name}},
    icon = item.icon,
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    hidden_in_factoriopedia = true,
    subgroup = "space-platform-remnants",
    order = "d-u",
    selection_box = {{-4.5, -4.5}, {4.5, 4.5}},
    tile_width = 9,
    tile_height = 9,
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15,
    expires = false,
    final_render_layer = "remnants",
    remove_on_tile_placement = false,
    animation = picture("remnants", {direction_count = 1}),
  },
  {
    type = "assembling-machine",
    name = name,
    icon = item.icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 1, result = name},
    max_health = 1000,
    corpse = name .. "-remnants",
    dying_explosion = "massive-explosion",
    damaged_trigger_effect = table.deepcopy(assembler.damaged_trigger_effect),
    impact_category = "glass",
    circuit_connector = wires{26, -123, 125, 3},
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    collision_box = {{-4.2, -4.2}, {4.2, 4.2}},
    selection_box = {{-4.5, -4.5}, {4.5, 4.5}},
    drawing_box_vertical_extension = 3,
    surface_conditions = SPACE,
    -- Tells scripts/garden-dome.lua of every dome, also one that another mod's script builds silently.
    created_effect = {type = "direct", action_delivery = {type = "instant", source_effects = {type = "script", effect_id = name}}},
    crafting_categories = {name},
    crafting_speed = 1,
    fixed_recipe = TREE,
    -- The tree takes its time, and one dome gives one tree: no modules, no beacons, nothing else that speeds it up.
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = false},
    -- Its lamps are the only sun past the edge. They only burn while a tree grows, so waiting for the rest of the journey costs nothing.
    energy_usage = "1MW",
    energy_source = {type = "electric", usage_priority = "secondary-input", drain = "0W"},
    fluid_boxes =
    {
      {
        production_type = "input", filter = "water", volume = 2000, pipe_covers = pipecoverspictures(),
        pipe_connections =
        {
          {flow_direction = "input-output", direction = defines.direction.north, position = {0, -4}},
          {flow_direction = "input-output", direction = defines.direction.south, position = {0, 4}},
        },
      },
    },
    graphics_set =
    {
      animation = {layers = {still("shadow", true), still("bed"), picture("fan", BEAT), picture("wheel", BEAT)}},
      working_visualisations =
      {
        -- The water goes round, and falls from its four spouts.
        {fadeout = true, animation = picture("water", BEAT)},
        -- Damp rises from it under the warm lamps and drifts, slower than all else.
        {fadeout = true, animation = picture("mist", {animation_speed = 0.125})},
        -- The light of its lamps, while they burn.
        {
          fadeout = true, render_layer = domes.glass_layer, animation = picture("lamps", {blend_mode = "additive"}),
          light = {intensity = 0.6, size = 16, shift = {0, 0.25}, color = {1, 0.86, 0.62}},
        },
        -- The glass, over all that hangs and grows in it.
        {always_draw = true, render_layer = domes.glass_layer, animation = picture("glass")},
      },
    },
    -- While a tree grows one already hears its breath (prototypes/base/journey-tree.lua), and under it water and a slow wheel.
    working_sound =
    {
      main_sounds =
      {
        {sound = {filename = "__solarpunk__/sound/journey-tree-giving.ogg", volume = 0.28, audible_distance_modifier = 0.7}, fade_in_ticks = 120, fade_out_ticks = 180},
        {sound = {filename = "__solarpunk__/sound/garden-dome-water.ogg", volume = 0.11, audible_distance_modifier = 0.6}, fade_in_ticks = 30, fade_out_ticks = 60},
        {sound = {filename = "__solarpunk__/sound/garden-dome-works.ogg", volume = 0.175, audible_distance_modifier = 0.6}, fade_in_ticks = 30, fade_out_ticks = 60},
      },
      -- Its lamps are lit.
      activate_sound = {variations = sound_variations("__solarpunk__/sound/garden-dome-lamps", 2, 0.35)},
      max_sounds_per_prototype = 2,
    },
    open_sound = table.deepcopy(assembler.open_sound),
    close_sound = table.deepcopy(assembler.close_sound),
  },
})

-- The tree's recipe, and research ------------------------------------------------------------------

data:extend({
  {
    type = "recipe",
    name = TREE,
    localised_name = {"entity-name." .. TREE},
    enabled = false,
    categories = {name},
    hide_from_player_crafting = true,
    surface_conditions = SPACE,
    energy_required = 600,
    -- One tree is always one normal tree. More or better ones out of the same journey would be worth more than it.
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    overload_multiplier = 1, -- an inserter brings what one tree takes, and no more
    requester_paste_multiplier = 1,
    ingredients = -- and every planet's light: prototypes/final/journey-lights.lua
    {
      {type = "fluid", name = "water", amount = 1000},
      {type = "item", name = "solarpunk-sapling", amount = 1},
      {type = "item", name = "overgrowth-yumako-soil", amount = 20},
      {type = "item", name = "promethium-asteroid-chunk", amount = 250},
    },
    results = {{type = "item", name = TREE, amount = 1}},
  },
  {
    type = "technology",
    name = name,
    localised_name = {"entity-name." .. name},
    localised_description = {"technology-description." .. name},
    icon = "__solarpunk__/graphics/technology/garden-dome.png",
    icon_size = 256,
    effects = {{type = "unlock-recipe", recipe = name}},
    prerequisites = {"space-science-pack", "solarpunk-gardening", "lamp"},
    unit =
    {
      count = 200,
      ingredients =
      {
        {"automation-science-pack", 1},
        {"logistic-science-pack", 1},
        {"chemical-science-pack", 1},
        {"space-science-pack", 1},
      },
      time = 60,
    },
  },
})

local technology = data.raw["technology"][TREE]
technology.localised_description = {"technology-description." .. TREE .. "-space"}
technology.effects = {{type = "unlock-recipe", recipe = TREE}}
-- And what opens each light: prototypes/final/journey-lights.lua.
technology.prerequisites = {"stellar-discovery-solar-system-edge", "overgrowth-soil", "tree-seeding", name}
for _, pack in ipairs({"metallurgic", "agricultural", "electromagnetic", "cryogenic"}) do
  table.insert(technology.unit.ingredients, {pack .. "-science-pack", 1})
end
