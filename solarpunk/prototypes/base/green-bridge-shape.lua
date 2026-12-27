-- The green bridge in numbers, in tiles, for the prototype, for scripts/green-bridge.lua and for the deer that crosses it (scripts/roe-deer.lua).
local shape =
{
  LONG = 14, WIDE = 6, -- its ground
  RAMP = 3, -- of its length at each end, solid
  HEIGHT = 2.6, -- of the meadow over the rails, as it shows on screen
  STEEP = 3.3, -- so far from the middle the slope begins to tell in how someone walks
}

-- How high the ground of the bridge shows on screen, so far from its middle along it, and whether it slopes there: 1 on a ramp, 0 on the top.
-- One curve from foot to foot, the same as crest() in factorio-art, examples/green-bridge/shape.py, which the pictures are made after.
function shape.ground(along)
  local far = math.abs(along) / (shape.LONG / 2)
  if far >= 1 then return 0, 0 end
  local down = far ^ 2.09
  return shape.HEIGHT * (1 - down * down * (3 - 2 * down)), math.abs(along) > shape.STEEP and 1 or 0
end

-- The trail over it: how far to the side of the middle, south (west for a bridge that lies north to south), the ground is trodden bare, so far along to the east (south).
-- The same line as trail() there, without its smallest bends.
function shape.trail(along)
  along = math.max(-shape.LONG / 2, math.min(shape.LONG / 2, along))
  local west, east = math.max(0, math.min(1, (-along - 3.6) / 2.8)), math.max(0, math.min(1, (along - 3.2) / 3))
  return 0.42 * math.sin(along * 0.52 + 0.5) + 0.55 * west * west * (3 - 2 * west) - 0.15 * east * east * (3 - 2 * east)
end

return shape
