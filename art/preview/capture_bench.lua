-- The timber bench for README.md, a still: four benches, one each way, under a canopy, on the boardwalk and
-- beside planter boxes. Run with capture.py in a fresh base-game scenario.
local D = defines.direction
local SP = "solarpunk-"
local function place(name, x, y, direction, extra)
  local spec = {name = name, position = {x, y}, direction = direction, force = "player", create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return (assert(game.surfaces[1].create_entity(spec), name))
end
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
        local tile = y < -5 and "flower-meadow" or "garden-grass"
        if y >= 1 and y < 4 then tile = "boardwalk" end
        laid[#laid + 1] = {name = SP .. tile, position = {x, y}}
      end
    end
    s.set_tiles(natural)
    s.destroy_decoratives{area = area}
    s.set_tiles(laid)
    s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
    place(SP .. "timber-canopy", -6.5, 0.5).graphics_variation = 4 -- in full leaf
    place(SP .. "timber-bench", -5, -1.5, D.south)
    place(SP .. "planter-box", 1, 0)
    place(SP .. "timber-bench", 3, 0.5, D.south)
    place(SP .. "planter-box", 5, 0)
    place(SP .. "timber-bench", 0, 3.5, D.north)
    place(SP .. "timber-bench", 7.5, 3, D.east)
    place(SP .. "timber-bench", 10.5, 3, D.west)
    place("character", -3, 2.9, D.east)
  elseif event.tick == 60 then
    game.take_screenshot{surface = s, position = {1, -0.5}, resolution = {1040, 460}, zoom = 1.5, path = "timber-bench.png",
                         show_entity_info = false, show_gui = false, force_render = true, daytime = 0}
    game.set_wait_for_screenshots_to_finish()
  elseif event.tick == 65 then
    log("Capture complete")
  end
end)
