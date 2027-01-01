-- What the culture tank and its culture do, for the prototypes and the script.
return
{
  NAME = "solarpunk-culture-tank",
  BLOCK = "solarpunk-culture-tank-block", -- what stands in its way for a moment, where it may not go
  CULTURE = "solarpunk-mine-culture",
  BESIDE = 2, -- tiles round the ore that count as its patch: the ground that is lit, which the tank must at least touch
  REACH = 4, -- so that is how far its middle may be from the middle of an ore
  TILE = 4, -- seconds in which the culture creeps a tile further, by quality sooner: five tiles to a nutrient
  WEBS = {young = "solarpunk-mine-culture-young", old = "solarpunk-mine-culture-old"}, -- what one sees of it
  SPEED = 0.4, -- how much faster drills dig on ground it covers, and by quality as much more as the game gives to modules
  BETTER = 0.3, -- for each level of quality: 40, 52, 64, 76 and, two levels up, 100%
  LEAST = 10000, -- ore that a patch must have had for the culture to get better by it. Crumbs don't count
}
