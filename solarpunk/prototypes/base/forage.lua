-- The same square for the hive, the preview in the hand and the flowers on the ground.
local SIDE = 13             -- tiles from a hive's middle that its bees reach: 12 from its walls
local NECTAR =              -- by tile
{
  ["solarpunk-flower-meadow"] = 1, ["solarpunk-cottage-garden"] = 2,
  ["solarpunk-flower-garden"] = 3, ["solarpunk-flower-carpet"] = 4,
}
local SWARM_NECTAR = 25
return {side = SIDE, nectar = NECTAR, threshold = SWARM_NECTAR}
