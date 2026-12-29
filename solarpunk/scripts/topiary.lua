-- Topiaries wither in polluted air and recover in clean air (scripts/clean-air.lua). Pollution thins the leaves, browns
-- them and at last leaves bare twigs, but the topiary never dies of it, so there is always something to bring back. At
-- twice the clean limit that takes an hour, and in dirtier air less, down to a quarter of it. Clean air brings it all back in
-- an hour. A change of shape or of quality keeps its health, and the map setting for garden growth speeds both up or stops them.
--
-- The air can turn at any time, so every topiary stays in the queue. One is looked at each time, however many there are.
local built = require("scripts.built")
local clean_air_limit = require("scripts.clean-air")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local shape = require("scripts.topiary-shape")
local upgrade = require("scripts.upgrade")

local TOPIARY = "solarpunk-topiary"
local SPEED = "solarpunk-garden-growth-speed"
local SECONDS = 3600 -- from healthy to bare in air twice as dirty as clean air may be, and back in clean air
local FASTEST = 4 -- times that in the dirtiest air
local STEPS = shape.looks - 1
local UPDATE_TICKS, TURN = 30, 9 -- see scripts/own-turn.lua
local MIN_TICKS = 300 -- but no topiary more often than this

-- storage.topiaries: a queue of {topiary, tick = last looked at, worn = 0 healthy to 1 bare, told = its status}, by unit number

local function tell(topiary, key, light)
  topiary.custom_status = {diode = defines.entity_status_diode[light], label = {"solarpunk." .. key}}
end

-- `worn`: how far it has withered, if known better than by its look.
local function add(topiary, worn)
  storage.topiaries = storage.topiaries or queue.new()
  worn = worn or (shape.get_look(topiary) - 1) / STEPS
  local told = worn > 0 and "planter-recovering" or "topiary-healthy"
  queue.add(storage.topiaries, topiary.unit_number, {topiary = topiary, tick = game.tick, worn = worn, told = told})
  tell(topiary, told, "green")
end

local function visit(record)
  local topiary, tick = record.topiary, game.tick
  if not topiary.valid then return false end
  if tick - record.tick < MIN_TICKS then return end
  local change = (tick - record.tick) / 60 * settings.global[SPEED].value / SECONDS
  record.tick = tick
  local dirt = topiary.surface.get_pollution(topiary.position) / math.max(clean_air_limit(), 1) - 1 -- above 0 is polluted
  local worn = record.worn
  if dirt > 0 then
    worn = math.min(worn + change * math.min(dirt, FASTEST), 1)
  else
    worn = math.max(worn - change, 0)
  end
  record.worn = worn
  local look = math.floor(worn * STEPS) + 1
  if look ~= shape.get_look(topiary) then shape.set_look(topiary, look) end
  local key = dirt > 0 and (worn == 1 and "planter-dirty-air" or "topiary-withering") or worn > 0 and "planter-recovering" or "topiary-healthy"
  if key ~= record.told then
    record.told = key
    tell(topiary, key, dirt > 0 and "yellow" or "green")
  end
end

upgrade.remember(TOPIARY, function(topiary)
  local topiaries = storage.topiaries
  local at = topiaries and topiaries.index[topiary.unit_number]
  return {variation = topiary.graphics_variation, worn = at and topiaries.list[at].worn}
end)

return
{
  events = built.events(TOPIARY, function(topiary, event)
    -- A blueprint also remembers how withered the topiary was that it copied. A new one is healthy.
    local old = upgrade.taken(topiary)
    if old then
      topiary.graphics_variation = old.variation
    elseif event.name ~= defines.events.on_entity_cloned then
      shape.set_look(topiary, 1)
    end
    add(topiary, old and old.worn)
  end),
  on_nth_tick = own_turn.add(UPDATE_TICKS, TURN, function()
    if storage.topiaries and storage.topiaries.list[1] then queue.step(storage.topiaries, 1, visit) end
  end),
}
