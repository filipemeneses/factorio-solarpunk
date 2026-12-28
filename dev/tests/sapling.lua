-- Saplings: planted by hand, by robots and by scripts, each becomes the tree its tag names. Ghosts of them
-- fit in blueprints, turn with them, and are refused where trees don't grow. Used by control.lua.
return function(say, expect)
  local NAME, SEEDLING = "solarpunk-sapling", "tree-plant"
  local MANUAL, MODE = defines.build_check_type.manual, defines.build_mode
  local LIVING = {["tree-01"] = true, ["tree-02"] = true, ["tree-04"] = true, ["tree-05"] = true}
  local TREES = {"tree", "plant"}
  local S, player, seedlings, kinds

  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles, true)
  end
  local function clear()
    for _, e in pairs(S.find_entities{{-64, -64}, {64, 64}}) do if e.valid and e.type ~= "character" then e.destroy() end end
  end
  local function saplings_left() return S.count_entities_filtered{name = NAME} end
  local function ghosts() return S.find_entities_filtered{type = "entity-ghost"} end
  -- The one tree at a place, by name.
  local function tree_at(x, y)
    local found = S.find_entities_filtered{type = TREES, position = {x, y}, radius = 0.1}
    return #found == 1 and found[1].name or #found .. " trees", found[1]
  end
  local function untagged(kind) if seedlings then return kind == SEEDLING end return LIVING[kind] or script.active_mods["alien-biomes"] and kind:find("^tree%-%a+%-%w+$") end
  local function ghost(kind, x, y)
    return S.create_entity{name = "entity-ghost", inner_name = NAME, position = {x, y}, force = "player",
      tags = kind and {solarpunk_tree = kind}}
  end
  local function blueprint(list)
    local stack = game.create_inventory(1)
    stack.insert("blueprint")
    local entities = {}
    for i, e in ipairs(list) do
      entities[i] = {entity_number = i, name = NAME, position = {e[2], e[3]}, tags = {solarpunk_tree = e[1]},
        variation = prototypes.mod_data["solarpunk-sapling-variations"].data[e[1]]}
    end
    stack[1].set_blueprint_entities(entities, false)
    return stack[1]
  end

  local plan = {{"tree-01", -4.3, 0.7}, {"tree-02", 1.1, 3.9}, {"tree-04", 4.7, -3.2}, {"dry-tree", -1.5, -4.4}}
  local steps = {
    function()
      S, player, seedlings = game.surfaces.nauvis, game.players[1], prototypes.entity[SEEDLING] ~= nil
      S.request_to_generate_chunks({0, 0}, 3)
      S.force_generate_chunk_requests()
      fill("grass-1", -64, -64, 64, 64)
      clear()
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      if not player.character then player.create_character() end
      player.teleport{0, -8}

      -- Kinds: every forest tree, and none that gives anything but wood.
      kinds = prototypes.mod_data["solarpunk-sapling-variations"].data
      local count = 0
      for name, tree in pairs(prototypes.get_entity_filtered{{filter = "type", type = "tree"}}) do
        local forest = tree.order:find("a[nauvis]", 1, true) ~= nil or tree.order:find("b[alien-biomes]", 1, true) ~= nil
        expect((kinds[name] ~= nil) == forest, name, "can be a sapling, want", forest)
        if kinds[name] then
          count = count + 1
          for _, product in pairs(tree.mineable_properties.products) do expect(product.name == "wood", name, "gives", product.name) end
        end
      end
      expect(not seedlings or kinds[SEEDLING] == 1, "the seedling comes first")
      say(count, "kinds of tree can be saplings")

      -- Unlock with Gardening, for the 4 wood a tree gives. With Space Age, Tree seeding adds two tree seeds as another way.
      local force = game.forces.player
      local recipe, tech = force.recipes[seedlings and NAME .. "-from-wood" or NAME], force.technologies["solarpunk-gardening"]
      expect(not recipe.enabled, "saplings wait for", tech.name)
      for _, shortcut in pairs{"solarpunk-tree-copier", "solarpunk-leave-trees-out"} do
        local lock = prototypes.shortcut[shortcut].technology_to_unlock
        expect(lock and lock.name == tech.name, shortcut, "waits for it too")
      end
      tech.researched = true
      expect(recipe.enabled, tech.name, "unlocks saplings")
      expect(recipe.ingredients[1].name == "wood" and recipe.ingredients[1].amount == 4, "price", serpent.line(recipe.ingredients))
      expect(recipe.products[1].name == NAME and recipe.products[1].amount == 1, "makes", serpent.line(recipe.products))
      if seedlings then
        local seeds, seeding = force.recipes[NAME], force.technologies["tree-seeding"]
        local late = not script.active_mods["Krastorio2-spaced-out"] -- that gives tree seeds early
        expect(seeds.enabled == not late, "saplings from seeds wait for Tree seeding")
        seeding.researched = true
        expect(seeds.enabled and seeds.ingredients[1].name == "tree-seed" and seeds.ingredients[1].amount == 2, "price in seeds", serpent.line(seeds.ingredients))
        local wood = force.recipes["tree-seed"].ingredients[1]
        expect(wood.name == "wood" and wood.amount * 2 == 4, "two seeds cost a tree's wood", serpent.line(wood))
        for _, effect in pairs(force.technologies["solarpunk-gardening"].prototype.effects) do
          expect(not late or effect.recipe ~= NAME, "Gardening leaves saplings from seeds to Tree seeding")
        end
        local recycled = prototypes.recipe[NAME .. "-recycling"]
        for _, product in pairs(recycled and recycled.products or {}) do expect(product.name ~= "wood", "recycling a sapling gives seeds, not", product.name) end
        seeding.researched = false -- the wood alone has to do for the blueprints and the rest
      end

      -- Ground, the same as a tree seed's.
      local takes = {["grass-1"] = true, ["dirt-3"] = true, ["sand-1"] = true, ["red-desert-1"] = true,
        ["solarpunk-garden-grass"] = true, ["solarpunk-flower-meadow"] = true, ["solarpunk-cottage-garden"] = true,
        ["solarpunk-flower-garden"] = true, ["solarpunk-flower-carpet"] = true,
        landfill = false, concrete = false, ["stone-path"] = false, ["solarpunk-stone-brick-path"] = false,
        water = false, deepwater = false}
      for tile, wanted in pairs(takes) do
        fill(tile, 20, 20, 30, 30)
        local spot = {25, 25}
        expect(S.can_place_entity{name = NAME, position = spot, force = "player", build_check_type = MANUAL} == wanted,
          tile, "by hand, want", wanted)
        for _, mode in pairs{"normal", "forced"} do
          local made = blueprint{{"tree-04", 0, 0}}.build_blueprint{surface = S, force = "player", position = spot, build_mode = MODE[mode]}
          expect((#made == 1) == wanted, tile, "as a ghost,", mode, "want", wanted)
          for _, g in pairs(made) do g.destroy() end
        end
        if seedlings then
          expect(S.can_place_entity{name = SEEDLING, position = spot, force = "player", build_check_type = MANUAL} == wanted,
            tile, "agrees with the tree seed")
        end
      end
      fill("grass-1", 20, 20, 30, 30)

      -- By hand.
      player.cursor_stack.set_stack{name = NAME, count = 5}
      player.build_from_cursor{position = {3.3, -8.2}}
      local kind, tree = tree_at(3.3, -8.2)
      expect(untagged(kind), "by hand grows", kind)
      expect(tree and tree.force.name == "neutral", "a planted tree is nobody's")
      expect(player.cursor_stack.count == 4, "one sapling used", player.cursor_stack.count)
      ghost("tree-02", -3.3, -8.2)
      player.build_from_cursor{position = {-3.3, -8.2}}
      expect(tree_at(-3.3, -8.2) == "tree-02", "by hand on a ghost keeps its kind", (tree_at(-3.3, -8.2)))
      player.clear_cursor()

      -- By a script; and tags that name no tree of Nauvis.
      S.create_entity{name = NAME, position = {-20, 0}, force = "player", raise_built = true}
      expect(untagged(tree_at(-20, 0)), "by a script grows", (tree_at(-20, 0)))
      for i, tag in ipairs{"no-such-tree", "steel-chest", "yumako-tree", "slipstack"} do
        local g = ghost(tag, -20, i * 4)
        g.revive{raise_revive = true}
        expect(untagged(tree_at(-20, i * 4)), "a tag of", tag, "grows", (tree_at(-20, i * 4)))
      end
      expect(saplings_left() == 0, "no sapling stays", saplings_left())

      -- Blueprints turn and flip, and are copied from ghosts with their kinds.
      clear()
      local bp = blueprint(plan)
      for _, turn in ipairs{{}, {direction = 4}, {direction = 8}, {direction = 12}, {flip_horizontal = true}, {flip_vertical = true}} do
        player.cursor_stack.set_stack(bp)
        turn.position = {0, 0}
        player.build_from_cursor(turn)
        expect(#ghosts() == #plan, "turned", serpent.line(turn), "ghosts", #ghosts())
        for _, g in pairs(ghosts()) do
          expect(g.graphics_variation == kinds[g.tags.solarpunk_tree], "a ghost looks like its", g.tags.solarpunk_tree)
        end
        if turn.flip_vertical then
          local copy = blueprint{}
          copy.create_blueprint{surface = S, force = "player", area = {{-15, -15}, {15, 15}}}
          local seen = {}
          for _, e in pairs(copy.get_blueprint_entities() or {}) do seen[e.tags.solarpunk_tree] = true end
          expect(table_size(seen) == #plan, "a copy of ghosts knows every kind", serpent.line(seen))
        end
        for _, g in pairs(ghosts()) do g.destroy() end
      end
      player.clear_cursor()

      -- Robots.
      local port = S.create_entity{name = "roboport", position = {0, 20}, force = "player"}
      port.energy = port.electric_buffer_size
      port.get_inventory(defines.inventory.roboport_robot).insert{name = "construction-robot", count = 10}
      S.create_entity{name = "passive-provider-chest", position = {-4.5, 20.5}, force = "player"}.insert{name = NAME, count = 10}
      if seedlings then ghost(SEEDLING, 9.5, 5.5) end
      for _, e in ipairs(plan) do ghost(e[1], e[2], e[3]) end
      return 900
    end,
    function()
      expect(#ghosts() == 0, "robots left ghosts", #ghosts())
      for _, e in ipairs(plan) do expect(tree_at(e[2], e[3]) == e[1], "robots planted", (tree_at(e[2], e[3])), "want", e[1]) end
      if seedlings then
        local kind, tree = tree_at(9.5, 5.5)
        expect(kind == SEEDLING and tree.tick_grown > game.tick, "a seedling has growing to do", kind)
      end
      expect(saplings_left() == 0, "no sapling stays after robots", saplings_left())
      if seedlings then
        local other = game.planets.vulcanus.create_surface()
        other.request_to_generate_chunks({0, 0}, 1)
        other.force_generate_chunk_requests()
        local tiles = {}
        for x = -5, 5 do for y = -5, 5 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
        other.set_tiles(tiles, true)
        for _, e in pairs(other.find_entities{{-5, -5}, {5, 5}}) do e.destroy() end
        expect(not other.can_place_entity{name = NAME, position = {0, 0}, force = "player", build_check_type = MANUAL}, "not on Vulcanus")
      end
      return 1
    end,
  }
  return {sapling = steps}
end
