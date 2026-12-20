-- Every event that puts a finished entity into the world (players, robots, platforms, other mods'
-- scripts, cloning), and a helper that maps them all to one handler for an event_handler library.
-- Ghosts arrive here too, as "entity-ghost": handlers check the entity's name.
local built = {}

built.event_ids =
{
  defines.events.on_built_entity,
  defines.events.on_robot_built_entity,
  defines.events.on_space_platform_built_entity,
  defines.events.script_raised_built,
  defines.events.script_raised_revive,
  defines.events.on_entity_cloned,
}

-- handler(entity, event) for each built entity; returns an events table to extend.
function built.events(handler)
  local events = {}
  for _, id in pairs(built.event_ids) do
    events[id] = function(event)
      local entity = event.entity or event.destination
      if entity and entity.valid then handler(entity, event) end
    end
  end
  return events
end

return built
