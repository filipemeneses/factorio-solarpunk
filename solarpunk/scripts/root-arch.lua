-- The root arch closes over an hour (scripts/growing.lua), a prototype for each stage (prototypes/base/root-arch-stages.lua), on solid legs of its own
-- (scripts/hidden-parts.lua). Gleba's air is what it is used to, so spores don't slow it. Only loaded with Space Age.
local built = require("scripts.built")
local growing = require("scripts.growing")
local hidden_parts = require("scripts.hidden-parts")
local STAGES = require("prototypes.base.root-arch-stages")
local upgrade = require("scripts.upgrade")

local NAMES = STAGES.names
local REACH = 1.5 -- tiles from the middle of the arch to that of each leg
local STAGE_OF, LEG, NORTH, SOUTH = {}, NAMES[1] .. "-leg", "-leg-north", "-leg-south"
local LEGS = {LEG}
for stage, name in ipairs(NAMES) do STAGE_OF[name], LEGS[2 * stage], LEGS[2 * stage + 1] = stage, name .. NORTH, name .. SOUTH end

local parts = hidden_parts("root_arches", NAMES, LEGS, function(arch)
  local x, y, way = arch.position.x, arch.position.y, arch.direction
  if way == defines.direction.east or way == defines.direction.west then return {{arch.name .. NORTH, x, y - REACH}, {arch.name .. SOUTH, x, y + REACH}} end
  return {{LEG, x - REACH, y}, {LEG, x + REACH, y}}
end)

growing.kind(NAMES,
{
  stages = STAGES.seconds,
  status = "roots-growing",
  any_air = true,
  get = function(arch) return STAGE_OF[arch.name] end,
  set = function(arch, stage) return parts.swap(arch, NAMES[stage]) end,
})

for _, name in pairs(NAMES) do
  upgrade.remember(name, function(arch) return {name = arch.name, seconds = growing.seconds(arch)} end, NAMES[1])
end

-- A blueprint shows the arch as it was copied, but what is built of it starts from the canes. A better one goes on where the old one was.
built.events(NAMES, function(arch, event)
  local old = upgrade.taken(arch)
  local name = old and old.name or event.name == defines.events.on_entity_cloned and arch.name or NAMES[1]
  if arch.name ~= name then arch = parts.swap(arch, name) end
  if arch then growing.add(arch, old and old.seconds) end
end)

return parts
