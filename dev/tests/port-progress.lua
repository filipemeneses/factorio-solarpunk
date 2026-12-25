-- How much of its land a restoration port says is restored. Used by control.lua, which passes its helpers.
return function(say, expect)
  local TOLD = require("numbers").told
  local PORT = "solarpunk-restoration-port"
  local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
  local GRASS = {"grass-1", "grass-2", "grass-3", "grass-4"}
  local HALF = 15 -- of the patch round each port; the rest is concrete, which counts for nothing
  local S, P = nil, {}

  local function put(name, x, y)
    return S.create_entity{name = name, position = {x, y}, force = "player", raise_built = true} or error("can't place " .. name)
  end
  local function fill(cx, half, name)
    local tiles = {}
    for x = -half, half - 1 do for y = -half, half - 1 do tiles[#tiles + 1] = {name = name, position = {cx + x, y}} end end
    S.set_tiles(tiles)
  end
  local function build(key, x, ground, bags)
    S.request_to_generate_chunks({x, 0}, 3)
    S.force_generate_chunk_requests()
    for _, e in pairs(S.find_entities({{x - 80, -80}, {x + 80, 80}})) do if e.type ~= "character" then e.destroy() end end
    fill(x, 70, "grass-1") -- so that no bare ground lies under the concrete
    fill(x, 70, "concrete")
    fill(x, HALF, ground)
    put("electric-energy-interface", x, -8)
    put("substation", x + 3, -5)
    local d = {x = x, port = put(PORT, x, 0), low = 100, high = -1, start = game.tick}
    put("infinity-pipe", x - 2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
    if bags then d.port.insert{name = "solarpunk-fertilizer", count = bags} end
    P[key] = d
  end
  local function shown(d)
    local status = d.port.custom_status
    return status and tonumber(status.label[2]), status and status.label[1]
  end
  -- Counted tile by tile, as a player would.
  local function truth(d)
    local points, all, soil, grass = 0, 0, {}, {}
    for _, name in pairs(SOIL) do soil[name] = true end
    for _, name in pairs(GRASS) do grass[name] = true end
    for x = d.x - 55, d.x + 54 do
      for y = -55, 54 do
        local name = S.get_tile(x, y).name
        local worth = grass[name] and 2 or soil[name] and 1 or name == "sand-1" and 0
        if worth then points, all = points + worth, all + 2 end
      end
    end
    return points / all * 100
  end
  local function watch(d)
    if d.port.disabled_by_script then d.rested = d.rested or game.tick - d.start return end
    local percent, label = shown(d)
    if not percent then return end
    if percent ~= d.last then
      if percent < (d.last or 0) then d.fell = true end
      d.last, d.steps = percent, (d.steps or 0) + 1
      d.off = math.max(d.off or 0, math.abs(truth(d) - percent))
    end
    d.low, d.high, d.labels = math.min(d.low, percent), math.max(d.high, percent), d.labels or {}
    d.labels[label] = true
  end

  return {["port-progress"] = {
    function()
      S = game.surfaces[1]
      S.freeze_daytime = true
      build("sand", 0, "sand-1")
      build("fed", 200, "sand-1", 30)
      build("soil", 400, "dirt-4")
      build("green", 600, "grass-1")
      return 1
    end,
    function()
      for _, d in pairs(P) do watch(d) end
      return 10, not (P.sand.rested and P.fed.rested and P.soil.rested) and game.tick < 60000
    end,
    function()
      for _, key in pairs{"sand", "fed", "soil"} do
        local d = P[key]
        say(key .. ":", d.low, "to", d.high, "percent in", d.steps, "steps,", d.rested, "ticks")
        expect(d.rested and d.steps >= 4 and not d.fell, key .. " goes up", d.steps)
        expect(d.high < 100 and d.high >= 80, key .. " ends short of 100", d.high)
        expect(d.off <= 2, key .. " agrees with the land", d.off)
        expect(select(2, shown(d)) == "solarpunk.land-restored", key .. " ends restored", select(2, shown(d)))
      end
      expect(P.sand.low == 0 and P.fed.low == 0, "sand starts at 0", P.sand.low, P.fed.low)
      expect(P.soil.low >= 48 and P.soil.low <= 52, "soil starts half way", P.soil.low)
      expect(P.fed.labels["solarpunk.port-restoring-fertilized" .. TOLD], "fertilizer is still named")
      expect(not P.sand.labels["solarpunk.port-restoring-fertilized" .. TOLD], "but not without")
      expect(P.green.high == -1, "green land shows no percentage", P.green.high)
      fill(P.sand.x, 6, "sand-1") -- a port at rest finds new bare ground
      P.again = game.tick
      return 10
    end,
    function()
      local percent = shown(P.sand)
      return 10, not percent and game.tick < P.again + 40000
    end,
    function()
      local percent, right = shown(P.sand), truth(P.sand)
      expect(percent and math.abs(percent - right) <= 2, "back at work, it counts afresh", percent, right)
      -- The port counts its land in strips: together they are the whole, no row twice and none left out.
      for _, names in pairs{SOIL, {"sand-1"}, GRASS, {"concrete"}} do
        for _, x in pairs{P.sand.x, P.fed.x} do
          local whole, strips = S.count_tiles_filtered{area = {{x - 55, -55}, {x + 55, 55}}, name = names}, 0
          for top = -55, 45, 10 do strips = strips + S.count_tiles_filtered{area = {{x - 55, top}, {x + 55, top + 10}}, name = names} end
          expect(whole == strips, "strips add up to the whole", names[1], strips, whole)
        end
      end
      -- What a count costs: a whole area, three times over.
      local clock, area, sum = helpers.create_profiler(), {{-55, -55}, {55, 55}}, 0
      for _ = 1, 100 do
        for _, names in pairs{SOIL, {"sand-1"}, GRASS} do sum = sum + S.count_tiles_filtered{area = area, name = names} end
      end
      clock.stop()
      expect(sum > 0, "land to count")
      log({"", "TEST: 100 counts: ", clock})
      return 1
    end,
  }}
end
