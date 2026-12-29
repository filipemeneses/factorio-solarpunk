-- Microbenchmarks: what single Lua and engine operations cost. Run by dev/bench/bench.py micro.
--
-- Each case is {name, repeats, function(n)}: the function does the thing n times. Every tick runs each case
-- once, so a busy moment on the PC hits all cases alike. A profiler can't be read by scripts: the results go to the log as
-- "BENCH|name|n|Duration: x ms", and bench.py takes the minimum and the median and subtracts the empty loop.

local ROUNDS = 12
local cases, W = {}, {} -- W: the world the cases use
local function case(name, n, run) cases[#cases + 1] = {name = name, n = n, run = run} end

-- Lua ---------------------------------------------------------------------------------------------

local K = 30000
case("loop: empty", K, function(n) for _ = 1, n do end end)

case("math.sin through the global", K, function(n) local s = 0 for i = 1, n do s = s + math.sin(i) end return s end)
local sin_up = math.sin
case("math.sin as an upvalue", K, function(n) local s = 0 for i = 1, n do s = s + sin_up(i) end return s end)
case("math.sin as a local", K, function(n) local s, sin = 0, math.sin for i = 1, n do s = s + sin(i) end return s end)
case("math.floor(x)", K, function(n) local s, floor = 0, math.floor for i = 1, n do s = floor(i * 0.7) end return s end)
case("x - x % 1", K, function(n) local s = 0 for i = 1, n do local x = i * 0.7 s = x - x % 1 end return s end)
case("math.min(a, b)", K, function(n) local s, min = 0, math.min for i = 1, n do s = min(i, 5000) end return s end)
case("if a < b", K, function(n) local s = 0 for i = 1, n do if i < 5000 then s = i else s = 5000 end end return s end)
case("x ^ 2", K, function(n) local s = 0 for i = 1, n do s = i ^ 2 end return s end)
case("x * x", K, function(n) local s = 0 for i = 1, n do s = i * i end return s end)
case("math.random()", K, function(n) local s, random = 0, math.random for i = 1, n do s = random() end return s end)
case("call an empty local function", K, function(n) local function f() end for i = 1, n do f(i) end end)
case("make a closure", K, function(n) local f for i = 1, n do f = function() return i end end return f end)

-- What a tick costs where 17 features wait for their turn: each asked, or looked up in one schedule.
local asked, due = {}, {}
for i = 1, 17 do
  local every, turn = ({2, 3, 5, 10, 20, 30})[i % 6 + 1], 1
  asked["lib" .. i] = function(event) if event.tick % every == turn + 60 then sin_up(1) end end
end
for i = 0, 59 do due[i] = {} end
case("turns: 17 features asked", 3000, function(n) local event = {tick = 1} for i = 1, n do event.tick = i for _, f in pairs(asked) do f(event) end end end)
case("turns: one schedule", 3000, function(n) local event = {tick = 1} for i = 1, n do event.tick = i local list = due[event.tick % 60] for j = 1, #list do list[j](event) end end end)

case("storage.a.b.c read", K, function(n) local s for _ = 1, n do s = storage.a.b.c end return s end)
case("the same, through a local", K, function(n) local s, b = nil, storage.a.b for _ = 1, n do s = b.c end return s end)
case("storage.a.b.c write", K, function(n) for i = 1, n do storage.a.b.c = i end end)
case("the same write, through a local", K, function(n) local b = storage.a.b for i = 1, n do b.c = i end end)

local array, hash, sparse = {}, {}, {}
for i = 1, 1000 do
  array[i] = i
  hash["key-" .. i] = i
  sparse[i * 977 + 100000] = i
end
local function each(name, run) case(name .. " (each)", 20000, function(n) for _ = 1, n / 1000 do run() end end) end
each("for i = 1, #t", function() local s for i = 1, #array do s = array[i] end return s end)
each("ipairs", function() local s for _, v in ipairs(array) do s = v end return s end)
each("pairs, array", function() local s for _, v in pairs(array) do s = v end return s end)
each("pairs, string keys", function() local s for _, v in pairs(hash) do s = v end return s end)
each("pairs, unit numbers as keys", function() local s for _, v in pairs(sparse) do s = v end return s end)
each("table.insert", function() local t, insert = {}, table.insert for i = 1, 1000 do insert(t, i) end return t end)
each("t[#t + 1] =", function() local t = {} for i = 1, 1000 do t[#t + 1] = i end return t end)
each("t[n] = with a counter", function() local t, n = {}, 0 for i = 1, 1000 do n = n + 1 t[n] = i end return t end)
-- Factorio's arrays end at 1024 entries: the rest of a longer list lives in the hash part.
case("#storage.list, 5000 entries, loaded", K, function(n) local s, t = nil, storage.list for _ = 1, n do s = #t end return s end)
local long = {}
for i = 1, 5000 do long[i] = i end
case("#t, 1000 entries", K, function(n) local s for _ = 1, n do s = #array end return s end)
case("#t, 5000 entries", K, function(n) local s for _ = 1, n do s = #long end return s end)
case("t[i], within the first 1000", K, function(n) local s for i = 1, n do s = long[i % 1000 + 1] end return s end)
case("t[i], from 2000 to 5000", K, function(n) local s for i = 1, n do s = long[i % 3000 + 2001] end return s end)
case("pop with next(t), 5000 entries", 4000, function(n)
  local t = {} for i = 1, 5000 do t[i * 977 + 100000] = i end
  for _ = 1, n do local k = next(t) t[k] = nil end
end)
case("make and fill that table", 1, function() local t = {} for i = 1, 5000 do t[i * 977 + 100000] = i end return t end)
-- Factorio's pairs walks a list of all keys that were ever put in, until the table grows again: also those taken out since.
local emptied, few, never = {}, {}, {}
for i = 1, 5000 do emptied[i * 977 + 100000], few[i * 977 + 100000] = i, i end
for i = 1, 5000 do emptied[i * 977 + 100000] = nil if i > 3 then few[i * 977 + 100000] = nil end end
case("pairs, a table never used", 2000, function(n) local s for _ = 1, n do for _, v in pairs(never) do s = v end end return s end)
case("pairs, emptied of 5000 keys", 50, function(n) local s for _ = 1, n do for _, v in pairs(emptied) do s = v end end return s end)
case("pairs, 3 left of 5000 keys", 50, function(n) local s for _ = 1, n do for _, v in pairs(few) do s = v end end return s end)
case("next(t), emptied of 5000 keys", 50, function(n) local s for _ = 1, n do s = next(emptied) end return s end)
case("pairs, emptied, from storage", 50, function(n) local s for _ = 1, n do for _, v in pairs(storage.emptied) do s = v end end return s end)
case("pairs, emptied, one put in and out", 50, function(n)
  local s for i = 1, n do emptied[i * 31 + 7] = 1 emptied[i * 31 + 7] = nil for _, v in pairs(emptied) do s = v end end return s
end)
local reused = {}
each("t[n] = into a reused table", function() for i = 1, 1000 do reused[i] = i end return reused end)
case("table.remove(t, 1) of 1000", 1000, function(n)
  local t = {} for i = 1, 2000 do t[i] = i end
  for _ = 1, n do table.remove(t, 1) end
end)
case("swap with the last and shorten", 1000, function(n)
  local t = {} for i = 1, 2000 do t[i] = i end
  for i = 1, n do local last = #t t[i % 500 + 1] = t[last] t[last] = nil end
end)
case("table_size of 1000", 200, function(n) for _ = 1, n do table_size(hash) end end)
case("counting 1000 with pairs", 200, function(n) for _ = 1, n do local c = 0 for _ in pairs(hash) do c = c + 1 end end end)
case("next(t) == nil", K, function(n) local s for _ = 1, n do s = next(hash) == nil end return s end)

case("make {x, y}", K, function(n) local t for i = 1, n do t = {i, i} end return t end)
case("make {x = , y = }", K, function(n) local t for i = 1, n do t = {x = i, y = i} end return t end)
case("write x and y into one table", K, function(n) local t = {x = 0, y = 0} for i = 1, n do t.x, t.y = i, i end return t end)
case("text key a:b:c", K, function(n) local k for i = 1, n do k = 1 .. ":" .. i .. ":" .. i end return k end)
case("text key a:b:c, from texts", K, function(n) local k, a, b = nil, "12", "34" for _ = 1, n do k = a .. ":" .. b .. ":" .. b end return k end)
case("tostring(whole number)", K, function(n) local k for i = 1, n do k = tostring(i) end return k end)
case("number key", K, function(n) local k for i = 1, n do k = (1 * 65536 + i) * 65536 + i end return k end)
case("string.format('%.2f')", K, function(n) local k for i = 1, n do k = string.format("%.2f", i) end return k end)
case("compare two strings", K, function(n) local a, b, s = "solarpunk-one", "solarpunk-two", 0 for _ = 1, n do if a == b then s = s + 1 end end return s end)

-- Reading the engine --------------------------------------------------------------------------------

local A = 3000
case("entity.valid", A, function(n) local s, e = nil, W.entity for _ = 1, n do s = e.valid end return s end)
for _, key in ipairs{"unit_number", "name", "type", "position", "surface", "surface_index", "force", "force_index", "status", "prototype",
  "health", "direction", "quality", "energy", "bounding_box", "custom_status", "disabled_by_script"} do
  case("entity." .. key, A, function(n) local s, e = nil, W.entity for _ = 1, n do s = e[key] end return s end)
end
case("entity == entity", A, function(n) local s, e, f = nil, W.entity, W.chest for _ = 1, n do s = e == f end return s end)
case("entity.position, from storage", A, function(n) local s, r = nil, storage.record for _ = 1, n do s = r.position end return s end)
case("fetch a method (entity.is_crafting)", A, function(n) local s, e = nil, W.entity for _ = 1, n do s = e.is_crafting end return s end)
case("fetch and call it", A, function(n) local s, e = nil, W.entity for _ = 1, n do s = e.is_crafting() end return s end)
case("call a kept method", A, function(n) local s, f = nil, W.entity.is_crafting for _ = 1, n do s = f() end return s end)
case("entity.get_fluid_count()", A, function(n) local s, e = nil, W.tank for _ = 1, n do s = e.get_fluid_count() end return s end)
case("entity.get_inventory(n)", A, function(n) local s, e, i = nil, W.chest, defines.inventory.chest for _ = 1, n do s = e.get_inventory(i) end return s end)
case("inventory.get_item_count(name)", A, function(n) local s, i = nil, W.chest.get_inventory(defines.inventory.chest) for _ = 1, n do s = i.get_item_count("iron-plate") end return s end)
case("defines.inventory.chest", A, function(n) local s for _ = 1, n do s = defines.inventory.chest end return s end)
case("game.tick", A, function(n) local s for _ = 1, n do s = game.tick end return s end)
case("event.tick", A, function(n) local s, e = nil, W.event for _ = 1, n do s = e.tick end return s end)
case("game.surfaces[1]", A, function(n) local s for _ = 1, n do s = game.surfaces[1] end return s end)
case("game.get_surface(1)", A, function(n) local s for _ = 1, n do s = game.get_surface(1) end return s end)
case("game.connected_players", A, function(n) local s for _ = 1, n do s = game.connected_players end return s end)
case("game.forces.player", A, function(n) local s for _ = 1, n do s = game.forces.player end return s end)
case("prototypes.entity[name]", A, function(n) local s for _ = 1, n do s = prototypes.entity["steel-chest"] end return s end)
case("prototypes.item[name].fuel_value", A, function(n) local s for _ = 1, n do s = prototypes.item["coal"].fuel_value end return s end)
if script.active_mods["solarpunk"] then
  case("settings.global[name].value", A, function(n) local s for _ = 1, n do s = settings.global["solarpunk-ambient-life"].value end return s end)
end
case("map_settings.pollution.x", 500, function(n) local s for _ = 1, n do s = game.map_settings.pollution.min_pollution_to_damage_trees end return s end)
case("surface.darkness", A, function(n) local s, f = nil, W.surface for _ = 1, n do s = f.darkness end return s end)
case("surface.get_pollution({x, y})", A, function(n) local s, f = nil, W.surface for _ = 1, n do s = f.get_pollution({1, 1}) end return s end)
case("surface.get_tile(x, y)", A, function(n) local s, f = nil, W.surface for i = 1, n do s = f.get_tile(i % 64, 1) end return s end)
case("surface.get_tile(x, y).name", A, function(n) local s, f = nil, W.surface for i = 1, n do s = f.get_tile(i % 64, 1).name end return s end)
case("surface.get_random_chunk()", A, function(n) local s, f = nil, W.surface for _ = 1, n do s = f.get_random_chunk() end return s end)

case("for _, s in pairs(game.surfaces), 2", 1000, function(n) local s for _ = 1, n do for _, f in pairs(game.surfaces) do s = f end end return s end)
case("remote.call of an empty function", A, function(n) for _ = 1, n do remote.call("solarpunk-bench", "nothing") end end)
case("raise an event nobody hears", A, function(n) for _ = 1, n do script.raise_event(W.unheard, {}) end end)
case("raise an event, empty handler", A, function(n) for _ = 1, n do script.raise_event(W.heard, {}) end end)

-- Searching. The field round (0, 0) has a chest on every second tile: 256 in a chunk.
local function find(name, n, filter, method)
  case(name, n, function(count)
    local f, s = W.surface[method or "find_entities_filtered"], nil
    for _ = 1, count do s = f(filter) end
    return s
  end)
end
local one, chunk, empty = {{8, 8}, {10, 10}}, {{0, 0}, {32, 32}}, {{300, 300}, {332, 332}}
find("find by name, 2x2, 1 found", 2000, {area = one, name = "steel-chest"})
find("find by name, chunk, 256 found", 200, {area = chunk, name = "steel-chest"})
find("find by name, chunk, 0 of 256 match", 1000, {area = chunk, name = "lab"})
find("find by type, chunk, 0 of 256 match", 1000, {area = chunk, type = "lab"})
find("find by name, empty chunk", 2000, {area = empty, name = "steel-chest"})
find("find by name, 10x10 chunks, 0 of 256 match", 200, {area = {{-160, -160}, {160, 160}}, name = "lab"})
find("find by name, whole surface, 0 match", 200, {name = "lab"})
find("find by name, whole surface, 1 match", 200, {name = "storage-tank"})
find("find with no filter, chunk, 256 found", 200, {area = chunk})
find("find, chunk, limit = 1", 2000, {area = chunk, name = "steel-chest", limit = 1})
find("count, chunk, 256 found", 1000, {area = chunk, name = "steel-chest"}, "count_entities_filtered")
find("count, chunk, limit = 1", 2000, {area = chunk, name = "steel-chest", limit = 1}, "count_entities_filtered")
find("find by radius 16, 0 match", 1000, {position = {16, 16}, radius = 16, name = "lab"})
find("find by name and force, chunk, 0 match", 1000, {area = chunk, name = "lab", force = "player"})
for _, size in ipairs{10, 100, 400} do
  case("find by " .. size .. " names, empty chunk", 200, function(n)
    local f, filter = W.surface.find_entities_filtered, {area = empty, name = W.names[size]}
    local s for _ = 1, n do s = f(filter) end return s
  end)
end
case("find, making the filter each time", 2000, function(n)
  local f, s = W.surface, nil for _ = 1, n do s = f.find_entities_filtered{area = {{300, 300}, {332, 332}}, name = "steel-chest"} end return s
end)
find("count_tiles by name, chunk, all match", 500, {area = chunk, name = "lab-dark-1"}, "count_tiles_filtered")
find("count_tiles by name, chunk, limit = 1", 1000, {area = chunk, name = "lab-dark-1", limit = 1}, "count_tiles_filtered")
find("find_tiles by name, chunk, 512 found", 100, {area = chunk, name = "lab-dark-1"}, "find_tiles_filtered")

case("an 18x18 area by find_tiles and .position", 20, function(n)
  for _ = 1, n do for _, t in pairs(W.surface.find_tiles_filtered{area = {{0, 0}, {18, 18}}}) do local p = t.position end end
end)
case("the same by get_tile(x, y).name", 20, function(n)
  for _ = 1, n do local get = W.surface.get_tile for x = 0, 17 do for y = 0, 17 do local s = get(x, y).name end end end
end)
case("surface.get_property('solar-power')", A, function(n) local s, f = nil, W.surface for _ = 1, n do s = f.get_property("solar-power") end return s end)

-- Changing the engine --------------------------------------------------------------------------------

case("write power_production", A, function(n) local e = W.power for i = 1, n do e.power_production = i end end)
case("read power_production", A, function(n) local s, e = nil, W.power for _ = 1, n do s = e.power_production end return s end)
case("write custom_status", 2000, function(n) local e = W.entity for _ = 1, n do e.custom_status = {diode = 1, label = {"entity-status.working"}} end end)
case("write disabled_by_script, same value", A, function(n) local e = W.entity for _ = 1, n do e.disabled_by_script = false end end)
case("surface.pollute", A, function(n) local f = W.surface for _ = 1, n do f.pollute({1, 1}, 0.001) end end)
case("render object .valid", A, function(n) local s, o = nil, W.sprite for _ = 1, n do s = o.valid end return s end)
case("render object .target = {x, y}", A, function(n) local o = W.sprite for i = 1, n do o.target = {i % 10, 1} end end)
case("render object .color =", A, function(n) local o = W.sprite for i = 1, n do o.color = {1, 1, 1, 1} end end)
case("the same, one table used again", A, function(n) local o, t = W.sprite, {0, 1} for i = 1, n do t[1] = i % 10 o.target = t end end)
-- A curve of ten pieces, as a charging cable has in each of its three colours.
case("curve: 10 lines, .from and .to", 300, function(n)
  local lines = W.lines
  for k = 1, n do for i = 1, 10 do lines[i].from, lines[i].to = {i, k}, {i + 1, k} end end
end)
case("curve: 1 polygon of 22 .vertices", 300, function(n)
  local polygon = W.polygon
  for k = 1, n do
    local v = {}
    for i = 1, 11 do v[2 * i - 1], v[2 * i] = {i, k}, {i, k + 1} end
    polygon.vertices = v
  end
end)
case("draw_sprite and destroy", 1000, function(n)
  for _ = 1, n do rendering.draw_sprite{sprite = "item/iron-plate", surface = W.surface, target = {1, 1}}.destroy() end
end)
case("create_entity and destroy", 200, function(n)
  for _ = 1, n do W.surface.create_entity{name = "steel-chest", position = {400.5, 400.5}, force = "player"}.destroy() end
end)
case("register_on_object_destroyed, again", A, function(n) local e = W.entity for _ = 1, n do script.register_on_object_destroyed(e) end end)

local function tiles(count, name)
  local list = {}
  for i = 0, count - 1 do list[#list + 1] = {name = name, position = {200 + i % 8, 200 + math.floor(i / 8)}} end
  return list
end
local turn = 0
local function swapped() turn = turn + 1 return turn % 2 == 0 and "grass-1" or "sand-1" end
case("set_tiles, 64 in one call", 4, function(n) for _ = 1, n do W.surface.set_tiles(tiles(64, swapped()), false, false, false) end end)
case("set_tiles, 64 calls of one", 4, function(n)
  for _ = 1, n do for _, t in pairs(tiles(64, swapped())) do W.surface.set_tiles({t}, false, false, false) end end
end)
case("set_tiles, 64 in one call, corrected", 4, function(n) for _ = 1, n do W.surface.set_tiles(tiles(64, swapped()), true, false, false) end end)

-- Events ---------------------------------------------------------------------------------------------

-- Building a chest with raise_built, by what listens. The event's cost is the difference from the first.
local BUILT = defines.events.script_raised_built
local function build(name, handler, filter)
  case(name, 200, function(n)
    script.on_event(BUILT, handler, filter)
    for _ = 1, n do W.surface.create_entity{name = "steel-chest", position = {400.5, 400.5}, force = "player", raise_built = true}.destroy() end
  end)
end
build("build: nothing listens", nil)
build("build: an empty handler", function() end)
build("build: a handler that reads the name", function(event) return event.entity.name == "lab" end)
build("build: a filter that turns it away", function() end, {{filter = "name", name = "lab"}})
local wide = {}
for i = 1, 60 do wide[i] = {filter = "name", name = "lab", mode = i > 1 and "or" or nil} end
build("build: a filter with 60 names", function() end, wide)

-- How a handler that is only there costs, tick by tick: bench.py reads the engine's own script time for these ticks.
local PHASE, FIRST = 100, 100
local phases =
{
  {"nothing", function() end},
  {"on_tick, empty", function() script.on_event(defines.events.on_tick, function() end) end},
  {"on_nth_tick(1), empty", function() script.on_nth_tick(1, function() end) end},
  {"1 on_nth_tick that isn't due", function() script.on_nth_tick(100003, function() end) end},
  {"20 on_nth_ticks that aren't due", function() for i = 1, 20 do script.on_nth_tick(100003 + i, function() end) end end},
  {"on_tick, 40 functions in a loop", function()
    local list = {}
    for i = 1, 40 do list[i] = function() end end
    script.on_event(defines.events.on_tick, function(event) for _, f in pairs(list) do f(event) end end)
  end},
}
local function clear_handlers()
  script.on_event(defines.events.on_tick, nil)
  script.on_nth_tick(1, nil)
  for i = 0, 20 do script.on_nth_tick(100003 + i, nil) end
end
local function next_phase(event)
  local at = (event.tick - FIRST) / PHASE + 1
  if at < 1 then return end
  clear_handlers()
  if not phases[at] then return end
  phases[at][2]()
  log("BENCHPHASE|" .. phases[at][1] .. "|" .. event.tick)
end

-- Running --------------------------------------------------------------------------------------------

local function set_up()
  local surface = game.create_surface("bench")
  surface.generate_with_lab_tiles = true
  surface.request_to_generate_chunks({0, 0}, 14)
  surface.force_generate_chunk_requests()
  for x = -16, 47, 2 do
    for y = -16, 47, 2 do surface.create_entity{name = "steel-chest", position = {x + 0.5, y + 0.5}, force = "player"} end
  end
  storage.a = {b = {c = 1}}
  storage.surface = surface
  storage.entity = surface.create_entity{name = "assembling-machine-2", position = {100.5, 100.5}, force = "player", recipe = "iron-gear-wheel"}
  storage.tank = surface.create_entity{name = "storage-tank", position = {110.5, 100.5}, force = "player"}
  storage.tank.set_fluid(1, {name = "water", amount = 1000})
  storage.power = surface.create_entity{name = "electric-energy-interface", position = {121, 101}, force = "player"}
  storage.chest = surface.find_entities_filtered{name = "steel-chest", limit = 1}[1]
  storage.chest.insert{name = "iron-plate", count = 100}
  storage.sprite = rendering.draw_sprite{sprite = "item/iron-plate", surface = surface, target = {1, 1}}
  storage.lines = {}
  for i = 1, 10 do storage.lines[i] = rendering.draw_line{surface = surface, color = {1, 1, 1}, width = 2, from = {i, 1}, to = {i + 1, 1}} end
  storage.polygon = rendering.draw_polygon{surface = surface, color = {1, 1, 1}, vertices = {{0, 0}, {1, 0}, {0, 1}}}
  storage.list = {}
  for i = 1, 5000 do storage.list[i] = i end
  storage.emptied = {}
  for i = 1, 5000 do storage.emptied[i * 977 + 100000] = i end
  for i = 1, 5000 do storage.emptied[i * 977 + 100000] = nil end
  storage.record = {position = storage.entity.position}
end

script.on_init(set_up)
remote.add_interface("solarpunk-bench", {nothing = function() end})
W.unheard, W.heard = script.generate_event_name(), script.generate_event_name()
script.on_event(W.heard, function() end)
script.on_nth_tick(PHASE, next_phase)

script.on_event(defines.events.on_tick, function(event)
  if event.tick < 10 or event.tick >= 10 + ROUNDS then return end
  for _, key in pairs{"surface", "entity", "tank", "power", "chest", "sprite", "lines", "polygon"} do W[key] = storage[key] end
  W.event = event
  if not W.names then
    W.names = {}
    local names = {}
    for name in pairs(prototypes.entity) do names[#names + 1] = name end
    for _, size in pairs{10, 100, 400} do
      W.names[size] = {}
      for i = 1, size do W.names[size][i] = names[i] end
    end
    log("BENCHINFO|collectgarbage " .. tostring(collectgarbage) .. "|names " .. #names)
  end
  local results = {}
  for i, one_case in ipairs(cases) do
    local profiler = helpers.create_profiler()
    one_case.run(one_case.n)
    profiler.stop()
    results[i] = profiler
  end
  for i, one_case in ipairs(cases) do log{"", "BENCH|", one_case.name, "|", one_case.n, "|", results[i]} end
end)
