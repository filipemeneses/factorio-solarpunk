-- Sitting on the timber bench. The vehicle key beside one sits a player down, and a second player can take the other
-- half. It is only for its look, and for the songbirds, which come back beside someone who sits still.
--
-- The bench has six looks to pick from (scripts/bench-look.lua), and people are cut to fit each. The seat is a hidden car that
-- can't drive (prototypes/base/timber-bench.lua), made when someone sits down and gone when the last one gets up. Its driver
-- has half 1, its passenger half 2. The game hides people in vehicles, so this draws them, in one look for every armour, as
-- on the bicycle.
--
-- The game doesn't get into a vehicle made during the same key press, and doesn't always get out of this one. So the script
-- waits a moment for the game, then does what the game hasn't.

local look = require("scripts.bench-look")

local SEAT = "solarpunk-timber-bench-seat"
local REACH = 2.5 -- tiles from a bench's middle
local ASK_TICKS, WATCH_TICKS = 2, 10
local WAYS = {
  [defines.direction.north] = "north", [defines.direction.east] = "east",
  [defines.direction.south] = "south", [defines.direction.west] = "west",
}
local HALVES = {"get_driver", "get_passenger"}

-- storage.bench_seats[a bench's unit number] = {bench, car, made, sitters}
--   sitters[1 or 2] = {who = a player or character, way = the bench's direction, picture, paint = what is drawn}
-- storage.bench_asks[player index] = {tick, bench}: they pressed the key; no bench if they were seated
-- storage.bench_stood[player index] = where they stood before they sat down

local function seats()
  storage.bench_seats = storage.bench_seats or {}
  return storage.bench_seats
end

local function is_seated(player)
  local vehicle = player.vehicle
  return vehicle and vehicle.name == SEAT
end

local function rider(car, half)
  local who = car[HALVES[half]]()
  if who and who.valid then return who.object_name == "LuaEntity" and who.player or who end
end

local function draw(bench, half, who)
  local name = bench.name .. "-sitter-" .. half .. "-" .. WAYS[bench.direction]
  -- Things in one layer are drawn in the order of the ground they stand on: over the bench, and the one in front last.
  local front = (half == 1) == (bench.direction ~= defines.direction.west)
  local at = bench.position
  local function sprite(of, tint)
    return rendering.draw_sprite{
      sprite = of, tint = tint, surface = bench.surface, target = {at.x, at.y + (front and 0.06 or 0.04)}, render_layer = "object",
    }
  end
  return {who = who, way = bench.direction, picture = sprite(name), paint = sprite(name .. "-mask", who.color)}
end

local function wipe(sitter)
  sitter.picture.destroy()
  sitter.paint.destroy()
end

local function remove(id, seat)
  seats()[id] = nil -- first: getting people out raises an event that comes back here
  for _, sitter in pairs(seat.sitters) do wipe(sitter) end
  if not seat.car.valid then return end
  for half in pairs(HALVES) do
    local who = rider(seat.car, half)
    if who and who.object_name == "LuaPlayer" then who.set_driving(false, true) end
  end
  if seat.car.valid then seat.car.destroy() end
end

-- Draws whoever sits there now, and removes a seat nobody uses.
local function watch(id, seat)
  if not (seat.bench.valid and seat.car.valid) then return remove(id, seat) end
  local used = false
  for half in pairs(HALVES) do
    local who, sitter = rider(seat.car, half), seat.sitters[half]
    if sitter and (sitter.who ~= who or sitter.way ~= seat.bench.direction) then
      wipe(sitter)
      sitter = nil
    end
    if who then
      used = true
      sitter = sitter or draw(seat.bench, half, who)
    end
    seat.sitters[half] = sitter
  end
  if not used and game.tick > seat.made then remove(id, seat) end
end

local function watch_all()
  if not storage.bench_seats then return end
  for id, seat in pairs(storage.bench_seats) do watch(id, seat) end
end

local function sit(player, bench)
  local id = bench.unit_number
  local seat = seats()[id]
  if not (seat and seat.car.valid) then
    if seat then remove(id, seat) end
    local car = bench.surface.create_entity{name = SEAT, position = bench.position, force = player.force}
    if not car then return end
    seat = {bench = bench, car = car, made = game.tick, sitters = {}}
    seats()[id] = seat
    script.register_on_object_destroyed(bench)
  end
  local stood = player.position
  if not rider(seat.car, 1) then
    seat.car.set_driver(player)
  elseif not rider(seat.car, 2) then
    seat.car.set_passenger(player)
  end
  if is_seated(player) then
    storage.bench_stood = storage.bench_stood or {}
    storage.bench_stood[player.index] = stood
  end
  watch(id, seat)
end

-- Another look is another bench in the same place: whoever sits there stays, and is drawn anew.
look.moved[#look.moved + 1] = function(id, bench)
  local seat = storage.bench_seats and storage.bench_seats[id]
  if not seat then return end
  storage.bench_seats[id], storage.bench_seats[bench.unit_number] = nil, seat
  seat.bench = bench
  script.register_on_object_destroyed(bench)
  for half, sitter in pairs(seat.sitters) do
    wipe(sitter)
    seat.sitters[half] = nil
  end
  watch(bench.unit_number, seat)
end

local function nearest_bench(player)
  local at, best, near = player.position, nil, nil
  for _, bench in pairs(player.surface.find_entities_filtered{name = look.entities, position = at, radius = REACH}) do
    local p = bench.position
    local far = (p.x - at.x) ^ 2 + (p.y - at.y) ^ 2
    if not near or far < near then best, near = bench, far end
  end
  return best
end

local function on_vehicle_key(event)
  local player = game.get_player(event.player_index)
  if player.controller_type ~= defines.controllers.character then return end
  local bench
  if not is_seated(player) then
    bench = not player.driving and nearest_bench(player)
    if not bench then return end
  end
  storage.bench_asks = storage.bench_asks or {}
  storage.bench_asks[player.index] = {tick = event.tick, bench = bench}
end

local function answer(event)
  local asks = storage.bench_asks
  if not (asks and next(asks)) then return end
  for index, ask in pairs(asks) do
    if event.tick > ask.tick then
      asks[index] = nil
      local player = game.get_player(index)
      if not (player and player.controller_type == defines.controllers.character) then -- gone, or looking elsewhere
      elseif not ask.bench then
        if is_seated(player) then player.set_driving(false, true) end
      elseif ask.bench.valid and not player.driving then
        sit(player, ask.bench)
      end
    end
  end
end

local function on_walk_key(event)
  local player = game.get_player(event.player_index)
  if player.controller_type == defines.controllers.character and is_seated(player) then player.set_driving(false, true) end
end

local lib = {
  add_remote_interface = function()
    remote.add_interface("solarpunk-timber-bench", {sit = sit}) -- for tests, which have no keyboard
  end,
  events = {
    ["solarpunk-timber-bench-sit"] = on_vehicle_key,
    [defines.events.on_player_driving_changed_state] = function(event)
      local seat = event.entity
      if not (seat and seat.valid and seat.name == SEAT) then return end
      local player = game.get_player(event.player_index)
      local stood = storage.bench_stood and storage.bench_stood[player.index]
      if stood and not player.driving then
        storage.bench_stood[player.index] = nil
        -- The game leaves them in the middle of the bench. Back to where they stood, or as near as there is room.
        local at = player.character and player.surface == seat.surface
          and player.surface.find_non_colliding_position(player.character.name, stood, 8, 0.1)
        if at then player.teleport(at) end
      end
      watch_all()
    end,
    -- Nobody sits through an attack. Enemies go for the seat, and any harm to it or to the bench gets everyone up.
    [defines.events.on_entity_damaged] = function(event)
      local hurt = event.entity
      if not (storage.bench_seats and hurt.valid and (look.get(hurt) or hurt.name == SEAT)) then return end
      for id, seat in pairs(storage.bench_seats) do
        if seat.bench == hurt or seat.car == hurt then return remove(id, seat) end
      end
    end,
    [defines.events.on_object_destroyed] = watch_all,
  },
  on_nth_tick = {[ASK_TICKS] = answer, [WATCH_TICKS] = watch_all},
}
local hurt = {{filter = "name", name = SEAT}}
for _, name in pairs(look.entities) do hurt[#hurt + 1] = {filter = "name", name = name} end
lib.wants = {[defines.events.on_entity_damaged] = hurt}
for _, way in pairs({"up", "down", "left", "right"}) do lib.events["solarpunk-timber-bench-" .. way] = on_walk_key end

return lib
