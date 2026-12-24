-- Measurements for research/balance.md. They check little: they print what each power source and each kind of ground
-- really does, so the tables can be made again after a change. Used by control.lua, which passes its helpers.
--   balance-power   average, least and night power over nine days       (-Ticks 240000)
--   balance-air     pollution one chunk of each kind takes up           (-Ticks 60000)
--   balance-cloud   how far a base's pollution spreads, by what grows round it (-Ticks 500000)
--   balance-land    the small base on land that never wears (-grass), wears as far as its air asks for (-worn), or is
--                   all sand (-sand)   (-Ticks 800000, 8 minutes)
--   balance-drive   the top speed of a car and a rover, and walking, on grass, soil and sand   (-Ticks 20000)
--   balance-garden-small, balance-garden-mid   what grows in and beside a base (-Ticks 500000)
--   balance-port    the trees a restoration port leaves in a desert     (-Ticks 240000)
return function(say, expect, lab_surface)
  local S, B = nil, {}
  local BOX, SPRINKLER = "solarpunk-planter-box", "solarpunk-sprinkler"

  local function round(value, digits) return string.format("%." .. (digits or 2) .. "f", value) end
  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(extra or {}) do spec[key] = value end
    return S.create_entity(spec)
  end
  local function open_surface(name, chunks, tile)
    local surface = lab_surface(name)
    surface.request_to_generate_chunks({0, 0}, chunks)
    surface.force_generate_chunk_requests()
    if tile then
      local tiles, half = {}, chunks * 32
      for x = -half, half + 31 do
        for y = -half, half + 31 do tiles[#tiles + 1] = {name = tile, position = {x, y}} end
        if #tiles > 60000 then surface.set_tiles(tiles, false); tiles = {} end
      end
      surface.set_tiles(tiles, false)
    end
    return surface
  end

  -- Power --------------------------------------------------------------------------------------------
  local DAYS, SAMPLE = 9, 50
  local power = {
    function()
      S = open_surface("balance-power", 8)
      S.freeze_daytime = false
      S.show_clouds = false
      B = {}
      local x = -240
      local function network(label, build)
        build(x)
        put("medium-electric-pole", x, 3.5)
        B[label] = {sink = put("solarpunk-tests-sink", x, 2.6), total = 0, night = 0, least = math.huge, most = 0}
        x = x + 40
      end
      network("solar panel", function(at) put("solar-panel", at, 0) end)
      network("tracker, clear", function(at) put("solarpunk-sunflower-tracker", at, 0) end)
      network("tracker, packed", function(at) for i = -1, 1 do put("solarpunk-sunflower-tracker", at + i * 3, 0) end end)
      network("wind turbine", function(at) put("solarpunk-wind-turbine", at, 0) end)
      network("timber wind turbine", function(at) put("solarpunk-timber-wind-turbine", at, 0) end)
      network("wind turbine 2", function(at) put("solarpunk-wind-turbine-2", at, 0) end)
      network("wind pole", function(at) put("solarpunk-wind-pole", at, 0) end)
      -- A lily needs deep water.
      local tiles = {}
      for i = -6, 5 do for j = -28, -14 do tiles[#tiles + 1] = {name = "deepwater", position = {x + i, j}} end end
      S.set_tiles(tiles)
      put("solarpunk-sun-lily", x, -19)
      put("medium-electric-pole", x, -12.5)
      B["sun lily"] = {sink = put("solarpunk-tests-sink", x, -11.6), total = 0, night = 0, least = math.huge, most = 0}
      return 300
    end,
    function()
      for _, d in pairs(B) do d.sink.energy = 0 end
      B.left, B.nights = DAYS * S.ticks_per_day / SAMPLE, 0
      return SAMPLE
    end,
    function()
      local left, nights = B.left, B.nights
      B.left, B.nights = nil, nil
      local dark = S.daytime >= S.evening and S.daytime < S.morning
      if dark then nights = nights + 1 end
      for _, d in pairs(B) do
        local kw = d.sink.energy / SAMPLE * 60 / 1000
        d.sink.energy = 0
        d.total, d.least, d.most = d.total + kw, math.min(d.least, kw), math.max(d.most, kw)
        if dark then d.night = d.night + kw end
      end
      B.left, B.nights = left - 1, nights
      if B.left > 0 then return SAMPLE, true end
      return 1
    end,
    function()
      local samples, nights = DAYS * S.ticks_per_day / SAMPLE, B.nights
      B.left, B.nights = nil, nil
      for label, d in pairs(B) do
        expect(d.total > 0, label, "delivers power")
        say(label .. ": average", round(d.total / samples, 1), "kW, least", round(d.least, 1), "most", round(d.most, 1),
          "average in full night", round(d.night / nights, 1))
      end
      return 1
    end,
  }

  -- Air ---------------------------------------------------------------------------------------------
  -- Fills a chunk with planter boxes, one spot in sixteen a sprinkler, and returns the sprinklers.
  local function pack_boxes(cx, cy, sprinklers)
    for i = 0, 15 do
      for j = 0, 15 do
        local x, y = cx * 32 + i * 2 + 1, cy * 32 + j * 2 + 1
        if i % 4 == 1 and j % 4 == 1 then sprinklers[#sprinklers + 1] = put(SPRINKLER, x - 0.5, y - 0.5)
        else put(BOX, x, y) end
      end
    end
  end
  local function water(sprinklers)
    for _, s in pairs(sprinklers) do s.set_fluid(1, {name = "water", amount = s.get_fluid_capacity(1)}) end
  end
  local function each_tile(cx, cy, name)
    local tiles = {}
    for x = 0, 31 do for y = 0, 31 do tiles[#tiles + 1] = {name = name, position = {cx * 32 + x, cy * 32 + y}} end end
    S.set_tiles(tiles, false)
  end
  local START = 50 -- pollution, in clean air
  local air = {
    function()
      S = open_surface("balance-air", 14, "refined-concrete")
      local p = game.map_settings.pollution
      p.enabled, p.diffusion_ratio = true, 0
      B = {plots = {}, sprinklers = {}}
      local at = 0
      local function plot(label, build, dirt)
        local cx, cy = -12 + at % 12 * 2, -12 + math.floor(at / 12) * 2
        at = at + 1
        build(cx, cy)
        B.plots[#B.plots + 1] = {label = label, position = {cx * 32 + 16, cy * 32 + 16}, dirt = dirt or START}
      end
      local function trees(name, step)
        return function(cx, cy)
          for i = 0, 31, step do for j = 0, 31, step do put(name, cx * 32 + i + 0.5, cy * 32 + j + 0.5) end end
        end
      end
      plot("refined concrete", function() end)
      for _, tile in pairs{"grass-1", "dirt-1", "sand-1", "red-desert-1", "water", "solarpunk-garden-grass", "solarpunk-flower-carpet",
                           "solarpunk-flagstone-lawn", "solarpunk-grass-pavers", "solarpunk-overgrown-concrete",
                           "solarpunk-overgrown-refined-concrete", "solarpunk-stone-brick-path", "landfill"} do
        plot(tile, function(cx, cy) each_tile(cx, cy, tile) end)
      end
      plot("256 trees", trees("tree-01", 2))
      plot("256 trees, pollution 400", trees("tree-01", 2), 400)
      plot("256 dead trees", trees("dead-grey-trunk", 2))
      plot("240 planter boxes", function(cx, cy) pack_boxes(cx, cy, B.sprinklers) end)
      plot("240 planter boxes, pollution 400", function(cx, cy) pack_boxes(cx, cy, B.sprinklers) end, 400)
      plot("240 planter boxes, clean air", function(cx, cy) pack_boxes(cx, cy, B.sprinklers) end, 0)
      plot("240 planter boxes, no water", function(cx, cy)
        for i = 0, 15 do for j = 0, 14 do put(BOX, cx * 32 + i * 2 + 1, cy * 32 + j * 2 + 1) end end
      end)
      water(B.sprinklers)
      B.minutes = 0
      return 60
    end,
    function() -- each minute: what went, then back to where it was
      water(B.sprinklers)
      local stats = game.get_pollution_statistics(S)
      local boxes = stats.get_output_count(BOX)
      for _, plot in pairs(B.plots) do
        local now = S.get_pollution(plot.position)
        if B.minutes > 0 then plot[B.minutes] = plot.dirt - now end
        S.set_pollution(plot.position, plot.dirt)
      end
      if B.minutes > 0 then B.shown = boxes - B.boxes end
      B.boxes = boxes
      B.minutes = B.minutes + 1
      if B.minutes <= 10 then return 3600, true end
      return 1
    end,
    function()
      for _, plot in pairs(B.plots) do
        say(plot.label .. ": takes up a minute, first", round(plot[1], 3), "second", round(plot[2], 3), "tenth", round(plot[10], 3))
      end
      say("the statistics say planter boxes took", round(B.shown, 1), "in the last minute")
      return 1
    end,
  }

  -- A base in the middle of grassland, and what stands round it ----------------------------------------
  local RADIUS, HOURS = 22, 2
  local function cloud(emits, ring)
    return {
      function()
        S = open_surface("balance-cloud", RADIUS, "grass-1")
        B = {sprinklers = {}, minute = 0}
        for cx = -4, 4 do
          for cy = -4, 4 do
            if ring(math.max(math.abs(cx), math.abs(cy)), cx, cy) then pack_boxes(cx, cy, B.sprinklers) end
          end
        end
        return 60
      end,
      function()
        B.minute = B.minute + 0.25
        water(B.sprinklers)
        for cx = -1, 0 do for cy = -1, 0 do S.pollute({cx * 32 + 16, cy * 32 + 16}, emits / 16) end end
        if B.minute < HOURS * 60 then return 900, true end
        return 1
      end,
      function()
        local reach, dirty, most, total = 0, 0, 0, 0
        for cx = -RADIUS, RADIUS do
          for cy = -RADIUS, RADIUS do
            local now = S.get_pollution({cx * 32 + 16, cy * 32 + 16})
            if now > 0.5 then reach = reach + 1 end
            if now > 60 then dirty = dirty + 1 end
            most, total = math.max(most, now), total + now
          end
        end
        local looks = {0, 0, 0}
        for _, box in pairs(S.find_entities_filtered{name = BOX}) do
          local look = (box.graphics_variation - 1) % 3 + 1
          looks[look] = looks[look] + 1
        end
        say(emits, "a minute for", HOURS, "hours: polluted chunks", reach, "above 60:", dirty, "most", round(most, 0), "in the air", round(total, 0),
          "| boxes green", looks[1], "wilting", looks[2], "dry", looks[3], "| boxes took",
          round(game.get_pollution_statistics(S).get_output_count(BOX) / HOURS / 60, 1), "a minute")
        return 1
      end,
    }
  end

  -- The same base on land that has worn ---------------------------------------------------------------
  local function land(emits, chunks, hours, look)
    local function worn_out() -- the land catches up with the air at once, instead of in four hours
      local dirty = {}
      for cx = -chunks, chunks - 1 do
        for cy = -chunks, chunks - 1 do
          if S.get_pollution({cx * 32, cy * 32}) > 60 then dirty[#dirty + 1] = {cx, cy} end
        end
      end
      remote.call("solarpunk-land", "watch", S.index, dirty)
      for _ = 1, 2 do -- the second time each chunk knows its neighbours' wear
        remote.call("solarpunk-land", "age", 4 * 60 * 60 * 60)
        remote.call("solarpunk-land", "hurry", #dirty * 90)
      end
    end
    return {
      function()
        S = open_surface("balance-land", chunks, look == "sand" and "sand-1" or "grass-1")
        remote.call("solarpunk-land", "set_wears_out", look == "worn")
        B = {quarter = 0}
        return 60
      end,
      function()
        B.quarter = B.quarter + 1
        for cx = -1, 0 do for cy = -1, 0 do S.pollute({cx * 32 + 16, cy * 32 + 16}, emits / 16) end end
        if look == "worn" and B.quarter % 120 == 0 then worn_out() end
        if B.quarter < hours * 240 then return 900, true end
        return 1
      end,
      function()
        local reach, dirty, most = 0, 0, 0
        for cx = -chunks, chunks - 1 do
          for cy = -chunks, chunks - 1 do
            local now = S.get_pollution({cx * 32 + 16, cy * 32 + 16})
            if now > 0.5 then reach = reach + 1 end
            if now > 60 then dirty = dirty + 1 end
            most = math.max(most, now)
          end
        end
        say(emits, "a minute for", hours, "hours,", look .. ": polluted chunks", reach, "of", 4 * chunks * chunks, "above 60:", dirty, "most", round(most, 0),
          "| tiles of sand", S.count_tiles_filtered{name = {"sand-1", "sand-2"}}, "soil", S.count_tiles_filtered{name = {"dry-dirt", "dirt-1", "dirt-2", "dirt-4", "dirt-6"}})
        return 1
      end,
    }
  end

  local drive = {
    function()
      S = open_surface("balance-drive", 12)
      B = {}
      for i, tile in ipairs({"grass-1", "dirt-4", "sand-1"}) do
        local tiles, y = {}, i * 60 - 120
        for x = -350, 349 do for dy = -20, 19 do tiles[#tiles + 1] = {name = tile, position = {x, y + dy}} end end
        S.set_tiles(tiles, false)
        for j, name in ipairs({"car", "solarpunk-solar-rover", "character"}) do
          local at = {-340, y + j * 10 - 20}
          local who = S.create_entity{name = "character", position = at, force = "player"}
          local ride = who
          if name ~= "character" then
            ride = put(name, at[1], at[2], {direction = defines.direction.east})
            ride.orientation = 0.25
            if ride.burner then ride.burner.inventory.insert{name = "coal", count = 50} end
            ride.set_driver(who)
          end
          B[#B + 1] = {who = who, ride = ride, label = name .. " on " .. tile, top = 0, walks = ride == who}
        end
      end
      B.left = 600
      return 10
    end,
    function()
      B.left = B.left - 1
      for _, d in ipairs(B) do
        if d.walks then d.who.walking_state = {walking = true, direction = defines.direction.east}
        else d.who.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight} end
        if d.ride.position.x < 300 then
          local x = d.ride.position.x
          if d.x then d.top = math.max(d.top, x - d.x) end
          d.x = x
        else d.x = nil; if d.ride.type == "car" then d.ride.speed = 0 end end
      end
      if B.left > 0 then return 1, true end
      return 1
    end,
    function()
      for _, d in ipairs(B) do say(d.label .. ": top speed", round(d.top * 60 * 3.6, 1), "km/h") end
      return 1
    end,
  }

  -- Gardens in a base and beside it: a chunk of the base, and those next to it in a row ------------------------------
  local PLANTS, REPORT = {"solarpunk-garden-pond", "solarpunk-timber-canopy"}, 60
  local TIERS = {"solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden",
                 "solarpunk-flower-carpet"}
  local function gardens(emits, hours)
    return {
      function()
        S = open_surface("balance-garden", 27, "grass-1")
        B = {sprinklers = {}, chunks = {}, minute = 0}
        for cx = 0, 9 do
          local x, y = cx * 32, 0
          local c = {cx = cx, box = put(BOX, x + 24, y + 8), at = {x + 16, y + 16}, lawn = {{x, y + 16}, {x + 16, y + 32}}}
          B.sprinklers[#B.sprinklers + 1] = put(SPRINKLER, x + 26.5, y + 8.5)
          for i, name in pairs(PLANTS) do c[i] = put(name, x + 24, y + 12 + i * 7) end
          local tiles = {}
          for i = 0, 15 do for j = 16, 31 do tiles[#tiles + 1] = {name = TIERS[1], position = {x + i, y + j}} end end
          S.set_tiles(tiles, false, false, false, true)
          B.chunks[#B.chunks + 1] = c
        end
        return 60
      end,
      function()
        B.minute = B.minute + 0.25
        water(B.sprinklers)
        for cx = -1, 0 do for cy = -1, 0 do S.pollute({cx * 32 + 16, cy * 32 + 16}, emits / 16) end end
        if B.minute % REPORT == 0 then
          for _, c in pairs(B.chunks) do
            local lawn = {}
            for i, name in pairs(TIERS) do lawn[i] = S.count_tiles_filtered{area = c.lawn, name = name} end
            local x, y = c.box.position.x, c.box.position.y
            say(emits, "a minute, hour", B.minute / 60, "chunk", c.cx, "pollution", round(S.get_pollution(c.at), 0),
              "| box look", (c.box.graphics_variation - 1) % 3 + 1, "garden",
              S.count_tiles_filtered{area = {{x - 7, y - 7}, {x + 7, y + 7}}, name = TIERS},
              "| lawn", table.concat(lawn, " "), "| pond", (c[1].graphics_variation - 1) % 4 + 1,
              "canopy", (c[2].graphics_variation - 1) % 4 + 1)
          end
        end
        if B.minute < hours * 60 then return 900, true end
        return 1
      end,
    }
  end

  -- What a restoration port leaves -------------------------------------------------------------------
  local port = {
    function()
      S = open_surface("balance-port", 3, "sand-1")
      put("electric-energy-interface", 6, 0)
      put("medium-electric-pole", 3.5, 0)
      B = {port = put("solarpunk-restoration-port", 0, 0), minute = 0}
      return 60
    end,
    function()
      B.port.set_fluid(1, {name = "water", amount = B.port.get_fluid_capacity(1)})
      B.minute = B.minute + 0.25
      if B.minute < 60 then return 900, true end
      return 1
    end,
    function()
      local area = {{-55, -55}, {55, 55}}
      local trees = S.count_entities_filtered{area = area, type = {"tree", "plant"}}
      local sand = S.count_tiles_filtered{area = area, name = "sand-1"}
      say("a port leaves", trees, "trees and", sand, "sand of 12100 tiles;", round(trees * 1024 / 12100, 1), "trees a chunk")
      return 1
    end,
  }

  -- The game's own land, for comparison -----------------------------------------------------------------
  local wild = {
    function()
      S = game.surfaces.nauvis
      S.request_to_generate_chunks({0, 0}, 16)
      S.force_generate_chunk_requests()
      local tiles, trees = {}, {}
      for cx = -16, 15 do
        for cy = -16, 15 do
          local area = {{cx * 32, cy * 32}, {cx * 32 + 32, cy * 32 + 32}}
          local taken = 0
          for _, tree in pairs(S.find_entities_filtered{area = area, type = "tree"}) do
            taken = taken - (tree.prototype.emissions_per_second.pollution or 0) * 60
          end
          trees[#trees + 1] = taken
        end
      end
      table.sort(trees)
      local sum = 0
      for _, taken in pairs(trees) do sum = sum + taken end
      local function at(share) return round(trees[math.max(1, math.floor(#trees * share))], 1) end
      say("trees of", #trees, "wild chunks take up a minute: average", round(sum / #trees, 1), "half", at(0.5), "nine in ten", at(0.9), "densest", at(1))
      return 1
    end,
  }

  local function none() return false end
  local tests = {["balance-power"] = power, ["balance-air"] = air, ["balance-port"] = port, ["balance-wild"] = wild}
  for _, look in pairs({"grass", "worn", "sand"}) do tests["balance-land-" .. look] = land(450, 16, 3, look) end
  tests["balance-drive"] = drive
  -- The base is the four chunks round (0, 0), so the ring is what touches them.
  local function touching(cx, cy) return cx >= -2 and cx <= 1 and cy >= -2 and cy <= 1 and not (cx >= -1 and cx <= 0 and cy >= -1 and cy <= 0) end
  local function next_out(cx, cy) return cx >= -3 and cx <= 2 and cy >= -3 and cy <= 2 and not (cx >= -2 and cx <= 1 and cy >= -2 and cy <= 1) end
  tests["balance-cloud-small"] = cloud(450, none)
  tests["balance-cloud-small-boxes"] = cloud(450, function(_, cx, cy) return touching(cx, cy) end)
  tests["balance-cloud-small-half"] = cloud(450, function(_, cx, cy) return touching(cx, cy) and (cx + cy) % 2 == 0 end)
  tests["balance-cloud-small-four"] = cloud(450, function(_, cx, cy) return touching(cx, cy) and (cx * 2 + cy * 2 + 2) % 4 == 0 and (cx == -2 or cx == 1) ~= (cy == -2 or cy == 1) end)
  tests["balance-cloud-small-inside"] = cloud(450, function(_, cx, cy) return cx >= -2 and cx <= 1 and cy >= -2 and cy <= 1 end)
  tests["balance-cloud-mid"] = cloud(2000, none)
  tests["balance-cloud-mid-boxes"] = cloud(2000, function(_, cx, cy) return touching(cx, cy) end)
  tests["balance-cloud-mid-far"] = cloud(2000, function(_, cx, cy) return next_out(cx, cy) end)
  tests["balance-garden-small"] = gardens(450, 2)
  tests["balance-garden-mid"] = gardens(2000, 2)
  return tests
end
