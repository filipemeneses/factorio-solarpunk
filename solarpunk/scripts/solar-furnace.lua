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
lib.on_configuration_changed = rebuild

lib.events = built.events(FURNACES, function(entity)
  if IS_FURNACE[entity.name] then add(entity) end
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
