-- The game emits real selection events here. For placement, call the same
-- Rotate handler that would receive the player's click position.
local overlay = require("__solarpunk__/scripts/garden-overlay")
local BOX, HIVE = "solarpunk-planter-box", "solarpunk-beehive"
local MEADOW, CARPET = "solarpunk-flower-meadow", "solarpunk-flower-carpet"

return function(say, expect, lab_surface)
  local s, player, box, hive
  local function lay(name, x, y)
    s.set_tiles({{name = name, position = {x, y}}}, false, false, false, true)
  end
  local function put(name, x, y)
    return assert(s.create_entity{name = name, force = "player", position = {x,y}, raise_built = true})
  end
  local function row(entity, name)
    for _, f in pairs(entity.get_tooltip_fields()) do
      if f.name[1] == name then return f.value end
    end
  end
  local function check(green, yellow, orange)
    local g, y, o = 0, 0, 0
    local private, square, text = true, false, false
    local side = green + yellow + orange == 676 and 4 or 1
    local single_tiles = true
    for _, m in pairs(rendering.get_all_objects("solarpunk")) do
      if m.type == "rectangle" then
        local a, b = m.left_top.position, m.right_bottom.position
        local w, h = b.x-a.x, b.y-a.y
        square = square or m.filled and w > side-0.2 and w < side and math.abs(w-h) < 0.001
        if side == 1 then
          single_tiles = single_tiles and w > 0.9 and w < 1 and math.abs(w-h) < 0.001
        end
        local tiles = math.floor(w+0.5)*math.floor(h+0.5)
        private = private and #m.players == 1 and m.players[1].index == player.index
        if m.color.r < 0.1 then g = g+tiles
        elseif m.color.g > 0.4 then y = y+tiles
        else o = o+tiles end
      elseif m.type == "text" then text = true end
    end
    if green + yellow + orange == 112 then expect(single_tiles, "one square per garden tile") end
    expect(private and (square or green+yellow+orange == 0) and not text, "private grid, square cells, no text", private, square, text)
    expect(g == green and y == yellow and o == orange, "green, yellow, orange", g, y, o, "expected", green, yellow, orange)
  end
  local steps = {
    function()
      s = lab_surface("garden-overlay")
      player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      player.teleport({0, -5}, s)
      local tiles = {}
      for x = -6, 5 do for y = -6, 5 do tiles[#tiles+1] = {name = "dirt-1", position = {x, y}} end end
      s.set_tiles(tiles, false)
      lay("stone-path", 3, 0)
      s.create_entity{name = "iron-ore", position = {-3.5, 1.5}, amount = 1000}
      box = put(BOX, 0, 0)
      put("solarpunk-rainwater-collector", -2, 0)
      hive = put(HIVE, 6, 0)
      return 5
    end,
    function()
      player.selected = box
      return 3
    end,
    function()
      check(0, 110, 2)
      expect(row(box, "solarpunk.garden-space") == "110", "open tiles in tooltip")
      expect(row(box, "technology-name.solarpunk-gardening") == "0 / 50", "team progress")
      expect(row(box, "fluid-name.water") == "[img=item/solarpunk-rainwater-collector]", "connected collector")
      lay("stone-path", 2, 0)
      lay("solarpunk-garden-grass", 1, 0)
      s.pollute({0, 0}, 120)
      return 45
    end,
    function()
      check(1, 108, 3)
      expect(row(box, "virtual-signal-name.solarpunk-signal-pollution"), "pollution in tooltip")
      s.clear_pollution()
      lay(MEADOW, -7, 1)
      lay(CARPET, 18, 1)
      lay(CARPET, 19, 1) -- just outside
      player.selected = hive
      return 3
    end,
    function()
      check(2, 1, 673)
      expect(not row(box, "solarpunk.garden-space"), "planter no longer selected")
      expect(row(hive, "solarpunk.garden-nectar") == "5 / 25", "two flower tiers in reach")
      lay(MEADOW, 1, 0)
      for x = 1, 5 do lay(CARPET, x, 3) end
      return 45
    end,
    function()
      check(8, 0, 668)
      expect(row(hive, "solarpunk.garden-nectar") == "26 / 25", "swarm threshold")
      player.selected = nil
      return 3
    end,
    function()
      check(0, 0, 0)
      expect(not row(hive, "solarpunk.garden-nectar"), "hive tooltip cleared")
      for _, name in ipairs{BOX, HIVE} do
        player.cursor_stack.set_stack{name = name, count = 1}
        overlay.events["solarpunk-preview-garden"]{player_index = player.index, cursor_position = {x = -0.25, y = 0.2}}
        local v = storage.garden_views and storage.garden_views[player.index]
        expect(v and v.name == name and v.position.x == 0 and v.position.y == 0
          and (name == BOX and #v.marks == 112 or name == HIVE and #v.marks > 0 and #v.marks < 676)
          and not v.label, "placement grid", name)
        overlay.events[defines.events.on_player_left_game]{player_index = player.index}
        expect(not v or not v.marks[1].valid, "preview cleared")
        player.cursor_stack.clear()
      end
      return 1
    end,
  }
  return {["garden-overlay"] = steps}
end
