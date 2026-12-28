-- Garden dome: the glasshouse in which the journey tree grows. This is how it works without Space Age. There are no ships to
-- put it on there, so it makes the journey itself, as the seeds of the Moon trees did: a sapling and its lanterns are packed
-- into it, a rocket takes it to orbit in place of a satellite, and the tree comes down on the cargo landing pad.
-- With Space Age it is a building for space platforms: prototypes/compat/garden-dome.lua.
local lights = require("prototypes.base.journey-lights")

local name, TREE = "solarpunk-garden-dome", "solarpunk-journey-tree"
local sounds = data.raw["item"]["low-density-structure"]

data:extend({
  {
    type = "item",
    name = name,
    icon = "__solarpunk__/graphics/icons/garden-dome.png",
    icon_size = 64,
    subgroup = "space-related",
    order = "d[rocket-parts]-f[" .. name .. "]", -- after the satellite
    inventory_move_sound = sounds.inventory_move_sound,
    pick_sound = sounds.pick_sound,
    drop_sound = sounds.drop_sound,
    stack_size = 1,
    weight = 1000 * kg, -- a rocket of its own
    rocket_launch_products = {{type = "item", name = TREE, amount = 1}},
    send_to_orbit_mode = "automated", -- as the satellite
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 30,
    ingredients =
    {
      {type = "item", name = "low-density-structure", amount = 50},
      {type = "item", name = "steel-plate", amount = 100},
      {type = "item", name = "solarpunk-planter-box", amount = 8},
      {type = "item", name = "small-lamp", amount = 20},
      {type = "item", name = "pipe", amount = 20},
      -- For the tree, and gone with it.
      {type = "item", name = "solarpunk-sapling", amount = 1},
      {type = "item", name = lights[1].item, amount = lights.amount},
      -- As many as four satellites bring, so a tree takes five launches. With one satellite a factory that builds every tree
      -- that pays would save 22%, and with these 14%, near the 12% with Space Age.
      {type = "item", name = "space-science-pack", amount = 4000},
    },
    results = {{type = "item", name = name, amount = 1}},
    requester_paste_multiplier = 1,
    overload_multiplier = 1, -- inserters stop at one dome. By themselves they bring for two: 4,000 packs more, that only lie there
  },
  {
    type = "technology",
    name = TREE,
    localised_name = {"entity-name." .. TREE},
    localised_description = {"technology-description." .. TREE},
    icon = "__solarpunk__/graphics/technology/journey-tree.png",
    icon_size = 256,
    effects = {{type = "unlock-recipe", recipe = name}},
    prerequisites = {"space-science-pack", "solarpunk-beeswax-lantern", "lamp"}, -- Gardening comes before the lantern
    unit =
    {
      count = 1000,
      ingredients =
      {
        {"automation-science-pack", 1},
        {"logistic-science-pack", 1},
        {"chemical-science-pack", 1},
        {"production-science-pack", 1},
        {"utility-science-pack", 1},
        {"space-science-pack", 1},
      },
      time = 60,
    },
  },
})
