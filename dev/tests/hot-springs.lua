-- Hot springs: tap, warm engine and warm pool in one chain, what stops them, what they are used before, and that
-- nothing gets more out of a spring. Walking up to one needs a player: try it in the game.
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
    c.tap = put(TAP, x + 0.5, 0.5) -- its pipe leaves to the north at x + 1.5
    c.engine = put(ENGINE, x + 1.5, -3.5, {quality = extra.quality})
    if not extra.open then c.pool = put(POOL, x + 1.5, -9.5) end
    c.sink, c.pole = load(x - 1.5, -4.5, kw)
    return c
  end

  local steps =
  {
    function()
      surface = lab_surface("hot-springs")
      local force = game.forces.player
      local technology = force.technologies["solarpunk-hot-springs"]
      expect(technology.prerequisites["fluid-handling"], "comes after Fluid handling")
      for _, name in pairs{TAP, ENGINE, POOL} do expect(not force.recipes[name].enabled, name, "is locked at the start") end
      force.technologies["fluid-handling"].research_recursive()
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
  return {["hot-springs"] = steps, ["hot-springs-boiler"] = boiler}
end
