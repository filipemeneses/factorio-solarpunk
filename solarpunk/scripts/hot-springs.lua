-- Hot springs (prototypes/base/hot-springs.lua) run without a script. This one gives their technology to whoever walks up to a
-- spring, and follows the map setting that switches them on and off.
--
-- They change a world, so nobody gets them unasked (the user, 2027-01-01). A new map has them if its player chose them in the map
-- generator, which switches the setting on; a save that the mod is added to has none. Switched on later, they come in unexplored
-- land. Switched off, those without a tap leave the map, and once none is left the technology goes from the research screen, as
-- nobody could earn it: what it opens then shows in no menu either. Switched on again, those that left return to where they were.
local TECHNOLOGY, SPRING = "solarpunk-hot-springs", "solarpunk-hot-spring"
local SETTING = "solarpunk-hot-springs"
local CHOICE, SOME = "solarpunk-hot-springs", "solarpunk-hot-springs-some" -- of the map generator
local NEAR = 20 -- tiles: well within the screen
local LOOK_TICKS = 97 -- no other feature's

-- storage.hot_springs: {found = {[force index] = true} until Fluid handling is there too,
--   on = what the setting was when it was last followed,
--   without = true while there are none on the map and the technology is away,
--   gone = {{x, y, amount}, ...} the springs that left when it was switched off,
--   knew = {[force index] = true} who had the technology then,
--   done = true only in saves of 0.30.0 and before, which all had springs}

local function any_spring()
  for _, surface in pairs(game.surfaces) do
    if surface.count_entities_filtered{name = SPRING, limit = 1} > 0 then return true end
  end
  return false
end

local function show(force, on)
  local technology, springs = force.technologies[TECHNOLOGY], storage.hot_springs
  if not technology then return end
  if technology.researched and not on then
    springs.knew = springs.knew or {}
    springs.knew[force.index] = true
    technology.researched = false
  end
  technology.enabled = on
  if on and springs.knew and springs.knew[force.index] then technology.researched = true end
end

-- Only a change is passed on: another mod may have a reason of its own to switch the technology off.
local function offer()
  local springs = storage.hot_springs
  local none = not springs.on and not any_spring() or nil
  if none == springs.without then return end
  springs.without = none
  for _, force in pairs(game.forces) do show(force, not none) end
  if not none then springs.knew = nil end
end

local function forget(index)
  local springs = storage.hot_springs
  springs.found[index] = nil
  if springs.knew then springs.knew[index] = nil end
end

local function hide_from(event)
  local springs = storage.hot_springs -- nil while the mods of a game still start one after the other
  if not springs then return end
  forget(event.force.index)
  if springs.without then show(event.force, false) end
end

local function around(at) return {{at.x - 1, at.y - 1}, {at.x + 1, at.y + 1}} end

-- Does a tap stand on it, or the ghost of one?
local function tapped(spring)
  for _, drill in pairs(spring.surface.find_entities_filtered{area = around(spring.position), type = {"mining-drill", "entity-ghost"}}) do
    local categories = (drill.type == "entity-ghost" and drill.ghost_prototype or drill.prototype).resource_categories
    if categories and categories[SPRING] then return true end
  end
  return false
end

-- The map only shows what has changed on land it is drawn again for.
local function draw_map(surface, at)
  for _, force in pairs(game.forces) do
    if force.players[1] and force.is_chunk_charted(surface, {math.floor(at.x / 32), math.floor(at.y / 32)}) then force.chart(surface, around(at)) end
  end
end

local function chosen(surface) return surface.map_gen_settings.property_expression_names[CHOICE] == SOME end

-- The choice of the map generator, for land that is yet to come.
local function choose(surface, on)
  if chosen(surface) == on then return end
  local made = surface.map_gen_settings
  made.property_expression_names[CHOICE] = on and SOME or nil
  if on then
    local all = {frequency = 1, size = 1, richness = 1}
    local control = made.autoplace_controls[SPRING]
    if not control or control.size == 0 or control.frequency == 0 then made.autoplace_controls[SPRING] = all end -- a map from before the mod, or with the box of 0.30.0 unticked
    local entities = made.autoplace_settings.entity
    if entities and not entities.settings[SPRING] then entities.settings[SPRING] = all end
  end
  surface.map_gen_settings = made
end

local function take_away(surface, springs)
  springs.gone, springs.knew, springs.found = {}, nil, {}
  for _, spring in pairs(surface.find_entities_filtered{name = SPRING}) do
    if not tapped(spring) then
      local at = spring.position
      springs.gone[#springs.gone + 1] = {x = at.x, y = at.y, amount = spring.amount}
      spring.destroy{raise_destroy = true}
      draw_map(surface, at)
    end
  end
end

local function bring_back(surface, springs)
  for _, at in pairs(springs.gone or {}) do
    -- Land that another mod has deleted since gets its springs as it is made again.
    if surface.is_chunk_generated({math.floor(at.x / 32), math.floor(at.y / 32)}) and surface.can_place_entity{name = SPRING, position = at} then
      surface.create_entity{name = SPRING, position = at, amount = at.amount, raise_built = true}
      draw_map(surface, at)
    end
  end
  springs.gone = nil
end

local function follow_setting()
  local springs, surface = storage.hot_springs, game.surfaces["nauvis"]
  local on = settings.global[SETTING].value
  if not springs or on == springs.on then return end
  springs.on = on
  if surface then
    choose(surface, on)
    if on then bring_back(surface, springs) else take_away(surface, springs) end
  end
  offer()
end

-- Has somebody in an older save come to know springs, or built on one? Not if they were unticked in its map generator.
local function known()
  local nauvis = game.surfaces["nauvis"]
  local control = nauvis and nauvis.map_gen_settings.autoplace_controls[SPRING]
  if control and (control.size == 0 or control.frequency == 0) then return false end
  for _, force in pairs(game.forces) do
    local technology = force.technologies[TECHNOLOGY]
    if technology and technology.researched then return true end
  end
  for _, spring in pairs(nauvis and nauvis.find_entities_filtered{name = SPRING} or {}) do
    if tapped(spring) then return true end
  end
  return false
end

local function setup()
  local springs = storage.hot_springs
  local wanted
  if not springs then
    storage.hot_springs = {found = {}}
    wanted = game.surfaces["nauvis"] and chosen(game.surfaces["nauvis"])
  elseif springs.done then
    springs.done = nil
    wanted = known() -- it keeps them: only springs that nobody has missed leave by themselves
  end
  if wanted then settings.global[SETTING] = {value = true} end
  follow_setting()
  offer()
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
        if found[force.index] then offer() end -- one that another mod or a player put there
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
  events =
  {
    [defines.events.on_runtime_mod_setting_changed] = function(event) if event.setting == SETTING then follow_setting() end end,
    [defines.events.on_forces_merged] = function(event) forget(event.source_index) end,
    [defines.events.on_force_created] = hide_from, -- these two start with every technology switched on
    [defines.events.on_force_reset] = hide_from,
  },
  on_nth_tick = {[LOOK_TICKS] = look},
  -- For tests, which can't change our setting themselves.
  add_remote_interface = function()
    remote.add_interface("solarpunk-hot-springs", {allow = function(on) settings.global[SETTING] = {value = on} end})
  end,
}
