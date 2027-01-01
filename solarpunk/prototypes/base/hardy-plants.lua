-- Hardy plants: a research without an end, earned by planting trees and not by science. Each level lets gardens grow at full speed in
-- dirtier air. scripts/hardy-plants.lua counts the trees and raises the level, as the game gives a research without an end no deeds.
--
-- What it costs is shown as so many planted trees: a hidden item with a tree's picture, which nobody ever holds. The game wants a lab for it, so
-- there is one that nobody can have.
local garden = require("prototypes.base.planter-garden")

local name = "solarpunk-hardy-plants"
local token = "solarpunk-planted-tree"
local clean = data.raw["map-settings"]["map-settings"].pollution.min_pollution_to_damage_trees -- the clean air limit: scripts/clean-air.lua

data:extend({
  {
    type = "tool",
    name = token,
    localised_description = {"technology-description.solarpunk-hardy-plants"},
    icon = "__solarpunk__/graphics/icons/sapling.png",
    icon_size = 64,
    hidden = true,
    auto_recycle = false,
    stack_size = 1,
    durability = 1,
  },
  {
    type = "lab",
    name = token .. "-lab",
    localised_name = {"item-name." .. token},
    icon = "__solarpunk__/graphics/icons/sapling.png",
    icon_size = 64,
    hidden = true,
    flags = {"not-on-map", "not-blueprintable", "not-deconstructable"},
    energy_usage = "1W",
    energy_source = {type = "void"},
    inputs = {token},
  },
  {
    type = "technology",
    name = name .. "-1",
    icon = "__solarpunk__/graphics/technology/hardy-plants.png",
    icon_size = 256,
    effects =
    {
      {
        type = "nothing",
        effect_description = {"solarpunk.hardy-plants-effect", string.format("%.0f", clean * garden.hardier)},
        icon = "__solarpunk__/graphics/icons/planter-box.png",
        icon_size = 64,
      },
    },
    prerequisites = {"solarpunk-gardening"},
    unit =
    {
      count_formula = garden.hardy_trees .. " * L",
      time = 1,
      ingredients = {{token, 1}},
    },
    ignore_tech_cost_multiplier = true, -- trees are planted one by one, whatever a map asks for science
    max_level = "infinite",
    upgrade = true,
  },
})
