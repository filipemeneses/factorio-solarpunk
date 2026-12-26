-- Written by factorio-art, examples/wind-pole/finish.py: change that, not this.
-- pictures: ElectricPole.pictures, four directions as vanilla's big pole. rotor: an Animation for the hidden generator, drawn over the pole (its frames
-- leave out what the mast hides). connection_points: one per picture. remnants and remnants_overlay: the corpse's animation and animation_overlay.

local path = "__solarpunk__/graphics/entity/solarpunk-wind-pole/"

local function layer(file, extra)
  extra.priority = extra.priority or "high"
  extra.scale = require(path .. file).scale or 0.5 -- sheets shrunk by art/shrink_sheets.py say so
  extra.allow_forced_downscale = (extra.frame_count or 1) > 1 -- as vanilla's big animations: weak GPUs may halve them
  return util.sprite_load(path .. file, extra)
end

local graphics = {}

graphics.pictures =
{
  layers =
  {
    layer("solarpunk-wind-pole-base", { direction_count = 4 }),
    layer("solarpunk-wind-pole-shadow", { direction_count = 4, draw_as_shadow = true })
  }
}

graphics.rotor =
{
  layers =
  {
    layer("solarpunk-wind-pole-anim", { frame_count = 24, animation_speed = 0.5 }),
    layer("solarpunk-wind-pole-anim-shadow", { frame_count = 24, animation_speed = 0.5, draw_as_shadow = true })
  }
}

graphics.connection_points =
{
  { -- direction 0: turned 0 degrees
    shadow = { copper = util.by_pixel_hr(253.0, 1.2), red = util.by_pixel_hr(307.6, -9.3), green = util.by_pixel_hr(192.4, -9.3) },
    wire = { copper = util.by_pixel_hr(0.0, -202.9), red = util.by_pixel_hr(57.6, -211.1), green = util.by_pixel_hr(-57.6, -211.1) }
  },
  { -- direction 1: turned -45 degrees
    shadow = { copper = util.by_pixel_hr(285.0, -32.8), red = util.by_pixel_hr(290.8, 19.5), green = util.by_pixel_hr(209.3, -38.1) },
    wire = { copper = util.by_pixel_hr(33.0, -236.0), red = util.by_pixel_hr(40.7, -182.3), green = util.by_pixel_hr(-40.7, -239.9) }
  },
  { -- direction 2: turned -90 degrees
    shadow = { copper = util.by_pixel_hr(298.6, -9.4), red = util.by_pixel_hr(250.0, 31.4), green = util.by_pixel_hr(253.0, 1.2) },
    wire = { copper = util.by_pixel_hr(46.7, -212.7), red = util.by_pixel_hr(0.0, -170.4), green = util.by_pixel_hr(0.0, -202.9) }
  },
  { -- direction 3: turned -135 degrees
    shadow = { copper = util.by_pixel_hr(285.0, 14.0), red = util.by_pixel_hr(209.3, 19.5), green = util.by_pixel_hr(290.8, -38.1) },
    wire = { copper = util.by_pixel_hr(33.0, -189.3), red = util.by_pixel_hr(-40.7, -182.3), green = util.by_pixel_hr(40.7, -239.9) }
  }
}

graphics.water_reflection =
{
  pictures = util.sprite_load(path .. "solarpunk-wind-pole-reflection", { priority = "extra-high", variation_count = 1, scale = 5 }),
  rotate = false,
  orientation_to_variation = false
}

graphics.remnants, graphics.remnants_overlay = {}, {}
for i = 0, 3 do
  graphics.remnants[i + 1] = layer("solarpunk-wind-pole-remnants-shadow", { frame_index = i, direction_count = 1, draw_as_shadow = true })
  graphics.remnants_overlay[i + 1] = layer("solarpunk-wind-pole-remnants", { frame_index = i, direction_count = 1 })
end

return graphics
