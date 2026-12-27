-- Every hit that one of our buildings takes, and one listener for them all, which hands it to the script that wants it, as
-- scripts/built.lua does for what is built. In an attack many come at once, so each may cost only a few microseconds.
local hurt = {}

local by_name, wanted = {}, {}

-- handler(entity, event) for each hit on an entity with one of these names, a list. harm_only leaves out hits that do no damage: a
-- fire tells of one for every wall in it many times a second.
function hurt.tell(names, handler, harm_only)
  for _, name in pairs(names) do
    by_name[name] = handler
    local filter = {filter = "name", name = name}
    wanted[#wanted + 1] = harm_only and {filter, {filter = "final-damage-amount", comparison = ">", value = 0, mode = "and"}} or filter
  end
end

local id = defines.events.on_entity_damaged
-- The event_handler library of the listener, for control.lua.
hurt.library =
{
  events = {[id] = function(event)
    local entity = event.entity
    if not entity.valid then return end
    local handler = by_name[entity.name]
    if handler then handler(entity, event) end
  end},
  wants = {[id] = wanted},
}

return hurt
