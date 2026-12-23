-- Quality raises what the wind turbines, wind poles and sunflower trackers make, by as much as it raises a
-- solar panel, and the network gets all of it. Used by control.lua, which passes its helpers.
return function(say, expect, lab_surface)
  local WIND = {["solarpunk-wind-turbine"] = true, ["solarpunk-timber-wind-turbine"] = true, ["solarpunk-wind-turbine-2"] = true}
  local S, D = nil, {}

  local function put(name, x, quality)
    return S.create_entity{name = name, position = {x, 0}, quality = quality, force = "player", raise_built = true}
  end
  local function maker(entity) -- the entity that makes the power
    local hidden = {["solarpunk-wind-pole"] = "-rotor", ["solarpunk-sunflower-tracker"] = "-power"}
    local suffix = hidden[entity.name]
    return suffix and S.find_entity(entity.name .. suffix, entity.position) or entity
  end

  local steps = {
    function()
      S = lab_surface("quality-power")
      S.request_to_generate_chunks({0, 0}, 12)
      S.force_generate_chunk_requests()
      local x = -300
      for name in pairs{["solarpunk-wind-turbine"] = 1, ["solarpunk-timber-wind-turbine"] = 1, ["solarpunk-wind-turbine-2"] = 1,
                        ["solarpunk-wind-pole"] = 1, ["solarpunk-sunflower-tracker"] = 1, ["solar-panel"] = 1} do
        D[name] = {}
        for quality in pairs(prototypes.quality) do
          if quality ~= "quality-unknown" then
            local entity = put(name, x, quality)
            if name ~= "solarpunk-wind-pole" then -- a network of its own, 20 tiles from the next
              S.create_entity{name = "medium-electric-pole", position = {x, 3.5}, force = "player"}
            end
            local sink = S.create_entity{name = "solarpunk-tests-sink", position = {x, name == "solarpunk-wind-pole" and 1.5 or 2.6}, force = "player"}
            D[name][quality] = {entity = entity, sink = sink}
            x = x + 20
          end
        end
      end
      return 240
    end,
    function()
      for _, row in pairs(D) do for _, d in pairs(row) do d.sink.energy = 0; d.from = d.sink.energy end end
      D.tick = game.tick
      return 120
    end,
    function()
      local ticks = game.tick - D.tick
      D.tick = nil
      for name, row in pairs(D) do
        local normal = row.normal.sink.energy / ticks
        expect(normal > 0 or name == "solarpunk-wind-pole", name, "delivers power")
        for quality, d in pairs(row) do
          local want = prototypes.quality[quality].default_multiplier
          local got = d.sink.energy / ticks
          if name ~= "solarpunk-wind-pole" then
            expect(math.abs(got / normal / want - 1) < 0.03, name, quality, "delivers", got / normal, "times normal, not", want)
          end
          if name ~= "solar-panel" then
            local rated, base = maker(d.entity).power_production, maker(row.normal.entity).power_production
            expect(math.abs(rated / base / want - 1) < 0.03, name, quality, "makes", rated / base, "times normal, not", want)
          end
          say(name, quality, "delivers", math.floor(got * 60 / 100) / 10, "kW")
        end
        if name == "solarpunk-wind-pole" then -- they wire themselves into one network
          local got, made = 0, 0
          for _, d in pairs(row) do got = got + d.sink.energy / ticks; made = made + maker(d.entity).power_production end
          expect(math.abs(got / made - 1) < 0.03, name, "delivers", got / made, "of what the rotors make")
        end
      end
      return 1
    end,
  }
  return {["quality-power"] = steps}
end
