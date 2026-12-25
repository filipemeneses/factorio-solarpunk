-- Solar kilns and furnaces: they smelt in step with the sunlight, rest in the dark, and take turns under a weak sun.
return function(say, expect, lab_surface)
  local KILN, FURNACE = "solarpunk-solar-kiln", "solarpunk-solar-furnace"
  local WINDOW = 30000 -- ticks: 100 turns of 5 seconds
  local SWITCHED = 130 -- ticks: a second until the script looks at the sun, and one in which all furnaces follow
  local C = {}

  local function put(surface, name, x, y)
    local furnace = surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
    furnace.destructible = false -- Fulgora's lightning
    return furnace
  end
  local function feed(furnace)
    if furnace.type == "assembling-machine" and not furnace.get_recipe() then furnace.set_recipe("iron-plate") end -- with Krastorio 2
    furnace.get_inventory(defines.inventory.crafter_input).insert{name = "iron-ore", count = 50}
    furnace.get_output_inventory().clear()
  end
  local function add(label, surface, share, heat)
    local place = {label = label, share = share, surface = surface, list = {}}
    for i = 0, 4 do
      place.list[#place.list + 1] = put(surface, KILN, i * 6, 0)
      place.list[#place.list + 1] = put(surface, FURNACE, i * 6 + 0.5, 5.5)
      if heat then
        for _, y in pairs{2.5, 7.5} do
          surface.create_entity{name = "heat-interface", position = {i * 6 + 0.5, y}, force = "player"}.set_heat_setting{temperature = 1000, mode = "exactly"}
        end
      end
    end
    C[#C + 1] = place
    return place
  end

  local steps =
  {
    function()
      for _, share in ipairs{2, 1, 0.5, 0.2, 0.01} do
        local surface = lab_surface("sun-" .. share)
        surface.solar_power_multiplier = share
        add("sun " .. share, surface, math.min(1, share))
      end
      if script.active_mods["space-age"] then
        for name, share in pairs{vulcanus = 1, gleba = 0.5, fulgora = 0.2, aquilo = 0.01} do
          local surface = game.planets[name].surface or game.planets[name].create_surface()
          surface.request_to_generate_chunks({0, 0}, 2)
          surface.force_generate_chunk_requests()
          for _, entity in pairs(surface.find_entities_filtered{area = {{-10, -10}, {40, 20}}}) do entity.destroy() end
          local tiles = {}
          for x = -10, 40 do for y = -10, 20 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
          surface.set_tiles(tiles)
          surface.freeze_daytime, surface.daytime = true, 0
          add(name, surface, share, name == "aquilo")
        end
      end
      C.till = game.tick + WINDOW
      return 1
    end,
    function()
      for _, place in ipairs(C) do for _, furnace in pairs(place.list) do feed(furnace) end end
      if game.tick < C.till then return 300, true end
      return 1
    end,
    function()
      for _, place in ipairs(C) do
        local worked, resting = 0, 0
        for _, furnace in pairs(place.list) do
          worked = worked + furnace.products_finished * 192 / furnace.prototype.get_crafting_speed() / WINDOW / #place.list
          if furnace.disabled_by_script then
            resting = resting + 1
            local status = furnace.custom_status
            expect(status and status.label[1] == "solarpunk.weak-sunlight", place.label, "says why it rests")
          else
            expect(not furnace.custom_status, place.label, "says nothing of its own at work")
          end
        end
        say(place.label, "worked", worked, "of the time for", place.share, "resting now", resting)
        expect(math.abs(worked - place.share) < 0.02, place.label, "worked", worked, "for", place.share)
        if place.share == 1 then expect(resting == 0, place.label, "none rests in full sun", resting) end
        if place.share == 0.2 then expect(resting < #place.list, place.label, "they rest in turns", resting) end
        place.surface.daytime = 0.5
      end
      return SWITCHED
    end,
    function()
      for _, place in ipairs(C) do
        for _, furnace in pairs(place.list) do
          expect(furnace.disabled_by_script, place.label, "rests in the dark")
          expect(furnace.custom_status.label[1] == "solarpunk.waiting-for-sunlight", place.label, "waits for the sun")
        end
        place.surface.daytime = 0
        if place.share == 0.2 then place.surface.solar_power_multiplier = 1000 end -- the sun grows stronger
      end
      return SWITCHED
    end,
    function()
      for _, place in ipairs(C) do
        if place.share == 1 or place.share == 0.2 then
          for _, furnace in pairs(place.list) do expect(not furnace.disabled_by_script, place.label, "works again") end
        end
      end
      return 1
    end,
    -- Many of them don't all switch in one tick, and none is forgotten.
    function()
      local surface = lab_surface("many")
      C.many, C.resting, C.most, C.started = {}, 0, 0, game.tick
      for i = 0, 149 do C.many[i + 1] = put(surface, KILN, i % 15 * 3, math.floor(i / 15) * 3) end
      surface.daytime = 0.5
      return 1
    end,
    function()
      local resting = 0
      for _, furnace in pairs(C.many) do if furnace.disabled_by_script then resting = resting + 1 end end
      C.most, C.resting = math.max(C.most, resting - C.resting), resting
      if game.tick < C.started + SWITCHED then return 1, true end
      say("150 kilns at dusk: at most", C.most, "in one tick")
      expect(resting == 150, "all rest", resting)
      expect(C.most <= 15, "a few at a time", C.most)
      return 1
    end,
    -- Furnaces of up to 0.12.0 had two module slots: each becomes today's, and nothing in it is lost.
    function()
      local OLD, surface = FURNACE .. "-two-modules", lab_surface("two-modules")
      expect(prototypes.entity[FURNACE].module_inventory_size == 1, "one module slot")
      expect((prototypes.entity[KILN].module_inventory_size or 0) == 0, "no module slot in the kiln")
      local function old(x, first, second)
        local furnace = surface.create_entity{name = OLD, position = {x, 0.5}, force = "player"}
        local slots = furnace.get_module_inventory()
        if first then slots[1].set_stack{name = first} end
        if second then slots[2].set_stack{name = second} end
        feed(furnace)
        furnace.get_output_inventory().insert{name = "iron-plate", count = 7}
        furnace.products_finished = 42
        script.raise_script_built{entity = furnace}
        local new = surface.find_entities_filtered{name = FURNACE, position = {x, 0.5}, radius = 1}[1]
        expect(new and not furnace.valid, "swapped at", x)
        expect(new.products_finished == 42 and new.get_item_count("iron-ore") == 50 and new.get_item_count("iron-plate") == 7, "keeps its load at", x)
        return new.get_module_inventory()[1]
      end
      local function lying(x) return surface.find_entities_filtered{type = "item-entity", position = {x, 0.5}, radius = 5} end
      expect(old(0.5, "speed-module", "productivity-module").name == "speed-module", "keeps the first module")
      local left = lying(0.5)
      expect(#left == 1 and left[1].stack.name == "productivity-module" and left[1].to_be_deconstructed(), "the second lies beside it, for robots", #left)
      expect(old(20.5, nil, "speed-module").name == "speed-module" and #lying(20.5) == 0, "a lone second module moves up")
      expect(not old(40.5).valid_for_read and #lying(40.5) == 0, "an empty one stays empty")
      -- one planned in the old version, with a module asked for in each slot
      local plan = {}
      for slot = 0, 1 do plan[slot + 1] = {id = {name = "speed-module"}, items = {in_inventory = {{inventory = defines.inventory.crafter_modules, stack = slot}}}} end
      local ghost = surface.create_entity{name = "entity-ghost", inner_name = OLD, position = {60.5, 0.5}, force = "player"}
      ghost.insert_plan = plan
      ghost.silent_revive{raise_revive = true}
      local new = surface.find_entities_filtered{name = FURNACE, position = {60.5, 0.5}, radius = 1}[1]
      local proxy = new and new.item_request_proxy
      expect(proxy and #proxy.insert_plan == 1 and proxy.insert_plan[1].items.in_inventory[1].stack == 0, "one module asked for", proxy and serpent.line(proxy.insert_plan))
      expect(surface.count_entities_filtered{name = OLD} == 0, "no old ones left")
      return 1
    end,
  }
  return {["solar-furnace"] = steps}
end
