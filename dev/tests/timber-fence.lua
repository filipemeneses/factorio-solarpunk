-- The timber fence and gate: they cost what they should, stop people but let them, a car and a train through the
-- gate, fall long before a stone wall, never replace one, and wear snow on Aquilo only.

local FENCE, GATE = "solarpunk-timber-fence", "solarpunk-timber-fence-gate"
local E, N = defines.direction.east, defines.direction.north

return function(say, expect, lab_surface)
  local C = {}

  local function build(name, x, y, direction)
    return assert(C.surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}, name)
  end
  -- Where the script swaps in the twin, the entity made here is gone by the time the game would return it.
  local function swapped(name, x, y, direction, surface)
    surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
  end
  local function row(name, x0, x1, y, direction)
    for x = x0, x1 do build(name, x + 0.5, y + 0.5, direction) end
  end
  local function walker(x, y)
    return assert(C.surface.create_entity{name = "character", position = {x, y}, force = "player"})
  end

  local steps =
  {
    function()
      local s = lab_surface("timber-fence")
      C.surface = s
      local recipes = game.forces.player.recipes
      expect(recipes[FENCE].enabled and recipes[GATE].enabled, "both from the start")
      expect(prototypes.entity[FENCE].get_max_health() == 50, "50 health")

      -- Two people walk north at a fence, one of them at its two gates. A car follows through the gates.
      row(FENCE, -20, -4, 0) row(GATE, -3, -1, 0, E) row(FENCE, 0, 6, 0)
      C.gate = s.find_entity(GATE, {-1.5, 0.5})
      C.blocked, C.passing = walker(-10, 4), walker(-1.5, 4)
      C.car = s.create_entity{name = "car", position = {-1.5, 14}, direction = N, force = "player"}
      C.car.insert{name = "coal", count = 5}
      C.car.set_driver(walker(-8, 14))

      -- A train through a gate in a fence, and a gate across a north-south fence.
      for y = -29, 29, 2 do build("straight-rail", 21, y, N) end
      row(FENCE, 16, 19, 0) row(GATE, 20, 21, 0, E) row(FENCE, 22, 25, 0)
      C.loco = build("locomotive", 21, 22, N)
      for y = 10, 12 do build(FENCE, 10.5, y + 0.5) end
      build(GATE, 10.5, 13.5, N)
      build(FENCE, 10.5, 14.5)

      -- What may take whose place.
      build("stone-wall", -30.5, 0.5)
      build(FENCE, -30.5, 4.5)
      local function replaces(name, y, direction)
        return s.can_fast_replace{name = name, position = {-30.5, y}, direction = direction, force = "player"}
      end
      expect(not replaces(FENCE, 0.5), "a fence never replaces a stone wall")
      expect(replaces(GATE, 4.5, E), "a gate replaces a fence")
      expect(not s.can_place_entity{name = FENCE, position = {-30.5, 0.5}, force = "player"}, "nor stands on one")

      -- The same bites on a fence, a gate and a stone wall.
      for name, x in pairs({[FENCE] = 30.5, [GATE] = 34.5, ["stone-wall"] = 38.5}) do
        local e = build(name, x, 10.5, name == GATE and E or nil)
        for _ = 1, 8 do if e.valid then e.damage(7, "enemy", "physical") end end
        expect(e.valid == (name == "stone-wall"), "after eight small bites", name, e.valid)
      end
      -- Biters beside a fence take no notice of it.
      row(FENCE, 40, 48, -20)
      C.biters = {}
      for i = 1, 5 do C.biters[i] = s.create_entity{name = "small-biter", position = {40 + 1.5 * i, -17}, force = "enemy"} end
      C.ticks, C.opened = 0, false
      return 2
    end,
    function()
      C.ticks = C.ticks + 1
      local north = {walking = true, direction = N}
      C.blocked.walking_state = north
      C.passing.walking_state = {walking = C.passing.position.y > -6, direction = N}
      if C.gate.is_opened() then C.opened = true end
      if C.ticks > 90 then C.car.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight} end
      C.loco.train.speed = C.loco.position.y > -20 and 0.2 or 0
      if C.ticks < 280 then return 1, true end

      expect(C.opened, "the gate opened")
      expect(C.blocked.position.y > 0.5, "the fence stops people", C.blocked.position.y)
      expect(C.passing.position.y < -3, "the gate lets people through", C.passing.position.y)
      expect(C.car.valid and C.car.position.y < -3, "and a car", C.car.valid and C.car.position.y)
      expect(C.loco.valid and C.loco.position.y < -10, "and a train", C.loco.valid and C.loco.position.y)
      expect(C.gate.valid and C.gate.is_closed(), "and closes after them")
      for _, e in pairs(C.surface.find_entities_filtered{name = {FENCE, GATE}, area = {{-21, -2}, {27, 16}}}) do
        expect(e.health == e.max_health, "unharmed", e.name, e.position.x, e.position.y)
      end
      local bitten = 0
      for _, e in pairs(C.surface.find_entities_filtered{name = FENCE, area = {{39, -21}, {50, -18}}}) do
        if e.health < e.max_health then bitten = bitten + 1 end
      end
      expect(bitten == 0, "biters leave a fence alone", bitten)
      expect(C.surface.count_entities_filtered{name = FENCE .. "-remnants"} == 1, "fence remnants")
      expect(C.surface.count_entities_filtered{name = GATE .. "-remnants"} == 1, "gate remnants")
      return 1
    end,
  }

  if script.active_mods["space-age"] then
    steps[#steps + 1] = function()
      local lab = C.surface
      for pressure, allowed in pairs({[0] = false, [300] = true, [1000] = true}) do
        lab.set_property("pressure", pressure)
        for _, name in pairs({FENCE, GATE}) do
          expect(lab.can_place_entity{name = name, position = {0.5, 40.5}, direction = E, force = "player"} == allowed, name, "at", pressure, "hPa")
        end
      end
      local s = game.planets["aquilo"].create_surface()
      s.request_to_generate_chunks({0, 0}, 1)
      s.force_generate_chunk_requests()
      for _, e in pairs(s.find_entities({{-20, -20}, {20, 20}})) do if e.type ~= "character" then e.destroy() end end
      local tiles = {}
      for x = -10, 10 do for y = -10, 10 do tiles[#tiles + 1] = {name = "ice-platform", position = {x, y}} end end
      s.set_tiles(tiles)
      swapped(FENCE, 0.5, 0.5, nil, s)
      swapped(GATE, 1.5, 0.5, E, s)
      local function only(surface, name, x, y, direction)
        local here = surface.find_entities_filtered{type = {"wall", "gate"}, position = {x, y}}
        expect(#here == 1 and here[1].name == name, name, "expected, got", here[1] and here[1].name, #here)
        if direction then expect(here[1].direction == direction, "its direction kept") end
        return here[1]
      end
      local frozen = only(s, "solarpunk-frozen-timber-fence", 0.5, 0.5)
      only(s, "solarpunk-frozen-timber-fence-gate", 1.5, 0.5, E)
      -- Mined, the twin gives the ordinary fence; built on Nauvis, it thaws.
      local inventory = game.create_inventory(1)
      frozen.mine{inventory = inventory}
      expect(inventory[1].valid_for_read and inventory[1].name == FENCE, "a frozen fence mined gives a fence")
      inventory.destroy()
      swapped("solarpunk-frozen-timber-fence", 0.5, 44.5, nil, lab)
      swapped("solarpunk-frozen-timber-fence-gate", 1.5, 44.5, E, lab)
      only(lab, FENCE, 0.5, 44.5)
      only(lab, GATE, 1.5, 44.5, E)
      return 1
    end
  end
  return {["timber-fence"] = steps}
end
