-- The planter boxes in one chunk share what its air gives them: garden.chunk_absorbs a minute at most.
-- Used by control.lua, which passes its helpers.
return function(say, expect, lab_surface)
  local BOX, TANK = "solarpunk-planter-box", "solarpunk-planter-box-water"
  local MINUTES = 3
  local S, D = nil, {}

  -- Fills a chunk with boxes, two tiles between each and the next, so that none passes water on.
  local function plot(label, cx, count, want, dry)
    local p = {label = label, position = {cx * 32 + 16, 16}, want = want, boxes = {}}
    for i = 0, count - 1 do
      p.boxes[#p.boxes + 1] = S.create_entity{name = BOX, position = {cx * 32 + 2 + i % 8 * 4, 2 + math.floor(i / 8) * 4},
        force = "player", raise_built = true}
    end
    p.dry = dry or 0 -- the first so many boxes get no water
    D[#D + 1] = p
  end
  local function water()
    for _, p in pairs(D) do
      for i, box in pairs(p.boxes) do
        if i > p.dry and box.valid then
          local tank = S.find_entity(TANK, box.position)
          tank.set_fluid(1, {name = "water", amount = 100})
        end
      end
    end
  end
  local left -- half minutes, set by the step before
  local function wait()
    water()
    left = left - 1
    if left >= 0 then return 1800, true end
    return 1
  end
  local function start()
    for _, p in pairs(D) do S.set_pollution(p.position, 50) end
    left = MINUTES * 2
    return 1
  end
  local function measure(when)
    for _, p in pairs(D) do
      local took = (50 - S.get_pollution(p.position)) / MINUTES
      say(when, p.label, "takes", took, "a minute")
      expect(math.abs(took / p.want - 1) < 0.05, when, p.label, "takes", took, "a minute, not", p.want)
    end
  end

  return {["planter-chunk"] = {
    function()
      S = lab_surface("planter-chunk")
      S.request_to_generate_chunks({0, 0}, 14)
      S.force_generate_chunk_requests()
      local tiles = {}
      for x = 0, 32 * 12 - 1 do for y = 0, 31 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end end
      S.set_tiles(tiles, false)
      local p = game.map_settings.pollution
      p.enabled, p.diffusion_ratio = true, 0
      plot("one box", 0, 1, 0.5)
      plot("16 boxes", 2, 16, 8)
      plot("40 boxes", 4, 40, 8)
      plot("16 green boxes and 16 dry ones", 6, 32, 8, 16)
      plot("8 green boxes and 24 dry ones", 8, 32, 4, 24)
      left = 3 * 2 -- until the dry ones are dry
      return 60
    end,
    wait,
    start,
    wait,
    function()
      measure("at first,")
      -- 40 boxes down to 8: those left take their full share again.
      for i, box in pairs(D[3].boxes) do if i > 8 then box.destroy() end end
      D[3].label, D[3].want = "40 boxes less 32", 4
      D[4].dry, D[5].dry = 0, 0 -- a drink for the dry ones
      D[4].want, D[5].want = 8, 8
      left = 5 * 2
      return 120
    end,
    wait,
    start,
    wait,
    function() measure("later,"); return 1 end,
  }}
end
