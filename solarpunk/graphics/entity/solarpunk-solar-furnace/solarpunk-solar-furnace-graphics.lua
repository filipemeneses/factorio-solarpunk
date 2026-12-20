-- Adapted from the packed fa-solar-furnace layers with a separate working fire.
-- Usage in a prototype:  graphics_set = require("__your-mod__/path/to/this-file")
-- (for non-crafting entities use .animation / .working_visualisations from the returned table)

local path = "__solarpunk__/graphics/entity/solarpunk-solar-furnace/"
local loop_frames = 64
local animation_speed = 0.1

local function layer(file, extra)
  extra.priority = extra.priority or "high"
  extra.scale = 0.5
  extra.animation_speed = extra.animation_speed or animation_speed
  return util.sprite_load(path .. file, extra)
end

local graphics = {}

graphics.animation = {
  layers =
  {
    layer("solarpunk-solar-furnace-base", { repeat_count = 64 }),
    layer("solarpunk-solar-furnace-anim", { frame_count = 64 }),
    layer("solarpunk-solar-furnace-shadow", { repeat_count = 64, draw_as_shadow = true })
  }
}

graphics.working_visualisations =
{
  {
    fadeout = true,
    animation = layer("solarpunk-solar-furnace-fire", { frame_count = loop_frames, draw_as_glow = true, blend_mode = "additive" }),
  },
  {
    fadeout = true,
    animation = layer("solarpunk-solar-furnace-glow", { repeat_count = 64, draw_as_glow = true, blend_mode = "additive" }),
  },
  {
    fadeout = true,
    animation = layer("solarpunk-solar-furnace-service", { repeat_count = 64, draw_as_light = true, blend_mode = "additive" }),
  },
}

return graphics
