-- The solar rover's battery. The rover's motor burns a hidden charge item (prototypes/base/
-- solar-rover.lua), so the engine drains it exactly as the rover drives and the car's fuel bar
-- shows it. This script charges it by daylight.
--
-- Every UPDATE_TICKS, each rover gains CHARGE_POWER times the sun its surface gets: the light a
-- solar panel sees times the surface's solar multiplier and, with Space Age, the planet's solar
-- power (scripts/sunlight.lua). In daylight on Nauvis that is twice what the motor uses, and a full
-- battery outlasts a whole night of driving.
--
-- It never strands anyone. Charge never drops below RESERVE: a rover that runs flat keeps that
-- last bit topped up for free, at reduced power (lower acceleration and top speed), so it can
-- always crawl home. It leaves reserve once the sun has charged it to RESERVE_EXIT.

local built = require("scripts.built")
local own_turn = require("scripts.own-turn")
local sunlight = require("scripts.sunlight")

local ROVER = "solarpunk-solar-rover"
local CHARGE = "solarpunk-solar-rover-charge"
local UPDATE_TICKS = 10
local CHARGE_POWER = 200000 -- watts in full sun on Nauvis; the motor uses 100 kW
local RESERVE = 0.05        -- of capacity: the floor a flat battery is held at
local RESERVE_EXIT = 0.10   -- of capacity: charge that ends reserve power
local RESERVE_POWER = 0.25  -- the rover's effectivity on reserve power: a quarter of its power, about half speed

local on_reserve =
{
  diode = defines.entity_status_diode.yellow,
  label = {"solarpunk.on-reserve-power"},
}

local capacity_cache
local function capacity()
  capacity_cache = capacity_cache or prototypes.item[CHARGE].fuel_value
  return capacity_cache
end

local function charge_of(rover)
  local burner = rover.burner
  return burner.currently_burning and burner.remaining_burning_fuel or 0
end

local function set_charge(rover, joules)
  local burner = rover.burner
  if not burner.currently_burning then burner.currently_burning = CHARGE end
  burner.remaining_burning_fuel = joules
end

local function set_reserve(rover, reserve)
  local unit = rover.unit_number
  if (storage.reserve[unit] or false) == reserve then return end
  storage.reserve[unit] = reserve or nil
  rover.effectivity_modifier = reserve and RESERVE_POWER or 1
  rover.custom_status = reserve and on_reserve or nil
end

-- storage.rovers[unit_number] = rover; storage.reserve[unit_number] = true while on reserve power
local function add(rover, fill)
  storage.rovers = storage.rovers or {}
  storage.reserve = storage.reserve or {}
  storage.rovers[rover.unit_number] = rover
  -- A new rover leaves the factory charged, and so does one that has no charge at all (one
  -- from before the battery, whose motor had nothing to burn).
  if fill or not rover.burner.currently_burning then
    set_charge(rover, capacity())
    storage.reserve[rover.unit_number] = nil
    rover.effectivity_modifier, rover.custom_status = 1, nil -- a clone comes with those of a rover on reserve power
  end
end

local function rebuild()
  local reserve = storage.reserve or {}
  storage.rovers = {}
  storage.reserve = {}
  for _, surface in pairs(game.surfaces) do
    for _, rover in pairs(surface.find_entities_filtered{name = ROVER}) do
      storage.reserve[rover.unit_number] = reserve[rover.unit_number]
      if not reserve[rover.unit_number] and rover.effectivity_modifier == RESERVE_POWER then -- a clone from up to 0.12.0
        rover.effectivity_modifier, rover.custom_status = 1, nil
      end
      add(rover, false)
    end
  end
end

local function update()
  local rovers = storage.rovers
  if not (rovers and next(rovers)) then return end
  local full = capacity()
  local floor = full * RESERVE
  local suns = {} -- per surface index, worked out once an update
  for unit, rover in pairs(rovers) do
    if not rover.valid then
      rovers[unit] = nil
      storage.reserve[unit] = nil
    else
      local surface = rover.surface
      local light = suns[surface.index]
      if not light then
        light = sunlight.daylight(surface) * sunlight.strength(surface)
        suns[surface.index] = light
      end
      local before = charge_of(rover)
      local after = math.min(full, before + CHARGE_POWER * light * UPDATE_TICKS / 60)
      if after <= floor then
        after = floor
        set_reserve(rover, true)
      elseif after >= full * RESERVE_EXIT then
        set_reserve(rover, false)
      end
      if after ~= before then set_charge(rover, after) end
    end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(ROVER, function(entity)
  if entity.name == ROVER then add(entity, true) end
end)

lib.on_nth_tick = own_turn.add(UPDATE_TICKS, 7, update)

return lib
