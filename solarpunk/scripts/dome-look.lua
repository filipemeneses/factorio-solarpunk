-- What is seen in a garden dome, for its prototype and its script: the names of the sprites, and where they are drawn.
local NAME = "solarpunk-garden-dome-"

return
{
  stages = 5, -- of the tree while it grows. The last one is the finished tree, until it is taken out
  sapling = NAME .. "sapling",
  growing = function(stage) return NAME .. "growing-" .. stage end,
  appears = function(stage) return NAME .. "growing-" .. stage .. "-appears" end, -- an effect: that tree, as it comes into view
  light = function(planet) return NAME .. "light-" .. planet end, -- a string of one planet's lights
  tree_layer = "higher-object-under",
  light_layer = "higher-object-above",
  glass_layer = "above-inserters",
}
