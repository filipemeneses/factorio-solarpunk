-- Written by factorio-art, examples/offshore-wind-turbine/hand_over.py: change that, not this.
local path = "__solarpunk__/graphics/entity/solarpunk-offshore-substation/"

local function layer(sheet, extra)
  extra.priority = "high"
  extra.scale = require(path .. sheet).scale or 0.5
  extra.direction_count = 1
  return util.sprite_load(path .. sheet, extra)
end

return
{
  pictures =
  {
    layers =
    {
      layer("solarpunk-offshore-substation-base", {}),
      layer("solarpunk-offshore-substation-shadow", {draw_as_shadow = true}),
    },
  },
  -- The great insulator carries the copper, the two small ones beside it red and green.
  connection_points = {{wire = {copper = {-1.500, -8.004}, red = {-0.500, -7.078}, green = {-2.500, -7.078}}, shadow = {copper = {6.908, -1.228}, red = {6.809, -1.188}, green = {4.809, -1.188}}}},
  water_reflection =
  {
    pictures = util.sprite_load(path .. "solarpunk-offshore-substation-reflection", {priority = "extra-high", variation_count = 1, scale = 5}),
    rotate = false,
    orientation_to_variation = false,
  },
  -- One work lamp over the ladder: active_picture is what it lights on the platform, light what falls on the water and on whoever stands there.
  -- The game draws both for every pole that stands, even one without a wire or a turbine: each pole is a network of its own (tried in 2.1.28).
  light = {intensity = 0.6, size = 10, color = {1, 0.8, 0.52}, shift = {-1.620, 0.611}},
  active_picture = util.sprite_load(path .. "solarpunk-offshore-substation-light", {draw_as_light = true, scale = 0.5, priority = "high"}),
  -- The sea round its legs, the ladder and the four cables.
  stateless_visualisation =
  {
    animation = util.sprite_load(path .. "solarpunk-offshore-substation-foam", {frame_count = 48, animation_speed = 0.4, scale = 0.5, priority = "high"}),
    render_layer = "object",
  },
  -- Half of it lies under the water, its shadow is baked in.
  remnants = util.sprite_load(path .. "solarpunk-offshore-substation-remnants", {scale = 0.5, direction_count = 1}),
}
