-- Planter boxes clean a little air, and dry out where there is too much to clean.
--
-- Each box holds some water, from 1 (full) to 0. Dirty air (scripts/clean-air.lua) uses it up and
-- clean air brings it back, so a box always recovers by itself. The water shows as three looks: green,
-- wilting and dry. What grows in the box is up to the player (scripts/planter-window.lua) and only for show.

local built = require("scripts.built")
local clean_air_limit = require("scripts.clean-air")
local queue = require("scripts.queue")
local planting = require("scripts.planting")

local BOX = "solarpunk-planter-box"
local OLD = "solarpunk-planter-box-irrigated" -- up to 0.0.8: see prototypes/base/planter-box.lua

local UPDATE_TICKS = 10
local PER_UPDATE = 20    -- boxes looked at per update, so 120 a second
local MIN_TICKS = 60     -- but no box more than once a second

local ABSORBED = 0.5 / 60          -- pollution a second, by a green box
local SHARE = {1, 0.5, 0}          -- of that, by a green, a wilting and a dry box
local GREEN, WILTING, DRY = 1, 2, 3
local DRY_SECONDS = 120            -- from full to dry
local RECOVER_SECONDS = 240        -- from dry to full

-- The gaps between the levels keep a box at the edge from flickering between two looks.
local function next_look(look, water)
  if water <= 0 then return DRY end
  if look == DRY and water < 0.1 then return DRY end
  if look == GREEN then return water < 0.45 and WILTING or GREEN end
  return water > 0.55 and GREEN or WILTING
end

local function add(box, tick)
  storage.planters = storage.planters or queue.new()
  planting.set_look(box, GREEN) -- a blueprint remembers the look of the box it copied, as well as its planting
  queue.add(storage.planters, box.unit_number, {box = box, water = 1, look = GREEN, tick = tick})
end

local limit -- the pollution clean air may hold, read at each update
local function visit(record)
  local box = record.box
  if not box.valid then return false end
  local tick = game.tick
  if tick - record.tick < MIN_TICKS then return end
  local seconds = (tick - record.tick) / 60
  record.tick = tick

  local surface, position = box.surface, box.position
  local clean = surface.get_pollution(position) <= limit
  local amount = ABSORBED * SHARE[record.look] * seconds
  if amount > 0 then surface.pollute(position, -amount, BOX) end

  if clean then
    if record.water == 1 then return end
    record.water = math.min(1, record.water + seconds / RECOVER_SECONDS)
  else
    record.water = math.max(0, record.water - seconds / DRY_SECONDS)
  end
  local look = next_look(record.look, record.water)
  if look ~= record.look then
    record.look = look
    planting.set_look(box, look)
  end
end

-- An irrigated box from an older save, or from a blueprint of one, becomes today's box in place.
local function replace_old(old)
  local surface, health = old.surface, old.get_health_ratio()
  local doomed, last_user = old.to_be_deconstructed(), old.last_user
  local new = {
    name = BOX, position = old.position, force = old.force, quality = old.quality,
    raise_built = true, create_build_effect_smoke = false,
  }
  old.destroy()
  local box = surface.create_entity(new)
  if not box then return end
  if health then box.health = box.max_health * health end
  if last_user then box.last_user = last_user end
  if doomed then box.order_deconstruction(box.force) end
end

local function rebuild()
  for _, surface in pairs(game.surfaces) do
    for _, old in pairs(surface.find_entities_filtered{name = OLD}) do replace_old(old) end
    for _, ghost in pairs(surface.find_entities_filtered{ghost_name = OLD}) do
      local new = {name = "entity-ghost", inner_name = BOX, position = ghost.position, force = ghost.force,
        quality = ghost.quality}
      ghost.destroy()
      surface.create_entity(new)
    end
    for _, box in pairs(surface.find_entities_filtered{name = BOX}) do
      if not (storage.planters and storage.planters.index[box.unit_number]) then add(box, game.tick) end
    end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(function(entity, event)
  if entity.name == BOX then
    add(entity, event.tick)
  elseif entity.name == OLD then
    replace_old(entity)
  end
end)

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function()
    if not (storage.planters and storage.planters.list[1]) then return end
    limit = clean_air_limit()
    queue.step(storage.planters, PER_UPDATE, visit)
  end,
}

return lib
