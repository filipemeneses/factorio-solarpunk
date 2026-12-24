-- Written by factorio-art examples/retired-machines-3x3/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["assembling-machine-1"] =
  {
    {filename = "__base__/graphics/entity/assembling-machine-1/assembling-machine-1-shadow.png", width = 50, height = 166, scale = 0.5, shift = {1.39062, 0.015625}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/assembling-machine-1/assembling-machine-1-base.png", width = 198, height = 184, scale = 0.5, shift = {0, 0.125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/assembling-machine-1/assembling-machine-1-anim.png", width = 140, height = 158, scale = 0.5, shift = {0, -0.421875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-3x3/assembling-machine-1-over.png", width = 196, height = 212, scale = 0.5, shift = {0.078125, 0}},
  },
  ["electric-mining-drill"] =
  {
    {filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-N-shadow.png", width = 212, height = 204, scale = 0.5, shift = {0.1875, -0.09375}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-shadow.png", width = 218, height = 56, scale = 0.5, shift = {0.65625, 0.15625}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-N.png", width = 190, height = 208, scale = 0.5, shift = {0, -0.125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-N-output.png", width = 60, height = 66, scale = 0.5, shift = {-0.09375, -1.375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill.png", width = 162, height = 156, scale = 0.5, shift = {0.03125, -0.34375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-3x3/electric-mining-drill-over.png", width = 192, height = 228, scale = 0.5, shift = {0.015625, -0.203125}},
  },
  ["lab"] =
  {
    {filename = "__base__/graphics/entity/lab/lab-shadow.png", width = 242, height = 136, scale = 0.5, shift = {0.40625, 0.34375}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/lab/lab.png", width = 194, height = 174, scale = 0.5, shift = {0, 0.046875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/lab/lab-integration.png", width = 242, height = 162, scale = 0.5, shift = {0, 0.484375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-3x3/lab-over.png", width = 224, height = 206, scale = 0.5, shift = {0.015625, 0.0625}},
  },
  ["radar"] =
  {
    {filename = "__base__/graphics/entity/radar/radar-shadow.png", width = 336, height = 170, x = 2016, y = 510, scale = 0.5, shift = {1.21875, 0.1875}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/radar/radar.png", width = 196, height = 254, x = 1176, y = 762, scale = 0.5, shift = {0.03125, -0.5}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-3x3/radar-over.png", width = 198, height = 212, scale = 0.5, shift = {0.078125, 0.015625}},
  },
  ["chemical-plant"] =
  {
    {filename = "__base__/graphics/entity/chemical-plant/chemical-plant-shadow.png", width = 312, height = 222, scale = 0.5, shift = {0.84375, 0.1875}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {-1, -2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {1, -2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/chemical-plant/chemical-plant-north-base.png", width = 204, height = 292, scale = 0.5, shift = {0.03125, -0.28125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/chemical-plant/chemical-plant-north-anim-1.png", width = 114, height = 68, scale = 0.5, shift = {-0.015625, -1.125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/chemical-plant/chemical-plant-north-anim-2.png", width = 204, height = 292, scale = 0.5, shift = {0.03125, -0.28125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {-1, 2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {1, 2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-3x3/chemical-plant-over.png", width = 198, height = 302, scale = 0.5, shift = {0, -0.390625}},
  },
  ["pumpjack"] =
  {
    {filename = "__base__/graphics/entity/pumpjack/pumpjack-base-shadow.png", width = 261, height = 273, scale = 0.5, shift = {-0.0625, -0.15625}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pumpjack/pumpjack-horsehead-shadow.png", width = 292, height = 78, x = 584, y = 78, scale = 0.5, shift = {0.554688, 0.453125}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {1, -2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pumpjack/pumpjack-base.png", width = 261, height = 273, scale = 0.5, shift = {-0.0703125, -0.148438}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pumpjack/pumpjack-horsehead.png", width = 206, height = 172, x = 412, y = 172, scale = 0.5, shift = {-0.140625, -0.90625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-3x3/pumpjack-over.png", width = 226, height = 218, scale = 0.5, shift = {-0.0625, -0.140625}},
  },
}
