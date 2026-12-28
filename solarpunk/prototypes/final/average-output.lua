-- What the tooltips of the wind and sun buildings say of their power: the most they make, the average, and for wind the
-- least. So a player knows how many to build. The numbers are for Nauvis, its day as every map starts with it, and a
-- tracker that nothing shades.
--
-- Where another planet has more wind than Nauvis, as with Krastorio 2 Spaced Out, one more line tells the most they make on the
-- windiest one.
--
-- They are worked out from what makes the power: each building's rating here, times the shares in scripts/wind.lua and
-- scripts/sunlight.lua. It runs last, when other mods have added their qualities and changed what they wanted to.

local wind = require("scripts.wind")
local sunlight = require("scripts.sunlight")

-- As the game writes power: "412.5 kW", "1.375 MW".
local function power(watts)
  local prefix, number = "kilo", string.format("%.4g", math.floor(watts / 100 + 0.5) / 10)
  if watts >= 1e6 then prefix, number = "mega", string.format("%.4g", watts / 1e6) end
  return {"", number .. " ", {"si-prefix-symbol-" .. prefix}, {"si-unit-symbol-watt"}}
end

local function line(name, watts, planet)
  local values = {}
  for quality, spec in pairs(data.raw["quality"]) do
    values[quality] = power(watts * (spec.default_multiplier or 1 + 0.3 * spec.level))
  end
  local label = {name}
  if planet then label = {"", label, " (", data.raw["planet"][planet].localised_name or {"space-location-name." .. planet}, ")"} end
  return {name = label, value = power(watts), quality_header = "quality-tooltip.maximum-power-output", quality_values = values}
end

-- Where there are other planets, the average says that it is Nauvis's.
local average = table_size(data.raw["planet"]) > 1 and "solarpunk.average-output-nauvis" or "solarpunk.average-output"

-- The planet with the most wind, if any has more than Nauvis.
local windiest, gale = nil, 1
for name, share in pairs(data.raw["mod-data"]["solarpunk-winds"].data) do
  if share > gale and data.raw["planet"][name] then windiest, gale = name, share end
end

-- `rating` is what the building, or the hidden part that works for it, makes at the most. The lines for the wind name it, as
-- the game puts a "Max. output" of its own under a turbine, which knows no quality.
local function tell(building, rating, share, calm, here) -- here: it stands on none of the windier planets
  local watts = util.parse_energy(rating) * 60
  local fields = building.custom_tooltip_fields or {}
  building.custom_tooltip_fields = fields
  fields[#fields + 1] = line(calm and "solarpunk.output-in-strong-wind" or "description.maximum-power-output", watts)
  if calm and windiest and not here then fields[#fields + 1] = line("solarpunk.output-in-strong-wind", watts * gale, windiest) end
  fields[#fields + 1] = line(average, watts * share)
  if calm then fields[#fields + 1] = line("solarpunk.output-in-calm", watts * calm) end
end

local interfaces, simple = data.raw["electric-energy-interface"], data.raw["simple-entity-with-owner"]
local windy = wind.average()
for _, name in pairs({"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2"}) do
  tell(interfaces[name], interfaces[name].energy_production, windy, wind.CALM)
end
local offshore = interfaces["solarpunk-offshore-wind-turbine"]
tell(offshore, offshore.energy_production, wind.at_sea(windy), wind.CALM_AT_SEA, true) -- a straight line of the wind on land, and so is its average

-- How far the substation at sea gathers its turbines, for every quality.
local substation = data.raw["electric-pole"]["solarpunk-offshore-substation"]
local function reach(spec)
  local further = spec and (spec.electric_pole_supply_area_distance_bonus or spec.level) or 0
  return {"solarpunk.tiles", string.format("%.4g", require("prototypes.base.offshore-reach") * math.min(64, substation.supply_area_distance + further))}
end
local reaches = {}
for quality, spec in pairs(data.raw["quality"]) do reaches[quality] = reach(spec) end
substation.custom_tooltip_fields =
  {{name = {"solarpunk.gathers-turbines"}, value = reach(), quality_header = "quality-tooltip.increases", quality_values = reaches}}

tell(data.raw["electric-pole"]["solarpunk-wind-pole"], interfaces["solarpunk-wind-pole-rotor"].energy_production, windy, wind.CALM)
tell(simple["solarpunk-sun-lily"], data.raw["solar-panel"]["solarpunk-sun-lily-power"].production, sunlight.average())
tell(simple["solarpunk-solar-canopy"], data.raw["solar-panel"]["solarpunk-solar-canopy-power"].production, sunlight.average())
tell(simple["solarpunk-sunflower-tracker"], interfaces["solarpunk-sunflower-tracker-power"].energy_production, sunlight.average(sunlight.tracked))
