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

-- The event being handled and what its entity is called. Every feature gets every event, and asking the game for the name
-- again for each of them was most of the cost of building anything at all.
local current, name

-- handler(entity, event) for each built entity with one of these names: a name, a list of them, or a table with them as
-- keys. Returns an events table to extend.
function built.events(names, handler)
  local wanted = {}
  if type(names) == "string" then names = {names} end
  for key, value in pairs(names) do wanted[type(key) == "string" and key or value] = true end
  local function handle(event)
    if event ~= current then
      local entity = event.entity or event.destination
      current, name = event, entity and entity.valid and entity.name
    end
    if not wanted[name] then return end
    current = nil -- the handler may replace the entity, or build others
    handler(event.entity or event.destination, event)
  end
  local events = {}
  for _, id in pairs(built.event_ids) do events[id] = handle end
  return events
end

return built
