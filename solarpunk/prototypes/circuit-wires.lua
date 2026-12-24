-- Where red and green wires join a building: vanilla's small yellow box, set on our own sprite.
--
-- wires{variation, x, y, lift} for a building that looks the same whichever way it is turned, or
-- wires({...}, {...}, {...}, {...}) for north, east, south and west. The variation is the box's picture in vanilla's
-- sheet, x and y place it in pixels at normal zoom, and lift is how high it sits: its wires' shadows fall that far off. The user placed them all.
-- Machines and mining drills need four, a container one: containers take the first of `wires(...)` alone.

return function(...)
  local spots, definitions = {...}, {}
  for i = 1, 4 do
    local spot = spots[i] or spots[1]
    local variation, x, y, lift = spot[1], spot[2], spot[3], spot[4]
    definitions[i] =
    {
      variation = variation, main_offset = util.by_pixel(x, y),
      shadow_offset = util.by_pixel(x + lift, y + 0.75 * lift), show_shadow = false, -- the box's own falls on the building
    }
  end
  return circuit_connector_definitions.create_vector(universal_connector_template, definitions)
end
