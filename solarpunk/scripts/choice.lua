-- A choice the player makes for a building, and the look the script gives it, held together in the entity's
-- graphics variation: `looks` variations for each choice. So saves and blueprints keep it. Works on ghosts too.
return function(names, looks)
  local choice = {names = names, looks = looks}

  -- The choice's place in the list.
  function choice.get(entity) return math.floor((entity.graphics_variation - 1) / looks) + 1 end

  function choice.get_look(entity) return (entity.graphics_variation - 1) % looks + 1 end

  function choice.set(entity, index)
    if not names[index] then return end
    entity.graphics_variation = (index - 1) * looks + choice.get_look(entity)
  end

  function choice.set_look(entity, look)
    entity.graphics_variation = (choice.get(entity) - 1) * looks + look
  end

  return choice
end
