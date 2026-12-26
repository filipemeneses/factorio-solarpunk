-- The biogas chain: gas rates, a mixed belt, a full output, fertilizer that never stops the gas, power,
-- pollution, the drum, pipes in every direction, and fertilizer on gardens.
-- Used by control.lua, which passes its helpers.
return function(say, expect, lab_surface)
  local OURS = require("numbers")
  local DIGESTER, GENERATOR = "solarpunk-biogas-digester", "solarpunk-biogas-generator"
  local GAS, BAG = "solarpunk-biogas", OURS.bag
  local GRASS, MEADOW = "solarpunk-garden-grass", "solarpunk-flower-meadow"
  local working, full = defines.entity_status.working, defines.entity_status.full_output
  local N, E, S, W = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
  local B = {}

  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return (B.surface or error()).create_entity(spec) or error("can't place " .. name .. " at " .. x .. "," .. y)
  end
  local function digester(x, y, items, extra)
    local d = put(DIGESTER, x, y, extra)
    for name, count in pairs(items or {}) do d.insert{name = name, count = count} end
    return d
  end
  local function power(x, y) put("electric-energy-interface", x, y); put("substation", x + 3, y) end
  local function fertilizer(d) return d.get_output_inventory().get_item_count(BAG) end
  local function near(got, want, share) return math.abs(got - want) <= share * want end

  -- The drum pictures of a digester: the height shown (1 to 16) and the animation's name.
  local function drum(d)
    local list = {}
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.valid and object.target.entity == d then list[#list + 1] = object end
    end
    if #list ~= 2 then return nil, #list .. " pictures" end
    if list[1].animation_offset ~= list[2].animation_offset then return nil, "shadow differs" end
    return list[1].animation_offset + 1, list[1].animation
  end

  local function pictures()
    local count = 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.surface == B.surface then count = count + 1 end
    end
    return count
  end

  -- Both buildings destroyed in every direction: a wreck and a ghost each, none of the script's pictures,
  -- and the ghosts build back into the same buildings.
  local function wrecks(surface, cold)
    return function()
      local s, killed = surface(), 0
      game.forces.player.create_ghost_on_entity_death = true
      B.wrecks = {surface = s, y = cold and 30 or 0}
      for i, way in ipairs{N, E, S, W} do
        for j, name in ipairs{DIGESTER, GENERATOR} do
          local half = name == GENERATOR and 0.5 or 0
          local e = s.create_entity{name = name, position = {i * 8 - 20 + half, B.wrecks.y + j * 8 + half}, direction = way, force = "player", raise_built = true}
          if name == DIGESTER then e.set_fluid(1, {name = GAS, amount = i * 50}) end
          B.wrecks[#B.wrecks + 1] = e
        end
      end
      return cold and 600 or 300
    end
  end
  local function around(kind) return {area = {{-20, B.wrecks.y}, {20, B.wrecks.y + 22}}, name = kind} end
  local function drawn()
    local count = 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      local at = object.surface == B.wrecks.surface and object.target.entity
      if at and at.position.y >= B.wrecks.y and at.position.y < B.wrecks.y + 22 then count = count + 1 end
    end
    return count
  end
  local function destroyed()
    local s, want = B.wrecks.surface, B.wrecks[1].frozen and 12 or 8
    expect(drawn() == want, "pictures of four digesters:", drawn(), want)
    for _, e in ipairs(B.wrecks) do e.die("enemy") end
    local dead = {s.count_entities_filtered(around(DIGESTER .. "-remnants")), s.count_entities_filtered(around(GENERATOR .. "-remnants")), s.count_entities_filtered(around("entity-ghost"))}
    expect(dead[1] == 4 and dead[2] == 4 and dead[3] == 8, "wrecks and ghosts", dead[1], dead[2], dead[3])
    expect(drawn() == 0, "pictures left behind:", drawn())
    return 60
  end
  local function rebuild()
    local s = B.wrecks.surface
    expect(drawn() == 0, "pictures come back:", drawn())
    for _, ghost in pairs(s.find_entities_filtered(around("entity-ghost"))) do
      expect(ghost.revive{raise_revive = true} ~= nil, "a ghost builds")
    end
    return 600
  end
  local function rebuilt()
    local s = B.wrecks.surface
    local all, ways = s.find_entities_filtered(around(DIGESTER)), {}
    for _, d in pairs(all) do ways[d.direction] = true end
    local want = all[1].frozen and 12 or 8
    expect(#all == 4 and table_size(ways) == 4 and drawn() == want, "rebuilt", #all, table_size(ways), drawn(), want)
    expect(s.count_entities_filtered(around(GENERATOR)) == 4, "generators rebuilt")
    say("wrecks, ghosts and rebuilding", all[1].frozen and "frozen" or "warm", "done")
    return 1
  end

  local chain =
  {
    -- Rates: each load is 60 s of work, alone in its digester.
    function()
      remote.call("solarpunk-view", "always", true) -- drums that nobody sees rest, and a headless game has no players
      B.surface = lab_surface("biogas")
      B.spage = script.active_mods["space-age"]
      local technology = game.forces.player.technologies["solarpunk-biogas"]
      expect(not game.forces.player.recipes[DIGESTER].enabled, "locked before the technology")
      technology.researched = true
      local refining, recipe = game.forces.player.technologies["solarpunk-biogas-refining"], "solarpunk-petroleum-gas-from-biogas"
      expect(refining.prerequisites["oil-processing"] and refining.prerequisites["solarpunk-biogas"], "refining comes after both")
      expect(not game.forces.player.recipes[recipe].enabled, "refining locked before its technology")
      refining.researched = true
      B.plant = put("chemical-plant", 40.5, -49.5)
      B.plant.set_recipe(recipe)
      B.plant.insert_fluid{name = GAS, amount = 2 * OURS.refining[1]}
      game.map_settings.pollution.enabled = true
      game.map_settings.pollution.diffusion_ratio, game.map_settings.pollution.ageing = 0, 0
      for x = -90, 90, 15 do for y = -53, 52, 15 do
        B.surface.create_entity{name = "substation", position = {x, y}, force = "player"}
      end end
      put("electric-energy-interface", -93, -60)
      B.loads = {wood = {9, 9 * OURS.gas, 180 * OURS.gas}, ["raw-fish"] = {3, 150, 3000}, ["solarpunk-honey"] = {6, 180, 3600}, spoilage = B.spage and {36, 180, 3600} or nil}
      B.rates = {}
      local x = -80
      for item, load in pairs(B.loads) do
        B.rates[item] = digester(x, -50, {[item] = load[1]})
        x = x + 10
      end
      B.start = game.tick
      return 30
    end,
    function()
      for item, d in pairs(B.rates) do
        local load = B.loads[item]
        if not B[item] and d.products_finished == load[1] then
          B[item] = game.tick - B.start
          local gas = d.get_fluid_count()
          say(item, load[1], "->", gas, "biogas in", B[item], "ticks,", gas / B[item] * 60, "a second,", fertilizer(d), "fertilizer")
          expect(near(gas, load[2], 0.001), item, "gas", gas, "want", load[2])
          expect(math.abs(B[item] - load[3]) <= load[1] + 5, item, "took", B[item], "want", load[3])
        end
      end
      if game.tick - B.start < 3700 then return 1, true end
      for item in pairs(B.loads) do expect(B[item], item, "finished") end
      expect(fertilizer(B.rates["raw-fish"]) == 3, "a fertilizer from every fish")
      local refined = B.plant.get_fluid_count("petroleum-gas")
      expect(B.plant.products_finished == 2 and refined == OURS.refining[2] * 2, "two loads of biogas make petroleum gas:", B.plant.products_finished, refined)
      say("refining:", 2 * OURS.refining[1], "biogas ->", refined, "petroleum gas")
      return 1
    end,

    -- A mixed belt going round, a full output, and too much fertilizer.
    function()
      B.mixed = digester(-60, -30, nil, {direction = W}) -- its pipe leaves south, at the lower left
      put("pipe", -60.5, -27.5)
      local tank = put("storage-tank", -59.5, -25.5)
      expect(#tank.get_fluid_box_neighbours(1) == 1, "the mixed belt's tank is joined")
      local ring = {}
      for x = 0, 9 do ring[#ring + 1] = {x, 0, E} end
      ring[#ring + 1] = {10, 0, S}
      for x = 10, 1, -1 do ring[#ring + 1] = {x, 1, W} end
      ring[#ring + 1] = {0, 1, N}
      local feed = {"wood", "solarpunk-honey", "raw-fish", B.spage and "spoilage" or "wood"}
      B.fed = 0
      for i, tile in ipairs(ring) do
        local belt = put("transport-belt", -65.5 + tile[1], -34.5 + tile[2], {direction = tile[3]})
        if i <= 20 and belt.get_transport_line(1).insert_at(0.5, {name = feed[i % #feed + 1], count = 1}) then
          B.fed = B.fed + 1
        end
      end
      put("fast-inserter", -59.5, -32.5, {direction = N}) -- takes from the north, drops south
      B.stuck = digester(-40, -30, {wood = 20})
      B.edge = digester(-30, -30, {wood = 1})
      B.edge.set_fluid(1, {name = GAS, amount = 190})
      B.heap = digester(-20, -30, {["raw-fish"] = 5})
      B.heap.get_output_inventory()[1].set_stack{name = BAG, count = 100}
      put("storage-tank", -23.5, -32.5) -- its lower right connection
      put("pipe", -22.5, -30.5)
      if B.spage then
        B.fine = digester(-10, -30)
        B.fine.insert{name = "raw-fish", count = 2}
        B.fine.get_output_inventory()[1].set_stack{name = BAG, count = 1}
        B.best = digester(0, -30)
        B.best.insert{name = "raw-fish", count = 2, quality = "legendary"}
        B.best.get_output_inventory()[1].set_stack{name = BAG, count = 1}
        B.old = digester(10, -30, {["raw-fish"] = 2})
      end
      return 600
    end,
    function()
      if B.old then -- the fish still waiting in the slot goes off
        local slot = B.old.get_inventory(defines.inventory.crafter_input)[1]
        expect(slot.valid_for_read, "a fish waits in the slot")
      if slot.valid_for_read then slot.spoil_tick = game.tick + 60 end
      end
      expect(B.edge.products_finished == 0 and B.edge.get_fluid_count() == 190, "waits for room", B.edge.products_finished, B.edge.get_fluid_count())
      return 5400
    end,
    function()
      expect(B.stuck.status == full, "a full digester stops, status", B.stuck.status)
      expect(B.stuck.get_fluid_count() == OURS.gas * math.floor(200 / OURS.gas) and B.stuck.products_finished == math.floor(200 / OURS.gas), "full at", B.stuck.get_fluid_count(), B.stuck.products_finished)
      expect(not B.stuck.is_crafting() or B.stuck.crafting_progress == 1 or B.stuck.crafting_progress == 0, "holds still, progress", B.stuck.crafting_progress)
      say("full: ", B.stuck.get_fluid_count(), "gas after", B.stuck.products_finished, "wood, progress", B.stuck.crafting_progress, ", left", B.stuck.get_inventory(defines.inventory.crafter_input).get_item_count())
      B.pipe = put("pipe", -42.5, -30.5)
      B.tank = put("storage-tank", -43.5, -32.5)
      expect(B.heap.products_finished == 5, "a slot full of fertilizer does not stop the gas:", B.heap.products_finished, "of 5")
      say("heap: finished", B.heap.products_finished, "of 5 fish from a slot full of 100, now", fertilizer(B.heap), "fertilizer")
      if B.spage then
        expect(B.fine.products_finished == 2, "normal fish", B.fine.products_finished)
        expect(B.best.products_finished == 2 and fertilizer(B.best) == 3, "legendary fish", B.best.products_finished, fertilizer(B.best))
        say("spoiled in the slot: finished", B.old.products_finished, ", slot", serpent.line(B.old.get_inventory(defines.inventory.crafter_input).get_contents()),
          ", gas", B.old.get_fluid_count())
        expect(B.old.products_finished == 2 and B.old.get_fluid_count() == 55, "a fish that spoils inside is digested as spoilage", B.old.products_finished)
      end
      return 6600
    end,
    function()
      local gas = B.tank.get_fluid_count() + B.pipe.get_fluid_count() + B.stuck.get_fluid_count()
      say("restarted: finished", B.stuck.products_finished, "of 20 wood, gas", gas)
      expect(B.stuck.products_finished == 20 and near(gas, 20 * OURS.gas, 0.001), "starts again, and no gas is lost", B.stuck.products_finished, gas)
      return 1
    end,
    function()
      B.waited = (B.waited or 0) + 1
      if B.mixed.products_finished < B.fed and B.waited < 100 then return 100, true end
      expect(B.mixed.products_finished == B.fed, "mixed belt: digested", B.mixed.products_finished, "of", B.fed)
      say("mixed belt: digested", B.mixed.products_finished, "of", B.fed)
      return 1
    end,

    -- Two digesters, one generator, on a surface of its own for the pollution.
    function()
      B.surface = lab_surface("biogas-power")
      B.pair = {digester(-6, 0, {wood = 100}, {direction = S}), digester(-6, 6, {wood = 100}, {direction = S})}
      -- facing south, the pipe leaves east at (1.5, 0.5)
      for y = 0, 6 do put("pipe", -3.5, y + 0.5) end
      B.generator = put(GENERATOR, 0.5 - 2, 0.5, {direction = E})
      B.surface.create_entity{name = "electric-energy-interface", position = {-10, -10}, force = "player"}
      put("medium-electric-pole", -8.5, -2.5); put("medium-electric-pole", -8.5, 3.5); put("medium-electric-pole", -8.5, -8.5)
      put("medium-electric-pole", 6.5, 0.5)
      put("medium-electric-pole", 1.5, 0.5)
      for _, pole in pairs(B.surface.find_entities_filtered{name = "medium-electric-pole"}) do
        if pole.position.x > 0 then
          local copper = pole.get_wire_connector(defines.wire_connector_id.pole_copper, true)
          for _, link in pairs(copper.connections) do
            if link.target.owner.position.x < 0 then copper.disconnect_from(link.target) end
          end
        end
      end
      B.sink = B.surface.create_entity{name = "solarpunk-tests-sink", position = {6.5, 1.5}, force = "player"}
      expect(#B.generator.get_fluid_box_neighbours(1) == 1, "generator joined to the pipe")
      return 1500
    end,
    function()
      B.sum = (B.sum or 0) + B.sink.energy
      B.sink.energy = 0
      B.n = (B.n or 0) + 1
      if B.n == 1 then
        B.sum, B.dirt, B.made = 0, B.surface.get_total_pollution(), B.pair[1].products_finished + B.pair[2].products_finished
        B.left = B.surface.get_total_pollution()
      end
      if B.n <= 3600 then return 1, true end
      local kw = B.sum / 3600 * 60 / 1000
      local dirt = B.surface.get_total_pollution() - B.dirt
      say("two digesters, one generator:", kw, "kW,", dirt, "pollution in a minute, batches",
        B.pair[1].products_finished + B.pair[2].products_finished - B.made)
      expect(near(kw, 600, 0.02), "power", kw, "want 600")
      expect(near(dirt, 2, 0.1), "pollution", dirt, "want 2")
      B.sink.destroy()
      return 600
    end,
    function()
      B.idle = B.generator.energy_generated_last_tick
      expect(B.idle == 0, "idle without a load")
      return 1
    end,

    -- The drum: empty, half and full, one height at a time, in every direction.
    function()
      B.surface = lab_surface("biogas-drum")
      local ways = {[N] = {-2.5, -0.5}, [E] = {0.5, -2.5}, [S] = {2.5, 0.5}, [W] = {-0.5, 2.5}}
      local x = -45
      B.ways = {}
      for direction, at in pairs(ways) do
        local d = digester(x, 0, nil, {direction = direction})
        local pipe = put("pipe", x + at[1], at[2])
        expect(#d.get_fluid_box_neighbours(1) == 1, "pipe joined, direction", direction)
        B.ways[direction] = {d = d, pipe = pipe, x = x}
        x = x + 15
      end
      for i, direction in pairs{N, E} do
        local g = put(GENERATOR, 30.5 + 10 * i, 0.5, {direction = direction})
        local dx, dy = direction == E and 2 or 0, direction == N and 2 or 0
        put("pipe", 30.5 + 10 * i + dx, 0.5 + dy); put("pipe", 30.5 + 10 * i - dx, 0.5 - dy)
        expect(#g.get_fluid_box_neighbours(1) == 2, "gas passes through a generator facing", direction)
      end
      for _, way in pairs(B.ways) do expect(drum(way.d) == 1, "empty", drum(way.d)) end
      return 1
    end,
    function()
      for _, way in pairs(B.ways) do way.pipe.insert_fluid{name = GAS, amount = 100}; way.d.set_fluid(1, {name = GAS, amount = 50}) end
      return 25
    end,
    function()
      for _, way in pairs(B.ways) do
        local shown = drum(way.d)
        expect(shown and shown > 1 and shown < 4, "rises a height at a time, now", drum(way.d))
      end
      return 200
    end,
    function()
      local suffix = {[N] = "", [E] = "-east", [S] = "-south", [W] = "-west"}
      for direction, way in pairs(B.ways) do
        local shown, animation = drum(way.d)
        expect(shown == 1 + math.floor(150 / 300 * 15 + 0.5), "half full", shown, animation)
        expect(animation:find("digester" .. suffix[direction] .. "-level", 1, true), animation, "for", direction)
        way.d.set_fluid(1, {name = GAS, amount = 200})
      end
      B.half = drum(B.ways[N].d)
      remote.call("solarpunk-view", "always", nil)
      return 60
    end,
    function()
      for _, way in pairs(B.ways) do expect(drum(way.d) == B.half, "rests while nobody looks", drum(way.d), B.half) end
      remote.call("solarpunk-view", "always", true)
      return 16 -- a round
    end,
    function()
      for _, way in pairs(B.ways) do expect(drum(way.d) == 16, "full", drum(way.d)); way.d.clear_fluid(1); way.pipe.destroy() end
      return 300
    end,
    -- Turned, mirrored, cloned, ghosted, mined, killed: always two pictures to a digester and none left over.
    function()
      for _, way in pairs(B.ways) do expect(drum(way.d) == 1, "empty again", drum(way.d)) end
      local d = B.ways[N].d
      d.direction = E
      B.ways[E].d.mirroring = true
      B.ways[W].d.clone{position = {B.ways[W].x, 20}}
      B.surface.create_entity{name = "entity-ghost", inner_name = DIGESTER, position = {-45, 20}, direction = S, force = "player", raise_built = true}
      local items = game.create_inventory(1)
      items[1].set_stack("blueprint")
      items[1].create_blueprint{surface = B.surface, force = "player", area = {{-48, -3}, {48, 3}}}
      local ghosts = items[1].build_blueprint{surface = B.surface, force = "player", position = {0, 40}, build_mode = defines.build_mode.forced, flip_horizontal = true}
      items.destroy()
      say("ghosts from a flipped blueprint", #ghosts)
      return 30
    end,
    function()
      local _, animation = drum(B.ways[N].d)
      expect(animation and animation:find("-east-level", 1, true), "turned", animation)
      local flipped = B.ways[E].d
      expect(not flipped.mirroring and flipped.direction == W, "mirrored", flipped.mirroring, flipped.direction)
      local count = pictures()
      expect(count == 10, "ghosts have no pictures of ours:", count, "for 5 digesters")
      for _, ghost in pairs(B.surface.find_entities_filtered{ghost_name = DIGESTER}) do ghost.revive{raise_revive = true} end
      return 30
    end,
    function()
      local all = B.surface.find_entities_filtered{name = DIGESTER}
      local count = pictures()
      expect(#all == 10 and count == 20, #all, "digesters,", count, "pictures")
      for _, d in pairs(all) do expect(drum(d) and not d.mirroring, "drum of a built ghost", drum(d)) end
      all[1].destroy(); all[2].die(); all[3].mine(); rendering.clear("solarpunk")
      return 60
    end,
    function()
      local all = B.surface.find_entities_filtered{name = DIGESTER}
      local count = pictures()
      expect(#all == 7 and count == 14, "after removing three and clearing:", #all, "digesters,", count, "pictures")
      say("pictures", count, "for", #all, "digesters")
      return 1
    end,
    wrecks(function() return lab_surface("wrecks") end, false),
    destroyed,
    rebuild,
    rebuilt,
  }

  -- Fertilizer: 48 plots fed one bag each and 48 left alone, then dirty, bare and full ground.
  local PLOTS = 48
  local function lawn(px, py, name)
    local tiles = {}
    for x = 0, 15 do for y = 0, 15 do tiles[#tiles + 1] = {name = name, position = {px * 16 + x, py * 16 + y}} end end
    B.surface.set_tiles(tiles, true, false, false, true)
  end
  local function grown(row)
    local count = 0
    for i = 0, PLOTS - 1 do
      count = count + 256 - B.surface.count_tiles_filtered{name = GRASS, area = {{(i % 24 * 2 - 24) * 16, (row + math.floor(i / 24) * 2) * 16}, {(i % 24 * 2 - 23) * 16, (row + math.floor(i / 24) * 2 + 1) * 16}}}
    end
    return count
  end
  local function throw(x, y, from)
    B.surface.create_entity{name = "solarpunk-fertilizer", position = {x + 2, y + 2}, target = {x, y}, speed = 0.3, source = from, force = "player"}
  end
  local garden =
  {
    function()
      B.surface = lab_surface("fertilizer")
      B.surface.request_to_generate_chunks({0, 0}, 14)
      B.surface.force_generate_chunk_requests()
      game.map_settings.pollution.enabled = true
      game.map_settings.pollution.diffusion_ratio, game.map_settings.pollution.ageing = 0, 0
      for i = 0, PLOTS - 1 do
        local px, row = i % 24 * 2 - 24, math.floor(i / 24) * 2
        lawn(px, -8 + row, GRASS)
        lawn(px, 0 + row, GRASS)
      end
      return 2
    end,
    function()
      for i = 0, PLOTS - 1 do throw((i % 24 * 2 - 24) * 16 + 8, (-8 + math.floor(i / 24) * 2) * 16 + 8) end
      return 14400
    end,
    function()
      B.fed, B.plain = grown(-8), grown(0)
      return 36000
    end,
    function()
      local later = grown(0)
      say("grown tiles of", PLOTS * 256, ": after 4 minutes", B.fed, "with fertilizer,", B.plain, "without; without, after 14 minutes", later)
      expect(near(B.fed, later, 0.25), "a bag is worth 10 minutes:", B.fed, "want about", later)
      expect(B.surface.count_entities_filtered{name = "item-on-ground"} == 0, "all bags were used")
      -- dirty air, bare ground, full bloom
      B.surface.pollute({-12 * 16 + 8, 6 * 16 + 8}, 5000)
      lawn(-12, 6, GRASS)
      lawn(-8, 6, "solarpunk-flower-carpet")
      B.hand = put("character", -100, 100)
      throw(-12 * 16 + 8, 6 * 16 + 8, B.hand)
      throw(-8 * 16 + 8, 6 * 16 + 8, B.hand)
      throw(-4 * 16 + 8, 6 * 16 + 8, B.hand)
      throw(0 * 16 + 8, 6 * 16 + 8)
      return 120
    end,
    function()
      local kept = B.hand.get_item_count(BAG)
      local spilled = B.surface.count_entities_filtered{name = "item-on-ground"}
      say("dirty air, full bloom and bare ground:", kept, "of 3 bags back with the thrower,", spilled, "on the ground")
      expect(kept == 3 and spilled == 1, "bags that would do nothing come back", kept, spilled)
      -- fed, then the air turns dirty before it is taken up: the rest waits
      for px = 4, 12, 2 do lawn(px, 6, GRASS) end
      return 2
    end,
    function() for px = 4, 12, 2 do throw(px * 16 + 8, 104) end return 30 end,
    function() for px = 4, 12, 2 do B.surface.pollute({px * 16 + 8, 104}, 5000) end return 6000 end,
    function()
      expect(B.surface.count_tiles_filtered{name = GRASS, area = {{64, 96}, {208, 112}}} >= 5 * 256 - 10, "dirty air: growth waits")
      for px = 4, 12, 2 do B.surface.pollute({px * 16 + 8, 104}, -20000) end
      return 14400
    end,
    function()
      local count = 5 * 256 - B.surface.count_tiles_filtered{name = GRASS, area = {{64, 96}, {208, 112}}}
      local plain = 5 * B.plain / PLOTS
      say("5 plots fed, then dirty, then clean for 4 minutes:", count, "of 1280 tiles grown, against", plain, "without")
      expect(count > 3 * plain, "the fertilizer waited in the soil")
      return 1
    end,
  }

  -- Space Age: both buildings on Aquilo, where they freeze unless heated, and off space platforms.
  local function frost(d)
    local drum, over
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.valid and object.target.entity == d then
        if object.animation:find("-level-frozen", 1, true) then over = object.animation_offset
        elseif not object.animation:find("-shadow", 1, true) then drum = object.animation_offset end
      end
    end
    return drum, over
  end
  local aquilo =
  {
    function()
      remote.call("solarpunk-view", "always", true)
      for name, watts in pairs{[DIGESTER] = 100000, [GENERATOR] = 50000} do
        expect(near(prototypes.entity[name].heating_energy * 60, watts, 1e-6), name, "heating", prototypes.entity[name].heating_energy * 60)
      end
      game.forces.player.technologies["solarpunk-biogas"].researched = true
      local platform = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      platform.apply_starter_pack()
      B.surface = game.planets["aquilo"].create_surface()
      B.surface.request_to_generate_chunks({0, 0}, 3)
      B.surface.force_generate_chunk_requests()
      for _, e in pairs(B.surface.find_entities_filtered{area = {{-60, -60}, {60, 60}}}) do e.destroy() end
      local tiles, deck = {}, {}
      for x = -60, 59 do for y = -60, 59 do tiles[#tiles + 1] = {name = "foundation", position = {x, y}} end end
      for x = 20, 29 do for y = 20, 29 do deck[#deck + 1] = {name = "space-platform-foundation", position = {x, y}} end end
      B.surface.set_tiles(tiles)
      platform.surface.set_tiles(deck)
      local nauvis = lab_surface("aquilo-control")
      for _, name in pairs{DIGESTER, GENERATOR} do
        local function allowed(surface, position)
          return surface.can_place_entity{name = name, position = position, force = "player", build_check_type = defines.build_check_type.manual}
        end
        local x = name == DIGESTER and 25 or 25.5
        expect(allowed(nauvis, {x, x}), name, "on Nauvis")
        expect(allowed(B.surface, {x, x}), name, "on Aquilo")
        expect(not allowed(platform.surface, {x, x}), name, "refused on a platform")
        expect(platform.surface.can_place_entity{name = "chemical-plant", position = {25.5, 25.5}, force = "player", build_check_type = defines.build_check_type.manual}, "the platform has room")
      end
      -- Two of each, beside heat pipes: the first pair cold, the second heated.
      -- The heated generator powers them all.
      put("substation", 10, -6); put("substation", 20, -6)
      B.cold = digester(0, 0, {wood = 50})
      B.warm = digester(20, 0, {wood = 50})
      for i = 0, 1 do
        local x = i * 20
        B[i] = put("heat-interface", x + 0.5, 4.5)
        B[i].set_heat_setting{temperature = i * 500, mode = "exactly"}
        for y = -2, 1 do put("heat-pipe", x + 2.5, y + 0.5) end
        for dx = 0, 2 do put("heat-pipe", x + dx + 0.5, 2.5) end
        put("heat-pipe", x + 0.5, 3.5)
      end
      B.gens = {}
      for i = 0, 1 do
        local g = put(GENERATOR, 20 * i + 4.5, 0.5)
        g.insert_fluid{name = GAS, amount = 100}
        B.gens[i] = g
      end
      return 1200
    end,
    function()
      local drum_at, over = frost(B.cold)
      expect(B.cold.frozen and B.gens[0].frozen, "cold ones freeze", B.cold.frozen, B.gens[0].frozen)
      expect(not B.warm.frozen and not B.gens[1].frozen, "heated ones don't", B.warm.frozen, B.gens[1].frozen)
      expect(drum_at and over == drum_at, "frost at the drum's height", drum_at, over)
      local _, none = frost(B.warm)
      expect(none == nil, "no frost on the heated one")
      expect(B.cold.products_finished == 0 and B.warm.products_finished > 0, "work", B.cold.products_finished, B.warm.products_finished)
      -- Gas that arrives while the digester is frozen does not move its drum until it thaws.
      B.before = drum_at
      B.cold.set_fluid(1, {name = GAS, amount = 200})
      return 300
    end,
    function()
      local at, over = frost(B.cold)
      expect(at == B.before and over == at, "a frozen drum stands still", B.before, at, over)
      B.cold.direction = E
      return 60
    end,
    function()
      local at, over = frost(B.cold)
      expect(at == B.before and over == at, "turned while frozen", at, over)
      expect(pictures() == 5, "three pictures and two", pictures())
      B[0].set_heat_setting{temperature = 500, mode = "exactly"}
      return 1500
    end,
    function()
      local at, over = frost(B.cold)
      expect(not B.cold.frozen and not B.gens[0].frozen, "thawed")
      expect(over == nil and pictures() == 4, "the frost is gone", over, pictures())
      expect(at == 15 and B.before == 0, "the drum caught up", B.before, at)
      B.cold.clear_fluid(1)
      B[0].set_heat_setting{temperature = 0, mode = "exactly"}
      return 1200
    end,
    function()
      local at, over = frost(B.cold)
      expect(B.cold.frozen and over == at, "freezes again", B.cold.frozen, at, over)
      say("frozen and thawed; heated digester made", B.warm.products_finished, "batches, drum of the refrozen one at", at + 1)
      return 1
    end,
    wrecks(function() return B.surface end, true),
    destroyed,
    rebuild,
    rebuilt,
  }
  -- Biogas refining unlocks by itself once enough gas is made. A hundred digesters, one fish (50 gas) at a time.
  local function made() return game.forces.player.get_fluid_production_statistics(B.surface).get_input_count(GAS) end
  local function feed(first, last)
    for i = first, last do B[i].insert{name = "raw-fish", count = 1} end
    return 1100
  end
  local unlock =
  {
    function()
      B.surface = lab_surface("biogas-refining")
      B.tech = game.forces.player.technologies
      B.refining, B.recipe = B.tech["solarpunk-biogas-refining"], game.forces.player.recipes["solarpunk-petroleum-gas-from-biogas"]
      B.tech["solarpunk-biogas"].researched = true
      put("electric-energy-interface", 0, 2)
      for x = -32, 32, 16 do for y = -32, 32, 16 do
        put("substation", x, y)
        for _, d in pairs{{-4, -4}, {4, -4}, {-4, 4}, {4, 4}} do B[#B + 1] = digester(x + d[1], y + d[2]) end
      end end
      return feed(1, 20)
    end,
    function()
      expect(made() == 1000, "1000 made before Oil processing", made())
      B.tech["oil-processing"].researched = true
      return feed(21, 99)
    end,
    function()
      expect(made() == 4950, "4950 made", made())
      expect(not B.refining.researched and not B.recipe.enabled, "still locked at 4950")
      return feed(100, 100)
    end,
    function()
      expect(made() == 5000 and B.refining.researched and B.recipe.enabled, "unlocked at 5000, early gas counted", made())
      -- A base that made it all before Oil processing.
      B.refining.researched, B.tech["oil-processing"].researched = false, false
      return feed(1, 1)
    end,
    function()
      expect(not B.refining.researched, "waits for Oil processing")
      B.tech["oil-processing"].researched = true
      return 120
    end,
    function()
      say("all gas made first: unlocked by Oil processing alone", B.refining.researched)
      return feed(2, 2)
    end,
    function()
      expect(B.refining.researched and B.recipe.enabled, "unlocked by the next gas at the latest", made())
      return 1
    end,
  }
  return {biogas = chain, ["biogas-refining"] = unlock, fertilizer = garden, ["biogas-aquilo"] = script.active_mods["space-age"] and aquilo or nil}
end
