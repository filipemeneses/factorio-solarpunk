-- The steam propulsion previews for README.md, run by capture_steam.py: a small ship on its way from
-- Vulcanus to Nauvis. One tank of water, two sun boilers and two steam thrusters, joined by real pipes.
local N, S = defines.direction.north, defines.direction.south
local FROM, FRAMES = 5000, {boiler = {54, 2}, thruster = {64, 2}} -- frames and ticks between them

local function put(s, name, x, y, direction)
  return s.create_entity{name = name, position = {x, y}, direction = direction, force = "player",
    raise_built = true, create_build_effect_smoke = false} or error(name .. " at " .. x .. ", " .. y)
end

local function shot(s, name, x, y, size, zoom)
  game.take_screenshot{surface = s, position = {x, y}, resolution = size, zoom = zoom, anti_alias = true,
    show_gui = false, show_entity_info = false, force_render = true, path = name}
end

local function build()
  local force = game.forces.player
  force.unlock_space_platforms(); force.unlock_space_location("vulcanus")
  game.map_settings.asteroids.spawning_rate = 0
  local p = force.create_space_platform{name = "Steam", planet = "vulcanus", starter_pack = "space-platform-starter-pack"}
  p.apply_starter_pack()
  local s, tiles = p.surface, {}
  for x = -16, 7 do for y = 3, 19 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
  s.set_tiles(tiles)
  local ship = {p = p, boilers = {put(s, "solarpunk-sun-boiler", -7.5, 8.5), put(s, "solarpunk-sun-boiler", 0.5, 8.5)}}
  ship.engines = {put(s, "solarpunk-steam-thruster", -4, 17.5), put(s, "solarpunk-steam-thruster", 0, 17.5)}
  ship.tank = put(s, "storage-tank", -12.5, 11.5)
  ship.tank.set_fluid(1, {name = "water", amount = 25000})
  local function line(x1, y1, x2, y2) for x = x1, x2 do for y = y1, y2 do put(s, "pipe", x, y) end end end
  line(-10.5, 9.5, -10.5, 11.5); line(-9.5, 12.5, -2.5, 12.5); put(s, "pipe", -10.5, 12.5); line(-2.5, 9.5, -2.5, 11.5) -- water
  line(-4.5, 9.5, -4.5, 10.5); put(s, "pipe-to-ground", -4.5, 11.5, N); put(s, "pipe-to-ground", -4.5, 13.5, S)
  line(-6.5, 14.5, 3.5, 14.5); line(3.5, 9.5, 3.5, 13.5); line(-6.5, 15.5, -6.5, 17.5) -- steam
  p.schedule = {current = 1, records = {{station = "nauvis", wait_conditions = {{type = "time", compare_type = "and", ticks = 60}}}}}
  p.paused = false
  storage.ship = ship
end

script.on_event(defines.events.on_tick, function(event)
  local t, ship = event.tick - FROM, storage.ship
  if event.tick == 5 then
    local player = game.connected_players[1]
    if player then player.set_controller{type = defines.controllers.spectator} end
    build()
    game.speed = 10 -- until the ship is well away from Vulcanus
  elseif ship and t == -60 then
    game.speed = 1
  elseif ship and t == 0 then
    for _, b in pairs(ship.boilers) do assert(b.products_finished > 5, "A boiler stands still") end
    for _, e in pairs(ship.engines) do assert(e.get_fluid(1) and e.get_fluid(2), "A thruster gets no steam at an inlet") end
    assert(ship.p.speed > 0, "The ship stands still")
    log("Ship: " .. ship.p.weight / 1000 .. " t, " .. ship.p.speed * 60 .. " km/s, " .. serpent.line(ship.boilers[1].custom_status))
  end
  if ship and t >= 0 then
    for name, frames in pairs(FRAMES) do
      if t % frames[2] == 0 and t / frames[2] < frames[1] then
        local file = string.format("%s%03d.png", name, t / frames[2])
        if name == "boiler" then shot(ship.p.surface, file, -4.5, 8.2, {960, 544}, 1.75)
        else shot(ship.p.surface, file, -2, 28, {704, 880}, 1) end
      end
    end
    if t == 140 then log("Capture complete") end
  end
end)
