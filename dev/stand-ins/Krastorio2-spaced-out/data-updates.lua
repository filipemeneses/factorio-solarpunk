-- Saplings' technology is hidden, unless a mod that uses it is there. The recipe of the seeds loses its planet.
if not mods["Age-of-Production"] and not mods["lignumis"] then
  data.raw["technology"]["tree-seeding"].hidden = true
  data.raw["technology"]["tree-seeding"].hidden_in_factoriopedia = true
end
data.raw["recipe"]["tree-seed"].surface_conditions = nil

-- The planets' winds, which its turbine follows.
local WIND = "rubia-wind-speed"
data:extend({{type = "surface-property", name = WIND, default_value = 15, order = "r[rubia]-a"}})
data.raw["surface"]["space-platform"].surface_properties[WIND] = 0
for planet, speed in pairs({nauvis = 15, fulgora = 35, vulcanus = 80, gleba = 5, aquilo = 30}) do
  data.raw["planet"][planet].surface_properties[WIND] = speed
end
data.raw["solar-panel"]["kr-wind-turbine"].surface_conditions = {{property = WIND, min = 1}}
data.raw["solar-panel"]["kr-wind-turbine"].solar_coefficient_property = WIND
