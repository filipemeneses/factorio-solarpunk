-- Offshore wind turbines and their substations: where they stand, what they make, and the cables that the script lays: which substation gets
-- which turbine, built in any order, lost, moved, cloned, upgraded, by robots, from blueprints, undone, and for two teams.
return function(say, expect, lab_surface)
  local TURBINE, CABLE, SUBSTATION = "solarpunk-offshore-wind-turbine", "solarpunk-offshore-wind-turbine-cable", "solarpunk-offshore-substation"
  local COPPER, RED = defines.wire_connector_id.pole_copper, defines.wire_connector_id.circuit_red
  local wind = require("__solarpunk__.scripts.wind")
  local quality = script.active_mods["quality"] ~= nil
  local S, D = nil, {}

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(S.create_entity(spec), name)
  end
  local function fits(name, x, y)
    return S.can_place_entity{name = name, position = {x, y}, force = "player", build_check_type = defines.build_check_type.manual}
  end
  local function cable(turbine) return turbine.surface.find_entities_filtered{name = CABLE, position = turbine.position, radius = 0.5}[1] end
  local function net(turbine) local c = cable(turbine) return c and c.electric_network_id end
  local function on(turbine, substation) return turbine.valid and substation.valid and net(turbine) == substation.electric_network_id and not turbine.custom_status end
  local function dark(turbine)
    local said = turbine.custom_status
    return cable(turbine) == nil and not turbine.is_connected_to_electric_network() and said and said.label[1] == "solarpunk.no-offshore-substation"
  end
  local function area(name, x1, y1, x2, y2)
    local tiles = {}
    for x = x1, x2 - 1 do for y = y1, y2 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles)
  end
  -- Every turbine has one hidden pole or none, with one cable, and the script's own list says the same as the wires.
  local function tidy(what)
    local turbines, cables = S.find_entities_filtered{name = TURBINE}, S.find_entities_filtered{name = CABLE}
    local wired = 0
    for _, turbine in pairs(turbines) do
      local found = S.find_entities_filtered{name = CABLE, position = turbine.position, radius = 0.5}
      expect(#found <= 1, what, "one hidden pole at a turbine", #found)
      if found[1] then
        wired = wired + 1
        local to = found[1].get_wire_connector(COPPER, true).connections
        expect(#to == 1 and to[1].target.owner.name == SUBSTATION, what, "one cable, to a substation", #to)
      end
    end
    expect(wired == #cables, what, "no hidden pole without its turbine", wired, #cables)
  end
  local function clear() for _, e in pairs(S.find_entities_filtered{type = {"character"}, invert = true}) do e.destroy() end end

  local steps =
  {
    function()
      S = lab_surface("offshore-wind")
      S.request_to_generate_chunks({0, 0}, 8)
      S.force_generate_chunk_requests()
      area("deepwater", -200, -120, 200, 120)
      area("water", -200, -100, 200, 0)
      area("grass-1", -200, -120, 200, -100) -- the north shore
      area("water-shallow", -200, 60, -160, 100)
      area("solarpunk-pier", -160, 60, -150, 100)

      -- Where they stand.
      for name, half in pairs{[TURBINE] = 4, [SUBSTATION] = 3} do
        expect(fits(name, 0, 0) and fits(name, 100, 50), name, "stands in water and deep water")
        expect(not fits(name, 0, -110), name, "not on land")
        expect(not fits(name, 0, -100 + half) and fits(name, 0, -99 + half), name, "a tile of water to the north, for the shore's edge")
        expect(not fits(name, -180, 80), name, "not where people can wade")
        expect(not fits(name, -155, 80), name, "not on the pier")
        expect(fits(name, -150 + half, 80), name, "right beside the pier")
      end

      -- A turbine by itself, then the substation, then one more turbine. A pole on land joins the substation by itself.
      D.a = put(TURBINE, 0, -60)
      expect(dark(D.a), "a turbine without a substation isn't connected")
      D.sub = put(SUBSTATION, 20, -80)
      expect(on(D.a, D.sub), "a turbine built before the substation")
      D.b = put(TURBINE, 20, -45)
      expect(on(D.b, D.sub), "a turbine built after the substation")
      D.far = put(TURBINE, 20, -39)
      expect(dark(D.far), "none out of reach")
      D.big = put("big-electric-pole", 20, -108)
      expect(D.big.electric_network_id == D.sub.electric_network_id, "a big pole on land joins it by itself")
      D.sinks = {}
      for i = 1, 8 do D.sinks[i] = put("solarpunk-tests-sink", 20, -106) end -- each holds 10 MJ
      -- What it doesn't do: power a machine on the shore, or join a pole that stands beside a turbine.
      local lamp = put("small-lamp", 60.5, -101.5)
      expect(not lamp.is_connected_to_electric_network(), "it powers no machine in its wide reach")
      expect(lamp.electric_network_id == nil or lamp.electric_network_id ~= D.sub.electric_network_id, "nor lends it its network")
      tidy("at first")
      return 240
    end,
    function() for _, sink in pairs(D.sinks) do sink.energy = 0 end return 60 end, -- first what the turbines had saved up
    function() for _, sink in pairs(D.sinks) do sink.energy = 0 end D.tick = game.tick return 60 end,
    function()
      local mw = 0
      for _, sink in pairs(D.sinks) do mw = mw + sink.energy / (game.tick - D.tick) * 60 / 1e6 end
      local want = 0
      for t = D.tick - 60, game.tick - 1 do want = want + 2 * 8 * wind.at_sea(wind.strength(t)) end
      want = want / (game.tick - D.tick + 60)
      say("two turbines deliver", mw, "MW, the wind gives", want)
      expect(math.abs(mw / want - 1) < 0.02, "both turbines' power comes to land", mw, want)
      local least, most, sum = 1, 0, 0
      for t = 1, 20000 do local s = wind.at_sea(wind.strength(t * 601)) least, most, sum = math.min(least, s), math.max(most, s), sum + s end
      say("at sea: least", least, "most", most, "on average", sum / 20000)
      expect(least >= 0.4 - 1e-9 and most <= 1, "at sea the wind stays between 40% and full", least, most)

      -- Nobody can cut the cables by hand: what a player's cutting does is a player's kind of cut.
      D.sub.get_wire_connector(COPPER, true).disconnect_all(defines.wire_origin.player)
      expect(D.sub.electric_network_id ~= D.big.electric_network_id and on(D.a, D.sub), "all wires taken off: the turbines stay")
      D.sub.get_wire_connector(COPPER, true).connect_to(D.big.get_wire_connector(COPPER, true), true)
      D.sub.get_wire_connector(RED, true).connect_to(D.big.get_wire_connector(RED, true), true)
      expect(D.sub.get_wire_connector(RED, true).connection_count == 1, "it takes circuit wires too")

      -- A second one over the same turbines: each has the nearest, and the two stay apart.
      D.sub2 = put(SUBSTATION, 20, -30)
      expect(D.sub2.electric_network_id == D.sub.electric_network_id, "two in reach of each other's wire join as poles do")
      for _, w in pairs{D.sub2.get_wire_connector(COPPER, true)} do w.disconnect_all(defines.wire_origin.player) end
      expect(D.sub2.electric_network_id ~= D.sub.electric_network_id, "until that wire is taken off")
      expect(on(D.a, D.sub), "the one nearer to the first stays") -- 28.3 tiles from it, 36 from the second
      expect(on(D.b, D.sub2) and on(D.far, D.sub2), "those nearer to the second go to it")
      tidy("with two substations")

      -- One is lost: its turbines find the other, or go dark.
      D.sub2.die()
      return 2
    end,
    function()
      expect(S.count_entities_filtered{name = SUBSTATION .. "-remnants"} == 1, "a wreck lies on the water")
      expect(on(D.b, D.sub) and dark(D.far), "its turbines go to the other one in reach, or go dark")
      tidy("after a loss")
      D.sub.destroy()
      return 2
    end,
    function()
      expect(dark(D.a) and dark(D.b) and dark(D.far), "without a substation all are dark")
      expect(S.count_entities_filtered{name = CABLE} == 0, "and no hidden pole is left")
      D.sub = put(SUBSTATION, 20, -80)
      expect(on(D.a, D.sub) and on(D.b, D.sub), "a new one takes them")
      D.b.die()
      D.a.destroy()
      return 2
    end,
    function()
      expect(S.count_entities_filtered{name = CABLE} == 0, "a turbine takes its hidden pole along")
      expect(S.count_entities_filtered{name = TURBINE .. "-remnants"} == 1, "and leaves a wreck on the water")
      return 1
    end,
    function()
      -- Two teams side by side.
      clear()
      local other = game.forces["offshore-rivals"] or game.create_force("offshore-rivals")
      D.sub = put(SUBSTATION, 0, 0)
      D.theirs = put(SUBSTATION, 60, 0, {force = other}) -- out of the wire's reach: the game joins poles of two teams like any others
      D.a = put(TURBINE, 34, 0)
      D.b = put(TURBINE, 26, 0, {force = other})
      expect(on(D.a, D.sub) and on(D.b, D.theirs), "each team's turbine goes to its own substation, though the other's is nearer")
      expect(D.sub.electric_network_id ~= D.theirs.electric_network_id, "and the networks stay apart")
      D.sub.destroy()
      return 2
    end,
    function()
      expect(dark(D.a), "another team's substation doesn't take it")
      game.merge_forces("offshore-rivals", "player")
      return 5
    end,
    function()
      expect(D.b.force.name == "player" and on(D.a, D.theirs) and on(D.b, D.theirs), "when two teams become one, so does their farm")
      tidy("after teams joined")

      -- Built twice, cloned, moved.
      clear()
      D.sub = put(SUBSTATION, -100, -20)
      for i = 0, 2 do D[i] = put(TURBINE, -110 + i * 10, -8) end
      script.raise_script_built{entity = D[0]}
      script.raise_script_built{entity = D.sub}
      tidy("built twice")
      S.clone_area{source_area = {{-120, -30}, {-80, 0}}, destination_area = {{80, -30}, {120, 0}}, clone_tiles = false, clone_decoratives = false}
      local copy = S.find_entity(SUBSTATION, {100, -20})
      expect(copy and S.count_entities_filtered{name = CABLE} == 6, "one hidden pole each after cloning", S.count_entities_filtered{name = CABLE})
      for i = 0, 2 do expect(on(S.find_entity(TURBINE, {90 + i * 10, -8}), copy), "a cloned turbine goes to the cloned substation") end
      tidy("cloned")
      D[1].teleport({100, 4})
      script.raise_script_teleported{entity = D[1], old_position = {-100, -8}, old_surface_index = S.index}
      expect(on(D[1], copy), "a turbine moved by another mod goes to the nearest there")
      D.sub.teleport({-100, 60})
      script.raise_script_teleported{entity = D.sub, old_position = {-100, -20}, old_surface_index = S.index}
      expect(dark(D[0]) and dark(D[2]), "and a substation moved away leaves its turbines")
      tidy("moved")

      -- Landfill and the pier stay out from under them.
      local inventory = game.create_inventory(1)
      for _, tile in pairs{"landfill", "solarpunk-pier"} do
        inventory.insert("blueprint")
        inventory[1].set_blueprint_tiles{{name = tile, position = {0, 0}}}
        for _, at in pairs{{88, -10}, {100, -20}, {100, -40}} do
          inventory[1].build_blueprint{surface = S, force = "player", position = at, build_mode = defines.build_mode.normal}
          local laid = S.count_entities_filtered{name = "tile-ghost", position = at, radius = 3}
          expect(laid == (at[2] == -40 and 1 or 0), tile, "at", at[1], at[2], laid)
        end
        for _, g in pairs(S.find_entities_filtered{name = "tile-ghost"}) do g.destroy() end
        inventory.clear()
      end
      inventory.destroy()
      return 1
    end,
    function()
      -- A blueprint of a farm with its wire to land. The substation is built first, last and in the middle.
      clear()
      put("big-electric-pole", 0, -102)
      put(SUBSTATION, 0, -80)
      put(TURBINE, -10, -68)
      put(TURBINE, 10, -68)
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = S, force = "player", area = {{-15, -104}, {15, -60}}}
      expect(inventory[1].get_blueprint_entity_count() == 4, "no hidden poles in a blueprint", inventory[1].get_blueprint_entity_count())
      for order = 1, 3 do
        local ghosts = inventory[1].build_blueprint{surface = S, force = "player", position = {-146 + order * 36, -84}}
        expect(#ghosts == 4, "four ghosts", #ghosts)
        table.sort(ghosts, function(a, b)
          local function rank(g) return g.ghost_name == SUBSTATION and order * 2 - 1 or g.ghost_name == TURBINE and 2 + (g.position.x > -146 + order * 36 and 2 or 0) or 6 end
          return rank(a) < rank(b)
        end)
        local made = {}
        for _, ghost in pairs(ghosts) do
          local _, entity = ghost.revive{raise_revive = true}
          made[entity.name] = made[entity.name] or {}
          table.insert(made[entity.name], entity)
        end
        local substation = made[SUBSTATION][1]
        for _, turbine in pairs(made[TURBINE]) do expect(on(turbine, substation), "built from a blueprint, order", order) end
        expect(made["big-electric-pole"][1].electric_network_id == substation.electric_network_id, "with its wire to land, order", order)
      end
      -- A farm turned: both look the same from every side, so neither may keep the game from turning it.
      clear()
      put(SUBSTATION, 0, -60)
      put(TURBINE, -10, -48)
      inventory[1].set_stack("blueprint")
      inventory[1].create_blueprint{surface = S, force = "player", area = {{-15, -64}, {5, -42}}}
      for way, offset in pairs{north = {-10, 12}, east = {-12, -10}, south = {10, -12}, west = {12, 10}} do
        local ghosts, made = inventory[1].build_blueprint{surface = S, force = "player", position = {100, 20}, direction = defines.direction[way]}, {}
        expect(#ghosts == 2, "a farm turned", way, "gives", #ghosts, "ghosts")
        for _, ghost in pairs(ghosts) do local _, entity = ghost.revive{raise_revive = true} made[entity.name] = entity end
        local substation, turbine = made[SUBSTATION], made[TURBINE]
        local x, y = turbine.position.x - substation.position.x, turbine.position.y - substation.position.y
        expect(x == offset[1] and y == offset[2] and on(turbine, substation), "a farm turned", way, x, y)
        turbine.rotate() -- the game lets R turn it, though nothing shows (prototypes/quiet-turn.lua)
        expect(on(turbine, substation) and not substation.rotate(), "R changes nothing", way)
        turbine.destroy{raise_destroy = true}
        substation.destroy{raise_destroy = true}
      end
      inventory.destroy()
      return 1
    end,
    function()
      tidy("from blueprints")

      -- Robots build the same, take one down, and put a better one in its place.
      clear()
      put("electric-energy-interface", 0, -112)
      put("substation", 4, -110)
      put("roboport", -4, -110).insert{name = "construction-robot", count = 50}
      D.chest = put("storage-chest", 2.5, -106.5)
      D.chest.insert{name = SUBSTATION, count = 1}
      D.chest.insert{name = TURBINE, count = 2}
      D.chest.insert{name = "repair-pack", count = 20}
      if quality then D.chest.insert{name = SUBSTATION, count = 1, quality = "legendary"} D.chest.insert{name = TURBINE, count = 1, quality = "legendary"} end
      game.forces.player.worker_robots_speed_modifier = 6
      D.player = game.players[1]
      if D.player.controller_type == defines.controllers.cutscene then D.player.exit_cutscene() end
      D.player.set_controller{type = defines.controllers.god}
      D.player.teleport({0, -110}, S)
      for name, at in pairs{[SUBSTATION] = {{0, -90}}, [TURBINE] = {{-10, -80}, {10, -80}}} do
        for _, position in pairs(at) do S.create_entity{name = "entity-ghost", inner_name = name, position = position, force = "player", player = D.player} end
      end
      return 900
    end,
    function()
      local substation = S.find_entity(SUBSTATION, {0, -90})
      D.a, D.b = S.find_entity(TURBINE, {-10, -80}), S.find_entity(TURBINE, {10, -80})
      expect(substation and D.a and D.b, "robots build out there")
      if not (substation and D.a and D.b) then return 1 end
      expect(on(D.a, substation) and on(D.b, substation), "and all is wired")
      D.reach = substation.prototype.get_supply_area_distance(substation.quality) * 10
      expect(D.reach == 40, "it reaches 40 tiles", D.reach)
      D.a.health = 500
      if quality then
        for _, entity in pairs{substation, D.b} do entity.order_upgrade{target = {name = entity.name, quality = "legendary"}, force = "player"} end
      end
      return 900
    end,
    function()
      expect(D.a.health == D.a.max_health, "robots mend a damaged one", D.a.health)
      tidy("by robots")
      if quality then
        local substation, better = S.find_entity({name = SUBSTATION, quality = "legendary"}, {0, -90}), S.find_entity({name = TURBINE, quality = "legendary"}, {10, -80})
        expect(substation and better, "robots put better ones in their place")
        if not (substation and better) then return 1 end
        expect(on(D.a, substation) and on(better, substation), "and all is wired again")
        expect(better.power_production * 60 > 8e6 * wind.at_sea(wind.strength(game.tick - 130)) * 2.3, "a legendary turbine makes 2.5 times as much", better.power_production * 60 / 1e6)
        local out = put(TURBINE, 0, -4) -- 86 tiles away
        expect(on(out, substation), "a legendary substation reaches 90 tiles")
        out.destroy()
        expect(prototypes.entity[SUBSTATION].get_max_wire_distance("legendary") == 60, "and its wire 60", prototypes.entity[SUBSTATION].get_max_wire_distance("legendary"))
        D.substation = substation
      else
        D.substation = S.find_entity(SUBSTATION, {0, -90})
      end
      D.a.order_deconstruction("player")
      return 600
    end,
    function()
      expect(not D.a.valid, "robots take one down")
      tidy("after robots took one down")

      -- By hand, and undone. An item in the hand, as a player builds.
      D.player.teleport({0, -60}, S)
      D.player.cursor_stack.set_stack{name = TURBINE, count = 2}
      expect(D.player.can_build_from_cursor{position = {0, -70}}, "a turbine can be built by hand")
      D.player.build_from_cursor{position = {0, -70}}
      D.hand = S.find_entity(TURBINE, {0, -70})
      expect(D.hand and on(D.hand, D.substation), "one built by hand is wired")
      D.player.cursor_stack.clear()
      D.player.undo_redo_stack.undo()
      return 600
    end,
    function()
      expect(not (D.hand and D.hand.valid), "undone, robots take it down again")
      tidy("after undo")

      -- Pointing at a substation shows its cables, to that player alone, and they go when the mouse does.
      D.extra = S.create_entity{name = TURBINE, position = {0, -70}, force = "player", raise_built = true}
      D.player.selected = D.substation
      return 2, false
    end,
    function()
      local lines = {}
      for _, object in pairs(rendering.get_all_objects("solarpunk")) do if object.type == "line" then lines[#lines + 1] = object end end
      local turbines = S.count_entities_filtered{name = CABLE}
      expect(#lines == turbines and turbines > 0, "as many cables shown as it has turbines", #lines, turbines)
      expect(lines[1] and #lines[1].players == 1, "to the one who points")
      D.extra.destroy() -- its line goes with it, and that must not trouble the others
      D.player.selected = nil
      return 2
    end,
    function()
      local lines = 0
      for _, object in pairs(rendering.get_all_objects("solarpunk")) do if object.type == "line" then lines = lines + 1 end end
      expect(lines == 0, "and none afterwards", lines)
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = true, [4000] = false}) do
          S.set_property("pressure", pressure)
          for _, name in pairs{TURBINE, SUBSTATION} do expect(fits(name, 100, 60) == allowed, name, "at", pressure, "hPa") end
        end
        S.set_property("pressure", 1000)
        -- On Gleba the wind is weaker, at sea too.
        local gleba = game.planets["gleba"].surface or game.planets["gleba"].create_surface()
        S = gleba
        S.request_to_generate_chunks({0, 0}, 2)
        S.force_generate_chunk_requests()
        for _, e in pairs(S.find_entities_filtered{area = {{-30, -30}, {30, 30}}}) do if e.type ~= "character" then e.destroy() end end
        area("gleba-deep-lake", -30, -30, 30, 30)
        local share = script.active_mods["Krastorio2-spaced-out"] and math.sqrt(5 / 15) or 0.6
        local turbine, at = put(TURBINE, 0, 0), wind.at_sea(wind.strength(game.tick))
        expect(math.abs(turbine.power_production * 60 / (8e6 * share * at) - 1) < 1e-6, "on Gleba", turbine.power_production * 60 / 1e6, "MW, want", 8 * share * at)
      end
      return 1
    end,
  }
  -- What they are made of and what their technology takes: with Space Age something from Gleba and from Fulgora, without it nothing new.
  local price =
  {
    function()
      local sa = script.active_mods["space-age"] ~= nil
      local function amounts(parts)
        local all = {}
        for _, part in pairs(parts) do all[part.name] = part.amount end
        return all
      end
      local function same(what, is, want)
        for name, count in pairs(want) do expect(is[name] == count, what, "wants", count, name, "and not", is[name]) end
        for name in pairs(is) do expect(want[name], what, "also wants", name) end
      end
      same("a turbine", amounts(prototypes.recipe[TURBINE].ingredients),
        {["steel-plate"] = 100, ["low-density-structure"] = 10, ["electric-engine-unit"] = 10, ["processing-unit"] = 5, ["carbon-fiber"] = sa and 20 or nil})
      same("a substation", amounts(prototypes.recipe[SUBSTATION].ingredients),
        {["substation"] = 4, ["steel-plate"] = 100, ["processing-unit"] = 5, ["superconductor"] = sa and 20 or nil})
      local technology = prototypes.technology["solarpunk-offshore-wind"]
      local packs = {["automation-science-pack"] = 1, ["logistic-science-pack"] = 1, ["chemical-science-pack"] = 1, ["production-science-pack"] = 1, ["utility-science-pack"] = 1}
      local first = {["solarpunk-wind-turbine-2"] = true, ["production-science-pack"] = true, ["utility-science-pack"] = true}
      if sa then
        for _, planet in pairs({"space", "electromagnetic", "agricultural"}) do packs[planet .. "-science-pack"] = 1 end
        first["carbon-fiber"], first["electromagnetic-science-pack"] = true, true
      end
      same("the technology", amounts(technology.research_unit_ingredients), packs)
      expect(technology.research_unit_count == 300 and technology.research_unit_energy == 3600, "rounds", technology.research_unit_count, technology.research_unit_energy)
      for name in pairs(first) do expect(technology.prerequisites[name], "it doesn't come after", name) end
      expect(table_size(technology.prerequisites) == table_size(first), "it comes after something else too")
      -- A rocket carries as many of each as before 0.29.0.
      for _, name in pairs({TURBINE, SUBSTATION}) do
        local weight = prototypes.item[name].weight
        if sa then expect(math.floor(1e6 / weight) == 5, "a rocket carries", 1e6 / weight, name) end
      end
      return 1
    end,
  }

  return {["offshore-wind"] = steps, ["offshore-price"] = price}
end
