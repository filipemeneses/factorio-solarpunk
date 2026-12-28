-- A choice the player makes for a building, and the look the script gives it, held together in the entity's
-- graphics variation: `looks` variations for each choice. So saves and blueprints keep it. Works on ghosts too.
-- What also grows has all of these once more for each stage, one stage after the other. A new choice or look keeps the stage.
return function(names, looks)
  local choice = {names = names, looks = looks}

  -- The choice's place in the list.
  function choice.get(entity) return math.floor((entity.graphics_variation - 1) / looks) % #names + 1 end

  function choice.get_look(entity) return (entity.graphics_variation - 1) % looks + 1 end

  function choice.set(entity, index)
    if not names[index] then return end
    entity.graphics_variation = entity.graphics_variation + (index - choice.get(entity)) * looks
  end

  function choice.set_look(entity, look)
    entity.graphics_variation = entity.graphics_variation + look - choice.get_look(entity)
  end

  local STAGE = #names * looks
  function choice.get_stage(entity) return math.floor((entity.graphics_variation - 1) / STAGE) + 1 end

  function choice.set_stage(entity, stage)
    entity.graphics_variation = entity.graphics_variation + (stage - choice.get_stage(entity)) * STAGE
  end

  return choice
end
