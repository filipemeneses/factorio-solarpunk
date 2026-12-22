-- The surfaces with pollution of Nauvis's kind. There may be dozens of others, such as space platforms,
-- so ask once in a while and keep the answer.
return function()
  local found = {}
  for _, surface in pairs(game.surfaces) do
    local pollutant = surface.pollutant_type
    if pollutant and pollutant.name == "pollution" then found[#found + 1] = surface.index end
  end
  return found
end
