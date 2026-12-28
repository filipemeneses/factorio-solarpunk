-- Gardening is earned by growing garden tiles round planter boxes (scripts/planter-box.lua counts them here).
-- storage.gardening: tiles grown, by force, until the force has the technology.
local GOAL = require("prototypes.base.planter-garden").unlock_tiles
local TECHNOLOGY, GRASS = "solarpunk-gardening", "solarpunk-garden-grass"

local lib = {}

-- Gives the force what its tiles have earned, or waits for the technology that comes first.
local function award(technology, count)
  if count >= GOAL then technology.force.script_trigger_research(TECHNOLOGY) else technology.saved_progress = count / GOAL end
end

-- A planter box of this force grew a tile.
function lib.grew(force)
  local technology = force.technologies[TECHNOLOGY]
  if not technology or technology.researched then return end
  local count = math.min((storage.gardening[force.index] or 0) + 1, GOAL)
  storage.gardening[force.index] = count
  award(technology, count)
end

function lib.on_init() storage.gardening = {} end

function lib.on_configuration_changed()
  local first = not storage.gardening
  storage.gardening = storage.gardening or {}
  for _, force in pairs(game.forces) do
    local technology = force.technologies[TECHNOLOGY]
    if technology then
      if first and not technology.researched then -- up to 0.0.25 everybody could craft garden grass: those who did go on doing so
        local made = 0
        for _, surface in pairs(game.surfaces) do made = made + force.get_item_production_statistics(surface).get_input_count(GRASS) end
        if made > 0 then technology.researched = true end
      end
      if technology.researched then storage.gardening[force.index] = nil end -- until 0.21.2 the count went on, for the beehive and the grove
    end
  end
end

lib.events =
{
  [defines.events.on_forces_merged] = function(event) storage.gardening[event.source_index] = nil end,
  [defines.events.on_research_finished] = function(event)
    local force = event.research.force
    local technology, count = force.technologies[TECHNOLOGY], storage.gardening and storage.gardening[force.index]
    if not (technology and count) then return end
    if technology.researched then storage.gardening[force.index] = nil
    else award(technology, count) end -- it may have been what the tiles were waiting for
  end,
}

return lib
