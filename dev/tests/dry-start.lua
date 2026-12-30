-- The dry start: its maps are desert but for a small wood at the first lake, and nobody else's map takes anything from it.
return function(say, expect)
  local PRESET = "solarpunk-dry-start"
  local SEEDS = {987654321, 2654435761, 1013904226, 3668339987} -- the first begins in a wet region, which the bias alone leaves green
  local GRASS, RADIUS = {"grass-1", "grass-2", "grass-3", "grass-4"}, 224
  local LIVING = {}
  for name, tree in pairs(prototypes.get_entity_filtered{{filter = "type", type = "tree"}}) do
    if name:find("^tree%-") and tree.autoplace_specification then LIVING[#LIVING + 1] = name end
  end

  -- The settings of an ordinary map with a preset's own on top, as the new game window makes them.
  local function chosen(seed)
    local settings, basic = game.surfaces.nauvis.map_gen_settings, prototypes.map_gen_preset[PRESET].basic_settings
    settings.seed, settings.starting_area = seed, basic.starting_area
    for name, control in pairs(basic.autoplace_controls) do
      for key, value in pairs(control) do settings.autoplace_controls[name][key] = value end
    end
    for name, expression in pairs(basic.property_expression_names) do settings.property_expression_names[name] = expression end
    settings.property_expressions = basic.property_expressions
    return settings
  end

  if script.active_mods["alien-biomes"] then -- the oasis can't grow on its land
    return {["dry-start"] = {function()
      expect(not prototypes.map_gen_preset[PRESET], "the preset is offered with Alien Biomes")
      return 1
    end}}
  end

  local steps =
  {
    function()
      local settings = game.surfaces.nauvis.map_gen_settings
      for property, expression in pairs(settings.property_expression_names) do
        expect(not expression:find(PRESET, 1, true), "an ordinary map takes", expression, "for", property)
      end
      expect(not next(settings.property_expressions or {}), "an ordinary map has formulas of its own", serpent.line(settings.property_expressions))
      expect(settings.starting_area == 1, "an ordinary map has a starting area of", settings.starting_area)
      expect(game.map_settings.pollution.ageing == 1, "on an ordinary map the land takes up", game.map_settings.pollution.ageing)
      for other, preset in pairs(prototypes.map_gen_preset) do
        local pollution = (preset.advanced_settings or {}).pollution or {}
        if other == PRESET then expect(pollution.ageing == 0.5, "on this one it takes up half, not", pollution.ageing) end
        if other == "default" then expect(pollution.ageing == nil or pollution.ageing == 1, "the default has", pollution.ageing) end
      end
      return 1
    end,
  }
  -- Maps begun up to 0.28.0, and those from a map exchange string, know the formulas by name. Theirs give the same land as those
  -- that a new map keeps.
  steps[#steps + 1] = function()
    local new, basic = chosen(SEEDS[1]), prototypes.map_gen_preset[PRESET].basic_settings
    local old = chosen(SEEDS[1])
    old.property_expressions = nil
    for _, property in pairs({"moisture", "tree_02", "tree_04"}) do
      expect(basic.property_expressions[property], "a new map keeps no formula for", property)
      expect(old.property_expression_names[property] == PRESET .. "-" .. property:gsub("_", "-"), "an older map knows it as", old.property_expression_names[property])
    end
    for property, formula in pairs(basic.property_expressions) do
      expect(not formula:find(PRESET, 1, true), "the formula for", property, "needs the mod")
    end
    local maps = {}
    for age, settings in pairs({old = old, new = new}) do
      local surface = game.create_surface(PRESET .. "-" .. age, settings)
      surface.request_to_generate_chunks({0, 0}, 3)
      surface.force_generate_chunk_requests()
      maps[age] = surface
    end
    local area, others = {{-96, -96}, {96, 96}}, 0
    for _, tile in pairs(maps.old.find_tiles_filtered{area = area}) do
      if maps.new.get_tile(tile.position).name ~= tile.name then others = others + 1 end
    end
    expect(others == 0, others, "tiles differ from those of a map begun before 0.28.1")
    local function trees(surface) return surface.count_entities_filtered{area = area, type = "tree"} end
    expect(trees(maps.old) > 20 and trees(maps.old) == trees(maps.new), "trees on an older map", trees(maps.old), "on a new one", trees(maps.new))
    for _, surface in pairs(maps) do game.delete_surface(surface) end
    return 1
  end
  for i, seed in ipairs(SEEDS) do
    steps[#steps + 1] = function()
      local surface = game.create_surface(PRESET .. "-" .. i, chosen(seed))
      surface.request_to_generate_chunks({0, 0}, RADIUS / 32)
      surface.force_generate_chunk_requests()
      local origin = {0, 0}
      local trees = surface.find_entities_filtered{position = origin, radius = 150, name = LIVING}
      local dead = surface.count_entities_filtered{position = origin, radius = RADIUS, type = "tree"} - #trees
      local green = surface.count_tiles_filtered{position = origin, radius = RADIUS, name = GRASS}
      local nearest = surface.get_closest(origin, trees)
      local far = nearest and math.sqrt(nearest.position.x ^ 2 + nearest.position.y ^ 2) or math.huge
      say("seed", seed, "- living trees", #trees, "nearest", string.format("%.0f", far), "dead", dead, "grass", green)
      expect(#trees >= 40, "seed", seed, "has only", #trees, "living trees near the start")
      expect(#trees <= 160, "seed", seed, "has", #trees, "living trees near the start: that is a forest")
      expect(far <= 60, "seed", seed, "has its nearest tree", far, "tiles away")
      expect(green >= 1000 and green <= 3000, "seed", seed, "has", green, "tiles of grass")
      expect(surface.count_entities_filtered{position = origin, radius = 200, type = {"unit-spawner", "turret"}, force = "enemy"} == 0,
        "seed", seed, "has enemies within 200 tiles")
      -- All the green lies round the lake: the oasis is 24 + 13 tiles wide at most, give or take the noise of its shore.
      local x, y, count = 0, 0, 0
      for _, tree in pairs(trees) do x, y, count = x + tree.position.x, y + tree.position.y, count + 1 end
      local middle = {x / math.max(1, count), y / math.max(1, count)}
      expect(surface.count_tiles_filtered{position = middle, radius = 75, name = GRASS} == green, "seed", seed, "has grass away from its lake")
      expect(surface.count_tiles_filtered{position = middle, radius = 40, name = {"water", "deepwater"}} > 200, "seed", seed, "has no lake in its wood")
      game.delete_surface(surface)
      return 1
    end
  end
  return {["dry-start"] = steps}
end
