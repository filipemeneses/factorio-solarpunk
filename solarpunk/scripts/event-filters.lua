-- Everything that dies, is mined or is marked for removal raises an event, and nearly all of it is no business of this mod:
-- a drag of the deconstruction planner over a forest marks thousands of trees in one tick. The game can turn those away
-- itself, at next to no cost.
--
-- The mod has one filter for each event, however many scripts listen. So a script says what it waits for, next to its events:
--   wants = {[an event's id] = {a filter of the game, another, ...}}, or a function that returns that
-- Any one of them is enough. A list of filters in place of one counts as one: all in it have to hold, and the second and later ones say
-- mode = "and".
-- The filter is only set if every script that listens to the event says so. If one doesn't, all of them hear of everything,
-- so a script that forgets costs time and breaks nothing.
return function(libraries)
  local function set()
    local wanted = {} -- [event] = its filters, or false
    for _, lib in pairs(libraries) do
      local all_wants = type(lib.wants) == "function" and lib.wants() or lib.wants or {}
      for event in pairs(lib.events or {}) do
        local wants = all_wants[event]
        if not wants then
          wanted[event] = false
        elseif wanted[event] ~= false then
          local all = wanted[event] or {}
          for _, filter in pairs(wants) do
            local first = filter[1] or filter
            all[first.filter .. " " .. (first.name or first.type)] = filter
          end
          wanted[event] = all
        end
      end
    end
    for event, filters in pairs(wanted) do
      if filters then
        local list = {}
        for _, filter in pairs(filters) do
          for _, one in ipairs(filter[1] and filter or {filter}) do list[#list + 1] = one end
        end
        script.set_event_filter(event, list)
      end
    end
  end
  return {on_init = set, on_load = set}
end
