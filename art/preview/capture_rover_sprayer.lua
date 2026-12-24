-- The solar rover's sprayer: it drives over desert and leaves a wide damp strip. The last pictures show the same place
-- while the grass comes up.
local FRAMES, EVERY = 60, 4

local function put(s, name, x, y, extra)
  local spec = {name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return s.create_entity(spec) or error(name)
end

local function shot(s, name, at, size, zoom)
  game.take_screenshot{surface = s, position = at, resolution = size, zoom = zoom, anti_alias = true, daytime = 0,
    show_gui = false, show_entity_info = false, force_render = true, hide_clouds = true, path = name}
end

script.on_event(defines.events.on_player_created, function(event)
  remote.call("solarpunk-view", "always", true) -- the camera is no player
  game.get_player(event.player_index).set_controller{type = defines.controllers.spectator}
  local s = game.surfaces[1]
  s.freeze_daytime, s.daytime, s.peaceful_mode = true, 0, true
  s.request_to_generate_chunks({0, 0}, 5)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities{{-160, -60}, {160, 60}}) do e.destroy() end
  local tiles = {}
  for x = -160, 159 do for y = -60, 59 do
    tiles[#tiles + 1] = {name = math.sin(x * 0.3) + math.cos(y * 0.4 + x * 0.1) > 0.5 and "sand-2" or "sand-1", position = {x, y}}
  end end
  s.set_tiles(tiles)
  s.destroy_decoratives{}
  s.regenerate_decorative()
  local rover = put(s, "solarpunk-solar-rover", -100, 0)
  rover.orientation, rover.color = 0.25, {0.869, 0.5, 0.13}
  rover.insert{name = "solarpunk-soil-tonic", count = 5}
  local driver = put(s, "character", -100, 5)
  rover.set_driver(driver)
  rover.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
  storage.rover, storage.driver = rover, driver
end)

script.on_event(defines.events.on_tick, function(event)
  local rover = storage.rover
  if not (rover and rover.valid) then return end
  local s, x = game.surfaces[1], rover.position.x
  storage.driver.shooting_state = {state = defines.shooting.shooting_selected, position = {x + 9, 3 * math.sin(event.tick / 12)}}
  if x > 60 and not storage.stop then
    storage.stop = event.tick
    rover.riding_state = {acceleration = defines.riding.acceleration.braking, direction = defines.riding.direction.straight}
  end
  if x > -18 and not storage.start then storage.start = event.tick end
  if not storage.start then return end
  local t = event.tick - storage.start
  if t % EVERY == 0 and t < FRAMES * EVERY then shot(s, string.format("rover-spray%03d.png", t / EVERY), {0, 0}, {1094, 616}, 1.4) end
  if t == 700 or t == 1300 or t == 1900 then shot(s, "rover-green-" .. t .. ".png", {0, 0}, {1094, 616}, 1.4) end
  if t == 1960 then log("Capture complete") end
end)
