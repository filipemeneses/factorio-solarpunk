-- Its greenhouse is earned with an offshore pump, and tree seeds come with it. Made here, as late as in the real one.
data:extend({{
  type = "technology", name = "kr-greenhouse", icon = "__base__/graphics/technology/automation-1.png", icon_size = 256,
  research_trigger = {type = "craft-item", item = "offshore-pump"}, prerequisites = {"kr-stone-processing", "steam-power"},
  effects =
  {
    {type = "unlock-recipe", recipe = "kr-greenhouse"}, {type = "unlock-recipe", recipe = "wood"}, {type = "unlock-recipe", recipe = "tree-seed"},
  },
}})
