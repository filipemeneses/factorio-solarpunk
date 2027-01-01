-- The same square for the hive, the preview in the hand and the flowers on the ground.
local SIDE = 13             -- tiles from a hive's middle that its bees reach: 12 from its walls
local NECTAR =              -- by tile
{
  ["solarpunk-flower-meadow"] = 1, ["solarpunk-cottage-garden"] = 2,
  ["solarpunk-flower-garden"] = 3, ["solarpunk-flower-carpet"] = 4,
}
local SWARM_NECTAR = 25
local BLOSSOM = 27          -- of an orchard tree in blossom: nine tiles of flower garden, so one is enough for a swarm and 30 for a full hive
return {side = SIDE, nectar = NECTAR, blossom = BLOSSOM, threshold = SWARM_NECTAR}
