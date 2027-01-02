-- What Space Age adds to the orchard (prototypes/base/orchard.lua): fruit as food for the machines that run on nutrients, and fruit that spoils.
--
-- One nutrient from a fruit, and no more: a machine that feeds a single tank makes as many as it eats. With two or three from a fruit some always lie waiting and rot
-- (tried in the game, see research/how-it-works.md).

local tree, fruit = "solarpunk-orchard-tree", "solarpunk-fruit"

data:extend({
  {
    type = "recipe",
    name = "solarpunk-nutrients-from-fruit",
    icons =
    {
      {icon = "__solarpunk__/graphics/icons/orchard-fruit.png", icon_size = 64, scale = 0.31, shift = {-6, -6}},
      {icon = "__space-age__/graphics/icons/nutrients.png", icon_size = 64, scale = 0.36, shift = {4.5, 4.5}},
    },
    categories = {"organic", "crafting"}, -- as the game's own from biter eggs
    enabled = false,
    allow_productivity = true,
    allow_quality = false,
    auto_recycle = false,
    energy_required = 1,
    ingredients = {{type = "item", name = fruit, amount = 1}},
    results = {{type = "item", name = "nutrients", amount = 1, always_fresh = true}}, -- however old the fruit
    main_product = "",
    crafting_machine_tint = table.deepcopy(data.raw["recipe"]["nutrients-from-biter-egg"].crafting_machine_tint),
  },
})

-- Picked fruit keeps twice as long as bioflux, the longest that anything from Gleba keeps. What hangs on a tree doesn't age (scripts/orchard.lua).
data.raw["capsule"][fruit].spoil_ticks = 4 * 60 * 60 * 60
data.raw["capsule"][fruit].spoil_result = "spoilage"

-- It lives where the bees do, on Nauvis alone.
data.raw["assembling-machine"][tree].surface_conditions = {{property = "pressure", min = 1000, max = 1000}}
