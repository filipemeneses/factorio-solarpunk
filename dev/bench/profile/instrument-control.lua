-- Times each handler of the Solarpunk mod, tick by tick, without touching the mod. Run by dev/bench/bench.py base --by-handler.
--
-- The game loads this file into every mod's Lua state before the mod's own control.lua (--instrument-mod). It wraps the
-- functions that scripts give to the event_handler library. Profilers can't be read by scripts, so they are kept and
-- written to the log at the end: "BENCHH|tick|file|event|KB of memory taken|Duration: x ms".
--
-- It also gives the mod players. A benchmark has none, so the characters of the bench surface stand in for them. For
-- base --lines, which samples the game from outside, that is all it does.

if script.mod_name ~= "solarpunk" then return end

-- {first, last = ticks to time, inside = a script whose own functions to time, one by one, players_only = no timers at all}
local options = require("config")
local kept, n = {}, 0

-- Stand-in players ---------------------------------------------------------------------------------

local players, real_game, real_settings
local function find_players()
  local surface = real_game.get_surface("bench")
  local found = {}
  local function nothing() end
  for i, person in ipairs(surface and surface.find_entities_filtered{name = "character"} or {}) do
    found[i] = setmetatable({
      index = i, connected = true, valid = true, object_name = "LuaPlayer", name = "bench-" .. i, character = person,
      render_mode = defines.render_mode.game, controller_type = defines.controllers.character, driving = false,
      zoom = 1, display_resolution = {width = 1920, height = 1080},
      gui = {screen = {}, relative = {}}, color = {1, 1, 1, 1},
      play_sound = nothing, print = nothing, set_shortcut_available = nothing, add_custom_alert = nothing,
    }, {__index = function(_, key)
      if key == "physical_position" then return person.position elseif key == "physical_surface" then return person.surface end
      return person[key]
    end})
  end
  return found
end

local function stand_in()
  if real_game then return end
  real_game, real_settings = game, settings
  local everyone = {["solarpunk-pets"] = {value = true}}
  game = setmetatable({}, {__index = function(_, key)
    if key == "connected_players" then
      if not players or not players[1] then players = find_players() end
      return players
    end
    if key == "get_player" then return function(i) return (players or {})[i] end end
    return real_game[key]
  end})
  settings = setmetatable({get_player_settings = function() return everyone end}, {__index = function(_, key) return real_settings[key] end})
end

-- Timing -------------------------------------------------------------------------------------------

-- The functions inside one script (--inside). They are locals, so nothing outside can reach them but the debug library,
-- which needs --enable-unsafe-lua-debug-api. A function's time includes what it calls.
local inner, seen, timing = {}, {}, false
local function wrap_locals(f, file)
  if seen[f] then return end
  seen[f] = true
  for i = 1, 255 do
    local name, value = debug.getupvalue(f, i)
    if not name then return end
    if type(value) == "function" and not seen[value] and debug.getinfo(value, "S").source:match("([^/]+)%.lua$") == file then
      wrap_locals(value, file)
      local at = inner[name] or {total = helpers and helpers.create_profiler(true), calls = 0, depth = 0}
      inner[name] = at
      local function around(...)
        if not timing then return value(...) end
        at.calls, at.depth = at.calls + 1, at.depth + 1
        local profiler = helpers.create_profiler()
        local results = table.pack(value(...))
        profiler.stop()
        at.depth = at.depth - 1
        if at.depth == 0 then at.total.add(profiler) end
        return table.unpack(results, 1, results.n)
      end
      seen[around] = true
      debug.setupvalue(f, i, around)
    end
  end
end

local EVENTS = {}
for name, id in pairs(defines.events) do EVENTS[id] = name end

local function timed(file, what, handler)
  if options.players_only then return function(event) stand_in() handler(event) end end
  return function(event)
    local tick = event.tick
    stand_in()
    if tick < options.first or tick > options.last then return handler(event) end
    local around = timing -- one handler can set off another, such as by laying tiles: the outer one goes on afterwards
    timing = file == options.inside
    local before = collectgarbage("count")
    local profiler = helpers.create_profiler()
    handler(event)
    profiler.stop()
    timing = around
    n = n + 1
    kept[n] = {tick, file, what, profiler, collectgarbage("count") - before}
  end
end

local library = require("__core__/lualib/event_handler")
local add_lib = library.add_lib
local function file_of(f) return debug.getinfo(f, "S").source:match("([^/]+)%.lua$") or "?" end
local reported = false
function library.add_lib(lib)
  -- Until 0.26.1 own_turn gave features handlers that live in own-turn.lua, and in 0.17.0 and before built.events did so too: ask the
  -- feature's other functions for its name. What features do about new buildings counts as "built" since then.
  -- Since then own-turn.lua runs them all, from one schedule: each update of it is timed by itself.
  local around = {}
  for _, updates in pairs(lib.due or {}) do
    for i, update in ipairs(updates) do
      if not around[update] then
        local name = file_of(update)
        if name == options.inside then wrap_locals(update, name) end
        around[update] = timed(name, "its turn", update)
      end
      updates[i] = around[update]
    end
  end
  local file
  for _, group in pairs{lib.on_nth_tick or {}, lib.events or {}, {lib.on_init, lib.on_configuration_changed}} do
    for _, f in pairs(group) do if not file or file == "built" or file == "own-turn" then file = file_of(f) end end
  end
  if file == options.inside then
    for _, group in pairs{lib.on_nth_tick or {}, lib.events or {}} do for _, f in pairs(group) do wrap_locals(f, file) end end
  end
  local copy = {}
  for key, value in pairs(lib) do copy[key] = value end
  copy.events, copy.on_nth_tick = {}, {}
  -- This mod is new to the save, so the game tells ours that its mods changed, as after an update.
  if lib.on_configuration_changed then
    copy.on_configuration_changed = function(data)
      local profiler = helpers.create_profiler()
      lib.on_configuration_changed(data)
      profiler.stop()
      log{"", "BENCHU|", file, "|", profiler}
    end
  end
  for id, f in pairs(lib.events or {}) do copy.events[id] = timed(file, EVENTS[id] or tostring(id), f) end
  for ticks, f in pairs(lib.on_nth_tick or {}) do copy.on_nth_tick[ticks] = lib.due and f or timed(file, "every " .. ticks, f) end
  if not reported then
    reported = true
    copy.on_nth_tick[options.last + 5] = function(event)
      if event.tick == 0 then return end
      for i = 1, n do
        local k = kept[i]
        log{"", "BENCHH|", k[1], "|", k[2], "|", k[3], "|", string.format("%.3f", k[5]), "|", k[4]}
      end
      for name, at in pairs(inner) do log{"", "BENCHI|", name, "|", at.calls, "|", at.total} end
    end
  end
  add_lib(copy)
end
