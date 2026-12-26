-- A stand-in for Krastorio 2 Spaced Out 2.0.19, written for our tests from reading its source, as the one for Krastorio 2 beside
-- it. https://github.com/Polka37/Krastorio2-spaced-out

-- Its greenhouse grows trees from Space Age's seeds.
for name, seeds in pairs({["wood"] = 5, ["kr-wood-with-fertilizer"] = 10}) do
  local recipe = data.raw["recipe"][name]
  table.insert(recipe.ingredients, {type = "item", name = "tree-seed", amount = seeds})
  recipe.results[1].amount, recipe.main_product, recipe.auto_recycle = 10 * seeds, "wood", false
end
