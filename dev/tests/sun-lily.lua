-- Sun lilies: where they float, the power they give, the cables that wire themselves, landfill and quality.
-- Used by control.lua, which passes its helpers. The game's own rule for deep and shallow water is in the prototype.
local swell = require("__solarpunk__/prototypes/base/swell")

return function(say, expect, lab_surface)
  local N = require("numbers")
  local NAME, POLE, POWER = "solarpunk-sun-lily", "solarpunk-sun-lily-pole", "solarpunk-sun-lily-power"
  local S, D = nil, {}

  local function put(x, y, more)
    local spec = {name = NAME, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return S.create_entity(spec)
  end
  local function pole_of(x, y) return S.find_entity(POLE, {x, y}) end
  local function net(x, y) local p = pole_of(x, y); return p and p.electric_network_id end
  local function fits(x, y) return S.can_place_entity{name = NAME, position = {x, y}, force = "player", build_check_type = defines.build_check_type.manual} end
  local function area(name, x1, y1, x2, y2)
    local tiles = {}
    for x = x1, x2 - 1 do for y = y1, y2 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles)
  end
  local function blueprint(x1, y1, x2, y2)
    local inventory = game.create_inventory(1)
    inventory.insert("blueprint")
    inventory[1].create_blueprint{surface = S, force = "player", area = {{x1, y1}, {x2, y2}}}
    return inventory
  end

  local steps = {
    function()
      S = lab_surface("sun-lily")
      S.request_to_generate_chunks({0, 0}, 5)
      S.force_generate_chunk_requests()
      area("water", -60, -40, 60, 40)
      area("deepwater", 30, 20, 60, 40)
      area("grass-1", -60, -40, 60, -31)  -- the north shore
      area("water-shallow", -60, 30, -40, 40)
      area("solarpunk-pier", -40, 30, -30, 40)

      expect(fits(0, 0) and fits(40, 30), "floats on water and deep water")
      expect(not fits(0, -35), "not on land")
      expect(not fits(0, -30), "not half on the shore")
      expect(not fits(0, -29) and fits(0, -28), "a tile of water to the north, for the shore's edge")
      expect(not fits(-50, 35), "not where people can wade")
      expect(not fits(-35, 35), "not on the pier")

      -- neighbours are out of step
      expect(swell.variation{x = 0, y = 0} ~= swell.variation{x = 6, y = 0}, "the wave runs from lily to lily")

      -- a row out from the shore, and a pole beside the first
      for i = 0, 3 do expect(put(0, -28 + i * 4), "lily", i) end
      D.sink = S.create_entity{name = "solarpunk-tests-sink", position = {0, -32.5}, force = "player"}
      S.create_entity{name = "medium-electric-pole", position = {0.5, -31.5}, force = "player", raise_built = true}
      D.sink.energy = 0
      local shore = S.find_entities_filtered{name = "medium-electric-pole"}[1]
      for i = 0, 3 do expect(net(0, -28 + i * 4) == shore.electric_network_id, "lily", i, "is wired to the shore") end
      put(6, -20)
      expect(net(6, -20) == shore.electric_network_id, "one beside the row joins it")
      expect(not fits(0, -24), "not on another lily")
      return 60
    end,
    function() D.sink.energy = 0; D.tick = game.tick; return 120 end,
    function()
      local kw = D.sink.energy / (game.tick - D.tick) * 60 / 1000
      say("five lilies at noon:", kw, "kW")
      expect(math.abs(kw - 15 * N.panel / 1000) < 10, "as much as three panels each", kw)
      S.daytime = 0.5
      return 10
    end,
    function() D.sink.energy = 0; return 30 end,
    function()
      expect(D.sink.energy == 0, "none at midnight", D.sink.energy)
      S.daytime = 0

      -- mined and destroyed: the pole goes along
      local count = S.count_entities_filtered{name = POLE}
      S.find_entity(NAME, {0, -16}).destroy()
      local second = S.find_entity(NAME, {6, -20})
      D.count = count
      second.die()
      return 5
    end,
    function()
      expect(S.count_entities_filtered{name = POLE} == D.count - 2, "their poles are gone", S.count_entities_filtered{name = POLE})
      expect(S.count_entities_filtered{name = POWER} == D.count - 2, "and their panels", S.count_entities_filtered{name = POWER})
      expect(S.count_entities_filtered{name = NAME .. "-remnants"} == 1, "a wreck is left")

      -- built twice, cloned
      local lily = S.find_entity(NAME, {0, -28})
      script.raise_script_built{entity = lily}
      S.clone_area{source_area = {{-3, -30}, {3, -18}}, destination_area = {{-23, -20}, {-17, -8}}, clone_tiles = false, clone_decoratives = false}
      local lilies, poles = S.count_entities_filtered{name = NAME}, S.count_entities_filtered{name = POLE}
      local panels = S.count_entities_filtered{name = POWER}
      expect(lilies == 6 and poles == 6 and panels == 6, "one pole and one panel each after cloning", lilies, poles, panels)
      expect(net(-20, -18) and net(-20, -18) == net(-20, -10), "the clones are wired")

      -- landfill and the pier stay out from under it
      local inventory = game.create_inventory(1)
      for _, tile in pairs{"landfill", "solarpunk-pier"} do
        inventory.insert("blueprint")
        inventory[1].set_blueprint_tiles{{name = tile, position = {0, 0}}}
        inventory[1].build_blueprint{surface = S, force = "player", position = {0, -20}, build_mode = defines.build_mode.normal}
        inventory[1].build_blueprint{surface = S, force = "player", position = {20, -20}, build_mode = defines.build_mode.normal}
        expect(S.count_entities_filtered{name = "tile-ghost", position = {0, -20}, radius = 3} == 0, tile, "under a lily")
        expect(S.count_entities_filtered{name = "tile-ghost", position = {20, -20}, radius = 3} == 1, tile, "on open water")
        for _, g in pairs(S.find_entities_filtered{name = "tile-ghost"}) do g.destroy() end
        inventory.clear()
      end
      inventory.destroy()

      -- a blueprint of a pole and two lilies, the pole built last
      local plan = blueprint(-2, -32, 2, -23)
      expect(plan[1].get_blueprint_entity_count() == 3, "no hidden poles in a blueprint", plan[1].get_blueprint_entity_count())
      local ghosts = plan[1].build_blueprint{surface = S, force = "player", position = {40, -27}}
      expect(#ghosts == 3, "three ghosts", #ghosts)
      local ends = {}
      for pass = 1, 2 do
        for _, g in pairs(ghosts) do
          if g.valid and (g.ghost_name == NAME) == (pass == 1) then
            local _, made = g.revive{raise_revive = true}
            ends[#ends + 1] = made
          end
        end
      end
      expect(#ends == 3 and ends[3].name == "medium-electric-pole", "all built, the pole last")
      for i = 1, 2 do
        expect(net(ends[i].position.x, ends[i].position.y) == ends[3].electric_network_id, "a pole built by robots is wired to them", i)
      end
      plan.destroy()

      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = true, [4000] = false}) do
          S.set_property("pressure", pressure)
          expect(fits(20, 10) == allowed, "at", pressure, "hPa")
        end
        S.set_property("pressure", 1000)
        local better = put(20, 10, {quality = "legendary"})
        local panel = S.find_entity({name = POWER, quality = "legendary"}, better.position)
        expect(panel and panel.prototype.get_max_energy_production(panel.quality) * 60 > 440000, "legendary makes 2.5 times as much")
      end
      return 5
    end,
    function() return 1 end,
  }
  return {["sun-lily"] = steps}
end
