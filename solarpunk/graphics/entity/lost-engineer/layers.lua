-- Written by factorio-art examples/retired-machines-space-base/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["on-the-back"] =
  {
    {filename = "__base__/graphics/entity/character/level1_dead_shadow.png", width = 108, height = 106, scale = 0.5, shift = {-0.109375, -0.09375}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/character/level1_dead.png", width = 114, height = 112, scale = 0.5, shift = {-0.21875, -0.171875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/character/level1_dead_mask.png", width = 88, height = 70, scale = 0.5, shift = {-0.078125, -0.203125}, tint = {0.470588, 0.329412, 0.203137}},
    {filename = "__base__/graphics/entity/character/level2addon_dead.png", width = 86, height = 68, scale = 0.5, shift = {-0.03125, -0.15625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/character/level2addon_dead_mask.png", width = 86, height = 66, scale = 0.5, shift = {-0.015625, -0.171875}, tint = {0.470588, 0.329412, 0.203137}},
    {filename = "__solarpunk__/graphics/entity/lost-engineer/on-the-back-over.png", width = 122, height = 104, scale = 0.5, shift = {-0.140625, 0.015625}},
  },
  ["face-down"] =
  {
    {filename = "__base__/graphics/entity/character/level1_dead_shadow.png", width = 108, height = 106, x = 108, scale = 0.5, shift = {-0.109375, -0.09375}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/character/level1_dead.png", width = 114, height = 112, x = 114, scale = 0.5, shift = {-0.21875, -0.171875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/character/level1_dead_mask.png", width = 88, height = 70, x = 88, scale = 0.5, shift = {-0.078125, -0.203125}, tint = {0.470588, 0.329412, 0.203137}},
    {filename = "__base__/graphics/entity/character/level2addon_dead.png", width = 86, height = 68, x = 86, scale = 0.5, shift = {-0.03125, -0.15625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/character/level2addon_dead_mask.png", width = 86, height = 66, x = 86, scale = 0.5, shift = {-0.015625, -0.171875}, tint = {0.470588, 0.329412, 0.203137}},
    {filename = "__solarpunk__/graphics/entity/lost-engineer/face-down-over.png", width = 100, height = 102, scale = 0.5, shift = {-0.046875, -0.234375}},
  },
}
