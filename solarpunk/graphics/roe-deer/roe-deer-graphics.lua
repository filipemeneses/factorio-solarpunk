-- Sizes in pixels, shifts in tiles. steps = pictures in a stride, stride = its length in tiles.
return
{
  steps = 16, stride = 0.58,
  ["walk"] = {width = 144, height = 124, line_length = 16, shift = {0, -0.375}},
  ["walk-shadow"] = {width = 168, height = 102, line_length = 16, shift = {0.4375, -0.0156}},
  ["stand"] = {width = 144, height = 130, line_length = 4, shift = {0, -0.4219}},
  ["stand-shadow"] = {width = 176, height = 102, line_length = 4, shift = {0.5, -0.0156}},
}
