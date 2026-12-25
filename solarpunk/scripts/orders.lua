-- What robots have been told to do with a building: take it away, or upgrade it. A script that puts another prototype in a
-- building's place reads this from the old one and gives it to the new, as the game forgets it with the old.
local orders = {}

-- Nil if nothing was ordered.
function orders.of(entity)
  if entity.to_be_deconstructed() then return {deconstruct = true} end
  if not entity.to_be_upgraded() then return end
  local target, quality = entity.get_upgrade_target()
  -- `name` nil: the same building, so for the new one its own name.
  return {name = target.name ~= entity.name and target.name or nil, quality = quality.name}
end

function orders.give(entity, given)
  if not given then return end
  if given.deconstruct then entity.order_deconstruction(entity.force)
  else entity.order_upgrade{target = {name = given.name or entity.name, quality = given.quality}, force = entity.force} end
end

return orders
