-- The journey tree at work and at rest, and garden domes on a ship that wait and that grow a tree (only with --space-age).
-- Measure from tick 3600 on: first the trees need their first flowers, at a hundred times the pace.
return function(SCENES, config, make)
  local TREE, DOME = "solarpunk-journey-tree", "solarpunk-garden-dome"

  local function trees()
    return {name = TREE, pitch = 32, each = function(tree)
      remote.call("solarpunk-gardens", "set_growth_speed", 100)
      local smoke = game.map_settings.pollution
      smoke.enabled, smoke.diffusion_ratio, smoke.ageing = true, 0, 0 -- each tree has a chunk to itself
    end}
  end
  SCENES["journey-trees"], SCENES["journey-trees-resting"] = trees(), trees()

  if config.scene == "journey-trees-resting" then
    script.on_nth_tick(3000, function(event) -- the smoke comes once they have flowers: in it they would grow too slowly
      if event.tick ~= 3000 then return end
      -- On the map without trees too: smoke gives other scripts work, such as worn land.
      local smoke = game.map_settings.pollution
      smoke.enabled, smoke.diffusion_ratio, smoke.ageing = true, 0, 0
      local bench, columns = game.get_surface("bench"), math.ceil(math.sqrt(config.most))
      for i = 0, config.most - 1 do bench.set_pollution({(i % columns + 0.5) * 32, (math.floor(i / columns) + 0.5) * 32}, 200) end
    end)
  end

  local function domes(full)
    return {build = function(count)
      local platform = game.forces.player.create_space_platform{name = "bench", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      platform.apply_starter_pack()
      local surface, options = platform.surface, {}
      local side, tiles = math.ceil(math.sqrt(config.most)) * 12, {}
      for x = 20, 20 + side do for y = 20, 20 + side do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
      surface.set_tiles(tiles)
      local function put(name, x, y) return make(name, x, y, options, surface) end
      put("electric-energy-interface", 21, 21).electric_buffer_size = 1e10
      for x = 0, side - 12, 12 do for y = 0, side - 12, 12 do put("substation", 31 + x, 21 + y) end end
      for i = 0, count - 1 do
        local dome = put(DOME, 25.5 + i * 12 % side, 27.5 + math.floor(i * 12 / side) * 12)
        for _, part in pairs(full and prototypes.recipe[TREE].ingredients or {}) do
          if part.type == "fluid" then dome.insert_fluid{name = part.name, amount = part.amount} else dome.insert{name = part.name, count = part.amount} end
        end
      end
      return surface.count_entities_filtered{name = DOME}
    end}
  end
  SCENES["garden-domes"], SCENES["garden-domes-growing"] = domes(false), domes(true)

  script.on_nth_tick(3599, function(event) -- the proof, just before it counts
    if event.tick == 0 or not (config.scene:find("^journey") or config.scene:find("^garden%-dome")) then return end
    local gifts, resting, growing = 0, 0, 0
    for _, surface in pairs(game.surfaces) do
      gifts = gifts + surface.count_entities_filtered{name = TREE .. "-gift"}
      for _, tree in pairs(surface.find_entities_filtered{name = TREE}) do
        if tree.custom_status.label[1] == "solarpunk.journey-tree-resting" then resting = resting + 1 end
      end
      for _, dome in pairs(surface.find_entities_filtered{type = "assembling-machine"}) do growing = growing + (dome.is_crafting() and 1 or 0) end
    end
    log("BENCHJOURNEY|" .. gifts .. " trees give|" .. resting .. " rest|" .. growing .. " domes grow")
  end)
end
