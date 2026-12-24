-- The paint brush: low fences, tall walls and their gates take each paint and lose it again, keep their health and their place in a row, still give
-- and cost the ordinary item, keep their paint in blueprints, and are painted as ghosts too. A player builds over paint, and
-- clicks and drags with the brush. (There is no mouse here: the brush's script is loaded a second time and told of them.)

local E, N = defines.direction.east, defines.direction.north
local brush = require("__solarpunk__/scripts/paint-brush")
local perches = require("__solarpunk__/scripts/perches")

local function test(say, expect, lab_surface, KIND)
  local WALL, GATE = "solarpunk-" .. KIND, "solarpunk-" .. KIND .. "-gate"
  local FROZEN = "solarpunk-frozen-" .. KIND
  local s
  local function build(name, x, y, direction, on)
    (on or s).create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
  end
  local function at(x, y, on)
    local here = (on or s).find_entities_filtered{type = {"wall", "gate", "entity-ghost"}, position = {x, y}}
    expect(#here == 1, "one piece at", x, y, #here)
    return here[1]
  end
  local function paint(entity, colour) return remote.call("solarpunk-paint-brush", "paint", entity, colour) end
  local function name_at(x, y, on)
    local entity = at(x, y, on)
    return entity.type == "entity-ghost" and entity.ghost_name or entity.name
  end
  local function is(x, y, name, on) local got = name_at(x, y, on) expect(got == name, name, "expected, got", got) end

  return
  {
    function()
      s = lab_surface("paint-brush-" .. KIND)
      -- Every paint, and back to bare wood.
      build(WALL, 0.5, 0.5)
      at(0.5, 0.5).damage(20, "enemy", "physical")
      local count = 0
      for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = "wall"}}) do
        local colour = name:sub(1, #WALL + 7) == WALL .. "-paint-" and name:sub(#WALL + 8)
        if colour then
          count = count + 1
          expect(paint(at(0.5, 0.5), colour), "painted", colour)
          is(0.5, 0.5, name)
          expect(not paint(at(0.5, 0.5), colour), "a second coat changes nothing")
        end
      end
      expect(count == 10, "ten paints", count)
      expect(math.abs(at(0.5, 0.5).health - 30) < 0.1, "paint keeps the damage", at(0.5, 0.5).health)
      local function spots() return serpent.line((perches.kinds.fence.spots(at(0.5, 0.5)))) end
      local painted = spots()
      expect(paint(at(0.5, 0.5), nil), "paint comes off")
      is(0.5, 0.5, WALL)
      expect(painted ~= "nil" and painted == spots(), "songbirds sit on it, painted or not", painted, spots())
      -- Painted beside bare: still one wall.
      build(WALL, 1.5, 0.5)
      paint(at(1.5, 0.5), "blue")
      expect(at(0.5, 0.5).wall_neighbours.east == at(1.5, 0.5), "a painted wall joins a bare one")
      -- The low fence and the tall wall join in any paint, and each stays what it is.
      local OTHER = KIND == "timber-wall" and "solarpunk-timber-fence" or "solarpunk-timber-wall"
      build(OTHER, 2.5, 0.5)
      paint(at(2.5, 0.5), "blue")
      is(2.5, 0.5, OTHER .. "-paint-blue")
      expect(at(1.5, 0.5).wall_neighbours.east == at(2.5, 0.5), "a painted fence joins a painted wall")
      -- Nothing else takes paint.
      build("stone-wall", 6.5, 0.5)
      expect(not paint(at(6.5, 0.5), "red"), "stone walls stay as they are")
      local inventory = game.create_inventory(1)
      at(1.5, 0.5).mine{inventory = inventory}
      expect(inventory[1].valid_for_read and inventory[1].name == WALL, "a painted wall mined gives a wall")
      inventory.destroy()

      -- A gate of four is painted whole, whichever tile is clicked, and stays so when it grows or loses a tile.
      for i = 1, 4 do build(GATE, i - 0.5, 10.5, E) end
      paint(at(2.5, 10.5), "red")
      for x, part in pairs{[0.5] = "-left-2", [1.5] = "-span", [2.5] = "-span", [3.5] = "-right-2"} do is(x, 10.5, GATE .. part .. "-paint-red") end
      build(GATE, 4.5, 10.5, E)
      for x, part in pairs{[0.5] = "-left-1-5", [1.5] = "-span", [2.5] = "-right-1-5", [3.5] = "", [4.5] = "-right-1"} do is(x, 10.5, GATE .. part .. "-paint-red") end
      at(1.5, 10.5).destroy{raise_destroy = true}
      is(0.5, 10.5, GATE .. "-paint-red")
      is(2.5, 10.5, GATE .. "-left-1-5-paint-red")
      paint(at(3.5, 10.5), nil)
      is(2.5, 10.5, GATE .. "-left-1-5") is(4.5, 10.5, GATE .. "-right-1-5")
      is(0.5, 10.5, GATE .. "-paint-red")

      -- A blueprint keeps the paint and asks for ordinary pieces. Its ghosts can be painted before they are built.
      build(WALL, 20.5, 0.5) build(GATE, 21.5, 0.5, E) build(WALL, 22.5, 0.5)
      for x = 20.5, 22.5 do paint(at(x, 0.5), "green") end
      local stack = game.create_inventory(1)
      stack[1].set_stack("blueprint")
      stack[1].create_blueprint{surface = s, force = "player", area = {{20, 0}, {23, 1}}}
      local cost = {}
      for _, item in pairs(stack[1].cost_to_build) do cost[item.name] = item.count end
      expect(cost[WALL] == 2 and cost[GATE] == 1 and table_size(cost) == 2, "a painted blueprint's cost", serpent.line(cost))
      stack[1].build_blueprint{surface = s, force = "player", position = {21.5, 10.5}, build_mode = defines.build_mode.forced}
      stack.destroy()
      is(20.5, 10.5, WALL .. "-paint-green") is(21.5, 10.5, GATE .. "-paint-green")
      paint(at(20.5, 10.5), "yellow") paint(at(21.5, 10.5), nil)
      is(20.5, 10.5, WALL .. "-paint-yellow") is(21.5, 10.5, GATE)
      expect(at(21.5, 10.5).direction == E, "a painted ghost keeps its direction")
      for x = 20.5, 22.5 do at(x, 10.5).revive{raise_revive = true} end
      is(20.5, 10.5, WALL .. "-paint-yellow") is(21.5, 10.5, GATE) is(22.5, 10.5, WALL .. "-paint-green")
      return 1
    end,

    function()
      local player = game.players[1]
      expect(player, "a player") if not player then return end
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({40, 6}, s)
      if not player.character then player.create_character() end
      -- A piece built over a painted one takes its paint, and only there.
      build(WALL, 40.5, 0.5) paint(at(40.5, 0.5), "red")
      player.cursor_stack.set_stack{name = GATE, count = 5}
      player.build_from_cursor{position = {40.5, 0.5}, direction = E}
      is(40.5, 0.5, GATE .. "-paint-red")
      player.cursor_stack.set_stack{name = WALL, count = 5}
      player.build_from_cursor{position = {40.5, 0.5}}
      player.build_from_cursor{position = {42.5, 0.5}}
      is(40.5, 0.5, WALL .. "-paint-red") is(42.5, 0.5, WALL)
      player.cursor_stack.clear()

      -- Six walls: two are ghosts, one is another force's.
      local events, e = brush.events, defines.events
      for x = 44.5, 49.5 do build(WALL, x, 3.5) end
      for x = 46.5, 47.5 do
        at(x, 3.5).destroy()
        s.create_entity{name = "entity-ghost", inner_name = WALL, position = {x, 3.5}, force = "player"}
      end
      at(49.5, 3.5).force = "enemy"
      local function mark(event, x0, y0, x1, y1, item)
        local area = {left_top = {x = x0, y = y0}, right_bottom = {x = x1, y = y1}}
        local entities = x0 == x1 and s.find_entities_filtered{type = "wall", position = {x0, y0}} or s.find_entities_filtered{type = "wall", area = area}
        events[event]{player_index = player.index, item = item or "solarpunk-paint-brush", surface = s, area = area, entities = entities, tiles = {}}
      end
      local function row(expected) for i, name in ipairs(expected) do is(43.5 + i, 3.5, WALL .. (name == "" and "" or "-paint-" .. name)) end end
      local function pick(colour) events[e.on_gui_click]{player_index = player.index, element = {valid = true, tags = {["solarpunk-paint-brush"] = colour}}} end
      pick("blue")
      mark(e.on_player_selected_area, 44, 3, 50, 4, "solarpunk-tree-copier")
      row{"", "", "", "", "", ""}
      mark(e.on_player_selected_area, 44, 3, 50, 4)
      row{"blue", "blue", "blue", "blue", "blue", ""}
      pick("yellow")
      mark(e.on_player_selected_area, 45.5, 3.5, 45.5, 3.5) -- a click on a wall, and one near the corner of a ghost
      mark(e.on_player_selected_area, 46.05, 3.05, 46.05, 3.05)
      row{"blue", "yellow", "yellow", "blue", "blue", ""}
      mark(e.on_player_reverse_selected_area, 44, 3, 47, 4)
      row{"", "", "", "blue", "blue", ""}
      pick("bare")
      mark(e.on_player_alt_selected_area, 44, 3, 50, 4)
      row{"", "", "", "", "", ""}
      return 1
    end,

    script.active_mods["space-age"] and function()
      local aquilo = game.planets["aquilo"].create_surface()
      aquilo.request_to_generate_chunks({0, 0}, 1)
      aquilo.force_generate_chunk_requests()
      for _, e in pairs(aquilo.find_entities({{-20, -20}, {20, 20}})) do if e.type ~= "character" then e.destroy() end end
      local tiles = {}
      for x = -10, 10 do for y = -10, 10 do tiles[#tiles + 1] = {name = "ice-platform", position = {x, y}} end end
      aquilo.set_tiles(tiles)
      build(WALL .. "-paint-red", 0.5, 0.5, nil, aquilo)
      is(0.5, 0.5, FROZEN .. "-paint-red", aquilo)
      build(GATE, 1.5, 0.5, E, aquilo)
      paint(at(1.5, 0.5, aquilo), "blue")
      is(1.5, 0.5, FROZEN .. "-gate-paint-blue", aquilo)
      build(FROZEN .. "-paint-red", 30.5, 30.5)
      is(30.5, 30.5, WALL .. "-paint-red")
      return 1
    end or nil,
  }
end

return function(say, expect, lab_surface)
  return {["paint-brush"] = test(say, expect, lab_surface, "timber-wall"), ["paint-brush-fence"] = test(say, expect, lab_surface, "timber-fence")}
end
