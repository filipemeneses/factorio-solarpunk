-- The one wind every wind machine follows: the wind pole's rotor, the wind turbines and the weather vane. It drifts
-- between calm and full over a few minutes. It is a function of the tick, with no random numbers,
-- so it is the same for every player. It rises and falls on every planet at once, but blows weaker on some.

local wind = {}

-- How strong the wind is on a planet, against Nauvis. To change the balance, change it here: the machines and their
-- texts with Space Age (prototypes/compat/space-age.lua) all read this table. A weak wind lowers calm and full alike.
wind.PLANETS =
{
  nauvis = 1,
  vulcanus = 1,
  gleba = 0.6,
  fulgora = 0.4, -- its lightning is the power to go for
  aquilo = 0.3, -- 300 hPa of air, against Nauvis's 1000. Only wind poles can stand there
}

-- Everywhere else, such as other mods' planets and surfaces made by a script, it blows as on Nauvis.
local ELSEWHERE = 1

-- Krastorio 2 Spaced Out gives the planets winds of its own, and with it the machines follow those instead
-- (prototypes/compat/krastorio.lua): the square root of a planet's, against the usual one, and never more than MOST.
wind.MOST = 2.5
function wind.from_speed(speed, usual) return math.min(wind.MOST, math.sqrt(speed / usual)) end

wind.CALM = 0.1 -- rotors never quite stop

-- Wind strength on Nauvis in [CALM, 1]: three slow waves of different lengths, so it never quite repeats.
function wind.strength(tick)
  local seconds = tick / 60
  local w = 0.55
    + 0.25 * math.sin(seconds * 2 * math.pi / 600)
    + 0.15 * math.sin(seconds * 2 * math.pi / 217 + 1.3)
    + 0.10 * math.sin(seconds * 2 * math.pi / 79 + 4.1)
  return math.min(1, math.max(wind.CALM, w))
end

-- At sea the same wind blows steadier: it rises and falls with the wind on land, but no hill or wood takes it away, so its calms are shallower.
wind.CALM_AT_SEA = 0.4
function wind.at_sea(strength)
  return wind.CALM_AT_SEA + (strength - wind.CALM) * (1 - wind.CALM_AT_SEA) / (1 - wind.CALM)
end

-- What the strength comes to on average over a long time, for the tooltips (prototypes/final/average-output.lua). It looks every
-- LOOK seconds, which is no simple share of any wave, so the looks fall evenly over all three.
local LOOKS, LOOK = 10000, 1009
function wind.average()
  local total = 0
  for i = 1, LOOKS do total = total + wind.strength(i * LOOK * 60) end
  return total / LOOKS
end

-- The share of that wind a surface gets. It never changes, so each machine keeps it from when it was built. The shares lie in the
-- mod-data, where another mod's winds take their place.
local shares
function wind.share(surface)
  shares = shares or prototypes.mod_data["solarpunk-winds"].data
  local planet = surface.planet
  return planet and shares[planet.name] or ELSEWHERE
end

return wind
