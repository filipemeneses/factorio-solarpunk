-- Adds a recipe to a vanilla technology's unlocks. Does nothing if another mod removed the
-- technology, so the recipe then simply stays locked.
return function(technology, recipe)
  local tech = data.raw["technology"][technology]
  if not tech then return end
  tech.effects = tech.effects or {}
  table.insert(tech.effects, {type = "unlock-recipe", recipe = recipe})
end
