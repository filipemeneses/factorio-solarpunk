-- Dead trees: the seed bomb restores them, and the restoration port replaces them, for seeds with Space Age.
-- Used by control.lua, which passes its helpers.
return function(say, expect)
  local PORT, BOMB, SEED = "solarpunk-restoration-port", "solarpunk-seed-bomb", "tree-seed"
  local TREES = {"tree", "plant"}
  local S, D = nil, {}
  local seeds = script.active_mods["space-age"] ~= nil

  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return S.create_entity(spec) or error("can't place " .. name)
  end
  local function tree(name, x, y, stage, gray)
    local e = put(name, x, y, {force = "neutral"})
    if stage then e.tree_stage_index, e.tree_gray_stage_index = stage, gray end
    return e
  end
  local function clear(half)
    S.request_to_generate_chunks({0, 0}, 4)
    S.force_generate_chunk_requests()
    for _, e in pairs(S.find_entities({{-half, -half}, {half, half}})) do if e.type ~= "character" then e.destroy() end end
    local tiles = {}
    for x = -half, half - 1 do for y = -half, half - 1 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
    S.set_tiles(tiles)
    S.clear_pollution()
  end
  local function throw(x, y) put(BOMB, x, y - 8, {target = {x, y}, speed = 0.4}) end
  local function wood() return D.port.get_output_inventory().get_item_count("wood") end
  local function held() return D.port.get_inventory(defines.inventory.crafter_input).get_item_count(SEED) end
  local function dead(area)
    local count = 0
    for _, e in pairs(S.find_entities_filtered{area = area, type = TREES}) do
      if e.name:find("^d[re][ya]") or (e.tree_stage_index - 1) * 4 + e.tree_gray_stage_index >= 11 then count = count + 1 end
    end
    return count
  end
  -- 24 dead trees, 6 to a spot: more than a drone carries.
  local function grove(x0, y0)
    for i = 0, 23 do
      if i % 2 == 0 then tree("dead-tree-desert", x0 + i % 6 * 1.7, y0 + math.floor(i / 6) * 1.8)
      else tree("tree-02", x0 + i % 6 * 1.7, y0 + math.floor(i / 6) * 1.8, 3, 8) end
    end
  end

  local bomb = {
    function()
      S = game.surfaces[1]
      clear(64)
      local recipe = game.forces.player.recipes[BOMB]
      if seeds then
        expect(not recipe.enabled, "the bomb waits for seeds")
        game.forces.player.technologies["tree-seeding"].researched = true
      else
        expect(not recipe.enabled, "the bomb waits for Gardening")
        game.forces.player.technologies["solarpunk-gardening"].researched = true
      end
      expect(recipe.enabled, "the bomb is unlocked")
      D.withered = tree("tree-09", 1, 1, 4, 5)
      D.fading = tree("tree-01", -2, 0, 2, 3)
      D.marked = tree("tree-01", 2, -2, 4, 5)
      D.marked.order_deconstruction("player")
      D.far = tree("tree-01", 9, 0, 4, 5)
      D.dry = tree("dry-tree", -1, 3)
      throw(0, 0)
      for i = 0, 11 do tree("tree-02", 38 + i % 4 * 1.6, -1.5 + math.floor(i / 4) * 1.6, 3, 9) end
      throw(40.5, 0)
      return 180
    end,
    function()
      expect(D.withered.valid and D.withered.tree_stage_index == 1 and D.withered.tree_gray_stage_index == 0, "leaves are back")
      expect(D.fading.tree_stage_index == 1 and D.fading.tree_gray_stage_index == 0, "and on a tree just starting to wither")
      expect(D.marked.valid and D.marked.tree_stage_index == 4, "a tree marked for removal is left")
      expect(D.far.tree_stage_index == 4, "and one out of reach")
      expect(not D.dry.valid, "a dead trunk is replaced")
      expect(S.count_entities_filtered{position = {-1, 3}, radius = 0.3, type = "tree"} == 1, "by a living tree in its place")
      local all = S.count_entities_filtered{position = {0, 0}, radius = 7, type = TREES}
      expect(all >= 7 and all <= 12, "5 to 10 trees restored or planted, with two not counted", all)
      local full = S.count_entities_filtered{position = {40.5, 0}, radius = 8, type = TREES}
      expect(full == 12 and dead({{32, -8}, {48, 8}}) == 0, "a grove with many dead trees gets no extra ones", full)
      return 1
    end,
  }

  local AREA = {{-60, -60}, {60, 60}}
  local port = {
    function()
      S = game.surfaces[1]
      clear(96)
      S.freeze_daytime = true
      put("electric-energy-interface", 0, -12); put("substation", 4, -6)
      put("infinity-pipe", -2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
      D.port = put(PORT, 0, 0)
      grove(10, 10)
      D.living = tree("tree-01", 20, -20)
      D.marked = tree("tree-01", 15, -20, 4, 5)
      D.marked.order_deconstruction("player")
      expect(dead(AREA) == 25, "the grove is dead", dead(AREA))
      return seeds and 6000 or 3
    end,
    function()
      if not seeds then return 1 end
      expect(dead(AREA) == 25 and D.port.disabled_by_script, "it rests while seeds aren't researched", dead(AREA))
      game.forces.player.technologies["tree-seeding"].researched = true
      return 36000 -- a resting port looks at a spot a second
    end,
    function()
      if not seeds then return 1 end
      expect(dead(AREA) == 25, "no seeds, no felling")
      expect(D.port.get_recipe().name == "solarpunk-replanting-flight" and D.port.recipe_locked, "it asks for seeds")
      expect(D.port.status == defines.entity_status.item_ingredient_shortage, "and says so", D.port.status)
      expect(D.port.custom_status and D.port.custom_status.label[1] == "solarpunk.port-out-of-seeds", "in our words")
      -- Bare ground still gets done.
      S.set_tiles{{name = "sand-1", position = {-20, -20}}, {name = "sand-1", position = {-19, -20}}}
      return 45000
    end,
    function()
      if not seeds then return 1 end
      expect(S.get_tile(-20, -20).name:find("^grass"), "bare ground is restored while seeds are missing", S.get_tile(-20, -20).name)
      expect(dead(AREA) == 25, "still none felled")
      -- Seeds by inserter, wood out to a chest.
      D.chest = put("wooden-chest", -0.5, 3.5); D.chest.insert{name = SEED, count = 24}
      put("inserter", -0.5, 2.5, {direction = defines.direction.south})
      D.out = put("wooden-chest", 0.5, 3.5)
      D.taker = put("inserter", 0.5, 2.5, {direction = defines.direction.north})
      return 1
    end,
    function()
      D.waited = (D.waited or 0) + 1
      return 60, dead(AREA) > 1 and D.waited < 1200
    end,
    function()
      expect(dead(AREA) == 1 and D.marked.valid, "only the tree marked for removal is still dead", dead(AREA))
      expect(D.living.valid, "living trees stay")
      expect(S.count_entities_filtered{area = {{8, 8}, {22, 18}}, type = TREES} == 24, "a new tree for each old one")
      say("24 trees took", D.waited, "s and", D.port.products_finished, "crafts")
      return 4500
    end,
    function()
      expect(D.port.disabled_by_script, "it rests again")
      if not seeds then
        expect(#D.port.get_output_inventory() == 0, "no wood without Space Age")
        return 1
      end
      expect(S.count_entities_filtered{area = {{8, 8}, {22, 18}}, name = "tree-plant"} == 24, "seedlings")
      local wood_total = wood() + D.out.get_item_count("wood") + D.taker.held_stack.count
      expect(wood_total == 12 * 2 + 12 * 4, "all the old wood", wood_total)
      expect(D.chest.get_item_count(SEED) + held() == 0, "one seed a tree", D.chest.get_item_count(SEED), held())
      -- A full port stops felling, then goes on when emptied.
      D.taker.destroy()
      D.port.get_output_inventory().insert{name = "wood", count = 99 - wood()}
      S.set_tiles{{name = "sand-1", position = {-20, 20}}}
      grove(10, 10 - 40)
      D.before = dead(AREA)
      D.chest.insert{name = SEED, count = 40}
      return 60000
    end,
    function()
      if not seeds then return 1 end
      expect(dead(AREA) == D.before, "no felling without room for the wood", dead(AREA), D.before)
      expect(D.port.custom_status and D.port.custom_status.label[1] == "solarpunk.port-full-of-wood", "and says so")
      expect(S.get_tile(-20, 20).name:find("^grass"), "bare ground is restored while it is full", S.get_tile(-20, 20).name)
      D.port.get_output_inventory().clear()
      D.waited = 0
      return 1
    end,
    function()
      if not seeds then return 1 end
      D.waited = D.waited + 1
      if D.waited % 20 == 0 then D.port.get_output_inventory().clear() end
      return 60, dead(AREA) > 1 and D.waited < 1200
    end,
    function()
      if not seeds then return 1 end
      expect(dead(AREA) == 1, "felling goes on", dead(AREA))
      return 4500
    end,
    function()
      if not seeds then return 1 end
      -- Bare ground again: the seeds inside are kept, and come out when it is mined.
      D.port.get_output_inventory().insert{name = "wood", count = 7}
      D.wood = wood()
      S.set_tiles{{name = "sand-1", position = {-3, -8}}, {name = "sand-1", position = {-2, -8}}}
      return 1
    end,
    function()
      if not seeds then return 1 end
      D.tries = (D.tries or 0) + 1
      return 60, D.port.get_recipe().name ~= "solarpunk-restoration-flight" and D.tries < 1200
    end,
    function()
      if not seeds then return 1 end
      expect(D.port.get_recipe().name == "solarpunk-restoration-flight", "back to bare ground")
      expect(wood() == D.wood, "the wood stays inside", wood(), D.wood)
      -- Robots mine it: a script can't mine as a player does.
      put("roboport", -12, 4).insert{name = "construction-robot", count = 5}
      D.store = put("storage-chest", -8.5, 4.5)
      put("substation", -8, 0)
      for _, e in pairs(S.find_entities_filtered{type = "inserter"}) do
        if e.held_stack.valid_for_read then D.chest.insert(e.held_stack) end
        e.destroy()
      end
      D.port.order_deconstruction("player"); D.port.cancel_deconstruction("player")
      return 30
    end,
    function()
      if not seeds then return 1 end
      D.port.order_deconstruction("player")
      D.tries = 0
      return 1
    end,
    function()
      if not seeds then return 1 end
      D.tries = D.tries + 1
      if not D.port.valid then return 600 end
      return 60, D.tries < 300
    end,
    function()
      if not seeds then return 1 end
      expect(not D.port.valid, "mined")
      local total = D.chest.get_item_count(SEED) + D.store.get_item_count(SEED)
      expect(total == 40 - 24, "every seed comes back", total)
      expect(D.store.get_item_count("wood") >= D.wood, "and the wood", D.store.get_item_count("wood"))
      return 60
    end,
  }
  return {["dead-trees-bomb"] = bomb, ["dead-trees-port"] = port}
end
