-- The Gardening technology, earned by growing garden tiles round planter boxes (scripts/planter-box.lua
-- counts them here). storage.gardening: tiles grown, by force, until the force has it.
local TILES = require("prototypes.base.planter-garden").unlock_tiles
local TECHNOLOGY, GRASS = "solarpunk-gardening", "solarpunk-garden-grass"

local lib = {}

-- A planter box of this force grew a tile.
function lib.grew(force)
  local technology = force.technologies[TECHNOLOGY]
  if not technology or technology.researched then return end
  local count = (storage.gardening[force.index] or 0) + 1
  if count < TILES then
    storage.gardening[force.index] = count
    technology.saved_progress = count / TILES
  else
    storage.gardening[force.index] = nil
    force.script_trigger_research(TECHNOLOGY)
  end
end

function lib.on_init() storage.gardening = {} end

-- Up to 0.0.25 everybody could craft garden grass. Those who did go on doing so.
function lib.on_configuration_changed()
  if storage.gardening then return end
  storage.gardening = {}
  for _, force in pairs(game.forces) do
    local technology, made = force.technologies[TECHNOLOGY], 0
    for _, surface in pairs(game.surfaces) do
      made = made + force.get_item_production_statistics(surface).get_input_count(GRASS)
    end
    if technology and made > 0 then technology.researched = true end
  end
end

lib.events = {
  [defines.events.on_forces_merged] = function(event) storage.gardening[event.source_index] = nil end,
}

return lib
