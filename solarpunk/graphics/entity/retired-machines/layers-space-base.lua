-- Written by factorio-art examples/retired-machines-space-base/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["rocket-silo"] =
  {
    {filename = "__base__/graphics/entity/rocket-silo/00-rocket-silo-shadow.png", width = 656, height = 600, scale = 0.5, shift = {0.625, -0.125}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/rocket-silo/01-rocket-silo-hole.png", width = 400, height = 270, scale = 0.5, shift = {-0.15625, 0.5}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/06-rocket-silo.png", width = 628, height = 612, scale = 0.5, shift = {0.0625, 0.109375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/08-rocket-silo-arms-back.png", width = 128, height = 150, x = 3968, scale = 0.5, shift = {-1.65625, -2.625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/rocket-static-pod.png", width = 308, height = 752, scale = 0.5, shift = {-0.125, -3.78125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/03-rocket-over-shadow-over-rocket.png", width = 426, height = 288, scale = 0.5, shift = {-0.0625, 0.65625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/08-rocket-silo-arms-right.png", width = 182, height = 188, x = 5642, scale = 0.5, shift = {3.15625, -1.1875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/13-rocket-silo-arms-front.png", width = 126, height = 228, x = 3906, scale = 0.5, shift = {-1.59375, 0.5}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/14-rocket-silo-front.png", width = 586, height = 262, scale = 0.5, shift = {0.03125, 2.4375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/rocket-silo/15-rocket-silo-turbine.png", width = 54, height = 88, scale = 0.5, shift = {-3.10938, 3.48438}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/rocket-silo-over.png", width = 600, height = 918, scale = 0.5, shift = {0.078125, -2.46875}},
  },
  ["cargo-landing-pad"] =
  {
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-shadow.png", width = 318, height = 408, scale = 0.5, shift = {5.98438, 0.75}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-0-A.png", width = 290, height = 106, scale = 0.5, shift = {-1.23438, 1.98438}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-0-B.png", width = 66, height = 194, scale = 0.5, shift = {-3.09375, -2.35938}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-0-C.png", width = 66, height = 112, scale = 0.5, shift = {3.28125, -2.04688}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-0-D.png", width = 96, height = 210, scale = 0.5, shift = {3.21875, 1.03125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-1-A.png", width = 210, height = 70, scale = 0.5, shift = {-0.8125, 2.15625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-1-B.png", width = 108, height = 60, scale = 0.5, shift = {-0.984375, -3.53125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-1-C.png", width = 96, height = 120, scale = 0.5, shift = {3.04688, -3.5625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-2.png", width = 476, height = 500, scale = 0.5, shift = {0.171875, -1.0625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-3.png", width = 498, height = 506, scale = 0.5, shift = {0, -1.03125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-turbine.png", width = 116, height = 78, scale = 0.5, shift = {-1.375, -0.28125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/cargo-hubs/hatches/planet-upper-hatch-occluder.png", width = 280, height = 100, scale = 0.5, shift = {1.4375, -1.90625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/cargo-landing-pad-over.png", width = 480, height = 480, scale = 0.5, shift = {0.21875, -0.890625}},
  },
}
