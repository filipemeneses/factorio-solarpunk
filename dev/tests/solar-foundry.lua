-- The solar foundry: the game's foundry on sunlight. It works in step with the sun, goes on at night where there is power and else keeps what is half
-- done, joins the same pipes, and one laid over the other, by hand or by robots, loses nothing.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local OURS, THEIRS, COILS = "solarpunk-solar-foundry", "foundry", "solarpunk-solar-foundry-coils"
  local MELT, CRAFT = "iron-ore-melting", 480 -- ticks: 32 seconds at crafting speed 4
  local WINDOW, SWITCHED = 30000, 130 -- as in solar-furnace.lua
  local C = {}

  local function put(surface, name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    local made = assert(surface.create_entity(spec), name)
    made.destructible = false
    return made
  end
  local function melting(surface, name, x, y, direction, recipe) -- only with a recipe can it be turned
    recipe = recipe or MELT
    game.forces.player.recipes[recipe].enabled = true
    local foundry = put(surface, name, x, y, {recipe = recipe, direction = direction})
    foundry.direction = direction or 0
    return foundry
  end
  local function feed(foundry)
    foundry.insert{name = "iron-ore", count = 100}
    foundry.insert{name = "calcite", count = 2}
    foundry.clear_fluid_inside()
  end
  local function hot(foundry) -- how many pictures of red-hot coils lie over it, each with one of its lenses at rest
    local coils, lenses = 0, 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "animation" and object.target.entity == foundry then
        if object.animation == OURS .. "-heats" then coils = coils + 1 elseif object.animation == OURS .. "-rests" then lenses = lenses + 1 end
      end
    end
    return coils == lenses and coils or coils .. " and " .. lenses
  end
  local function done(foundry) return foundry.products_finished + foundry.crafting_progress end
  local function planet(name)
    local on = game.planets[name].surface or game.planets[name].create_surface()
    on.request_to_generate_chunks({0, 0}, 2)
    on.force_generate_chunk_requests()
    for _, e in pairs(on.find_entities_filtered{area = {{-40, -40}, {40, 40}}}) do if e.type ~= "character" then e.destroy() end end
    local tiles = {}
    for x = -40, 39 do for y = -40, 39 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
    on.set_tiles(tiles)
    on.freeze_daytime, on.daytime = true, 0
    return on
  end
  local function engineer(surface, at)
    local player = game.players[1]
    if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
    player.teleport(at, surface)
    if not player.character then player.create_character() end
    player.clear_items_inside()
    return player
  end
  local function spots(foundry)
    local all = {}
    for i = 1, foundry.fluids_count do
      for _, pipe in pairs(foundry.get_fluid_box_pipe_connections(i)) do
        all[#all + 1] = string.format("%s %.1f %.1f", pipe.flow_direction, pipe.position.x - foundry.position.x, pipe.position.y - foundry.position.y)
      end
    end
    table.sort(all)
    return table.concat(all, ", ")
  end
  local function count(surface, item, area)
    local all = 0
    for _, e in pairs(surface.find_entities_filtered{area = area}) do
      if e.type == "item-entity" then all = all + (e.stack.name == item and e.stack.count or 0)
      elseif e.type ~= "character" and e.type ~= "item-request-proxy" then all = all + e.get_item_count(item) end
    end
    return all
  end

  return
  {
    ["solar-foundry"] =
    {
      function()
        local ours, theirs = prototypes.entity[OURS], prototypes.entity[THEIRS]
        expect(ours.get_crafting_speed() == 4 and ours.get_crafting_speed() == theirs.get_crafting_speed(), "as fast as a foundry", ours.get_crafting_speed())
        expect(ours.module_inventory_size == 2, "module slots", ours.module_inventory_size)
        expect(ours.void_energy_source_prototype and not ours.electric_energy_source_prototype, "it takes power")
        expect(serpent.line(ours.crafting_categories, {sortkeys = true}) == serpent.line(theirs.crafting_categories, {sortkeys = true}), "makes something else")
        expect(ours.fast_replaceable_group == theirs.fast_replaceable_group, "in another group")
        expect(ours.effect_receiver.base_effect.productivity == theirs.effect_receiver.base_effect.productivity, "gives another share of metal")

        -- On every planet, as much as the sun pays for. None on a platform.
        C.places = {}
        for name, share in pairs{nauvis = 1, vulcanus = 1, gleba = 0.5, fulgora = 0.2, aquilo = 0.01} do
          local surface = planet(name)
          local place = {name = name, share = share, surface = surface, list = {}}
          for i = 0, 4 do
            place.list[i + 1] = melting(surface, OURS, i * 7 - 13.5, 0.5)
            if name == "aquilo" then
              put(surface, "heat-interface", i * 7 - 10.5, 0.5).set_heat_setting{temperature = 1000, mode = "exactly"}
            end
          end
          C.places[#C.places + 1] = place
        end
        C.frozen = melting(game.planets.aquilo.surface, OURS, 0.5, 20.5)
        local platform = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
        platform.apply_starter_pack()
        local floor = {}
        for x = -20, 20 do for y = 10, 30 do floor[#floor + 1] = {name = "space-platform-foundation", position = {x, y}} end end
        platform.surface.set_tiles(floor)
        local function fits(name) return platform.surface.can_place_entity{name = name, position = {0.5, 20.5}, force = "player", build_check_type = defines.build_check_type.manual} end
        expect(fits(THEIRS), "a foundry stands on a platform")
        expect(not fits(OURS), "without air it can't stand")

        -- The same pipes, whichever way they are turned.
        local lab, seen = lab_surface("solar-foundry-pipes"), {}
        for i, direction in ipairs{0, 4, 8, 12} do
          for j, mirroring in ipairs{false, true} do
            local a, b = melting(lab, OURS, i * 10, j * 10, direction, "molten-iron-from-lava"), melting(lab, THEIRS, i * 10, j * 10 + 30, direction, "molten-iron-from-lava")
            a.mirroring, b.mirroring = mirroring, mirroring
            expect(spots(a) == spots(b) and a.direction == direction, "pipes at", direction, mirroring, ":", spots(a), "instead of", spots(b))
            seen[spots(a)] = true
          end
        end

        expect(table_size(seen) >= 4, "the pipes turn with it", table_size(seen))

        -- No beacon, no smoke. The foundry beside it feels and does both.
        game.map_settings.pollution.enabled = true
        C.smoke = {[OURS] = lab_surface("solar-foundry-clean"), [THEIRS] = lab_surface("solar-foundry-smoke")}
        for name, surface in pairs(C.smoke) do
          put(surface, "electric-energy-interface", 0, -10)
          put(surface, "substation", 4, -6)
          local beacon = put(surface, "beacon", 0.5, -5.5)
          beacon.insert{name = "speed-module", count = 2}
          C[name] = melting(surface, name, 0.5, 0.5)
        end
        C.till = game.tick + WINDOW
        return 1
      end,
      function()
        for _, place in ipairs(C.places) do for _, foundry in pairs(place.list) do feed(foundry) end end
        for _, foundry in pairs{C[OURS], C[THEIRS], C.frozen} do feed(foundry) end
        if game.tick < C.till then return 300, true end
        return 1
      end,
      function()
        for _, place in ipairs(C.places) do
          local worked = 0
          for _, foundry in pairs(place.list) do worked = worked + done(foundry) / 1.5 * CRAFT / WINDOW / #place.list end -- what comes for nothing counts as made
          say(place.name, "worked", worked, "of the time for", place.share)
          expect(math.abs(worked - place.share) < 0.03, place.name, "worked", worked, "for", place.share)
        end
        expect(done(C.frozen) == 0 and C.frozen.frozen, "it freezes on Aquilo without heat")
        expect(C[OURS].speed_bonus == 0, "a beacon reaches it", C[OURS].speed_bonus)
        expect(C[THEIRS].speed_bonus > 0, "the beacon doesn't work, so this shows nothing")
        expect(C[OURS].productivity_bonus == 0.5, "half as much metal again", C[OURS].productivity_bonus)
        local clean, smoke = C.smoke[OURS].get_total_pollution(), C.smoke[THEIRS].get_total_pollution()
        expect(clean == 0 and smoke > 0, "pollution", clean, "against", smoke)
      end,
    },

    -- Where a pole reaches it, it goes on without the sun, for as much power as the game's foundry takes and not a watt more than it needs.
    ["solar-foundry-coils"] =
    {
      function()
        for _, technology in pairs(game.forces.player.technologies) do technology.researched = true end
        local U = prototypes.entity[COILS].get_max_energy_usage()
        expect(math.abs(U - prototypes.entity[THEIRS].get_max_energy_usage()) < 1, "as much power as a foundry", U)
        -- One network for each: how much there is, for its two foundries, and what they are.
        local function net(name, supply, modules, surface, at)
          surface, at = surface or lab_surface("coils-" .. name), at or 0
          local case = {name = name, surface = surface, U = U, at = at}
          if supply then
            case.source = put(surface, "electric-energy-interface", at + 10, -10)
            case.source.electric_buffer_size = supply * U
            case.source.power_production, case.source.power_usage = supply * U, 0
            case.pole = put(surface, "substation", at + 4, -4)
          end
          case.foundry = melting(surface, OURS, at + 0.5, 0.5)
          if modules then case.foundry.insert{name = modules, count = 2} end
          C.nets[name] = case
          return case
        end
        C.nets = {}
        net("plenty", 10)
        net("half", 0.5)
        net("tenth", 0.1)
        net("thrifty", 10, "efficiency-module")
        net("fast", 10, "speed-module-3")
        net("none")
        net("idle", 10).idle = true
        net("day", 10)
        net("gleba", 10, nil, planet("gleba"))
        net("late")
        for name, case in pairs(C.nets) do if name ~= "day" and name ~= "gleba" then case.surface.daytime = 0.5 end end
        return SWITCHED
      end,
      function()
        for _, case in pairs(C.nets) do
          if not case.idle then feed(case.foundry) end
          case.foundry.products_finished = 0
        end
        return 600
      end,
      function()
        C.begun, C.till = game.tick, game.tick + 6000
        for _, case in pairs(C.nets) do case.before, case.drawn, case.looks = done(case.foundry), 0, 0 end
        return 1
      end,
      function()
        for _, case in pairs(C.nets) do
          if not case.idle then feed(case.foundry) end
          local part = case.surface.find_entities_filtered{name = COILS}[1]
          case.drawn, case.looks = case.drawn + (part.disabled_by_script and 0 or math.min(part.power_usage, part.energy) / case.U), case.looks + 1
        end
        if game.tick < C.till then return 10, true end
        return 1
      end,
      function()
        -- worked: the share of the time it melted. drew: the power it took, against a foundry at work.
        local WANT =
        {
          plenty = {1, 1}, half = {0.5, 0.5}, tenth = {0.1, 0.1}, thrifty = {1, 0.4}, fast = {2, 2.4}, none = {0, 0}, idle = {0, 0}, day = {1, 0},
          gleba = {1, 0.5}, late = {0, 0},
        }
        for name, want in pairs(WANT) do
          local case = C.nets[name]
          local worked, drew = (done(case.foundry) - case.before) / 1.5 * CRAFT / (game.tick - C.begun), case.drawn / case.looks
          say(name, "worked", worked, "drew", drew)
          expect(math.abs(worked - want[1]) < 0.05 * math.max(1, want[1]), name, "worked", worked, "for", want[1])
          expect(math.abs(drew - want[2]) < 0.05 * math.max(1, want[2]), name, "drew", drew, "for", want[2])
        end
        local function says(name) local s = C.nets[name].foundry.custom_status return s and s.label[1] or "" end
        expect(says("none") == "solarpunk.waiting-for-sunlight-or-power", "without power it waits", says("none"))
        expect(says("plenty") == "" and C.nets.plenty.foundry.status == defines.entity_status.working, "with power it works", says("plenty"))
        expect(says("idle") == "" and C.nets.idle.foundry.status == defines.entity_status.item_ingredient_shortage, "without ore it says so", C.nets.idle.foundry.status)
        for name, glows in pairs{plenty = 1, half = 1, tenth = 1, thrifty = 1, fast = 1, none = 0, idle = 0, day = 0} do
          expect(hot(C.nets[name].foundry) == glows, name, "has red-hot coils while they draw power, and only then", hot(C.nets[name].foundry))
        end
        local used = C.nets.plenty.pole.electric_network_statistics.get_input_count(COILS)
        expect(used > 0, "the network's statistics know of it", used)
        for _, case in pairs(C.nets) do
          expect(case.surface.get_total_pollution() == 0, case.name, "is clean at night too")
        end

        -- A pole comes to one at night, another loses its.
        local late, plenty = C.nets.late, C.nets.plenty
        put(late.surface, "electric-energy-interface", 10, -10)
        put(late.surface, "substation", 4, -4)
        plenty.pole.destroy()
        return 660
      end,
      function()
        local late, plenty = C.nets.late.foundry, C.nets.plenty.foundry
        expect(late.status == defines.entity_status.working and not late.custom_status, "wakes once a pole is there")
        expect(plenty.disabled_by_script and plenty.custom_status.label[1] == "solarpunk.waiting-for-sunlight-or-power", "rests once its pole is gone")
        expect(hot(late) == 1 and hot(plenty) == 0, "one's coils are red hot, the other's have cooled", hot(late), hot(plenty))
        C.rested = done(plenty)
        return 600
      end,
      function()
        local late, plenty, none = C.nets.late, C.nets.plenty, C.nets.none
        expect(done(plenty.foundry) == C.rested, "and keeps what is half done")

        -- One hidden part to each foundry, always under it.
        local function parts(surface) return surface.find_entities_filtered{name = COILS} end
        expect(late.foundry.teleport({-20.5, 10.5}, nil, true), "moved")
        local at = parts(late.surface)
        expect(#at == 1 and at[1].position.x == -20.5 and at[1].position.y == 10.5, "its part comes along", #at)
        none.surface.clone_area{source_area = {{-5, -5}, {5, 5}}, destination_area = {{15, -5}, {25, 5}}}
        expect(#none.surface.find_entities_filtered{name = OURS} == 2, "cloned")
        plenty.foundry.destroy()
        return 60
      end,
      function()
        local none, plenty = C.nets.none.surface, C.nets.plenty.surface
        local x = {}
        for _, part in pairs(none.find_entities_filtered{name = COILS}) do x[#x + 1] = part.position.x end
        table.sort(x)
        expect(#x == 2 and x[1] == 0.5 and x[2] == 20.5, "one part for each after cloning", serpent.line(x))
        expect(#plenty.find_entities_filtered{name = COILS} == 0, "the part goes with its foundry")
      end,
    },

    -- What is half done at nightfall waits for the morning, with its fluids.
    ["solar-foundry-night"] =
    {
      function()
        C.surface = lab_surface("solar-foundry-night")
        C.foundry = melting(C.surface, OURS, 0.5, 0.5)
        C.cast = melting(C.surface, OURS, 10.5, 0.5, 0, "casting-steel")
        C.cast.insert_fluid{name = "molten-iron", amount = 900}
        C.foundry.insert{name = "iron-ore", count = 100}
        C.foundry.insert{name = "calcite", count = 2}
        return 240
      end,
      function()
        expect(C.foundry.status == defines.entity_status.working and not C.foundry.custom_status, "works by day")
        C.surface.daytime = 0.5
        return SWITCHED
      end,
      function()
        for _, foundry in pairs{C.foundry, C.cast} do
          expect(foundry.disabled_by_script and foundry.custom_status.label[1] == "solarpunk.waiting-for-sunlight-or-power", "waits for the sun")
        end
        -- By night too, one can be laid over the other. Where there is power, both go to work.
        local surface = C.surface
        put(surface, "electric-energy-interface", 30, -10)
        put(surface, "substation", 26, -6) -- out of reach of the two that rest
        C.awake, C.asleep = melting(surface, OURS, 20.5, 0.5), melting(surface, THEIRS, 28.5, 0.5)
        for _, foundry in pairs{C.awake, C.asleep} do foundry.insert{name = "iron-ore", count = 100} foundry.insert{name = "calcite", count = 2} end
        expect(C.awake.disabled_by_script, "a new one rests at night, until its coils have power")
        local function lay(name, over)
          return assert(surface.create_entity{name = name, position = over.position, force = "player", fast_replace = true, spill = false, raise_built = true}, name)
        end
        C.awake, C.asleep = lay(THEIRS, C.awake), lay(OURS, C.asleep)
        C.half, C.plates, C.iron = C.foundry.crafting_progress, C.cast.get_item_count("steel-plate"), C.cast.get_fluid_count("molten-iron")
        expect(C.half > 0.4 and C.half < 0.9, "half done", C.half)
        expect(C.plates > 0 and C.iron > 0, "some steel is cast, some iron is left", C.plates, C.iron)
        return 1200
      end,
      function()
        expect(C.foundry.crafting_progress == C.half and C.foundry.products_finished == 0, "it rests", C.foundry.crafting_progress, C.half)
        expect(C.cast.get_item_count("steel-plate") == C.plates and C.cast.get_fluid_count("molten-iron") == C.iron, "nothing is cast at night")
        expect(not C.awake.disabled_by_script and not C.awake.custom_status and done(C.awake) >= 1, "a foundry over a resting one works", done(C.awake))
        expect(not C.asleep.disabled_by_script and not C.asleep.custom_status and done(C.asleep) >= 1, "a solar one over a foundry goes on", done(C.asleep))
        C.surface.daytime = 0
        return SWITCHED + math.ceil((1 - C.half) * CRAFT)
      end,
      function()
        expect(not C.foundry.disabled_by_script and not C.foundry.custom_status, "wakes")
        expect(C.foundry.products_finished == 1, "finishes what it began", C.foundry.products_finished, C.foundry.crafting_progress)
        expect(C.foundry.get_fluid_count("molten-iron") == 500 and C.foundry.bonus_progress >= 0.5 and C.foundry.bonus_progress < 0.6,
          "and half of another for nothing", C.foundry.bonus_progress)
        expect(C.cast.get_item_count("steel-plate") > C.plates, "casts again")
      end,
    },

    -- One laid over the other keeps recipe, fluids and work, by hand and by robots, both ways. Four modules find two slots and two hands.
    ["solar-foundry-swap"] =
    {
      function()
        local surface = lab_surface("solar-foundry-swap")
        C.surface = surface
        for _, technology in pairs(game.forces.player.technologies) do technology.researched = true end
        put(surface, "electric-energy-interface", 0, 14)
        for _, x in pairs{-20, -4, 12, 28} do put(surface, "substation", x, 6) end
        C.spots = {}
        for i, way in ipairs{{THEIRS, OURS, "hand"}, {OURS, THEIRS, "hand"}, {THEIRS, OURS, "robots"}, {OURS, THEIRS, "robots"}} do
          local x = i * 16 - 35.5
          local foundry = melting(surface, way[1], x, 0.5, 4)
          foundry.insert{name = "iron-ore", count = 100}
          foundry.insert{name = "calcite", count = 2}
          foundry.insert_fluid{name = "molten-iron", amount = 80}
          foundry.get_module_inventory().insert{name = "productivity-module", count = 4}
          C.spots[i] = {x = x, from = way[1], to = way[2], how = way[3], old = foundry, modules = foundry.get_item_count("productivity-module")}
        end
        return 200
      end,
      function()
        local surface = C.surface
        put(surface, "roboport", 4, 12).insert{name = "construction-robot", count = 20}
        local chest = put(surface, "storage-chest", 8.5, 9.5)
        for i, spot in ipairs(C.spots) do
          spot.done, spot.iron = done(spot.old), spot.old.get_item_count("iron-ore")
          expect(spot.done > 0.2, spot.from, "has begun", spot.done)
          if spot.how == "hand" then
            local player = engineer(surface, {spot.x, 5})
            player.cursor_stack.set_stack{name = spot.to, count = 1, quality = "rare"}
            expect(player.can_build_from_cursor{position = {spot.x, 0.5}, direction = 4}, spot.to, "fits over a", spot.from)
            player.build_from_cursor{position = {spot.x, 0.5}, direction = 4}
            spot.new = surface.find_entity({name = spot.to, quality = "rare"}, {spot.x, 0.5})
            expect(spot.new and not spot.old.valid, "swapped by hand", spot.from)
            spot.kept = spot.new.get_module_inventory().get_item_count("productivity-module")
            expect(spot.kept + player.get_item_count("productivity-module") == spot.modules, "modules kept", spot.kept, "in hand", player.get_item_count("productivity-module"), "of", spot.modules)
            expect(player.get_item_count(spot.from) == 1, "the old one is in the bag")
            spot.now = done(spot.new)
          else
            chest.insert{name = spot.to, count = 1, quality = "rare"}
            expect(spot.old.order_upgrade{target = {name = spot.to, quality = "rare"}, force = "player"}, spot.from, "can be marked")
          end
        end
        C.chest = chest
        return 900
      end,
      function()
        for _, spot in ipairs(C.spots) do
          spot.new = spot.new or C.surface.find_entity({name = spot.to, quality = "rare"}, {spot.x, 0.5})
          expect(spot.new, spot.how, "made a", spot.to)
          local recipe = spot.new.get_recipe()
          expect(recipe and recipe.name == MELT and spot.new.direction == 4, spot.how, spot.from, "keeps its recipe and its side")
          if spot.now then expect(math.abs(spot.now - spot.done) < 0.01, spot.from, "keeps its work", spot.done, spot.now) end
          expect(done(spot.new) + (spot.now and 0 or 0.01) >= math.min(1, spot.done), spot.from, "goes on", spot.done, done(spot.new))
          expect(spot.new.get_fluid_count("molten-iron") >= 80, spot.from, "keeps its iron", spot.new.get_fluid_count("molten-iron"))
          say(spot.how, spot.from, "to", spot.to, ": modules", spot.modules, "to", spot.new.get_item_count("productivity-module"))
        end
        local lying = count(C.surface, "productivity-module", {{-40, -20}, {40, 40}})
        local by_robots = 0
        for _, spot in ipairs(C.spots) do by_robots = by_robots + (spot.how == "robots" and spot.modules or spot.kept) end
        expect(lying == by_robots, "no module is lost", lying, "of", by_robots)

        -- Recipes are copied from one to the other.
        local a, b = put(C.surface, OURS, -20.5, 20.5), melting(C.surface, THEIRS, -10.5, 20.5)
        a.copy_settings(b)
        expect(a.get_recipe() and a.get_recipe().name == MELT, "takes a foundry's recipe")
        b.set_recipe("casting-steel")
        a.set_recipe("casting-copper")
        b.copy_settings(a)
        expect(b.get_recipe().name == "casting-copper", "and gives its own")
      end,
    },
  }
end
