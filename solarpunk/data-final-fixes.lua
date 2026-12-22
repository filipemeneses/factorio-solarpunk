-- The steam thruster's push is steam's fuel value times its effectivity, and is meant for 10 kJ. By now every
-- mod has had its say: a value another mod chose is kept and allowed for, and one it took away is put back.
local steam, engine = data.raw["fluid"]["steam"], (data.raw["thruster"] or {})["solarpunk-steam-thruster"]
if steam and engine then
  if not steam.fuel_value or util.parse_energy(steam.fuel_value) <= 0 then steam.fuel_value = "10kJ" end
  local scale = 10000 / util.parse_energy(steam.fuel_value)
  for _, performance in pairs({engine.min_performance, engine.max_performance}) do
    performance.effectivity = performance.effectivity * scale
  end
end

-- A better sprinkler is sturdier. It must not drink faster, as better crafting machines work faster.
local speeds = {}
for quality in pairs(data.raw["quality"]) do speeds[quality] = 1 end
data.raw["assembling-machine"]["solarpunk-sprinkler"].crafting_speed_quality_multiplier = speeds
