-- Adapted from the packed fa-solar-kiln layers with a separate working fire (art/make_furnace_fire.py).
-- Usage in a prototype:  graphics_set = require("__your-mod__/path/to/this-file")
-- (for non-crafting entities use .animation / .working_visualisations from the returned table)

local path = "__solarpunk__/graphics/entity/solarpunk-solar-kiln/"
local loop_frames = 64
local animation_speed = 0.1

local function layer(file, extra)
  extra.priority = extra.priority or "high"
  extra.scale = require(path .. file).scale or 0.5 -- sheets shrunk by art/shrink_sheets.py say so
  extra.allow_forced_downscale = (extra.frame_count or 1) > 1 -- as vanilla's big animations: weak GPUs may halve them
  extra.animation_speed = extra.animation_speed or animation_speed
  return util.sprite_load(path .. file, extra)
end

local graphics = {}

graphics.animation = {
  layers =
  {
    layer("solarpunk-solar-kiln-base", { repeat_count = 64 }),
    layer("solarpunk-solar-kiln-anim", { frame_count = 64 }),
    layer("solarpunk-solar-kiln-shadow", { repeat_count = 64, draw_as_shadow = true })
  }
}

graphics.working_visualisations =
{
  {
    fadeout = true,
    animation = layer("solarpunk-solar-kiln-fire", { frame_count = loop_frames, draw_as_glow = true, blend_mode = "additive" }),
  },
  {
    fadeout = true,
    animation = layer("solarpunk-solar-kiln-glow", { repeat_count = 64, draw_as_glow = true, blend_mode = "additive" }),
  },
  -- the sunlight gathering from the lens to the crucible: turns with the lens and never flickers
  {
    fadeout = true,
    animation = layer("solarpunk-solar-kiln-sun", { frame_count = 64, draw_as_glow = true, blend_mode = "additive" }),
  },
  {
    fadeout = true,
    animation = layer("solarpunk-solar-kiln-service", { repeat_count = 64, draw_as_light = true, blend_mode = "additive" }),
  },
}

-- Space Age, on Aquilo: drawn over it while it is frozen (snow, frost and icicles); its animation
-- goes back to the first frame, the one the patch was rendered from.
graphics.frozen_patch = layer("solarpunk-solar-kiln-frozen", { })
graphics.reset_animation_when_frozen = true

return graphics
