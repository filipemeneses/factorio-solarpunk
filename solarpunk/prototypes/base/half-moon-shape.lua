-- What the half-moon's prototype and its script (scripts/half-moon.lua) both need to know.
local WAYS = {}
for _, way in pairs({"north", "east", "south", "west"}) do WAYS[defines.direction[way]] = way end

return
{
  REACH = 5.5, -- tiles from its middle: 88 of them
  MINUTES = 15, -- until all of them are green
  GROWTH = 3, -- pictures of what grows on the bank
  WAYS = WAYS,
  -- Facing north, its back is to the north and it opens to the south.
  BACK = {north = {x = 0, y = -1}, east = {x = 1, y = 0}, south = {x = 0, y = 1}, west = {x = -1, y = 0}},
}
