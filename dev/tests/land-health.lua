-- Land that wears out in dirty air and heals in clean air: every tile comes back as it was, floors keep
-- their ground, gardens and water stay, a restoration port protects its land, and the setting turns it off.

return function(say, expect)
  local C = {}
  local SIZE = 64 -- the test ground: 4x4 chunks from -64 to 64

  local function call(name, ...) return remote.call("solarpunk-land", name, ...) end
  local function pollute(amount)
    for x = -2, 1 do for y = -2, 1 do C.surface.set_pollution({x * 32, y * 32}, amount) end end
  end
  -- Works until every chunk rests or is forgotten.
  local function settle()
    for _ = 1, 30 do
      call("hurry", 2000)
      local status = call("status")
      if status.chunks == status.resting then return end
    end
    expect(false, "never settles", serpent.line(call("status")))
  end
  -- A chunk that has healed still rests until its next turn, when it is forgotten. Gives every chunk that
  -- turn, and returns how many are left.
  local function left_over()
    call("hurry", call("status").chunks)
    return call("status").chunks
  end
  local function kinds(area)
    local count = {}
    for _, t in pairs(C.surface.find_tiles_filtered{area = area or {{-SIZE, -SIZE}, {SIZE, SIZE}}}) do
      count[t.name] = (count[t.name] or 0) + 1
    end
    return count
  end
  local function snapshot()
    local names = {}
    for _, t in pairs(C.surface.find_tiles_filtered{area = {{-SIZE, -SIZE}, {SIZE, SIZE}}}) do
      names[t.position.x .. ":" .. t.position.y] = t.name
    end
    return names
  end
  local function lay(name, x1, y1, x2, y2)
    local tiles = {}
    for x = x1, x2 - 1 do for y = y1, y2 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    C.surface.set_tiles(tiles, false)
  end

  local steps =
  {
    function()
      C.surface = game.create_surface("land-health", {width = 512, height = 512})
      local surface = C.surface
      surface.request_to_generate_chunks({0, 0}, 5)
      surface.force_generate_chunk_requests()
      for _, e in pairs(surface.find_entities_filtered{}) do e.destroy() end
      expect(surface.pollutant_type and surface.pollutant_type.name == "pollution", "pollutant", surface.pollutant_type)
      local names = {"grass-1", "grass-2", "grass-3", "grass-4", "dry-dirt", "dirt-3", "sand-2", "red-desert-1"}
      for i, name in pairs(names) do lay(name, -SIZE - 40, -SIZE + (i - 1) * 16, SIZE + 40, -SIZE + i * 16) end
      lay("concrete", 0, -SIZE, 8, SIZE)
      lay("solarpunk-garden-grass", 16, -SIZE, 20, SIZE)
      lay("water", 24, -SIZE, 28, SIZE)
      C.before = snapshot()
      pollute(50) -- under the limit
      return 600
    end,
    function()
      expect(call("status").chunks == 0, "clean air makes no records", call("status").chunks)
      pollute(5000)
      return 1200
    end,
    function()
      local status = call("status")
      expect(status.chunks >= 16, "cloud found", serpent.line(status))
      call("set_wear", 0.4)
      settle()
      local half = kinds()
      say("wear 0.4:", serpent.line(half))
      expect(half["grass-1"] and half["dry-dirt"], "patches, not everything at once")
      call("set_wear", 1)
      settle()
      local full = kinds()
      say("wear 1:", serpent.line(full))
      expect((full["sand-1"] or 0) + (full["sand-2"] or 0) > 5000, "mostly sand")
      expect(full["concrete"] == 8 * 128 and full["solarpunk-garden-grass"] == 4 * 128 and full["water"] == 4 * 128, "floors, gardens and water stay")
      expect(full["red-desert-1"] == 16 * 112, "red desert stays", full["red-desert-1"])
      -- A floor over worn ground, lifted again after a while.
      C.worn = C.surface.get_tile(-30, -60)
      expect(C.worn.hidden_tile == "grass-1", "memory", C.worn.name)
      lay("concrete", -30, -60, -26, -56)
      C.surface.clear_pollution()
      call("set_wear", 0)
      settle()
      expect(C.surface.get_tile(-30, -60).name == "concrete", "floor stays")
      local who = C.surface.create_entity{name = "character", position = {-32, -58}, force = "player"}
      for x = -30, -27 do for y = -60, -57 do who.mine_tile(C.surface.get_tile(x, y)) end end
      who.destroy()
      expect(C.surface.get_tile(-30, -60).name ~= "concrete", "floor lifted")
      -- The chunk was already whole and forgotten, so the ground from under the floor needs a new look.
      pollute(5000)
      return 1200
    end,
    function()
      C.surface.clear_pollution()
      call("set_wear", 0)
      settle()
      local after, wrong = snapshot(), 0
      for at, name in pairs(C.before) do
        if after[at] ~= name then
          wrong = wrong + 1
          if wrong < 6 then say("differs at", at, name, "now", after[at]) end
        end
      end
      expect(wrong == 0, wrong, "tiles did not come back")
      expect(left_over() == 0, "healed chunks are forgotten", serpent.line(call("status")))
      -- A port keeps its land.
      C.port = C.surface.create_entity{name = "solarpunk-restoration-port", position = {-40, -40}, force = "player", raise_built = true}
      pollute(5000)
      return 1200
    end,
    function()
      call("set_wear", 1)
      settle()
      local near = kinds({{-64, -64}, {-0, -48}})
      expect(near["grass-1"] == 64 * 16 - 9 or near["grass-1"] > 64 * 16 - 20, "land by a port stays green", serpent.line(near))
      expect(C.surface.get_tile(60, -60).name ~= "grass-1", "land away from it does not", C.surface.get_tile(60, -60).name)
      call("set_wears_out", false)
      C.surface.clear_pollution()
      return 2
    end,
    function()
      call("set_wear", 0)
      settle()
      expect(C.surface.get_tile(60, -60).name == "grass-1", "turned off, the land heals", C.surface.get_tile(60, -60).name)
      expect(left_over() == 0, "and nothing is left to do", serpent.line(call("status")))
      call("set_wears_out", true)
      C.port.destroy{raise_destroy = true}
      pollute(5000)
      return 1200
    end,
    function()
      -- Reading only the tiles that should have changed gives the same land as reading them all.
      C.surface.clear_pollution()
      for _, wear in pairs({0.1, 0.3, 0.6, 0.9, 0.7, 0.4, 0.2, 0}) do
        local count = call("set_wear", wear, true)
        settle()
        -- Both looks must go by the very same wear, or a tile on the brink of changing differs.
        local sum = call("status").wear
        expect(math.abs(sum - wear * count) < 1e-6, "wear stays as set", wear, "in", count, "chunks, sum", sum)
        local quick, differ = snapshot(), 0
        call("set_wear", wear)
        settle()
        for at, name in pairs(snapshot()) do if quick[at] ~= name then differ = differ + 1 end end
        expect(differ == 0, "wear", wear, differ, "tiles differ from a full look")
      end
      local wrong = 0
      for at, name in pairs(snapshot()) do if C.before[at] ~= name then wrong = wrong + 1 end end
      expect(wrong == 0, wrong, "tiles did not come back at the end")
    end,
  }
  return {["land-health"] = steps}
end
