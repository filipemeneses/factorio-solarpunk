-- Every event that puts a finished entity into the world (players, robots, platforms, other mods'
-- scripts, cloning), and one listener for them all, which hands each building to the scripts that want it.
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

-- [entity's name] = the handlers that want it, in the order of the scripts in control.lua: the entity itself, and its ghost.
local by_name, by_ghost = {}, {}

local function add(handlers, names, handler)
  if type(names) == "string" then names = {names} end
  for key, value in pairs(names) do
    local name = type(key) == "string" and key or value
    handlers[name] = handlers[name] or {}
    table.insert(handlers[name], handler)
  end
end

-- handler(entity, event) for each built entity with one of these names: a name, a list of them, or a table with them as
-- keys. `ghosts`, given the same way, are those whose ghosts it wants as well: a ghost's own name is "entity-ghost".
-- Returns an empty table, for the script's other events.
function built.events(names, handler, ghosts)
  add(by_name, names, handler)
  if ghosts then add(by_ghost, ghosts, handler) end
  return {}
end

-- A lot comes through here that nobody wants, so that has to be turned away quickly. When every script had a listener of
-- its own, that took twice as long.
local function hand_out(event)
  local entity = event.entity or event.destination
  if not (entity and entity.valid) then return end
  local name = entity.name
  local handlers = by_name[name]
  if name == "entity-ghost" then handlers = by_ghost[entity.ghost_name] end
  if not handlers then return end
  for _, handler in ipairs(handlers) do
    handler(entity, event)
    if not entity.valid then return end -- replaced or taken away: that is a building of its own
  end
end

-- The event_handler library of the listener, for control.lua.
built.library = {events = {}}
for _, id in pairs(built.event_ids) do built.library.events[id] = hand_out end

-- The game turns away all types of entity that none of the names has (scripts/event-filters.lua). A pasted blueprint raises
-- an event for every ghost, all in one tick, and most of a base is belts, pipes and inserters. There are hundreds of names, and the
-- game goes through a filter one by one, so it gets the types and hand_out looks at the name.
function built.library.wants()
  local filters, seen, wants = {}, {}, {}
  for kind, handlers in pairs({type = by_name, ghost_type = by_ghost}) do
    for name in pairs(handlers) do
      local prototype = prototypes.entity[name]
      local type = prototype and prototype.type
      if type and not seen[kind .. type] then
        seen[kind .. type] = true
        filters[#filters + 1] = {filter = kind, type = type}
      end
    end
  end
  for _, id in pairs(built.event_ids) do wants[id] = filters end
  return wants
end

return built
