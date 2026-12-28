-- The feeding mycelium: it feeds the biochambers within reach as a belt and inserters would, keeps its share, lives on spoilage at the game's own rate, and
-- its threads follow whatever happens to it, to the machines and to the ground.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local shape = require("__solarpunk__/prototypes/compat/feeding-mycelium-shape")
  local MOUND, FOOD, ROT = shape.NAME, shape.FOOD, shape.ROT
  local WEST = defines.direction.west
  local s, C

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end
  local function chamber(x, y, work)
    local one = put("biochamber", x, y)
    if work then
      one.set_recipe("yumako-processing")
      C.busy[#C.busy + 1] = one
    end
    return one
  end
  local function of(mound) return remote.call("solarpunk-mycelium", "of", mound) end
  local function hurry(tiles) remote.call("solarpunk-mycelium", "hurry", tiles) end
  local function food(machine) return machine.get_fuel_inventory().get_item_count(FOOD) end
  local function holds(mound, name) return mound.get_inventory(defines.inventory.chest).get_item_count(name) end
  local function pieces(x, y, reach, kind)
    local n = 0
    for _, one in pairs(rendering.get_all_objects("solarpunk")) do
      if one.type == "sprite" and one.surface == s and one.sprite:find("solarpunk-mycelium-" .. (kind or ""), 1, true) then
        local at = one.target.position -- none if it lies on the mound itself: the root of a thread
        if at and math.abs(at.x - x) <= reach and math.abs(at.y - y) <= reach then n = n + 1 end
      end
    end
    return n
  end
  local function roots(mound) -- the thick beginnings of its threads, which lie on the mound
    local n = 0
    for _, one in pairs(rendering.get_all_objects("solarpunk")) do
      if one.type == "sprite" and one.sprite:find("solarpunk-mycelium-root-", 1, true) and one.target.entity == mound then n = n + 1 end
    end
    return n
  end
  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    s.set_tiles(tiles, true, true, true, true)
  end
  local function work()
    for _, one in pairs(C.busy) do
      if one.valid then
        one.get_inventory(defines.inventory.crafter_input).insert{name = "yumako", count = 40}
        one.get_output_inventory().clear()
      end
    end
  end
  local function flow(name, kind)
    local all = game.forces.player.get_item_production_statistics(s)
    return kind == "made" and all.get_input_count(name) or all.get_output_count(name)
  end

  return {["feeding-mycelium"] = {
    -- What it feeds, and its reach.
    function()
      s, C = lab_surface("mycelium"), {busy = {}}
      game.forces.player.recipes["yumako-processing"].enabled = true
      s.request_to_generate_chunks({0, 0}, 5)
      s.force_generate_chunk_requests()
      for _, e in pairs(s.find_entities()) do if e.type ~= "character" then e.destroy() end end
      fill("landfill", -140, -60, 140, 60)
      s.destroy_decoratives{}
      C.mound = put(MOUND, 0, 0)
      C.near, C.edge, C.far = chamber(3.5, 0.5, true), chamber(-7.5, -7.5, true), chamber(9.5, 5.5, true) -- the edge of the second is just in reach, and that of the third just out of it
      C.other = put("biochamber", 0.5, 5.5, {force = "enemy"})
      expect(of(C.mound).waiting == 2 and of(C.mound).fed == 0, "two are within reach, and none is fed yet", serpent.line(of(C.mound)))
      expect(C.mound.can_insert{name = FOOD, count = 1} and C.mound.can_insert{name = ROT, count = 1}, "it takes nutrients and spoilage")
      expect(not C.mound.can_insert{name = "iron-plate", count = 1} and not C.mound.can_insert{name = "bioflux", count = 1}, "and nothing else")
      C.mound.insert{name = FOOD, count = 100}
      C.start = game.tick
      work()
      return 60 * 60
    end,
    function()
      work()
      local now = of(C.mound)
      expect(now.fed == 1 and food(C.near) > 0 and food(C.edge) == 0, "a minute on, the near one is fed", serpent.line(now))
      expect(now.threads >= 5 and now.threads <= 7, "a tile of thread in ten seconds", now.threads)
      expect(pieces(0, 0, 9) == now.threads, "a piece of thread for each", pieces(0, 0, 9))
      hurry(20)
      return 480
    end,
    function()
      work()
      local now = of(C.mound)
      expect(now.fed == 2 and now.waiting == 0 and food(C.edge) > 0, "then the far one too", serpent.line(now))
      expect(food(C.far) == 0 and food(C.other) == 0, "but none out of reach, and none of another force")
      for _, one in pairs{C.near, C.edge} do expect(one.status == defines.entity_status.working, "they work", one.status) end
      -- What it hands on: as fresh as it is, and with its share.
      C.mound.get_inventory(defines.inventory.chest)[2].set_stack{name = FOOD, count = 100, spoil_percent = 0.5}
      for _, one in pairs{C.near, C.edge} do one.get_fuel_inventory().clear() end
      C.used, C.ticks = flow(FOOD), game.tick
      return 260
    end,
    function()
      local spoilt = C.near.get_fuel_inventory()[1].spoil_percent
      expect(spoilt > 0.5 and spoilt < 0.55, "food keeps its age on the way", spoilt)
      expect(food(C.near) <= 6 and food(C.near) >= 4, "a machine is given what it eats in 24 seconds", food(C.near))
      C.mound.insert{name = FOOD, count = 100}
      return 1
    end,
    function()
      work()
      if holds(C.mound, FOOD) < 60 then C.mound.insert{name = FOOD, count = 40} end
      if game.tick - C.ticks < 5 * 3600 then return 120, true end
      local used, burnt = flow(FOOD) - C.used, 2 * (game.tick - C.ticks) / 240
      expect(math.abs(used / burnt - 1 - shape.SHARE) < 0.06, "it keeps a tenth, and the statistics tell", used, "for", burnt)
      -- Out of nutrients: spoilage, for the nearest four of six.
      C.mound.get_inventory(defines.inventory.chest).clear()
      C.poor = put(MOUND, 40, 0)
      C.row = {chamber(43.5, 0.5, true), chamber(36.5, 0.5, true), chamber(40.5, 4.5, true), chamber(40.5, -4.5, true), chamber(44.5, 4.5, true), chamber(36.5, -4.5, true)}
      C.poor.insert{name = ROT, count = 200}
      work()
      C.eaten, C.made = flow(ROT), flow(FOOD, "made")
      hurry(200)
      C.given, C.rounds = 200, 0
      return 240
    end,
    function()
      C.given, C.rounds = C.given + C.poor.insert{name = ROT, count = 200}, C.rounds + 1
      return 240, C.rounds < 10
    end,
    function()
      local fed, hungry = 0, 0
      for _, one in pairs(C.row) do if one.products_finished > 0 or one.is_crafting() then fed = fed + 1 else hungry = hungry + 1 end end
      expect(fed == shape.FEW and hungry == 2, "on spoilage it keeps four going", fed, hungry)
      local eaten, made = flow(ROT) - C.eaten, flow(FOOD, "made") - C.made
      expect(made > 0 and eaten == made * 11, "eleven spoilage for each of the nutrients, with its share", eaten, made)
      expect(eaten >= 10 * made, "never better than the game's own recipe")
      expect(holds(C.poor, ROT) == C.given - eaten, "and it is gone from the mound", holds(C.poor, ROT))
      expect(of(C.poor).told == "spoilage" or of(C.poor).told == "hungry", "it says so", of(C.poor).told)
      for _, one in pairs(C.row) do
        local stack = one.get_fuel_inventory()[1]
        if stack.valid_for_read and stack.name == FOOD then expect(stack.spoil_percent >= 0.5, "half spoilt, as the game's own", stack.spoil_percent) end
      end
      C.poor.insert{name = FOOD, count = 100}
      hurry(200)
      return 480
    end,
    -- Two mounds at one machine, machines that come and go, and a machine built where threads lie already.
    function()
      work()
      expect(of(C.poor).fed == 6 and of(C.poor).cords > 0, "with nutrients all six, over a cord", serpent.line(of(C.poor)))
      C.second = put(MOUND, 48, 0)
      C.second.insert{name = FOOD, count = 100}
      hurry(200)
      return 480
    end,
    function()
      expect(of(C.second).fed >= 2, "a second mound reaches some of them too", of(C.second).fed)
      for _, one in pairs(C.row) do expect(food(one) <= 6, "and none has more than it needs", food(one)) end
      local bag = game.create_inventory(10)
      C.row[1].mine{inventory = bag}
      C.row[2].die()
      return 480
    end,
    function()
      expect(of(C.poor).fed == 4, "machines that are gone are forgotten", of(C.poor).fed)
      C.row[1] = chamber(43.5, 0.5, true)
      return 260
    end,
    function()
      expect(of(C.poor).fed == 5 and food(C.row[1]) > 0, "one built again is fed at once: the threads still lie there", serpent.line(of(C.poor)), food(C.row[1]))
      -- The mound goes: food back, and the web withers.
      C.second.destroy()
      local bag = game.create_inventory(10)
      local had = holds(C.poor, FOOD)
      C.before = pieces(40, 0, 9)
      C.poor.mine{inventory = bag}
      expect(bag.get_item_count(FOOD) == had and bag.get_item_count(MOUND) == 1, "mined it gives back what is in it", bag.get_item_count(FOOD), had)
      return 60
    end,
    function()
      local left = pieces(40, 0, 9)
      expect(left < C.before and left > 0, "its threads wither", C.before, left)
      return 60 * 30
    end,
    function()
      expect(pieces(44, 0, 14) == 0 and remote.call("solarpunk-mycelium", "counts").gone == 0, "until nothing is left", pieces(44, 0, 14))
      -- Ground: round water, not over it.
      fill("water", -52, -10, -48, 3)
      C.lake, C.beyond = put(MOUND, -44, 0), chamber(-49.5, 5.5)
      C.lake.insert{name = FOOD, count = 100}
      fill("water", 80, -20, 83, 20)
      C.cut, C.island = put(MOUND, 78, 0), chamber(84.5, 0.5)
      C.cut.insert{name = FOOD, count = 100}
      hurry(200)
      return 480
    end,
    function()
      expect(of(C.lake).fed == 1, "round the water", serpent.line(of(C.lake)))
      expect(of(C.cut).fed == 0 and of(C.cut).waiting == 1 and pieces(80, 0, 10) == 0, "but not over it", serpent.line(of(C.cut)))
      fill("landfill", 80, -20, 83, 20)
      expect(pieces(-44, 0, 9) == of(C.lake).threads and pieces(-44, 0, 9, "tip") == 0, "and where nothing grows, no thread has a tip", pieces(-44, 0, 9), pieces(-44, 0, 9, "tip"))
      hurry(200)
      return 3600
    end,
    function()
      hurry(200)
      return 480
    end,
    function()
      expect(of(C.cut).fed == 1, "on new ground it finds its way later", serpent.line(of(C.cut)))
      -- Copied and moved.
      s.clone_area{source_area = {{-54, -9}, {-35, 9}}, destination_area = {{-54, 31}, {-35, 49}}, clone_tiles = false}
      local copy = s.find_entity(MOUND, {-44, 40})
      C.copy = copy
      expect(copy and of(copy).fed == 1 and of(copy).threads == of(C.lake).threads, "a copy has its web", copy and serpent.line(of(copy)))
      expect(pieces(-44, 40, 9) == pieces(-44, 0, 9), "on the ground too", pieces(-44, 40, 9))
      expect(roots(C.lake) == 1 and roots(copy) == 1, "and one sees both come out of their mound", roots(C.lake), roots(copy))
      C.cut.teleport({78, 30}, nil, true)
      chamber(82.5, 30.5)
      return 240 * 6
    end,
    function()
      hurry(200)
      return 480
    end,
    function()
      expect(food(s.find_entity("biochamber", {-49.5, 45.5})) > 0, "a copied machine is fed by the copied mound")
      expect(of(C.cut).fed == 1 and pieces(80, 0, 9) == 0 and pieces(80, 30, 9) == of(C.cut).threads, "a mound that is moved leaves its web and grows a new one", serpent.line(of(C.cut)), pieces(80, 0, 9))
      expect(roots(C.cut) == 1, "with one root, the old one is gone", roots(C.cut))
      -- Its filters can't be lost, inserters fill it, and quality.
      local player = game.players[1]
      C.cut.get_inventory(defines.inventory.chest).set_filter(1, "iron-plate")
      expect(C.cut.can_insert{name = "iron-plate", count = 1}, "a player may change its filters")
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({78, 33}, s)
      player.opened = C.cut
      expect(player.opened == C.cut, "it has a window")
      player.opened = nil
      C.fast = put(MOUND, 0, 30, {quality = "legendary"})
      C.slow = put(MOUND, 30, 30)
      for _, x in pairs{0, 30} do
        chamber(x + 6.5, 30.5)
        put("electric-energy-interface", x - 9, 36) put("substation", x - 5, 34)
        put("fast-inserter", x - 1.5, 30.5, {direction = WEST})
        local store = put("steel-chest", x - 2.5, 30.5)
        store.insert{name = "iron-plate", count = 100}
        store.insert{name = FOOD, count = 400, quality = "rare"}
        store.insert{name = ROT, count = 20}
      end
      return 1200
    end,
    function()
      expect(not C.cut.can_insert{name = "iron-plate", count = 1} and C.cut.can_insert{name = ROT, count = 1}, "but closing its window puts them back")
      local slow, fast = of(C.slow), of(C.fast)
      say("threads in 20 seconds: normal", slow.threads, "legendary", fast.threads)
      expect(fast.threads >= 2 * slow.threads and slow.threads > 0, "a legendary one grows 2.5 times as fast", slow.threads, fast.threads)
      expect(holds(C.slow, ROT) == 20 and holds(C.slow, "iron-plate") == 0 and C.slow.get_inventory(defines.inventory.chest).get_item_count{name = FOOD, quality = "rare"} >= 5,
        "inserters bring it nutrients of every quality, and spoilage", serpent.line(C.slow.get_inventory(defines.inventory.chest).get_contents()))
      C.stock = holds(C.slow, FOOD)
      local green, lamp = defines.wire_connector_id.circuit_green, put("small-lamp", 32.5, 33.5)
      expect(C.slow.get_wire_connector(green, true).connect_to(lamp.get_wire_connector(green, true)), "takes a wire")
      C.slow.get_or_create_control_behavior().read_contents = true
      C.lamp = lamp
      hurry(200)
      return 1200
    end,
    function()
      expect(C.lamp.get_signal({type = "item", name = ROT}, defines.wire_connector_id.circuit_green) == holds(C.slow, ROT), "a wire tells what is in it")
      expect(holds(C.slow, FOOD) <= C.stock, "it keeps few, so that they stay fresh", C.stock, holds(C.slow, FOOD))
      expect(s.find_entity("biochamber", {36.5, 30.5}).get_fuel_inventory().get_item_count{name = FOOD, quality = "rare"} > 0, "rare nutrients stay rare")
      -- Robots bring a better mound.
      put("electric-energy-interface", -60, 20) put("substation", -56, 14)
      put("roboport", -56, 10).insert{name = "construction-robot", count = 2}
      put("storage-chest", -54.5, 14.5).insert{name = MOUND, count = 1, quality = "epic"}
      C.lake.insert{name = ROT, count = 50}
      C.web, C.had = of(C.lake).threads, holds(C.lake, ROT)
      expect(C.lake.order_upgrade{target = {name = MOUND, quality = "epic"}, force = "player"}, "can be marked for a better one")
      return 1800
    end,
    function()
      local new = s.find_entity({name = MOUND, quality = "epic"}, {-44, 0})
      expect(new, "robots bring it")
      if not new then return end
      expect(of(new).fed == 1 and of(new).threads == C.web and pieces(-44, 0, 9) == C.web, "it takes over the web", serpent.line(of(new)), C.web, pieces(-44, 0, 9))
      expect(roots(new) == 1, "with its root", roots(new))
      expect(holds(new, ROT) == C.had, "and what is in it", holds(new, ROT), C.had)
      -- Not on platforms, which have no ground, but on every planet.
      local platform = game.forces.player.create_space_platform{name = "mycelium", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      platform.apply_starter_pack()
      platform.surface.set_tiles{{name = "space-platform-foundation", position = {20, 20}}, {name = "space-platform-foundation", position = {21, 20}},
        {name = "space-platform-foundation", position = {20, 21}}, {name = "space-platform-foundation", position = {21, 21}}}
      expect(not platform.surface.can_place_entity{name = MOUND, position = {21, 21}, force = "player", build_check_type = defines.build_check_type.manual}, "not on a platform")
      for _, planet in pairs{"nauvis", "vulcanus", "fulgora", "gleba", "aquilo"} do
        local at = prototypes.entity[MOUND].surface_conditions[1]
        local pressure = game.planets[planet].prototype.surface_properties.pressure or prototypes.surface_property["pressure"].default_value
        expect(pressure >= at.min and pressure <= at.max, "on", planet, pressure)
      end
      -- Nothing here touches Gleba's own rules.
      expect(prototypes.item[FOOD].get_spoil_ticks() == 5 * 3600, "nutrients last as long as ever", prototypes.item[FOOD].get_spoil_ticks())
    end,
  }}
end
