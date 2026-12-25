-- The timber fence and wall with their gates, one test each: they cost what they should, stop people but let them, a car and a train through the
-- gate, fall long before a stone wall, never replace one, and wear snow on Aquilo only. The tiles of a gate share out its
-- leaves: a pair on the outer posts, by the gate's width.

local E, N = defines.direction.east, defines.direction.north
local FUEL = require("numbers").fuel

local function test(say, expect, lab_surface, KIND)
  local FENCE, GATE, FROZEN = "solarpunk-" .. KIND, "solarpunk-" .. KIND .. "-gate", "solarpunk-frozen-" .. KIND
  local C = {}

  -- Where the script swaps in another piece, the entity made here is gone by the time the game would return it.
  local function build(name, x, y, direction)
    local made = C.surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
    return made or assert(C.surface.find_entities_filtered{type = "gate", position = {x, y}}[1], name)
  end
  local function swapped(name, x, y, direction, surface)
    surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
  end
  local function row(name, x0, x1, y, direction)
    for x = x0, x1 do build(name, x + 0.5, y + 0.5, direction) end
  end
  -- The gates of a row, by the end of their names.
  local function parts(area)
    local found = C.surface.find_entities_filtered{type = "gate", area = area}
    table.sort(found, function(a, b) return a.position.x + a.position.y < b.position.x + b.position.y end)
    for i, gate in ipairs(found) do found[i] = gate.name:gsub("^" .. GATE:gsub("%-", "%%-"), "") end
    return table.concat(found, " ")
  end
  local function walker(x, y)
    return assert(C.surface.create_entity{name = "character", position = {x, y}, force = "player"})
  end

  local steps =
  {
    function()
      local s = lab_surface(KIND)
      C.surface = s
      local recipes = game.forces.player.recipes
      expect(recipes[FENCE].enabled == (KIND == "timber-fence") and not recipes[GATE].enabled, "only the low fence is there from the start") -- the rest is tested in steps
      expect(prototypes.entity[FENCE].get_max_health() == 50, "50 health")

      -- Two people walk north at a fence, one of them at its two gates. A car follows through the gates.
      row(FENCE, -20, -4, 0) row(GATE, -3, -1, 0, E) row(FENCE, 0, 6, 0)
      C.gates = s.find_entities_filtered{type = "gate", area = {{-3, 0}, {0, 1}}}
      C.blocked, C.passing = walker(-10, 4), walker(-1.5, 4)
      C.car = s.create_entity{name = "car", position = {-1.5, 14}, direction = N, force = "player"}
      C.car.insert{name = FUEL, count = 5}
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
      local open = 0
      for _, gate in pairs(C.gates) do if gate.is_opened() then open = open + 1 end end
      if open == 3 then C.opened = true end
      if C.ticks > 90 then C.car.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight} end
      C.loco.train.speed = C.loco.position.y > -20 and 0.2 or 0
      if C.ticks < 280 then return 1, true end

      expect(C.opened, "all three tiles of the gate stood open at once")
      expect(C.blocked.position.y > 0.5, "the fence stops people", C.blocked.position.y)
      expect(C.passing.position.y < -3, "the gate lets people through", C.passing.position.y)
      expect(C.car.valid and C.car.position.y < -3, "and a car", C.car.valid and C.car.position.y)
      expect(C.loco.valid and C.loco.position.y < -10, "and a train", C.loco.valid and C.loco.position.y)
      for _, gate in pairs(C.gates) do expect(gate.valid and gate.is_closed(), "and closes after them") end
      for _, e in pairs(C.surface.find_entities_filtered{type = {"wall", "gate"}, area = {{-21, -2}, {27, 16}}}) do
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

  steps[#steps + 1] = function()
    local s = C.surface
    -- Gates of one to six tiles, both ways, built from one end and then from the other.
    local dealt = {"", " -right-1", "-left-1-5 -span -right-1-5", "-left-2 -span -span -right-2",
                   "-left-1-5 -span -right-1-5  -right-1", "-left-1-5 -span -right-1-5 -left-1-5 -span -right-1-5"}
    for width, expected in ipairs(dealt) do
      local y = 60 + 4 * width
      for i = 1, width do
        build(GATE, i - 0.5, y + 0.5, E)
        build(GATE, 20.5 + 4 * width, 60.5 + width - i, N)
      end
      local got = parts({{0, y}, {width, y + 1}})
      expect(got == expected, width, "tiles east to west:", got)
      got = parts({{20 + 4 * width, 60}, {21 + 4 * width, 60 + width}})
      expect(got == expected, width, "tiles north to south:", got)
    end
    -- One tile of four mined, another shot: what is left closes its ranks, unharmed where it was unharmed.
    local four = {{0, 76}, {4, 77}}
    local inventory = game.create_inventory(1)
    s.find_entities_filtered{type = "gate", position = {2.5, 76.5}}[1].damage(20, "enemy", "physical")
    s.find_entities_filtered{type = "gate", position = {3.5, 76.5}}[1].mine{inventory = inventory, raise_destroyed = true}
    expect(inventory[1].valid_for_read and inventory[1].name == GATE, "any part mined gives a gate")
    inventory.destroy()
    expect(parts(four) == "-left-1-5 -span -right-1-5", "three left:", parts(four))
    local hurt = s.find_entities_filtered{type = "gate", position = {2.5, 76.5}}[1]
    expect(math.abs(hurt.health - 30) < 0.1, "a changed part keeps its damage", hurt.health)
    s.find_entities_filtered{type = "gate", position = {1.5, 76.5}}[1].die()
    expect(parts(four) == " ", "two single gates left:", parts(four))
    -- A gate the other way round beside one is a gate of its own.
    build(GATE, 0.5, 100.5, E) build(GATE, 1.5, 100.5, N)
    expect(parts({{0, 100}, {2, 101}}) == " ", "crosswise neighbours stay apart")
    -- Nor are a low gate and a tall one the same gate, though either may stand in for the other.
    local other = KIND == "timber-fence" and "solarpunk-timber-wall" or "solarpunk-timber-fence"
    build(GATE, 0.5, 104.5, E) build(other .. "-gate", 1.5, 104.5, E) build(GATE, 2.5, 104.5, E)
    for x, name in pairs{[0.5] = GATE, [1.5] = other .. "-gate", [2.5] = GATE} do
      expect(s.count_entities_filtered{name = name, position = {x, 104.5}} == 1, "low and tall gates stay apart at", x)
    end
    expect(s.can_fast_replace{name = other, position = {-30.5, 4.5}, force = "player"}, "fence and wall replace each other")
    -- A blueprint of any part asks for the ordinary gate, and its row comes out right again.
    local stack = game.create_inventory(1)
    stack[1].set_stack("blueprint")
    stack[1].create_blueprint{surface = s, force = "player", area = {{0, 72}, {3, 73}}}
    local cost = stack[1].cost_to_build
    expect(#cost == 1 and cost[1].name == GATE and cost[1].count == 3, "a blueprint costs gates", serpent.line(cost))
    for _, ghost in pairs(stack[1].build_blueprint{surface = s, force = "player", position = {1.5, 110.5}, build_mode = defines.build_mode.forced}) do
      ghost.revive{raise_revive = true}
    end
    local copy = s.find_entities_filtered{type = "gate", area = {{-5, 105}, {8, 116}}}
    expect(#copy == 3, "three gates from the blueprint", #copy)
    expect(parts({{-5, 105}, {8, 116}}) == "-left-1-5 -span -right-1-5", "with their leaves:", parts({{-5, 105}, {8, 116}}))
    stack.destroy()
    return 1
  end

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
      local frozen = only(s, FROZEN, 0.5, 0.5)
      only(s, FROZEN .. "-gate", 1.5, 0.5, E)
      swapped(GATE, 2.5, 0.5, E, s)
      only(s, FROZEN .. "-gate", 1.5, 0.5, E)
      only(s, FROZEN .. "-gate-right-1", 2.5, 0.5, E)
      -- Mined, the twin gives the ordinary fence; built on Nauvis, it thaws.
      local inventory = game.create_inventory(1)
      frozen.mine{inventory = inventory}
      expect(inventory[1].valid_for_read and inventory[1].name == FENCE, "a frozen fence mined gives a fence")
      inventory.destroy()
      swapped(FROZEN, 0.5, 44.5, nil, lab)
      swapped(FROZEN .. "-gate", 1.5, 44.5, E, lab)
      only(lab, FENCE, 0.5, 44.5)
      only(lab, GATE, 1.5, 44.5, E)
      return 1
    end
  end
  return steps
end

return function(...)
  local say, expect, lab_surface = ...
  return {["timber-fence"] = test(say, expect, lab_surface, "timber-fence"), ["timber-wall"] = test(say, expect, lab_surface, "timber-wall")}
end
