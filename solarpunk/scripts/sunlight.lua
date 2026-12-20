-- Sunlight as the game sees it, for the scripts that run on the sun.
--
-- daylight() is the share of full sun a vanilla solar panel gets. Measured headless in 2.1.25, a
-- panel's output is exactly production * daylight * strength, on Nauvis (default and changed
-- dusk/evening/morning/dawn) and on every Space Age planet. Darkness is not the same curve: it
-- stops at 1 - min_brightness, and a formula built on it is off by up to 15% of full sun on Nauvis.

local sunlight = {}

local DARK = 0.5 -- surface darkness from which a solar furnace's lens gathers too little light

-- The share of full sun at `daytime` (default: now), in [0, 1], and the time of day:
-- "day" (full sun), "evening" (from dusk to evening, falling), "night" (none) or "morning"
-- (from morning to dawn, rising). The two ramps are linear.
function sunlight.daylight(surface, daytime)
  if surface.always_day then return 1, "day" end
  local t = daytime or surface.daytime
  local dusk, evening, morning, dawn = surface.dusk, surface.evening, surface.morning, surface.dawn
  if t < dusk or t >= dawn then return 1, "day" end
  if t < evening then return 1 - (t - dusk) / (evening - dusk), "evening" end
  if t < morning then return 0, "night" end
  return (t - morning) / (dawn - morning), "morning"
end

-- How strong the sun is on a surface, against Nauvis: its solar multiplier times its solar power.
function sunlight.strength(surface)
  return surface.solar_power_multiplier * surface.get_property("solar-power") / 100
end

-- Light enough for a solar furnace to smelt by.
function sunlight.is_sunny(surface)
  return surface.always_day or surface.darkness < DARK
end

return sunlight
