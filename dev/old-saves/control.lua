-- An old release builds a factory with all it has, at work, and saves (build.lua). Today's mod opens that save (check.lua).
-- dev/check.py keeps the saves: a change to build.lua, look.lua or this file builds them again, a change to check.lua does not.
local build, look = require("build"), require("look")
local check = require("check")

script.on_init(function() storage.e = {} end)
script.on_event(defines.events.on_tick, function(event)
  if game.speed < 100 then game.speed = 100 end
  if not storage.saved_by or storage.saved_by == script.active_mods.solarpunk then build.tick(event.tick) return end
  storage.loaded = storage.loaded or event.tick
  local t = event.tick - storage.loaded
  if not storage.cleared and event.tick % 60 == 0 then build.tend() end
  check(t, look)
end)
