-- Solar furnaces (the 2x2 solar kiln and the 3x3 solar furnace) work only while the sun is up.
-- Once a second this checks each surface that has solar furnaces; when it turns dark or light,
-- every furnace there is paused or resumed. A paused furnace shows "Waiting for sunlight" instead
-- of "Disabled by script".

local built = require("scripts.built")

local FURNACES = {"solarpunk-solar-kiln", "solarpunk-solar-furnace"}
local IS_FURNACE = {}
for _, name in pairs(FURNACES) do IS_FURNACE[name] = true end
local UPDATE_TICKS = 60
local DARK = 0.5 -- surface darkness from which the lens gathers too little light

local waiting =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.waiting-for-sunlight"},
}

local function is_sunny(surface)
  return surface.always_day or surface.darkness < DARK
end

local function apply(furnace, sunny)
  furnace.disabled_by_script = not sunny
  furnace.custom_status = (not sunny) and waiting or nil
end

-- storage.furnaces[surface_index][unit_number] = furnace; storage.sunny[surface_index] = boolean
local function add(furnace)
  local index = furnace.surface.index
  storage.furnaces = storage.furnaces or {}
  storage.sunny = storage.sunny or {}
  storage.furnaces[index] = storage.furnaces[index] or {}
  storage.furnaces[index][furnace.unit_number] = furnace
  if storage.sunny[index] == nil then storage.sunny[index] = is_sunny(furnace.surface) end
  apply(furnace, storage.sunny[index])
end

local function rebuild()
  storage.furnaces = {}
  storage.sunny = {}
  for _, surface in pairs(game.surfaces) do
    for _, furnace in pairs(surface.find_entities_filtered{name = FURNACES}) do add(furnace) end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(function(entity)
  if IS_FURNACE[entity.name] then add(entity) end
end)

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function()
    if not storage.furnaces then return end
    for index, furnaces in pairs(storage.furnaces) do
      local surface = game.surfaces[index]
      if not (surface and next(furnaces)) then
        storage.furnaces[index] = nil
        storage.sunny[index] = nil
      else
        local sunny = is_sunny(surface)
        if sunny ~= storage.sunny[index] then
          storage.sunny[index] = sunny
          for unit, furnace in pairs(furnaces) do
            if furnace.valid then apply(furnace, sunny) else furnaces[unit] = nil end
          end
        end
      end
    end
  end,
}

return lib
