-- Gardening: earned with a planter box's own garden instead of science packs (scripts/gardening.lua).
-- It unlocks garden grass, saplings and the sprinkler. What else grows from there opens step by step: prototypes/steps.lua.
-- The same garden, grown larger, earns the beehive.
local garden = require("prototypes.base.planter-garden")

data:extend({
  {
    type = "technology",
    name = "solarpunk-gardening",
    icon = "__solarpunk__/graphics/technology/gardening.png",
    icon_size = 256,
    prerequisites = {"solarpunk-rainwater-collector"}, -- a planter box's first water comes from there
    effects =
    {
      {type = "unlock-recipe", recipe = "solarpunk-garden-grass"},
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
  {
    type = "technology",
    name = "solarpunk-beehive",
    localised_name = {"entity-name.solarpunk-beehive"},
    localised_description = {"entity-description.solarpunk-beehive"},
    icon = "__solarpunk__/graphics/technology/beehive.png",
    icon_size = 256,
    prerequisites = {"solarpunk-gardening"},
    effects = {{type = "unlock-recipe", recipe = "solarpunk-beehive"}},
    research_trigger =
    {
      type = "scripted",
      icon = "__solarpunk__/graphics/icons/planter-box.png",
      icon_size = 64,
      trigger_description = {"solarpunk.gardening-trigger", tostring(garden.hive_tiles)},
    },
  },
})
