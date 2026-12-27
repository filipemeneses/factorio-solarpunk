-- The green bridge in numbers, in tiles, for the prototype, for scripts/green-bridge.lua and for the deer that crosses it (scripts/roe-deer.lua).
local shape =
{
  LONG = 14, WIDE = 6, -- its ground
  RAMP = 3, -- of its length at each end, solid
  HEIGHT = 2.2, -- of the meadow over the rails, as it shows on screen
}

-- How high the ground of the bridge shows on screen, so far from its middle along it, and which way it slopes there: 1 on a ramp, 0 on the flat.
function shape.ground(along)
  local down = (math.abs(along) - (shape.LONG / 2 - shape.RAMP)) / shape.RAMP -- 0 at the top of the ramp, 1 at its foot
  if down <= 0 then return shape.HEIGHT, 0 end
  if down >= 1 then return 0, 0 end
  return shape.HEIGHT * (1 - down * down * (3 - 2 * down)), 1
end

return shape
