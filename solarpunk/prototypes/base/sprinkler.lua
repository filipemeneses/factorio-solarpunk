-- Sprinkler: a woven bamboo tower that rains over the planter boxes round it, which take no pipes.
--
-- It rains in bursts. On its waist hangs a shishi-odoshi, a bamboo tube that a trickle fills until it tips.
-- Its tail lifts the valve's rod, and the copper ring spins and rains for some 4 s in every 17, until the
-- empty tube swings back with a knock. What a box drinks lasts it from one burst to the next.
--
-- It is a crafting machine without power, whose one recipe turns water into nothing. So the engine does
-- the running: the water, the tube, the ring, the rain and their sounds, all of which stop when it runs dry
-- and cost no script. A box in the rain only asks whether the machine is working (scripts/planter-box.lua).
-- Art and sound come from factorio-art, examples/sprinkler.
local garden = require("prototypes.base.planter-garden")
local wires = require("prototypes.circuit-wires")

local name = "solarpunk-sprinkler"
local raining = "solarpunk-sprinkling"
local icon = "__solarpunk__/graphics/icons/sprinkler.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sheets = require(path .. "sheets")

-- One cycle, in steps of STEP ticks. Every animation plays the same number of steps, so they keep together.
local STEP, CYCLE = 4, 252 -- the engine counts frames up to 255
local SPEED = 2 / STEP                            -- measured in 2.1.28: a crafting machine plays at half of what is asked
local TIP, OPEN, SHUT, KNOCK = 176, 182, 230, 225 -- the tube tips, the valve opens and shuts, the tube is back
local TIPPED = 12                                 -- the last of the tube's poses; 1 is at rest

local SECONDS = STEP * CYCLE / 60 -- of a craft, so the progress bar fills with the tube and ends with the rain

local function steps(frame_at)
  local sequence = {}
  for i = 0, CYCLE - 1 do sequence[i + 1] = frame_at(i) end
  return sequence
end

local tube = steps(function(i)
  if i < TIP - 24 then return 1 end
  if i < TIP then return ({1, 1, 2, 2, 2, 1, 2, 2, 3, 3, 2, 3})[math.floor((i - TIP + 24) / 2) + 1] end -- nearly full
  if i < TIP + 8 then return ({3, 4, 6, 8, 11, 12, 11, 12})[i - TIP + 1] end
  if i < KNOCK - 5 then return TIPPED end
  return ({11, 9, 6, 3, 2, 1, 2, 1})[i - KNOCK + 6] or 1
end)

local ring = steps(function(i) -- speeds up over 8 steps, slows down over 10, and turns 48 frames: three whole loops
  local t = i - OPEN
  if t <= 0 or t >= 57 then return 1 end
  local turned = t < 8 and t * t / 16 or t < 47 and t - 4 or 48 - (57 - t) ^ 2 / 20
  return math.floor(turned) % 16 + 1
end)

-- 16 frames of first drops, 16 of last drops and an empty one. While it rains the last drops of one loop fall
-- among the first of the next, so both are drawn, over each other, instead of a third set of large frames.
local function drops(from, to, first)
  return steps(function(i)
    local t = i - OPEN
    return t >= from and t < to and t % 16 + first or 33
  end)
end
local rain = {drops(0, SHUT - OPEN, 1), drops(16, SHUT - OPEN + 16, 17)}

local stream = steps(function(i) -- see factorio-art, examples/sprinkler/rain.py
  if i >= TIP + 5 and i < TIP + 30 then return i % 4 + 6 end
  if i >= TIP + 3 and i < KNOCK then return i % 2 + 10 end
  return i % 4 + 2
end)

local function layer(sheet, more)
  local made = table.deepcopy(sheets[sheet])
  made.filename, made.scale = path .. sheet .. ".png", 0.5
  for k, v in pairs(more or {}) do made[k] = v end
  return made
end

local function falling(sequence)
  return {
    filename = path .. "rain.png", width = 448, height = 480, line_length = 7, frame_count = 33, shift = {0, -0.5},
    frame_sequence = sequence, animation_speed = SPEED,
  }
end

local function sound(name, count, volume, together)
  local variations = {}
  for i = 1, count do variations[i] = {filename = "__solarpunk__/sound/sprinkler-" .. name .. "-" .. i .. ".ogg", volume = volume} end
  return {variations = variations, audible_distance_modifier = 0.5, aggregation = {max_count = together, remove = true, count_already_playing = true}}
end

local connections = {}
for _, side in pairs({"north", "east", "south", "west"}) do -- water runs through, as through a pipe
  connections[#connections + 1] = {flow_direction = "input-output", direction = defines.direction[side], position = {0, 0}}
end

local remnants = table.deepcopy(data.raw["corpse"]["pipe-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = nil
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-t[" .. name .. "]"
remnants.animation = {}
for i = 1, 3 do -- the game picks one
  remnants.animation[i] = {layers = {}}
  for k, sheet in pairs({"wreck-shadow", "wreck"}) do
    local width = sheets[sheet].width
    remnants.animation[i].layers[k] = layer(sheet, {frame_count = 1, line_length = 1, x = (i - 1) * width, draw_as_shadow = k == 1 or nil})
  end
end

data:extend({
  remnants,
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
    corpse = name .. "-remnants",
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
    fluid_boxes = {{production_type = "input", filter = "water", volume = 2 * garden.sprinkles * SECONDS, pipe_connections = connections}},
    graphics_set =
    {
      animation = {layers =
      {
        layer("shadow", {draw_as_shadow = true, repeat_count = CYCLE, animation_speed = SPEED}),
        layer("post", {repeat_count = CYCLE, animation_speed = SPEED}),
        layer("tipper", {frame_sequence = tube, animation_speed = SPEED}),
        layer("head", {frame_sequence = ring, animation_speed = SPEED}),
      }},
      working_visualisations =
      {
        {
          fadeout = true, render_layer = "ground-patch",
          animation = {filename = path .. "damp.png", size = 224, scale = 2},
        },
        {
          render_layer = "object", secondary_draw_order = 1,
          animation =
          {
            filename = path .. "stream.png", width = 48, height = 96, scale = 0.5, shift = {28 / 64, -0.5}, line_length = 11,
            frame_count = 11, frame_sequence = stream, animation_speed = SPEED,
          },
        },
        {
          fadeout = true, render_layer = "higher-object-under",
          animation = {layers = {falling(rain[1]), falling(rain[2])}},
        },
      },
    },
    impact_category = "metal",
    circuit_connector = wires{27, 4.5, -9, 2},
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    working_sound =
    {
      main_sounds = {{sound = {filename = "__core__/sound/silence-1sec.ogg"}}}, -- the game wants one, and a burst has none
      sound_accents =
      {
        {sound = sound("burst", 2, 0.4, 2), frame = OPEN},
        {sound = sound("tok", 3, 0.35, 3), frame = KNOCK},
      },
      max_sounds_per_prototype = 3,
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
