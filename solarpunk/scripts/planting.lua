-- What grows in a planter box and how it is doing, both held in the entity's graphics variation:
-- see prototypes/base/plantings.lua. Works on ghosts too.
local plantings = require("prototypes.base.plantings")

local LOOKS = 3 -- green, wilting and dry

local planting = {}

-- The planting's place in the list.
function planting.get(box) return math.floor((box.graphics_variation - 1) / LOOKS) + 1 end

function planting.set(box, index)
  if not plantings[index] then return end
  box.graphics_variation = (index - 1) * LOOKS + (box.graphics_variation - 1) % LOOKS + 1
end

function planting.set_look(box, look)
  box.graphics_variation = (planting.get(box) - 1) * LOOKS + look
end

return planting
