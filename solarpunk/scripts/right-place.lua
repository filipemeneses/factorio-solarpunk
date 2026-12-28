-- Whether a building stands where its surface conditions let a player build it. A script can put anything anywhere, and the
-- game doesn't mind. For the few buildings that must not work in the wrong place.
return function(entity)
  local surface = entity.surface
  for _, condition in pairs(entity.prototype.surface_conditions or {}) do -- none without Space Age
    local value = surface.get_property(condition.property)
    if value < condition.min or value > condition.max then return false end
  end
  return true
end
