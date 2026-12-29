-- Keeps the main thread busy for about as long as a tick takes at 60 UPS, for bench.py start. A benchmark runs its ticks
-- back to back, which leaves the game's other threads no time to prepare the chunks that were asked for, and the main
-- thread waits for them: a wait that a game at 60 UPS doesn't have.
-- bench.py writes config.lua beside this file: {pad = steps of the loop each tick; 1,100,000 take about 13 ms on an i7-8700}.

local pad = require("config").pad
script.on_event(defines.events.on_tick, function()
  local x = 0
  for i = 1, pad do x = x + i % 7 end
end)
