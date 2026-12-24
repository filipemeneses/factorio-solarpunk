-- The retired machines, a still: each row of the crafting tab, the game's own machines over the retired ones, and the machines
-- that turn, all four ways; then the tab itself. Run with capture.py in a fresh scenario.
local rows = require("__solarpunk__/prototypes/base/retired-list")
script.on_event(defines.events.on_tick, function(event)
  local s = game.surfaces[1]
  local player = game.connected_players[1]
  if event.tick == 5 then
    if player then player.set_controller{type = defines.controllers.spectator} player.game_view_settings.show_minimap = false player.game_view_settings.show_side_menu = false player.game_view_settings.show_research_info = false end
    s.request_to_generate_chunks({0, 0}, 4)
    s.force_generate_chunk_requests()
    local area = {{-60, -50}, {60, 60}}
    for _, e in pairs(s.find_entities_filtered{area = area}) do e.destroy() end
    local natural = {}
    for x = -60, 59 do
      for y = -50, 59 do natural[#natural + 1] = {name = "grass-1", position = {x, y}} end
    end
    s.set_tiles(natural)
    s.destroy_decoratives{area = area}
    s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
    local function place(name, x, y, way)
      return s.create_entity{name = name, position = {x, y}, direction = way, force = "player", create_build_effect_smoke = false}
    end
    local y = -34
    for _, row in ipairs(rows) do
      local x, tall = -24, 0
      for _, machine in ipairs(row) do
        local proto = prototypes.entity["solarpunk-retired-" .. machine]
        if proto then
          x = x + proto.tile_width / 2
          place(machine, x, y)
          place(proto.name, x, y + 7)
          x = x + proto.tile_width / 2 + 2
        end
      end
      y = y + 15
    end
    local x = -22
    for _, machine in ipairs({"boiler", "heat-exchanger", "steam-engine", "steam-turbine"}) do
      for _, way in ipairs({"north", "east", "south", "west"}) do
        place("solarpunk-retired-" .. machine, x, y - 1, defines.direction[way])
        x = x + (machine:find("steam") and 5 or 4)
      end
      if machine == "heat-exchanger" then x, y = -22, y + 7 end
    end
    if prototypes.entity["solarpunk-retired-big-mining-drill"] then
      for i, way in ipairs({"north", "east", "south", "west"}) do place("solarpunk-retired-big-mining-drill", -27 + 7 * i, y + 7, defines.direction[way]) end
    end
    if player then
      -- the tab as the crafting menu lays it out
      local window = player.gui.screen.add{type = "frame", direction = "vertical", caption = {"item-group-name.solarpunk-retired-machines"}}
      window.add{type = "sprite-button", style = "filter_group_button_tab_slightly_larger", sprite = "item-group/solarpunk-retired-machines"}
      local slots = window.add{type = "frame", style = "slot_button_deep_frame", direction = "vertical"}
      for _, row in ipairs(rows) do
        local line = slots.add{type = "table", column_count = 10, style = "filter_slot_table"}
        for _, machine in ipairs(row) do
          if prototypes.item["solarpunk-retired-" .. machine] then line.add{type = "sprite-button", style = "slot_button", sprite = "item/solarpunk-retired-" .. machine} end
        end
      end
      window.location = {24, 24}
    end
  elseif event.tick == 60 then
    game.take_screenshot{surface = s, position = {1, 5}, resolution = {1880, 2980}, zoom = 1.1, path = "retired-machines.png",
                         show_entity_info = false, show_gui = false, force_render = true, daytime = 0}
    if player then
      game.take_screenshot{player = player, position = {30, 80}, resolution = {520, 420}, zoom = 1, path = "retired-machines-tab.png", show_gui = true, daytime = 0}
    end
    game.set_wait_for_screenshots_to_finish()
  elseif event.tick == 65 then
    log("Capture complete")
  end
end)
