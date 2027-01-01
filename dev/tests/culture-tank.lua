-- The culture tank (prototypes/compat/culture-tank.lua, scripts/culture-tank.lua): what it eats and gives off, that it empties a patch through any one drill and loses no ore, that belts
-- stay pure, when its culture gets better, and that a drill is an ordinary one again without it.
return function(say, expect, lab_surface)
  local TANK, CULTURE = "solarpunk-culture-tank", "solarpunk-mine-culture"
  if not script.active_mods["space-age"] then
    return {["culture-tank-missing"] = {function() -- without Space Age there is none, and nothing of it
      for _, kind in pairs({"entity", "item", "recipe", "technology", "recipe_category", "module_category"}) do
        for name in pairs(prototypes[kind]) do expect(not (name:find("solarpunk", 1, true) and name:find("culture", 1, true)), kind, name, "is there") end
      end
      return 1
    end}}
  end
  local S, C = nil, {}
  local FOOD = "solarpunk-tests-food" -- one lasts for months
  local QUICK = 100 -- how much faster the tests' drills dig, as if through another mod

  local function lab(name)
    S, C = lab_surface(name), {chests = {}, drills = {}}
    S.request_to_generate_chunks({0, 0}, 8)
    S.force_generate_chunk_requests()
  end
  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(S.create_entity(spec), name)
  end
  local function field(name, x1, y1, x2, y2, amount)
    local all = 0
    for x = x1, x2 do for y = y1, y2 do
      S.create_entity{name = name, position = {x + 0.5, y + 0.5}, amount = amount}
      all = all + amount
    end end
    return all
  end
  local function power() put("electric-energy-interface", 0, -60) put("substation", 3, -60) end
  -- A drill on void power with a chest behind it that never fills.
  local function drill(x, y, name)
    local d = put(name or "electric-mining-drill", x + 0.5, y + 0.5)
    local pole = S.find_entities_filtered{name = "substation", position = {x + 2.5, y + 2.5}, radius = 9}[1] or put("substation", x + 3, y + 3)
    put("electric-energy-interface", pole.position.x + 2, pole.position.y)
    local chest = put("solarpunk-tests-store", d.drop_position.x, d.drop_position.y)
    d.local_effect = {speed = QUICK}
    C.drills[#C.drills + 1], C.chests[#C.chests + 1] = d, chest
    return d, chest
  end
  local function tank(x, y, food, culture)
    local t = put(TANK, x + 0.5, y + 0.5)
    t.local_effect = {speed = QUICK * 5} -- so that its culture is all over the patch in a moment
    if culture then expect(t.get_module_inventory().insert{name = CULTURE, quality = culture} == 1, "the culture doesn't go in") end
    if food then expect(t.insert{name = food, count = 1} == 1, "takes no", food) end
    return t
  end
  local function ground(name)
    local sum = 0
    for _, ore in pairs(S.find_entities_filtered{name = name}) do sum = sum + ore.amount end
    return sum
  end
  local function chests(name)
    local sum = 0
    for _, chest in pairs(C.chests) do sum = sum + chest.get_item_count(name) end
    return sum
  end
  local function said(t) return t.custom_status and t.custom_status.label[1] or "" end
  local function near(a, b) return math.abs(a - b) < 1e-4 end
  local function ours(d) return (d.local_effect.speed or 0) - QUICK end
  local function quality_in(t) local stack = t.get_module_inventory()[1] return stack.valid_for_read and stack.quality.name or "none" end

  -- The highlights a player sees now: the size in tiles and the middle of each.
  local function lit()
    local list = {}
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "bitmap" and object.surface == S then list[#list + 1] = {x = object.target.position.x, y = object.target.position.y, w = object.sprite_width, h = object.sprite_height} end
    end
    table.sort(list, function(a, b) return a.x < b.x end)
    return list
  end

  return
  {
    -- Only on a patch or beside it, one to a patch, and what lights up with one in the hand.
    ["culture-tank-placing"] =
    {
      function()
        lab("culture-placing")
        field("iron-ore", 0, 0, 9, 5, 500) -- with a hole, and a tail to the south
        for _, ore in pairs(S.find_entities_filtered{area = {{4, 2}, {6, 4}}, type = "resource"}) do ore.destroy() end
        field("iron-ore", 0, 6, 1, 20, 500)
        field("copper-ore", 24, 0, 40, 5, 500)
        S.create_entity{name = "crude-oil", position = {-19.5, 0.5}, amount = 300000}
        S.create_decoratives{decoratives = {{name = "green-hairy-grass", position = {-10, 1}, amount = 2}}}
        local player = game.players[1]
        C.player = player
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
        return 2
      end,
      function()
        C.player.teleport({0, -3}, S)
        C.player.clear_cursor()
        C.player.cheat_mode = false
        S.request_to_generate_chunks({0, 0}, 4) S.force_generate_chunk_requests()
        C.player.force.chart(S, {{-100, -100}, {100, 100}})
        expect(#lit() == 0, "with an empty hand", #lit(), "are lit")
        C.player.cursor_stack.set_stack{name = TANK, count = 10}
        return 60
      end,
      function()
        local seen = lit()
        expect(#seen == 2, "patches lit", #seen)
        local a, b = seen[1], seen[2]
        -- All of the ore, and two tiles round it. A highlight is as large as its cells of 4 tiles, and what is round them.
        expect(a and a.x - a.w / 2 <= -2 and a.x + a.w / 2 >= 12 and a.y - a.h / 2 <= -2 and a.y + a.h / 2 >= 23, "the iron's is at", a and a.x, a and a.y, a and a.w, a and a.h)
        expect(b and b.x - b.w / 2 <= 22 and b.x - b.w / 2 > 12 and b.x + b.w / 2 >= 43 and b.y - b.h / 2 <= -2 and b.y + b.h / 2 >= 8, "the copper's is at", b and b.x, b and b.y, b and b.w, b and b.h)
        local player = C.player
        local function try(x, y, mode)
          local have = player.cursor_stack.valid_for_read and player.cursor_stack.count or 0
          player.teleport({x, y - 3}, S)
          player.build_from_cursor{position = {x, y}, build_mode = mode}
          local built = S.find_entities_filtered{name = TANK, position = {x, y}, radius = 0.5}[1]
          local ghost = S.find_entities_filtered{ghost_name = TANK, position = {x, y}, radius = 0.5}[1]
          local used = have - (player.cursor_stack.valid_for_read and player.cursor_stack.count or 0)
          expect(used == (built and 1 or 0), "used", used, "at", x, y)
          for _, block in pairs(S.find_entities_filtered{name = "solarpunk-culture-tank-block"}) do block.destroy() end -- as the next tick does
          return built, ghost
        end
        C.try = try
        local undo = player.undo_redo_stack.get_undo_item_count()
        for _, at in pairs({{-9.5, 1.5}, {-19.5, 0.5}, {-4.5, 2.5}, {5.5, -4.5}, {20.5 - 5, 2.5}}) do
          for name, mode in pairs(defines.build_mode) do
            local built, ghost = try(at[1], at[2], mode)
            expect(not built and not ghost, "off the ore at", at[1], at[2], name, "it is", built and "built" or "a ghost")
          end
        end
        expect(player.undo_redo_stack.get_undo_item_count() == undo, "a refused tank can be undone")
        expect(#S.find_decoratives_filtered{area = {{-11, 0}, {-9, 2}}} == 1, "the grass is gone")
        -- Two free tiles between it and the ore are as far as it may be.
        local built = try(-3.5, 2.5)
        expect(built, "not built beside the patch")
        C.first = built
        local second, ghost = try(2.5, 2.5)
        expect(not second and not ghost, "a second one on the same patch")
        _, ghost = try(0.5, 18.5, defines.build_mode.forced)
        expect(not ghost, "the ghost of a second one on the same patch")
        return 90
      end,
      function()
        local seen = lit()
        expect(#seen == 1 and seen[1].x > 20, "after the first is built", #seen, "are lit, the left one at", seen[1] and seen[1].x)
        expect(said(C.first) == "solarpunk.culture-none", "the first one says", said(C.first))
        -- A ghost counts as well, but not for the tank that goes into its own place.
        local _, ghost = C.try(25.5, 2.5, defines.build_mode.forced)
        expect(ghost, "no ghost on the other patch")
        _, ghost = C.try(36.5, 2.5, defines.build_mode.forced)
        expect(not ghost, "a second ghost on the same patch")
        expect(not C.try(36.5, 2.5), "a tank beside its own ghost")
        local built = C.try(25.5, 2.5)
        expect(built, "not built over its ghost")
        C.second = built
        -- Out of a blueprint: the one that goes nowhere disappears, the rest stays.
        local player = C.player
        player.cursor_stack.set_stack{name = "blueprint"}
        player.cursor_stack.set_blueprint_entities{{entity_number = 1, name = TANK, position = {0.5, 0.5}}, {entity_number = 2, name = "iron-chest", position = {4.5, 0.5}}}
        player.build_from_cursor{position = {-30, 0}, build_mode = defines.build_mode.forced}
        local ghosts = S.find_entities_filtered{name = "entity-ghost"}
        expect(#ghosts == 1 and ghosts[1].ghost_name == "iron-chest", "out of the blueprint came", #ghosts, ghosts[1] and ghosts[1].ghost_name)
        player.cursor_stack.clear()
        return 90
      end,
      function()
        expect(#lit() == 0, "with an empty hand again", #lit(), "are lit")
        expect(#S.find_entities_filtered{name = "solarpunk-culture-tank-block"} == 0, "something still stands in the way")
        C.player.teleport({25, -2}, S)
        C.player.update_selected_entity(C.second.position)
        expect(C.player.selected == C.second, "points at", C.player.selected and C.player.selected.name)
        return 2
      end,
      function()
        local seen = lit()
        expect(#seen == 1 and seen[1].x > 20, "pointing at one lights", #seen)
        C.player.update_selected_entity({60, 30})
        return 2
      end,
      function()
        expect(#lit() == 0, "pointing away", #lit(), "are lit")
        -- Once its tank is gone, a patch is free again.
        C.second.destroy()
        C.player.cursor_stack.set_stack{name = TANK, count = 3}
        return 90
      end,
      function()
        expect(#lit() == 1, "with the second tank gone", #lit(), "are lit")
        expect(C.try(36.5, 2.5), "not built on a patch that lost its tank")
        -- Robots build what was planned, even if the ore went meanwhile.
        C.player.cursor_stack.clear()
        local ghost = S.create_entity{name = "entity-ghost", inner_name = TANK, position = {-30.5, 20.5}, force = "player"}
        local _, built = ghost.revive{raise_revive = true}
        expect(built and built.valid and built.name == TANK, "a robot's tank is refused")
        return 90
      end,
      function()
        expect(#lit() == 0, "at the end", #lit(), "are lit")
        return 1
      end,
    },
    -- What it eats: nutrients and nothing else, 3 a minute, from inserters and the feeding mycelium as the biochamber does, and what spoils in it comes out.
    ["culture-tank-food"] =
    {
      function()
        lab("culture-food")
        local function place(x) field("iron-ore", x, 0, x + 9, 5, 5000) drill(x + 2, 2) end
        for i = 0, 3 do place(i * 40) end
        power()
        -- 1: by hand, a few.
        C.hand = tank(5, -3, nil, "normal")
        expect(not C.hand.can_insert("bioflux") and C.hand.insert{name = "bioflux", count = 5} == 0, "takes bioflux")
        expect(not C.hand.can_insert("spoilage"), "takes spoilage")
        expect(C.hand.insert{name = "nutrients", count = 7} == 7, "takes no nutrients")
        -- 2: an inserter brings them and another takes out what spoiled.
        C.auto = tank(45, -3, nil, "normal")
        put("substation", 41, -8) put("electric-energy-interface", 43, -11)
        C.store = put("steel-chest", 42.5, -2.5)
        C.store.insert{name = "nutrients", count = 1000}
        put("inserter", 43.5, -2.5, {direction = defines.direction.west})
        C.bin = put("steel-chest", 48.5, -2.5)
        put("inserter", 47.5, -2.5, {direction = defines.direction.west})
        -- 3: a full stack by hand, more than it can eat in time.
        C.full = tank(85, -3, nil, "normal")
        C.full.insert{name = "nutrients", count = 100}
        -- 4: the feeding mycelium.
        C.fed = tank(125, -3, nil, "normal")
        C.mound = put("solarpunk-feeding-mycelium", 131, -2)
        C.mound.insert{name = "nutrients", count = 100}
        C.rate = {}
        return 200
      end,
      function()
        C.from = C.hand.get_fuel_inventory().get_item_count("nutrients") + C.hand.burner.remaining_burning_fuel / 2e6
        return 3600 / 2
      end,
      function()
        local left = C.hand.get_fuel_inventory().get_item_count("nutrients") + C.hand.burner.remaining_burning_fuel / 2e6
        expect(math.abs(C.from - left - 1.5) < 0.05, "nutrients in half a minute", C.from - left)
        expect(C.hand.status == defines.entity_status.working, "at work it says", C.hand.status)
        C.polls, C.dry = 0, {}
        return 2000
      end,
      function() -- neither the inserter nor the mycelium ever lets it run dry
        C.polls = C.polls + 1
        for name, t in pairs({auto = C.auto, fed = C.fed}) do if t.status ~= defines.entity_status.working then C.dry[name] = (C.dry[name] or 0) + 1 end end
        if C.polls < 220 then return 30, true end
        expect(not next(C.dry), "ran dry:", serpent.line(C.dry))
        return 1
      end,
      function()
        say("by hand", C.hand.status == defines.entity_status.no_fuel and "no fuel" or C.hand.status, "| inserters: in the slot", C.auto.get_fuel_inventory().get_item_count("nutrients"), said(C.auto), "bin", C.bin.get_item_count(),
          "| full", C.full.get_fuel_inventory().get_item_count("nutrients"), "| mycelium", C.fed.get_fuel_inventory().get_item_count("nutrients"), said(C.fed))
        expect(C.hand.status == defines.entity_status.no_fuel, "the one fed by hand says", C.hand.status)
        expect(near(ours(C.drills[1]), 0), "hungry, and its drill is faster by", ours(C.drills[1]))
        for i, t in pairs({C.auto, C.full, C.fed}) do expect(said(t) == "solarpunk.culture-at-work" and near(ours(C.drills[i + 1]), 0.4), "number", i + 1, "says", said(t)) end
        return 18000
      end,
      function()
        local function show(t)
          local text = {}
          for _, name in pairs({"fuel", "burnt_result", "crafter_input", "crafter_output", "crafter_trash"}) do
            local inventory = defines.inventory[name] and t.get_inventory(defines.inventory[name])
            for _, one in pairs(inventory and inventory.get_contents() or {}) do text[#text + 1] = name .. " " .. one.count .. " " .. one.name end
          end
          return table.concat(text, ", ")
        end
        say("later | inserters:", show(C.auto), said(C.auto), "bin", C.bin.get_item_count("spoilage"), "| full:", show(C.full), said(C.full), C.full.status, "| mycelium:", show(C.fed), said(C.fed))
        expect(said(C.auto) == "solarpunk.culture-at-work" or C.store.get_item_count("nutrients") == 0, "with inserters it says", said(C.auto))
        C.before = C.full.insert{name = "nutrients", count = 5}
        return 300
      end,
      function()
        say("after spoiling it takes", C.before, "and says", said(C.full), C.full.status)
        expect(C.before == 5 and said(C.full) == "solarpunk.culture-at-work", "what spoiled blocks it: it takes", C.before, "and says", said(C.full))
        return 1
      end,
    },
    -- Full of what spoiled, it says so and its drills are slow, although the game itself goes on calling it "working". It is back once an inserter takes that out.
    ["culture-tank-rot"] =
    {
      function()
        lab("culture-rot")
        for i = 0, 2 do field("iron-ore", i * 40, 0, i * 40 + 9, 5, 50000) drill(i * 40 + 2, 2) end
        power()
        function C.show(t)
          local text = {}
          for _, name in pairs({"fuel", "burnt_result"}) do
            for _, one in pairs(t.get_inventory(defines.inventory[name]).get_contents()) do text[#text + 1] = name .. " " .. one.count .. " " .. one.name end
          end
          return string.format("says %d / %s, burns %.3f, %s", t.status, said(t), t.burner.remaining_burning_fuel / 2e6, table.concat(text, ", "))
        end
        function C.rot(t)
          local stack = t.get_fuel_inventory()[1]
          if stack.valid_for_read and stack.name == "nutrients" then stack.spoil_tick = game.tick + 1 end
        end
        C.full = tank(5, -3, nil, "normal")
        C.idle = tank(45, -3, nil, nil) -- 2: switched off while its food spoils, as it has no culture
        C.both = tank(85, -3, nil, nil) -- 3: and that until nothing more goes in
        C.step = 0
        return 300
      end,
      function()
        C.step = C.step + 1
        for _, t in pairs({C.full, C.both}) do C.rot(t) end
        if C.step <= 12 then
          if C.step % 2 == 1 then for _, t in pairs({C.full, C.both}) do t.insert{name = "nutrients", count = 50} end end
          if C.step == 1 then C.idle.insert{name = "nutrients", count = 50} elseif C.step == 2 then C.rot(C.idle) end
          return 120, true
        end
        return 1500 -- what it had begun to burn is gone
      end,
      function()
        say("full:", C.show(C.full)) say("idle:", C.show(C.idle)) say("both:", C.show(C.both))
        expect(said(C.full) == "solarpunk.culture-clogged" and near(ours(C.drills[1]), 0), "full of rot it says", said(C.full), "and its drill is faster by", ours(C.drills[1]))
        for _, t in pairs({C.idle, C.both}) do t.get_module_inventory().insert{name = CULTURE} end
        return 200
      end,
      function()
        say("with a culture, idle:", C.show(C.idle)) say("both:", C.show(C.both))
        expect(C.idle.insert{name = "nutrients", count = 5} == 5, "what spoiled while it was off blocks it")
        expect(said(C.both) == "solarpunk.culture-clogged", "full of rot and off before, it says", said(C.both))
        for _, x in pairs({0, 80}) do
          put("substation", x + 1, -8) put("electric-energy-interface", x + 3, -11)
          put("steel-chest", x + 8.5, -2.5)
          local out = put("fast-inserter", x + 7.5, -2.5, {direction = defines.direction.west})
          out.use_filters = true
          out.set_filter(1, "spoilage")
        end
        return 6000
      end,
      function()
        for name, t in pairs({full = C.full, idle = C.idle, both = C.both}) do
          say("emptied,", name, C.show(t))
          expect(t.insert{name = "nutrients", count = 5} == 5, name, "takes no food after it was emptied")
        end
        return 200
      end,
      function()
        for i, t in pairs({C.full, C.idle, C.both}) do
          say("fed again:", C.show(t))
          expect(said(t) == "solarpunk.culture-at-work" and near(ours(C.drills[i]), 0.4), "fed again, number", i, "says", said(t), "and its drill is faster by", ours(C.drills[i]))
        end
        return 1
      end,
    },
    -- Quality modules: they work where a biochamber makes a culture, and nowhere else. Dividing one costs next to nothing, and a recycler would roll the dice again and again.
    ["culture-tank-quality"] =
    {
      function()
        lab("culture-quality")
        local force = game.forces.player
        for _, name in pairs({"uncommon", "rare", "epic", "legendary"}) do force.unlock_quality(name) end
        for name, recipe in pairs(force.recipes) do if name:find("-recycling", 1, true) or name:find(CULTURE, 1, true) then recipe.enabled = true end end
        C.made = {}
        for i = 0, 19 do
          local b = put("biochamber", i % 10 * 5, math.floor(i / 10) * 5)
          b.set_recipe(CULTURE)
          expect(b.get_module_inventory().insert{name = "quality-module-3", quality = "legendary", count = 4} == 4, "takes no quality modules")
          b.local_effect = {speed = 20}
          C.made[#C.made + 1] = b
        end
        local b = put("biochamber", 0, 15)
        b.set_recipe(CULTURE .. "-division")
        expect(b.get_module_inventory().insert{name = "quality-module-3", count = 4} == 0, "dividing takes quality modules")
        expect(not prototypes.recipe[CULTURE .. "-recycling"], "a recycler takes it apart")
        local r = put("recycler", 10, 15)
        r.get_module_inventory().insert{name = "quality-module-3", count = 4}
        expect(r.insert{name = CULTURE, count = 1} == 0, "a recycler takes it")
        expect(r.insert{name = "iron-gear-wheel", count = 1} == 1, "the recycler of this test takes nothing at all")
        C.step, C.all, C.better = 0, 0, 0
        return 1
      end,
      function() -- fed and emptied all the time: a full one stops, and then what lies in it is no fair sample
        C.step = C.step + 1
        for _, b in pairs(C.made) do
          local out = b.get_output_inventory()
          for _, one in pairs(out.get_contents()) do
            expect(one.name == CULTURE, "made", one.name)
            C.all, C.better = C.all + one.count, C.better + (one.quality ~= "normal" and one.count or 0)
          end
          out.clear()
          for name, count in pairs({["iron-bacteria"] = 10, ["copper-bacteria"] = 10, bioflux = 10, nutrients = 20}) do
            count = count - b.get_item_count(name)
            if count > 0 then b.insert{name = name, count = count} end
          end
        end
        if C.step < 120 then return 20, true end
        say(C.all, "cultures,", C.better, "of them better")
        expect(C.all > 1000 and math.abs(C.better / C.all - 0.25) < 0.06, C.better, "of", C.all, "are better, with four modules of 6.2%")
        return 1
      end,
    },
    ["culture-tank"] =
    {
      function()
        local one, reach = prototypes.entity[TANK], {}
        expect(one.module_inventory_size == 1, "slots", one.module_inventory_size)
        local function learn(technology)
          if reach[technology.name] then return end
          reach[technology.name] = true
          for _, before in pairs(technology.prerequisites) do learn(before) end
        end
        learn(prototypes.technology[TANK])
        for _, name in pairs({"agricultural-science-pack", "biochamber", "bacteria-cultivation", "carbon-fiber"}) do expect(reach[name], "opens before", name) end
        expect(prototypes.recipe[CULTURE].allowed_effects.quality, "quality modules don't work on", CULTURE)
        expect(not prototypes.recipe[CULTURE .. "-division"].allowed_effects.quality, "dividing can be raised by modules")
        expect(not prototypes.recipe[CULTURE .. "-recycling"], "a recycler can raise it")

        -- Two fields with two empty tiles between are one patch, and one with four is another. One drill in the corner.
        lab("culture-tank")
        C.all = field("iron-ore", -20, -20, -5, -5, 60) + field("iron-ore", -2, -20, 8, -5, 60)
        C.other = field("iron-ore", 14, -20, 18, -5, 60)
        drill(-19, -19)
        C.tank = tank(-10, -3, FOOD, "normal")
        return 200
      end,
      function()
        C.second = tank(4, -3, FOOD, "normal")
        return 200
      end,
      function()
        expect(said(C.tank) == "solarpunk.culture-at-work", "says", said(C.tank))
        expect(tonumber(C.tank.custom_status.label[2]) == 1, "drills", C.tank.custom_status.label[2])
        expect(said(C.second) == "solarpunk.culture-other", "the second one says", said(C.second))
        expect(near(ours(C.drills[1]), 0.4), "the drill is faster by", ours(C.drills[1]))
        expect(C.second.get_fuel_inventory().get_item_count(FOOD) == 1, "the second one eats")
        return 3600
      end,
      function()
        local ore, dug = ground("iron-ore"), chests("iron-ore")
        say("after 65 s", ore, "in the ground,", dug, "dug, of", C.all + C.other)
        expect(math.abs(ore + dug - C.all - C.other) <= 2, "ore", ore, "dug", dug, "of", C.all + C.other)
        -- Without food it stops, and the drill is as it was.
        C.tank.get_fuel_inventory().clear()
        C.tank.burner.currently_burning = nil
        return 240
      end,
      function()
        expect(C.tank.status == defines.entity_status.no_fuel and said(C.tank) == "", "without food it says", C.tank.status, said(C.tank))
        expect(near(ours(C.drills[1]), 0), "hungry, and the drill is faster by", ours(C.drills[1]))
        C.tank.insert{name = FOOD, count = 1}
        return 240
      end,
      function()
        expect(near(ours(C.drills[1]), 0.4), "fed again, and the drill is faster by", ours(C.drills[1]))
        C.culture = C.tank.get_module_inventory()
        C.culture.clear()
        return 240
      end,
      function()
        expect(said(C.tank) == "solarpunk.culture-none" and C.tank.disabled_by_script, "without a culture it says", said(C.tank))
        expect(near(ours(C.drills[1]), 0), "no culture, and the drill is faster by", ours(C.drills[1]))
        -- The first one goes: the second takes over.
        C.tank.destroy()
        return 600
      end,
      function()
        expect(said(C.second) == "solarpunk.culture-at-work", "the second one takes over and says", said(C.second))
        expect(near(ours(C.drills[1]), 0.4), "with the second one the drill is faster by", ours(C.drills[1]))
        -- A circuit switches it off, and on again.
        local circuit = C.second.get_or_create_control_behavior()
        circuit.circuit_enable_disable = true
        circuit.circuit_condition = {first_signal = {type = "virtual", name = "signal-A"}, comparator = ">", constant = 0}
        local sender = put("constant-combinator", C.second.position.x - 0, C.second.position.y + 4)
        sender.get_wire_connector(defines.wire_connector_id.circuit_red, true).connect_to(C.second.get_wire_connector(defines.wire_connector_id.circuit_red, true))
        C.sender = sender.get_control_behavior()
        return 240
      end,
      function()
        expect(near(ours(C.drills[1]), 0) and said(C.second) == "", "switched off it says", said(C.second), "and the drill is faster by", ours(C.drills[1]))
        C.sender.get_section(1).set_slot(1, {value = {type = "virtual", name = "signal-A", quality = "normal"}, min = 1})
        return 240
      end,
      function()
        expect(near(ours(C.drills[1]), 0.4) and said(C.second) == "solarpunk.culture-at-work", "switched on it says", said(C.second), "and the drill is faster by", ours(C.drills[1]))
        C.second.destroy()
        return 240
      end,
      function()
        expect(near(ours(C.drills[1]), 0), "no tank, and the drill is faster by", ours(C.drills[1]))
        return 1
      end,
    },

    -- It creeps over the patch from the tank, five tiles in the time of one nutrient, however many other tanks there are. Only drills on covered ground are faster, by how much of theirs is covered.
    ["culture-tank-spread"] =
    {
      function()
        lab("culture-spread")
        field("iron-ore", 0, 0, 59, 19, 3000)
        field("iron-ore", 62, 5, 69, 14, 3000) -- two empty tiles between: still the same patch
        for _, x in ipairs({5, 20, 40, 56, 66}) do drill(x, 10) end
        for i = 1, 12 do -- each with a patch of its own
          field("copper-ore", i * 20 - 120, 60, i * 20 - 117, 63, 500)
          tank(i * 20 - 115, 61, FOOD, "normal").local_effect = nil
        end
        C.tank = tank(-2, 10, FOOD, "normal")
        C.tank.local_effect = nil
        C.from, C.reached, C.webs = nil, {}, {"solarpunk-mine-culture-young", "solarpunk-mine-culture-old"}
        return 120
      end,
      function()
        if not C.stop and said(C.tank) ~= "solarpunk.culture-growing" and said(C.tank) ~= "solarpunk.culture-at-work" then return 30, true end
        C.from = C.from or game.tick
        local webs, far = S.find_decoratives_filtered{name = C.webs, area = {{-10, 9}, {80, 12}}}, 0
        for _, web in pairs(webs) do far = math.max(far, web.position.x) end
        C.far = far
        for i, d in ipairs(C.drills) do
          if ours(d) > 0.001 and not C.reached[i] then C.reached[i] = true say(string.format("%4.1f min", (game.tick - C.from) / 3600), "drill", i, "+" .. math.floor(ours(d) * 1000 + 0.5) / 10 .. "%", "webs to", far) end
        end
        if said(C.tank) == "solarpunk.culture-growing" and far >= 30 and not C.stop then -- without food it waits where it is
          C.stop, C.rate = game.tick, (game.tick - C.from) / 60 / (far + 2)
          C.tank.get_fuel_inventory().clear()
          C.tank.burner.currently_burning = nil
          return 600, true
        end
        if C.stop and not C.again then
          C.again = true
          for i, d in ipairs(C.drills) do expect(near(ours(d), 0), "without food drill", i, "is faster by", ours(d)) end
          expect(far <= C.far, "without food it creeps on")
          C.tank.insert{name = FOOD, count = 1}
          return 60, true
        end
        if said(C.tank) == "solarpunk.culture-growing" then return 30, true end
        say(string.format("whole after %.1f min, %.1f s a tile, webs %d", (game.tick - C.from) / 3600, C.rate, #S.find_decoratives_filtered{name = C.webs}))
        expect(C.rate > 3.4 and C.rate < 4.6, "seconds a tile", C.rate)
        return 300
      end,
      function()
        for i, d in ipairs(C.drills) do expect(near(ours(d), 0.4), "in the end drill", i, "is faster by", ours(d)) end
        C.tank.mine()
        return 1200
      end,
      function()
        local left = #S.find_decoratives_filtered{name = C.webs, area = {{-20, -20}, {90, 40}}}
        expect(left == 0, "webs left without a tank", left)
        for i, d in ipairs(C.drills) do expect(near(ours(d), 0), "without the tank drill", i, "is faster by", ours(d)) end
        return 1
      end,
    },
    -- What digging faster is worth beside mining research, modules and the bigger drill: it multiplies with research and adds to modules, and takes as much more ore.
    ["culture-tank-speed"] =
    {
      function()
        lab("culture-speed")
        C.rows, C.level, C.force = {}, 0, game.forces.player
        for i, kind in ipairs({{"electric-mining-drill"}, {"electric-mining-drill", modules = 3}, {"big-mining-drill"}, {"big-mining-drill", modules = 4}}) do
          for k, by in ipairs({0, 0.4, 1}) do
            local x, y = k * 30 - 60, i * 30 - 60
            field("iron-ore", x - 7, y - 7, x + 7, y + 7, 1000000)
            local d, chest = drill(x, y, kind[1])
            d.local_effect = {speed = by}
            if kind.modules then expect(d.get_module_inventory().insert{name = "speed-module-3", count = kind.modules} == kind.modules, "takes no modules") end
            C.rows[#C.rows + 1] = {drill = d, chest = chest, by = by, name = kind[1] .. (kind.modules and " with speed modules" or ""), x = x, y = y}
          end
        end
        return 300
      end,
      function()
        local LEVELS = {0, 10, 100}
        local function ore_of(row)
          local sum = 0
          for _, ore in pairs(S.find_entities_filtered{name = "iron-ore", area = {{row.x - 7, row.y - 7}, {row.x + 8, row.y + 8}}}) do sum = sum + ore.amount end
          return sum
        end
        if C.level > 0 then
          for i, row in ipairs(C.rows) do
            row.out, row.took = (row.chest.get_item_count("iron-ore") - row.had) / 300, (row.ore - ore_of(row)) / 300
            local base = C.rows[i - (i - 1) % 3]
            say("research", LEVELS[C.level], row.name, "+" .. row.by * 100 .. "%:", string.format("%.2f ore/s, %.2f times as much, %.2f/s from the ground", row.out, row.out / base.out, row.took))
            if not row.name:find("modules") then expect(math.abs(row.out / base.out - 1 - row.by) < 0.05, "out of step") end
          end
        end
        C.level = C.level + 1
        if not LEVELS[C.level] then C.force.mining_drill_productivity_bonus = 0 return 1 end
        C.force.mining_drill_productivity_bonus = LEVELS[C.level] / 10
        for _, row in ipairs(C.rows) do row.had, row.ore = row.chest.get_item_count("iron-ore"), ore_of(row) end
        return 18000, true
      end,
    },
    ["culture-tank-level"] =
    {
      function()
        lab("culture-level")
        C.all = field("copper-ore", -10, -10, 9, 9, 40)
        drill(-9, -9)
        C.tank = tank(12, 0, FOOD, "uncommon")
        C.tick = game.tick
        return 500
      end,
      function()
        expect(near(ours(C.drills[1]), 0.52), "faster by", ours(C.drills[1]))
        return 1
      end,
      function()
        if ground("copper-ore") > 0 and game.tick - C.tick < 40000 then return 300, true end
        return 400
      end,
      function()
        say("emptied in", game.tick - C.tick, "ticks:", chests("copper-ore"), "of", C.all)
        expect(ground("copper-ore") == 0 and chests("copper-ore") == C.all, "arrived", chests("copper-ore"), "of", C.all, "left", ground("copper-ore"))
        expect(quality_in(C.tank) == "rare", "the culture is", quality_in(C.tank))
        expect(said(C.tank) == "solarpunk.culture-over" and C.tank.disabled_by_script, "says", said(C.tank))
        expect(near(ours(C.drills[1]), 0), "empty, and the drill is faster by", ours(C.drills[1]))
        -- The same again, but small: 4,000 ore.
        field("copper-ore", 11, 4, 14, 8, 200)
        drill(12, 6)
        return 900
      end,
      function()
        if ground("copper-ore") > 0 and game.tick - C.tick < 60000 then return 300, true end
        return 400
      end,
      function()
        expect(ground("copper-ore") == 0, "left of the small patch", ground("copper-ore"))
        expect(said(C.tank) == "solarpunk.culture-over", "the next patch: says", said(C.tank))
        expect(quality_in(C.tank) == "rare", "a small patch made it", quality_in(C.tank))
        -- New ore on the emptied ground, as the map editor lays it, is a new patch.
        field("copper-ore", -10, -10, 9, 9, 40)
        C.tick = game.tick
        return 1200
      end,
      function()
        expect(said(C.tank) == "solarpunk.culture-at-work" and near(ours(C.drills[1]), 0.64), "filled again: says", said(C.tank), "and the drill is faster by", ours(C.drills[1]))
        return 1
      end,
      function()
        if ground("copper-ore") > 0 and game.tick - C.tick < 40000 then return 300, true end
        return 400
      end,
      function()
        expect(ground("copper-ore") == 0 and quality_in(C.tank) == "epic", "emptied again: left", ground("copper-ore"), "the culture is", quality_in(C.tank))
        return 1
      end,
    },

    -- Iron and copper touch: each drill gets its own, one in the middle both, and one that is told what to dig that. One on bare ground gets what was there.
    ["culture-tank-mixed"] =
    {
      function()
        lab("culture-mixed")
        C.iron, C.copper = field("iron-ore", -20, -10, -1, 9, 30), field("copper-ore", 0, -10, 19, 9, 30)
        C.coal = field("coal", 30, -10, 35, 9, 30)
        drill(-19, -9)
        drill(18, -9)
        local d = drill(-19, 0, "solarpunk-tests-picky-drill")
        d.mining_drill_filter_mode = "whitelist"
        d.set_filter(1, "copper-ore")
        drill(32, 0)
        C.tank = tank(0, 12, FOOD, "normal")
        C.tick = game.tick
        return 600
      end,
      function()
        expect(tonumber(C.tank.custom_status.label[2]) == 3, "drills", said(C.tank), C.tank.custom_status.label[2])
        expect(near(ours(C.drills[4]), 0), "the coal drill next door is faster by", ours(C.drills[4]))
        return 1
      end,
      function()
        if ground("iron-ore") + ground("copper-ore") > 0 and game.tick - C.tick < 40000 then return 300, true end
        return 400
      end,
      function()
        local function in_chest(i) return C.chests[i].get_item_count("iron-ore"), C.chests[i].get_item_count("copper-ore"), C.chests[i].get_item_count("coal") end
        for i = 1, 4 do say("chest", i, in_chest(i)) end
        say("emptied in", game.tick - C.tick, "ticks")
        local i1, c1 = in_chest(1)
        local i2, c2 = in_chest(2)
        local i3, c3 = in_chest(3)
        expect(i1 == C.iron and c1 == 0, "the iron drill", i1, c1)
        expect(i2 == 0 and i3 == 0 and c2 + c3 == C.copper and c3 > 0, "the copper drills", i2, c2, i3, c3)
        return 1
      end,
    },

    -- Ten ores that hold a tank back or that it must leave alone, a hundred drills, a better tank by robots' hands, one that is moved and one that is cloned.
    ["culture-tank-kept"] =
    {
      function()
        lab("culture-kept")
        C.all = field("iron-ore", -30, -30, -1, -1, 200)
        for x = -28, -2, 3 do for y = -28, -2, 5 do drill(x, y) end end
        C.tank = tank(2, -10, FOOD, "normal")
        return 900
      end,
      function()
        expect(tonumber(C.tank.custom_status.label[2] or 0) == #C.drills, "drills", C.tank.custom_status.label[2], "of", #C.drills)
        for i, d in pairs(C.drills) do if not near(ours(d), 0.4) then expect(false, "drill", i, "is faster by", ours(d)) end end
        -- A better tank in its place, as an upgrade does it, keeps the culture and what it has seen.
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
        return 2
      end,
      function()
        local player = game.players[1]
        player.teleport({6, -10}, S)
        player.cursor_stack.set_stack{name = TANK, quality = "rare"}
        expect(player.can_build_from_cursor{position = C.tank.position}, "can't be built over the old one")
        player.build_from_cursor{position = C.tank.position}
        local new = S.find_entities_filtered{name = TANK}
        expect(#new == 1 and new[1].quality.name == "rare", "tanks", #new, new[1].quality.name)
        C.tank = new[1]
        expect(quality_in(C.tank) == "normal", "its culture", quality_in(C.tank))
        expect(C.tank.crafting_speed == 1, "a better tank eats faster", C.tank.crafting_speed)
        return 300
      end,
      function()
        expect(said(C.tank) == "solarpunk.culture-at-work", "the better one says", said(C.tank))
        C.seen = ground("iron-ore") / C.all
        if ground("iron-ore") > 0 and game.tick < 40000 then return 120, true end
        return 400
      end,
      function()
        expect(chests("iron-ore") == C.all, "arrived", chests("iron-ore"), "of", C.all)
        expect(quality_in(C.tank) == "uncommon", "after the upgrade the culture is", quality_in(C.tank))
        -- The patch is empty. It is moved to another one, and a clone of it takes a third.
        field("stone", 20, 10, 25, 15, 400)
        drill(21, 11)
        C.tank.teleport({28.5, 12.5}, nil, true)
        field("coal", 20, 30, 25, 35, 400)
        drill(21, 31)
        C.clone = C.tank.clone{position = {28.5, 32.5}}
        for _, t in pairs({C.tank, C.clone}) do t.local_effect = {speed = QUICK * 5} end -- both begin to spread anew
        return 700
      end,
      function()
        for i, t in pairs({C.tank, C.clone}) do
          expect(said(t) == "solarpunk.culture-at-work", i, "says", said(t))
          expect(near(ours(C.drills[#C.drills - 2 + i]), 0.52), i, "makes its drill faster by", ours(C.drills[#C.drills - 2 + i]))
        end
        -- A drill that is moved away is an ordinary one again.
        local d = C.drills[#C.drills]
        d.teleport({60.5, 31.5}, nil, true)
        expect(near(ours(d), 0), "moved away it is faster by", ours(d))
        return 600
      end,
      function()
        expect(near(ours(C.drills[#C.drills]), 0), "and later by", ours(C.drills[#C.drills]))
        expect(said(C.clone) == "solarpunk.culture-no-drills", "without drills the clone says", said(C.clone))
        game.delete_surface(S)
        return 300
      end,
      function() return 1 end, -- nothing may trip over what is gone
    },

    -- Every ore there is, small fields far apart, one drill at the edge of each: what runs out is emptied, and what never does is left alone.
    ["culture-tank-ores"] =
    {
      function()
        lab("culture-ores")
        C.fields = {}
        local x = -100
        for name, ore in pairs(prototypes.get_entity_filtered{{filter = "type", type = "resource"}}) do
          local solid = not ore.infinite_resource and ore.mineable_properties.products[1].type == "item" -- brine runs out too, but it is a fluid
          local all = solid and field(name, x, -20, x + 7, -13, 30) or field(name, x, -20, x, -20, 300000)
          local digger = ore.resource_category == "hard-solid" and "big-mining-drill" or "electric-mining-drill"
          local d, chest
          if solid then
            d, chest = drill(x + 1, -19, digger)
            if ore.mineable_properties.required_fluid then put("infinity-pipe", d.position.x - 2, d.position.y).set_infinity_pipe_filter{name = ore.mineable_properties.required_fluid, percentage = 1} end
          end
          C.fields[#C.fields + 1] = {name = name, all = all, drill = d, chest = chest, solid = solid, tank = tank(x + 3, -10, FOOD, "normal")}
          x = x + 17
        end
        C.tick = game.tick
        return 1800
      end,
      function()
        for _, f in pairs(C.fields) do if f.solid and ground(f.name) > 0 and game.tick - C.tick < 30000 then return 300, true end end
        return 400
      end,
      function()
        for _, f in pairs(C.fields) do
          local what = said(f.tank)
          if f.solid then
            local got = f.chest.get_inventory(1).get_item_count() -- scrap gives one of many things for each
            say(f.name, got, "of", f.all, what)
            expect(ground(f.name) == 0 and got >= f.all * 0.9, f.name, got, "of", f.all, "left", ground(f.name))
            expect(what == "solarpunk.culture-over", f.name, "says", what)
          else
            say(f.name, what)
            expect(what == "solarpunk.culture-no-ore" and ground(f.name) >= f.all * 0.99, f.name, "says", what)
          end
        end
        return 1
      end,
    },
  }
end
