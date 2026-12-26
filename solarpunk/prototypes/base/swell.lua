-- The waves that rock the sun lily: prototypes/base/sun-lily.lua, scripts/sun-lily.lua. The length and the way come from
-- the first wave in factorio-art's examples/sun-lily/gen_spec.py, in metres: a tile north or south is 1.41 of them, since
-- the camera looks down at 45 degrees.
local swell = {frames = 48, speed = 1 / 6, phases = 12} -- a loop of 4.8 seconds, which can start at 12 places
local LENGTH, HEADING = 5.4, math.rad(35) -- from crest to crest, running east and a bit south

-- The variation for a lily at a position, so that one wave seems to run through all of them.
function swell.variation(position)
  local along = (position.x * math.cos(HEADING) + position.y * 2 ^ 0.5 * math.sin(HEADING)) / LENGTH
  return math.floor(-along * swell.phases + 0.5) % swell.phases + 1
end

return swell
