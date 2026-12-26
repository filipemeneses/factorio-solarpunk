-- A technology that takes space science no longer takes the early packs.
local EARLY = {["automation-science-pack"] = true, ["logistic-science-pack"] = true, ["military-science-pack"] = true, ["chemical-science-pack"] = true}
for _, technology in pairs(data.raw["technology"]) do
  local packs = technology.unit and technology.unit.ingredients or {}
  local late = false
  for _, pack in pairs(packs) do late = late or pack[1] == "space-science-pack" end
  for i = #packs, 1, -1 do
    if late and EARLY[packs[i][1]] then table.remove(packs, i) end
  end
end

-- It makes every recycling recipe again, of the recipes as they are by now.
if mods["recycler"] then
  local recycling = require("__recycler__.recycling")
  local recipes = {}
  for _, recipe in pairs(data.raw["recipe"]) do recipes[#recipes + 1] = recipe end
  for _, recipe in ipairs(recipes) do recycling.generate_recycling_recipe(recipe) end
end
