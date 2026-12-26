-- Trees in blueprints: an area's trees go in as saplings in their right places, and a forced paste leaves the
-- trees that already stand. What needs a mouse (the events, the tool, the switch) is not tested here.
-- Used by control.lua.
return function(say, expect)
  local NAME = "solarpunk-sapling"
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
    return blueprint, remote.call("solarpunk-tree-blueprints", "capture", blueprint, S, AREA, mapping), mapping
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
      expect(remote.call("solarpunk-tree-blueprints", "capture", odd, S, AREA, odd_map) == 0, "a map that fits nothing adds no misplaced trees")

      -- Without trees, or with only trees about to be felled, the blueprint stays as it is, and the game's map, a list as long
      -- as the blueprint, is not asked for.
      for _, tree in pairs(S.find_entities_filtered{area = AREA, type = "tree"}) do tree.order_deconstruction("player") end
      for _, what in ipairs{"trees about to be felled", "no trees"} do
        local bare = new_blueprint()
        bare.create_blueprint{surface = S, force = "player", area = AREA}
        expect(remote.call("solarpunk-tree-blueprints", "capture", bare, S, AREA) == 0, what, "add nothing")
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
