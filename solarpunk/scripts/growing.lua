-- Plants that climb over a building in stages: the vines of the timber canopy and the root arch. In clean air they grow at full
-- speed, in dirty air slower, down to not at all (scripts/garden-air.lua), or everywhere alike if they are used to worse. Nothing ever
-- shrinks back. The map setting for garden growth speeds it up or stops it.
--
-- One building is looked at each time, and a grown one is no longer looked at, so they cost nothing in the long run.
local garden_air = require("scripts.garden-air")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")

local SPEED = "solarpunk-garden-growth-speed"
local UPDATE_TICKS, TURN = 30, 5 -- see scripts/own-turn.lua
local MIN_TICKS = 300 -- but no building more often than this

local growing = {}
local kinds = {} -- by the buildings' names

-- kind: stages = {seconds of growth until each}, get(entity) = its stage, set(entity, stage) shows one and returns the building, which
-- may be another by then, status = the text while it grows, any_air = true if the air doesn't matter
function growing.kind(names, kind)
  for _, name in pairs(names) do kinds[name] = kind end
end

local function tell(entity, key, light)
  entity.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk." .. key}}
end

-- storage.canopies: a queue of {entity, tick = last looked at, seconds = grown, told = its status}, by unit number. (Only canopies
-- grew at first, and records from before 0.23.0 have the building under `canopy`.)
-- `seconds`: how long it has grown, if known better than by its look.
function growing.add(entity, seconds)
  storage.canopies = storage.canopies or queue.new()
  local kind = kinds[entity.name]
  local stage = kind.get(entity)
  if stage == #kind.stages then return tell(entity, "pond-grown", "green") end
  queue.add(storage.canopies, entity.unit_number, {entity = entity, tick = game.tick, seconds = seconds or kind.stages[stage]})
  tell(entity, kind.status, "green")
end

-- How long a building has grown, or nil if it is grown or unknown.
function growing.seconds(entity)
  local all = storage.canopies
  local at = all and all.index[entity.unit_number]
  return at and all.list[at].seconds
end

local function visit(record)
  local entity, tick = record.entity or record.canopy, game.tick
  if not entity.valid then return false end
  if tick - record.tick < MIN_TICKS then return end
  local seconds = (tick - record.tick) / 60 * settings.global[SPEED].value
  record.tick = tick
  local kind = kinds[entity.name]
  if not kind.any_air then
    local air = garden_air(entity.surface, entity.position)
    local key = air == 0 and "planter-dirty-air" or air < 1 and "planter-slowed" or kind.status
    if key ~= record.told then
      record.told = key
      tell(entity, key, air == 0 and "yellow" or "green")
    end
    if air == 0 then return end
    seconds = seconds * air
  end
  record.seconds = record.seconds + seconds
  local stages, stage = kind.stages, 1
  while stages[stage + 1] and record.seconds >= stages[stage + 1] do stage = stage + 1 end
  if stage == kind.get(entity) then return end
  local now = kind.set(entity, stage)
  if now ~= entity then
    if now then growing.add(now, record.seconds) end
    return false
  elseif stage == #stages then
    tell(entity, "pond-grown", "green")
    return false
  end
end

growing.lib =
{
  on_init = function() storage.canopies = queue.new() end,
  on_nth_tick = own_turn.add(UPDATE_TICKS, TURN, function()
    if storage.canopies and storage.canopies.list[1] then queue.step(storage.canopies, 1, visit) end
  end),
}

return growing
