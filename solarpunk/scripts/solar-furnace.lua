-- Solar furnaces (the 2x2 solar kiln, the 3x3 solar furnace and, with Space Age, the 5x5 solar foundry) work while the sun is up. The foundry can
-- also go on without it, on electricity: scripts/solar-foundry.lua.
-- Once a second this checks each surface that has solar furnaces; when it turns dark or light,
-- every furnace there is paused or resumed. A paused furnace shows "Waiting for sunlight" instead
-- of "Disabled by script". The furnaces are kept in SLICES groups, and each group has its own moment in the
-- second, always the same one: 3,000 furnaces in one tick took 3 ms.
--
-- Under a sun weaker than Nauvis's they work in turns of TURN seconds, as many as the light pays for: every
-- second turn on Gleba, one in five on Fulgora, one in a hundred on Aquilo. So their output follows the sunlight
-- exactly, whatever their quality and modules, for one look at each furnace every TURN seconds. Turns follow from
-- the time and the furnace's number, so furnaces side by side don't rest together. Under Nauvis's sun or a
-- stronger one nothing is looked at while the light stays the same. Only the foundries are looked at by night too, once every TURN seconds.

local built = require("scripts.built")
local sunlight = require("scripts.sunlight")
local coils = require("scripts.solar-foundry")

local FURNACES = {"solarpunk-solar-kiln", "solarpunk-solar-furnace"}
local FOUNDRY = "solarpunk-solar-foundry"
if prototypes.entity[FOUNDRY] then FURNACES[3] = FOUNDRY end
local FURNACE = "solarpunk-solar-furnace"
local OLD = "solarpunk-solar-furnace-two-modules" -- up to 0.12.0: see prototypes/base/solar-furnace.lua
local IS_FURNACE = {}
for _, name in pairs(FURNACES) do IS_FURNACE[name] = true end
local UPDATE_TICKS = 60
local SLICE_TICKS = 2
local SLICES = UPDATE_TICKS / SLICE_TICKS
local TURN = 5 -- seconds

local waiting =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.waiting-for-sunlight"},
}

-- The share of the day's turns the sun over a surface pays for, up to 1.
local function share_of(surface) return math.max(0, math.min(1, sunlight.strength(surface))) end

local function resting(sunny, share)
  return not sunny and waiting or
  {
    diode = defines.entity_status_diode.yellow,
    label = {"solarpunk.weak-sunlight", tostring(math.max(1, math.floor(share * 100 + 0.5)))},
  }
end

local function apply(furnace, sunny, share, works)
  furnace.disabled_by_script = not (sunny and works)
  furnace.custom_status = not (sunny and works) and resting(sunny, share) or nil
end

-- Whether it is a furnace's turn: over n turns floor(n * share) are, evenly spread.
local function its_turn(unit, second, share)
  if share >= 1 then return true end
  local turn = math.floor((second + unit) / TURN) + unit
  return math.floor((turn + 1) * share) > math.floor(turn * share)
end

local function look(record, unit, second, sunny, share)
  coils.look(record, sunny and its_turn(unit, second, share), sunny and resting(sunny, share) or nil, its_turn, unit, second)
end

-- storage.furnaces[surface_index][slice][unit_number] = furnace; storage.sunny[surface_index] = boolean
-- storage.foundries[surface_index][slice][unit_number] = the solar foundry's record (scripts/solar-foundry.lua). They have TURN times as many
-- slices: each holds those that start a turn in the same moment.
-- storage.furnace_share[surface_index] = the share its furnaces follow now
-- storage.furnace_changed[surface_index] = true for the second in which one of these two changed
local function add(furnace)
  local index, unit = furnace.surface.index, furnace.unit_number
  local foundry = furnace.name == FOUNDRY
  local kept = foundry and storage.foundries or storage.furnaces
  local slices = kept[index] or {}
  kept[index] = slices
  -- Those with the same turn, every TURNth number, are spread over all slices.
  local slice = math.floor(unit / TURN) % SLICES
  if foundry then slice = slice + -unit % TURN * SLICES end
  slices[slice] = slices[slice] or {}
  slices[slice][unit] = foundry and coils.record(furnace) or furnace
  if storage.sunny[index] == nil then storage.sunny[index] = sunlight.is_sunny(furnace.surface) end
  local share = storage.furnace_share[index] or share_of(furnace.surface)
  storage.furnace_share[index] = share
  local sunny, second = storage.sunny[index], math.floor(game.tick / UPDATE_TICKS)
  if foundry then look(slices[slice][unit], unit, second, sunny, share) else apply(furnace, sunny, share, its_turn(unit, second, share)) end
end

-- What is asked for a module slot that is gone is left out.
local function without_second_slot(plan)
  local kept = {}
  for _, wish in pairs(plan) do
    local spots = {}
    for _, spot in pairs(wish.items.in_inventory or {}) do
      if spot.inventory ~= defines.inventory.crafter_modules or spot.stack == 0 then spots[#spots + 1] = spot end
    end
    if spots[1] then kept[#kept + 1] = {id = wish.id, items = {in_inventory = spots}} end
  end
  return kept
end

-- A furnace with two module slots, from an older save or a blueprint of one, becomes today's in place. Its second
-- module moves to the first slot if that is empty, or else lies beside it, marked for robots. Gives how many lie there.
local function replace_old(old)
  local surface, position, force = old.surface, old.position, old.force
  local doomed, last_user, finished = old.to_be_deconstructed(), old.last_user, old.products_finished
  local slots, spare = old.get_module_inventory(), nil
  if slots[2].valid_for_read then
    if not slots[1].valid_for_read then slots[1].swap_stack(slots[2])
    else
      spare = {name = slots[2].name, count = slots[2].count, quality = slots[2].quality}
      slots[2].clear()
    end
  end
  local proxy = old.item_request_proxy
  local wanted, unwanted = proxy and without_second_slot(proxy.insert_plan), proxy and without_second_slot(proxy.removal_plan)
  if proxy then proxy.destroy() end
  -- the game's own fast replacement: keeps the ore, the plates, the work under way and the wires
  local new = surface.create_entity
  {
    name = FURNACE, position = position, direction = old.direction, force = force, quality = old.quality,
    fast_replace = true, spill = false, -- or the old building itself would drop out
    raise_built = true, create_build_effect_smoke = false,
  }
  if spare then
    surface.spill_item_stack{position = position, stack = spare, force = force, allow_belts = false}
  end
  if new then
    new.products_finished = finished
    if last_user then new.last_user = last_user end
    if wanted and (wanted[1] or unwanted[1]) then
      surface.create_entity{name = "item-request-proxy", position = position, force = force, target = new, modules = wanted, removal_plan = unwanted}
    end
    if doomed then new.order_deconstruction(force) end
  end
  return spare and spare.count or 0
end

local function replace_all_old()
  local spare = {} -- by force
  for _, surface in pairs(game.surfaces) do
    for _, old in pairs(surface.find_entities_filtered{name = OLD}) do
      local force = old.force.index
      spare[force] = (spare[force] or 0) + replace_old(old)
    end
  end
  for force, count in pairs(spare) do
    if count > 0 then game.forces[force].print({"solarpunk.one-module-slot", tostring(count)}) end
  end
end

local function rebuild()
  for _, slices in pairs(storage.foundries or {}) do
    for _, foundries in pairs(slices) do
      for _, record in pairs(foundries) do coils.forget(record) end
    end
  end
  storage.furnaces = {}
  storage.foundries = {}
  storage.sunny = {}
  storage.furnace_share = {}
  storage.furnace_changed = {}
  for _, surface in pairs(game.surfaces) do
    for _, furnace in pairs(surface.find_entities_filtered{name = FURNACES}) do add(furnace) end
  end
end

local function none_left(slices)
  for slice, furnaces in pairs(slices or {}) do
    if next(furnaces) then return false end
    slices[slice] = nil
  end
  return true
end

local function look_at_the_suns()
  for index in pairs(storage.sunny) do
    local surface = game.surfaces[index]
    if not surface or (none_left(storage.furnaces[index]) and none_left(storage.foundries[index])) then
      storage.furnaces[index], storage.foundries[index], storage.sunny[index] = nil, nil, nil
      storage.furnace_share[index], storage.furnace_changed[index] = nil, nil
    else
      local sunny, share = sunlight.is_sunny(surface), share_of(surface)
      storage.furnace_changed[index] = sunny ~= storage.sunny[index] or share ~= storage.furnace_share[index] or nil
      storage.sunny[index], storage.furnace_share[index] = sunny, share
    end
  end
end

local lib = {}

lib.on_init = rebuild
function lib.on_configuration_changed()
  replace_all_old()
  rebuild()
end

lib.events = built.events({OLD, table.unpack(FURNACES)}, function(entity)
  if not storage.foundries then rebuild() end
  if IS_FURNACE[entity.name] then add(entity) elseif entity.name == OLD then replace_old(entity) end
end)

lib.on_nth_tick =
{
  [SLICE_TICKS] = function(event)
    if not storage.foundries then return rebuild() end
    local slice, second = event.tick % UPDATE_TICKS / SLICE_TICKS, math.floor(event.tick / UPDATE_TICKS)
    if slice == 0 then look_at_the_suns() end
    for index, slices in pairs(storage.furnaces) do
      local sunny, share, changed = storage.sunny[index], storage.furnace_share[index], storage.furnace_changed[index]
      if changed or (sunny and share < 1) then
        local furnaces = slices[slice] or {}
        for unit, furnace in pairs(furnaces) do
          if changed or (second + unit) % TURN == 0 then -- a fifth of them start a turn each second
            if furnace.valid then apply(furnace, sunny, share, its_turn(unit, second, share)) else furnaces[unit] = nil end
          end
        end
      end
    end
    for index, slices in pairs(storage.foundries) do
      local sunny, share, changed = storage.sunny[index], storage.furnace_share[index], storage.furnace_changed[index]
      if changed or not sunny or share < 1 then
        for turn = changed and 0 or second % TURN, changed and TURN - 1 or second % TURN do
          local foundries = slices[slice + turn * SLICES] or {}
          for unit, record in pairs(foundries) do
            if record.entity.valid then look(record, unit, second, sunny, share) else foundries[unit] = nil end
          end
        end
      end
    end
  end,
}

return lib
