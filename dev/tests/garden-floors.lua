-- The four paved garden floors: recipes, where they can be laid, walking speed, pollution, mining, and freezing on Aquilo.
-- Used by control.lua, which passes its helpers.
return function(say, expect)
  local FLOORS = {["flagstone-lawn"] = 1.2, ["stone-brick-path"] = 1.3, ["grass-pavers"] = 1.4, ["hexagon-pavers"] = 1.4}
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
      fill("water", 0, -64, 64, 64)
      local force = game.forces.player
      for _, art in pairs{"flagstone-lawn", "stone-brick-path"} do
        expect(not force.recipes["solarpunk-" .. art].enabled, art, "needs Gardening")
      end
      force.technologies["solarpunk-gardening"].researched = true
      for _, art in pairs{"flagstone-lawn", "stone-brick-path"} do
        expect(force.recipes["solarpunk-" .. art].enabled, art, "comes with Gardening")
      end
      for _, art in pairs{"grass-pavers", "hexagon-pavers"} do
        expect(not force.recipes["solarpunk-" .. art].enabled, art, "need Concrete")
      end
      force.technologies["concrete"].researched = true
      for _, art in pairs{"grass-pavers", "hexagon-pavers"} do
        expect(force.recipes["solarpunk-" .. art].enabled, art, "come with Concrete")
      end
      local grass = prototypes.tile["grass-1"].absorptions_per_second.pollution
      -- Alien Biomes lowers what every tile absorbs, by rules of its own.
      for art, share in pairs(script.active_mods["alien-biomes"] and {} or {["flagstone-lawn"] = 1, ["stone-brick-path"] = 0, ["grass-pavers"] = 0.5, ["hexagon-pavers"] = 0}) do
        local got = (prototypes.tile["solarpunk-" .. art].absorptions_per_second or {}).pollution or 0
        expect(math.abs(got / grass - share) < 0.01, art, "absorbs its share of grass's pollution", got / grass)
      end
      D.grass = walker(-60, -20.5)
      local y = -10
      for art in pairs(FLOORS) do
        local name = "solarpunk-" .. art
        expect(can_lay(name, -10, 40), art, "goes on land")
        expect(not can_lay(name, 10, 40), art, "stays off water")
        fill(name, -62, y, -10, y + 3)
        D[art] = walker(-60, y + 1.5)
        y = y + 8
      end
      return 60
    end,
    function()
      local grass = D.grass.position.x + 60
      for art, speed in pairs(FLOORS) do
        local c = D[art]
        local walked = c.position.x + 60
        expect(math.abs(walked / grass - speed) < 0.03, art, "walking speed", walked / grass)
        c.walking_state = {walking = false}
        local tile = S.get_tile(c.position.x, c.position.y)
        expect(tile.name == "solarpunk-" .. art, "stands on", tile.name)
        c.mine_tile(tile)
        expect(c.get_item_count("solarpunk-" .. art) == 1, art, "mined gives itself")
        expect(S.get_tile(c.position.x, c.position.y).name == "grass-1", art, "mined leaves the ground under it")
      end
      return 1
    end,
  }
  if script.active_mods["space-age"] then
    -- Aquilo: they freeze away from heat and stay thawed beside it.
    steps[#steps + 1] = function()
      S = game.planets["aquilo"].create_surface()
      S.request_to_generate_chunks({0, 0}, 2)
      S.force_generate_chunk_requests()
      for _, e in pairs(S.find_entities({{-40, -40}, {40, 40}})) do if e.type ~= "character" then e.destroy() end end
      fill("ice-platform", -30, -10, 30, 20)
      local y = 0
      for art in pairs(FLOORS) do
        fill("solarpunk-" .. art, -20, y, 20, y + 3)
        D[art] = y
        S.create_entity{name = "heat-interface", position = {15.5, y + 1.5}, force = "player"}
          .set_heat_setting{temperature = 1000, mode = "exactly"}
        y = y + 5
      end
      return 600
    end
    steps[#steps + 1] = function()
      for art in pairs(FLOORS) do
        local y = D[art]
        local cold, warm = S.get_tile(-10, y + 1).name, S.get_tile(14, y + 1).name
        expect(cold == "solarpunk-frozen-" .. art, art, "freezes away from heat, got", cold)
        expect(warm == "solarpunk-" .. art, art, "stays thawed by heat, got", warm)
        local c = S.create_entity{name = "character", position = {-10, y + 1}, force = "player"}
        c.mine_tile(S.get_tile(-10, y + 1))
        expect(c.get_item_count("solarpunk-" .. art) == 1, "a frozen", art, "mined gives the plain item")
      end
      return 1
    end
  end
  return {["garden-floors"] = steps}
end
