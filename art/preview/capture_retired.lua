-- The retired machines, a still: every look of every size, each under the game's own machine, beside planter boxes, and the
-- buttons of their window with the item. Run with capture.py in a fresh base-game scenario.
local sizes = require("__solarpunk__/prototypes/base/retired-looks")
script.on_event(defines.events.on_tick, function(event)
  local s = game.surfaces[1]
  local player = game.connected_players[1]
  if event.tick == 5 then
    if player then player.set_controller{type = defines.controllers.spectator} player.game_view_settings.show_minimap = false player.game_view_settings.show_side_menu = false player.game_view_settings.show_research_info = false end
    s.request_to_generate_chunks({0, 0}, 3)
    s.force_generate_chunk_requests()
    local area = {{-40, -30}, {40, 30}}
    for _, e in pairs(s.find_entities_filtered{area = area}) do e.destroy() end
    local natural = {}
    for x = -40, 39 do
      for y = -30, 29 do natural[#natural + 1] = {name = "grass-1", position = {x, y}} end
    end
    s.set_tiles(natural)
    s.destroy_decoratives{area = area}
    s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
    local y = -7
    for _, size in ipairs(sizes) do
      local step = size.tiles[1] + 1
      for i, look in ipairs(size.looks) do
        local x = -11 + (i - 1) * step
        s.create_entity{name = look, position = {x, y}, force = "player", create_build_effect_smoke = false}
        local one = s.create_entity{name = size.name, position = {x, y + step + 1}, force = "player", create_build_effect_smoke = false}
        one.graphics_variation = i
      end
      s.create_entity{name = "solarpunk-planter-box", position = {-11 + #size.looks * step, y + step + 1}, force = "player"}
      y = y + 2 * step + 2
    end
    if player then
      local window = player.gui.screen.add{type = "frame", direction = "vertical", caption = prototypes.entity[sizes[1].name].localised_name}
      for _, size in ipairs(sizes) do
        local slots = window.add{type = "frame", style = "slot_button_deep_frame"}
        local row = slots.add{type = "table", column_count = 10, style = "filter_slot_table"}
        for _, look in ipairs(size.looks) do row.add{type = "sprite-button", style = "slot_button", sprite = "entity/" .. look} end
        row.add{type = "sprite-button", style = "slot_button", sprite = "item/" .. size.name}
        row.add{type = "sprite-button", style = "slot_button", sprite = "item/solarpunk-planter-box"}
      end
      window.location = {24, 24}
    end
  elseif event.tick == 60 then
    game.take_screenshot{surface = s, position = {1.5, -0.5}, resolution = {1860, 1200}, zoom = 2, path = "retired-machines.png",
                         show_entity_info = false, show_gui = false, force_render = true, daytime = 0}
    if player then
      game.take_screenshot{player = player, position = {30, 0}, resolution = {700, 300}, zoom = 2, path = "retired-machines-window.png", show_gui = true, daytime = 0}
    end
    game.set_wait_for_screenshots_to_finish()
  elseif event.tick == 65 then
    log("Capture complete")
  end
end)
