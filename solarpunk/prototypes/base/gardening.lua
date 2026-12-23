-- Gardening: earned with a planter box's own garden instead of science packs (scripts/gardening.lua).
-- It unlocks garden grass, what is made of it by hand, and the sprinkler.
local garden = require("prototypes.base.planter-garden")

data:extend({
  {
    type = "technology",
    name = "solarpunk-gardening",
    icon = "__solarpunk__/graphics/technology/gardening.png",
    icon_size = 256,
    prerequisites = {"steam-power"}, -- a planter box's first water comes from the rainwater collector
    effects =
    {
      {type = "unlock-recipe", recipe = "solarpunk-garden-grass"},
      {type = "unlock-recipe", recipe = "solarpunk-flagstone-lawn"},
      {type = "unlock-recipe", recipe = "solarpunk-stone-brick-path"},
      {type = "unlock-recipe", recipe = "solarpunk-seed-bomb"},
      {type = "unlock-recipe", recipe = "solarpunk-sapling"},
      {type = "unlock-recipe", recipe = "solarpunk-sprinkler"},
    },
    research_trigger =
    {
      type = "scripted",
      icon = "__solarpunk__/graphics/icons/planter-box.png",
      icon_size = 64,
      trigger_description = {"solarpunk.gardening-trigger", tostring(garden.unlock_tiles)},
    },
  },
})
