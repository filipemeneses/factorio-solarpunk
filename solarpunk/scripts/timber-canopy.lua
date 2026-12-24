-- Vines climb the timber canopy. A new one is bare but for a young plant at the foot of its post. In clean air
-- the vine is up on the roof after about 10 minutes, along some beams after 30, and along most
-- of them, in flower, after 2 hours. In dirty air it climbs slower, down to not at all
-- (scripts/garden-air.lua), and nothing ever shrinks back, nor starts again when its
-- quality changes. The map setting for garden
-- growth speeds it up or stops it.
--
-- One canopy is looked at each time, and a grown one is no longer looked at, so canopies cost nothing in the long run.
local built = require("scripts.built")
local garden_air = require("scripts.garden-air")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local upgrade = require("scripts.upgrade")
local vines = require("scripts.canopy-vines")

local CANOPY = "solarpunk-timber-canopy"
local SPEED = "solarpunk-garden-growth-speed"
local STAGES = {0, 600, 1800, 7200} -- seconds of clean air until each
local OLD_LOOK = 3 -- the stage every canopy had before 0.7.0, when none grew
local UPDATE_TICKS, TURN = 30, 5 -- see scripts/own-turn.lua
local MIN_TICKS = 300 -- but no canopy more often than this

-- storage.canopies: a queue of {canopy, tick = last looked at, seconds = grown, told = its status}, by unit number

local function tell(canopy, key, light)
  canopy.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk." .. key}}
end

-- `seconds`: how long it has grown, if known better than by its look.
local function add(canopy, seconds)
  storage.canopies = storage.canopies or queue.new()
  local stage = vines.get_look(canopy)
  if stage == vines.stages then return tell(canopy, "pond-grown", "green") end
  queue.add(storage.canopies, canopy.unit_number, {canopy = canopy, tick = game.tick, seconds = seconds or STAGES[stage]})
  tell(canopy, "vines-growing", "green")
end

local function visit(record)
  local canopy, tick = record.canopy, game.tick
  if not canopy.valid then return false end
  if tick - record.tick < MIN_TICKS then return end
  local seconds = (tick - record.tick) / 60 * settings.global[SPEED].value
  record.tick = tick
  local air = garden_air(canopy.surface, canopy.position)
  local key = air == 0 and "planter-dirty-air" or air < 1 and "planter-slowed" or "vines-growing"
  if key ~= record.told then
    record.told = key
    tell(canopy, key, air == 0 and "yellow" or "green")
  end
  if air == 0 then return end
  record.seconds = record.seconds + seconds * air
  local stage = 1
  while STAGES[stage + 1] and record.seconds >= STAGES[stage + 1] do stage = stage + 1 end
  if stage ~= vines.get_look(canopy) then vines.set_look(canopy, stage) end
  if stage == vines.stages then
    tell(canopy, "pond-grown", "green")
    return false
  end
end

upgrade.remember(CANOPY, function(canopy)
  local canopies = storage.canopies
  local at = canopies and canopies.index[canopy.unit_number]
  return {variation = canopy.graphics_variation, seconds = at and canopies.list[at].seconds}
end)

return
{
  on_init = function() storage.canopies = queue.new() end,
  -- Canopies from before the vines grew: their picture number was the vine, 1 to 4, and they keep their look.
  on_configuration_changed = function()
    if storage.canopies then return end
    storage.canopies = queue.new()
    for _, surface in pairs(game.surfaces) do
      for _, canopy in pairs(surface.find_entities_filtered{name = CANOPY}) do
        canopy.graphics_variation = (math.min(canopy.graphics_variation, #vines.names) - 1) * vines.stages + OLD_LOOK
        add(canopy)
      end
    end
  end,
  events = built.events(CANOPY, function(canopy, event)
    -- The game picks the vine, and a stage with it. A blueprint also remembers the growth of the canopy it copied.
    local old = upgrade.taken(canopy)
    if old then
      canopy.graphics_variation = old.variation
    elseif event.name ~= defines.events.on_entity_cloned then
      vines.set_look(canopy, 1)
    end
    add(canopy, old and old.seconds)
  end),
  on_nth_tick = own_turn(UPDATE_TICKS, TURN, function()
    if storage.canopies and storage.canopies.list[1] then queue.step(storage.canopies, 1, visit) end
  end),
}
