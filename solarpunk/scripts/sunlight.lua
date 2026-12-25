-- Sunlight as the game sees it, for the scripts that run on the sun.
--
-- daylight() is the share of full sun a vanilla solar panel gets. Measured headless in 2.1.25, a
-- panel's output is exactly production * daylight * strength, on Nauvis (default and changed
-- dusk/evening/morning/dawn) and on every Space Age planet. Darkness is not the same curve: it
-- stops at 1 - min_brightness, and a formula built on it is off by up to 15% of full sun on Nauvis.

local sunlight = {}

-- The day every map starts with, on Nauvis and on the planets of Space Age. The tooltips' averages are for this one.
sunlight.DAY = {dusk = 0.25, evening = 0.45, morning = 0.55, dawn = 0.75}

local SOFT_START = 0.05 -- a sunflower tracker gets full sun once a solar panel gets 5%, so the grid sees no step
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

-- The share of full sun a sunflower tracker gets while nothing shades it, when a solar panel gets `s`.
function sunlight.tracked(s)
  return s > 0 and math.min(1, s / SOFT_START) or 0
end

-- The average share of full sun over a whole day and night, for the tooltips (prototypes/final/average-output.lua): a solar
-- panel's, or what `gather` makes of that at each moment, such as sunlight.tracked.
local LOOKS = 1000 -- the curves are straight between hundredths of a day, so this is exact
function sunlight.average(gather)
  local total = 0
  for i = 1, LOOKS do
    local s = sunlight.daylight(sunlight.DAY, (i - 0.5) / LOOKS)
    total = total + (gather and gather(s) or s)
  end
  return total / LOOKS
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
