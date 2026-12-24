-- Written by factorio-art examples/retired-machines-other-sizes/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["boiler"] =
  {
    north =
    {
      {filename = "__base__/graphics/entity/boiler/boiler-N-shadow.png", width = 274, height = 164, scale = 0.5, shift = {0.640625, 0.28125}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-2, 0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {2, 0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -1.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -1.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/boiler/boiler-N-idle.png", width = 269, height = 221, scale = 0.5, shift = {-0.0390625, 0.164062}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-2, 0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {2, 0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/boiler-north-over.png", width = 218, height = 206, scale = 0.5, shift = {0, -0.21875}},
    },
    east =
    {
      {filename = "__base__/graphics/entity/boiler/boiler-E-shadow.png", width = 184, height = 194, scale = 0.5, shift = {0.9375, 0.296875}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, -2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, 2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {1.5, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, -2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/boiler/boiler-E-idle.png", width = 216, height = 301, scale = 0.5, shift = {-0.09375, 0.0390625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/boiler/boiler-E-patch.png", width = 6, height = 36, scale = 0.5, shift = {1.04688, -0.421875}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, 2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {1.5, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/boiler-east-over.png", width = 164, height = 276, scale = 0.5, shift = {-0.0625, -0.34375}},
    },
    south =
    {
      {filename = "__base__/graphics/entity/boiler/boiler-S-shadow.png", width = 311, height = 131, scale = 0.5, shift = {0.929688, 0.492188}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {2, -0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-2, -0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, 1.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/boiler/boiler-S-idle.png", width = 260, height = 192, scale = 0.5, shift = {0.125, 0.40625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {2, -0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-2, -0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0, 1.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/boiler-south-over.png", width = 216, height = 168, scale = 0.5, shift = {-0.015625, 0.078125}},
    },
    west =
    {
      {filename = "__base__/graphics/entity/boiler/boiler-W-shadow.png", width = 206, height = 218, scale = 0.5, shift = {0.609375, 0.203125}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0.5, 2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0.5, -2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-1.5, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0.5, -2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/boiler/boiler-W-idle.png", width = 196, height = 273, scale = 0.5, shift = {0.046875, 0.242188}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0.5, 2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-1.5, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/boiler-west-over.png", width = 154, height = 236, scale = 0.5, shift = {0, -0.03125}},
    },
  },
  ["heat-exchanger"] =
  {
    north =
    {
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-N-shadow.png", width = 296, height = 168, scale = 0.5, shift = {0.8125, 0.3125}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-2, 0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {2, 0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -1.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -1.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-N-idle.png", width = 270, height = 206, scale = 0.5, shift = {-0.03125, 0.296875}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-2, 0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {2, 0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/heat-exchanger-north-over.png", width = 218, height = 178, scale = 0.5, shift = {0, 0.046875}},
    },
    east =
    {
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-E-shadow.png", width = 220, height = 158, scale = 0.5, shift = {0.96875, 0.640625}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, -2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, 2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {1.5, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, -2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-E-idle.png", width = 212, height = 270, scale = 0.5, shift = {-0.046875, 0.296875}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {-0.5, 2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {1.5, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/heat-exchanger-east-over.png", width = 154, height = 242, scale = 0.5, shift = {0.015625, 0.046875}},
    },
    south =
    {
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-S-shadow.png", width = 252, height = 116, scale = 0.5, shift = {1.10938, 0.6875}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {2, -0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-2, -0.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, 1.5}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-S-idle.png", width = 260, height = 202, scale = 0.5, shift = {0.125, 0.34375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {2, -0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-2, -0.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0, 1.5}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/heat-exchanger-south-over.png", width = 218, height = 176, scale = 0.5, shift = {0, 0.140625}},
    },
    west =
    {
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-W-shadow.png", width = 192, height = 218, scale = 0.5, shift = {1.125, 0.203125}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0.5, 2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0.5, -2}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-1.5, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0.5, -2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/heat-exchanger/heatex-W-idle.png", width = 196, height = 274, scale = 0.5, shift = {0.046875, 0.25}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0.5, 2}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-1.5, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/heat-exchanger-west-over.png", width = 156, height = 244, scale = 0.5, shift = {0.015625, 0.03125}},
    },
  },
  ["steam-engine"] =
  {
    north =
    {
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-V-shadow.png", width = 330, height = 307, scale = 0.5, shift = {1.26562, 0.289062}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-V.png", width = 225, height = 391, scale = 0.5, shift = {0.148438, -0.195312}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-engine-north-over.png", width = 218, height = 384, scale = 0.5, shift = {0.03125, -0.1875}},
    },
    east =
    {
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-H-shadow.png", width = 508, height = 160, scale = 0.5, shift = {1.5, 0.75}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-H.png", width = 352, height = 257, scale = 0.5, shift = {0.03125, -0.148438}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-engine-east-over.png", width = 342, height = 236, scale = 0.5, shift = {0.046875, -0.15625}},
    },
    south =
    {
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-V-shadow.png", width = 330, height = 307, scale = 0.5, shift = {1.26562, 0.289062}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-V.png", width = 225, height = 391, scale = 0.5, shift = {0.148438, -0.195312}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-engine-north-over.png", width = 218, height = 384, scale = 0.5, shift = {0.03125, -0.1875}},
    },
    west =
    {
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-H-shadow.png", width = 508, height = 160, scale = 0.5, shift = {1.5, 0.75}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/steam-engine/steam-engine-H.png", width = 352, height = 257, scale = 0.5, shift = {0.03125, -0.148438}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-engine-east-over.png", width = 342, height = 236, scale = 0.5, shift = {0.046875, -0.15625}},
    },
  },
  ["steam-turbine"] =
  {
    north =
    {
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-V-shadow.png", width = 302, height = 260, scale = 0.5, shift = {1.23438, 0.765625}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-V.png", width = 217, height = 374, scale = 0.5, shift = {0.148438, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-turbine-north-over.png", width = 206, height = 362, scale = 0.5, shift = {0.046875, -0.015625}},
    },
    east =
    {
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-H-shadow.png", width = 435, height = 150, scale = 0.5, shift = {0.890625, 0.5625}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-H.png", width = 320, height = 245, scale = 0.5, shift = {0, -0.0859375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-turbine-east-over.png", width = 342, height = 238, scale = 0.5, shift = {0.03125, -0.125}},
    },
    south =
    {
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-V-shadow.png", width = 302, height = 260, scale = 0.5, shift = {1.23438, 0.765625}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-V.png", width = 217, height = 374, scale = 0.5, shift = {0.148438, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {0, 3}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-turbine-north-over.png", width = 206, height = 362, scale = 0.5, shift = {0.046875, -0.015625}},
    },
    west =
    {
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-H-shadow.png", width = 435, height = 150, scale = 0.5, shift = {0.890625, 0.5625}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east-shadow.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, draw_as_shadow = true},
      {filename = "__base__/graphics/entity/steam-turbine/steam-turbine-H.png", width = 320, height = 245, scale = 0.5, shift = {0, -0.0859375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {3, 0}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/steam-turbine-east-over.png", width = 342, height = 238, scale = 0.5, shift = {0.03125, -0.125}},
    },
  },
  ["roboport"] =
  {
    {filename = "__base__/graphics/entity/roboport/roboport-shadow.png", width = 294, height = 201, scale = 0.5, shift = {0.890625, 0.289062}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/roboport/roboport-base.png", width = 228, height = 277, scale = 0.5, shift = {0.0625, -0.0703125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/roboport/roboport-base-patch.png", width = 138, height = 100, scale = 0.5, shift = {0.046875, -0.15625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/roboport/roboport-base-animation.png", width = 83, height = 59, scale = 0.5, shift = {-0.554688, -2.22656}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/roboport/roboport-door-down.png", width = 97, height = 41, x = 1455, scale = 0.5, shift = {-0.0078125, -0.617188}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/roboport/roboport-door-up.png", width = 97, height = 38, x = 1455, scale = 0.5, shift = {-0.0078125, -1.23438}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/roboport-over.png", width = 228, height = 288, scale = 0.5, shift = {0.03125, -0.3125}},
  },
  ["electromagnetic-plant"] =
  {
    {filename = "__space-age__/graphics/entity/electromagnetic-plant/electromagnetic-plant-base-shadow.png", width = 262, height = 242, scale = 0.5, shift = {0.171875, 0.203125}, draw_as_shadow = true},
    {filename = "__space-age__/graphics/entity/electromagnetic-plant/electromagnetic-plant-shadow-warm-up.png", width = 362, height = 158, scale = 0.5, shift = {1.375, 0.8125}, draw_as_shadow = true},
    {filename = "__space-age__/graphics/entity/electromagnetic-plant/electromagnetic-plant-base.png", width = 238, height = 252, scale = 0.5, shift = {0.078125, 0.1875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__space-age__/graphics/entity/electromagnetic-plant/electromagnetic-plant-main-warm-up.png", width = 218, height = 302, scale = 0.5, shift = {0.046875, -0.375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/electromagnetic-plant-over.png", width = 236, height = 284, scale = 0.5, shift = {0.09375, -0.0625}},
  },
  ["oil-refinery"] =
  {
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-shadow-north.png", width = 486, height = 322, scale = 0.5, shift = {1.51562, 0.015625}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-1, 3}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south-shadow.png", width = 128, height = 128, scale = 0.5, shift = {1, 3}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {-2, -3}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north-shadow.png", width = 128, height = 128, scale = 0.5, shift = {2, -3}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {-2, -3}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {0, -3}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {2, -3}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-north.png", width = 356, height = 446, scale = 0.5, shift = {0, -0.3125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-anim-north-1.png", width = 118, height = 98, scale = 0.5, shift = {0.5, -1}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-anim-north-2.png", width = 44, height = 30, scale = 0.5, shift = {1.67188, -1.65625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-anim-north-3.png", width = 62, height = 80, scale = 0.5, shift = {-0.671875, -2.14062}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-anim-north-4.png", width = 134, height = 144, scale = 0.5, shift = {-0.296875, 0.125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-anim-north-5.png", width = 68, height = 126, scale = 0.5, shift = {1.8125, 1.0625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/oil-refinery/north/oil-refinery-anim-north-6.png", width = 40, height = 38, scale = 0.5, shift = {0.15625, 1.48438}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {-1, 3}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {1, 3}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/oil-refinery-over.png", width = 328, height = 426, scale = 0.5, shift = {0.03125, -0.265625}},
  },
  ["nuclear-reactor"] =
  {
    {filename = "__base__/graphics/entity/nuclear-reactor/reactor-shadow.png", width = 525, height = 323, scale = 0.5, shift = {1.625, 0}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/nuclear-reactor/reactor-pipes.png", width = 320, height = 316, scale = 0.5, shift = {-0.03125, -0.15625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/nuclear-reactor/reactor.png", width = 302, height = 318, scale = 0.5, shift = {-0.15625, -0.21875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/nuclear-reactor-over.png", width = 310, height = 328, scale = 0.5, shift = {-0.078125, -0.109375}},
  },
}
