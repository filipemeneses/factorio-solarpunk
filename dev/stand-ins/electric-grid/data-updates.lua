local raw = data.raw
local recycling = mods["recycler"] and require("__recycler__.recycling")

local function copy(from, to, supply, reach)
  local pole, item, recipe = table.deepcopy(raw["electric-pole"][from]), table.deepcopy(raw["item"][from]), table.deepcopy(raw["recipe"][from])
  pole.name, pole.minable.result, pole.localised_name = to, to, {"entity-name." .. from}
  pole.supply_area_distance, pole.maximum_wire_distance = supply, reach
  item.name, item.place_result = to, to
  recipe.name, recipe.results[1].name = to, to
  if recipe.main_product then recipe.main_product = to end
  data:extend({pole, item, recipe})
  if recycling then recycling.generate_recycling_recipe(recipe) end
end
copy("small-electric-pole", "eg-small-electric-pole", 3.5, 9)
copy("medium-electric-pole", "eg-medium-electric-pole", 0, 9)
copy("big-electric-pole", "eg-big-electric-pole", 0, 18)
copy("substation", "eg-substation", 9, 18)
copy("big-electric-pole", "eg-huge-electric-pole", 0, 36)
table.insert(raw["technology"]["eg-tech-1"].effects, {type = "unlock-recipe", recipe = "eg-huge-electric-pole"})
