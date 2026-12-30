-- A stand-in for Electric Grid 1.33.0, written for our tests from its source: its poles, the technology with the huge one, and the game's own poles that
-- nobody can make any more. Its Transformators and the script that cuts forbidden wires aren't here.
-- https://github.com/0n0w1c/electric-grid
data:extend({{
  type = "technology", name = "eg-tech-1", icon = "__core__/graphics/empty.png", icon_size = 1, prerequisites = {"electric-energy-distribution-1"},
  effects = {}, unit = {count = 200, time = 30, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}},
}})
