-- How fast the player's gardens grow in the air of a place, from 1 to 0: planter boxes, garden tiles, garden ponds and
-- the vines on timber canopies. At full speed in clean air (scripts/clean-air.lua). In air twice as dirty half as fast,
-- three times as dirty a third as fast, and so on, until they stop at WORST times: at 1,200, where grass is all worn to
-- soil too (scripts/land-health.lua). So a garden in a factory grows as well, only slower. Bees, butterflies, wild trees
-- and worn land go by clean air alone. Also gives the pollution itself, for whoever wants to tell it.
local clean_air_limit = require("scripts.clean-air")

local WORST = 20

return function(surface, position)
  local pollution, clean = surface.get_pollution(position), clean_air_limit()
  if pollution <= clean then return 1, pollution end
  if pollution >= clean * WORST then return 0, pollution end
  return clean / pollution, pollution
end
