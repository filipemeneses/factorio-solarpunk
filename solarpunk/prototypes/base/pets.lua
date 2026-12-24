-- Pets: pictures and voices only. scripts/pets.lua draws and moves them, so there is no entity to select, mine or shoot at.
--
-- Art: factorio-art examples/pets (its make_sheets.py wrote graphics/pets). Each animal has a body and a coat of neutral grey over it,
-- which the script tints. Voices: ElevenLabs takes, cut by factorio-art examples/pets/sound.

local PATH = "__solarpunk__/graphics/pets/"
local sheets = require(PATH .. "sheets")
local looks = require("scripts.pet-looks")

local prototypes = {}
local function add(name, definition)
  definition.type, definition.name = definition.type or "animation", "solarpunk-pet-" .. name
  prototypes[#prototypes + 1] = definition
end

local function repeated(steps)
  local frames = {}
  for _, step in ipairs(steps) do
    for _ = 1, step[2] do frames[#frames + 1] = step[1] end
  end
  return frames
end

-- Poses in frames of 10 ticks. Sitting: 1 still, 2 and 3 looking left and right, 4 blinking. Asleep: 1 to 3 breathing in.
local SITTING = repeated{{1, 9}, {4, 1}, {1, 7}, {2, 11}, {1, 6}, {4, 1}, {1, 12}, {3, 9}, {1, 3}, {4, 1}, {1, 2}, {4, 1}, {1, 15}, {2, 5}, {3, 8}, {1, 8}}
local BREATH = repeated{{1, 9}, {2, 3}, {3, 5}, {2, 3}}

local function layer(animal, part, sheet, row, lift, extra)
  local s = sheets[animal .. "-" .. sheet .. part]
  local out =
  {
    filename = PATH .. animal .. "-" .. sheet .. part .. ".png", width = s.width, height = s.height, line_length = s.line_length,
    x = (extra.column or 0) * s.width, y = row * s.height, shift = {s.shift[1], s.shift[2] - lift}, scale = 0.5, draw_as_shadow = part == "-shadow",
  }
  for key, value in pairs(extra) do if key ~= "column" then out[key] = value end end
  return out
end

-- One clip: its body with the shadow, and its coat.
local function clip(animal, name, sheet, row, lift, extra)
  add(animal .. "-" .. name, {layers = {layer(animal, "-shadow", sheet, row, lift, extra), layer(animal, "", sheet, row, lift, extra)}})
  local coat = layer(animal, "-coat", sheet, row, lift, extra)
  coat.type = "animation"
  add(animal .. "-" .. name .. "-coat", coat)
end

for _, animal in ipairs(looks.animals) do
  for way = 1, 8 do
    clip(animal, "walk-" .. way, "walk", way - 1, 0, {frame_count = looks.steps.walk})
    clip(animal, "run-" .. way, "run", way - 1, 0, {frame_count = looks.steps.run})
    clip(animal, "down-" .. way, "rest", way - 1, 0, {frame_count = 3})
    clip(animal, "sit-" .. way, "rest", way - 1, 0, {column = 3, frame_count = 4, frame_sequence = SITTING, animation_speed = 0.1})
  end
  -- On a vehicle: higher than the spot it stands for, with its shadow on the ground.
  for _, ride in pairs(looks.rides) do
    for way = 1, 8 do
      clip(animal, "ride-" .. ride.clip .. "-" .. way, "rest", way - 1, ride.lift, {column = 3, frame_count = 4, frame_sequence = SITTING, animation_speed = 0.1})
      local shift = prototypes[#prototypes - 1].layers[1].shift
      shift[1], shift[2] = shift[1] + ride.high, shift[2] + ride.high
    end
  end
  for row, way in ipairs(looks.naps) do
    clip(animal, "lie-" .. way, "nap", row - 1, 0, {frame_count = 3})
    for step = 0, #looks.lifts do
      clip(animal, "nap-" .. way .. (step > 0 and "-up-" .. step or ""), "nap", row - 1, looks.lifts[step] or 0,
        {column = 3, frame_count = 3, frame_sequence = BREATH, animation_speed = 0.1})
    end
  end
  -- The window's buttons: the animal sitting, in each coat.
  for _, coat in ipairs(looks.coats) do
    local file = PATH .. animal .. "-button"
    add(animal .. "-" .. coat, {type = "sprite", flags = {"gui-icon"}, layers =
    {
      {filename = file .. ".png", size = 64, flags = {"gui-icon"}},
      {filename = file .. "-coat.png", size = 64, flags = {"gui-icon"}, tint = looks.tints[coat]},
    }})
  end
end

local function voice(files, volume)
  local variations = {}
  for i, file in ipairs(files) do
    variations[i] = {filename = "__solarpunk__/sound/pet-" .. file .. ".ogg", volume = volume, min_speed = 0.95, max_speed = 1.06}
  end
  return variations
end
add("cat", {type = "sound", category = "world-ambient", variations = voice({"meow-1", "meow-2", "meow-3"}, 0.5)})
add("dog", {type = "sound", category = "world-ambient", variations = voice({"bark-1", "bark-2", "bark-3"}, 0.45)})
add("purr", {type = "sound", category = "world-ambient", variations = voice({"purr-1", "purr-2"}, 0.6)})

add("open", {type = "custom-input", key_sequence = "", linked_game_control = "open-gui"})

prototypes[#prototypes + 1] =
{
  type = "shortcut", name = "solarpunk-pet", order = "s[solarpunk]-p[pet]", action = "lua",
  icon = "__solarpunk__/graphics/icons/shortcuts/pet-x56.png", icon_size = 56, small_icon = "__solarpunk__/graphics/icons/shortcuts/pet-x24.png", small_icon_size = 24,
}

data:extend(prototypes)
