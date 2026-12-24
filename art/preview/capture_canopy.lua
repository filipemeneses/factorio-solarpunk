-- The timber canopy for README.md: a day passes over a long roof while a solar train runs through under it.
-- The GIF starts and ends by day on an empty track.
local E, W = defines.direction.east, defines.direction.west
local SP = "solarpunk-"
local FRAMES = 116

local function put(name, x, y, direction, extra)
  local spec = {name = name, position = {x, y}, direction = direction, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return (assert(game.surfaces[1].create_entity(spec), name))
end

script.on_event(defines.events.on_tick, function(event)
  local s, t = game.surfaces[1], event.tick
  if t == 5 then
    local player = game.connected_players[1]
    if player then player.set_controller{type = defines.controllers.spectator} end
    s.request_to_generate_chunks({0, 0}, 4)
    s.force_generate_chunk_requests()
    for _, e in pairs(s.find_entities_filtered{area = {{-110, -40}, {110, 40}}}) do e.destroy() end
    s.freeze_daytime, s.show_clouds = true, false
    local natural, laid = {}, {}
    for x = -100, 100 do
      for y = -16, 16 do
        natural[#natural + 1] = {name = "grass-1", position = {x, y}}
        local d = y + math.sin(x * 0.6) * 0.7 + math.sin(x * 0.23 + 1) * 0.8
        local tile = d < -6.5 and "flower-garden" or d < -4.5 and "cottage-garden" or d < 5.5 and "garden-grass" or "flower-meadow"
        if y == 4 or y == 5 then tile = "gravel-path" end
        laid[#laid + 1] = {name = SP .. tile, position = {x, y}}
      end
    end
    s.set_tiles(natural)
    s.destroy_decoratives{area = {{-100, -16}, {100, 16}}}
    s.set_tiles(laid)
    for x = -99, 99, 2 do put("straight-rail", x, 1, E) end
    for _, y in pairs({-2.5, 3.5}) do
      for i = 0, 3 do put(SP .. "timber-canopy", -8.5 + 6 * i, y).graphics_variation = (i + (y > 0 and 2 or 0)) % 4 * 4 + 4 end -- in full leaf
    end
    put("train-stop", 7, 3, E)
    for _, x in pairs({-5, 1, 6}) do put(SP .. "planter-box", x, -3) end
    put("character", -4, 4.8, defines.direction.southeast)
    storage.walker = put("character", 12, 5.4, W)
    storage.train = put(SP .. "solar-locomotive", -24, 1, E)
    storage.train.color = {0.92, 0.07, 0, 1}
    storage.train.burner.remaining_burning_fuel = 38e6
    put("cargo-wagon", -31, 1, E)
    storage.frame = 0
  end
  if t < 60 or not storage.frame or storage.frame >= FRAMES then return end
  storage.train.train.speed = 0.13
  storage.walker.walking_state = {walking = storage.walker.position.x > -30, direction = W}
  if t % 4 == 0 then
    local daytime = storage.frame / FRAMES
    s.daytime = daytime
    game.take_screenshot{surface = s, position = {1, -1}, resolution = {1040, 480}, zoom = 1, path = string.format("canopy%03d.png", storage.frame),
      show_entity_info = false, show_gui = false, daytime = daytime, force_render = true}
    storage.frame = storage.frame + 1
    if storage.frame == FRAMES then
      game.set_wait_for_screenshots_to_finish()
      log("Capture complete")
    end
  end
end)
