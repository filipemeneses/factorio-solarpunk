-- A regular update on ticks of its own. on_nth_tick[10] falls on the ticks that divide by 10, together
-- with every other feature's, so their work piles up in one tick. This gives each a turn of its own:
-- update(event) runs on every tick whose remainder by `every` is `turn`.
--
-- Turns taken: of every 10 ticks, 1 wind poles, 2 wind turbines, 3 gardens, 4 rainwater collectors and
-- 7 solar rovers, 8 weather vanes; of every 15, 6 biogas digesters; of every 30, 5 timber canopies and
-- 9 topiaries.
return function(every, turn, update)
  return {[1] = function(event) if event.tick % every == turn then update(event) end end}
end
