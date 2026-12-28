-- The looks of the journey tree, for its prototype and its scripts. All of them are one entity, and its graphics variation is
-- the look: 1 is the young tree, which has no flowers yet. From there on each stage has two, with open flowers and with closed ones.
local look = {}

-- Seconds in clean air until each stage: the first flowers after half an hour, and full-grown after three.
look.stages = {0, 1800, 5400, 10800}
look.first_flowers = 2 -- the stage from which it gives

look.sizes = {0.56, 0.64, 0.82, 1} -- of the picture of each stage, the last is 1

look.count = 1 + 2 * (#look.stages - 1)

function look.variation(stage, open)
  if stage < look.first_flowers then return 1 end
  return 2 * (stage - look.first_flowers) + (open and 2 or 3)
end

function look.stage_of(variation) return math.floor(variation / 2) + look.first_flowers - 1 end

function look.stage_after(seconds)
  local stage = 1
  while look.stages[stage + 1] and seconds >= look.stages[stage + 1] do stage = stage + 1 end
  return stage
end

return look
