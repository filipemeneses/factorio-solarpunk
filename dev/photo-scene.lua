-- A scene for dev/photo.py: our machine on all four sides beside vanilla's, on grass and dirt, by day and by night.
-- Copy it and change the names. What needs power, fluid or fuel to work gets it from an interface, an infinity pipe or a chest.
local OURS, THEIRS = "solarpunk-warm-engine", "steam-engine"
local D = defines.direction
script.on_event(defines.events.on_player_created, function(event)
  game.get_player(event.player_index).set_controller{type = defines.controllers.spectator}
  local s = game.surfaces[1]
  s.freeze_daytime, s.daytime, s.peaceful_mode = true, 0, true
  s.request_to_generate_chunks({0, 0}, 3)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities()) do e.destroy() end
  local tiles = {}
  for x = -50, 49 do for y = -50, 49 do tiles[#tiles + 1] = {name = (math.sin(x * .3) + math.cos(y * .4 + x * .1)) > .3 and "grass-2" or "dirt-3", position = {x, y}} end end
  s.set_tiles(tiles)
  s.destroy_decoratives{}
  for i, d in ipairs{D.north, D.east, D.south, D.west} do
    s.create_entity{name = OURS, position = {i * 7 - 17.5, -3.5}, direction = d, force = "player", raise_built = true}
    s.create_entity{name = THEIRS, position = {i * 7 - 17.5, 3.5}, direction = d, force = "player"}
  end
  storage.at = game.tick + 300
end)
script.on_event(defines.events.on_tick, function(event)
  if not storage.at or event.tick < storage.at then return end
  local function photo(name, time)
    game.take_screenshot{surface = 1, position = {0, 0}, resolution = {1400, 900}, zoom = 1.5, anti_alias = true, daytime = time, show_gui = false,
      show_entity_info = false, force_render = true, hide_clouds = true, path = name .. ".png"}
  end
  if event.tick == storage.at then photo("day", 0) photo("night", 0.5) game.set_wait_for_screenshots_to_finish()
  elseif event.tick == storage.at + 30 then log("Capture complete") end
end)
