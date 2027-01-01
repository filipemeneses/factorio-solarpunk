-- Hardy plants: a research without an end. Each level lets gardens grow at full speed in dirtier air: scripts/garden-air.lua.
--
-- It asks for the same packs at the same steps as the game's Mining productivity without Space Age, 100 of each times the level.
local garden = require("prototypes.base.planter-garden")

local NAME = "solarpunk-hardy-plants"
local STEPS = -- what each level asks for on top of the one before; the last goes on for ever
{
  {"automation-science-pack", "logistic-science-pack"},
  {"chemical-science-pack"},
  {"production-science-pack", "utility-science-pack"},
  {"space-science-pack"},
}
local clean = data.raw["map-settings"]["map-settings"].pollution.min_pollution_to_damage_trees -- the clean air limit: scripts/clean-air.lua

local ingredients = {}
for level, packs in ipairs(STEPS) do
  local prerequisites = {level == 1 and "solarpunk-gardening" or NAME .. "-" .. level - 1}
  for _, pack in ipairs(packs) do
    ingredients[#ingredients + 1] = {pack, 1}
    if pack ~= "automation-science-pack" then prerequisites[#prerequisites + 1] = pack end -- Gardening follows that one
  end
  local unit = {time = 30, ingredients = table.deepcopy(ingredients)}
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
