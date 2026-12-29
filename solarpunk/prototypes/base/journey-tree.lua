-- Journey tree: the tree that came home from the edge of the solar system, after the Moon trees of Apollo 14. Machines and
-- labs around it get a little more out of what they use, as long as the air is clean, and it cleans a little of it itself.
-- It grows in a garden dome: prototypes/base/garden-dome.lua, and prototypes/compat/garden-dome.lua with Space Age.
--
-- It takes two entities at one place, and scripts/journey-tree.lua keeps them together:
--   the tree   a simple-entity-with-owner, whose look the script picks (scripts/journey-look.lua). A tree of the game can't
--              be in a blueprint. The game itself cleans the air for it.
--   -gift      a hidden beacon that needs no power, with a blossom in place of a module. It is only there while the tree
--              gives: a beacon that is switched off or empty still counts, and would take half of what a neighbour gives.
--
-- Five stems have grown together in its trunk, one for each world, and part again into five limbs. Open flowers in the colour of
-- each limb say that it gives, green with closed buds that it rests. Each planet's lights hang on a limb of its own, and light
-- rises in its wood while it gives: prototypes/final/journey-lights.lua.
-- What one hears: while it gives, the slow breath in its trunk and the wind in its crowns, both from the gift; how its flowers
-- open, in a swell and a rush; the moment they close; and its fall. At rest it is silent.
-- Art: factorio-art examples/journey-tree (render.py, sap.py, effects.py, then export.py, which writes the -graphics.lua; sound/).
local look = require("scripts.journey-look")

local name = "solarpunk-journey-tree"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sizes = require(path .. name .. "-graphics")
local GIFT, BLOSSOM = name .. "-gift", "solarpunk-journey-blossom"
local GAIN = 0.1 -- more out of the same
local REACH = 8 -- tiles from its edge
local CLEANS = 40 -- pollution a minute
local BOX = {{-4.2, -4.2}, {4.2, 4.2}}
local TREES = 20 -- more of them can't reach one machine

local wood, chest = data.raw["item"]["wood"], data.raw["container"]["wooden-chest"]
local icon = "__solarpunk__/graphics/icons/journey-tree.png"
local reach_picture = data.raw["beacon"]["beacon"].radius_visualisation_picture

-- Pictures -----------------------------------------------------------------------------------------

local function picture(file, extra)
  local sprite = {filename = path .. file .. ".png", scale = 0.5, priority = "medium"}
  for key, value in pairs(sizes[file]) do sprite[key] = value end
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

local pictures = {} -- open or closed, the shadow is the same
for stage in ipairs(look.stages) do
  local function add(open, file) pictures[look.variation(stage, open)] = {layers = {picture("shadow-" .. stage, {draw_as_shadow = true}), picture(file)}} end
  if stage < look.first_flowers then
    add(nil, "look-" .. stage)
  else
    add(true, "look-" .. stage .. "-open")
    add(false, "look-" .. stage .. "-closed")
  end
end

local remnants = table.deepcopy(data.raw["corpse"]["medium-electric-pole-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the copy carries the vanilla pole's
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-w[" .. name .. "]"
remnants.selection_box = {{-1.5, -1.5}, {1.5, 1.5}}
remnants.tile_width, remnants.tile_height = 3, 3
remnants.animation = picture("stump", {direction_count = 1}) -- its shadow is in it: the game lays every shadow over wrecks, also their own
remnants.animation_overlay = nil

-- Its moments --------------------------------------------------------------------------------------

local function sound(kind, count, volume)
  local variations = {}
  for i = 1, count do variations[i] = {filename = "__solarpunk__/sound/journey-tree-" .. kind .. "-" .. i .. ".ogg", volume = volume} end
  return {variations = variations, aggregation = {max_count = 2, remove = true}}
end

-- Petals fly off all round the crowns. `height` is that of the middle of the crowns, in tiles.
local function petals(count, height, speed, up)
  return
  {
    type = "create-particle",
    particle_name = name .. "-petal",
    repeat_count = count,
    offset_deviation = {{-4, -1}, {4, 2}},
    initial_height = height,
    initial_height_deviation = 2,
    initial_vertical_speed = up or 0.03,
    initial_vertical_speed_deviation = up or 0.03,
    speed_from_center = speed,
    speed_from_center_deviation = up and speed / 3 or speed,
    frame_speed = 0.25,
    frame_speed_deviation = 0.1,
    only_when_visible = true,
  }
end

-- Everyone sees and hears it, and nothing is hurt.
local function moment(kind, extra)
  local explosion =
  {
    type = "explosion",
    name = name .. "-" .. kind,
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    flags = {"not-on-map", "placeable-off-grid"},
    subgroup = "explosions",
    height = 0, -- or the game draws it a tile higher
  }
  for key, value in pairs(extra) do explosion[key] = value end
  return explosion
end

-- In the colours of the five crowns, and each starts somewhere else in its tumble: in a burst they would all lie the same way.
local tumbles = {}
for color = 0, 4 do
  for _, start in ipairs({2, 5, 10, 14}) do
    local order = {}
    for i = 1, 16 do order[i] = (start + i - 1) % 16 + 1 end
    tumbles[#tumbles + 1] = {filename = path .. "petal.png", y = 16 * color, width = 16, height = 16, scale = 0.65, frame_count = 16, line_length = 16, frame_sequence = order, priority = "low"}
  end
end

data:extend({
  {
    type = "optimized-particle",
    name = name .. "-petal",
    hidden = true,
    life_time = 300,
    fade_away_duration = 60,
    vertical_acceleration = -0.0006, -- it floats
    movement_modifier = 0.985,
    movement_modifier_when_on_ground = 0,
    draw_shadow_when_on_ground = false,
    render_layer = "higher-object-under",
    pictures = tumbles,
  },
  moment("opening",
  {
    animations =
    {
      filename = path .. "wave.png", width = 192, height = 192, scale = (REACH + 4.5) / 0.92 * 32 / 96, frame_count = 30, line_length = 6, animation_speed = 0.33,
      draw_as_glow = true, blend_mode = "additive", priority = "low", flags = {"smoke"},
    },
    render_layer = "ground-patch-higher2",
    created_effect = {type = "direct", action_delivery = {type = "instant", target_effects = {petals(70, 4.5, 0.03), petals(50, 1.2, 0.13, 0.015)}}},
  }),
  moment("felled",
  {
    animations = util.empty_sprite(),
    sound = sound("felled", 3, 0.79),
    created_effect = {type = "direct", action_delivery = {type = "instant", target_effects = {petals(90, 3, 0.04)}}},
  }),
  {type = "sound", name = name .. "-closing", variations = sound("closing", 2, 0.35).variations},
})

-- How its flowers open. scripts/journey-tree.lua makes -bloom, and a tree that was only at rest also -rise: light gathers in each
-- crown in its own colour and races up in the wood, while the sound swells. At its peak the trigger tells the script, which
-- changes the look and makes -opening, the wave. So the change is under the strongest light, and in the rush of the sound.
local PEAK, SPEED = 72, 0.36 -- ticks until then, when the rush in the sounds comes too; pictures a tick
data:extend({{
  type = "delayed-active-trigger",
  name = name .. "-opens",
  delay = PEAK,
  action = {type = "direct", action_delivery = {type = "instant", source_effects = {type = "script", effect_id = name .. "-opens"}}},
}})

local bloom, order = sizes["bloom"], {} -- its first picture is the peak, from there it fades
local rising = math.floor(PEAK * SPEED)
for i = 1, rising do order[i] = 1 + math.ceil((bloom.frame_count - 1) * (1 - i / rising) ^ 0.8) end
for i = 1, bloom.frame_count do order[rising + i] = i end

for stage = look.first_flowers, #look.stages do
  local size, sap = look.sizes[stage], sizes["sap-" .. stage]
  data:extend({
    moment("bloom-" .. stage,
    {
      animations =
      {
        filename = path .. "bloom.png", width = bloom.width, height = bloom.height, scale = bloom.scale * size, shift = {bloom.shift[1] * size, bloom.shift[2] * size},
        frame_count = bloom.frame_count, line_length = bloom.line_length, frame_sequence = order, animation_speed = SPEED,
        draw_as_glow = true, blend_mode = "additive", priority = "low", flags = {"smoke"},
      },
      render_layer = "higher-object-under",
      sound = sound("opening", 3, 0.63),
      created_effect = {type = "direct", action_delivery = {type = "delayed", delayed_trigger = name .. "-opens"}},
    }),
    moment("rise-" .. stage,
    {
      animations =
      {
        filename = path .. "sap-" .. stage .. ".png", width = sap.width, height = sap.height, scale = sap.scale, shift = sap.shift,
        frame_count = sap.frame_count, line_length = sap.line_length, animation_speed = sap.frame_count / PEAK, draw_as_glow = true, priority = "medium",
        dice = 4, -- as in prototypes/final/journey-lights.lua, or the game keeps the sheet twice
      },
      render_layer = "higher-object-under",
      fade_in_duration = 30,
    }),
  })
end

-- The tree -----------------------------------------------------------------------------------------

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    rotated_sound = require("prototypes.quiet-turn"),
    minable = {mining_time = 2, result = name},
    max_health = 1000,
    corpse = remnants.name,
    dying_explosion = {chest.dying_explosion, name .. "-felled"},
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = "tree",
    build_sound = {filename = "__core__/sound/build-organic.ogg", volume = 0.9, aggregation = {max_count = 3, remove = true}},
    mined_sound = table.deepcopy(data.raw["tree"]["tree-01"].mined_sound),
    collision_box = BOX,
    selection_box = {{-4.5, -4.5}, {4.5, 4.5}},
    drawing_box_vertical_extension = 4,
    tall = true, -- "Toggle visibility of tall entities" shows what is behind its crown
    render_layer = "object",
    random_variation_on_create = false,
    pictures = pictures,
    -- What the gift reaches. The gift itself can't be pointed at.
    radius_visualisation_specification = {sprite = table.deepcopy(reach_picture), distance = REACH + 4.5},
    emissions_per_second = {pollution = -CLEANS / 60},
  },
  remnants,
  {
    -- Its growth goes with it when it is moved, so it is an item with tags.
    type = "item-with-tags",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-w[" .. name .. "]",
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 1,
    weight = 1000 * kg,
    auto_recycle = false,
  },
})

-- Its gift -----------------------------------------------------------------------------------------

local shares = {} -- of one tree when so many reach a machine: together they give as much as one
for trees = 1, TREES do shares[trees] = 1 / trees end

data:extend({
  {type = "module-category", name = BLOSSOM}, -- nothing else fits in the gift, and the blossom fits in nothing else
  {
    type = "module",
    name = BLOSSOM,
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    category = BLOSSOM,
    tier = 1,
    effect = {productivity = GAIN},
    stack_size = 1,
    weight = 1 * kg,
    auto_recycle = false,
  },
  {
    type = "beacon",
    name = GIFT,
    localised_name = {"entity-name." .. name}, -- a machine lists it among the beacons that reach it
    icon = icon,
    icon_size = 64,
    hidden = true,
    -- An inserter would take the blossom out, or put modules in.
    flags =
    {
      "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game", "not-upgradable",
      "not-in-kill-statistics", "placeable-off-grid", "hide-alt-info", "no-automated-item-removal", "no-automated-item-insertion",
      "no-copy-paste",
    },
    selectable_in_game = false,
    max_health = 1000,
    collision_box = BOX,
    collision_mask = {layers = {}},
    energy_source = {type = "void"},
    energy_usage = "1W",
    supply_area_distance = REACH,
    module_slots = 1,
    allowed_effects = {"productivity"},
    allowed_module_categories = {BLOSSOM},
    distribution_effectivity = 1,
    distribution_effectivity_bonus_per_quality_level = 0,
    profile = shares,
    beacon_counter = "same_type", -- the game's own beacons lose nothing by it
    radius_visualisation_picture = table.deepcopy(reach_picture),
    base_picture = util.empty_sprite(),
    -- The breath in its trunk, one for each surge of the light, and the wind in its crowns.
    working_sound =
    {
      main_sounds =
      {
        {sound = {filename = "__solarpunk__/sound/journey-tree-giving.ogg", volume = 0.35, audible_distance_modifier = 0.9}, fade_in_ticks = 120, fade_out_ticks = 180},
        {sound = {filename = "__solarpunk__/sound/journey-tree-leaves.ogg", volume = 0.22, audible_distance_modifier = 0.7}, fade_in_ticks = 120, fade_out_ticks = 180},
      },
      max_sounds_per_prototype = 2,
    },
  },
})
