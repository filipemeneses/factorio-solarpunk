-- Hot springs: tap, warm engine and warm pool in one chain, what stops them, what they are used before, and that
-- nothing gets more out of a spring. Then springs as the map lays them (hot-springs-map): where they lie, that a chain
-- runs on one, and that walking up to one unlocks it all. It works with Alien Biomes too: dev/run.ps1 -ExtraMods.
-- Last, a map whose player didn't ask for any (hot-springs-none), and the setting for them (hot-springs-setting).
return function(say, expect, lab_surface)
  local SPRING, WATER = "solarpunk-hot-spring", "solarpunk-hot-spring-water"
  local TAP, ENGINE, POOL = "solarpunk-spring-tap", "solarpunk-warm-engine", "solarpunk-warm-pool"
  local status = defines.entity_status
  local N, E, S, W = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
  local surface, H = nil, {}

  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(extra or {}) do spec[key] = value end
    return surface.create_entity(spec) or error("can't place " .. name .. " at " .. x .. "," .. y)
  end
  local function near(got, want, share) return math.abs(got - want) <= (share or 0.03) * want end
  -- A network of its own that takes `kw` and no more.
  local function load(x, y, kw)
    local pole = put("medium-electric-pole", x, y)
    local sink = put("solarpunk-tests-sink", x + 0.8, y)
    sink.power_usage = kw * 1000 / 60
    sink.electric_buffer_size = math.max(1, sink.power_usage) -- one tick's worth
    return sink, pole
  end
  local function made(engine) return engine.energy_generated_last_tick * 60 / 1000 end -- kW

  -- A spring at (x, 0) and everything north of it: tap, engine, and a pool unless told otherwise.
  local function chain(x, kw, extra)
    extra = extra or {}
    local c = {}
    c.spring = surface.create_entity{name = SPRING, position = {x + 0.5, 0.5}, amount = 300000}
    c.tap = put(TAP, x + 0.5, 0.5)
    c.engine = put(ENGINE, x + 0.5, -3.5, {quality = extra.quality})
    if not extra.open then c.pool = put(POOL, x + 0.5, -9.5) end
    c.sink, c.pole = load(x - 1.5, -4.5, kw)
    return c
  end

  local steps =
  {
    function()
      surface = lab_surface("hot-springs")
      remote.call("solarpunk-hot-springs", "allow", true)
      local force = game.forces.player
      local technology = force.technologies["solarpunk-hot-springs"]
      expect(technology.prerequisites["fluid-handling"], "comes after Fluid handling")
      for _, name in pairs{TAP, ENGINE, POOL} do expect(not force.recipes[name].enabled, name, "is locked at the start") end
      for _, before in pairs(technology.prerequisites) do before.research_recursive() end
      force.script_trigger_research("solarpunk-hot-springs")
      expect(technology.researched, "a script can give it")
      for _, name in pairs{TAP, ENGINE, POOL} do expect(force.recipes[name].enabled, name, "is unlocked") end

      force.mining_drill_productivity_bonus = 0.5
      H.full = chain(-90, 2000)
      H.half = chain(-70, 450)
      H.open = chain(-50, 2000, {open = true})
      H.shared = chain(-30, 600)
      local steam = put("steam-engine", -34.5, -4.5)
      put("infinity-pipe", -34.5, -1.5).set_infinity_pipe_filter{name = "steam", percentage = 1, temperature = 165}
      H.steam = steam
      H.idle = chain(-10, 0)
      if script.active_mods["quality"] then H.better = chain(10, 5000, {quality = "legendary"}) end

      -- A pool with cold water, and sprinklers behind an engine.
      H.cold = put(POOL, 40.5, 0.5)
      H.cold.set_fluid(1, {name = "water", amount = 200, temperature = 15})
      H.garden = chain(60, 2000, {open = true})
      H.sprinklers = {}
      for i = 0, 5 do H.sprinklers[i + 1] = put("solarpunk-sprinkler", 61.5 - i, -6.5) end

      -- Where a tap goes.
      local function fits(name, x) return surface.can_place_entity{name = name, position = {x, 40}, force = "player", build_check_type = defines.build_check_type.manual} end
      surface.create_entity{name = SPRING, position = {0, 40}, amount = 300000}
      surface.create_entity{name = "crude-oil", position = {20, 40}, amount = 300000}
      expect(fits(TAP, 0) and not fits("pumpjack", 0), "a spring takes a tap and no pumpjack")
      expect(fits("pumpjack", 20) and not fits(TAP, 20), "an oil well takes a pumpjack and no tap")
      expect(not fits(TAP, 40), "a tap needs a spring")

      -- Every way round: water in at one end and out at the other.
      H.ways = {}
      for i, way in ipairs{N, E, S, W} do
        local engine = put(ENGINE, i * 20 - 59.5, 60.5, {direction = way})
        local dx, dy = ({0, 1, 0, -1})[i], ({-1, 0, 1, 0})[i]
        local hot = put("infinity-pipe", i * 20 - 59.5 - 3 * dx, 60.5 - 3 * dy)
        hot.set_infinity_pipe_filter{name = WATER, percentage = 1, temperature = 90}
        put("pipe", i * 20 - 59.5 + 3 * dx, 60.5 + 3 * dy)
        load(i * 20 - 59.5 + 2.5, 64.5, 2000)
        H.ways[i] = {engine = engine, out = surface.find_entity("pipe", {i * 20 - 59.5 + 3 * dx, 60.5 + 3 * dy})}
      end
      return 900
    end,
    function()
      for _, c in pairs{H.full, H.half, H.shared} do
        c.before = c.pool.products_finished
      end
      H.at = game.tick
      return 1200
    end,
    function()
      local seconds = (game.tick - H.at) / 60
      local full, half, shared = H.full, H.half, H.shared
      local function seeped(c) return (c.pool.products_finished - c.before) * 30 / seconds end
      expect(full.engine.status == status.working and near(made(full.engine), 900), "one spring makes 900 kW:", made(full.engine))
      expect(full.tap.status == status.working, "the tap works all the time")
      expect(near(seeped(full), 30, 0.06), "and the pool takes 30 water/s, with 50% mining productivity:", seeped(full))
      local spent = full.engine.get_fluid(2)
      expect(not spent or spent.name == "water" and near(spent.temperature, 40), "it gives back water at 40 °C:", spent and spent.temperature)
      expect(full.spring.amount == 300000, "the spring does not weaken:", full.spring.amount)

      expect(near(made(half.engine), 450), "it makes what is asked:", made(half.engine))
      expect(near(seeped(half), 15, 0.1), "from as much less water:", seeped(half))
      expect(near(made(shared.engine), 600) and made(H.steam) < 1, "before steam engines:", made(shared.engine), made(H.steam))
      expect(made(H.idle.engine) == 0, "nothing without demand:", made(H.idle.engine))

      expect(made(H.open.engine) == 0 and H.open.engine.status == status.full_output, "stops when the water has nowhere to go:", made(H.open.engine))
      put(POOL, H.open.engine.position.x, H.open.engine.position.y - 6)
      expect(H.cold.products_finished == 0 and not H.cold.is_crafting(), "cold water does not run a pool")
      local wet = 0
      for _, sprinkler in pairs(H.sprinklers) do if sprinkler.status == status.working then wet = wet + 1 end end
      expect(wet == 6 and near(made(H.garden.engine), 900, 0.06), "six sprinklers take all the water:", wet, made(H.garden.engine))

      if H.better then
        local e = H.better.engine
        H.better.joules, H.better.tick = H.better.pole.electric_network_statistics.output_counts[ENGINE], game.tick
        H.better.before = H.better.pool.products_finished
      end
      for i, way in ipairs(H.ways) do
        local out = way.out.get_fluid(1)
        expect(out and out.name == "water" and near(out.temperature, 40), "warm water comes out at way", i, out and out.name)
      end
      return 600
    end,
    function()
      expect(near(made(H.open.engine), 900), "and starts again once it has somewhere:", made(H.open.engine))
      if H.better then
        local c = H.better
        local kw = (c.pole.electric_network_statistics.output_counts[ENGINE] - c.joules) / (game.tick - c.tick) * 60 / 1000
local water = (c.pool.products_finished - c.before) * 30 / ((game.tick - c.tick) / 60)
        expect(near(kw, 900) and near(water, 30, 0.06), "a legendary engine gets no more out of one spring:", kw, water)
        expect(near(c.engine.prototype.get_max_power_output("legendary") * 60 / 1000, 2250), "but has room for the water of two and a half")
      end
      if script.active_mods["space-age"] then
        for _, name in pairs{"gleba", "aquilo", "fulgora", "vulcanus"} do
          local planet = game.planets[name].create_surface()
          expect(not planet.map_gen_settings.autoplace_controls[SPRING], "no springs on", name)
        end
      end
      return 1
    end,
  }

  -- What a boiler saves when its water comes warm from an engine.
  local boiler = {
    function()
      surface = lab_surface("hot-springs-boiler")
      for i, warm in ipairs{15, 40} do
        local x = i * 30
        local b = put("boiler", x, 0) -- steam to the north, water across
        put("infinity-pipe", x - 2, 0.5).set_infinity_pipe_filter{name = "water", percentage = 1, temperature = warm}
        put("infinity-pipe", x, -1.5).set_infinity_pipe_filter{name = "steam", percentage = 0, mode = "at-most", temperature = 165}
        b.insert{name = "coal", count = 5}
        H[warm] = b
      end
      return 600
    end,
    function()
      -- Both fill an endless drain, so what a boiler holds is what it makes in a tick.
      local cold, warm = H[15].get_fluid(2).amount, H[40].get_fluid(2).amount
      expect(near(warm / cold, 1.2), "water at 40 °C gives a fifth more steam from the same coal:", warm / cold)
      return 1
    end,
  }

  -- Springs the map has laid by itself. Most maps have some within 900 tiles, and nearly all within 1,500.
  local M = {}
  local map = {
    function()
      surface = game.surfaces["nauvis"]
      surface.peaceful_mode = true
      expect(settings.global["solarpunk-hot-springs"].value, "a map whose player chose springs switches the setting on") -- dev/tests/maps
      for _, reach in ipairs{29, 38, 47} do
        surface.request_to_generate_chunks({0, 0}, reach)
        surface.force_generate_chunk_requests()
        M.springs = surface.find_entities_filtered{name = SPRING}
        M.reach = reach
        if #M.springs > 0 then break end
      end
      local nearest, wet, blocked, ground = math.huge, 0, 0, {}
      for _, spring in pairs(M.springs) do
        local at = spring.position
        nearest = math.min(nearest, math.sqrt(at.x ^ 2 + at.y ^ 2))
        ground[surface.get_tile(at.x, at.y).name] = true
        if surface.count_tiles_filtered{area = {{at.x - 1.4, at.y - 1.4}, {at.x + 1.4, at.y + 1.4}}, collision_mask = "water_tile"} > 0 then wet = wet + 1 end
        -- Trees and rocks may stand over a spring: a player clears them.
        for _, tree in pairs(surface.find_entities_filtered{position = at, radius = 4, type = {"tree", "simple-entity"}}) do tree.destroy() end
        if not surface.can_place_entity{name = TAP, position = at, force = "player", build_check_type = defines.build_check_type.ghost_revive, forced = true} then
          blocked = blocked + 1
          local by = {}
          for _, thing in pairs(surface.find_entities_filtered{area = {{at.x - 1.2, at.y - 1.2}, {at.x + 1.2, at.y + 1.2}}}) do
            if thing ~= spring then by[#by + 1] = thing.name .. " at " .. thing.position.x - at.x .. "," .. thing.position.y - at.y end
          end
          say("no room for a tap at", at.x, at.y, "for", table.concat(by, "; "))
        end
        expect(spring.amount == 300000, "every spring has the same strength:", spring.amount)
      end
      expect(#M.springs > 0, "the map has springs within", M.reach * 32, "tiles")
      expect(nearest > 200, "none near the start:", nearest)
      expect(wet == 0, "none in water:", wet)
      expect(blocked == 0, "a tap can go on every one:", blocked, "can't")
      local names = {}
      for name in pairs(ground) do names[#names + 1] = name end
      say(#M.springs, "springs within", M.reach * 32, "tiles, the nearest at", math.floor(nearest), "on", table.concat(names, " "))

      -- The chain on the first one with dry land to its north.
      for _, spring in pairs(M.springs) do
        local x, y = spring.position.x, spring.position.y
        local area = {{x - 5, y - 14}, {x + 5, y + 3}}
        if surface.count_tiles_filtered{area = area, collision_mask = "water_tile"} == 0 then
          for _, thing in pairs(surface.find_entities_filtered{area = area, type = {"tree", "cliff", "simple-entity", "turret", "unit", "unit-spawner"}}) do thing.destroy() end
          M.spring, M.engine = spring, nil
          put(TAP, x, y)
          M.engine = put(ENGINE, x, y - 4)
          put(POOL, x, y - 10)
          load(x - 2, y - 5, 2000)
          break
        end
      end
      expect(M.engine, "some spring has room for the chain")
      return 1200
    end,
    function()
      if M.engine then expect(near(made(M.engine), 900), "a spring of the map runs an engine:", made(M.engine)) end

      -- Walking up to one: before Fluid handling it is only remembered.
      M.player, M.technology = game.players[1], game.forces.player.technologies["solarpunk-hot-springs"]
      if M.player.controller_type == defines.controllers.cutscene then M.player.exit_cutscene() end
      expect(not M.technology.researched, "the technology is not there yet")
      M.player.teleport({0, 0}, surface)
      if not M.player.character then
        M.player.set_controller{type = defines.controllers.character, character = surface.create_entity{name = "character", position = {0, 0}, force = "player"}}
      end
      M.player.character.destructible = false
      for _, before in pairs(M.technology.prerequisites) do before.research_recursive() end
      return 200
    end,
    function()
      expect(not M.technology.researched, "far from a spring nothing happens")
      game.forces.player.technologies["fluid-handling"].researched = false
      if M.spring then M.player.teleport({M.spring.position.x + 8, M.spring.position.y + 8}, surface) end
      return 200
    end,
    function()
      expect(not M.technology.researched, "beside one, Fluid handling is needed first")
      M.player.teleport({0, 0}, surface)
      game.forces.player.technologies["fluid-handling"].researched = true
      return 200
    end,
    function()
      expect(M.technology.researched, "and then the spring found earlier counts")
      return 1
    end,
  }

  -- A map whose player didn't ask for springs, as every map is unless told otherwise.
  local N = {}
  local function technology(force) return game.forces[force].technologies["solarpunk-hot-springs"] end
  local function locked(force)
    for _, name in pairs{TAP, ENGINE, POOL} do if game.forces[force].recipes[name].enabled then return false end end
    return true
  end
  local none = {
    function()
      surface = game.surfaces["nauvis"]
      expect(not settings.global["solarpunk-hot-springs"].value, "the setting is off")
      surface.request_to_generate_chunks({0, 0}, 29)
      surface.force_generate_chunk_requests()
      expect(surface.count_entities_filtered{name = SPRING} == 0, "there are no springs")
      expect(surface.count_entities_filtered{name = "iron-ore"} > 0, "but there is ore")
      expect(not technology("player").enabled and not technology("player").visible_when_disabled, "the technology is away")
      game.forces.player.technologies["fluid-handling"].research_recursive()
      game.forces.player.script_trigger_research("solarpunk-hot-springs")
      expect(not technology("player").researched and locked("player"), "and nothing gives it, or what it opens")
      game.create_force("newcomers")
      expect(not technology("newcomers").enabled, "nor does a new force have it")
      game.forces.newcomers.reset()
      expect(not technology("newcomers").enabled, "nor one that begins anew")
      game.forces.player.reset()
      game.forces.player.technologies["fluid-handling"].research_recursive()
      expect(not technology("player").enabled, "nor the player's own")
      -- A spring comes to the map after all, by another mod or by hand.
      N.player = game.players[1]
      if N.player.controller_type == defines.controllers.cutscene then N.player.exit_cutscene() end
      local pad = lab_surface("hot-springs-none")
      pad.create_entity{name = SPRING, position = {0, 0}, amount = 300000}
      N.player.teleport({6, 6}, pad)
      if not N.player.character then
        N.player.set_controller{type = defines.controllers.character, character = pad.create_entity{name = "character", position = {6, 6}, force = "player"}}
      end
      return 200
    end,
    function()
      expect(technology("player").enabled and technology("player").researched and not locked("player"), "whoever walks up to one has it all the same")
      expect(technology("newcomers").enabled, "and everyone else can")
      return 1
    end,
  }

  local A = {}
  local function spots()
    local list = {}
    for _, spring in pairs(surface.find_entities_filtered{name = SPRING}) do list[#list + 1] = spring.position.x .. "," .. spring.position.y end
    table.sort(list)
    return table.concat(list, " "), #list
  end
  local function explore(reach)
    surface.request_to_generate_chunks({0, 0}, reach)
    surface.force_generate_chunk_requests()
  end
  local function allow(on) remote.call("solarpunk-hot-springs", "allow", on) end
  local setting = {
    function()
      surface = game.surfaces["nauvis"]
      explore(8)
      local iron = surface.count_entities_filtered{name = "iron-ore"}
      allow(true)
      expect(technology("player").enabled, "switched on, the technology can be had")
      expect(select(2, spots()) == 0 and surface.count_entities_filtered{name = "iron-ore"} == iron, "and land already there stays as it is")
      for _, reach in ipairs{29, 38, 47} do
        explore(reach)
        A.all, A.count = spots()
        A.reach = reach
        if A.count > 1 then break end
      end
      expect(A.count > 1, "new land has springs:", A.count, "within", A.reach * 32, "tiles")
      game.forces.player.technologies["fluid-handling"].research_recursive()
      game.forces.player.script_trigger_research("solarpunk-hot-springs")
      expect(technology("player").researched and not locked("player"), "and the technology can be earned")

      local spring = surface.find_entities_filtered{name = SPRING, limit = 1}[1]
      A.at = spring.position
      for _, thing in pairs(surface.find_entities_filtered{position = A.at, radius = 4, type = {"tree", "simple-entity", "cliff"}}) do thing.destroy() end
      A.tap = put(TAP, A.at.x, A.at.y)
      allow(false)
      local left, count = spots()
      expect(count == 1 and left == A.at.x .. "," .. A.at.y, "switched off, only the one with a tap stays:", left)
      expect(technology("player").researched and not locked("player"), "with its technology")
      explore(A.reach + 6)
      expect(select(2, spots()) == 1, "and new land has none")
      allow(true)
      expect(spots() == A.all, "switched on again, all are back where they were:", spots(), "not", A.all)
      expect(surface.find_entity(SPRING, A.at).amount == 300000, "as strong as before")

      A.tap.destroy()
      surface.create_entity{name = "entity-ghost", inner_name = TAP, position = A.at, force = "player"}
      allow(false)
      expect(select(2, spots()) == 1, "the ghost of a tap keeps one too")
      surface.find_entities_filtered{type = "entity-ghost", position = A.at}[1].destroy()
      allow(true)
      allow(false)
      expect(select(2, spots()) == 0, "without taps all of them leave")
      expect(not technology("player").enabled and not technology("player").researched and locked("player"), "and the technology with them")
      allow(false)
      allow(true)
      expect(spots() == A.all and technology("player").researched and not locked("player"), "switched on again, whoever had the technology has it")
      return 1
    end,
  }
  return {["hot-springs-setting"] = setting, ["hot-springs"] = steps, ["hot-springs-boiler"] = boiler, ["hot-springs-map"] = map, ["hot-springs-none"] = none}
end
