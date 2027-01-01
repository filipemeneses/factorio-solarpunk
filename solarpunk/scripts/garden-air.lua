-- How fast the player's gardens grow in the air of a place, from 1 to 0: planter boxes, garden tiles, garden ponds and
-- the vines on timber canopies. At full speed in clean air (scripts/clean-air.lua). In air twice as dirty half as fast,
-- three times as dirty a third as fast, and so on, until they stop at WORST times: at 1,200, where grass is all worn to
-- soil too (scripts/land-health.lua). So a garden in a factory grows as well, only slower. Bees, butterflies, wild trees
-- and worn land go by clean air alone. Also gives the pollution itself, for whoever wants to tell it.
--
-- Each level of Hardy plants (scripts/hardy-plants.lua) lifts the whole rule by half of the clean air limit. It doesn't lift what counts as
-- clean air: whoever needs that takes the third answer, or planter boxes would clean the air of a whole factory. `wild` leaves the research out.
local clean_air_limit = require("scripts.clean-air")
local garden = require("prototypes.base.planter-garden")

local WORST = 20

return function(surface, position, wild)
  local pollution, limit = surface.get_pollution(position), clean_air_limit()
  local clean, hardy = pollution <= limit, storage.hardy
  if hardy and not wild then limit = limit * (1 + garden.hardier * hardy.level) end
  if pollution <= limit then return 1, pollution, clean end
  if pollution >= limit * WORST then return 0, pollution, clean end
  return limit / pollution, pollution, clean
end
