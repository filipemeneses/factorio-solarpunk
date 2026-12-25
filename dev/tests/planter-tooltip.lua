-- The tooltip of a planter box tells what it cleans now, and when its chunk has all the boxes its air can use.
-- What all boxes of a chunk say together must be what really leaves its air.
-- Used by control.lua, which passes its helpers.
return function(say, expect, lab_surface)
  local BOX, TANK = "solarpunk-planter-box", "solarpunk-planter-box-water"
  local SECOND = 60
  local S, D = nil, {}

  local function fill(box, amount)
    S.find_entity(TANK, box.position).set_fluid(1, {name = "water", amount = amount})
  end
  -- A chunk with boxes two tiles apart, so that none passes water on. `last` is the water of the last one: the others
  -- never run dry.
  local function plot(key, cx, count, air, last)
    local p = {position = {cx * 32 + 16, 16}, air = air, last = last, boxes = {}}
    for i = 0, count - 1 do
      p.boxes[#p.boxes + 1] = S.create_entity{name = BOX, position = {cx * 32 + 2 + i % 8 * 4, 2 + math.floor(i / 8) * 4},
        force = "player", raise_built = true}
    end
    if last and last > 0 then fill(p.boxes[count], last) end
    S.set_pollution(p.position, air)
    D[key] = p
  end
  local function water()
    for _, p in pairs(D) do
      for i, box in pairs(p.boxes) do
        if box.valid and not (p.last and i == #p.boxes) then fill(box, 100) end
      end
    end
  end

  -- What a box says: pollution a minute, or the words in place of a number, and whether its chunk is at its limit.
  local function told(box)
    local said, full
    for _, row in pairs(box.get_tooltip_fields()) do
      if row.name[1] == "solarpunk.absorbs-now" then
        said = row.value[1] == "solarpunk.per-minute" and tonumber(row.value[2]) or row.value[1]
        if said == "solarpunk.absorbs-too-dirty" then expect(row.value[2][2] == "0", "too dirty, but not 0") end
      elseif row.name[1] == "solarpunk.absorbs-limit" then
        full = true
      end
    end
    return said, full or false
  end
  local function check(when, key, want, limit, which)
    local p = D[key]
    for i, box in pairs(p.boxes) do
      if box.valid and (not which or which == i) and (which or not (p.last and i == #p.boxes)) then
        local said, full = told(box)
        expect(said == want and full == limit, when, key, "box", i, "says", said, full, "not", want, limit)
      end
    end
  end
  local function start()
    for _, p in pairs(D) do
      p.from, p.at = S.get_pollution(p.position), game.tick
    end
  end
  -- Leaves out the chunks in `but`, where a box changes its look half way.
  local function measure(when, but)
    for key, p in pairs(D) do
      if not (but and but[key]) then
        local minutes, sum = (game.tick - p.at) / 3600, 0
        for _, box in pairs(p.boxes) do
          local said = box.valid and told(box)
          if type(said) == "number" then sum = sum + said end
        end
        local took = (p.from - S.get_pollution(p.position)) / minutes
        say(when, key, "says", sum, "a minute in all, and takes", took)
        expect(math.abs(took - sum) <= 0.05 * sum + 1e-6, when, key, "says", sum, "but takes", took)
      end
    end
  end

  return {["planter-tooltip"] = {
    function()
      S = lab_surface("planter-tooltip")
      S.request_to_generate_chunks({256, 0}, 12)
      S.force_generate_chunk_requests()
      local tiles = {}
      for x = 0, 32 * 18 - 1 do for y = 0, 31 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end end
      S.set_tiles(tiles, false)
      local p = game.map_settings.pollution
      p.enabled, p.diffusion_ratio, p.ageing = true, 0, 0
      plot("one", 0, 1, 50)
      plot("dry", 2, 1, 50, 0)
      plot("wilting", 4, 1, 50, 50)
      plot("dirty", 6, 1, 100)
      plot("clean", 8, 1, 0)
      plot("16", 10, 16, 50)
      plot("17, one without water", 12, 17, 50, 0)
      plot("20", 14, 20, 50)
      plot("20 in dirty air", 16, 20, 100)
      water()
      return 5 * SECOND
    end,
    function()
      check("at first,", "one", 0.5, false)
      check("at first,", "dry", 0.5, false, 1) -- still green
      check("at first,", "dirty", "solarpunk.absorbs-too-dirty", false)
      check("at first,", "clean", "solarpunk.absorbs-nothing-left", false)
      check("at first,", "16", 0.5, true)
      check("at first,", "17, one without water", 0.47, true)
      check("at first,", "20", 0.4, true)
      check("at first,", "20 in dirty air", "solarpunk.absorbs-too-dirty", false)
      start()
      return 40 * SECOND
    end,
    function() measure("at first,"); return 25 * SECOND end,
    function() water(); return 65 * SECOND end,
    function() -- after 135 s
      water()
      check("later,", "one", 0.5, false)
      check("later,", "dry", 0, false, 1)
      check("later,", "wilting", 0.25, false, 1)
      check("later,", "17, one without water", 0.5, true)
      check("later,", "17, one without water", 0, true, 17)
      start()
      return 20 * SECOND
    end,
    function()
      measure("later,")
      local s = D["16"].boxes
      -- One box more, a copy; it knows nothing of the first one's rows.
      s[17] = s[1].clone{position = {s[1].position.x, s[1].position.y + 16}}
      expect(s[17] and #s[17].get_tooltip_fields() == 0, "a clone starts without rows")
      for i = 17, 20 do D["20"].boxes[i].destroy() end
      S.set_pollution(D.dirty.position, 50)
      S.set_pollution(D.clean.position, 50)
      S.set_pollution(D.one.position, 0)
      fill(D.dry.boxes[1], 100)
      return 5 * SECOND
    end,
    function()
      check("one box more,", "16", 0.47, true)
      check("four boxes less,", "20", 0.5, true)
      check("in clean air again,", "dirty", 0.5, false)
      check("once there is some,", "clean", 0.5, false)
      check("once all is gone,", "one", "solarpunk.absorbs-nothing-left", false)
      D["20"].boxes[16].destroy()
      -- Two boxes move to a chunk with one.
      local s, one = D["16"].boxes, D.one
      S.set_pollution(one.position, 50)
      for i = 16, 17 do
        local at = s[i].position
        expect(s[i].teleport(one.position[1] + (i - 16) * 4 - at.x, 20 - at.y, true), "a box moves")
        one.boxes[#one.boxes + 1], s[i] = s[i], nil
      end
      water()
      return 5 * SECOND
    end,
    function()
      check("without two that moved,", "16", 0.5, false)
      check("with two that moved in,", "one", 0.5, false)
      check("five boxes less,", "20", 0.5, false)
      start()
      return 40 * SECOND
    end,
    function()
      measure("at last,", {dry = true, wilting = true})
      check("on the mend,", "dry", 0.25, false, 1)
      check("dry by now,", "wilting", 0, false, 1)
      fill(D.dry.boxes[1], 100)
      return 90 * SECOND
    end,
    function() check("watered again,", "dry", 0.5, false, 1); return 1 end,
  }}
end
