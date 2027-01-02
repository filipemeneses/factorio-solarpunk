-- Trees in blueprints: an area's trees go in as saplings in their right places, the switch takes them out of the copy in
-- the hand and puts them back, trees light up during a drag, and a forced paste leaves the trees that already stand. What
-- needs a mouse (the drag itself, the click on the switch) is not tested here.
-- Used by control.lua.
return function(say, expect)
  local NAME, COPY_TOOL = "solarpunk-sapling", "copy-paste-tool"
  local AREA = {{-10, -10}, {10, 10}}
  local FORCED = defines.build_mode.forced
  local S, player, kinds
  local plan = {{"tree-01", -4.3, 0.7}, {"tree-02", 1.1, 3.9}, {"tree-04", 4.7, -3.2}, {"dry-tree", -1.5, -4.4}}

  local function clear()
    for _, e in pairs(S.find_entities{{-64, -64}, {64, 64}}) do if e.valid and e.type ~= "character" then e.destroy() end end
  end
  local function new_blueprint()
    local stack = game.create_inventory(1)
    stack.insert("blueprint")
    return stack[1]
  end
  -- A blueprint of an area, as a player's drag makes it: what the game puts in, then our saplings.
  local function drag()
    local blueprint = new_blueprint()
    local mapping = blueprint.create_blueprint{surface = S, force = "player", area = AREA}
    return blueprint, remote.call("solarpunk-tree-blueprints", "capture", blueprint, S, AREA, mapping, true), mapping
  end
  local function plant_all()
    for _, e in ipairs(plan) do S.create_entity{name = e[1], position = {e[2], e[3]}, force = "neutral"} end
  end
  local function count(filter) filter.area = AREA return S.count_entities_filtered(filter) end
  local function marked()
    local n = 0
    for _, tree in pairs(S.find_entities_filtered{area = AREA, type = {"tree", "plant"}}) do if tree.to_be_deconstructed() then n = n + 1 end end
    return n
  end
  -- Each ghost sits as far from the chest's as its tree from the chest.
  local function check_places(label, dx, dy)
    for _, e in ipairs(plan) do
      local found = S.find_entities_filtered{ghost_name = NAME, position = {e[2] + dx, e[3] + dy}, radius = 0.05}
      expect(#found == 1 and found[1].tags.solarpunk_tree == e[1], label, "a ghost for", e[1], #found)
    end
  end

  return {["tree-blueprints"] = {
    function()
      S, player = game.surfaces.nauvis, game.players[1]
      kinds = prototypes.mod_data["solarpunk-sapling-variations"].data
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      if not player.character then player.create_character() end
      S.request_to_generate_chunks({0, 0}, 3)
      S.force_generate_chunk_requests()
      local tiles = {}
      for x = -64, 63 do for y = -64, 63 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
      S.set_tiles(tiles, true)
      clear()
      player.teleport{0, 20}

      -- Trees beside buildings; one of them wired, one to be felled.
      plant_all()
      S.create_entity{name = "tree-03", position = {7, 7}, force = "neutral"}.order_deconstruction("player")
      local chest = S.create_entity{name = "steel-chest", position = {0.5, 0.5}, force = "player"}
      local lamp = S.create_entity{name = "small-lamp", position = {3.5, 0.5}, force = "player"}
      local red = defines.wire_connector_id.circuit_red
      chest.get_wire_connector(red, true).connect_to(lamp.get_wire_connector(red, true))
      local plain = new_blueprint()
      plain.create_blueprint{surface = S, force = "player", area = AREA}
      local blueprint, added, mapping = drag()
      expect(added == #plan, "a tree about to be felled stays out; added", added)
      local before, after = plain.get_blueprint_entities(), blueprint.get_blueprint_entities()
      expect(#after == #before + #plan, "entities", #after)
      for i, entity in ipairs(before) do
        expect(serpent.line(entity) == serpent.line(after[i]), "what the game put in is unchanged", entity.name)
        expect(mapping[i].name == after[i].name, "and still at its number")
      end
      for i = #before + 1, #after do
        expect(after[i].variation == kinds[after[i].tags.solarpunk_tree], "looks like its", after[i].tags.solarpunk_tree)
      end
      -- Another mod left nothing the game's map fits, so where the trees belong can't be told.
      local odd = new_blueprint()
      local odd_map = odd.create_blueprint{surface = S, force = "player", area = AREA}
      local rest = odd.get_blueprint_entities()
      rest = {[1] = rest[2]}
      rest[1].entity_number, rest[1].wires = 1, nil
      odd.set_blueprint_entities(rest)
      expect(remote.call("solarpunk-tree-blueprints", "capture", odd, S, AREA, odd_map, true) == 0, "a map that fits nothing adds no misplaced trees")

      -- Without trees, or with only trees about to be felled, the blueprint stays as it is, and the game's map, a list as long
      -- as the blueprint, is not asked for.
      for _, tree in pairs(S.find_entities_filtered{area = AREA, type = "tree"}) do tree.order_deconstruction("player") end
      for _, what in ipairs{"trees about to be felled", "no trees"} do
        local bare = new_blueprint()
        bare.create_blueprint{surface = S, force = "player", area = AREA}
        expect(remote.call("solarpunk-tree-blueprints", "capture", bare, S, AREA, nil, true) == 0, what, "add nothing")
        expect(serpent.line(bare.get_blueprint_entities()) == serpent.line(before), "and change nothing")
        for _, tree in pairs(S.find_entities_filtered{area = AREA, type = "tree"}) do tree.destroy() end
      end

      -- Pasted elsewhere.
      for _, e in pairs(blueprint.build_blueprint{surface = S, force = "player", position = {40, -30}}) do
        if e.ghost_name == "steel-chest" then chest = e.position end
      end
      check_places("pasted:", chest.x - 0.5, chest.y - 0.5)
      return 1
    end,
    function()
      -- Trees and floors in one blueprint. The game places nothing of it if a floor lies under a sapling that can't stand there.
      clear()
      local IN_PAVING = "solarpunk-sapling-in-paving"
      local wanted = { -- a tree, where it stands, the floor laid round it, and the sapling it needs
        {"tree-01", -6.5, 0.5, "concrete", {{-7, 0}, {-6, 0}, {-7, 1}}, IN_PAVING},
        {"tree-02", -2.3, 0.5, "stone-path", {{-2, 0}}, IN_PAVING}, -- with its edge only
        {"tree-03", 1.5, 0.5, "solarpunk-stone-brick-path", {{2, 0}, {0, 0}, {1, 1}}, NAME}, -- beside it, clear of it
        {"tree-04", 5.5, 0.5, "solarpunk-garden-grass", {{5, 0}, {6, 0}}, NAME},
        {"tree-05", 5.5, 4.5, nil, {}, NAME},
      }
      local floors, laid = {}, 0
      for _, w in ipairs(wanted) do
        S.create_entity{name = w[1], position = {w[2], w[3]}, force = "neutral"}
        for _, at in ipairs(w[5]) do floors[#floors + 1] = {name = w[4], position = at} laid = laid + 1 end
      end
      S.set_tiles(floors, true, false)
      S.create_entity{name = "tree-06", position = {-6.5, 4.5}, force = "neutral"}
      S.create_entity{name = "tile-ghost", inner_name = "concrete", position = {-6.5, 4.5}, force = "player"} -- planned, not laid yet
      wanted[#wanted + 1], laid = {"tree-06", -6.5, 4.5, "concrete", {{-7, 4}}, IN_PAVING}, laid + 1
      S.create_entity{name = "steel-chest", position = {0.5, -5.5}, force = "player"}
      expect(count{type = "tree"} == #wanted, "floors go under trees that stand", count{type = "tree"})

      local blueprint = new_blueprint()
      local mapping = blueprint.create_blueprint{surface = S, force = "player", area = AREA, always_include_tiles = true}
      expect(remote.call("solarpunk-tree-blueprints", "capture", blueprint, S, AREA, mapping, true) == #wanted, "all trees come along")
      expect(#blueprint.get_blueprint_tiles() == laid, "and all floors", #blueprint.get_blueprint_tiles(), "of", laid)
      local names = {}
      for _, e in ipairs(blueprint.get_blueprint_entities()) do if e.tags then names[e.tags.solarpunk_tree] = e.name end end
      for _, w in ipairs(wanted) do expect(names[w[1]] == w[6], w[1], "on", w[4], "is", names[w[1]]) end

      -- On bare ground, each way round: the floor first, then the saplings, and the other way.
      for turn, floor_first in ipairs{true, false} do
        local spot = {40, turn * 30 - 45}
        local ghosts, trees, chest = blueprint.build_blueprint{surface = S, force = "player", position = spot}, {}
        expect(#ghosts == #wanted + laid + 1, "everything is placed", #ghosts, "of", #wanted + laid + 1)
        for _, g in pairs(ghosts) do if g.ghost_name == "steel-chest" then chest = g.position end end
        table.sort(ghosts, function(a, b) return (a.type == "tile-ghost") == floor_first and (b.type == "tile-ghost") ~= floor_first end)
        for _, g in ipairs(ghosts) do
          if g.valid then
            expect(g.type == "tile-ghost" or g.ghost_name == "steel-chest" or prototypes.entity[g.ghost_name].items_to_place_this[1].name == NAME, "made of a sapling", g.ghost_name)
            expect(g.revive{raise_revive = true}, "and can be built", g.valid and g.ghost_name)
          end
        end
        for _, w in ipairs(chest and wanted or {}) do
          local x, y = w[2] + chest.x - 0.5, w[3] + chest.y + 5.5
          expect(S.count_entities_filtered{name = w[1], position = {x, y}, radius = 0.05} == 1, w[1], "grows at its place")
          for _, at in ipairs(w[5]) do
            local tile = S.get_tile(at[1] + chest.x - 0.5, at[2] + chest.y + 5.5).name
            expect(tile == w[4], "on its floor", tile, "want", w[4])
          end
        end
        expect(S.count_entities_filtered{name = {NAME, IN_PAVING}} == 0, "no sapling stays")
      end

      local grass = {}
      for x = -64, 63 do for y = -64, 63 do grass[#grass + 1] = {name = "grass-1", position = {x, y}} end end
      S.set_tiles(grass, true)
      return 1
    end,
    function()
      -- The switch starts off, and works on the copy in the hand. A copy here is a blueprint that is gone once the hand lets go.
      local SWITCH = "solarpunk-trees-in-blueprints"
      local function press() remote.call("solarpunk-tree-blueprints", "press", player.index) return player.is_shortcut_toggled(SWITCH) end
      local function copy(take)
        local blueprint = new_blueprint()
        local mapping = blueprint.create_blueprint{surface = S, force = "player", area = AREA}
        remote.call("solarpunk-tree-blueprints", "capture", blueprint, S, AREA, mapping, take, player.index)
        player.cursor_stack.set_stack(blueprint)
        player.cursor_stack_temporary = true
      end
      local function hand() return player.cursor_stack.get_blueprint_entities() or {} end
      local function trees()
        local n = 0
        for _, e in ipairs(hand()) do if e.name == NAME then n = n + 1 end end
        return n
      end
      -- Everything in the hand, in an order of its own, wires by what they join.
      local function content()
        local list, places = hand(), {}
        for _, e in ipairs(list) do places[e.entity_number] = e.name .. " " .. e.position.x .. " " .. e.position.y end
        local lines = {}
        for _, e in ipairs(list) do
          local wires = {}
          for _, wire in ipairs(e.wires or {}) do wires[#wires + 1] = places[wire[1]] .. ":" .. wire[2] .. " " .. places[wire[3]] .. ":" .. wire[4] end
          table.sort(wires)
          lines[#lines + 1] = places[e.entity_number] .. " " .. serpent.line(e.tags) .. " " .. tostring(e.variation) .. " " .. table.concat(wires, ",")
        end
        table.sort(lines)
        return table.concat(lines, "\n")
      end

      clear()
      plant_all()
      -- Wired, and with a tree's ghost between them, which the game copies like any other ghost.
      local chest = S.create_entity{name = "steel-chest", position = {0.5, 0.5}, force = "player"}
      S.create_entity{name = "entity-ghost", inner_name = NAME, position = {2.5, 0.5}, force = "player", tags = {solarpunk_tree = "tree-03"}}
      local lamp = S.create_entity{name = "small-lamp", position = {6.5, 0.5}, force = "player"}
      local red = defines.wire_connector_id.circuit_red
      chest.get_wire_connector(red, true).connect_to(lamp.get_wire_connector(red, true))

      expect(not player.is_shortcut_toggled(SWITCH), "trees stay out until the player switches them on")
      copy(false)
      expect(#hand() == 3 and trees() == 1, "a copy with the switch off is the game's own", #hand(), trees())
      expect(press() == true and trees() == #plan + 1, "switched on, the copy in the hand gets its trees", trees())
      local full = content()
      expect(press() == false and trees() == 0 and #hand() == 2, "switched off, they go, the ghost among them too", trees(), #hand())
      local _, ends = content():gsub(":1", "")
      expect(ends == 4, "and the wire stays, told by both of its ends", content())
      press()
      expect(content() == full, "and back they come as they were", content())
      copy(true)
      expect(trees() == #plan + 1 and content() == full, "a copy with the switch on is the same one", content())
      press() press()
      expect(content() == full, "also after going and coming back", content())
      -- The next paste brings what the hand held last.
      player.clear_cursor()
      player.activate_paste()
      expect(trees() == #plan + 1, "the clipboard has the trees", trees())
      press()
      player.clear_cursor()
      player.activate_paste()
      expect(trees() == 0 and #hand() == 2, "and loses them with the hand", trees(), #hand())

      -- Another copy gets no trees of this one.
      local other = new_blueprint()
      other.set_blueprint_entities{{entity_number = 1, name = "steel-chest", position = {0.5, 0.5}}}
      player.cursor_stack.set_stack(other)
      player.cursor_stack_temporary = true
      press()
      expect(trees() == 0 and #hand() == 1, "another copy stays as it is", trees(), #hand())
      -- A blueprint the player keeps isn't touched.
      copy(true)
      local kept = new_blueprint()
      kept.set_blueprint_entities(hand())
      player.cursor_stack.set_stack(kept)
      player.cursor_stack_temporary = false
      press()
      expect(trees() == #plan + 1, "a blueprint to keep keeps its trees", trees())
      -- Nothing but trees: the switch leaves them.
      press()
      local only = {}
      for i, e in ipairs(plan) do only[i] = {entity_number = i, name = NAME, position = {e[2], e[3]}, variation = kinds[e[1]], tags = {solarpunk_tree = e[1]}} end
      local forest = new_blueprint()
      forest.set_blueprint_entities(only, false)
      player.cursor_stack.set_stack(forest)
      player.cursor_stack_temporary = true
      press()
      expect(trees() == #plan, "a copy of trees alone keeps them", trees())
      player.clear_cursor()

      -- Floors and trees, without a building: the floors stay.
      clear()
      plant_all()
      local floor = new_blueprint()
      floor.set_blueprint_tiles{{name = "stone-path", position = {0, 0}}, {name = "stone-path", position = {1, 0}}}
      remote.call("solarpunk-tree-blueprints", "capture", floor, S, AREA, {}, true, player.index)
      player.cursor_stack.set_stack(floor)
      player.cursor_stack_temporary = true
      if not player.is_shortcut_toggled(SWITCH) then player.set_shortcut_toggled(SWITCH, true) end
      expect(trees() == #plan, "floors take trees along", trees())
      press()
      expect(trees() == 0 and #player.cursor_stack.get_blueprint_tiles() == 2, "and lose them alone", trees())
      press()
      expect(trees() == #plan, "and get them back", trees())
      press()
      player.clear_cursor()
      return 1
    end,
    function()
      -- A drag, told step by step as the game does. One more tree waits to be felled, and a chest stands among them.
      clear()
      plant_all()
      S.create_entity{name = "tree-03", position = {2, -1}, force = "neutral"}.order_deconstruction("player")
      local chest = S.create_entity{name = "steel-chest", position = {0.5, 0.5}, force = "player"}
      local function press() remote.call("solarpunk-tree-blueprints", "press", player.index) end
      local function drag_to(item, entities, x0, y0, x1, y1)
        remote.call("solarpunk-tree-blueprints", "drag", {player_index = player.index, tick = game.tick, item = item, surface = S,
          area = {left_top = {x = x0, y = y0}, right_bottom = {x = x1, y = y1}}, entities = entities, tiles = {}})
      end
      -- The trees that are lit, by name.
      local function lit()
        local names = {}
        for _, box in pairs(S.find_entities_filtered{type = "highlight-box"}) do
          expect(box.highlight_box_type == "copy" and box.render_player == player, "the game's own box, for this player")
          local name = "a box at " .. box.position.x .. " " .. box.position.y
          for _, e in ipairs(plan) do if math.abs(box.position.x - e[2]) < 1 and math.abs(box.position.y - e[3]) < 1 then name = e[1] end end -- it gives whole tiles
          names[#names + 1] = name
        end
        table.sort(names)
        return table.concat(names, " ")
      end
      local ALL = "dry-tree tree-01 tree-02 tree-04"
      local COPY, BLUEPRINT = COPY_TOOL, "blueprint"

      if player.is_shortcut_toggled("solarpunk-trees-in-blueprints") then press() end
      press()
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      expect(lit() == "", "nothing lit before anybody can make saplings", lit())
      player.force.recipes[NAME].enabled = true
      drag_to(COPY, {chest}, -10, -10, -9, -9)
      expect(lit() == "", "nothing lit over no trees", lit())
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      expect(lit() == ALL, "all that come along, and not the one to be felled", lit())
      local boxes = S.find_entities_filtered{type = "highlight-box"}
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      for _, box in pairs(boxes) do expect(box.valid, "a tree that stays keeps its box") end
      drag_to(COPY, {chest}, -10, -10, 0, 10)
      expect(lit() == "dry-tree tree-01", "smaller: those outside go out", lit())
      drag_to(COPY, {chest}, 0, -10, 10, 10)
      expect(lit() == "tree-02 tree-04", "over to the other side", lit())
      drag_to(COPY, {}, -10, -10, 10, 10)
      expect(lit() == ALL, "the copy tool takes trees alone", lit())
      for _, box in pairs(S.find_entities_filtered{type = "highlight-box"}) do box.destroy() end -- as after a minute
      drag_to(COPY, {chest}, -10, -10, 0, 10)
      drag_to("cut-paste-tool", {chest}, -10, -10, 0, 10)
      expect(lit() == "", "boxes that are gone already do no harm", lit())
      -- A tree that is felled meanwhile.
      local felled = S.create_entity{name = "tree-01", position = {-7, -7}, force = "neutral"}
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      felled.destroy()
      drag_to(COPY, {chest}, -5, -10, 10, 10)
      drag_to(BLUEPRINT, {chest}, -10, -10, 10, 10)
      expect(lit() == ALL, "a blueprint takes them beside something else", lit())
      drag_to(BLUEPRINT, {}, -10, -10, 10, 10)
      expect(lit() == "", "but not alone", lit())
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      drag_to("cut-paste-tool", {chest}, -10, -10, 10, 10)
      expect(lit() == "", "a cut takes none", lit())
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      press()
      expect(lit() == "", "switched off, they go out", lit())
      drag_to(COPY, {chest}, -10, -10, 10, 10)
      expect(lit() == "", "and stay out", lit())
      press()

      -- The button goes up over trees alone: the hand is reported again, with the copy tool still in it.
      player.clear_cursor()
      chest.destroy()
      drag_to(COPY, {}, -10, -10, 10, 10)
      player.cursor_stack.set_stack(COPY)
      return 1
    end,
    function()
      expect(#S.find_entities_filtered{type = "highlight-box"} == 0, "the light ends with the drag")
      local stack = player.cursor_stack
      expect(stack.valid_for_read and stack.is_blueprint and player.cursor_stack_temporary, "trees alone are in the hand, as a copy")
      local list = stack.valid_for_read and stack.is_blueprint and stack.get_blueprint_entities() or {}
      expect(#list == #plan, "all of them", #list)
      for _, e in ipairs(list) do expect(e.name == NAME and kinds[e.tags.solarpunk_tree] == e.variation, "as saplings of their kind", e.name) end
      player.clear_cursor()
      player.activate_paste()
      expect(player.cursor_stack.valid_for_read and #(player.cursor_stack.get_blueprint_entities() or {}) == #plan, "and on the clipboard")
      player.clear_cursor()
      -- The same tool taken into the hand without a drag copies nothing.
      player.cursor_stack.set_stack(COPY_TOOL)
      return 1
    end,
    function()
      expect(player.cursor_stack.valid_for_read and player.cursor_stack.name == COPY_TOOL, "the tool alone copies nothing")
      player.clear_cursor()
      remote.call("solarpunk-tree-blueprints", "press", player.index)
      return 1
    end,
    function()
      -- Exactly over the same trees, whatever the paste snaps to.
      clear()
      plant_all()
      local blueprint = new_blueprint()
      local made = {}
      for i, e in ipairs(plan) do made[i] = {entity_number = i, name = NAME, position = {e[2], e[3]}, variation = kinds[e[1]], tags = {solarpunk_tree = e[1]}} end
      blueprint.set_blueprint_entities(made, false)
      player.cursor_stack.set_stack(blueprint)
      player.build_from_cursor{position = {30, 30}}
      local g = S.find_entities_filtered{ghost_name = NAME}[1]
      local dx, dy
      for _, e in ipairs(plan) do if e[1] == g.tags.solarpunk_tree then dx, dy = g.position.x - e[2], g.position.y - e[3] end end
      -- The trees move to where the paste lands: the same shift on whole tiles.
      clear()
      for _, e in ipairs(plan) do S.create_entity{name = e[1], position = {e[2] + dx - 30, e[3] + dy - 30}, force = "neutral"} end
      player.build_from_cursor{position = {0, 0}, build_mode = FORCED}
      expect(count{type = "tree"} == #plan and marked() == 0, "the same trees stay: marked", marked(), "of", count{type = "tree"})
      expect(count{ghost_name = NAME} == 0, "and need no ghosts", count{ghost_name = NAME})
      -- Another kind on the spot makes way, as it does for any building.
      clear()
      for _, e in ipairs(plan) do S.create_entity{name = "tree-08", position = {e[2] + dx - 30, e[3] + dy - 30}, force = "neutral"} end
      player.build_from_cursor{position = {0, 0}, build_mode = FORCED}
      expect(marked() == #plan, "other kinds make way: marked", marked())
      expect(count{ghost_name = NAME} == #plan, "for their ghosts", count{ghost_name = NAME})
      return 1
    end,
  }}
end
