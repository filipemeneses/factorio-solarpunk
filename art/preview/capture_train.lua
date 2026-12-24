-- The solar locomotive for README.md: a train pulls in, plugs into its charging post, charges and
-- leaves, so the GIF starts and ends on an empty track. Then a picture of three trains side by side.
local E, W, S = defines.direction.east, defines.direction.west, defines.direction.south
local SP = "solarpunk-"
local LEFT, RIGHT = -10, 10 -- of the picture, in tiles

local function put(name, x, y, direction, extra)
  local spec = {name = name, position = {x, y}, direction = direction, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return assert(game.surfaces[1].create_entity(spec), name)
end

local function rails(y, from, to)
  for x = from, to, 2 do put("straight-rail", x, y, E) end
end

local function train(x, y, colour)
  local loco = put(SP .. "solar-locomotive", x, y, E)
  loco.color = colour
  loco.burner.remaining_burning_fuel = 22e6
  return loco
end

local function ground(s, cy, half)
  local natural, laid = {}, {}
  for x = -100, 100 do
    for y = cy - half, cy + half do
      natural[#natural + 1] = {name = "grass-1", position = {x, y}}
      local d = y - cy + math.sin(x * 0.6) * 0.7 + math.sin(x * 0.23 + 1) * 0.8
      local tile = d < -4.5 and "flower-garden" or d < -2 and "cottage-garden" or d < 2.5 and "garden-grass" or "flower-meadow"
      if y - cy == 4 then tile = "gravel-path" end
      laid[#laid + 1] = {name = SP .. tile, position = {x, y}}
    end
  end
  s.set_tiles(natural)
  s.destroy_decoratives{area = {{-100, cy - half}, {100, cy + half}}}
  s.set_tiles(laid)
end

script.on_event(defines.events.on_tick, function(event)
  local s, t = game.surfaces[1], event.tick
  if t == 5 then
    remote.call("solarpunk-view", "always", true) -- the camera is no player
    local player = game.connected_players[1]
    if player then player.set_controller{type = defines.controllers.spectator} end
    s.request_to_generate_chunks({0, 0}, 4)
    s.force_generate_chunk_requests()
    for _, e in pairs(s.find_entities_filtered{area = {{-110, -110}, {110, 110}}}) do e.destroy() end
    s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
    ground(s, 0, 14)
    ground(s, 40, 14)

    rails(1, -99, 99)
    for i, stop in pairs{{"A", 5}, {"B", 80}} do put("train-stop", stop[2], 3, E).backer_name = stop[1] end
    storage.loco = train(-34, 1, {0.92, 0.07, 0, 1})
    storage.wagon = put("cargo-wagon", -41, 1, E)
    -- The sockets are 2.7 tiles behind the middle of the train, which stops with its nose at the stop.
    put(SP .. "charging-post", -1.5, -1.5)
    for _, x in pairs{-9.5, 5.5, 13.5} do put("medium-electric-pole", x, -1.5) end
    put("electric-energy-interface", 15, -4)
    for _, x in pairs{-8, -6, 1, 3, 8} do put(SP .. "planter-box", x, -4) end
    local schedule = {current = 1, records = {
      {station = "A", wait_conditions = {{type = "time", ticks = 270}}}, {station = "B", wait_conditions = {{type = "time", ticks = 36000}}}}}
    storage.loco.train.schedule = schedule
    storage.loco.train.manual_mode = false
    storage.frame = 0

    -- The picture: three colours, the middle one at its post.
    for _, y in pairs{35, 41} do rails(y, -29, 29) end
    train(-5.4, 35, {0.95, 0.75, 0.05, 1})
    train(4.6, 35, {0.10, 0.42, 0.85, 1})
    train(-1, 41, {0.09, 0.52, 0.09, 1})
    put(SP .. "charging-post", -3.5, 38.5)
    put("medium-electric-pole", 4.5, 38.5)
    put("medium-electric-pole", 12.5, 38.5)
    put("electric-energy-interface", 15, 38)
  end
  local loco, wagon = storage.loco, storage.wagon
  if not loco or storage.done then return end
  if loco.position.x > LEFT - 5 and wagon.position.x < RIGHT + 5 and t % 4 == 0 then
    if storage.frame == 0 or storage.frame % 40 == 0 then log("Frame " .. storage.frame .. " at " .. loco.position.x .. " speed " .. loco.speed) end
    game.take_screenshot{surface = s, position = {0, -0.6}, resolution = {1040, 440}, zoom = 1.625, anti_alias = true,
      daytime = 0, show_gui = false, path = string.format("train%03d.png", storage.frame)}
    storage.frame = storage.frame + 1
  elseif wagon.position.x >= RIGHT + 5 then
    game.take_screenshot{surface = s, position = {0, 37.2}, resolution = {1094, 500}, zoom = 1.6, anti_alias = true,
      daytime = 0, show_gui = false, path = "solar-locomotives.png"}
    storage.done = true
    log("Capture complete, " .. storage.frame .. " frames")
  end
  assert(t < 6000, "The train never came through")
end)
