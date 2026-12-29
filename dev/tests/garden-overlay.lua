-- The game emits real selection events here. For placement, call the same
-- Rotate handler that would receive the player's click position.
local overlay = require("__solarpunk__/scripts/garden-overlay")
local BOX, HIVE = "solarpunk-planter-box", "solarpunk-beehive"
local MEADOW, CARPET = "solarpunk-flower-meadow", "solarpunk-flower-carpet"
local GRASS = "solarpunk-garden-grass"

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
  -- Every tile in reach against the ground itself: however few drawings there are, each tile has one color, and the right one.
  local function check_places(entity, what)
    local reach, at, seen, wrong, twice = entity.name == BOX and 6 or 13, entity.position, {}, 0, 0
    for _, m in pairs(rendering.get_all_objects("solarpunk")) do
      if m.type == "rectangle" then
        local a, b = m.left_top.position, m.right_bottom.position
        local color = m.color.r < 0.1 and "green" or m.color.g > 0.4 and "yellow" or "orange"
        for x = math.floor(a.x), math.ceil(b.x)-1 do for y = math.floor(a.y), math.ceil(b.y)-1 do
          if seen[x .. " " .. y] then twice = twice+1 end
          seen[x .. " " .. y] = color
        end end
      end
    end
    for x = at.x-reach, at.x+reach-1 do for y = at.y-reach, at.y+reach-1 do
      local dx, dy, tile, color = x+0.5-at.x, y+0.5-at.y, s.get_tile(x, y), "orange"
      local name = tile.valid and tile.name
      if name and name:find("^solarpunk%-flower") or name == "solarpunk-cottage-garden" then color = "green"
      elseif name == GRASS then color = entity.name == BOX and "green" or "yellow"
      elseif entity.name == BOX and name == "dirt-1" and s.count_entities_filtered{area = {{x, y}, {x+1, y+1}}, type = "resource"} == 0 then color = "yellow" end
      if entity.name == BOX and dx*dx+dy*dy > reach*reach then color = nil end
      if seen[x .. " " .. y] ~= color then wrong = wrong+1 say("tile", x, y, name, "should be", color, "is", seen[x .. " " .. y]) end
    end end
    expect(wrong == 0 and twice == 0, what, "tiles of a wrong color", wrong, "colored twice", twice)
  end
  -- Patches of everything, of which `most` is the most common.
  local function mix(most)
    local names, tiles = {GRASS, MEADOW, "solarpunk-cottage-garden", CARPET, "dirt-1", "stone-path"}, {}
    for x = -20, 25 do for y = -20, 19 do
      local n = math.floor(3*math.sin(x*0.45+1) + 3*math.sin(y*0.38+x*0.12) + 6)
      tiles[#tiles+1] = {name = (x+y)%3 ~= 0 and most or names[n%6+1], position = {x, y}}
    end end
    s.set_tiles(tiles, false, false, false, true)
  end
  local alone, beside, edge, swapped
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
    -- A preview stays for its time, whatever the mouse passes over and however many boxes are left in the hand.
    function()
      local rotate, point, hand = overlay.events["solarpunk-preview-garden"], overlay.events[defines.events.on_selected_entity_changed],
        overlay.events[defines.events.on_player_cursor_stack_changed]
      local me = {player_index = player.index}
      local function view() return storage.garden_views[player.index] end
      local function press() rotate{player_index = player.index, cursor_position = {x = 0, y = 0}} end
      player.cursor_stack.set_stack{name = BOX, count = 5}
      press()
      player.selected = s.find_entities_filtered{name = "solarpunk-rainwater-collector"}[1]
      point(me)
      expect(view() and view().until_tick, "preview gone when the mouse passes a collector")
      player.cursor_stack.count = 4
      hand(me)
      expect(view() and view().until_tick, "preview gone when a box of five is set down")
      player.selected = box
      point(me)
      expect(view() and view().entity == box, "pointing at a box shows that box")
      press()
      expect(view() and view().entity == box, "Rotate takes the live view of a box away")
      player.selected = nil
      point(me)
      expect(not view(), "live view stays after the mouse left")
      press()
      player.cursor_stack.clear()
      hand(me)
      expect(not view(), "preview stays with an empty hand")
      -- For the next steps: two boxes side by side without any water.
      alone, beside = put(BOX, 0, 16), put(BOX, 2, 16)
      player.selected = alone
      return 3
    end,
    function()
      expect(not row(alone, "fluid-name.water"), "a dry box beside it counts as water", row(alone, "fluid-name.water"))
      s.find_entity(BOX .. "-water", beside.position).set_fluid(1, {name = "water", amount = 50})
      return 45
    end,
    function()
      expect(row(alone, "fluid-name.water") == "[img=item/" .. BOX .. "]", "water from the box beside it", row(alone, "fluid-name.water"))
      put("solarpunk-garden-pond", 0, 22)
      return 45
    end,
    function()
      expect((row(alone, "fluid-name.water") or ""):find("solarpunk-garden-pond", 1, true), "the pond in reach", row(alone, "fluid-name.water"))
      player.selected = nil
      return 3
    end,
  }
  for _, most in ipairs({"dirt-1", GRASS, MEADOW, "stone-path"}) do
    table.insert(steps, function() mix(most) player.selected = box return 3 end)
    table.insert(steps, function() check_places(box, "box, mostly " .. most) player.selected = hive return 3 end)
    table.insert(steps, function() check_places(hive, "hive, mostly " .. most) player.selected = nil return 3 end)
  end
  -- Two changes that cancel each other out: as many tiles of each color as before.
  table.insert(steps, function()
    player.selected = box
    return 3
  end)
  table.insert(steps, function()
    local path, dirt
    for x = -3, 3 do for y = -3, 3 do
      local name = s.get_tile(x, y).name
      if name == "stone-path" then path = {x, y} elseif name == "dirt-1" then dirt = {x, y} end
    end end
    swapped = path and dirt
    expect(swapped, "a path and bare ground to swap")
    if swapped then lay("dirt-1", path[1], path[2]) lay("stone-path", dirt[1], dirt[2]) end
    return 135
  end)
  table.insert(steps, function()
    check_places(box, "box, two tiles swapped")
    player.selected = nil
    -- Land that was never made, or that another mod took away, within reach of a box.
    -- Far from the player, or the game makes it again at once.
    player.teleport({-100, 0}, s)
    local tiles = {}
    for x = 96, 110 do for y = 0, 20 do tiles[#tiles+1] = {name = "dirt-1", position = {x, y}} end end
    s.set_tiles(tiles)
    edge = put(BOX, 98, 10)
    s.delete_chunk({2, 0})
    return 3
  end)
  table.insert(steps, function()
    expect(not s.get_tile(93, 10).valid, "land still there")
    player.selected = edge
    return 3
  end)
  table.insert(steps, function()
    expect(player.selected == edge, "the box at the edge is pointed at")
    check_places(edge, "box beside land that isn't there")
    player.selected = nil
    return 1
  end)
  return {["garden-overlay"] = steps}
end
