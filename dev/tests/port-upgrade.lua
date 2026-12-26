-- Robots upgrade a restoration port to another quality while it holds things only the script knows of: the seeds set aside
-- for the next round of trees, the flights left from a bag of fertilizer, and the bag the script lends each craft.
return function(say, expect)
  local PORT, BAG, SEED = "solarpunk-restoration-port", require("numbers").bag, "tree-seed"
  local BARE = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3",
    "dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
  local S, seeds, bags = nil, {}, {}

  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return S.create_entity(spec) or error("can't place " .. name)
  end
  local function fill(cx, half, name)
    local tiles = {}
    for x = -half, half - 1 do for y = -half, half - 1 do tiles[#tiles + 1] = {name = name, position = {cx + x, y}} end end
    S.set_tiles(tiles)
  end
  local function build(d, x, half)
    S.request_to_generate_chunks({x, 0}, 3)
    S.force_generate_chunk_requests()
    for _, e in pairs(S.find_entities({{x - 80, -80}, {x + 80, 80}})) do if e.type ~= "character" then e.destroy() end end
    fill(x, 70, "grass-1")
    if half then fill(x, half, "sand-1") end
    put("electric-energy-interface", x, -8); put("substation", x + 3, -5)
    put("infinity-pipe", x - 2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
    d.x, d.port = x, put(PORT, x, 0)
  end
  local function slot(d) return d.port.get_inventory(defines.inventory.crafter_input) end
  local function robots(d)
    put("roboport", d.x - 12, 4).insert{name = "construction-robot", count = 5}
    put("substation", d.x - 8, -1)
    d.store = put("storage-chest", d.x - 8.5, 4.5)
    d.store.insert{name = PORT, count = 1, quality = "legendary"}
  end
  local function order(d) expect(d.port.order_upgrade{target = {name = PORT, quality = "legendary"}, force = "player"}, "can be marked") end
  local function upgraded(d)
    local new = S.find_entity({name = PORT, quality = "legendary"}, {d.x, 0})
    if new then d.port = new end
    return new
  end
  -- What lies anywhere: in chests, ports, robots and on the ground.
  local function all_of(d, item)
    local count = d.store.get_item_count(item) + d.port.get_item_count(item)
    for _, bot in pairs(S.find_entities_filtered{area = {{d.x - 40, -40}, {d.x + 40, 40}}, type = "construction-robot"}) do
      count = count + bot.get_item_count(item)
    end
    for _, e in pairs(S.find_entities_filtered{area = {{d.x - 40, -40}, {d.x + 40, 40}}, type = "item-entity"}) do
      if e.stack.name == item then count = count + e.stack.count end
    end
    return count
  end
  local function used() return game.forces.player.get_item_production_statistics(S).get_output_count(BAG) end

  local tests = {}
  if not (script.active_mods["quality"] and script.active_mods["space-age"]) then return tests end

  tests["port-upgrade-seeds"] =
  {
    function()
      S = game.surfaces[1]
      game.forces.player.technologies["tree-seeding"].researched = true
      build(seeds, 0)
      seeds.port.insert{name = SEED, count = 1}
      for i = 0, 5 do put("dead-tree-desert", 8 + i % 3 * 2.5, 8 + math.floor(i / 3) * 2.5, {force = "neutral"}) end
      seeds.waited = 0
      return 60
    end,
    function()
      seeds.waited = seeds.waited + 1
      if seeds.port.get_recipe().name == "solarpunk-replanting-flight" then
        slot(seeds).insert{name = SEED, count = 30}
        seeds.put = slot(seeds).get_item_count(SEED) + (seeds.port.is_crafting() and 1 or 0)
        return 1
      end
      return 60, seeds.waited < 900
    end,
    function() -- every tree
      seeds.waited = seeds.waited + 1
      return 60, S.count_entities_filtered{area = {{0, 0}, {30, 30}}, name = "dead-tree-desert"} > 0 and seeds.waited < 1800
    end,
    function()
      fill(0, 6, "sand-1")
      return 1
    end,
    function()
      seeds.waited = seeds.waited + 1
      return 60, seeds.port.get_recipe().name ~= "solarpunk-restoration-flight" and seeds.waited < 2700
    end,
    function()
      expect(seeds.port.get_recipe().name == "solarpunk-restoration-flight", "back to bare ground")
      local planted = S.count_entities_filtered{area = {{7, 7}, {15, 12}}, name = "tree-plant"}
      seeds.left = seeds.put - planted
      expect(planted == 6 and seeds.left > 5, "seeds set aside", seeds.put, planted)
      robots(seeds)
      order(seeds)
      return 1
    end,
    function()
      seeds.waited = seeds.waited + 1
      return 60, not upgraded(seeds) and seeds.waited < 3000
    end,
    function()
      expect(seeds.port.quality.name == "legendary", "upgraded")
      return 300
    end,
    function()
      seeds.port.order_deconstruction("player")
      return 1200
    end,
    function()
      seeds.waited = seeds.waited + 1
      return 60, seeds.port.valid and seeds.waited < 3600
    end,
    function() return 600 end,
    function()
      expect(not seeds.port.valid, "mined")
      local found = seeds.store.get_item_count(SEED)
      expect(found == seeds.left, "every seed comes back from the new port", found, "want", seeds.left)
    end,
  }

  -- In the middle of a round of trees, with drones out: their seeds and wood come home to the new port.
  tests["port-upgrade-trees"] =
  {
    function()
      S = game.surfaces[1]
      game.forces.player.technologies["tree-seeding"].researched = true
      build(seeds, 0)
      for i = 0, 23 do put("dead-tree-desert", 8 + i % 6 * 2.5, 8 + math.floor(i / 6) * 2.5, {force = "neutral"}) end
      robots(seeds)
      seeds.waited = 0
      return 60
    end,
    function()
      seeds.waited = seeds.waited + 1
      return 60, seeds.port.get_recipe().name ~= "solarpunk-replanting-flight" and seeds.waited < 900
    end,
    function()
      slot(seeds).insert{name = SEED, count = 40}
      seeds.put = slot(seeds).get_item_count(SEED) + (seeds.port.is_crafting() and 1 or 0)
      return 1
    end,
    function() -- the first drone is at work and the next flight in the making
      return 1, not (S.count_entities_filtered{area = {{7, 7}, {30, 30}}, name = "tree-plant"} >= 2 and seeds.port.is_crafting())
    end,
    function()
      order(seeds)
      return 1
    end,
    function()
      if upgraded(seeds) then return 1 end
      seeds.crafting = seeds.port.is_crafting()
      return 1, true
    end,
    function()
      say("upgraded in the middle of a craft:", seeds.crafting, "and the new one goes on with it:", seeds.port.is_crafting())
      return 1
    end,
    function()
      seeds.waited = seeds.waited + 1
      return 60, S.count_entities_filtered{area = {{0, 0}, {30, 30}}, name = "dead-tree-desert"} > 0 and seeds.waited < 2700
    end,
    function() return 1200 end,
    function()
      seeds.port.order_deconstruction("player")
      return 1200
    end,
    function()
      seeds.waited = seeds.waited + 1
      return 60, seeds.port.valid and seeds.waited < 3600
    end,
    function() return 600 end,
    function()
      local planted = S.count_entities_filtered{area = {{7, 7}, {30, 30}}, name = "tree-plant"}
      expect(not seeds.port.valid and planted == 24, "mined, with every tree replaced", planted)
      local left, wood = seeds.store.get_item_count(SEED), seeds.store.get_item_count("wood")
      expect(left == seeds.put - planted, "no seed is made or lost", left, "want", seeds.put - planted)
      expect(wood == 2 * planted, "nor wood", wood, "want", 2 * planted)
    end,
  }

  tests["port-upgrade-bags"] =
  {
    function()
      S = game.surfaces[1]
      build(bags, 0, 30)
      robots(bags)
      bags.port.insert{name = BAG, count = 10}
      bags.round = 0
      return 1
    end,
    function() return 1, used() < 1 end, -- the first flight has opened a bag: four more to come from it
    function()
      order(bags)
      bags.flights = 0
      return 1
    end,
    function() return 1, not upgraded(bags) end,
    function() -- with whatever flight was paid for before it
      bags.finished = bags.port.products_finished
      return 1, bags.port.products_finished < 3
    end,
    function()
      say("bags used after three more flights", used())
      expect(used() == 1, "a bag still lasts five flights", used())
      return 1
    end,
    function()
      return 1, bags.port.is_crafting() and bags.port.crafting_progress > 0.5
    end,
    function()
      local craft = bags.port.is_crafting() and 1 or 0
      local found = all_of(bags, BAG)
      expect(found == 10 - used(), "no bag is made or lost", found, "want", 10 - used(), "crafting", craft)
    end,
  }
  return tests
end
