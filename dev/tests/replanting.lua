-- Dead trees: the seed bomb restores them, burnt ones too, and the restoration port replaces them, for seeds with Space Age.
-- Used by control.lua, which passes its helpers.
local STACK = require("numbers").stack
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
  local function tree_at(x, y, name)
    local found = S.find_entities_filtered{position = {x, y}, radius = 0.3, name = name}
    return #found == 1 and found[1] or nil
  end
  local function green(e) return e and e.valid and e.tree_stage_index == 1 and e.tree_gray_stage_index == 0 end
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
      expect(not recipe.enabled, "the bomb waits for saplings")
      local technology = game.forces.player.technologies[BOMB]
      expect(technology.prerequisites[seeds and not script.active_mods["Krastorio2-spaced-out"] and "tree-seeding" or "solarpunk-gardening"], "and for what makes those")
      technology.researched = true -- how it opens is tested in steps
      expect(recipe.enabled, "the bomb is unlocked")
      tree("tree-09", 1, 1, 4, 5)
      tree("tree-01", -2, 0, 2, 3)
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
      expect(green(tree_at(1, 1, "tree-09")), "leaves are back")
      expect(green(tree_at(-2, 0, "tree-01")), "and on a tree just starting to wither")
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

  -- A burnt tree reads like one that grew thin, but leaves given back to it are black (seen in the game). So the
  -- bomb has to plant another in its place. The colour itself can't be read: these tests check for the new tree.
  local FIRE, KINDS = "fire-flame-on-tree", {"tree-01", "tree-02", "tree-04", "tree-05", "tree-08", "tree-09"}
  local function fires_on(e, radius) return S.find_entities_filtered{position = e.position, radius = radius, type = "fire"} end
  local function look(e) return {name = e.name, x = e.position.x, y = e.position.y, colour = e.tree_color_index, shape = e.graphics_variation} end
  local function same_look(e, old) return e.tree_color_index == old.colour and e.graphics_variation == old.shape and e.force.name == "neutral" end
  local burnt = {
    function()
      S = game.surfaces[1]
      clear(64)
      D.burnt, D.heard = {}, {destroyed = 0, built = 0}
      for i = 1, 12 do -- round the point where the bomb falls, each put out when it has lost 1, 2 or all of its leaves
        local angle = i * math.pi / 6
        local e = tree(KINDS[i % #KINDS + 1], 3.6 * math.cos(angle), 3.6 * math.sin(angle), 1, 0)
        D.burnt[i] = {tree = e, look = look(e), stop = 2 + i % 3}
      end
      D.burnt[13] = {tree = tree("tree-02", 12, 0, 1, 0), stop = 4}
      D.tries = 0
      return 1
    end,
    function()
      -- When a tree catches fire is chance.
      local left = 0
      D.tries = D.tries + 1
      for _, one in pairs(D.burnt) do
        if one.tree.valid and one.tree.tree_stage_index >= one.stop then
          for _, fire in pairs(fires_on(one.tree, 0.8)) do fire.destroy() end
        elseif one.tree.valid then
          left = left + 1
          if not fires_on(one.tree, 0.1)[1] then S.create_entity{name = FIRE, position = one.tree.position} end
        end
      end
      return 5, left > 0 and D.tries < 3000
    end,
    function()
      for _, fire in pairs(S.find_entities_filtered{type = "fire"}) do fire.destroy() end
      local thin, coloured = 0, 0
      for _, one in pairs(D.burnt) do
        if one.tree.valid and one.tree.tree_stage_index > 1 then thin = thin + 1 end
        if one.tree.valid and one.tree.tree_gray_stage_index == 0 then coloured = coloured + 1 end
      end
      expect(thin == 13 and coloured == 13, "fire took leaves and no colour", thin, coloured)
      D.greyed = tree("tree-01", 0, 0, 1, 4)
      D.healthy = tree("tree-04", 1.5, 0, 1, 0)
      -- What other mods hear. One of them fells the next burnt tree when it hears of the first.
      D.dead = 0
      script.on_event(defines.events.script_raised_destroy, function(event)
        D.heard.destroyed = D.heard.destroyed + 1
        for i = 1, D.felled and 0 or 12 do
          local one = D.burnt[i]
          if one.tree.valid and one.tree ~= event.entity then D.felled = one; one.tree.destroy() break end
        end
        if event.entity.tree_stage_index == 4 then D.dead = D.dead + 1 end
      end)
      script.on_event(defines.events.script_raised_built, function(event)
        if event.entity.type ~= "tree" and event.entity.type ~= "plant" then return end -- the bomb itself
        D.heard.built = D.heard.built + 1
        if not green(event.entity) then D.heard.unfinished = true end
      end)
      throw(0, 0)
      return 60
    end,
    function()
      expect(D.felled and D.heard.destroyed == 11 and D.heard.built == 11, "other mods hear of each tree", D.heard.destroyed, D.heard.built)
      expect(not D.heard.unfinished, "and see the new one as it will be")
      local fresh, twins = 0, 0
      for i = 1, 12 do
        local one = D.burnt[i]
        local new = one ~= D.felled and tree_at(one.look.x, one.look.y, one.look.name)
        if new and green(new) and not one.tree.valid then fresh = fresh + 1 end
        if new and same_look(new, one.look) then twins = twins + 1 end
      end
      expect(fresh == 11, "a fresh tree of the same kind for each burnt one", fresh)
      expect(twins == 11, "that looks the same", twins)
      expect(D.greyed.valid and green(D.greyed), "a tree that only lost colour stays, and is green")
      expect(D.healthy.valid and green(D.healthy), "a healthy tree stays")
      expect(D.burnt[13].tree.valid and D.burnt[13].tree.tree_stage_index == 4, "a burnt tree out of reach stays burnt")
      local all = S.count_entities_filtered{position = {0, 0}, radius = 7, type = TREES} - 13
      expect(D.dead >= 3 and all >= 5 - D.dead and all <= 10 - D.dead, "burnt trees with no leaves left count, others don't", D.dead, all)
      -- Trees on fire wait for the next bomb. An acid puddle is no fire, though the game has it as one.
      D.burning = tree("tree-05", 39, 0, 3, 0)
      S.create_entity{name = FIRE, position = D.burning.position}
      D.acid = tree("tree-02", 42, 0, 3, 0)
      S.create_entity{name = "acid-splash-fire-worm-small", position = D.acid.position}
      D.marked = tree("tree-02", 40, 2, 3, 0)
      D.marked.order_deconstruction("player")
      if seeds then
        D.tower = put("agricultural-tower", 44.5, 6.5)
        D.half = tree("tree-plant", 41, 3, 3, 0)
        D.half.tick_grown = game.tick + 9000
        D.half_look, D.half_grown = look(D.half), D.half.tick_grown
      end
      throw(40, 0)
      return 60
    end,
    function()
      script.on_event({defines.events.script_raised_destroy, defines.events.script_raised_built}, nil)
      expect(D.burning.valid and D.burning.tree_stage_index >= 3, "a burning tree is left")
      expect(not D.acid.valid and green(tree_at(42, 0, "tree-02")), "one in acid is not")
      expect(D.marked.valid and D.marked.tree_stage_index == 3, "a tree marked for removal is left")
      if seeds then
        local new = tree_at(41, 3, "tree-plant")
        expect(not D.half.valid and green(new) and same_look(new, D.half_look), "a planted tree is replaced too")
        expect(new and new.tick_grown == D.half_grown, "no younger and no older", new and new.tick_grown, D.half_grown)
        local owned = false
        for _, plant in pairs(D.tower.owned_plants) do owned = owned or plant == new end
        expect(owned, "and is still the agricultural tower's")
      end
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
      D.port.get_output_inventory().insert{name = "wood", count = 30} -- inserters bring seeds only while less than 20 lie there
      return 120
    end,
    function()
      if not seeds then return 1 end
      local label = D.port.custom_status and D.port.custom_status.label[1]
      expect(label == "solarpunk.port-full-of-wood", "wood that keeps the seeds out is named", label)
      D.port.get_output_inventory().clear()
      return 120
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
      D.port.get_output_inventory().insert{name = "wood", count = STACK - 1 - wood()}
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
  return {["dead-trees-bomb"] = bomb, ["dead-trees-burnt"] = burnt, ["dead-trees-port"] = port}
end
