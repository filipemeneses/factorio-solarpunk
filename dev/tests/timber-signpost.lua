-- The timber signpost: craftable from the start, up to four boards on one post, which close up when one goes, and blueprints
-- that turn or mirror every board with its icon and text. Its window is in windows.lua. Turning with R is not tested.

local NAME = "solarpunk-timber-signpost"
local HEIGHT = {a = 0.40, b = 1.00, btop = 1.00, over = 1.00, c = 1.60, ctop = 1.60, d = 2.20}

return function(say, expect, lab_surface)
  local surface

  local function boards(x, y)
    local found = {}
    for _, board in pairs(surface.find_entities_filtered{type = "display-panel", position = {x, y}}) do found[#found + 1] = board end
    table.sort(found, function(a, b) return HEIGHT[a.name:match("%-(%l+)%-[%ds]$")] < HEIGHT[b.name:match("%-(%l+)%-[%ds]$")] end)
    return found
  end

  -- A board's text without its arrow.
  local function words(board)
    return (board.display_panel_text:gsub("^%[virtual%-signal=[%a-]+%-arrow%] ?", ""))
  end

  local function places(x, y)
    local parts = {}
    for _, board in pairs(boards(x, y)) do
      parts[#parts + 1] = board.name:match("%-(%l+)%-[%ds]$") .. ":" .. (words(board) ~= "" and words(board) or "-") .. ":" .. board.name:sub(-1)
    end
    return table.concat(parts, " ")
  end

  local function add(x, y, direction, text)
    local before = {}
    for _, board in pairs(boards(x, y)) do before[board.unit_number] = true end
    surface.create_entity{name = NAME, position = {x, y}, direction = direction, force = "player", raise_built = true}
    for _, board in pairs(boards(x, y)) do
      if words(board) == "" then
        board.display_panel_text = text
        board.display_panel_icon = {type = "item", name = "wood"}
      end
    end
  end

  -- The topmost board answers for the whole post.
  local function pick(x, y)
    local someone = surface.create_entity{name = "character", position = {x - 1.5, y + 1.5}, force = "player"}
    local all = boards(x, y)
    local top = all[#all]
    for _, up in pairs{0, 0.5, HEIGHT[top.name:match("%-(%l+)%-[%ds]$")], HEIGHT[top.name:match("%-(%l+)%-[%ds]$")] + 0.25} do
      for _, side in pairs{-0.5, 0, 0.5} do
        someone.update_selected_entity({x + side, y - up})
        expect(someone.selected == top, "picking", top.name, "at", side, up, "found", someone.selected and someone.selected.name)
      end
    end
    someone.destroy()
  end

  -- The dark patches behind the icons of a post.
  local function patches(x, y)
    local count = 0
    for _, drawing in pairs(rendering.get_all_objects("solarpunk")) do
      local board = drawing.target and drawing.target.entity
      if board and board.valid and board.name:find(NAME, 1, true) and board.surface == surface and board.position.x == x and board.position.y == y then
        count = count + 1
      end
    end
    return count
  end

  local function is(x, y, wanted, what)
    local got = places(x, y)
    expect(got == wanted, what, "is", got, "not", wanted)
    pick(x, y)
  end

  local steps =
  {
    function()
      surface = lab_surface("timber-signpost")
      expect(not game.forces.player.recipes[NAME].enabled, "waits for its step") -- tested in steps

      add(0.5, 0.5, 0, "1")
      is(0.5, 0.5, "btop:1:2", "one board")
      expect(not surface.can_place_entity{name = "wooden-chest", position = {0.5, 0.5}, force = "player"}, "a chest on the post")
      add(0.5, 0.5, 4, "2")
      add(0.5, 0.5, 8, "3")
      is(0.5, 0.5, "b:1:2 c:2:2 d:3:6", "three boards")
      add(0.5, 0.5, 12, "4")
      is(0.5, 0.5, "a:4:6 over:1:2 c:2:2 d:3:6", "four boards")
      surface.create_entity{name = NAME, position = {0.5, 0.5}, force = "player", raise_built = true}
      is(0.5, 0.5, "a:4:6 over:1:2 c:2:2 d:3:6", "a fifth board")
      local items = surface.count_entities_filtered{type = "item-entity"}
      expect(items == 1, "the fifth comes back as an item", items)

      -- Turned blueprints, with one red board that points up-right. None ends up pointing straight up or down.
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = surface, force = "player", area = {{0, -2}, {1, 1}}}
      local entities = inventory[1].get_blueprint_entities()
      expect(#entities == 4, "boards in a blueprint", #entities)
      for _, entity in pairs(entities) do
        if entity.name:find("-c-", 1, true) then entity.name, entity.direction = NAME .. "-red-c-1", 0 end
      end
      inventory[1].set_blueprint_entities(entities)
      for i, case in ipairs{{{direction = 0}, "a:4:6 over:1:2 c:2:1 d:3:6"}, {{direction = 4}, "a:4:7 over:1:3 c:2:3 d:3:7"},
                            {{direction = 8}, "a:4:2 over:1:6 c:2:5 d:3:2"}, {{direction = 12}, "a:4:5 over:1:1 c:2:7 d:3:5"}} do
        local spec = {surface = surface, force = "player", position = {i * 8 + 0.5, 10.5}}
        for key, value in pairs(case[1]) do spec[key] = value end
        local ghosts, at = inventory[1].build_blueprint(spec), nil
        expect(#ghosts == 4, "ghosts", #ghosts)
        for _, ghost in pairs(ghosts) do
          at = ghost.position
          ghost.revive{raise_revive = true}
        end
        is(at.x, at.y, case[2], "blueprint " .. i)
        expect(boards(at.x, at.y)[3].name:find("-red-", 1, true), "the colour in blueprint", i)
        local ways = {["1"] = "up-right", ["2"] = "right", ["3"] = "down-right", ["5"] = "down-left", ["6"] = "left", ["7"] = "up-left"}
        for _, board in pairs(boards(at.x, at.y)) do
          local wanted = "[virtual-signal=" .. ways[board.name:sub(-1)] .. "-arrow] " .. words(board)
          expect(board.display_panel_text == wanted, "the arrow in blueprint", i, "is", board.display_panel_text, "not", wanted)
        end
        expect(patches(at.x, at.y) == 4, "patches in blueprint", i, patches(at.x, at.y))
      end
      inventory.destroy()

      -- One goes: the rest close up, and keep their icons and aims.
      local all = boards(0.5, 0.5)
      all[2].destroy{raise_destroy = true}
      is(0.5, 0.5, "b:4:6 c:2:2 d:3:6", "after the second went")
      boards(0.5, 0.5)[1].destroy{raise_destroy = true}
      boards(0.5, 0.5)[2].destroy{raise_destroy = true}
      is(0.5, 0.5, "btop:2:2", "the last board")
      expect(boards(0.5, 0.5)[1].display_panel_icon.name == "wood", "keeps its icon")
      expect(patches(0.5, 0.5) == 1, "one patch", patches(0.5, 0.5))
      boards(0.5, 0.5)[1].die()
      expect(#rendering.get_all_objects("solarpunk") == 16, "patches left on the blueprints' posts only", #rendering.get_all_objects("solarpunk"))
      expect(#boards(0.5, 0.5) == 0, "all gone")
      expect(surface.count_entities_filtered{name = NAME .. "-white-remnants"} == 1, "a wreck in its colour")

      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true}) do
          surface.set_property("pressure", pressure)
          expect(surface.can_place_entity{name = NAME, position = {-10.5, 0.5}, force = "player"} == allowed, "at", pressure, "hPa")
        end
      end
      return 5
    end,
  }
  return {["timber-signpost"] = steps}
end
