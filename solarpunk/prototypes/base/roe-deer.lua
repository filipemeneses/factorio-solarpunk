-- The roe deer that crosses the green bridge now and then: pictures only. scripts/roe-deer.lua draws and moves it, so there is nothing to select or shoot at.
--
-- Art: factorio-art, examples/green-bridge.
local PATH = "__solarpunk__/graphics/roe-deer/"
local gfx = require(PATH .. "roe-deer-graphics")

-- raised: for the bridge. The game draws all shadows on the ground, which would be under the bridge, so up there it is a dark picture like any other.
local function layer(file, row, count, sequence, raised, column)
  local shadow = file:find("%-shadow$") ~= nil
  local sprite = {filename = PATH .. file .. ".png", scale = 0.5, frame_count = count, draw_as_shadow = shadow and not raised}
  if shadow and raised then sprite.tint = {0, 0, 0, 0.5} end
  for k, v in pairs(gfx[file]) do sprite[k] = v end
  sprite.x, sprite.y = (column or 0) * sprite.width, row * sprite.height
  if sequence then sprite.frame_sequence, sprite.animation_speed = sequence, 0.1 end
  return sprite
end

-- Rows of the sheets: north, east, south and west on the flat, then the same uphill and downhill. "ground" is on the grass before and after the bridge.
for name, slope in pairs({ground = 0, flat = 0, up = 1, down = 2}) do
  for way = 1, 4 do
    local row = slope * 4 + way - 1
    data:extend({{type = "animation", name = "solarpunk-roe-deer-" .. name .. "-" .. way, layers =
      {layer("walk-shadow", row, gfx.steps, nil, name ~= "ground"), layer("walk", row, gfx.steps)}}})
  end
end
-- Standing still on the top: 1 head up, 2 looking about, 3 an ear turned, 4 grazing.
local LOOKING = {}
for _, step in ipairs({{1, 12}, {3, 2}, {1, 9}, {2, 14}, {1, 5}, {4, 22}, {1, 6}, {3, 2}, {1, 8}}) do
  for _ = 1, step[2] do LOOKING[#LOOKING + 1] = step[1] end
end
for way = 1, 4 do
  data:extend({{type = "animation", name = "solarpunk-roe-deer-stand-" .. way, layers = {layer("stand-shadow", way - 1, 4, LOOKING, true), layer("stand", way - 1, 4, LOOKING)}}})
end
-- One picture each while it turns to stand with its side to us: north-east, south-east, south-west, north-west.
for turn = 1, 4 do
  data:extend({{type = "animation", name = "solarpunk-roe-deer-turn-" .. turn, layers = {layer("stand-shadow", 4, 1, nil, true, turn - 1), layer("stand", 4, 1, nil, false, turn - 1)}}})
end
data:extend({{type = "mod-data", name = "solarpunk-roe-deer", data = {steps = gfx.steps, stride = gfx.stride, looks = #LOOKING * 10}}})
