-- Butterflies, bees, fireflies and songbirds: pictures only. scripts/ambient-life.lua draws them, so there
-- is no entity to select, mine, bump into, shoot at or copy into a blueprint.
--
-- Art: factorio-art examples/ambient-life (its make_sheets.py wrote graphics/ambient). A butterfly's or a
-- firefly's whole flight is baked into its sheet, so the game moves it without any script.

local PATH = "__solarpunk__/graphics/ambient/"
local sheets = require(PATH .. "sheets")
local lifts = require("scripts.perches").lifts

local function layer(sheet, extra)
  local s = sheets[sheet]
  extra.filename = PATH .. sheet .. ".png"
  extra.width, extra.height, extra.line_length, extra.shift = s.width, s.height, s.line_length, s.shift
  extra.scale = 0.5
  return extra
end

local prototypes = {}
local function add(kind, name, definition)
  definition.type, definition.name = kind, "solarpunk-" .. name
  prototypes[#prototypes + 1] = definition
end

for _, name in pairs({"butterfly-orange", "butterfly-white", "butterfly-blue", "bee"}) do
  add("animation", name, {layers =
  {
    layer(name .. "-shadow", {frame_count = 240, animation_speed = 0.5, draw_as_shadow = true}),
    layer(name, {frame_count = 240, animation_speed = 0.5}),
  }})
end
for _, name in pairs({"fireflies-1", "fireflies-2"}) do
  add("animation", name, layer(name, {frame_count = 192, animation_speed = 0.25, draw_as_glow = true, blend_mode = "additive"}))
end

-- Three bursts of flapping, then a moment with folded wings.
local flight = {}
for _ = 1, 3 do for frame = 1, 8 do flight[#flight + 1] = frame end end
for _ = 1, 8 do flight[#flight + 1] = 9 end
for name, shadow in pairs({["bird-flying"] = false, ["bird-flying-shadow"] = true}) do
  add("rotated-animation", name, layer(name, {
    direction_count = 16, frame_count = 9, frame_sequence = flight, animation_speed = 0.5, draw_as_shadow = shadow,
  }))
end

-- A perched bird, in the three ways it can face. Poses, in frames of 8 ticks: 1 still, 2 and 3 looking
-- round, 4 looking up, 5 and 6 preening, 7 flicking its tail, 8 crouching. One of each for every lift.
local idle = {}
for _, step in ipairs({
  {1, 14}, {2, 6}, {1, 5}, {3, 7}, {1, 10}, {7, 1}, {1, 1}, {7, 1}, {1, 9}, {8, 1}, {1, 8}, {4, 5}, {1, 6},
  {5, 2}, {6, 1}, {5, 1}, {6, 1}, {5, 1}, {6, 1}, {5, 2}, {1, 12}, {3, 5}, {2, 6}, {1, 8}, {8, 1}, {7, 1}, {1, 11},
}) do
  for _ = 1, step[2] do idle[#idle + 1] = step[1] end
end
for facing = 1, 3 do
  for step, lift in ipairs(lifts) do
    local bird = layer("bird-perched", {
      y = (facing - 1) * sheets["bird-perched"].height, frame_count = 8, frame_sequence = idle, animation_speed = 1 / 8,
    })
    bird.shift = {bird.shift[1], bird.shift[2] - lift}
    add("animation", "bird-perched-" .. facing .. "-" .. step, bird)
  end
end

data:extend(prototypes)
