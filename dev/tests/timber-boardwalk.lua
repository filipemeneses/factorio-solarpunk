-- The timber boardwalk and pier: where each can be laid, what can stand on it, and what mining it leaves.
-- Used by control.lua, which passes its helpers.
return function(say, expect)
  local WALK, PIER = "solarpunk-boardwalk", "solarpunk-pier"
  local MANUAL = defines.build_check_type.manual
  local S, D = nil, {}

  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles, true)
  end
  local function can_lay(tile, x, y)
    return S.can_place_entity{name = "tile-ghost", inner_name = tile, position = {x, y}, force = "player", build_check_type = MANUAL}
  end
  local function can_build(name, x, y, direction)
    return S.can_place_entity{name = name, position = {x, y}, direction = direction, force = "player", build_check_type = MANUAL}
  end
  local function walker(x, y)
    local c = S.create_entity{name = "character", position = {x, y}, force = "player"}
    c.walking_state = {walking = true, direction = defines.direction.east}
    return c
  end

  local steps = {
    function()
      S = game.surfaces[1]
      S.request_to_generate_chunks({0, 0}, 3)
      S.force_generate_chunk_requests()
      for _, e in pairs(S.find_entities{{-64, -64}, {64, 64}}) do if e.type ~= "character" then e.destroy() end end
      fill("grass-1", -64, -64, 0, 64)
      fill("water", 0, -64, 64, 0)
      fill("deepwater", 0, 0, 64, 64)
      local recipes = game.forces.player.recipes
      for _, name in pairs{WALK, PIER} do expect(not recipes[name].enabled, name, "waits for its step") end
      for _, turned in pairs{"", "-horizontal"} do
        expect(can_lay(WALK .. turned, -10, 5), WALK .. turned, "goes on land")
        expect(not can_lay(WALK .. turned, 10, -10), WALK .. turned, "stays off water")
        expect(can_lay(PIER .. turned, 10, -10), PIER .. turned, "goes on water")
        expect(can_lay(PIER .. turned, 10, 10), PIER .. turned, "goes on deep water")
        expect(not can_lay(PIER .. turned, -10, 5), PIER .. turned, "stays off land")
      end
      fill(WALK, -30, -20, -10, -17)
      fill(WALK .. "-horizontal", -10, -20, 0, -17)
      fill(PIER, 0, -20, 12, -17)
      fill(PIER .. "-horizontal", 12, -20, 24, -17)
      for _, x in pairs{-20, -5} do
        for _, name in pairs{"stone-furnace", "small-lamp", "transport-belt", "solarpunk-lamp-post-pole", "car"} do
          expect(can_build(name, x, -18.5), name, "stands on the boardwalk at", x)
        end
      end
      for _, x in pairs{6, 18} do
        for _, name in pairs{"stone-furnace", "small-lamp", "transport-belt", "solarpunk-lamp-post-pole", "straight-rail"} do
          expect(not can_build(name, x, -18.5), name, "stays off the pier at", x)
        end
        expect(can_build("car", x, -18.5), "a car crosses the pier at", x)
      end
      -- Offshore pumps on the shores of three pools: one open, one boarded over later, one boarded over first.
      D.pumps, D.pipes = {}, {}
      for i, case in ipairs{"open water", "a pier laid later", "a pier laid first"} do
        local x = -60 + 14 * i
        fill("water", x, 20, x + 6, 26)
        if i == 3 then fill(PIER, x, 20, x + 6, 26) end
        for d = 0, 12, 4 do
          if not D.pumps[case] and can_build("offshore-pump", x + 2.5, 19.5, d) then
            D.pumps[case] = S.create_entity{name = "offshore-pump", position = {x + 2.5, 19.5}, direction = d, force = "player"}
          end
        end
        expect(D.pumps[case], "a pump fits by", case)
        local mouth = D.pumps[case].get_fluid_box_pipe_connections(1)[1].target_position
        D.pipes[case] = S.create_entity{name = "pipe", position = mouth, force = "player"}
        S.create_entity{name = "substation", position = {x + 9, 17}, force = "player"} -- Krastorio 2's pumps need power
        S.create_entity{name = "electric-energy-interface", position = {x + 9, 14}, force = "player"}
        if i == 2 then
          fill(PIER, x, 20, x + 6, 26)
          expect(D.pumps[case].valid, "a pier leaves a pump standing")
        end
      end
      -- Mining.
      local c = S.create_entity{name = "character", position = {-1, -18}, force = "player"}
      for _, spot in pairs{{-3, -20, "grass-1", WALK}, {-9, -19, "grass-1", WALK}, {1, -20, "water", PIER}} do
        local held = c.get_item_count(spot[4])
        c.mine_tile(S.get_tile(spot[1], spot[2]))
        expect(S.get_tile(spot[1], spot[2]).name == spot[3], "mining gives back", spot[3], S.get_tile(spot[1], spot[2]).name)
        expect(c.get_item_count(spot[4]) == held + 1, "and one", spot[4])
      end
      c.destroy()
      fill(WALK, -30, -20, 0, -17)
      -- Three walkers: on grass, on the boardwalk and out onto the pier.
      D.grass, D.walk, D.pier = walker(-30, -30), walker(-29.5, -18.5), walker(-4, -18.5)
      return 60
    end,
    function()
      local grass, walk, pier = D.grass.position.x + 30, D.walk.position.x + 29.5, D.pier.position.x + 4
      expect(math.abs(walk / grass - 1.3) < 0.03, "30% faster than on grass", walk / grass)
      expect(D.pier.position.x > 4 and math.abs(pier / walk - 1) < 0.03, "as fast onto the pier", pier / walk)
      for case, pipe in pairs(D.pipes) do
        expect(pipe.get_fluid_count("water") > 0, "no water from", case)
      end
      say("tiles walked in 60 ticks: grass", grass, "boardwalk", walk, "pier", pier)
      return 1
    end,
  }
  if script.active_mods["space-age"] then
    -- Aquilo: the boardwalk freezes away from heat and thaws beside it; the pier can't be laid on its sea.
    steps[#steps + 1] = function()
      S = game.planets["aquilo"].create_surface()
      S.request_to_generate_chunks({0, 0}, 2)
      S.force_generate_chunk_requests()
      for _, e in pairs(S.find_entities({{-40, -40}, {40, 40}})) do if e.type ~= "character" then e.destroy() end end
      fill("ice-platform", -30, -10, 30, 10)
      fill("ammoniacal-ocean", -30, 10, 30, 30)
      expect(can_lay(WALK, 0, 0), "the boardwalk can be laid on ice")
      expect(not can_lay(WALK, 0, 20), "the boardwalk refused on Aquilo's sea")
      expect(not can_lay(PIER, 0, 20), "the pier refused on Aquilo's sea")
      fill(WALK, -20, 0, 20, 3)
      fill(WALK .. "-horizontal", -20, 3, 20, 6)
      local heat = S.create_entity{name = "heat-interface", position = {15.5, 3.5}, force = "player"}
      heat.set_heat_setting{temperature = 1000, mode = "exactly"}
      S.create_entity{name = "heat-pipe", position = {15.5, 2.5}, force = "player"}
      return 600
    end
    steps[#steps + 1] = function()
      local function is(x, y, name) expect(S.get_tile(x, y).name == name, name, "expected, got", S.get_tile(x, y).name) end
      is(-10, 1, "solarpunk-frozen-boardwalk") is(-10, 4, "solarpunk-frozen-boardwalk-horizontal")
      is(14, 2, WALK) is(14, 3, WALK .. "-horizontal")
      local c = S.create_entity{name = "character", position = {-10, 1}, force = "player"}
      c.mine_tile(S.get_tile(-10, 1))
      is(-10, 1, "ice-platform")
      expect(c.get_item_count(WALK) == 1, "a frozen board mined gives a boardwalk")
      return 1
    end
  end
  return {["timber-boardwalk"] = steps}
end
