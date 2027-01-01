-- Hardy plants: a research without an end, prototypes/base/hardy-plants.lua. Each level lets all that players grow do so at full speed in
-- dirtier air, scripts/garden-air.lua, which reads storage.hardy: the levels done, 0 for none.
--
-- Gardens belong to nobody, so the best level of all teams holds for everyone.
local NAME = "solarpunk-hardy-plants-"

local function measure()
  local best = 0
  for _, force in pairs(game.forces) do
    local done, step = 0, 1
    local technology = force.technologies[NAME .. step]
    while technology do
      -- The last one goes on for ever: it is never researched, and its level is the one that is worked on.
      done = done + (technology.researched and 1 or math.max(0, technology.level - technology.prototype.level))
      step = step + 1
      technology = force.technologies[NAME .. step]
    end
    best = math.max(best, done)
  end
  storage.hardy = best
end

local function changed(event)
  if event.research.name:find(NAME, 1, true) == 1 then measure() end
end

return
{
  events =
  {
    [defines.events.on_research_finished] = changed,
    [defines.events.on_research_reversed] = changed,
    [defines.events.on_force_reset] = measure,
    [defines.events.on_forces_merged] = measure,
  },
  on_init = measure,
  on_configuration_changed = measure,
}
