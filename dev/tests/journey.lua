-- What the mod remembers that a force built and where it went (scripts/journey.lua): the first of each kind with its hour, what takes
-- its place when it is gone, and a game from before.

local BOX, TURBINE = "solarpunk-planter-box", "solarpunk-wind-turbine"

return function(say, expect, lab_surface)
  local C = {}

  local function journey(force) return remote.call("solarpunk-journey", "of", force or "player") end
  local function put(name, x, y, force, surface)
    return (surface or C.surface).create_entity{name = name, position = {x, y}, force = force or "player", raise_built = true}
      or error("can't place " .. name)
  end
  local function kinds(force)
    local list = {}
    for i, place in ipairs(journey(force)) do list[i] = place.kind .. (place.first and "" or "-later") end
    return table.concat(list, " ")
  end
  local function near(a, b, by) return a and b and math.abs(a.x - b.x) <= by and math.abs(a.y - b.y) <= by end

  local tests =
  {
    ["journey-kept"] =
    {
      function()
        C.surface = lab_surface("journey")
        C.surface.request_to_generate_chunks({0, 0}, 9)
        C.surface.force_generate_chunk_requests()
        expect(kinds() == "", "a new game has no journey", kinds())
        return 30
      end,
      function()
        C.box, C.box_tick = put(BOX, -60, -60), game.tick
        C.beside = put(BOX, -50, -60)
        return 30
      end,
      function()
        C.turbine, C.turbine_tick = put(TURBINE, 80.5, 40.5), game.tick
        return 30
      end,
      function()
        C.far, C.far_tick = put(BOX, 60, -100), game.tick
        local places = journey()
        expect(kinds() == "garden turbine", "one of each kind", kinds())
        expect(places[1].tick == C.box_tick and near(places[1], C.box.position, 0.1), "the first garden with its hour", places[1].tick, C.box_tick)
        expect(places[2].tick == C.turbine_tick and near(places[2], C.turbine.position, 0.1), "the first turbine with its hour",
          places[2].tick, C.turbine_tick)
        C.box.destroy()
        C.beside.destroy()
        return 1
      end,
      function()
        local places = journey()
        expect(kinds() == "turbine garden-later", "the oldest garden left takes the place of the first", kinds())
        expect(places[2].tick == C.far_tick and near(places[2], C.far.position, 0.1), "with its own hour", places[2].tick, C.far_tick)

        -- Two forces become one: the older garden of both is the first.
        C.friends = game.create_force("journey-friends")
        C.theirs = put(BOX, 0, 80, C.friends)
        expect(kinds("journey-friends") == "garden" and kinds() == "turbine garden-later", "each force has a journey of its own")
        game.merge_forces("journey-friends", "player")
        return 3
      end,
      function()
        expect(kinds() == "turbine garden-later", "one journey for both", kinds())
        C.far.destroy()
        local places = journey()
        expect(places[2] and near(places[2], C.theirs.position, 0.1), "with the places of both", kinds())

        -- As if the mod had only just learned to remember: what stands, without the hours.
        remote.call("solarpunk-journey", "look_anew")
        places = journey()
        expect(#places == 2, "a game from before", kinds())
        for _, place in pairs(places) do expect(not place.tick, "without the hour", place.kind, place.tick) end
        C.new = put(BOX, -100, 0)
        expect(#journey() == 2, "and one more garden changes nothing", kinds())
        C.gone = lab_surface("journey-gone")
        put(BOX, 0, 0, nil, C.gone)
        game.delete_surface(C.gone)
        return 2
      end,
      function()
        put(BOX, 100, 100) -- compared with the place on the surface that is gone
        C.theirs.destroy()
        C.new.destroy()
        expect(kinds() == "turbine garden-later", "a surface that is gone is passed over", kinds())
        return 1
      end,
    },
  }
  if not script.active_mods["space-age"] then
    -- Without ships the silo of the first rocket stands for them.
    tests["journey-rocket"] =
    {
      function()
        C.surface = lab_surface("journey")
        C.surface.create_entity{name = "electric-energy-interface", position = {12, 0}, force = "player"}
        C.surface.create_entity{name = "substation", position = {8, 0}, force = "player"}
        C.silo = put("rocket-silo", 0.5, 0.5)
        C.silo.rocket_parts = C.silo.prototype.rocket_parts_required
        C.since = game.tick
        return 10
      end,
      function()
        if not C.silo.launch_rocket() and game.tick < C.since + 6000 then return 10, true end
        expect(kinds() == "", "a silo alone is no journey", kinds())
        C.since = game.tick
        return 10
      end,
      function()
        if game.forces.player.rockets_launched == 0 and game.tick < C.since + 6000 then return 10, true end
        local places = journey()
        expect(kinds() == "ship" and places[1].rocket and near(places[1], C.silo.position, 0.1), "the silo of the first rocket", kinds())
        expect(places[1] and places[1].tick and places[1].tick > C.since, "with its hour", places[1] and places[1].tick, C.since)
        return 1
      end,
    }
    return tests
  end

  tests["journey-planets"] =
  {
    function()
      C.surface, C.player = lab_surface("journey"), game.players[1]
      if C.player.controller_type == defines.controllers.cutscene then C.player.exit_cutscene() end -- the crash, without a body to land with
      C.player.teleport({0, 9}, C.surface)
      C.vulcanus, C.gleba = game.planets.vulcanus.create_surface(), game.planets.gleba.create_surface()
      for _, surface in pairs({C.vulcanus, C.gleba}) do
        surface.request_to_generate_chunks({0, 0}, 3)
        surface.force_generate_chunk_requests()
      end
      return 30
    end,
    function()
      C.ship, C.ship_tick = game.forces.player.create_space_platform{name = "Aurora", planet = "nauvis", starter_pack = "space-platform-starter-pack"}, game.tick
      C.ship.apply_starter_pack()
      return 30
    end,
    function()
      C.player.set_controller{type = defines.controllers.remote, surface = C.gleba, position = {0, 0}}
      return 2
    end,
    function()
      C.player.exit_remote_view()
      expect(kinds() == "ship", "to look at a planet is no landing", kinds())
      C.vulcanus_tick = game.tick
      C.player.teleport({12, 7}, C.vulcanus)
      return 30
    end,
    function()
      C.player.teleport({0, 9}, C.surface)
      return 5
    end,
    function()
      C.player.teleport({-20, 3}, C.vulcanus) -- a second visit
      return 5
    end,
    function()
      C.player.teleport({5, 5}, C.gleba)
      return 5
    end,
    function()
      C.player.teleport({0, 9}, C.surface)
      C.ship.space_location = "solar-system-edge"
      C.ship.paused = true
      return 5
    end,
    function()
      C.ship.paused = false
      return 5
    end,
    function()
      local places = journey()
      expect(kinds() == "ship landing landing edge", "the whole journey in its order", kinds())
      expect(places[1].tick == C.ship_tick and places[1].name == "Aurora", "the ship with its hour", places[1].tick, C.ship_tick)
      expect(places[2].surface == C.vulcanus and near(places[2], {x = 12, y = 7}, 1) and places[2].tick == C.vulcanus_tick,
        "the first steps, not the later ones", places[2].x, places[2].y, places[2].tick, C.vulcanus_tick)
      expect(places[4].tick, "the edge with its hour")
      game.delete_surface(C.gleba)
      return 2
    end,
    function()
      expect(kinds() == "ship landing edge", "without a planet that is gone", kinds())
      return 1
    end,
  }
  return tests
end
