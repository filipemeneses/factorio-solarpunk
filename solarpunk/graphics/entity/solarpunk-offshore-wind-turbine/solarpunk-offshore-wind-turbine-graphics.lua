-- Written by factorio-art, examples/offshore-wind-turbine/hand_over.py: change that, not this.
-- 60 pictures are a third of a turn, as its three blades are alike: two seconds, or six for a whole turn.
local path = "__solarpunk__/graphics/entity/solarpunk-offshore-wind-turbine/"

local function layer(sheet, extra)
  extra.priority = "high"
  extra.scale = require(path .. sheet).scale or 0.5
  extra.allow_forced_downscale = extra.frame_count ~= nil -- as vanilla's big animations: weak GPUs may halve them
  extra.animation_speed = 0.5
  return util.sprite_load(path .. sheet, extra)
end

return
{
  animation =
  {
    layers =
    {
      layer("solarpunk-offshore-wind-turbine-base", {repeat_count = 60}),
      layer("solarpunk-offshore-wind-turbine-anim", {frame_count = 60}),
      layer("solarpunk-offshore-wind-turbine-shadow", {repeat_count = 60, draw_as_shadow = true}),
      layer("solarpunk-offshore-wind-turbine-anim-shadow", {frame_count = 60, draw_as_shadow = true}),
    },
  },
  -- The sea round the pile: it climbs the steel and slides back.
  stateless_visualisation =
  {
    animation = util.sprite_load(path .. "solarpunk-offshore-wind-turbine-foam", {frame_count = 48, animation_speed = 0.4, scale = 0.5, priority = "high"}),
    render_layer = "object",
  },
}
