local THEIRS = {}
for _, name in pairs({"small-electric-pole", "medium-electric-pole", "big-electric-pole", "substation"}) do THEIRS[name] = "eg-" .. name end
for _, technology in pairs(data.raw["technology"]) do
  for _, effect in pairs(technology.effects or {}) do
    if effect.type == "unlock-recipe" then effect.recipe = THEIRS[effect.recipe] or effect.recipe end
  end
end
for name in pairs(THEIRS) do
  local recipe = data.raw["recipe"][name]
  recipe.hidden, recipe.enabled = true, false
end
