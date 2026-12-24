-- Solar furnaces (the 2x2 solar kiln and the 3x3 solar furnace) work only while the sun is up.
-- Once a second this checks each surface that has solar furnaces; when it turns dark or light,
-- every furnace there is paused or resumed. A paused furnace shows "Waiting for sunlight" instead
-- of "Disabled by script".
--
-- Under a sun weaker than Nauvis's they work in turns of TURN seconds, as many as the light pays for: every
-- second turn on Gleba, one in five on Fulgora, one in a hundred on Aquilo. So their output follows the sunlight
-- exactly, whatever their quality and modules, for one look at each furnace every TURN seconds. Turns follow from
-- the time and the furnace's number, so furnaces side by side don't rest together. Under Nauvis's sun or a
-- stronger one nothing is looked at while the light stays the same.

local built = require("scripts.built")
local sunlight = require("scripts.sunlight")

local FURNACES = {"solarpunk-solar-kiln", "solarpunk-solar-furnace"}
local FURNACE = "solarpunk-solar-furnace"
local OLD = "solarpunk-solar-furnace-two-modules" -- up to 0.12.0: see prototypes/base/solar-furnace.lua
local IS_FURNACE = {}
for _, name in pairs(FURNACES) do IS_FURNACE[name] = true end
local UPDATE_TICKS = 60
local TURN = 5 -- seconds

local waiting =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.waiting-for-sunlight"},
}

-- The share of the day's turns the sun over a surface pays for, up to 1.
local function share_of(surface) return math.max(0, math.min(1, sunlight.strength(surface))) end

local function apply(furnace, sunny, share, works)
  furnace.disabled_by_script = not (sunny and works)
  furnace.custom_status = not sunny and waiting or not works and
  {
    diode = defines.entity_status_diode.yellow,
    label = {"solarpunk.weak-sunlight", tostring(math.max(1, math.floor(share * 100 + 0.5)))},
  } or nil
end

-- Whether it is a furnace's turn: over n turns floor(n * share) are, evenly spread.
local function its_turn(unit, second, share)
  if share >= 1 then return true end
  local turn = math.floor((second + unit) / TURN) + unit
  return math.floor((turn + 1) * share) > math.floor(turn * share)
end

-- storage.furnaces[surface_index][unit_number] = furnace; storage.sunny[surface_index] = boolean
-- storage.furnace_share[surface_index] = the share its furnaces follow now
local function add(furnace)
  local index = furnace.surface.index
  storage.furnaces = storage.furnaces or {}
  storage.sunny = storage.sunny or {}
  storage.furnaces[index] = storage.furnaces[index] or {}
  storage.furnaces[index][furnace.unit_number] = furnace
  if storage.sunny[index] == nil then storage.sunny[index] = sunlight.is_sunny(furnace.surface) end
  storage.furnace_share = storage.furnace_share or {}
  local share = storage.furnace_share[index] or share_of(furnace.surface)
  storage.furnace_share[index] = share
  apply(furnace, storage.sunny[index], share, its_turn(furnace.unit_number, math.floor(game.tick / UPDATE_TICKS), share))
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
  storage.furnaces = {}
  storage.sunny = {}
  storage.furnace_share = {}
  for _, surface in pairs(game.surfaces) do
    for _, furnace in pairs(surface.find_entities_filtered{name = FURNACES}) do add(furnace) end
  end
end

local lib = {}

lib.on_init = rebuild
function lib.on_configuration_changed()
  replace_all_old()
  rebuild()
end

lib.events = built.events({FURNACES[1], FURNACES[2], OLD}, function(entity)
  if IS_FURNACE[entity.name] then add(entity) elseif entity.name == OLD then replace_old(entity) end
end)

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function(event)
    if not storage.furnaces then return end
    storage.furnace_share = storage.furnace_share or {}
    local second = math.floor(event.tick / UPDATE_TICKS)
    for index, furnaces in pairs(storage.furnaces) do
      local surface = game.surfaces[index]
      if not (surface and next(furnaces)) then
        storage.furnaces[index] = nil
        storage.sunny[index], storage.furnace_share[index] = nil, nil
      else
        local sunny, share = sunlight.is_sunny(surface), share_of(surface)
        local changed = sunny ~= storage.sunny[index] or share ~= storage.furnace_share[index]
        storage.sunny[index], storage.furnace_share[index] = sunny, share
        if changed or (sunny and share < 1) then
          for unit, furnace in pairs(furnaces) do
            if changed or (second + unit) % TURN == 0 then -- a fifth of them start a turn each second
              if furnace.valid then apply(furnace, sunny, share, its_turn(unit, second, share)) else furnaces[unit] = nil end
            end
          end
        end
      end
    end
  end,
}

return lib
