-- A regular update on ticks of its own. on_nth_tick[10] falls on the ticks that divide by 10, together
-- with every other feature's, so their work piles up in one tick. This gives each a turn of its own:
-- update(event) runs on every tick whose remainder by `every` is `turn`.
--
-- Turns taken: of every 10 ticks, 1 wind poles, 2 wind turbines, 4 pocket forests, 7 solar rovers and 8 weather vanes; of every
-- 20, 3 gardens and 13 garden domes; of every 30, 5 timber canopies, 6 journey trees, 9 topiaries, and 15 and 25 feeding
-- mycelium. A few at a time, so on many ticks: of every 2, 0 half-moons and 1 rainwater collectors; of every 3, 1 abandoned
-- places and 2 biogas digesters; of every 5, 4 living walls.
return function(every, turn, update)
  return {[1] = function(event) if event.tick % every == turn then update(event) end end}
end
