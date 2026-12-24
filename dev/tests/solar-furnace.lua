-- Solar kilns and furnaces: they smelt in step with the sunlight, rest in the dark, and take turns under a weak sun.
return function(say, expect, lab_surface)
  local KILN, FURNACE = "solarpunk-solar-kiln", "solarpunk-solar-furnace"
  local WINDOW = 30000 -- ticks: 100 turns of 5 seconds
  local C = {}

  local function put(surface, name, x, y)
    local furnace = surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
    furnace.destructible = false -- Fulgora's lightning
    return furnace
  end
  local function feed(furnace)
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
      return 70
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
      return 70
    end,
    function()
      for _, place in ipairs(C) do
        if place.share == 1 or place.share == 0.2 then
          for _, furnace in pairs(place.list) do expect(not furnace.disabled_by_script, place.label, "works again") end
        end
      end
      return 1
    end,
  }
  return {["solar-furnace"] = steps}
end
