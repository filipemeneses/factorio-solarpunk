-- With the mod Alien Biomes: its sand, soil and grass are restored, worn and planted like vanilla's, and its snow,
-- ice and volcanic ground are left alone. Needs that mod: dev/run.ps1 -ExtraMods, see the README.
return function(say, expect)
  local S, C = nil, {}
  local PORT, SAPLING = "solarpunk-restoration-port", "solarpunk-sapling"
  local MANUAL, GHOST = defines.build_check_type.manual, defines.build_check_type.manual_ghost
  local SEEDS = script.active_mods["space-age"] ~= nil
  local TREES = {"tree", "plant"}
  -- Name, what a restoration port makes of it, and the trees wild on it.
  local KINDS =
  {
    {"mineral-purple-sand-1", green = true, wild = {"desert", "palm"}},
    {"mineral-tan-dirt-6", green = true, wild = {"dryland"}},
    {"mineral-black-dirt-1", green = true, wild = {"dryland"}},
    {"vegetation-violet-grass-2", wild = {"grassland", "wetland"}},
    {"vegetation-green-grass-3", wild = {"grassland", "wetland"}},
    {"frozen-snow-2", wild = {"snow"}, cold = true},
    {"frozen-snow-7", cold = true},
    {"volcanic-blue-heat-1", wild = {"volcanic"}, cold = true},
    {"volcanic-orange-heat-4", cold = true},
  }
  local WIDE = 20
  local function band(i) return (i - 1) * WIDE - 90 end
  local function area(i, y0, y1) return {{band(i), y0}, {band(i) + WIDE, y1}} end

  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles, false)
  end
  local function count(where)
    local names = {}
    for _, tile in pairs(S.find_tiles_filtered{area = where}) do names[tile.name] = (names[tile.name] or 0) + 1 end
    return names
  end
  local function share(names, pattern)
    local some, all = 0, 0
    for name, n in pairs(names) do
      if name ~= PORT .. "-pool" then all = all + n; if name:find(pattern) then some = some + n end end
    end
    return some / all
  end
  local function is_wild(tree, places)
    for _, place in pairs(places or {}) do if tree:find("^tree%-" .. place .. "%-") then return true end end
  end
  local function bomb(i, y)
    S.create_entity{name = "solarpunk-seed-bomb", position = {band(i) + 10, y - 10}, target = {band(i) + 10, y}, speed = 0.5, force = "player"}
  end
  local function port(x, y)
    S.create_entity{name = "electric-energy-interface", position = {x, y + 40}, force = "player"}
    for _, dy in pairs({34, 18, 4}) do S.create_entity{name = "substation", position = {x + 6, y + dy}, force = "player"} end
    S.create_entity{name = "infinity-pipe", position = {x - 2.5, y - 0.5}, force = "player"}.set_infinity_pipe_filter{name = "water", percentage = 1}
    return S.create_entity{name = PORT, position = {x, y}, force = "player", raise_built = true}
  end

  return {["alien-biomes"] = {
    function()
      expect(script.active_mods["alien-biomes"], "this test needs Alien Biomes: run it with -ExtraMods")
      S = game.surfaces.nauvis
      S.request_to_generate_chunks({0, 0}, 8)
      S.force_generate_chunk_requests()
      for _, e in pairs(S.find_entities{{-256, -256}, {256, 256}}) do if e.type ~= "character" then e.destroy() end end
      S.destroy_decoratives{}

      for i, kind in ipairs(KINDS) do
        local name, x = kind[1], band(i) + 10
        fill(name, band(i), -120, band(i) + WIDE, 0)
        local rooted = S.can_place_entity{name = "entity-ghost", inner_name = SAPLING, position = {x, -110}, force = "player", build_check_type = GHOST}
        local want = kind.wild ~= nil and not (SEEDS and kind.cold)
        expect(rooted == want, name, "takes saplings, want", want)
        if SEEDS then
          expect(S.can_place_entity{name = "tree-plant", position = {x, -110}, force = "player", build_check_type = MANUAL} == not kind.cold, name, "takes tree seeds, want", not kind.cold)
        end
        if want then
          S.create_entity{name = SAPLING, position = {x, -110}, force = "player", raise_built = true}
          local tree = S.find_entities_filtered{position = {x, -110}, radius = 1, type = TREES}[1]
          expect(tree and (SEEDS and tree.name == "tree-plant" or not SEEDS and is_wild(tree.name, kind.wild)), "a sapling on", name, "grows into", tree and tree.name)
        end
        bomb(i, -90)
        -- A dead trunk, for a bomb to bring back to life.
        C[i] = S.create_entity{name = "dead-grey-trunk", position = {x, -60}, force = "neutral"}
        bomb(i, -60)
      end
      -- Gardens and gravel lie above all of its ground, or its edges would hide them.
      for i, garden in ipairs({"solarpunk-garden-grass", "solarpunk-flower-carpet", "solarpunk-gravel-path"}) do
        for name, tile in pairs(prototypes.tile) do
          if name:find("^mineral%-") or name:find("^vegetation%-") or name:find("^frozen%-snow") or name:find("^volcanic%-%a+%-heat") then
            if tile.layer >= prototypes.tile[garden].layer then expect(false, garden, "lies below", name) break end
          end
        end
      end
      return 300
    end,
    function()
      for i, kind in ipairs(KINDS) do
        local name, planted = kind[1], S.find_entities_filtered{area = area(i, -100, -80), type = TREES}
        if SEEDS and kind.cold or not kind.wild then expect(#planted == 0, "nothing grows on", name, #planted)
        else expect(#planted >= 3, "a bomb on", name, "plants", #planted) end
        for _, tree in pairs(planted) do
          expect(SEEDS and tree.name == "tree-plant" or not SEEDS and is_wild(tree.name, kind.wild), "a bomb on", name, "plants a", tree.name)
        end
        expect(C[i].valid == (kind.wild == nil), "a dead trunk on", name, "stays, want", kind.wild == nil)
        if not C[i].valid then
          local near = S.find_entities_filtered{position = {band(i) + 10, -60}, radius = 0.5, type = "tree"}[1]
          expect(near and is_wild(near.name, kind.wild), "the trunk on", name, "becomes a", near and near.name)
        end
      end
      for _, e in pairs(S.find_entities_filtered{type = TREES}) do e.destroy() end

      -- Dirty air: worn all the way, and back again, each tile as it was.
      for i, kind in ipairs(KINDS) do fill(kind[1], band(i), -120, band(i) + WIDE, 0) end
      C.chunks = {}
      for x = -3, 2 do for y = -4, -1 do C.chunks[#C.chunks + 1] = {x, y} end end
      C.before = {}
      for i in ipairs(KINDS) do C.before[i] = count(area(i, -100, -20)) end
      remote.call("solarpunk-land", "watch", S.index, C.chunks)
      remote.call("solarpunk-land", "set_wear", 1)
      remote.call("solarpunk-land", "hurry", 4000)
      for i, kind in ipairs(KINDS) do
        local worn = count(area(i, -100, -20))
        if i == 1 or i == 4 then say(kind[1], "worn:", serpent.line(worn)) end
        if kind.cold then expect((worn[kind[1]] or 0) == 1600, kind[1], "never wears", serpent.line(worn))
        elseif i > 1 and i < #KINDS then expect(share(worn, "%-dirt%-[12]$") > 0.3 and share(worn, "sand") == 0, kind[1], "wears to pale soil, not to sand", serpent.line(worn))
        elseif i == 1 then expect(share(worn, "%-sand%-1$") == 1, kind[1], "stays") end
        expect(share(worn, "^mineral") + share(worn, "^vegetation") + share(worn, "^frozen") + share(worn, "^volcanic") == 1, kind[1], "stays Alien Biomes' ground")
      end
      expect(share(count(area(3, -100, -20)), "^mineral%-black%-") == 1, "mineral ground keeps its colour")
      remote.call("solarpunk-land", "set_wear", 0)
      remote.call("solarpunk-land", "hurry", 4000)
      for i, kind in ipairs(KINDS) do
        local healed = count(area(i, -100, -20))
        expect(healed[kind[1]] == C.before[i][kind[1]], kind[1], "comes back as it was", serpent.line(healed))
      end

      -- Ports: half desert, half soil; and one on snow and volcanic ground.
      fill("vegetation-green-grass-1", -190, 10, 190, 190)
      fill("mineral-red-sand-2", -120, 80, -100, 100)
      fill("mineral-white-dirt-4", -100, 80, -80, 100)
      fill("concrete", -118, 82, -115, 85)
      fill("frozen-snow-1", 80, 80, 100, 100)
      fill("volcanic-green-heat-2", 100, 80, 120, 100)
      C.ports = {port(-100, 100), port(100, 100), port(0, 130)} -- the last has only grass around it
      S.create_decoratives{decoratives = {{name = "sand-dune-decal-red", position = {-110, 90}, amount = 1}}}
      return 600
    end,
    function()
      C.waited = (C.waited or 0) + 600
      local bare = count({{-120, 80}, {-80, 100}})
      if share(bare, "^mineral") > 0 and C.waited < 60000 then return 600, true end
      say("restored in", C.waited, "ticks:", serpent.line(bare))
      expect(share(bare, "^vegetation%-green") + share(bare, "^concrete") == 1, "sand and soil turn to green grass", serpent.line(bare))
      expect(S.get_tile(-117, 83).hidden_tile:find("^vegetation%-green"), "under a floor too", S.get_tile(-117, 83).hidden_tile)
      expect(#S.find_decoratives_filtered{area = {{-120, 80}, {-80, 100}}, name = "sand-dune-decal-red"} == 0, "no dunes are left in it")
      local other = count({{80, 80}, {120, 100}})
      expect(share(other, "^frozen%-snow%-1$") + share(other, "^volcanic%-green%-heat%-2$") == 1, "snow and volcanic ground stay", serpent.line(other))
      -- A port finishes a few drones before it first looks everywhere and rests.
      expect(C.ports[2].disabled_by_script and C.ports[2].products_finished == C.ports[3].products_finished,
        "and a port there rests like one on grass", C.ports[2].products_finished, C.ports[3].products_finished)

      -- Dead trees for the ports: on the new grass, on snow and on glowing ground.
      C.dead = {grass = {-86, 90}, snow = {90, 90}, glowing = {110, 90}}
      for _, p in pairs(C.dead) do
        for _, e in pairs(S.find_entities_filtered{position = p, radius = 4, type = TREES}) do e.destroy() end
        S.create_entity{name = "dead-grey-trunk", position = p, force = "neutral"}
      end
      if SEEDS then game.forces.player.technologies["tree-seeding"].researched = true end

      -- The sprayer.
      fill("mineral-purple-sand-3", -30, -60, 30, 0)
      C.gunner = S.create_entity{name = "character", position = {0, -30}, force = "player"}
      C.gunner.get_inventory(defines.inventory.character_guns).insert{name = "solarpunk-soil-sprayer"}
      C.gunner.get_inventory(defines.inventory.character_ammo).insert{name = "solarpunk-soil-tonic", count = 1}
      C.gunner.shooting_state = {state = defines.shooting.shooting_selected, position = {0, -20}}

      -- Trees in blueprints.
      local stack = game.create_inventory(1)
      stack.insert("blueprint")
      local plot, wanted = {{-60, -60}, {-40, -40}}, {["tree-wetland-c"] = true, ["tree-snow-a"] = true, ["tree-palm-b"] = true}
      for _, e in pairs(S.find_entities(plot)) do e.destroy() end
      local x = -57
      for name in pairs(wanted) do S.create_entity{name = name, position = {x, -50}} x = x + 5 end
      local mapping = stack[1].create_blueprint{surface = S, force = "player", area = plot}
      remote.call("solarpunk-tree-blueprints", "capture", stack[1], S, plot, mapping, true)
      for _, e in pairs(stack[1].get_blueprint_entities() or {}) do wanted[e.tags and e.tags.solarpunk_tree or ""] = nil end
      expect(not next(wanted), "a blueprint takes its trees along, but not", serpent.line(wanted))
      return 120
    end,
    function()
      C.gunner.shooting_state = {state = defines.shooting.not_shooting, position = {0, 0}}
      local wet = count({{-30, -60}, {30, 0}})
      expect(share(wet, "^mineral%-purple%-dirt%-[35]$") > 0, "sprayed sand turns to soil of its colour", serpent.line(wet))
      C.wet = 3600 - (wet["mineral-purple-sand-3"] or 0)
      C.waited = 0
      return 2400
    end,
    function()
      local sprayed = count({{-30, -60}, {30, 0}})
      if C.waited == 0 then
        expect(share(sprayed, "^mineral%-purple%-dirt") == 0 and share(sprayed, "^vegetation%-green") >= C.wet / 3600, "and then to green grass", serpent.line(sprayed))
      end
      C.waited = C.waited + 600
      local function stands(p) return S.count_entities_filtered{position = p, radius = 0.5, name = "dead-grey-trunk"} == 1 end
      if SEEDS then for _, entity in pairs(C.ports) do entity.insert{name = "tree-seed", count = 1} end end
      if (stands(C.dead.grass) or not SEEDS and stands(C.dead.snow)) and C.waited < 60000 then return 600, true end
      local new = S.find_entities_filtered{position = C.dead.grass, radius = 0.5, type = TREES}[1]
      expect(new and (SEEDS and new.name == "tree-plant" or not SEEDS and is_wild(new.name, {"grassland", "wetland"})), "a port replaces a dead tree on grass by a", new and new.name)
      local cold = S.find_entities_filtered{position = C.dead.snow, radius = 0.5, type = TREES}[1]
      expect(cold and cold.name == (SEEDS and "dead-grey-trunk" or "tree-snow-a"), "and on snow by a", cold and cold.name)
      expect(stands(C.dead.glowing), "and leaves one on glowing ground")
      return 1
    end,
  },
  -- The setting that restored land needs its port: when that is gone, the land becomes what it was.
  ["alien-biomes-fade"] = {
    function()
      S = game.surfaces.nauvis
      S.request_to_generate_chunks({0, 0}, 5)
      S.force_generate_chunk_requests()
      for _, e in pairs(S.find_entities{{-160, -160}, {160, 160}}) do if e.type ~= "character" then e.destroy() end end
      fill("vegetation-green-grass-1", -100, -100, 100, 100)
      fill("mineral-red-sand-2", -10, -20, 0, -10)
      fill("mineral-white-dirt-4", 0, -20, 10, -10)
      C.port = port(0, 0)
      C.waited = 0
      remote.call("solarpunk-restoration", "set_land_needs_port", true)
      return 600
    end,
    function()
      C.waited = C.waited + 600
      if share(count({{-10, -20}, {10, -10}}), "^mineral") > 0 and C.waited < 60000 then return 600, true end
      expect(share(count({{-10, -20}, {10, -10}}), "^vegetation%-green") == 1, "restored first")
      C.port.destroy()
      C.waited = 0
      return 600
    end,
    function()
      C.waited = C.waited + 600
      local names = count({{-10, -20}, {10, -10}})
      C.damp = C.damp or share(names, "^mineral%-red%-dirt%-[35]$") > 0
      if ((names["mineral-red-sand-2"] or 0) < 100 or (names["mineral-white-dirt-4"] or 0) < 100) and C.waited < 1200000 then return 600, true end
      say("as it was after", C.waited, "ticks:", serpent.line(names))
      expect(C.damp, "it dries to soil of its colour first")
      expect(names["mineral-red-sand-2"] == 100 and names["mineral-white-dirt-4"] == 100, "then every tile is what it was")
      return 1
    end,
  }}
end
