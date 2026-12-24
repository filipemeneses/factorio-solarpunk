-- Written by factorio-art examples/retired-machines-more-looks/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["substation"] =
  {
    {filename = "__base__/graphics/entity/substation/substation-shadow.png", width = 370, height = 104, scale = 0.5, shift = {1.9375, 0.3125}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/substation/substation.png", width = 138, height = 270, scale = 0.5, shift = {0, -0.96875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/substation-over.png", width = 138, height = 248, scale = 0.5, shift = {0.0625, -0.78125}},
  },
  ["big-electric-pole"] =
  {
    {filename = "__base__/graphics/entity/big-electric-pole/big-electric-pole-shadow.png", width = 374, height = 94, scale = 0.5, shift = {1.875, 0}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/big-electric-pole/big-electric-pole.png", width = 148, height = 312, scale = 0.5, shift = {0, -1.59375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/big-electric-pole-over.png", width = 128, height = 292, scale = 0.5, shift = {0.015625, -1.5}},
  },
  ["car"] =
  {
    {filename = "__base__/graphics/entity/car/car-shadow-2.png", width = 114, height = 76, y = 760, scale = 1, shift = {0.28125, 0.25}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/car/car-3.png", width = 201, height = 172, y = 1720, scale = 0.5, shift = {0.0625, -0.09375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/car/car-mask-3.png", width = 199, height = 147, y = 882, scale = 0.5, shift = {0.0625, -0.078125}, tint = {0.671373, 0.464706, 0.263529}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/car-over.png", width = 142, height = 182, scale = 0.5, shift = {0.046875, -0.15625}},
  },
  ["storage-tank"] =
  {
    {filename = "__base__/graphics/entity/storage-tank/storage-tank-shadow.png", width = 291, height = 153, scale = 0.5, shift = {0.929688, 0.695312}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-north.png", width = 128, height = 128, scale = 0.5, shift = {-1, -2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-west.png", width = 128, height = 128, scale = 0.5, shift = {-2, -1}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/storage-tank/storage-tank.png", width = 219, height = 235, scale = 0.5, shift = {-0.0078125, -0.0390625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-east.png", width = 128, height = 128, scale = 0.5, shift = {2, 1}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/pipe-covers/pipe-cover-south.png", width = 128, height = 128, scale = 0.5, shift = {1, 2}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/storage-tank-over.png", width = 218, height = 244, scale = 0.5, shift = {0, -0.0625}},
  },
  ["electric-furnace"] =
  {
    {filename = "__base__/graphics/entity/electric-furnace/electric-furnace-shadow.png", width = 227, height = 171, scale = 0.5, shift = {0.351562, 0.242188}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/electric-furnace/electric-furnace.png", width = 239, height = 219, scale = 0.5, shift = {0.0234375, 0.179688}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/electric-furnace-over.png", width = 214, height = 210, scale = 0.5, shift = {0.0625, 0.125}},
  },
  ["centrifuge"] =
  {
    {filename = "__base__/graphics/entity/centrifuge/centrifuge-ABC-shadow.png", width = 358, height = 206, scale = 0.5, shift = {1.14062, 0.109375}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/centrifuge/centrifuge-ABC-integration.png", width = 246, height = 250, scale = 0.5, shift = {0.015625, 0.09375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/centrifuge/centrifuge-ABC.png", width = 194, height = 248, scale = 0.5, shift = {-0.078125, -0.5625}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/centrifuge-over.png", width = 220, height = 270, scale = 0.5, shift = {-0.0625, -0.359375}},
  },
  ["artillery-turret"] =
  {
    {filename = "__base__/graphics/entity/artillery-turret/artillery-turret-base-shadow.png", width = 277, height = 149, scale = 0.5, shift = {0.5625, 0.5}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/artillery-wagon/artillery-wagon-cannon-barrel-shadow-5.png", width = 578, height = 398, scale = 0.5, shift = {2.42188, 0.015625}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/artillery-wagon/artillery-wagon-cannon-base-shadow-5.png", width = 390, height = 266, scale = 0.5, shift = {1.79688, 0.03125}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/artillery-turret/artillery-turret-base.png", width = 207, height = 199, scale = 0.5, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/artillery-wagon/artillery-wagon-cannon-barrel-5.png", width = 530, height = 384, scale = 0.5, shift = {0, -2.44}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/artillery-wagon/artillery-wagon-cannon-base-5.png", width = 378, height = 280, scale = 0.5, shift = {0, -2.04937}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/artillery-turret-over.png", width = 208, height = 252, scale = 0.5, shift = {0.046875, -0.328125}},
  },
  ["heating-tower"] =
  {
    {filename = "__space-age__/graphics/entity/heating-tower/heating-tower-shadow.png", width = 312, height = 130, scale = 0.5, shift = {0.90625, 0.59375}, draw_as_shadow = true},
    {filename = "__space-age__/graphics/entity/heating-tower/heating-tower-main.png", width = 214, height = 320, scale = 0.5, shift = {-0.03125, -0.703125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/heating-tower-over.png", width = 184, height = 292, scale = 0.5, shift = {0.078125, -0.734375}},
  },
}
