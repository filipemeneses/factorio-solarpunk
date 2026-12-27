-- With Krastorio 2 and Krastorio 2 Spaced Out, or the stand-ins for them in dev/stand-ins: what
-- prototypes/compat/krastorio.lua sets against their numbers. The reasons are in research/krastorio-2.md.
return function(say, expect, lab_surface)
  local wind = require("__solarpunk__.scripts.wind")
  local SPACED_OUT = script.active_mods["Krastorio2-spaced-out"] ~= nil
  local KILN, FURNACE = "solarpunk-solar-kiln", "solarpunk-solar-furnace"
  local entity, recipe, item, fluid = prototypes.entity, prototypes.recipe, prototypes.item, prototypes.fluid
  local C = {}

  local function put(surface, name, x, y, quality)
    local made = surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true, quality = quality}
    expect(made, name, "can't be placed")
    return made
  end
  local function amount(list, name)
    for _, part in pairs(list) do if part.name == name then return part.amount, part.independent_probability or 1 end end
    return 0, 0
  end
  local function close(a, b, slack) return math.abs(a / b - 1) <= (slack or 0.001) end

  -- Joules in what a recipe takes or gives, as fuel.
  local function energy(list)
    local total = 0
    for _, part in pairs(list) do total = total + part.amount * (part.type == "fluid" and fluid or item)[part.name].fuel_value end
    return total
  end

  -- Ours beside the panel and the turbine of the others, each on a network of its own with a sink.
  local function measured(surface, name, x, y, sink, quality)
    local machine = {name = name, entity = put(surface, name, x, y, quality), total = 0}
    if name ~= "solarpunk-sun-lily" and name ~= "solarpunk-wind-pole" then put(surface, "medium-electric-pole", x, y + 3.5) end
    for _, pole in pairs(surface.find_entities_filtered{type = "electric-pole", position = {x, y}, radius = 6}) do
      for _, connector in pairs(pole.get_wire_connectors(true)) do connector.disconnect_all() end
    end
    machine.sink = put(surface, "solarpunk-tests-sink", x, y + sink)
    return machine
  end
  local function empty(list) for _, machine in pairs(list) do machine.sink.energy = 0 end end
  local function read(list, ticks)
    for _, machine in pairs(list) do machine.kw = machine.sink.energy / ticks * 60 / 1000 end
  end

  local function readable(name, piece, keys)
    for _, key in pairs(keys) do
      local text = serpent.line(piece[key])
      expect(text:find(name, 1, true), piece.name, key, "is", text, "without", name)
    end
  end

  local tests =
  {
    ["krastorio-numbers"] = {function()
      -- Names, and the texts that tell other numbers.
      for ours, steel in pairs({["solarpunk-wind-turbine"] = "steel-wind-turbine", ["solarpunk-wind-turbine-2"] = "steel-wind-turbine-2"}) do
        for _, kind in pairs({"entity", "item", "recipe", "technology"}) do readable(steel, prototypes[kind][ours], {"localised_name"}) end
        readable(steel, entity[ours .. "-remnants"], {"localised_name"})
      end
      for _, name in pairs({"solarpunk-daisugi-grove", "solarpunk-charging-post"}) do
        readable(name .. "-krastorio", entity[name], {"localised_description"})
      end

      -- Nothing gains energy on its way from wood to petroleum, and little is lost.
      local digest, refine = recipe["solarpunk-biogas-from-wood"], recipe["solarpunk-petroleum-gas-from-biogas"]
      local wood, gas = energy(digest.ingredients), 12 * fluid["solarpunk-biogas"].fuel_value
      say("wood", wood / 1e6, "MJ to gas", gas / 1e6, "MJ in", digest.energy, "s; gas", energy(refine.ingredients) / 1e6, "MJ to petroleum",
        energy(refine.products) / 1e6, "MJ in", refine.energy, "s")
      expect(gas <= wood and gas > 0.9 * wood, "gas from wood", gas, "of", wood)
      expect(amount(digest.products, "solarpunk-biogas") == 12, "biogas from wood", amount(digest.products, "solarpunk-biogas"))
      local _, chance = amount(digest.products, "kr-fertilizer")
      expect(close(chance, 0.4), "the chance of fertilizer", chance)
      expect(close(12 / digest.energy, 3), "the digester's pace", 12 / digest.energy) -- 3 biogas a second, as everywhere
      local into, out = energy(refine.ingredients), energy(refine.products)
      expect(out <= into and out > 0.9 * into, "petroleum from gas", out, "of", into)

      expect(amount(recipe["solarpunk-daisugi-cutting"].products, "wood") == 16, "wood of a cut", amount(recipe["solarpunk-daisugi-cutting"].products, "wood"))

      -- Glass for the lenses.
      for name, count in pairs({[KILN] = 5, [FURNACE] = 10, ["solarpunk-retrofit-solar-kiln"] = 5,
        ["solarpunk-retrofit-solar-furnace-from-steel-furnace"] = 10, ["solarpunk-retrofit-solar-furnace-from-electric-furnace"] = 10}) do
        expect(amount(recipe[name].ingredients, "kr-glass") == count and amount(recipe[name].ingredients, "copper-plate") == 0, name, "takes glass")
        local back = recipe[name .. "-recycling"]
        if back then expect(amount(back.products, "kr-glass") > 0 and amount(back.products, "copper-plate") == 0, name, "gives its glass back") end
      end

      -- One fertilizer: K2's, which can be thrown as ours was. Nothing that players see makes or takes ours.
      local bag, ours = item["kr-fertilizer"], item["solarpunk-fertilizer"]
      expect(bag.type == "capsule" and serpent.line(bag.capsule_action) == serpent.line(ours.capsule_action), "it is thrown", bag.type)
      expect(ours.hidden and not bag.hidden, "ours is hidden")
      local crushed = recipe["kr-crush-solarpunk-fertilizer"]
      expect(not crushed or crushed.hidden, "and so is what a crusher does with it")
      expect(bag.stack_size == 200, "it is still K2's own", bag.stack_size)
      local seen = {}
      for name, made in pairs(recipe) do
        for _, list in pairs({made.ingredients, made.products}) do
          -- K2 has a hidden recipe for every item there is, to destroy it in a crusher.
          if name ~= "solarpunk-fertilizer-recycling" and name ~= "kr-crush-solarpunk-fertilizer" then expect(amount(list, "solarpunk-fertilizer") == 0, name, "still knows our fertilizer") end
          if name:find("^solarpunk%-") and amount(list, "kr-fertilizer") > 0 then seen[name] = true end
        end
      end
      for _, name in pairs({"solarpunk-biogas-from-wood", "solarpunk-biogas-from-raw-fish", "solarpunk-restoration-flight"}) do expect(seen[name], name, "without fertilizer") end

      -- The solar locomotive: 45% of a locomotive's power and 78% of its speed, its weight and brakes, and a battery that lasts as
      -- long. New, it is no slower than a locomotive on coal, and with all research never as good as one on K2's Fuel.
      local solar, coal = entity["solarpunk-solar-locomotive"], entity["locomotive"]
      expect(close(solar.get_max_energy_usage(), coal.get_max_energy_usage() * 0.45), "its power", solar.get_max_energy_usage() * 60)
      expect(close(solar.get_max_speed(), coal.get_max_speed() * 0.78), "its speed", solar.get_max_speed() / coal.get_max_speed())
      expect(solar.weight == coal.weight and solar.braking_force == coal.braking_force, "weight and brakes")
      local best, fuel, poor = item["solarpunk-solar-locomotive-charge-3"], item["kr-fuel"], item["coal"]
      local pull = 0.45 * best.fuel_acceleration_multiplier / fuel.fuel_acceleration_multiplier
      local speed = 0.78 * best.fuel_top_speed_multiplier / fuel.fuel_top_speed_multiplier
      say("with all research, against a locomotive on Fuel: power", pull, ", speed", speed)
      expect(pull > 0.85 and pull < 0.95 and speed > 0.85 and speed < 0.95, "nine tenths of one on Fuel", pull, speed)
      expect(0.78 > poor.fuel_top_speed_multiplier and 0.45 > 0.85 * poor.fuel_acceleration_multiplier, "about as good as one on coal")
      local lasts = item["solarpunk-solar-locomotive-charge"].fuel_value / solar.get_max_energy_usage() / 60
      expect(close(lasts, 100), "a battery lasts", lasts, "s at full power") -- 40 MJ at 400 kW without K2
      say("solar locomotive", solar.get_max_energy_usage() * 60 / 1000, "kW, battery", item["solarpunk-solar-locomotive-charge"].fuel_value / 1e6, "MJ")
    end},

    -- What smelts pollutes with K2, but not with sunlight. Steel takes two ingredients there.
    ["krastorio-kiln"] =
    {
      function()
        game.map_settings.pollution.enabled = true
        game.forces.player.recipes["steel-plate"].enabled = true
        C = {ours = lab_surface("krastorio-kiln"), theirs = lab_surface("krastorio-smoke")}
        C.list = {put(C.ours, KILN, 0, 0), put(C.ours, FURNACE, 6.5, 0.5)}
        for _, furnace in pairs(C.list) do
          expect(furnace.type == "assembling-machine", furnace.name, "is a", furnace.type)
          expect(#furnace.set_recipe("steel-plate") == 0, "a new one is empty")
          furnace.insert{name = "iron-plate", count = 20}
          furnace.insert{name = "kr-coke", count = 4}
        end
        C.smoke = put(C.theirs, "stone-furnace", 0, 0)
        C.smoke.set_recipe("steel-plate")
        C.smoke.insert{name = "coal", count = 10}
        C.smoke.insert{name = "iron-plate", count = 20}
        C.smoke.insert{name = "kr-coke", count = 4}
        return 60 * 35
      end,
      function()
        for _, furnace in pairs(C.list) do
          local steel = furnace.get_output_inventory().get_item_count("steel-plate")
          expect(steel >= 5, furnace.name, "made steel plates:", steel)
        end
        local ours, theirs = C.ours.get_total_pollution(), C.theirs.get_total_pollution()
        say("pollution of kiln and furnace", ours, "; of a stone furnace", theirs)
        expect(ours == 0, "kiln and furnace pollute", ours)
        expect(theirs > 0, "the stone furnace doesn't, so this shows nothing")
      end,
    },

    -- Its furnaces are assembling machines. One that stood on the ground is still a furnace to the retrofit workbench.
    ["krastorio-retrofit"] =
    {
      function()
        local surface, player = lab_surface("krastorio-retrofit"), game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
        if not player.character then player.create_character() end
        player.clear_items_inside() -- a new player has a stone furnace
        put(surface, "electric-energy-interface", 0, -4)
        put(surface, "substation", 4, -4)
        C = {}
        for i, row in pairs({{"stone-furnace", "solarpunk-retrofit-solar-kiln", KILN},
          {"steel-furnace", "solarpunk-retrofit-solar-furnace-from-steel-furnace", FURNACE},
          {"electric-furnace", "solarpunk-retrofit-solar-furnace-from-electric-furnace", FURNACE}}) do
          local old, bench = put(surface, row[1], -8 + i * 4, 8), put(surface, "solarpunk-retrofit-workbench", -8 + i * 4, 2)
          expect(old.type == "assembling-machine", row[1], "is a", old.type)
          expect(player.mine_entity(old, true) and player.get_item_count(row[1]) == 1, row[1], "is mined")
          game.forces.player.recipes[row[2]].enabled = true
          bench.set_recipe(row[2])
          for _, part in pairs(recipe[row[2]].ingredients) do
            local from = part.name == row[1] and player.remove_item{name = part.name, count = 1} or part.amount
            expect(bench.insert{name = part.name, count = from} == part.amount, row[2], "takes", part.amount, part.name)
          end
          C[i] = {bench = bench, makes = row[3]}
        end
        return 330
      end,
      function()
        for _, row in ipairs(C) do
          expect(row.bench.get_output_inventory().get_item_count(row.makes) == 1, "a workbench made", row.makes)
        end
      end,
    },

    -- The grove comes with the first rainwater collector, and needs no steel.
    ["krastorio-grove"] =
    {
      function()
        local force, surface = game.create_force("krastorio-grove"), lab_surface("krastorio-grove")
        C = {force = force}
        expect(amount(recipe["solarpunk-daisugi-grove"].ingredients, "kr-iron-beam") == 10 and amount(recipe["solarpunk-daisugi-grove"].ingredients, "steel-plate") == 0, "built of iron beams")
        force.technologies["automation"].researched = true
        force.technologies["solarpunk-rainwater-collector"].researched = true
        surface.create_entity{name = "electric-energy-interface", position = {0, -4}, force = force}
        surface.create_entity{name = "substation", position = {4, -4}, force = force}
        local maker = surface.create_entity{name = "assembling-machine-2", position = {0.5, 0.5}, force = force}
        maker.set_recipe("solarpunk-rainwater-collector")
        for _, part in pairs(recipe["solarpunk-rainwater-collector"].ingredients) do maker.insert{name = part.name, count = part.amount} end
        expect(not force.technologies["solarpunk-daisugi-grove"].researched, "not before there is a collector")
        return 1200
      end,
      function()
        expect(C.force.technologies["solarpunk-daisugi-grove"].researched and C.force.recipes["solarpunk-daisugi-grove"].enabled, "the first collector brings the grove")
        expect(not C.force.technologies["steel-processing"].researched, "before steel")
      end,
    },

    -- Tracker and lily against the panels they are made of, over a whole day.
    ["krastorio-sun"] =
    {
      function()
        local surface = lab_surface("krastorio-sun")
        surface.freeze_daytime = false
        local water = {}
        for x = -40, 40 do for y = 20, 45 do water[#water + 1] = {name = "deepwater", position = {x, y}} end end
        surface.set_tiles(water)
        C = {surface = surface, list = {measured(surface, "solar-panel", -30, 0, 2.6), measured(surface, "solarpunk-sunflower-tracker", 0, 0, 2.6),
                                        measured(surface, "solarpunk-sun-lily", 0, 32, 0)}}
        return 120
      end,
      function()
        empty(C.list)
        C.kwh, C.till = {0, 0, 0}, game.tick + C.surface.ticks_per_day
        return 60
      end,
      function()
        for i, machine in ipairs(C.list) do C.kwh[i] = C.kwh[i] + machine.sink.energy end
        empty(C.list)
        if game.tick < C.till then return 60, true end
        local panel, tracker, lily = table.unpack(C.kwh)
        local kw = 60 / C.surface.ticks_per_day / 1000
        say("average kW: panel", panel * kw, ", tracker", tracker * kw, ", lily", lily * kw)
        expect(close(panel * kw, 70, 0.02), "a panel of K2", panel * kw)
        expect(tracker > 1.2 * panel and tracker < 1.5 * panel, "a tracker against a panel", tracker / panel)
        expect(lily > 2.9 * panel, "a lily against its three panels", lily / panel)
      end,
    },
  }
  if not SPACED_OUT then return tests end

  -- Saplings and seed bombs, with Space Age's tree seeding hidden.
  tests["krastorio-saplings"] = {function()
    local force = game.create_force("krastorio-saplings")
    local technology = force.technologies
    expect(prototypes.technology["tree-seeding"].hidden, "tree seeding is hidden, or this shows nothing")
    technology["solarpunk-gardening"].researched = true
    for _, name in pairs({"solarpunk-sapling", "tree-seed"}) do expect(force.recipes[name].enabled, name, "comes with Gardening") end
    local after = technology["solarpunk-seed-bomb"].prerequisites
    expect(after["solarpunk-gardening"] and not after["tree-seeding"], "seed bombs come after Gardening")
    for name, ours in pairs(prototypes.technology) do
      if name:find("^solarpunk%-") and not ours.hidden then
        for before, piece in pairs(ours.prerequisites) do expect(not piece.hidden, name, "waits for the hidden", before) end
      end
    end
  end}

  -- The winds of K2SO. The test planet-wind measures what they give on each planet; here is what is above the rated power, in the
  -- best quality, beside K2SO's own turbine, and where there is no wind.
  tests["krastorio-wind"] =
  {
    function()
      local surface = game.planets["vulcanus"].surface or game.planets["vulcanus"].create_surface()
      surface.request_to_generate_chunks({0, 0}, 4)
      surface.force_generate_chunk_requests()
      for _, there in pairs(surface.find_entities_filtered{area = {{-100, -20}, {100, 20}}}) do if there.type ~= "character" then there.destroy() end end
      local tiles = {}
      for x = -100, 100 do for y = -20, 20 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
      surface.set_tiles(tiles)
      C = {list = {}}
      for i, quality in ipairs({"normal", "legendary"}) do
        for j, name in ipairs({"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2", "solarpunk-wind-pole", "kr-wind-turbine"}) do
          local machine = measured(surface, name, -90 + 100 * (i - 1) + 18 * (j - 1), 0, name == "solarpunk-wind-pole" and 1.5 or 2.6, quality)
          machine.quality = quality
          C.list[#C.list + 1] = machine
        end
      end
      -- The next tick with a full wind.
      local full = game.tick + 600
      while wind.strength(full) < 0.999 do full = full + 60 end
      C.from = full - 1500 -- a turbine full of a second's power takes a while to give it away
      return C.from - game.tick
    end,
    function() -- first what they had saved up
      empty(C.list)
      return 20, game.tick < C.from + 1480
    end,
    function() empty(C.list) return 60 end,
    function()
      read(C.list, 60)
      local times = {normal = 1, legendary = prototypes.quality["legendary"].default_multiplier}
      local RATED = {["solarpunk-wind-turbine"] = 300, ["solarpunk-timber-wind-turbine"] = 300, ["solarpunk-wind-turbine-2"] = 1000, ["solarpunk-wind-pole"] = 30}
      for _, machine in pairs(C.list) do
        local want = RATED[machine.name] and RATED[machine.name] * math.sqrt(80 / 15) or 20 * 80 / 15
        say(machine.quality, machine.name, "on Vulcanus", machine.kw, "kW, want", want * times[machine.quality])
        expect(close(machine.kw, want * times[machine.quality], 0.02), machine.quality, machine.name, "gives", machine.kw, "kW")
        if RATED[machine.name] then -- and its tooltip tells it, for the windiest planet
          local told
          for _, field in pairs(entity[machine.name].custom_tooltip_fields) do
            local value = field.quality_values[machine.quality]
            if type(field.name[2]) == "table" and field.name[2][1] == "solarpunk.output-in-strong-wind" then
              told = tonumber(value[2]) * (value[3][1] == "si-prefix-symbol-mega" and 1000 or 1)
            end
          end
          expect(told and close(told, want * times[machine.quality], 0.002), machine.quality, machine.name, "tells", told, "kW on Vulcanus")
        end
      end
      -- On a moon without wind, none of them.
      local calm = lab_surface("krastorio-calm")
      for _, name in pairs({"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2", "solarpunk-wind-pole", "solarpunk-weather-vane", "kr-wind-turbine"}) do
        local where = {name = name, position = {0.5, 0.5}, force = "player", build_check_type = defines.build_check_type.manual}
        calm.set_property("rubia-wind-speed", 15)
        expect(calm.can_place_entity(where), name, "stands in a wind")
        calm.set_property("rubia-wind-speed", 0)
        expect(not calm.can_place_entity(where), name, "stands without wind")
      end
      return 1
    end,
  }
  return tests
end
