-- Hardy plants: a research without an end. Each level lets gardens grow at full speed in dirtier air: scripts/garden-air.lua.
--
-- Level L takes 100 × L of each pack. Without Space Age the kinds come at the same steps as in the game's Mining productivity. With it,
-- it needs the science of Gleba (the user): level 3 takes what the game asks of whoever has just been there, as for carbon fiber, and the
-- endless part what it asks for asteroid productivity.
local garden = require("prototypes.base.planter-garden")

local NAME = "solarpunk-hardy-plants"
local PACKS = {"automation", "logistic", "chemical", "production", "utility", "space", "agricultural"} -- as the game lists them
local STEPS = {{"automation", "logistic"}, {"chemical"}, {"production", "utility"}, {"space"}} -- new with each level; the last goes on for ever
if mods["space-age"] then STEPS[3], STEPS[4] = {"space", "agricultural"}, STEPS[3] end
local clean = data.raw["map-settings"]["map-settings"].pollution.min_pollution_to_damage_trees -- the clean air limit: scripts/clean-air.lua

local taken = {}
for level, new in ipairs(STEPS) do
  local prerequisites, ingredients = {level == 1 and "solarpunk-gardening" or NAME .. "-" .. level - 1}, {}
  for _, pack in ipairs(new) do
    taken[pack] = true
    if pack ~= "automation" then prerequisites[#prerequisites + 1] = pack .. "-science-pack" end -- Gardening follows that one
  end
  for _, pack in ipairs(PACKS) do if taken[pack] then ingredients[#ingredients + 1] = {pack .. "-science-pack", 1} end end
  local unit = {time = 30, ingredients = ingredients}
  if level < #STEPS then unit.count = garden.hardy_packs * level else unit.count_formula = garden.hardy_packs .. " * L" end
  data:extend({
    {
      type = "technology",
      name = NAME .. "-" .. level,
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
      prerequisites = prerequisites,
      unit = unit,
      max_level = level == #STEPS and "infinite" or nil,
      upgrade = true,
    },
  })
end
