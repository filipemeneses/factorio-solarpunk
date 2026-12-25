-- The names of the game's own fires and other mods', by what they do: biters' acid puddles are of the type "fire" too.
local names

return function()
  if names then return names end
  names = {}
  for name, prototype in pairs(prototypes.get_entity_filtered{{filter = "type", type = "fire"}}) do
    local damage = prototype.damage_per_tick
    if damage and damage.type == "fire" then names[#names + 1] = name end
  end
  if prototypes.entity["fire-sticker"] then names[#names + 1] = "fire-sticker" end
  return names
end
