-- The solar foundries' electric coils (prototypes/compat/solar-foundry.lua). By day a solar foundry melts with sunlight alone. While the sun is
-- away, its coils go on in its place wherever a pole reaches it. Without power it rests until the morning.
--
-- What draws the power is a hidden part under each foundry. While the foundry melts without the sun, it draws what the game's foundry would with
-- the same modules, and nothing at any other time. Its buffer holds one tick's worth, so its charge is the share of that power the network can
-- spare. Measured in 2.1.28: 0.25 at a quarter of the power, 1 at all of it or more. The foundry works that share of the turns, so it
-- slows down with its network as every machine does.
--
-- scripts/solar-furnace.lua keeps the foundries with the other solar furnaces' suns and turns, and has each looked at here once in every turn
-- without full sun: at night, or under a weak sun. In full sun nothing is looked at.

local built = require("scripts.built")

local FOUNDRY = "solarpunk-solar-foundry"
local COILS = FOUNDRY .. "-coils"
local SPARE = 0.01 -- a network that spares less gives nothing

local coils = {}

local NIGHT = {diode = defines.entity_status_diode.yellow, label = {"solarpunk.waiting-for-sunlight-or-power"}}
local LOW = {diode = defines.entity_status_diode.yellow, label = {"entity-status.low-power"}}

local full
local function full_power() -- joules a tick, without modules
  full = full or prototypes.entity[COILS].get_max_energy_usage()
  return full
end

-- storage.foundry_coils: the hidden part of each foundry, by the foundry's registration number
local function part_of(foundry)
  storage.foundry_coils = storage.foundry_coils or {}
  local id = script.register_on_object_destroyed(foundry)
  local part = storage.foundry_coils[id]
  if not (part and part.valid) then -- built twice: keep what it has
    part = foundry.surface.create_entity{name = COILS, position = foundry.position, force = foundry.force, create_build_effect_smoke = false}
    part.destructible = false
  end
  part.power_usage = 0
  storage.foundry_coils[id] = part
  return part
end

-- What scripts/solar-furnace.lua keeps of a foundry: {entity, part, draws = joules a tick, share = the share of them the network gave when it
-- last drew any, shows = what its status says, or "" while it works}
function coils.record(foundry)
  return {entity = foundry, part = part_of(foundry), draws = 0}
end

local function draw(record, joules)
  if record.draws == joules then return end
  record.draws = joules
  if joules > 0 then record.part.electric_buffer_size = joules end
  record.part.power_usage = joules
end

local function show(record, shows, status)
  if record.shows == shows then return end
  record.shows = shows
  record.entity.disabled_by_script = status ~= nil
  record.entity.custom_status = status
end

-- Sun for the coming turn, or if not, power. `works(share)` tells whether this turn is one of that share of all turns, and `resting` is what a
-- foundry says that has to wait for its turn in weak sunlight, nil at night.
function coils.look(record, sun, works, resting)
  local foundry, part = record.entity, record.part
  if not part.valid then
    part = part_of(foundry)
    record.part, record.draws, record.share = part, 0, nil
  end
  if record.draws > 0 then record.share = part.energy / record.draws end
  if sun then
    draw(record, 0)
    return show(record, "")
  end
  local share = part.energy > 0 and (record.share or 1) or 0
  -- A foundry that is paused in the middle of its work wants power, so that its share can be seen.
  local busy
  if record.shows == "" then busy = foundry.status == defines.entity_status.working else busy = foundry.is_crafting() end
  if busy then draw(record, full_power() * math.max(0.2, 1 + foundry.consumption_bonus))
  else
    draw(record, 0)
    record.share = nil
  end
  if share < SPARE then
    if resting then show(record, resting.label[2], resting) else show(record, "night", NIGHT) end
  elseif share > 1 - SPARE or works(share) then show(record, "")
  else show(record, "low", LOW) end
end

if not prototypes.entity[FOUNDRY] then return coils end

-- The foundries themselves come from scripts/solar-furnace.lua. A cloned foundry gets a part of its own, so a cloned part goes.
coils.events = built.events(COILS, function(part, event)
  if event.name == defines.events.on_entity_cloned then part.destroy() end
end)

-- Another mod moved the foundry: its part comes along.
coils.events[defines.events.script_raised_teleported] = function(event)
  local foundry = event.entity
  if foundry.name ~= FOUNDRY or not storage.foundry_coils then return end
  local part = storage.foundry_coils[script.register_on_object_destroyed(foundry)]
  if part and part.valid then part.teleport(foundry.position) end
end

coils.events[defines.events.on_object_destroyed] = function(event)
  local parts = storage.foundry_coils
  local part = parts and parts[event.registration_number]
  if not part then return end
  if part.valid then part.destroy() end
  parts[event.registration_number] = nil
end

return coils
