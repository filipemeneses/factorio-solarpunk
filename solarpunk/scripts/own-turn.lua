-- A regular update on ticks of its own. on_nth_tick[10] falls on the ticks that divide by 10, together
-- with every other feature's, so their work piles up in one tick. This gives each a turn of its own:
-- update(event) runs on every tick whose remainder by `every` is `turn`.
--
-- Turns taken: of every 10 ticks, 1 wind poles, 2 wind turbines, 4 pocket forests, 7 solar rovers and 8 weather vanes; of every
-- 20, 3 gardens and 13 garden domes; of every 30, 5 timber canopies, 6 journey trees, 9 topiaries, 16 planter boxes and beehives
-- that somebody points at, and 15 and 25 feeding mycelium; of every 60, 41 who has eaten a fruit. A few at a time, so on many ticks: of every 2, 0 half-moons and 1 rainwater
-- collectors; of every 3, 1 orchard trees and 2 biogas digesters; of every 5, 4 living walls and drags over trees. On every tick: abandoned places, while one is looked
-- for or built, culture tanks, their drills and patches a few at a time, and the ground round players with a planter box or beehive in the hand.
--
-- All of them share one schedule, so that nobody has to be asked on every tick whether it is their turn.
local ROUND = 60 -- ticks until the schedule starts again: each `every` divides it
local due = {}   -- [tick of the round] = the updates
for tick = 0, ROUND - 1 do due[tick] = {} end

local own_turn = {}

-- Returns an empty table, for the feature's other regular updates.
function own_turn.add(every, turn, update)
  assert(ROUND % every == 0 and turn < every, "no such turn")
  for tick = turn, ROUND - 1, every do table.insert(due[tick], update) end
  return {}
end

-- The event_handler library of the schedule, for control.lua. `due` is for dev/bench, which times each update.
own_turn.library =
{
  due = due,
  on_nth_tick =
  {
    [1] = function(event)
      local updates = due[event.tick % ROUND]
      for i = 1, #updates do updates[i](event) end
    end,
  },
}

return own_turn
