-- Written by factorio-art examples/retired-machines-2x2/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["stone-furnace"] =
  {
    {filename = "__base__/graphics/entity/stone-furnace/stone-furnace-shadow.png", width = 164, height = 74, scale = 0.5, shift = {0.453125, 0.40625}, draw_as_shadow = true},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/stone-furnace-under.png", width = 126, height = 64, scale = 0.5, shift = {0.078125, 0.609375}},
    {filename = "__base__/graphics/entity/stone-furnace/stone-furnace.png", width = 151, height = 146, scale = 0.5, shift = {-0.0078125, 0.1875}, tint = {0.86, 0.84, 0.8}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/stone-furnace-over.png", width = 140, height = 156, scale = 0.5, shift = {-0.03125, 0.09375}},
  },
  ["steel-furnace"] =
  {
    {filename = "__base__/graphics/entity/steel-furnace/steel-furnace-shadow.png", width = 277, height = 85, scale = 0.5, shift = {1.22656, 0.351562}, draw_as_shadow = true},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/steel-furnace-under.png", width = 148, height = 70, scale = 0.5, shift = {0.171875, 0.65625}},
    {filename = "__base__/graphics/entity/steel-furnace/steel-furnace.png", width = 171, height = 174, scale = 0.5, shift = {-0.0390625, 0.0625}, tint = {0.96, 0.9, 0.84}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/steel-furnace-over.png", width = 158, height = 186, scale = 0.5, shift = {-0.015625, -0.078125}},
  },
  ["burner-mining-drill"] =
  {
    {filename = "__base__/graphics/entity/burner-mining-drill/burner-mining-drill-N-shadow.png", width = 217, height = 150, scale = 0.5, shift = {0.742188, -0.03125}, draw_as_shadow = true},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/burner-mining-drill-under.png", width = 138, height = 82, scale = 0.5, shift = {0.109375, 0.59375}},
    {filename = "__base__/graphics/entity/burner-mining-drill/burner-mining-drill-N.png", width = 174, height = 188, scale = 0.5, shift = {0.0859375, 0.015625}, tint = {0.96, 0.9, 0.84}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/burner-mining-drill-over.png", width = 160, height = 186, scale = 0.5, shift = {0.046875, -0.015625}},
  },
  ["gun-turret"] =
  {
    {filename = "__base__/graphics/entity/gun-turret/gun-turret-raising-shadow.png", width = 250, height = 124, y = 248, scale = 0.5, shift = {0.59375, 0.078125}, draw_as_shadow = true},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/gun-turret-under.png", width = 156, height = 68, scale = 0.5, shift = {0.0625, 0.390625}},
    {filename = "__base__/graphics/entity/gun-turret/gun-turret-base.png", width = 150, height = 118, scale = 0.5, shift = {0.015625, -0.03125}, tint = {0.96, 0.91, 0.84}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/gun-turret-mid.png", width = 142, height = 126, scale = 0.5, shift = {0.015625, -0.140625}},
    {filename = "__base__/graphics/entity/gun-turret/gun-turret-raising.png", width = 130, height = 126, y = 252, scale = 0.5, shift = {0, -0.828125}, tint = {0.96, 0.91, 0.84}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/gun-turret-over.png", width = 146, height = 152, scale = 0.5, shift = {0.046875, -0.359375}},
  },
  ["laser-turret"] =
  {
    {filename = "__base__/graphics/entity/laser-turret/laser-turret-base-shadow.png", width = 132, height = 82, scale = 0.5, shift = {0.1875, 0.09375}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/laser-turret/laser-turret-raising-shadow.png", width = 182, height = 96, y = 288, scale = 0.5, shift = {1.46875, 0.078125}, draw_as_shadow = true},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/laser-turret-under.png", width = 124, height = 82, scale = 0.5, shift = {0.09375, 0.171875}},
    {filename = "__base__/graphics/entity/laser-turret/laser-turret-base.png", width = 138, height = 104, scale = 0.5, shift = {-0.015625, 0.0625}, tint = {0.96, 0.91, 0.84}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/laser-turret-mid.png", width = 128, height = 98, scale = 0.5, shift = {0, 0.0625}},
    {filename = "__base__/graphics/entity/laser-turret/laser-turret-raising.png", width = 130, height = 126, y = 378, scale = 0.5, shift = {0, -1.01562}, tint = {0.96, 0.91, 0.84}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/laser-turret-over.png", width = 130, height = 142, scale = 0.5, shift = {0.015625, -0.375}},
  },
  ["accumulator"] =
  {
    {filename = "__base__/graphics/entity/accumulator/accumulator-shadow.png", width = 234, height = 106, scale = 0.5, shift = {0.90625, 0.1875}, draw_as_shadow = true},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/accumulator-under.png", width = 120, height = 72, scale = 0.5, shift = {0.15625, 0.671875}},
    {filename = "__base__/graphics/entity/accumulator/accumulator.png", width = 130, height = 189, scale = 0.5, shift = {0, -0.34375}, tint = {0.9, 0.83, 0.75}},
    {filename = "__solarpunk__/graphics/entity/solarpunk-retired-machine-2x2/accumulator-over.png", width = 130, height = 188, scale = 0.5, shift = {0, -0.3125}},
  },
}
