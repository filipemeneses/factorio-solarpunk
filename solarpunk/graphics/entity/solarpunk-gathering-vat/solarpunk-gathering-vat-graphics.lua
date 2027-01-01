-- The gathering vat's sprites (the art kit's examples/solarpunk/gathering-vat) and how they play together.
--
-- Two loops with a pace of their own, both as fast as the machine. The drum goes on by one of its twelve staves in 192 ticks: ore swells in the living skin, the comb
-- takes it off, it rolls down the gutter and drops into the tray. The breaker bites three slabs in 60 ticks. At rest the drum stands where it stopped, and without the
-- breaker's loop the base shows an empty chute and still rolls.
--
-- The skin gives light of its own, and so does the bioflux in its jar: only in the dark does one see it. A fifth of it stays at rest, for it is alive.

local path = "__solarpunk__/graphics/entity/solarpunk-gathering-vat/solarpunk-gathering-vat-"

-- Pictures, and the speed of the loop. At crafting speed 1 the game takes half of `animation_speed` a tick (measured): 3 ticks for a picture of the drum, 2 for one of
-- the breaker.
local DRUM, BREAKER = {64, 2 / 3}, {30, 1}

local function sheet(file, loop, extra)
  extra = extra or {}
  extra.priority = "high"
  extra.scale = extra.scale or 0.5
  if loop then
    extra.frame_count, extra.animation_speed = loop[1], loop[2]
    extra.allow_forced_downscale = true -- as vanilla's big animations: weak GPUs may halve them
  end
  return util.sprite_load(path .. file, extra)
end

local function still(file, extra)
  extra = extra or {}
  extra.repeat_count, extra.animation_speed = DRUM[1], DRUM[2]
  return sheet(file, nil, extra)
end

-- At rest REST of the light, at work the other part on top of it.
local REST = 0.2
local function light(file, loop, strength)
  return sheet(file, loop, {scale = 1, draw_as_light = true, blend_mode = "additive", tint = {strength, strength, strength, strength}})
end

return
{
  graphics_set =
  {
    animation = {layers = {still("shadow", {draw_as_shadow = true}), still("base"), sheet("drum", DRUM)}},
    working_visualisations =
    {
      {name = "breaker", fadeout = true, animation = sheet("breaker", BREAKER)},
      {name = "drum-glows", fadeout = true, animation = light("drum-light", DRUM, 1 - REST)},
      {name = "jar-glows", fadeout = true, animation = light("jar-light", nil, 1 - REST)},
      {name = "drum-rests", always_draw = true, animation = light("drum-light", DRUM, REST)},
      {name = "jar-rests", always_draw = true, animation = light("jar-light", nil, REST)},
    },
    water_reflection = -- from the mod's art/reflection.py
    {
      pictures = {filename = path .. "reflection.png", priority = "extra-high", width = 40, height = 48, shift = {0.000, 2.969}, variation_count = 1, scale = 5},
      rotate = false,
      orientation_to_variation = false,
    },
  },
  remnants = sheet("remnants", nil, {direction_count = 1}),
}
