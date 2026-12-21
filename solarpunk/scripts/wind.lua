-- The one wind every wind machine follows: the wind pole's rotor and both wind turbines. It drifts
-- between calm and full over a few minutes. It is a function of the tick, with no random numbers,
-- so it is the same for every player.

local CALM = 0.1 -- rotors never quite stop

-- Wind strength in [CALM, 1]: three slow waves of different lengths, so it never quite repeats.
return function(tick)
  local seconds = tick / 60
  local w = 0.55
    + 0.25 * math.sin(seconds * 2 * math.pi / 600)
    + 0.15 * math.sin(seconds * 2 * math.pi / 217 + 1.3)
    + 0.10 * math.sin(seconds * 2 * math.pi / 79 + 4.1)
  return math.min(1, math.max(CALM, w))
end
