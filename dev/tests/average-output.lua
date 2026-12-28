-- The power that the tooltips of the wind and sun buildings tell, in every quality, against what a network really gets
-- from them. For the sun that is one whole day, as all days are alike. The wind takes far too long to repeat, so its machines
-- run for ten minutes and have to deliver what the wind of those minutes comes to. What they tell has to be the average of
-- that same wind over 2,000,000 seconds. The test planet-wind measures a whole hour.
return function(say, expect, lab_surface)
  local WIND, SAMPLE = 600 * 60, 120 -- ticks
  local POLE, LILY = "solarpunk-wind-pole", "solarpunk-sun-lily"
  local KINDS = -- maker: the hidden part that makes the power; sink: how far below the middle a pole reaches
  {
    {name = "solarpunk-wind-turbine", wind = true, sink = 2.6},
    {name = "solarpunk-timber-wind-turbine", wind = true, sink = 2.6},
    {name = "solarpunk-wind-turbine-2", wind = true, sink = 2.6},
    {name = POLE, wind = true, sink = 1.5, maker = "-rotor"},
    {name = LILY, sink = 0, maker = "-power"}, -- its own hidden pole reaches no farther than its hub
    {name = "solarpunk-offshore-wind-turbine", wind = true, sink = 7, sea = true}, -- where its substation stands
    {name = "solarpunk-solar-canopy", sink = 2.6, maker = "-power"},
    {name = "solarpunk-sunflower-tracker", sink = 2.6, maker = "-power"},
  }
  local wind, sunlight = require("__solarpunk__.scripts.wind"), require("__solarpunk__.scripts.sunlight")
  local S, C = nil, {}

  -- The kilowatts of one line of a tooltip, in a quality.
  local function told(name, key, quality)
    for _, field in pairs(prototypes.entity[name].custom_tooltip_fields or {}) do
      if field.name[1] == key then
        local value = quality and field.quality_values[quality] or field.value
        return tonumber(value[2]) * (value[3][1] == "si-prefix-symbol-mega" and 1000 or 1)
      end
    end
  end

  local function same_day(surface)
    for key, value in pairs(sunlight.DAY) do
      expect(math.abs(surface[key] - value) < 1e-6, surface.name, "has its", key, "at", surface[key], "not", value)
    end
  end

  local steps =
  {
    function()
      S = lab_surface("average-output")
      S.request_to_generate_chunks({0, 0}, 8)
      S.force_generate_chunk_requests()
      S.freeze_daytime = false
      same_day(S)
      for _, planet in pairs(game.planets) do same_day(planet.surface or planet.create_surface()) end
      local label = script.active_mods["space-age"] and "solarpunk.average-output-nauvis" or "solarpunk.average-output"
      local water = {}
      for x = -200, 150 do for y = 180, 230 do water[#water + 1] = {name = "deepwater", position = {x, y}} end end
      S.set_tiles(water)
      for row, kind in ipairs(KINDS) do
        local x, y = -160, kind.name == LILY and 190 or kind.sea and 210 or -200 + row * 40
        for quality, spec in pairs(prototypes.quality) do
          if quality ~= "quality-unknown" then
            local function put(name, dx, dy, better)
              return S.create_entity{name = name, position = {x + (dx or 0), y + (dy or 0)}, force = "player", raise_built = true, quality = better}
                or error(name)
            end
            local building = put(kind.name, 0, 0, quality)
            if kind.sink == 2.6 then put("medium-electric-pole", 0.5, 3.5) end
            if kind.sea then put("solarpunk-offshore-substation", 0, 7) end
            local maker = kind.maker and S.find_entities_filtered{name = kind.name .. kind.maker, position = building.position, radius = 1}[1] or building
            local d =
            {
              name = kind.name, quality = quality, wind = kind.wind, at = kind.sea and wind.at_sea or function(strength) return strength end, sinks = {}, total = 0,
              average = told(kind.name, label, quality), most = told(kind.name, kind.wind and "solarpunk.output-in-strong-wind" or "description.maximum-power-output", quality),
              calm = told(kind.name, "solarpunk.output-in-calm", quality),
            }
            for i = 1, kind.sea and 5 or 1 do d.sinks[i] = put("solarpunk-tests-sink", 0, kind.sink) end -- each takes 10 MJ between two looks
            C[#C + 1] = d
            expect(d.average and d.most, d.name, quality, "tells its average and its most")
            expect((d.calm ~= nil) == (d.wind == true), d.name, quality, "tells what it makes in a calm only if it runs on wind")
            local rated = maker.prototype.get_max_energy_production() * spec.default_multiplier * 60 / 1000
            expect(math.abs(d.most - rated) < 0.06, d.name, quality, "tells at most", d.most, "of", rated)
            x = x + 50
          end
        end
        expect(told(kind.name, label) == told(kind.name, label, "normal"), kind.name, "tells a normal one's average without quality")
      end
      for _, pole in pairs(S.find_entities_filtered{type = "electric-pole"}) do -- a network each
        for _, connector in pairs(pole.get_wire_connectors(true)) do connector.disconnect_all() end
      end
      return 300
    end,
    function()
      for _, d in ipairs(C) do for _, sink in ipairs(d.sinks) do sink.energy = 0 end end
      C.from, C.day = game.tick, S.ticks_per_day
      return 1
    end,
    function()
      local gone = game.tick - C.from
      for _, d in ipairs(C) do
        for _, sink in ipairs(d.sinks) do
          if gone <= (d.wind and WIND or C.day) then d.total, d.ticks = d.total + sink.energy, gone end
          sink.energy = 0
        end
      end
      if gone >= WIND then return 1 end
      -- Neither the day's end nor the last tick may be stepped over.
      return math.min(SAMPLE, WIND - gone, gone < C.day and C.day - gone or SAMPLE), true
    end,
    function()
      local blown = 0 -- on average while the machines ran
      for tick = C.from + 1, C.from + WIND do blown = blown + wind.strength(tick) / WIND end
      local average, least, most, seconds = 0, 1, 0, 2000000
      for second = 1, seconds do
        local strength = wind.strength(second * 60)
        average, least, most = average + strength / seconds, math.min(least, strength), math.max(most, strength)
      end
      for _, d in ipairs(C) do
        local got = d.total / d.ticks * 60 / 1000
        if d.wind then
          expect(math.abs(got / (d.most * d.at(blown)) - 1) < 0.005, d.name, d.quality, "delivers", got, "in a wind of", d.at(blown))
          got = got / d.at(blown) * d.at(average) -- what it would deliver in the wind of all that time
          expect(most == 1 and math.abs(d.calm - d.most * d.at(least)) < 0.06, d.name, d.quality, "tells", d.calm, "in a calm, of", d.most * d.at(least))
        end
        expect(math.abs(got / d.average - 1) < 0.005, d.name, d.quality, "tells", d.average, "kW and delivers", got)
        say(d.name, d.quality, "tells", d.average, "kW, delivers", string.format("%.2f", got) .. "; most", d.most .. (d.calm and ", calm " .. d.calm or ""))
      end
      return 1
    end,
  }
  return {["average-output"] = steps}
end
