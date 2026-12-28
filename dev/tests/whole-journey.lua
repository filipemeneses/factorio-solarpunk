-- The end of the journey against everything else that is in the mod: what may take the dome and the sapling up, that nobody's old
-- places never count as a player's first garden or turbine, that a ship with engines from before 0.25.0 is the first ship and grows a
-- tree, and that the tree, its bench and the film don't mind living walls, pocket forests and figures right beside them.

local BENCH, TREE, DOME, SAPLING = "solarpunk-timber-bench", "solarpunk-journey-tree", "solarpunk-garden-dome", "solarpunk-sapling"
local SHOPS = "solarpunk-workshops"
-- What scripts/journey.lua takes for a first garden, a first turbine and, without Space Age, a first ship.
local FIRSTS = {"solarpunk-planter-box", "solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2", "rocket-silo"}

return function(say, expect, lab_surface)
  local C = {}

  local function put(name, x, y, more, surface)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(more or {}) do spec[key] = value end
    return (surface or C.s).create_entity(spec) or error("can't build " .. name)
  end
  local function journey(force) return remote.call("solarpunk-look-back", "journey", force or "player") end
  local function kinds(force)
    local list = {}
    for i, scene in ipairs(journey(force)) do list[i] = scene.kind end
    return table.concat(list, " ")
  end
  local function body()
    local player = game.players[1]
    if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
    if not player.character then player.create_character() end
    return player
  end

  local tests = {}

  -- Nobody's places ---------------------------------------------------------------------------------

  tests["whole-journey-ruins"] =
  {
    function()
      remote.call(SHOPS, "allow", false)
      -- All a place has to do with the journey is the floor of its garden. One with a planter box or a turbine of its own would be the first
      -- garden of every save that was updated after somebody mended it: scripts/journey.lua, look_once.
      local first, count = {}, 0
      for _, name in pairs(FIRSTS) do first[name] = true end
      local plan = remote.call(SHOPS, "plan", 1)
      while plan do
        count = count + 1
        for _, part in pairs(plan.parts) do expect(not first[part.name], plan.name, "holds what counts as a player's first:", part.name) end
        plan = remote.call(SHOPS, "plan", count + 1)
      end
      say(count, "places")
      C.s = lab_surface("whole-journey-ruins")
      remote.call(SHOPS, "place", C.s.index, 1, 0, 0)
      remote.call("solarpunk-look-back", "look_anew")
      expect(kinds() == "", "a journey doesn't begin with a place that is nobody's", kinds())
      for _, belt in pairs(C.s.find_entities_filtered{type = "transport-belt"}) do belt.destroy() end
      C.chest = put("wooden-chest", 0.5, 9.5) -- somebody takes it apart, so the rest is theirs
      return 400
    end,
    function()
      expect(C.s.count_entities_filtered{type = "accumulator", force = "player"} > 0, "it was handed over")
      expect(kinds() == "", "nor with one that was handed over", kinds())
      remote.call("solarpunk-look-back", "look_anew") -- as in a save from before 0.26.0
      expect(kinds() == "", "nor when the mod first looks after that", kinds())
      put("solarpunk-planter-box", 40, 40)
      expect(kinds() == "garden" and journey()[1].x == 40 and journey()[1].first, "but with the first garden that they make", kinds())
      return 1
    end,
  }

  -- Close neighbours --------------------------------------------------------------------------------

  tests["whole-journey-neighbours"] =
  {
    function()
      C.s = lab_surface("whole-journey")
      local s, tiles = C.s, {}
      for x = -40, 40 do for y = -40, 40 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
      s.set_tiles(tiles)
      s.destroy_decoratives{area = {{-40, -40}, {40, 40}}}
      remote.call("solarpunk-gardens", "set_growth_speed", 100)
      C.tree = put(TREE, 0.5, 0.5)
      C.bench = put(BENCH, 0, 6.5, {direction = defines.direction.south})
      put("solarpunk-planter-box", -20, 20)

      -- Living walls all round it, as close as they go, each of them damaged.
      C.walls = {}
      for i = -4, 4 do
        for _, at in pairs{{i, -5}, {-5, i}, {5, i}} do
          local wall = put("solarpunk-living-wall", at[1] + 0.5, at[2] + 0.5)
          wall.damage(50, "enemy", "physical")
          C.walls[#C.walls + 1] = wall
        end
      end
      -- Pocket forests behind them, on three sides.
      C.trees = 0
      for _, at in pairs{{0, -8}, {-8, 0}, {8, 0}} do
        for i = -1, 1 do for j = -1, 1 do
          local ghost = s.create_entity{name = "entity-ghost", inner_name = SAPLING, position = {at[1] + 0.5 + i, at[2] + 0.5 + j}, force = "player", tags = {solarpunk_tree = "tree-04"}}
          local _, planted = ghost.revive{raise_revive = true}
          C.trees = C.trees + 1
        end end
      end
      -- And a figure of every set there is on the ground before the bench.
      C.figures = {}
      for name, entity in pairs(prototypes.get_entity_filtered{{filter = "type", type = "simple-entity-with-owner"}}) do
        if name:find("^solarpunk%-.*figures?$") or name:find("topiary$") then C.figures[#C.figures + 1] = name end
      end
      table.sort(C.figures)
      say("figures", serpent.line(C.figures))
      for i, name in ipairs(C.figures) do put(name, -8.5 + 3 * i, 9.5) end
      return 1300 -- its first flowers open
    end,
    function()
      expect(C.tree.valid and C.tree.graphics_variation == 2, "the tree blooms between them", C.tree.valid and C.tree.graphics_variation)
      local trees = C.s.count_entities_filtered{type = {"tree", "plant"}, position = {0.5, 0.5}, radius = 14}
      expect(trees == C.trees, "every sapling stands", trees, C.trees)
      expect(#C.s.find_decoratives_filtered{name = "solarpunk-forest-floor"} > 20, "the forests come up", #C.s.find_decoratives_filtered{name = "solarpunk-forest-floor"})
      local under = #C.s.find_decoratives_filtered{area = {{-4, -4}, {5, 5}}, name = {"solarpunk-forest-floor", "solarpunk-fern", "solarpunk-mossy-log", "solarpunk-wood-flowers", "solarpunk-wood-mushrooms"}}
      expect(under == 0, "but not in the tree", under)
      local hurt = 0
      for _, wall in pairs(C.walls) do if wall.get_health_ratio() < 1 then hurt = hurt + 1 end end
      say(#C.walls, "walls, not whole:", hurt)
      expect(C.walls[1].health > C.walls[1].max_health - 50, "the walls mend")

      C.player = body()
      C.player.teleport({0, 8.2}, C.s)
      C.s.freeze_daytime = true
      remote.call("solarpunk-timber-bench", "sit", C.player, C.bench)
      return 61
    end,
    function()
      expect(C.player.vehicle, "seated among the figures")
      local state = remote.call("solarpunk-look-back", "state", 1)
      expect(state.asked, "and asked")
      remote.call("solarpunk-look-back", "press", 1)
      expect(remote.call("solarpunk-look-back", "state", 1).film, "the film runs")
      return 900
    end,
    function()
      expect(not remote.call("solarpunk-look-back", "state", 1).film and C.player.controller_type == defines.controllers.character, "and ends")
      expect(C.player.vehicle, "on the bench")
      C.player.set_driving(false, true)
      return 30
    end,
    function()
      expect(not C.player.vehicle and math.abs(C.player.position.y - 8.2) < 0.6, "and one gets up where they stood, between the figures", serpent.line(C.player.position))
      return 1
    end,
  }

  if not script.active_mods["space-age"] then return tests end

  -- Ships -------------------------------------------------------------------------------------------

  local LAUNCHER, PARCEL, EARLY = "solarpunk-electric-launcher", "solarpunk-launcher-parcel", "solarpunk-steam-thruster-early"
  local READY = defines.rocket_silo_status.rocket_ready

  local function ship(name)
    local p = game.forces.player.create_space_platform{name = name, planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    p.apply_starter_pack()
    local tiles = {}
    for x = -14, 24 do for y = -14, 19 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    p.surface.set_tiles(tiles)
    p.paused = true
    return p
  end
  local function has(name) return C.ship.hub.get_inventory(defines.inventory.hub_main).get_item_count(name) end

  tests["whole-journey"] =
  {
    function()
      game.map_settings.asteroids.spawning_rate = 0
      -- The dome and the tree each fill a rocket, so the launcher takes neither. What the tree is made of may go up in parcels.
      local lift, rocket = prototypes.entity[LAUNCHER].lift_weight, prototypes.entity["rocket-silo"].lift_weight
      for _, name in pairs{DOME, TREE} do
        local weight = prototypes.item[name].weight
        expect(weight > lift and weight <= rocket, name, "goes up in a rocket only:", weight / 1000, "kg")
      end
      for _, part in pairs(prototypes.recipe[TREE].ingredients) do
        if part.type == "item" then expect(prototypes.item[part.name].weight <= lift, part.name, "goes up in a parcel", prototypes.item[part.name].weight / 1000) end
      end

      local force = game.forces.player
      force.technologies["rocket-silo"].research_recursive()
      force.technologies["logistic-system"].research_recursive()
      force.recipes[PARCEL].enabled, force.recipes[TREE].enabled = true, true

      -- A ship of a save from before 0.25.0: its engines are early ones. It was there first, and another came after it.
      C.ship = ship("Old Faithful")
      for x = -8, 0, 4 do put(EARLY, x, 17.5, nil, C.ship.surface) end
      C.later = ship("Newer")
      put("solarpunk-steam-thruster", -4, 17.5, nil, C.later.surface)
      expect(kinds() == "ship" and journey()[1].name == "Old Faithful" and journey()[1].tick, "the first ship as it is built", kinds())
      remote.call("solarpunk-look-back", "look_anew") -- and as the mod finds it in an old save
      local found = journey()
      expect(#found == 1 and found[1].name == "Old Faithful" and found[1].first and not found[1].tick, "the first ship of an old save", serpent.line(found[1], {nocode = true}))

      -- The dome aboard it, with its power, and parts for a tree but for the sapling.
      local deck = C.ship.surface
      C.dome = put(DOME, 10.5, 4.5, nil, deck)
      put("electric-energy-interface", 10, -8, nil, deck)
      put("substation", 14, -4, nil, deck)
      for _, part in pairs(prototypes.recipe[TREE].ingredients) do
        if part.type == "fluid" then C.dome.set_fluid(1, {name = part.name, amount = part.amount})
        elseif part.name ~= SAPLING then C.dome.insert{name = part.name, count = part.amount} end
      end

      -- The ship orders a sapling and a second dome, and only the launcher is there to serve it.
      local s = game.surfaces.nauvis
      s.request_to_generate_chunks({0, 0}, 2)
      s.force_generate_chunk_requests()
      for _, e in pairs(s.find_entities{{-40, -40}, {40, 40}}) do if e.type ~= "character" then e.destroy() end end
      local tiles = {}
      for x = -40, 39 do for y = -40, 39 do tiles[#tiles + 1] = {name = "concrete", position = {x, y}} end end
      s.set_tiles(tiles)
      put("electric-energy-interface", 0, 0, nil, s).power_production = 1e9
      put("substation", 4, 0, nil, s) put("substation", 14, 4, nil, s) put("roboport", -4, 6, nil, s).insert{name = "logistic-robot", count = 50}
      put("passive-provider-chest", -10.5, -5.5, nil, s).insert{name = SAPLING, count = 20} -- the game sends a full parcel, which is ten
      put("passive-provider-chest", -8.5, -5.5, nil, s).insert{name = DOME, count = 1}
      put("substation", -14, 0, nil, s)
      C.launcher = put(LAUNCHER, 10.5, 10.5, nil, s)
      C.launcher.use_transitional_requests = true
      for _, part in pairs(prototypes.recipe[PARCEL].ingredients) do C.launcher.insert{name = part.name, count = 2 * part.amount} end
      C.ship.hub.get_inventory(defines.inventory.hub_main).clear()
      local point = C.ship.hub.get_logistic_point(defines.logistic_member_index.space_platform_hub_requester)
      local section = point.add_section()
      for i, name in ipairs{DOME, SAPLING} do
        section.set_slot(i, {value = {type = "item", name = name, quality = "normal", comparator = "="}, min = 1, import_from = "nauvis"})
      end
      C.waited = 0
      return 60
    end,
    function() -- two parcels, the first with the sapling and the second to see whether a dome would go
      if C.launcher.is_crafting() and C.launcher.crafting_progress < 0.99 then C.launcher.crafting_progress = 0.99 end
      C.waited = C.waited + 1
      if (has(SAPLING) == 0 or C.launcher.rocket_silo_status ~= READY) and C.waited < 160 then return 60, true end
      expect(has(SAPLING) >= 1, "the sapling came up", has(SAPLING), "after", C.waited, "s")
      expect(C.launcher.rocket_silo_status == READY, "the next parcel stands ready")
      return 900
    end,
    function()
      expect(has(DOME) == 0 and C.launcher.rocket_silo_status == READY, "and the dome waits for a rocket", has(DOME))
      expect(kinds() == "ship" and journey()[1].name == "Old Faithful", "a parcel is no ship", kinds())
      expect(C.dome.products_finished == 0 and not C.dome.is_crafting(), "nothing grows without a sapling")
      C.ship.hub.get_inventory(defines.inventory.hub_main).remove{name = SAPLING, count = 1}
      C.dome.insert{name = SAPLING, count = 1}
      -- And off past the edge.
      C.ship.space_location = "solar-system-edge"
      C.ship.paused = false
      return 300
    end,
    function()
      expect(C.dome.is_crafting() and C.dome.crafting_progress > 0.005, "the tree grows aboard a ship with early engines", C.dome.crafting_progress, C.dome.status)
      local found = journey()
      expect(kinds() == "ship edge" and found[2].name == "Old Faithful" and found[2].dome, "and the edge is that ship, at its dome", kinds())
      C.dome.crafting_progress = 0.9999
      return 600
    end,
    function()
      expect(C.dome.get_output_inventory().get_item_count(TREE) == 1, "and is done", C.dome.status)
      -- The engines are swapped for new ones: it stays the first ship.
      for _, old in pairs(C.ship.surface.find_entities_filtered{name = EARLY}) do
        C.ship.surface.create_entity{name = "solarpunk-steam-thruster", position = old.position, force = "player", fast_replace = true, spill = false, raise_built = true}
      end
      expect(C.ship.surface.count_entities_filtered{name = EARLY} == 0 and journey()[1].name == "Old Faithful", "with new engines it is still the first")
      return 1
    end,
  }
  return tests
end
