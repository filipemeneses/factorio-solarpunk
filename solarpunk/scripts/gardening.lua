-- The technologies earned by growing garden tiles round planter boxes (scripts/planter-box.lua counts them here):
-- Gardening, and after it the beehive and the Daisugi grove. storage.gardening: tiles grown, by force, until the force has them all.
local garden = require("prototypes.base.planter-garden")
local TECHNOLOGY, GRASS = "solarpunk-gardening", "solarpunk-garden-grass"
local GOALS = {} -- in their order
for _, goal in ipairs({
  {TECHNOLOGY, garden.unlock_tiles}, {"solarpunk-beehive", garden.hive_tiles}, {"solarpunk-daisugi-grove", garden.grove_tiles},
}) do
  local technology = prototypes.technology[goal[1]]
  local trigger = technology and technology.research_trigger
  if trigger and trigger.type == "scripted" then GOALS[#GOALS + 1] = goal end -- with Krastorio 2 the grove is earned another way
end
local LAST = GOALS[#GOALS]

local lib = {}

-- Gives the force what its tiles have earned. A technology whose prerequisite is missing waits for it.
local function award(force, count)
  for _, goal in ipairs(GOALS) do
    local technology = force.technologies[goal[1]]
    if technology and not technology.researched then
      if count >= goal[2] then force.script_trigger_research(goal[1]) else technology.saved_progress = count / goal[2] end
    end
  end
end

local function finished(force)
  for _, goal in ipairs(GOALS) do
    local technology = force.technologies[goal[1]]
    if technology and not technology.researched then return false end
  end
  return true
end

-- A planter box of this force grew a tile.
function lib.grew(force)
  if finished(force) then return end
  local count = math.min((storage.gardening[force.index] or 0) + 1, LAST[2])
  storage.gardening[force.index] = count
  award(force, count)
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
      -- In 0.0.26 the count ended with Gardening.
      if technology.researched and not storage.gardening[force.index] and not finished(force) then
        storage.gardening[force.index] = garden.unlock_tiles
        award(force, garden.unlock_tiles)
      end
    end
  end
end

lib.events =
{
  [defines.events.on_forces_merged] = function(event) storage.gardening[event.source_index] = nil end,
  [defines.events.on_research_finished] = function(event)
    local force = event.research.force
    local count = storage.gardening and storage.gardening[force.index]
    if not count then return end
    if finished(force) then storage.gardening[force.index] = nil
    else award(force, count) end -- it may have been the prerequisite that earned tiles were waiting for
  end,
}

return lib
