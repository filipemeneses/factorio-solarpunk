-- The four stages of the vines on the timber canopy, a still by day and one by night. Each column is a stage, and each row
-- a vine. Run with capture.py in a fresh base-game scenario.
script.on_event(defines.events.on_tick, function(event)
  local s = game.surfaces[1]
  if event.tick == 5 then
    local player = game.connected_players[1]
    if player then player.set_controller{type = defines.controllers.spectator} end
    s.request_to_generate_chunks({0, 0}, 3)
    s.force_generate_chunk_requests()
    local area = {{-40, -30}, {40, 30}}
    for _, e in pairs(s.find_entities_filtered{area = area}) do e.destroy() end
    local natural, laid = {}, {}
    for x = -40, 39 do
      for y = -30, 29 do
        natural[#natural + 1] = {name = "grass-1", position = {x, y}}
        laid[#laid + 1] = {name = "solarpunk-garden-grass", position = {x, y}}
      end
    end
    s.set_tiles(natural)
    s.destroy_decoratives{area = area}
    s.set_tiles(laid)
    s.freeze_daytime, s.show_clouds = true, false
    for stage = 1, 4 do
      for vine = 1, 4 do
        local canopy = s.create_entity{name = "solarpunk-timber-canopy", position = {-10.5 + (stage - 1) * 7, -5.5 + (vine - 1) * 6},
                                       force = "player", create_build_effect_smoke = false}
        canopy.graphics_variation = (vine - 1) * 4 + stage
      end
    end
  elseif event.tick == 60 then
    for name, daytime in pairs({["canopy-vines.png"] = 0, ["canopy-vines-night.png"] = 0.5}) do
      game.take_screenshot{surface = s, position = {0.5, 0}, resolution = {1856, 1664}, zoom = 2, path = name,
                           show_entity_info = false, show_gui = false, force_render = true, daytime = daytime}
    end
    game.set_wait_for_screenshots_to_finish()
  elseif event.tick == 65 then
    log("Capture complete")
  end
end)
