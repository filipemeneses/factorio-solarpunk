-- The timber signpost: craftable from the start, up to four boards on one post, which close up when one goes, and blueprints
-- that turn or mirror every board with its icon and text. Turning with R and the shape window need a player, so they are not tested here.

local NAME = "solarpunk-timber-signpost"
local HEIGHT = {a = 0.46, b = 0.92, over = 0.92, c = 1.38, d = 1.84}

return function(say, expect, lab_surface)
  local surface

  local function boards(x, y)
    local found = {}
    for _, board in pairs(surface.find_entities_filtered{type = "display-panel", position = {x, y}}) do found[#found + 1] = board end
    table.sort(found, function(a, b) return HEIGHT[a.name:match("%-(%l+)%-x?%d$")] < HEIGHT[b.name:match("%-(%l+)%-x?%d$")] end)
    return found
  end

  local function places(x, y)
    local parts = {}
    for _, board in pairs(boards(x, y)) do
      parts[#parts + 1] = board.name:match("%-(%l+)%-x?%d$") .. ":" .. (board.display_panel_text ~= "" and board.display_panel_text or "-") .. ":" .. board.direction / 2 + (board.name:find("-x%d$") and 1 or 0)
    end
    return table.concat(parts, " ")
  end

  local function add(x, y, direction, text)
    local before = {}
    for _, board in pairs(boards(x, y)) do before[board.unit_number] = true end
    surface.create_entity{name = NAME, position = {x, y}, direction = direction, force = "player", raise_built = true}
    for _, board in pairs(boards(x, y)) do
      if board.display_panel_text == "" then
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
    for _, up in pairs{0, 0.5, HEIGHT[top.name:match("%-(%l+)%-x?%d$")], HEIGHT[top.name:match("%-(%l+)%-x?%d$")] + 0.25} do
      for _, side in pairs{-0.5, 0, 0.5} do
        someone.update_selected_entity({x + side, y - up})
        expect(someone.selected == top, "picking", top.name, "at", side, up, "found", someone.selected and someone.selected.name)
      end
    end
    someone.destroy()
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
      expect(game.forces.player.recipes[NAME].enabled, "craftable from the start")

      add(0.5, 0.5, 0, "1")
      is(0.5, 0.5, "b:1:0", "one board")
      expect(not surface.can_place_entity{name = "wooden-chest", position = {0.5, 0.5}, force = "player"}, "a chest on the post")
      add(0.5, 0.5, 4, "2")
      add(0.5, 0.5, 8, "3")
      is(0.5, 0.5, "b:1:0 c:2:2 d:3:4", "three boards")
      add(0.5, 0.5, 12, "4")
      is(0.5, 0.5, "a:4:6 over:1:0 c:2:2 d:3:4", "four boards")
      surface.create_entity{name = NAME, position = {0.5, 0.5}, force = "player", raise_built = true}
      is(0.5, 0.5, "a:4:6 over:1:0 c:2:2 d:3:4", "a fifth board")
      local items = surface.count_entities_filtered{type = "item-entity"}
      expect(items == 1, "the fifth comes back as an item", items)

      -- Turned blueprints, with one board that points up-right.
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = surface, force = "player", area = {{0, -2}, {1, 1}}}
      local entities = inventory[1].get_blueprint_entities()
      expect(#entities == 4, "boards in a blueprint", #entities)
      for _, entity in pairs(entities) do
        if entity.name:find("-c-", 1, true) then entity.name, entity.direction = NAME .. "-pointed-old-c-x0", 0 end
      end
      inventory[1].set_blueprint_entities(entities)
      for i, case in ipairs{{{direction = 0}, "a:4:6 over:1:0 c:2:1 d:3:4"}, {{direction = 4}, "a:4:0 over:1:2 c:2:3 d:3:6"},
                            {{direction = 8}, "a:4:2 over:1:4 c:2:5 d:3:0"}, {{direction = 12}, "a:4:4 over:1:6 c:2:7 d:3:2"}} do
        local spec = {surface = surface, force = "player", position = {i * 8 + 0.5, 10.5}}
        for key, value in pairs(case[1]) do spec[key] = value end
        local ghosts, at = inventory[1].build_blueprint(spec), nil
        expect(#ghosts == 4, "ghosts", #ghosts)
        for _, ghost in pairs(ghosts) do
          at = ghost.position
          ghost.revive{raise_revive = true}
        end
        is(at.x, at.y, case[2], "blueprint " .. i)
        expect(boards(at.x, at.y)[3].name:find("pointed-old", 1, true), "the look in blueprint", i)
      end
      inventory.destroy()

      -- One goes: the rest close up, and keep their icons and shapes.
      local all = boards(0.5, 0.5)
      all[2].destroy{raise_destroy = true}
      is(0.5, 0.5, "b:4:6 c:2:2 d:3:4", "after the second went")
      boards(0.5, 0.5)[1].destroy{raise_destroy = true}
      boards(0.5, 0.5)[2].destroy{raise_destroy = true}
      is(0.5, 0.5, "b:2:2", "the last board")
      expect(boards(0.5, 0.5)[1].display_panel_icon.name == "wood", "keeps its icon")
      boards(0.5, 0.5)[1].die()
      expect(#boards(0.5, 0.5) == 0, "all gone")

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
