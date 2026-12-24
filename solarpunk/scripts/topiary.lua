-- Topiaries grow into their shape. A new one is a shaggy bush, whatever it is meant to be. In clean air
-- the shape shows through after about 10 minutes, is there but rough after 30, and is clipped clean after 2 hours. In
-- dirty air it grows slower, down to not at all (scripts/garden-air.lua). Nothing ever shrinks back, and another shape
-- or another quality keeps the growth. The map setting for garden growth speeds it up or stops it.
--
-- One topiary is looked at each time, and a grown one is no longer looked at, so they cost nothing in the long run.
local built = require("scripts.built")
local garden_air = require("scripts.garden-air")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local shape = require("scripts.topiary-shape")
local upgrade = require("scripts.upgrade")

local TOPIARY = "solarpunk-topiary"
local SPEED = "solarpunk-garden-growth-speed"
local STAGES = {0, 600, 1800, 7200} -- seconds of clean air until each
local UPDATE_TICKS, TURN = 30, 9 -- see scripts/own-turn.lua
local MIN_TICKS = 300 -- but no topiary more often than this

-- storage.topiaries: a queue of {topiary, tick = last looked at, seconds = grown, told = its status}, by unit number

local function tell(topiary, key, light)
  topiary.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk." .. key}}
end

-- `seconds`: how long it has grown, if known better than by its look.
local function add(topiary, seconds)
  storage.topiaries = storage.topiaries or queue.new()
  local stage = shape.get_look(topiary)
  if stage == #STAGES then return tell(topiary, "pond-grown", "green") end
  queue.add(storage.topiaries, topiary.unit_number, {topiary = topiary, tick = game.tick, seconds = seconds or STAGES[stage]})
  tell(topiary, "topiary-growing", "green")
end

local function visit(record)
  local topiary, tick = record.topiary, game.tick
  if not topiary.valid then return false end
  if tick - record.tick < MIN_TICKS then return end
  local seconds = (tick - record.tick) / 60 * settings.global[SPEED].value
  record.tick = tick
  local air = garden_air(topiary.surface, topiary.position)
  local key = air == 0 and "planter-dirty-air" or air < 1 and "planter-slowed" or "topiary-growing"
  if key ~= record.told then
    record.told = key
    tell(topiary, key, air == 0 and "yellow" or "green")
  end
  if air == 0 then return end
  record.seconds = record.seconds + seconds * air
  local stage = 1
  while STAGES[stage + 1] and record.seconds >= STAGES[stage + 1] do stage = stage + 1 end
  if stage ~= shape.get_look(topiary) then shape.set_look(topiary, stage) end
  if stage == #STAGES then
    tell(topiary, "pond-grown", "green")
    return false
  end
end

upgrade.remember(TOPIARY, function(topiary)
  local topiaries = storage.topiaries
  local at = topiaries and topiaries.index[topiary.unit_number]
  return {variation = topiary.graphics_variation, seconds = at and topiaries.list[at].seconds}
end)

return
{
  events = built.events(TOPIARY, function(topiary, event)
    -- A blueprint also remembers the growth of the topiary it copied.
    local old = upgrade.taken(topiary)
    if old then
      topiary.graphics_variation = old.variation
    elseif event.name ~= defines.events.on_entity_cloned then
      shape.set_look(topiary, 1)
    end
    add(topiary, old and old.seconds)
  end),
  on_nth_tick = own_turn(UPDATE_TICKS, TURN, function()
    if storage.topiaries and storage.topiaries.list[1] then queue.step(storage.topiaries, 1, visit) end
  end),
}
