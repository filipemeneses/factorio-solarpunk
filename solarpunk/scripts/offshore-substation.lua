-- The cables of a wind farm at sea. An offshore substation gathers every offshore wind turbine in reach (prototypes/base/offshore-reach.lua),
-- and hands their power on by the copper wire that a player runs to land. It gathers turbines only: an ordinary supply area can't tell the sea
-- from the shore.
--
-- Each turbine it reaches gets a hidden pole, and that pole one cable to the substation. They are wires of the script's own kind: they pass
-- the usual reach, can't be seen or cut, stay out of blueprints, and don't count when the game decides which poles join by themselves. A
-- turbine that no substation reaches has no hidden pole, so the game shows it as what it is, not connected, and its status says what is missing.
--
-- One turbine has one substation, the nearest. So two substations over the same turbines share them out and never become one network by it,
-- and what goes where follows from where things stand, not from what was built first.
--
-- Nothing here runs on a tick. Things built, lost or moved are looked at when it happens.
local built = require("scripts.built")
local REACH = require("prototypes.base.offshore-reach")

local TURBINE, CABLE, SUBSTATION = "solarpunk-offshore-wind-turbine", "solarpunk-offshore-wind-turbine-cable", "solarpunk-offshore-substation"
local COPPER, OURS = defines.wire_connector_id.pole_copper, defines.wire_origin.script

-- storage.offshore =
--   turbines: [unit number] = {entity, cable = its hidden pole, to = its substation's unit number}
--   substations: [unit number] = {entity, x and y where it stands, reach in tiles, turbines = {[unit number] = true}}
--   shown: [player's index] = the lines that show the cables of what they point at
local rebuild

local function stand(record)
  local at = record.entity.position
  record.x, record.y = at.x, at.y
end

-- The nearest substation that reaches it. Of two at the same distance the one further west, then north, so that it never depends on their order.
-- The distance comes first, as only what is near has to be asked for more: with many substations the questions take most of the time.
local function nearest(turbine)
  local at, surface, force = turbine.position, turbine.surface_index, turbine.force_index
  local best, near, least
  for unit, record in pairs(storage.offshore.substations) do
    local x, y = record.x, record.y
    local d = (x - at.x) ^ 2 + (y - at.y) ^ 2
    if d <= record.reach ^ 2 and (not best or d < least or d == least and (x < near.x or x == near.x and y < near.y)) then
      local entity = record.entity
      if entity.valid and entity.surface_index == surface and entity.force_index == force then best, near, least = unit, record, d end
    end
  end
  return best
end

-- Lays the turbine's cable to where it belongs now.
local function lay(unit)
  local all = storage.offshore
  local record = all.turbines[unit]
  local turbine = record.entity
  if not turbine.valid then return end
  local to = nearest(turbine)
  local cable = record.cable
  if to and to == record.to and cable and cable.valid then return end
  local old = all.substations[record.to]
  if old then old.turbines[unit] = nil end
  record.to = to
  if not to then
    if cable and cable.valid then cable.destroy() end
    record.cable = nil
    turbine.custom_status = {diode = defines.entity_status_diode.red, label = {"solarpunk.no-offshore-substation"}}
    return
  end
  turbine.custom_status = nil
  if not (cable and cable.valid) then
    cable = turbine.surface.create_entity{name = CABLE, position = turbine.position, force = turbine.force, create_build_effect_smoke = false}
    cable.destructible = false
    record.cable = cable
  end
  local new, wire = all.substations[to], cable.get_wire_connector(COPPER, true)
  wire.disconnect_all(OURS)
  wire.connect_to(new.entity.get_wire_connector(COPPER, true), false, OURS)
  new.turbines[unit] = true
end

local function add_turbine(entity)
  local all, unit = storage.offshore, entity.unit_number
  if not all.turbines[unit] then
    all.turbines[unit] = {entity = entity}
    script.register_on_object_destroyed(entity)
  end
  lay(unit)
end

-- Its turbines, and those that it now reaches, look for the nearest again.
local function around(record)
  local entity, units = record.entity, {}
  for unit in pairs(record.turbines) do units[unit] = true end
  if entity.valid then
    for _, turbine in pairs(entity.surface.find_entities_filtered{name = TURBINE, force = entity.force, position = entity.position, radius = record.reach + 1}) do
      units[turbine.unit_number] = true
    end
  end
  for unit in pairs(units) do if storage.offshore.turbines[unit] then lay(unit) end end
end

local function add_substation(entity)
  local all, unit = storage.offshore, entity.unit_number
  if not all.substations[unit] then
    all.substations[unit] = {entity = entity, reach = REACH * entity.prototype.get_supply_area_distance(entity.quality), turbines = {}}
    stand(all.substations[unit])
    script.register_on_object_destroyed(entity)
  end
  around(all.substations[unit])
end

-- Everything afresh: after a mod update, or when added to a save. It is one tick's work, so no lamp goes out.
function rebuild()
  storage.offshore = {turbines = {}, substations = {}, shown = {}}
  local turbines, substations = {}, {}
  for _, surface in pairs(game.surfaces) do
    for _, cable in pairs(surface.find_entities_filtered{name = CABLE}) do cable.destroy() end
    for _, entity in pairs(surface.find_entities_filtered{name = SUBSTATION}) do substations[#substations + 1] = entity end
    for _, entity in pairs(surface.find_entities_filtered{name = TURBINE}) do turbines[#turbines + 1] = entity end
  end
  for _, entity in ipairs(substations) do add_substation(entity) end
  for _, entity in ipairs(turbines) do add_turbine(entity) end
end

local lib = {on_init = rebuild, on_configuration_changed = rebuild}

lib.events = built.events({TURBINE, SUBSTATION, CABLE}, function(entity, event)
  local name = entity.name
  if name == CABLE then
    if event.name == defines.events.on_entity_cloned then entity.destroy() end -- the cloned turbine gets its own
  elseif not storage.offshore then rebuild()
  elseif name == TURBINE then add_turbine(entity)
  else add_substation(entity) end
end)

lib.events[defines.events.on_object_destroyed] = function(event)
  local all = storage.offshore
  if not all or event.type ~= defines.target_type.entity then return end
  local unit = event.useful_id
  local turbine, substation = all.turbines[unit], all.substations[unit]
  if turbine then
    all.turbines[unit] = nil
    if turbine.cable and turbine.cable.valid then turbine.cable.destroy() end
    local to = all.substations[turbine.to]
    if to then to.turbines[unit] = nil end
  elseif substation then
    all.substations[unit] = nil
    around(substation)
  end
end

-- Another mod moved one of them.
lib.events[defines.events.script_raised_teleported] = function(event)
  local all, unit = storage.offshore, event.entity.unit_number
  if not all then return end
  local turbine, substation = all.turbines[unit], all.substations[unit]
  if turbine then
    if turbine.cable and turbine.cable.valid then turbine.cable.destroy() end -- it may even be on another surface now
    lay(unit)
  elseif substation then
    stand(substation)
    around(substation)
  end
end

-- Two teams became one: what was too near to the wrong one may now be theirs.
lib.events[defines.events.on_forces_merged] = function()
  if not storage.offshore then return end
  for unit in pairs(storage.offshore.turbines) do lay(unit) end
end

-- Pointing at one of them shows its cables on the sea floor, to whoever points.
lib.events[defines.events.on_selected_entity_changed] = function(event)
  local all = storage.offshore
  if not all then return end
  local index = event.player_index
  local shown = all.shown[index]
  if shown then
    for _, line in pairs(shown) do if line.valid then line.destroy() end end -- it goes with the turbine it led to
    all.shown[index] = nil
  end
  local entity = game.get_player(index).selected
  if not entity then return end
  local unit = entity.unit_number
  if not unit then return end
  local ends, substation = nil, all.substations[unit]
  if substation then ends = substation.turbines
  elseif all.turbines[unit] and all.turbines[unit].to then substation, ends = all.substations[all.turbines[unit].to], {[unit] = true} end
  if not ends or not substation.entity.valid then return end
  shown = {}
  for other in pairs(ends) do
    local turbine = all.turbines[other].entity
    if turbine.valid then
      shown[#shown + 1] = rendering.draw_line{
        color = {0.75, 0.5, 0.3, 0.75}, width = 3, dash_length = 0.6, gap_length = 0.3, from = substation.entity, to = turbine,
        surface = turbine.surface, players = {index}, draw_on_ground = true,
      }
    end
  end
  all.shown[index] = shown
end

return lib
