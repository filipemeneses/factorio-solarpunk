-- The electric launcher: a parcel costs what a rocket's weight costs, a ship's small order goes up in one, different things share it, what is too heavy waits, and nothing
-- makes it cheaper. A player can go up in one. The arm turns at the throw only. The orders are the game's own, so this watches a real one from the request to the hub.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local LAUNCHER, PARCEL = "solarpunk-electric-launcher", "solarpunk-launcher-parcel"
  local MANUAL = defines.build_check_type.manual
  local READY = defines.rocket_silo_status.rocket_ready
  local LIFT = prototypes.entity[LAUNCHER].lift_weight
  local s, ship, launcher, quick, grid, cold, waited, before, parcels

  local function put(on, name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(on.create_entity(spec), name)
  end
  local function clear(on, floor)
    on.request_to_generate_chunks({0, 0}, 2)
    on.force_generate_chunk_requests()
    for _, e in pairs(on.find_entities{{-40, -40}, {40, 40}}) do if e.type ~= "character" then e.destroy() end end
    local tiles = {}
    for x = -40, 39 do for y = -40, 39 do tiles[#tiles + 1] = {name = floor, position = {x, y}} end end
    on.set_tiles(tiles)
  end
  local function want(items)
    local point = ship.hub.get_logistic_point(defines.logistic_member_index.space_platform_hub_requester)
    local section
    for i = 1, point.sections_count do if point.get_section(i).is_manual then section = point.get_section(i) end end
    section = section or point.add_section()
    for i = 1, 10 do section.clear_slot(i) end
    for i, item in ipairs(items) do
      section.set_slot(i, {value = {type = "item", name = item[1], quality = "normal", comparator = "="}, min = item[2], import_from = "nauvis"})
    end
  end
  local function has(name) return ship.hub.get_inventory(defines.inventory.hub_main).get_item_count(name) end
  local function weight_up()
    local sum = 0
    for _, item in pairs(ship.hub.get_inventory(defines.inventory.hub_main).get_contents()) do sum = sum + item.count * prototypes.item[item.name].weight end
    return sum
  end
  local function throws(piece) return s.count_entities_filtered{name = LAUNCHER .. "-throw-" .. piece} end -- the pieces of the throw that are to be seen now
  local function hurry() -- a parcel takes over eight minutes
    if launcher.is_crafting() and launcher.crafting_progress < 0.99 then launcher.crafting_progress = 0.99 end
  end

  return {["electric-launcher"] = {
    function()
      -- "A smaller rocket, not a cheaper one."
      local rocket, silo, parcel = prototypes.recipe["rocket-part"], prototypes.entity["rocket-silo"], prototypes.recipe[PARCEL]
      local share = LIFT / silo.lift_weight
      expect(math.abs(share - 0.2) < 1e-9, "it lifts a fifth of a rocket", share)
      local cost, energy = {}, 0
      for _, part in pairs(parcel.ingredients) do cost[part.name] = part.amount end
      for _, part in pairs(rocket.ingredients) do
        local for_as_much = part.amount * silo.rocket_parts_required * share
        if part.name == "rocket-fuel" then energy = (for_as_much - cost[part.name]) * prototypes.item["rocket-fuel"].fuel_value
        else expect(cost[part.name] >= for_as_much, part.name, "costs as much as in a rocket for the same weight:", cost[part.name], "and", for_as_much) end
      end
      local used = parcel.energy * 60 * prototypes.entity[LAUNCHER].get_max_energy_usage()
      say(string.format("a parcel takes %.1f GJ, for fuel of %.1f GJ", used / 1e9, energy / 1e9))
      expect(used >= energy, "and electricity for the fuel it saves")
      expect(prototypes.entity[LAUNCHER].module_inventory_size == 0, "no modules")
      for effect, allowed in pairs(prototypes.entity[LAUNCHER].allowed_effects or {}) do expect(not allowed, "no beacon changes its", effect) end
      expect(prototypes.item[LAUNCHER].weight <= silo.lift_weight, "a rocket can carry one to another planet")
      expect(#prototypes.entity[LAUNCHER].items_to_place_this == 1, "placed by its item")

      s = game.surfaces.nauvis
      clear(s, "concrete")
      s.freeze_daytime, s.daytime = true, 0
      game.forces.player.technologies["rocket-silo"].research_recursive() -- ships
      game.forces.player.technologies["logistic-system"].research_recursive()
      game.forces.player.recipes[PARCEL].enabled = true
      ship = game.forces.player.create_space_platform{name = "Test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      ship.apply_starter_pack()
      ship.paused = true
      ship.hub.get_inventory(defines.inventory.hub_main).clear() -- what came with it
      local deck = {}
      for x = -8, 8 do for y = 12, 28 do deck[#deck + 1] = {name = "space-platform-foundation", position = {x, y}} end end
      ship.surface.set_tiles(deck)
      local function fits(name) return ship.surface.can_place_entity{name = name, position = {0.5, 20.5}, force = "player", build_check_type = MANUAL} end
      expect(fits("assembling-machine-3"), "there is room on the ship")
      expect(not fits(LAUNCHER), "but it doesn't stand on a ship")

      grid = put(s, "electric-energy-interface", 0, 0)
      grid.power_production = 1e9
      put(s, "substation", 4, 0) put(s, "substation", -14, 0) put(s, "substation", 14, 4) put(s, "roboport", -4, 6).insert{name = "logistic-robot", count = 50}
      for i, name in ipairs{"fast-inserter", "pipe", "small-lamp", "nuclear-reactor", "transport-belt"} do
        put(s, "passive-provider-chest", -12.5 + i, -5.5).insert{name = name, count = name == "nuclear-reactor" and 1 or 400}
      end
      launcher = put(s, LAUNCHER, 10.5, 10.5)
      launcher.use_transitional_requests = true
      for _, part in pairs(parcel.ingredients) do launcher.insert{name = part.name, count = 2 * part.amount} end
      parcels, before = 2, launcher.get_item_count("processing-unit")
      expect(before == 2 * cost["processing-unit"], "it takes in parts for two parcels", before)
      waited = 0
      return 60
    end,
    function()
      hurry()
      waited = waited + 1
      if launcher.rocket_silo_status ~= READY and waited < 60 then return 60, true end
      expect(launcher.rocket_silo_status == READY, "a parcel stands ready")
      return 900
    end,
    function()
      expect(not launcher.is_crafting() and launcher.get_item_count("processing-unit") == before / 2, "it makes no second one while the first waits", launcher.get_item_count("processing-unit"))
      want{{"fast-inserter", 2}, {"nuclear-reactor", 1}}
      waited = 0
      return 60
    end,
    function()
      waited = waited + 1
      if has("fast-inserter") == 0 and waited < 100 then return 30, true end
      say("2 fast inserters asked for:", has("fast-inserter"), "came,", weight_up() / 1000, "kg, after", waited * 30, "ticks")
      expect(has("fast-inserter") >= 2, "what the ship asked for is there", has("fast-inserter"))
      expect(weight_up() <= LIFT, "and no more than a parcel holds", weight_up())
      ship.hub.get_inventory(defines.inventory.hub_main).clear()
      want{{"nuclear-reactor", 1}}
      waited = 0
      return 60
    end,
    function()
      hurry()
      waited = waited + 1
      if launcher.rocket_silo_status ~= READY and waited < 60 then return 60, true end
      expect(launcher.rocket_silo_status == READY, "the second parcel stands ready")
      return 900
    end,
    function()
      expect(launcher.rocket_silo_status == READY, "a reactor is too heavy for it, so it waits")
      want{{"fast-inserter", 1}, {"pipe", 5}, {"small-lamp", 3}}
      waited = 0
      return 60
    end,
    function()
      hurry()
      waited = waited + 1
      if has("small-lamp") == 0 and waited < 160 then return 30, true end
      say("mixed:", has("fast-inserter"), "inserters,", has("pipe"), "pipes,", has("small-lamp"), "lamps")
      expect(has("fast-inserter") >= 1 and has("pipe") >= 5 and has("small-lamp") >= 3, "different things share one parcel")
      expect(launcher.get_item_count("processing-unit") == 0, "made of what two parcels cost")
      want{}
      for _, part in pairs(prototypes.recipe[PARCEL].ingredients) do launcher.insert{name = part.name, count = part.amount} end
      waited = 0
      return 60
    end,
    function()
      hurry()
      waited = waited + 1
      if launcher.rocket_silo_status ~= READY and waited < 60 then return 60, true end
      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({10.5, 17}, s)
      if not player.character then player.create_character() end
      player.clear_items_inside()
      expect(launcher.launch_rocket({type = defines.cargo_destination.station, station = ship.hub}, player.character), "a player gets in")
      waited = 0
      return 60
    end,
    function()
      waited = waited + 1
      local player = game.players[1]
      if not player.hub and waited < 60 then return 60, true end
      expect(player.hub == ship.hub, "and arrives in the ship")

      -- The throw, at every quality at the same pace, and a power cut while it charges.
      quick = put(s, LAUNCHER, 22.5, 10.5, {quality = "legendary"})
      for _, one in ipairs{launcher, quick} do
        for _, part in pairs(prototypes.recipe[PARCEL].ingredients) do one.insert{name = part.name, count = part.amount} end
      end
      return 60
    end,
    function()
      expect(launcher.is_crafting() and quick.is_crafting(), "both pack")
      grid.power_production, grid.energy, grid.electric_buffer_size = 0, 0, 0
      return 30
    end,
    function()
      before = launcher.crafting_progress
      return 120
    end,
    function()
      expect(launcher.crafting_progress == before and before > 0, "without power it stops packing", before)
      grid.electric_buffer_size, grid.power_production = 1e9, 1e9
      waited = 0
      return 60
    end,
    function()
      expect(waited > 0 or launcher.crafting_progress > before, "and goes on with it when the power is back", launcher.crafting_progress)
      for _, one in ipairs{launcher, quick} do if one.is_crafting() and one.crafting_progress < 0.99 then one.crafting_progress = 0.99 end end
      waited = waited + 1
      if (launcher.rocket_silo_status ~= READY or quick.rocket_silo_status ~= READY) and waited < 60 then return 60, true end
      expect(throws(1) + throws(2) + throws(3) == 0, "nothing moves while the parcels wait")
      expect(launcher.launch_rocket{type = defines.cargo_destination.orbit} and quick.launch_rocket{type = defines.cargo_destination.orbit}, "two throws at once")
      return 40
    end,
    function()
      expect(throws(1) == 2 and throws(2) + throws(3) == 0, "both arms set off", throws(1), throws(2), throws(3))
      return 30
    end,
    function()
      launcher.die()
      expect(s.count_entities_filtered{name = LAUNCHER .. "-remnants"} == 1, "remnants")
      return 100
    end,
    function()
      expect(throws(1) == 0 and throws(2) == 1 and throws(3) == 0, "one goes on, the one that was destroyed doesn't", throws(1), throws(2), throws(3))
      return 160
    end,
    function()
      expect(throws(2) == 0 and throws(3) == 1, "until it lets go", throws(2), throws(3))
      return 400
    end,
    function()
      expect(throws(1) + throws(2) + throws(3) == 0 and quick.rocket_silo_status == defines.rocket_silo_status.building_rocket, "and comes to rest")

      -- Aquilo: it stands still without heat.
      local a = game.planets.aquilo.create_surface()
      clear(a, "concrete")
      cold = put(a, LAUNCHER, 0.5, 0.5)
      return 120
    end,
    function()
      expect(cold.frozen, "it freezes on Aquilo")
      for _, planet in pairs{"vulcanus", "gleba", "fulgora"} do
        local on = game.planets[planet].surface or game.planets[planet].create_surface()
        clear(on, "concrete")
        expect(on.can_place_entity{name = LAUNCHER, position = {0.5, 0.5}, force = "player", build_check_type = MANUAL}, "it stands on", planet)
      end
    end,
  }}
end
