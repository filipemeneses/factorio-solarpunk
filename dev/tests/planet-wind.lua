-- The wind by planet: what each wind machine delivers over an hour, and what the weather vane tells. On Nauvis, and on
-- surfaces that are no planet, the machines must make to the joule what they did before the planets differed.
return function(say, expect, lab_surface)
  local VANE, POLE, ROTOR = "solarpunk-weather-vane", "solarpunk-wind-pole", "solarpunk-wind-pole-rotor"
  local RATED = -- kW in full wind
  {
    ["solarpunk-wind-turbine"] = 300, ["solarpunk-timber-wind-turbine"] = 300, ["solarpunk-wind-turbine-2"] = 1000, [POLE] = 30,
  }
  local SHARES = {nauvis = 1, vulcanus = 1, gleba = 0.6, fulgora = 0.4, aquilo = 0.3}
  local SPACED_OUT = script.active_mods["Krastorio2-spaced-out"] ~= nil
  if SPACED_OUT then -- the square root of its winds, of which Nauvis has 15
    SHARES = {nauvis = 1, vulcanus = math.sqrt(80 / 15), gleba = math.sqrt(5 / 15), fulgora = math.sqrt(35 / 15), aquilo = math.sqrt(30 / 15)}
  end
  local HOUR, SAMPLE = 60 * 60 * 60, 120
  local wind = require("__solarpunk__.scripts.wind")
  local C = {}

  -- The wind up to 0.12.0, written out here so that a change to the mod's own can't hide.
  local function old_wind(tick)
    local seconds = tick / 60
    return math.min(1, math.max(0.1, 0.55 + 0.25 * math.sin(seconds * 2 * math.pi / 600)
      + 0.15 * math.sin(seconds * 2 * math.pi / 217 + 1.3) + 0.10 * math.sin(seconds * 2 * math.pi / 79 + 4.1)))
  end

  local function put(surface, name, x, y)
    local entity = surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
    entity.destructible = false -- Fulgora's lightning
    return entity
  end

  local function add(label, surface, share)
    local place = {label = label, surface = surface, share = share, machines = {}, low = math.huge, high = 0}
    local x = -45
    for name, rated in pairs(RATED) do
      if name == POLE or label ~= "aquilo" then -- no turbine can stand there
        local machine = {name = name, rated = rated, entity = put(surface, name, x, 0), total = 0}
        if name == POLE then machine.maker = surface.find_entity(ROTOR, machine.entity.position)
        else
          machine.maker = machine.entity
          put(surface, "medium-electric-pole", x, 3.5)
        end
        for _, other in pairs(surface.find_entities_filtered{type = "electric-pole", position = {x, 0}, radius = 5}) do
          for _, connector in pairs(other.get_wire_connectors(true)) do connector.disconnect_all() end -- a network each
        end
        machine.sink = put(surface, "solarpunk-tests-sink", x, name == POLE and 1.5 or 2.6)
        place.machines[#place.machines + 1] = machine
      end
      x = x + 25
    end
    if label ~= "aquilo" then place.vane = put(surface, VANE, 0.5, 12.5) end
    C[#C + 1] = place
  end

  local function told(place) return place.vane.get_control_behavior().get_section(1).filters[1].min end

  return
  {
    ["planet-wind"] =
    {
      function()
        for name, share in pairs(SHARES) do
          if game.planets[name] then
            local surface = game.planets[name].surface or game.planets[name].create_surface()
            surface.request_to_generate_chunks({0, 0}, 3)
            surface.force_generate_chunk_requests()
            for _, entity in pairs(surface.find_entities_filtered{area = {{-60, -15}, {60, 20}}}) do
              if entity.type ~= "character" then entity.destroy() end
            end
            local tiles = {}
            for x = -60, 60 do for y = -15, 20 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
            surface.set_tiles(tiles)
            add(name, surface, share)
          end
        end
        expect(#C == (script.active_mods["space-age"] and 5 or 1), "planets", #C)
        add("no planet", lab_surface("planet-wind"), 1)
        for name, share in pairs(SPACED_OUT and prototypes.mod_data["solarpunk-winds"].data or wind.PLANETS) do
          if SHARES[name] then expect(math.abs(SHARES[name] - share) < 1e-9, "the mod's share for", name, share) end
        end
        return 120
      end,
      function()
        for _, place in ipairs(C) do for _, machine in pairs(place.machines) do machine.sink.energy = 0 end end
        C.from, C.till = game.tick, game.tick + HOUR
        return SAMPLE
      end,
      function()
        for _, place in ipairs(C) do
          for _, machine in pairs(place.machines) do
            machine.total = machine.total + machine.sink.energy
            machine.sink.energy = 0
          end
          if place.vane then
            local now = told(place)
            place.low, place.high = math.min(place.low, now), math.max(place.high, now)
          end
        end
        if game.tick < C.till then return SAMPLE, true end
        return 1
      end,
      function()
        local seconds = (C.till - C.from) / 60
        for _, place in ipairs(C) do
          local kw = {}
          for _, machine in pairs(place.machines) do
            local average = machine.total / 1000 / seconds
            kw[#kw + 1] = machine.name:sub(11) .. " " .. string.format("%.1f", average)
            expect(math.abs(average / (0.55 * machine.rated * place.share) - 1) < 0.02, place.label, machine.name, "delivers", average)
            -- Exactly the old wind of its last turn, within the last two seconds.
            local made, exact = machine.maker.power_production, false
            for tick = game.tick - 121, game.tick do
              local want = machine.rated * 1000 / 60 * place.share * old_wind(tick)
              if math.abs(made - want) <= 1e-9 * want then exact = true break end
            end
            expect(exact, place.label, machine.name, "makes", made)
          end
          table.sort(kw)
          say(place.label .. ", average kW:", table.concat(kw, ", "), place.vane and "; vane from " .. place.low .. " to " .. place.high or "")
          if place.vane then
            local want = old_wind(game.tick) * 100 * place.share
            expect(math.abs(told(place) - want) <= 2, place.label, "vane tells", told(place), "of", want)
            expect(math.abs(place.high - 100 * place.share) <= 2 and place.low <= 25 * place.share, place.label, "vane from", place.low, "to", place.high)
          end
        end
        return 1
      end,
    },
  }
end
