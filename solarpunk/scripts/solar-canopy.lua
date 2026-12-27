-- The hidden parts of the solar canopies (prototypes/base/solar-canopy.lua): the solar panel that makes the power, and the four frames
-- that keep other canopies' posts from under its roof. They come and go with the canopy, mined, destroyed or moved. Nothing here runs
-- while canopies just stand.

local built = require("scripts.built")

local CANOPY = "solarpunk-solar-canopy"
local POWER, LYING, STANDING = CANOPY .. "-power", CANOPY .. "-edge-lying", CANOPY .. "-edge-standing"
local PARTS = {{POWER, 0, 0}, {LYING, 0, -3}, {LYING, 0, 3}, {STANDING, -3, 0}, {STANDING, 3, 0}} -- name, and where from the post

-- storage.solar_canopies: the parts of each canopy, in the order of PARTS, by the canopy's registration number
local function add_parts(canopy)
  local id, at = script.register_on_object_destroyed(canopy), canopy.position
  local parts = storage.solar_canopies[id] or {}
  storage.solar_canopies[id] = parts
  for i, spec in ipairs(PARTS) do
    if not (parts[i] and parts[i].valid) then -- built twice: keep what it has
      local part = canopy.surface.create_entity{
        name = spec[1], position = {at.x + spec[2], at.y + spec[3]}, force = canopy.force,
        quality = spec[1] == POWER and canopy.quality or nil, create_build_effect_smoke = false,
      }
      if part then part.destructible = false end
      parts[i] = part
    end
  end
end

local function rebuild()
  storage.solar_canopies = storage.solar_canopies or {}
  for _, surface in pairs(game.surfaces) do
    for _, canopy in pairs(surface.find_entities_filtered{name = CANOPY}) do add_parts(canopy) end
  end
end

local lib = {on_init = rebuild, on_configuration_changed = rebuild}

lib.events = built.events({CANOPY, POWER, LYING, STANDING}, function(entity, event)
  if entity.name == CANOPY then
    if storage.solar_canopies then add_parts(entity) else rebuild() end
  elseif event.name == defines.events.on_entity_cloned then
    entity.destroy() -- the cloned canopy gets its own
  end
end)

-- Another mod moved the canopy: its parts come along.
lib.events[defines.events.script_raised_teleported] = function(event)
  local canopy = event.entity
  if canopy.name ~= CANOPY or not storage.solar_canopies then return end
  local at = canopy.position
  for i, part in pairs(storage.solar_canopies[script.register_on_object_destroyed(canopy)] or {}) do
    if part.valid then part.teleport({at.x + PARTS[i][2], at.y + PARTS[i][3]}) end
  end
end

lib.events[defines.events.on_object_destroyed] = function(event)
  local canopies = storage.solar_canopies
  local parts = canopies and canopies[event.registration_number]
  if not parts then return end
  for _, part in pairs(parts) do if part.valid then part.destroy() end end
  canopies[event.registration_number] = nil
end

return lib
