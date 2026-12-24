-- Written by factorio-art examples/retired-machines-six-more/export.py: sizes in pixels, shifts in tiles.
-- Bottom to top. The machines are the game's own pictures by their own paths; ours are only the wear and the plants.
return
{
  ["assembling-machine-2"] =
  {
    {filename = "__base__/graphics/entity/assembling-machine-2/assembling-machine-2-shadow.png", width = 54, height = 160, scale = 0.5, shift = {1.42188, 0.015625}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/assembling-machine-2/assembling-machine-2-base.png", width = 200, height = 188, scale = 0.5, shift = {0, 0.078125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/assembling-machine-2/assembling-machine-2-anim.png", width = 148, height = 158, scale = 0.5, shift = {0.046875, -0.484375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/assembling-machine-2-over.png", width = 194, height = 212, scale = 0.5, shift = {0.046875, 0.03125}},
  },
  ["assembling-machine-3"] =
  {
    {filename = "__base__/graphics/entity/assembling-machine-3/assembling-machine-3-shadow.png", width = 78, height = 168, scale = 0.5, shift = {1.70312, 0.046875}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/assembling-machine-3/assembling-machine-3-base.png", width = 196, height = 192, scale = 0.5, shift = {-0.015625, 0.078125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/assembling-machine-3/assembling-machine-3-anim.png", width = 140, height = 160, scale = 0.5, shift = {0.03125, -0.5}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/assembling-machine-3-over.png", width = 196, height = 218, scale = 0.5, shift = {0.046875, -0.015625}},
  },
  ["solar-panel"] =
  {
    {filename = "__base__/graphics/entity/solar-panel/solar-panel-shadow.png", width = 220, height = 180, scale = 0.5, shift = {0.296875, 0.1875}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/solar-panel/solar-panel.png", width = 230, height = 224, scale = 0.5, shift = {-0.09375, 0.109375}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/solar-panel-over.png", width = 220, height = 206, scale = 0.5, shift = {0.03125, 0.09375}},
  },
  ["tank"] =
  {
    {filename = "__base__/graphics/entity/tank/tank-base-shadow-3.png", width = 302, height = 194, scale = 0.5, shift = {0.703125, 0.21875}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/tank/tank-turret-shadow.png", width = 193, height = 134, y = 402, scale = 0.5, shift = {1.75781, 0.203125}, draw_as_shadow = true},
    {filename = "__base__/graphics/entity/tank/tank-base-3.png", width = 270, height = 212, scale = 0.5, shift = {0, -0.3125}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/tank/tank-base-mask-2.png", width = 208, height = 166, y = 1660, scale = 0.5, shift = {0, -0.671875}, tint = {0.671373, 0.464706, 0.263529}},
    {filename = "__base__/graphics/entity/tank/tank-turret.png", width = 179, height = 132, y = 396, scale = 0.5, shift = {0.0078125, -1.07812}, tint = {0.8, 0.75, 0.7}},
    {filename = "__base__/graphics/entity/tank/tank-turret-mask.png", width = 72, height = 66, y = 198, scale = 0.5, shift = {0, -1.10938}, tint = {0.671373, 0.464706, 0.263529}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/tank-over.png", width = 148, height = 220, scale = 0.5, shift = {0.046875, -0.296875}},
  },
  ["foundry"] =
  {
    {filename = "__space-age__/graphics/entity/foundry/foundry-shadow.png", width = 514, height = 214, scale = 0.5, shift = {1.48438, 0.90625}, draw_as_shadow = true},
    {filename = "__space-age__/graphics/entity/foundry/foundry-base.png", width = 356, height = 384, scale = 0.5, shift = {-0.015625, -0.296875}, tint = {0.8, 0.75, 0.7}},
    {filename = "__space-age__/graphics/entity/foundry/foundry-anim-1.png", width = 338, height = 354, scale = 0.5, shift = {-0.109375, -0.25}, tint = {0.8, 0.75, 0.7}},
    {filename = "__solarpunk__/graphics/entity/retired-machines/foundry-over.png", width = 352, height = 384, scale = 0.5, shift = {0, -0.296875}},
  },
  ["big-mining-drill"] =
  {
    north =
    {
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-still-shadow.png", width = 382, height = 318, scale = 0.5, shift = {0.453125, -0.109375}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill-shadow.png", width = 272, height = 120, scale = 0.5, shift = {0.6875, 0.09375}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-support-shadow.png", width = 380, height = 138, scale = 0.5, shift = {0.6875, -0.171875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-top-shadow.png", width = 216, height = 138, scale = 0.5, shift = {2.25, 0.046875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-still.png", width = 324, height = 324, scale = 0.5, shift = {0, -0.375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill.png", width = 168, height = 226, scale = 0.5, shift = {0, -0.734375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-wheels.png", width = 298, height = 150, scale = 0.5, shift = {0, -0.34375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-output.png", width = 128, height = 88, scale = 0.5, shift = {-0.0625, -2.07812}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-support.png", width = 290, height = 190, scale = 0.5, shift = {0.015625, -0.65625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-still-front.png", width = 320, height = 302, scale = 0.5, shift = {0, 0.015625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-top-nozzle.png", width = 40, height = 142, scale = 0.5, shift = {-0.5625, -2.29688}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/North/big-mining-drill-N-top.png", width = 150, height = 176, scale = 0.5, shift = {0.03125, -1.92188}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/big-mining-drill-north-over.png", width = 342, height = 360, scale = 0.5, shift = {0.03125, -0.28125}},
    },
    east =
    {
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-still-shadow.png", width = 434, height = 312, scale = 0.5, shift = {0.90625, 0.015625}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill-shadow.png", width = 272, height = 120, scale = 0.5, shift = {0.6875, 0.09375}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-support-shadow.png", width = 248, height = 288, scale = 0.5, shift = {0.84375, 0.046875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-top-shadow.png", width = 250, height = 104, scale = 0.5, shift = {2.375, 0.28125}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-still.png", width = 318, height = 326, scale = 0.5, shift = {0, -0.125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill.png", width = 168, height = 226, scale = 0.5, shift = {0, -0.734375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-wheels.png", width = 208, height = 296, scale = 0.5, shift = {0.40625, -0.09375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-output.png", width = 84, height = 110, scale = 0.5, shift = {2.04688, -0.078125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-support.png", width = 208, height = 306, scale = 0.5, shift = {0.5, -0.625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-still-front.png", width = 188, height = 352, scale = 0.5, shift = {1, -0.328125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-top-nozzle.png", width = 118, height = 68, scale = 0.5, shift = {1.20312, -2.10938}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/East/big-mining-drill-E-top.png", width = 212, height = 160, scale = 0.5, shift = {0.265625, -1.75}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/big-mining-drill-east-over.png", width = 340, height = 376, scale = 0.5, shift = {0.0625, -0.328125}},
    },
    south =
    {
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-still-shadow.png", width = 400, height = 316, scale = 0.5, shift = {0.59375, 0.171875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill-shadow.png", width = 272, height = 120, scale = 0.5, shift = {0.6875, 0.09375}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-support-shadow.png", width = 380, height = 138, scale = 0.5, shift = {0.6875, -0.171875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-top-shadow.png", width = 206, height = 140, scale = 0.5, shift = {2.10938, 0.46875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-still.png", width = 324, height = 294, scale = 0.5, shift = {0, -0.15625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill.png", width = 168, height = 226, scale = 0.5, shift = {0, -0.734375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-wheels.png", width = 300, height = 150, scale = 0.5, shift = {0, 0.25}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-output.png", width = 134, height = 78, scale = 0.5, shift = {0.03125, 2.03125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-support.png", width = 294, height = 190, scale = 0.5, shift = {0, -0.640625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-still-front.png", width = 322, height = 176, scale = 0.5, shift = {0, 0.96875}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-top-nozzle.png", width = 40, height = 192, scale = 0.5, shift = {0.578125, -1.17188}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/South/big-mining-drill-S-top.png", width = 152, height = 174, scale = 0.5, shift = {-0.03125, -1.64062}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/big-mining-drill-south-over.png", width = 340, height = 356, scale = 0.5, shift = {0.046875, -0.15625}},
    },
    west =
    {
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-still-shadow.png", width = 350, height = 310, scale = 0.5, shift = {0.03125, 0}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill-shadow.png", width = 272, height = 120, scale = 0.5, shift = {0.6875, 0.09375}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-support-shadow.png", width = 312, height = 288, scale = 0.5, shift = {0.53125, 0.046875}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-top-shadow.png", width = 238, height = 106, scale = 0.5, shift = {2.0625, 0.28125}, draw_as_shadow = true},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-still.png", width = 318, height = 326, scale = 0.5, shift = {0, -0.125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/big-mining-drill-drill.png", width = 168, height = 226, scale = 0.5, shift = {0, -0.734375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-wheels.png", width = 208, height = 296, scale = 0.5, shift = {-0.40625, -0.09375}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-output.png", width = 86, height = 108, scale = 0.5, shift = {-2.04688, -0.078125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-support.png", width = 186, height = 306, scale = 0.5, shift = {-0.328125, -0.625}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-still-front.png", width = 188, height = 352, scale = 0.5, shift = {-1, -0.328125}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-top-nozzle.png", width = 118, height = 68, scale = 0.5, shift = {-1.1875, -2.10938}, tint = {0.8, 0.75, 0.7}},
      {filename = "__space-age__/graphics/entity/big-mining-drill/West/big-mining-drill-W-top.png", width = 214, height = 158, scale = 0.5, shift = {-0.265625, -1.75}, tint = {0.8, 0.75, 0.7}},
      {filename = "__solarpunk__/graphics/entity/retired-machines/big-mining-drill-west-over.png", width = 352, height = 374, scale = 0.5, shift = {0.046875, -0.3125}},
    },
  },
}
