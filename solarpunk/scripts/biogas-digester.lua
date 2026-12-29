-- The biogas digester's drum floats on the gas in its pipes, as a gasholder does: it rises as the
-- pipes, tanks and generators joined to it fill, and sinks as they empty. (The digester's own share
-- would not do: the engine passes it on at once, and it stays at nothing until everything else is full.)
-- So all digesters on one network stand equally high.
--
-- The prototype can only draw one picture, the empty digester, so this script draws the drum and its
-- shadow over it at one of 16 heights (animations that stand still, each frame a height). The drum
-- moves one height at a time, and only a digester whose drum moves is redrawn. On Aquilo a frozen drum
-- stands still under a picture of frost for its height, and catches up when it thaws. A drum that nobody sees
-- rests, as asking for the gas is most of the work here. When someone comes near, it is at its height at once.
--
-- The script also keeps the fertilizer from ever stopping the gas. A furnace waits when its output slot
-- is full, so any fertilizer over HELD goes back into the pit, long before the stack is full. With
-- Space Age, a fish that goes off inside lands in that slot too, where it would shut the fertilizer out:
-- the script feeds it to the pit as spoilage, or sets it aside in the trash slot until the pit is free.

local built = require("scripts.built")
local in_view = require("scripts.in-view")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")

local NAME = "solarpunk-biogas-digester"
local FERTILIZER = require("scripts.bag")
-- Each digester is looked at every 15 ticks, a fifth of them at a time. From 50 on it takes longer: 200 a second at most.
local UPDATE_TICKS, ROUND = 3, 5
local PER_UPDATE = 10
local LEVELS = 16
local HELD = 50 -- fertilizer: half a stack
local OUTPUT_TICKS = 60 -- the output slot is looked at this often
-- Without Space Age nothing freezes or spoils, so there is less to look at.
local FREEZES, SPOILS = script.feature_flags.freezing, script.feature_flags.spoiling
local WAYS = {[defines.direction.north] = "", [defines.direction.east] = "-east",
              [defines.direction.south] = "-south", [defines.direction.west] = "-west"}

local function wanted_level(digester)
  local gas, room = digester.get_fluid_count(), digester.get_fluid_capacity(1)
  local next = digester.get_fluid_box_neighbours(1)[1]
  if next and next.entity.has_fluid_segment(next.index) then
    local stored = next.entity.get_fluid_segment_fluid(next.index)
    gas = gas + (stored and stored.amount or 0)
    room = room + next.entity.get_fluid_segment_capacity(next.index)
  end
  return 1 + math.floor(math.min(1, gas / room) * (LEVELS - 1) + 0.5)
end

-- A mirrored digester has no picture. Turned half round instead, its pipe leaves on the same side.
local function unmirror(digester)
  if not digester.mirroring then return end
  digester.mirroring = false
  digester.direction = (digester.direction + 8) % 16
end

local function erase(record)
  for _, name in pairs{"drum", "shadow", "frost"} do
    local part = record[name]
    if part and part.valid then part.destroy() end
    record[name] = nil
  end
end

local function draw_part(record, suffix)
  return rendering.draw_animation{animation = NAME .. WAYS[record.direction] .. suffix,
    surface = record.digester.surface, target = record.digester, render_layer = "object",
    animation_speed = 0, animation_offset = record.level - 1}
end

-- The render objects vanish with their digester. Of one layer, the last drawn lies on top.
local function draw(record)
  record.direction = record.digester.direction
  record.shadow = draw_part(record, "-level-shadow")
  record.drum = draw_part(record, "-level")
  if record.digester.frozen then record.frost = draw_part(record, "-level-frozen") end
end

-- storage.digesters: a queue of records, by the digester's unit number
local function add(digester)
  if storage.digesters.index[digester.unit_number] then return end
  unmirror(digester)
  local record = {digester = digester, level = wanted_level(digester), seen = true}
  draw(record)
  queue.add(storage.digesters, digester.unit_number, record)
end

-- Something other than fertilizer in the output slot: feedstock that spoiled.
local function set_aside(digester, slot)
  local trash = digester.get_inventory(defines.inventory.crafter_trash)
  if trash then trash.insert(slot) end
  slot.clear() -- a full trash slot's overflow goes into the pit
end

local function digest_trash(digester)
  local trash = digester.get_inventory(defines.inventory.crafter_trash)
  if not trash or trash.is_empty() then return end
  local input = digester.get_inventory(defines.inventory.crafter_input)
  if not input.is_empty() or digester.is_crafting() then return end
  local moved = input.insert(trash[1])
  if moved > 0 then trash[1].count = trash[1].count - moved end
end

-- `at_once`: nobody saw the drum until now, so it need not be seen moving.
local function move_drum(record, digester, at_once)
  local frozen, level = FREEZES and digester.frozen, record.level
  local wanted = frozen and level or wanted_level(digester)
  if wanted ~= level then record.level = at_once and wanted or level + (wanted > level and 1 or -1) end
  if digester.direction ~= record.direction or frozen ~= (record.frost ~= nil)
    or not (record.drum.valid and record.shadow.valid) or frozen and not record.frost.valid then
    erase(record) -- turned, frozen or thawed, or another mod or a command cleared the pictures
    draw(record)
  elseif wanted ~= level then
    record.drum.animation_offset = record.level - 1
    record.shadow.animation_offset = record.level - 1
  end
end

local function look_at_output(digester)
  local slot = digester.get_output_inventory()[1]
  if slot.valid_for_read then
    if slot.name ~= FERTILIZER then set_aside(digester, slot)
    elseif slot.count > HELD then slot.count = HELD end
  end
  if SPOILS then digest_trash(digester) end
end

local function visit(record, tick)
  local digester = record.digester
  if not digester.valid then return false end
  local seen = in_view.building(tick, record, digester)
  if seen then
    unmirror(digester)
    move_drum(record, digester, not record.seen)
  end
  record.seen = seen
  if tick - (record.looked or 0) >= OUTPUT_TICKS then
    record.looked = tick
    unmirror(digester)
    look_at_output(digester)
  end
end

local function rebuild()
  for _, record in pairs(storage.digesters and storage.digesters.list or {}) do erase(record) end
  storage.digesters = queue.new()
  for _, surface in pairs(game.surfaces) do
    for _, digester in pairs(surface.find_entities_filtered{name = NAME}) do add(digester) end
  end
end

local function turned(event)
  local digester = event.entity
  if digester.name ~= NAME or not storage.digesters then return end
  local record = storage.digesters.list[storage.digesters.index[digester.unit_number]]
  if record then visit(record, event.tick) end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(NAME, function(entity)
  if entity.name ~= NAME then return end
  if storage.digesters then add(entity) else rebuild() end
end)
lib.events[defines.events.on_player_rotated_entity] = turned
lib.events[defines.events.on_player_flipped_entity] = turned

lib.on_nth_tick = own_turn.add(UPDATE_TICKS, 2, function(event)
  if not storage.digesters then return rebuild() end
  local part = queue.part(storage.digesters, math.floor(event.tick / UPDATE_TICKS), ROUND)
  queue.step(storage.digesters, math.min(part, PER_UPDATE), visit, event.tick)
end)

return lib
