-- The game itself sends the events of what the player points at and holds.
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
  -- The ground's colors are one bitmap, a pixel for each tile: the color of each tile by its place, and how strong they are.
  local function painted()
    local seen, twice, private, squares, strength, bitmaps = {}, 0, true, true, nil, 0
    for _, m in pairs(rendering.get_all_objects("solarpunk")) do
      if m.type == "bitmap" then
        bitmaps = bitmaps+1
        local w, h, at, pixels = m.bitmap_width, m.bitmap_height, m.target.position, m.pixels
        squares = squares and m.sprite_width == w and m.sprite_height == h and m.bitmap_format == "rgba8888" and #pixels == 4*w*h
        for i = 0, w*h-1 do
          local r, g, _, a = pixels:byte(4*i+1, 4*i+4)
          if a > 0 then
            local key = at.x-w/2+i%w .. " " .. at.y-h/2+math.floor(i/w)
            if seen[key] then twice = twice+1 end
            seen[key] = r == 0 and "green" or r == g and "yellow" or "orange"
            strength = a/255
          end
        end
      end
      if m.type == "bitmap" or m.type == "line" then private = private and #m.players == 1 and m.players[1].index == player.index end
    end
    expect(private and squares and twice == 0 and bitmaps <= 1, "private, a square for each tile, one color for each", private, squares, twice, bitmaps)
    return seen, strength
  end
  local function check(green, yellow, orange)
    local n = {green = 0, yellow = 0, orange = 0}
    for _, color in pairs(painted()) do n[color] = n[color]+1 end
    expect(n.green == green and n.yellow == yellow and n.orange == orange,
      "green, yellow, orange", n.green, n.yellow, n.orange, "expected", green, yellow, orange)
  end
  local function color_of(kind, x, y)
    local tile = s.get_tile(x, y)
    local name = tile.valid and tile.name
    if name and name:find("^solarpunk%-flower") or name == "solarpunk-cottage-garden" then return "green" end
    if name == GRASS then return kind == BOX and "green" or "yellow" end
    if kind == BOX and name and (name == "dirt-1" or name:find("^lab%-")) and s.count_entities_filtered{area = {{x, y}, {x+1, y+1}}, type = "resource"} == 0 then return "yellow" end
    return "orange"
  end
  -- Every tile of a square against the ground itself, and nothing outside it. `round`: only what a planter box in its middle reaches.
  local function check_square(what, kind, left, top, width, round)
    local seen, wrong, outside, half = painted(), 0, 0, width/2
    for x = left, left+width-1 do for y = top, top+width-1 do
      local dx, dy, color = x+0.5-left-half, y+0.5-top-half, color_of(kind, x, y)
      if round and dx*dx+dy*dy > half*half then color = nil end
      if seen[x .. " " .. y] ~= color then wrong = wrong+1 say("tile", x, y, "should be", color, "is", seen[x .. " " .. y]) end
      seen[x .. " " .. y] = nil
    end end
    for _ in pairs(seen) do outside = outside+1 end
    expect(wrong == 0 and outside == 0, what, "tiles of a wrong color", wrong, "outside", outside)
  end
  local function check_places(entity, what)
    local reach, at = entity.name == BOX and 6 or 13, entity.position
    check_square(what, entity.name, at.x-reach, at.y-reach, 2*reach, entity.name == BOX)
  end
  -- The ground round the player with one in the hand: blocks of 8 tiles, enough for one set down as far as they can build.
  local function check_hand(what, kind)
    local far = kind == BOX and 2 or 3
    local left, top = (math.floor(player.position.x/8)-far)*8, (math.floor(player.position.y/8)-far)*8
    check_square(what, kind, left, top, (2*far+1)*8)
    local _, strength = painted()
    expect(strength and math.abs(strength-0.25) < 0.01, what, "faint colors", strength)
    local reach = 10 + (kind == BOX and 6 or 13)
    expect(player.position.x-reach >= left and player.position.x+reach <= left+(2*far+1)*8, what, "all that one could reach is colored")
  end
  local function count() local n = 0 for _, m in pairs(rendering.get_all_objects("solarpunk")) do if m.type == "line" or m.type == "bitmap" then n = n+1 end end return n end
  -- Patches of everything, of which `most` is the most common.
  local function mix(most)
    local names, tiles = {GRASS, MEADOW, "solarpunk-cottage-garden", CARPET, "dirt-1", "stone-path"}, {}
    for x = -20, 25 do for y = -20, 19 do
      local n = math.floor(3*math.sin(x*0.45+1) + 3*math.sin(y*0.38+x*0.12) + 6)
      tiles[#tiles+1] = {name = (x+y)%3 ~= 0 and most or names[n%6+1], position = {x, y}}
    end end
    s.set_tiles(tiles, false, false, false, true)
  end
  local alone, beside, edge, swapped, home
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
      player.cursor_stack.set_stack{name = BOX, count = 5}
      return 1 -- all of it at once
    end,
    -- One in the hand: the ground round the player, whatever the mouse passes over and however many are left.
    function()
      check_hand("a box in the hand", BOX)
      player.selected = s.find_entities_filtered{name = "solarpunk-rainwater-collector"}[1]
      player.cursor_stack.count = 4
      return 5
    end,
    function()
      check_hand("pointing at a collector, one box fewer", BOX)
      player.selected = box
      return 5
    end,
    function()
      check_hand("pointing at a box, with another in the hand", BOX)
      expect(row(box, "solarpunk.garden-space"), "the box pointed at still tells its open tiles")
      lay(CARPET, 2, -3)
      lay("stone-path", -1, -2)
      return 40
    end,
    function()
      check_hand("tiles changed under the colors", BOX)
      player.cursor_stack.clear()
      return 5
    end,
    function()
      check_places(box, "the box pointed at gets its own ground back")
      local _, strength = painted()
      expect(strength and math.abs(strength-0.5) < 0.01, "strong colors round it", strength)
      player.selected = nil
      player.cursor_stack.set_stack{name = HIVE, count = 1}
      return 1
    end,
    function()
      check_hand("a hive in the hand", HIVE)
      player.teleport({21, 3}, s)
      return 1
    end,
    function()
      check_hand("after a walk", HIVE)
      player.teleport({9, -14}, s)
      return 1
    end,
    function()
      check_hand("after a walk back and up", HIVE)
      player.cursor_stack.clear()
      return 5
    end,
    function()
      expect(count() == 0, "an empty hand leaves no colors", count())
      player.cursor_ghost = BOX
      return 1 -- all of it at once
    end,
    function()
      check_hand("a ghost in the hand", BOX)
      player.cursor_ghost = nil
      player.cursor_stack.set_stack{name = "iron-plate", count = 1}
      return 5
    end,
    function()
      expect(count() == 0, "another item leaves no colors", count())
      player.cursor_stack.set_stack{name = BOX, count = 1}
      return 1 -- all of it at once
    end,
    function()
      check_hand("a box again", BOX)
      home, s = s, lab_surface("garden-overlay-2")
      player.teleport({40, 9}, s)
      return 90
    end,
    function()
      check_hand("on another surface, with the box in the hand", BOX)
      for _, m in pairs(rendering.get_all_objects("solarpunk")) do
        if (m.type == "line" or m.type == "bitmap") and m.surface ~= s then expect(false, "colors left on the first surface") break end
      end
      s = home
      -- Nobody can leave this game, so this asks a copy of the script, which has a storage of its own.
      local me = {player_index = player.index}
      overlay.events[defines.events.on_player_cursor_stack_changed](me)
      local hand = storage.garden_hands and storage.garden_hands[player.index]
      expect(hand and hand.name == BOX, "the copy knows the box in the hand")
      if hand then
        local mark = hand.marks[1]
        overlay.events[defines.events.on_player_left_game](me)
        expect(mark and not mark.valid and not storage.garden_hands[player.index], "a player who leaves takes the colors along")
      end
      player.cursor_stack.clear()
      player.teleport({0, -5}, s)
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
