-- The solar furnace's sprites (art/import_kiln.py): the still tank with its firebox, the lens that follows the sun over it, and what glows while it works.
-- The fire is simulated by factorio-art and measured against vanilla's stone and steel furnaces: 48 frames, one a tick at crafting speed 1, as theirs. It lights the door and the ground before it.

local path = "__solarpunk__/graphics/entity/solarpunk-solar-furnace/"

-- The sheets of the lens hold one way of its swing, 33 frames; from the middle to one end, to the other and back.
local swing = {}
for i = 0, 63 do swing[i + 1] = 33 - math.abs((i + 16) % 64 - 32) end

local function layer(file, extra)
  extra.priority = extra.priority or "high"
  extra.scale = 0.5
  extra.allow_forced_downscale = (extra.frame_count or 1) > 1 -- as vanilla's big animations: weak GPUs may halve them
  extra.animation_speed = extra.animation_speed or 0.1
  return util.sprite_load(path .. "solarpunk-solar-furnace-" .. file, extra)
end

return
{
  animation =
  {
    layers =
    {
      layer("base", {repeat_count = 64}),
      layer("anim", {frame_count = 33, frame_sequence = swing}),
      layer("shadow", {repeat_count = 64, draw_as_shadow = true}),
    }
  },
  working_visualisations =
  {
    -- the fire in the mouth and its light: glow, so that they show by day as well
    {
      fadeout = true,
      animation =
      {
        layers =
        {
          layer("fire", {frame_count = 48, animation_speed = 1, draw_as_glow = true, blend_mode = "additive"}),
          layer("light", {repeat_count = 48, animation_speed = 1, draw_as_glow = true, blend_mode = "additive"}),
        }
      },
    },
    -- the melt in the crucible, glowing up through the glass: steady, as all the sunlight is
    {
      fadeout = true,
      animation = layer("melt", {draw_as_glow = true, blend_mode = "additive"}),
    },
    -- the sunlight gathering from the lens to the crucible: turns with the lens and never flickers
    {
      fadeout = true,
      animation = layer("sun", {frame_count = 33, frame_sequence = swing, draw_as_glow = true, blend_mode = "additive"}),
    },
  },
  -- Space Age, on Aquilo: drawn over it while it is frozen (snow, frost and icicles); its animation
  -- goes back to the first frame, the one the patch was rendered from.
  frozen_patch = layer("frozen", {}),
  reset_animation_when_frozen = true,
  -- What it leaves when it is destroyed.
  remnants = layer("remnants", {direction_count = 1}),
}
