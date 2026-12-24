-- Hot springs (prototypes/base/hot-springs.lua) run without a script. This one gives their technology to whoever
-- walks up to a spring, and puts springs in the unexplored land of saves from before them.
local TECHNOLOGY, SPRING = "solarpunk-hot-springs", "solarpunk-hot-spring"
local NEAR = 20 -- tiles: well within the screen
local LOOK_TICKS = 97 -- no other feature's

-- storage.hot_springs: {done = the map knows springs, found = {[force index] = true} until Fluid handling is there too}
local function setup()
  local springs = storage.hot_springs or {found = {}}
  storage.hot_springs = springs
  if springs.done then return end
  springs.done = true -- once only: later the player may take them out again
  local nauvis = game.surfaces["nauvis"]
  if not nauvis then return end
  local settings = nauvis.map_gen_settings
  local all = {frequency = 1, size = 1, richness = 1}
  if settings.autoplace_controls[SPRING] then return end -- a map made with them, with the player's own sliders
  settings.autoplace_controls[SPRING] = all
  local entities = settings.autoplace_settings.entity
  if entities then entities.settings[SPRING] = all end
  nauvis.map_gen_settings = settings
end

local function ready(technology)
  for _, before in pairs(technology.prerequisites) do if not before.researched then return false end end
  return true
end

local function look()
  local found = storage.hot_springs.found
  for _, player in pairs(game.connected_players) do
    local force = player.force
    local technology = force.technologies[TECHNOLOGY] -- another mod may have removed it
    if player.character and technology and not technology.researched then
      if not found[force.index] then
        local near = {name = SPRING, position = player.physical_position, radius = NEAR, limit = 1}
        found[force.index] = player.physical_surface.count_entities_filtered(near) > 0 or nil
      end
      if found[force.index] and ready(technology) then
        found[force.index] = nil
        force.script_trigger_research(TECHNOLOGY)
      end
    end
  end
end

return
{
  on_init = setup,
  on_configuration_changed = setup,
  events = {[defines.events.on_forces_merged] = function(event) storage.hot_springs.found[event.source_index] = nil end},
  on_nth_tick = {[LOOK_TICKS] = look},
}
