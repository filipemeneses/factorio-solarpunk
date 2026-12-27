-- An upgrade to another quality mines the old building and puts a new one in its place, both in the same tick. The game
-- hands over nothing that a script gave the old one, not even its graphics variation. A feature that has something to
-- keep reads it from the old building here, and takes it again for the new one.
local upgrade = {}

local readers, families = {}, {} -- by entity name
local wanted = {} -- the same names, as filters for the game (scripts/event-filters.lua)
-- What the last building mined left behind. It only counts in the tick it was mined, so it needs no saving.
local left

-- read(entity) gives what to keep of a building with this name that is being mined, for whatever reason.
-- family: the same word for buildings that take each other's place, such as the stages of one that grows. A player who builds a better
-- one by hand always sets down the first stage.
function upgrade.remember(name, read, family)
  readers[name], families[name] = read, family or name
  wanted[#wanted + 1] = {filter = "name", name = name}
end

-- What was read from the building that this new one replaces, or nil if it is no upgrade.
function upgrade.taken(entity)
  local old = left
  if not old or old.tick ~= game.tick or old.family ~= families[entity.name] or old.surface ~= entity.surface_index then return end
  local at = entity.position
  if at.x ~= old.x or at.y ~= old.y then return end
  left = nil
  return old.kept
end

local function on_mined(event)
  local entity = event.entity
  local name = entity.name
  local read = readers[name]
  if not read then return end
  local at = entity.position
  left = {tick = event.tick, family = families[name], surface = entity.surface_index, x = at.x, y = at.y, kept = read(entity)}
end

upgrade.events =
{
  [defines.events.on_player_mined_entity] = on_mined,
  [defines.events.on_robot_mined_entity] = on_mined,
  [defines.events.on_space_platform_mined_entity] = on_mined,
}

upgrade.wants = {}
for id in pairs(upgrade.events) do upgrade.wants[id] = wanted end

return upgrade
