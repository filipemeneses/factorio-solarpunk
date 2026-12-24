-- Garden ponds grow. A new pond is bare water, and in clean air lily pads come after about
-- 10 minutes, rushes and flowers after 50, and it is fully grown after 2 hours. In dirty air it grows
-- slower, down to not at all (scripts/garden-air.lua). Nothing ever
-- shrinks back, and changing its shape or its quality keeps its growth. The map setting for garden growth speeds it up or stops it.
--
-- A pond waters the planter boxes in its reach (scripts/planter-box.lua), from the start. Once it has lilies the garden in
-- its reach grows faster too (scripts/garden-growth.lua). Both only need to be told of it once.
--
-- One pond is looked at each time, and a grown one is no longer looked at, so the pond itself costs nothing in the long run.
local built = require("scripts.built")
local garden_air = require("scripts.garden-air")
local gardens = require("scripts.garden-growth")
local queue = require("scripts.queue")
local shape = require("scripts.pond-shape")
local upgrade = require("scripts.upgrade")

local POND = "solarpunk-garden-pond"
local SPEED = "solarpunk-garden-growth-speed"
local STAGES = {0, 600, 3000, 7200} -- seconds of clean air until each
local UPDATE_TICKS = 30
local MIN_TICKS = 300 -- but no pond more often than this

local function tell(pond, key, light)
  pond.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk." .. key}}
end

-- `grown`: keep how far it looks, for a pond that was here before or that was cloned or upgraded.
-- `seconds`: how long it has grown, if known better than by its look.
local function add(pond, grown, seconds)
  local ponds = storage.ponds or queue.new()
  storage.ponds = ponds
  if not grown then shape.set_look(pond, 1) end -- a blueprint remembers the growth of the pond it copied
  local stage = shape.get_look(pond)
  if stage == #STAGES then return tell(pond, "pond-grown", "green") end
  queue.add(ponds, pond.unit_number, {pond = pond, tick = game.tick, seconds = seconds or STAGES[stage]})
  tell(pond, "pond-growing", "green")
end

local function visit(record)
  local pond, tick = record.pond, game.tick
  if not pond.valid then return false end
  if tick - record.tick < MIN_TICKS then return end
  local seconds = (tick - record.tick) / 60 * settings.global[SPEED].value
  record.tick = tick
  local air = garden_air(pond.surface, pond.position)
  local key = air == 0 and "planter-dirty-air" or air < 1 and "planter-slowed" or "pond-growing"
  if key ~= record.told then
    record.told = key
    tell(pond, key, air == 0 and "yellow" or "green")
  end
  if air == 0 then return end
  record.seconds = record.seconds + seconds * air
  local stage = 1
  while STAGES[stage + 1] and record.seconds >= STAGES[stage + 1] do stage = stage + 1 end
  if stage ~= shape.get_look(pond) then shape.set_look(pond, stage) end
  if stage == #STAGES then
    tell(pond, "pond-grown", "green")
    return false
  end
end

upgrade.remember(POND, function(pond)
  local ponds = storage.ponds
  local at = ponds and ponds.index[pond.unit_number]
  return {variation = pond.graphics_variation, seconds = at and ponds.list[at].seconds}
end)

local events = built.events(POND, function(entity, event)
  if entity.name ~= POND then return end
  local old = upgrade.taken(entity)
  if old then entity.graphics_variation = old.variation end
  add(entity, old or event.name == defines.events.on_entity_cloned, old and old.seconds)
  gardens.add_pond(entity)
end)

events[defines.events.script_raised_teleported] = function(event)
  if event.entity.name == POND then gardens.move_pond(event.entity) end
end

return
{
  events = events,
  -- Up to 0.7.0 ponds were only there to look at, so gardens don't know the ones that stand already.
  on_configuration_changed = function()
    for _, surface in pairs(game.surfaces) do
      for _, pond in pairs(surface.find_entities_filtered{name = POND}) do gardens.add_pond(pond) end
    end
  end,
  on_nth_tick =
  {
    [UPDATE_TICKS] = function()
      if storage.ponds and storage.ponds.list[1] then queue.step(storage.ponds, 1, visit) end
    end,
  },
}
