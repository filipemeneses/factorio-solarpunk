-- The timber bench's six looks, a still: each from the front, with two people, from both sides, from the back and broken, on
-- garden grass. Run with capture.py in a fresh base-game scenario.
local D = defines.direction
local NAME = "solarpunk-timber-bench"
local LOOKS = {"", "-painted", "-iron", "-pipes", "-willow", "-glass"}
local WAYS = {[D.north] = "north", [D.east] = "east", [D.south] = "south", [D.west] = "west"}
local COLOURS = {{0.9, 0.5, 0.1}, {0.2, 0.5, 0.8}}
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
    s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
    local function bench(look, x, y, way, seated)
      local upright = way == D.east or way == D.west
      local at = {x = upright and x + 0.5 or x, y = upright and y or y + 0.5}
      local e = assert(s.create_entity{name = NAME .. look, position = at, direction = way, force = "player", create_build_effect_smoke = false})
      if not seated then return e end
      for half = 1, 2 do -- as scripts/timber-bench.lua draws them
        local front = (half == 1) == (way ~= D.west)
        for _, mask in ipairs{"", "-mask"} do
          rendering.draw_sprite{sprite = NAME .. look .. "-sitter-" .. half .. "-" .. WAYS[way] .. mask, surface = s, render_layer = "object",
            tint = mask ~= "" and COLOURS[half] or nil, target = {at.x, at.y + (front and 0.06 or 0.04)}}
        end
      end
    end
    for i, look in ipairs(LOOKS) do
      local x = -14 + i * 4
      bench(look, x, -7, D.south)
      bench(look, x, -4, D.south, true)
      bench(look, x, -1, D.north, true)
      bench(look, x - 1, 2, D.east, true)
      bench(look, x + 1, 2, D.west, true)
      bench(look, x, 5, D.north)
      bench(look, x, 7, D.south).die()
    end
  elseif event.tick == 60 then
    game.take_screenshot{surface = s, position = {0, 0}, resolution = {1600, 1120}, zoom = 2, path = "timber-bench-looks.png",
                         show_entity_info = false, show_gui = false, force_render = true, daytime = 0}
    game.set_wait_for_screenshots_to_finish()
  elseif event.tick == 65 then
    log("Capture complete")
  end
end)
