-- Every event that puts a finished entity into the world (players, robots, platforms, other mods'
-- scripts, cloning), and one listener for them all, which hands each building to the scripts that want it.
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

-- by_name[entity's name] = the handlers that want it, in the order of the scripts in control.lua.
local by_name = {}

-- handler(entity, event) for each built entity with one of these names: a name, a list of them, or a table with them as
-- keys. Returns an empty table, for the script's other events.
function built.events(names, handler)
  if type(names) == "string" then names = {names} end
  for key, value in pairs(names) do
    local name = type(key) == "string" and key or value
    by_name[name] = by_name[name] or {}
    table.insert(by_name[name], handler)
  end
  return {}
end

-- Anything at all that is built comes through here, so a belt of the game has to be turned away quickly. When every script
-- had a listener of its own, that took twice as long.
local function hand_out(event)
  local entity = event.entity or event.destination
  local handlers = entity and entity.valid and by_name[entity.name]
  if not handlers then return end
  for _, handler in ipairs(handlers) do
    handler(entity, event)
    if not entity.valid then return end -- replaced or taken away: that is a building of its own
  end
end

-- The event_handler library of the listener, for control.lua.
built.library = {events = {}}
for _, id in pairs(built.event_ids) do built.library.events[id] = hand_out end

return built
