-- The look of a timber bench, one of prototypes/base/bench-looks.lua. The player picks it in the bench's window
-- (scripts/bench-window.lua). Each look is a prototype of its own, so a new look is a new bench in the old one's place, built
-- or still a ghost. Undo passes over a bench whose look was changed: the game forgets what a script replaces.
--
-- Whoever remembers a bench by its number adds a function to `moved`: it is told the old number and the new bench.

local BENCH = "solarpunk-timber-bench"
local looks = require("prototypes.base.bench-looks")
local orders = require("scripts.orders")

local lib = {names = looks, entities = {}, moved = {}} -- entities: the prototypes' names, in the same order
local index_of = {}
for i, look in ipairs(looks) do
  lib.entities[i] = i == 1 and BENCH or BENCH .. "-" .. look
  index_of[lib.entities[i]] = i
end

local function name_of(entity) return entity.type == "entity-ghost" and entity.ghost_name or entity.name end

-- The look's place in the list, or nothing for what isn't a bench.
function lib.get(entity) return index_of[name_of(entity)] end

-- Gives the bench as it is afterwards.
function lib.set(entity, index)
  local name = lib.entities[index]
  if not name or name_of(entity) == name then return entity end
  local surface, ghost = entity.surface, entity.type == "entity-ghost"
  local spec =
  {
    name = ghost and "entity-ghost" or name,
    inner_name = ghost and name or nil,
    position = entity.position,
    direction = entity.direction,
    force = entity.force,
    quality = entity.quality,
    create_build_effect_smoke = false,
  }
  local id, user = entity.unit_number, entity.last_user
  local health, ordered = not ghost and entity.health, not ghost and orders.of(entity)
  entity.destroy()
  local bench = surface.create_entity(spec)
  if not bench then return end
  if user then bench.last_user = user end
  if health then bench.health = health end
  orders.give(bench, ordered)
  if not ghost then
    for _, tell in ipairs(lib.moved) do tell(id, bench) end
  end
  return bench
end

return lib
