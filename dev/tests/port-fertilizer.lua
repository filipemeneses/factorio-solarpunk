-- Fertilizer in the restoration port: what it does, how much is used, and that none is lost or made.
-- Used by control.lua, which passes its helpers.
return function(say, expect)
  local TOLD = require("numbers").told
  local PORT, BAG, SEED = "solarpunk-restoration-port", "solarpunk-fertilizer", "tree-seed"
  local DESERT = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"}
  local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
  local SPACE_AGE = script.active_mods["space-age"] ~= nil
  local HALF = 15 -- of the bare patch round each port
  local S, P = nil, {}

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
  local function water(x) return put("infinity-pipe", x - 2.5, -0.5) end
  local function flow(pipe, on) pipe.set_infinity_pipe_filter(on and {name = "water", percentage = 1} or nil) end
  -- A port in grassland, on a patch of its own.
  local function build(key, x, ground, more)
    S.request_to_generate_chunks({x, 0}, 3)
    S.force_generate_chunk_requests()
    for _, e in pairs(S.find_entities({{x - 80, -80}, {x + 80, 80}})) do if e.type ~= "character" then e.destroy() end end
    fill(x, 70, "grass-1")
    if ground then fill(x, HALF, ground) end
    local d = {x = x, more = more or {}}
    if not d.more.dark then put("electric-energy-interface", x, -8); put("substation", x + 3, -5) end
    d.port = put(PORT, x, 0)
    d.pipe = water(x)
    flow(d.pipe, not d.more.dry)
    if d.more.bags then d.port.insert{name = BAG, count = d.more.bags} end
    d.before, d.odd = d.more.bags or 0, 0
    P[key] = d
  end
  local function slot(d) return d.port.get_inventory(defines.inventory.crafter_input) end
  local function bags(d) return slot(d).get_item_count(BAG) end
  local function count(d, names) return S.count_tiles_filtered{area = {{d.x - 30, -30}, {d.x + 30, 30}}, name = names} end
  -- Not the seedlings, as a port at work on bare ground plants a few of its own.
  local function dead_trees(d) return S.count_entities_filtered{area = {{d.x, 0}, {d.x + 30, 30}}, name = "dead-tree-desert"} end
  local function label(d) local s = d.port.custom_status return s and s.label[1] end
  -- Every tick: the slot only ever goes down, but for the lent bag, which may show for a moment.
  -- (At the very start the port takes a bag of its own, which the script puts back within 10 ticks.)
  local function watch(d)
    local now = bags(d)
    if game.tick - d.start < 30 then d.before = now end
    if now ~= d.before then d.changes = (d.changes or 0) + 1 end
    if now > d.before then d.odd = d.odd + 1 elseif not d.port.is_crafting() and now < d.before - 1 then d.odd = d.odd + 100 end
    if now <= d.before then d.before = now end
    if d.port.products_finished ~= d.finished then
      if d.finished and d.finished > 0 and not d.port.disabled_by_script then
        d.gap = math.max(d.gap or 0, game.tick - d.at)
      end
      d.finished, d.at = d.port.products_finished, game.tick
    end
    if d.port.disabled_by_script and not d.rested and d.finished > 5 then d.rested, d.flights = game.tick - d.start, d.finished end
  end

  local steps = {
    function()
      S = game.surfaces[1]
      S.freeze_daytime = true
      build("fed", 0, "sand-1", {bags = 30})
      build("plain", 200, "sand-1")
      build("dry", 400, "sand-1", {bags = 3, dry = true})
      build("soil", 600, "dirt-4", {bags = 9})
      build("dark", 800, "sand-1", {dark = true})
      build("belt", 1000, "sand-1")
      build("mined", 1200, "sand-1", {bags = 10})
      local x = P.belt.x
      P.belt.chest = put("wooden-chest", x + 0.5, 3.5)
      P.belt.chest.insert{name = BAG, count = 60}
      put("inserter", x + 0.5, 2.5, {direction = defines.direction.south})
      for _, d in pairs(P) do d.start = game.tick end
      return 1
    end,
    function()
      for _, key in pairs{"fed", "plain", "soil", "dark"} do watch(P[key]) end
      P.n = (P.n or 0) + 1
      if P.n == 1200 then
        expect(label(P.fed) == "solarpunk.port-restoring-fertilized" .. TOLD, "the port says it works with fertilizer", label(P.fed))
        expect(label(P.plain) == "solarpunk.port-restoring", "a port without doesn't", label(P.plain))
        expect(label(P.soil) == "solarpunk.port-restoring", "nor does one on soil", label(P.soil))
        expect(label(P.dry) == "solarpunk.port-out-of-water", "out of water", label(P.dry))
        expect(bags(P.dry) == 3 and P.dry.port.products_finished == 0, "a dry port keeps its bags", bags(P.dry))
        flow(P.dry.pipe, true)
        expect(P.dark.port.products_finished == 0 and (P.dark.changes or 0) == 0, "a port without power shows no lent bag", P.dark.changes)
        local held = bags(P.belt)
        expect(held > 5 and held < 60, "an inserter fills the slot, up to a limit", held)
        -- Mined in the middle of a craft, as robots and players do it.
        local d = P.mined
        expect(d.port.is_crafting(), "mined while it crafts")
        local left, inventory = bags(d), game.create_inventory(20)
        d.port.mine{inventory = inventory, force = true}
        expect(inventory.get_item_count(BAG) == left and left < 10, "mining gives back the bags in the slot", inventory.get_item_count(BAG), left)
      elseif P.n == 1400 then
        expect(P.dry.port.products_finished > 0 and label(P.dry) ~= "solarpunk.port-out-of-water", "and goes on with water", label(P.dry))
      end
      return 1, not (P.fed.rested and P.plain.rested and P.soil.rested) and P.n < 50000
    end,
    function()
      local fed, plain, soil = P.fed, P.plain, P.soil
      say("fed:", fed.flights, "flights,", fed.rested / 60, "s,", 30 - bags(fed), "bags; plain:", plain.flights, "flights,", plain.rested / 60, "s")
      for key, d in pairs{fed = fed, plain = plain, soil = soil} do
        expect(count(d, DESERT) + count(d, SOIL) == 0, key .. " land is all grass", count(d, DESERT), count(d, SOIL))
        expect(d.gap and d.gap <= 181, key .. " crafts come one after another", d.gap)
        expect(d.odd == 0, key .. " slot count stays still", d.odd)
      end
      expect(fed.flights < plain.flights * 0.65, "about half the flights with fertilizer")
      local used = 30 - bags(fed)
      expect(used >= fed.flights / 8 and used <= math.ceil(fed.flights / 5), "a bag for five flights to sand", used, fed.flights)
      expect(bags(plain) == 0, "none left behind in a port that had none", bags(plain))
      expect(bags(soil) == 9, "soil takes none", bags(soil))
      expect(label(fed) == "solarpunk.land-restored", "restored", label(fed))
      return 60
    end,
    function()
      P.kept = bags(P.fed)
      return 1200
    end,
    function()
      expect(bags(P.fed) == P.kept, "a resting port keeps its bags")
      local used = game.forces.player.get_item_production_statistics(S).get_output_count(BAG)
      local made = game.forces.player.get_item_production_statistics(S).get_input_count(BAG)
      say("statistics:", used, "used,", made, "made")
      expect(made == 0 and used >= 30 - P.kept and used < 60, "only real bags are counted", used, made)
      if not SPACE_AGE then return 1 end
      -- Dead trees, then sand: the port changes recipe and back.
      game.forces.player.technologies["tree-seeding"].researched = true
      local d = P.soil
      for i = 0, 11 do put("dead-tree-desert", d.x + 8 + i % 4 * 2.5, 8 + math.floor(i / 4) * 2.5, {force = "neutral"}) end
      d.waited = 0
      return 60
    end,
    function()
      if not SPACE_AGE then return 1 end
      local d = P.soil
      d.waited = d.waited + 1
      if d.port.get_recipe().name == "solarpunk-replanting-flight" and not d.seeded then
        d.seeded = true
        expect(bags(d) == 9, "the bags stay when the recipe changes", bags(d))
        d.port.insert{name = SEED, count = 20}
      end
      return 60, dead_trees(d) > 0 and d.waited < 700
    end,
    function()
      if not SPACE_AGE then return 1 end
      local d = P.soil
      local seedlings = S.count_entities_filtered{area = {{d.x, 0}, {d.x + 30, 30}}, name = "tree-plant"}
      expect(dead_trees(d) == 0 and seedlings >= 12, "every dead tree is replaced", dead_trees(d), seedlings)
      expect(bags(d) == 9, "trees take no fertilizer", bags(d))
      fill(d.x, 4, "sand-1")
      d.waited = 0
      return 60
    end,
    function()
      if not SPACE_AGE then return 1 end
      local d = P.soil
      d.waited = d.waited + 1
      return 60, count(d, DESERT) + count(d, SOIL) > 0 and d.waited < 700
    end,
    function()
      if not SPACE_AGE then return 1 end
      local d = P.soil
      expect(count(d, DESERT) + count(d, SOIL) == 0, "sand after trees is restored too")
      expect(bags(d) == 8, "with one bag", bags(d))
      -- Taken up by robots, or left after all: nothing is lost.
      d.port.order_deconstruction("player")
      d.port.cancel_deconstruction("player")
      return 300
    end,
    function()
      if not SPACE_AGE then return 1 end
      local d = P.soil
      expect(bags(d) == 8, "a cancelled order changes nothing", bags(d))
      put("roboport", d.x - 12, 4).insert{name = "construction-robot", count = 5}
      put("substation", d.x - 8, -1)
      d.store = put("storage-chest", d.x - 8.5, 4.5)
      d.port.order_deconstruction("player")
      d.waited = 0
      return 60
    end,
    function()
      if not SPACE_AGE then return 1 end
      P.soil.waited = P.soil.waited + 1
      return 60, (P.soil.port.valid or P.soil.waited < 30) and P.soil.waited < 300
    end,
    function()
      if not SPACE_AGE then return 1 end
      local d = P.soil
      expect(not d.port.valid, "robots mine the port")
      expect(d.store.get_item_count(BAG) == 8, "robots bring the bags back", d.store.get_item_count(BAG))
      expect(d.store.get_item_count(SEED) == 20 - 12, "and the seeds", d.store.get_item_count(SEED))
      return 1
    end,
  }

  -- A whole area of desert, with and without: the numbers in DESIGN.md.
  local full = {
    function()
      S = game.surfaces[1]
      HALF = 70
      build("fed", 0, "sand-1", {bags = 100})
      build("plain", 300, "sand-1")
      P.fed.start, P.plain.start = game.tick, game.tick
      return 60
    end,
    function()
      for _, d in pairs(P) do
        if d.port.disabled_by_script and not d.rested then d.rested = game.tick - d.start end
      end
      return 60, not (P.fed.rested and P.plain.rested)
    end,
    function()
      local fed, plain = P.fed, P.plain
      for key, d in pairs(P) do
        say(key .. ":", math.floor(d.rested / 360) / 10, "min,", d.port.products_finished, "flights,", (d.more.bags or 0) - bags(d), "bags")
        expect(count(d, DESERT) + count(d, SOIL) == 0, key .. " land is all grass")
      end
      expect(fed.rested < plain.rested * 0.6, "about half the time")
      expect(math.abs(100 - bags(fed) - 97) <= 3, "about a stack for a full desert", 100 - bags(fed))
      return 1
    end,
  }
  return {["port-fertilizer"] = steps, ["port-fertilizer-full"] = full}
end
