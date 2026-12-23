-- Pets: following a character round walls, past water and back again, napping, sharing a bench with sitters and birds, wandering round home,
-- a stray's visit, and every picture and voice there.

local BENCH = "solarpunk-timber-bench"
local call = function(...) return remote.call("solarpunk-pets", ...) end

local SHEETS = require("__solarpunk__/graphics/pets/sheets")

return function(say, expect, lab_surface)
  local C = {}

  local function pet(name) return call("get", name) end
  local function far(name, at)
    local p = pet(name)
    return math.sqrt((p.x - at.x) ^ 2 + (p.y - at.y) ^ 2)
  end
  local function person(x, y) return C.surface.create_entity{name = "character", position = {x, y}, force = "player"} end
  local function add(name, x, y, leader, extra)
    local options = {animal = "cat", coat = "ginger", surface = C.surface.name, position = {x = x, y = y}, leader = leader}
    for key, value in pairs(extra or {}) do options[key] = value end
    call("add", name, options)
  end
  -- Is anything solid under the pet?
  local function in_something(p)
    if C.surface.get_tile(p.x, p.y).collides_with("player") then return true end
    for _, thing in pairs(C.surface.find_entities_filtered{position = {p.x, p.y}, radius = 0.05, collision_mask = "player"}) do
      if thing.type ~= "character" then return thing.name end
    end
  end

  local steps =
  {
    function()
      C.surface = lab_surface("pets")
      C.surface.request_to_generate_chunks({0, 0}, 6)
      C.surface.force_generate_chunk_requests()
      -- A runner, and a wall with a gap to run round.
      C.runner = person(-20, 0)
      add("runner", -21, 1, C.runner)
      local drawn = pet("runner")
      expect(drawn.drawn and drawn.doing == "sit", "sits where it is put", serpent.line(drawn))
      for y = -6, 6 do C.surface.create_entity{name = "stone-wall", position = {-0.5, y + 0.5}, force = "player"} end
      C.legs, C.leg = {{0.5, -1, 80}, {1, 0, 60}}, nil -- set below
      C.time, C.inside, C.clips, C.most = 0, 0, {}, 0
      return 30
    end,

    -- The character runs at a player's speed: east, round the wall's end, and back to its middle.
    function()
      local route = {{-3, 0}, {-3, 9}, {3, 9}, {3, 0}, {16, 0}}
      C.at = C.at or {x = -20, y = 0, leg = 1}
      local at, step = C.at, 0.15 * 2
      local to = route[at.leg]
      if to then
        local dx, dy = to[1] - at.x, to[2] - at.y
        local left = math.sqrt(dx * dx + dy * dy)
        if left <= step then
          at.x, at.y, at.leg = to[1], to[2], at.leg + 1
        else
          at.x, at.y = at.x + dx / left * step, at.y + dy / left * step
        end
        C.runner.teleport({at.x, at.y})
      end
      local p = pet("runner")
      C.clips[p.clip:match("^%a+")] = true
      C.most = math.max(C.most, far("runner", at))
      if in_something(p) then C.inside = C.inside + 1 end
      C.time = C.time + 2
      if to or p.doing ~= "sit" and C.time < 1500 then return 2, true end
      say("runner: farthest", C.most, "ticks", C.time)
      expect(C.inside == 0, "never inside the wall", C.inside)
      expect(C.most < 9, "keeps up", C.most)
      expect(far("runner", at) < 3, "sits beside its owner", far("runner", at))
      expect(C.clips.run and C.clips.walk and C.clips.down and C.clips.sit, "walks, runs and sits", serpent.line(C.clips))
      call("rest", "runner", game.tick)
      return 120
    end,

    -- Rested enough, it lies down where it is.
    function()
      local p = pet("runner")
      expect(p.doing == "nap" and (p.way == 8 or p.way <= 2), "naps by its owner", serpent.line(p))

      -- Over water: a moat between them. The owner flies off, and comes back.
      local tiles = {}
      for x = 24, 30 do for y = -60, 60 do tiles[#tiles + 1] = {name = "water", position = {x, y}} end end
      C.surface.set_tiles(tiles)
      for i, x in ipairs{18, 20, 22} do C.at.x = x end
      C.runner.teleport({22, 0})
      return 100
    end,
    function()
      expect(far("runner", {x = 22, y = 0}) < 3, "comes to the shore", far("runner", {x = 22, y = 0}))
      C.runner.teleport({27, 0})
      return 60
    end,
    function()
      C.runner.teleport({34, 0})
      return 150
    end,
    function()
      local p = pet("runner")
      expect(p.x < 24 and p.lost and not in_something(p), "waits at the shore", serpent.line(p))
      C.runner.teleport({21, 3})
      return 240
    end,
    function()
      local p = pet("runner")
      expect(not p.lost and far("runner", {x = 21, y = 3}) < 4, "follows again", serpent.line(p))
      -- Far away, past the water: the pet comes from outside the view.
      C.runner.teleport({60, 0})
      C.time = 0
      return 10
    end,
    function()
      C.time = C.time + 10
      if (pet("runner").x < 31 or far("runner", {x = 60, y = 0}) > 4) and C.time < 2400 then return 10, true end
      say("rejoined after", C.time)
      expect(far("runner", {x = 60, y = 0}) < 4, "rejoins", serpent.line(pet("runner")))

      -- Benches: one free, one with a sitter on half 1.
      C.benches = {}
      for i, way in ipairs{defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west} do
        local upright = i % 2 == 0
        local x, y = -60 + i * 8, 40
        C.benches[i] = C.surface.create_entity{name = BENCH, position = {upright and x + 0.5 or x, upright and y or y + 0.5}, direction = way, force = "player", raise_built = true}
        add("bench" .. i, x, y + 4, nil, {animal = i % 2 == 0 and "dog" or "cat", coat = "black"})
        call("rest", "bench" .. i, game.tick + 1e6)
        expect(call("use_bench", "bench" .. i, C.benches[i]) == (i > 1), "a free bench, not seen from behind", i)
      end
      return 1500
    end,
    function()
      for i = 2, 4 do
        local p, b = pet("bench" .. i), C.benches[i].position
        expect(p.doing == "nap" and p.seat, "naps on bench", i, serpent.line(p))
        -- A curled animal lies beside its own spot, each way by another distance.
        local lie = ({[8] = 1, [1] = 2, [2] = 3})[p.way]
        local middle = p.x - b.x + SHEETS[p.animal .. "-middles"][lie].x
        expect(p.y > b.y and math.abs(math.abs(middle) - (i == 3 and 0.42 or 0.11)) < 0.02, "drawn before the bench, in the middle of a seat", i, middle, p.y - b.y)
        expect(p.clip:find("-up-", 1, true), "lifted picture", p.clip)
      end
      expect(not call("use_bench", "runner", C.benches[3]), "one pet to a bench")

      -- Its leader sits down on a bench of their own: it hops up beside them, and down again when they walk off.
      C.sofa = C.surface.create_entity{name = BENCH, position = {62, 3.5}, direction = defines.direction.south, force = "player", raise_built = true}
      C.runner.teleport({62, 5})
      call("set_leader_bench", "runner", C.sofa)
      C.benches[3].destroy()
      return 200
    end,
    function()
      local q = pet("runner")
      expect(q.seat and q.doing == "nap", "sits beside its leader on a bench", serpent.line(q))
      call("set_leader_bench", "runner", nil)
      C.runner.teleport({66, 5})
      C.runner.teleport({68, 5})
      local p = pet("bench3")
      expect(p.doing ~= "nap" and not p.seat, "gets off a bench that is gone", serpent.line(p))
      -- Built over.
      C.surface.create_entity{name = "stone-furnace", position = {p.x, p.y}, force = "player"}
      return 200
    end,
    function()
      local p = pet("bench3")
      expect(not pet("runner").seat and far("runner", {x = 68, y = 5}) < 4, "comes along again", serpent.line(pet("runner")))
      expect(not in_something(p), "leaves when something is built on it", in_something(p), serpent.line(p))

      -- At home in a garden: it wanders, and never far.
      local tiles = {}
      for x = -8, 8 do for y = -48, -36 do tiles[#tiles + 1] = {name = "solarpunk-garden-grass", position = {x, y}} end end
      C.surface.set_tiles(tiles)
      expect(call("has_garden", C.surface.name, {0, -40}) and not call("has_garden", C.surface.name, {0, 40}), "finds the garden")
      add("homely", 0, -42, nil, {animal = "dog", coat = "tan"})
      C.time, C.did, C.farthest, C.walked = 0, {}, 0, 0
      return 20
    end,
    function()
      local p = pet("homely")
      C.did[p.doing] = (C.did[p.doing] or 0) + 1
      C.farthest = math.max(C.farthest, far("homely", {x = 0, y = -42}))
      if C.last then C.walked = C.walked + far("homely", C.last) end
      C.last = p
      if p.doing == "sit" or p.doing == "nap" then call("rest", "homely", game.tick) end
      C.time = C.time + 20
      if C.time < 7200 then return 20, true end
      say("wandering:", serpent.line(C.did), "walked", C.walked, "farthest", C.farthest)
      expect(C.walked > 15, "wanders", C.walked)
      expect(C.farthest < 25, "stays near home", C.farthest)
      expect(C.did.nap, "naps", serpent.line(C.did))

      -- A stray comes from outside the view and settles in the garden.
      call("remove", "homely")
      call("stray", "stray", C.surface.name, {x = 0, y = -40})
      return 30
    end,
    function()
      local p = pet("stray")
      if not p then
        expect(false, "a stray sets out")
        return 1
      end
      expect(math.abs(p.x) > 30 or math.abs(p.y + 40) > 20, "from afar", serpent.line(p))
      C.time = 0
      return 30
    end,
    function()
      local p = pet("stray")
      C.time = C.time + 30
      if p and p.doing ~= "nap" and C.time < 1800 then return 30, true end
      expect(p and p.doing == "nap" and C.surface.get_tile(p.x, p.y).name == "solarpunk-garden-grass", "naps in the garden", serpent.line(p))
      expect(p and not p.claimed, "belongs to nobody yet")
      call("rest", "stray", game.tick)
      C.time, C.moved = 0, false
      return 10
    end,
    function()
      C.time = C.time + 10
      call("rest", "stray", game.tick)
      if pet("stray").doing ~= "go" and C.time < 1800 then return 10, true end
      expect(pet("stray").doing == "go", "then wanders", serpent.line(pet("stray")))

      -- Every look is there.
      for _, animal in pairs{"cat", "dog"} do
        for _, coat in pairs{"ginger", "cream", "tan", "brown", "black", "grey", "slate", "white"} do
          call("set_looks", "runner", animal, coat)
          local q = pet("runner")
          expect(q.animal == animal and q.coat == coat and q.drawn, "looks", animal, coat)
          expect(helpers.is_valid_sprite_path("solarpunk-pet-" .. animal .. "-" .. coat), "button", animal, coat)
        end
        expect(helpers.is_valid_sound_path("solarpunk-pet-" .. animal), "voice", animal)
      end
      expect(helpers.is_valid_sound_path("solarpunk-pet-purr"), "purr")

      -- What many moving pets cost.
      C.crowd = {}
      for i = 1, 20 do
        C.crowd[i] = person(-90 + i, -80)
        add("crowd" .. i, -90 + i, -78, C.crowd[i])
      end
      C.time = 0
      return 10
    end,
    function()
      if C.time == 60 then C.clock = helpers.create_profiler() end
      C.time = C.time + 1
      for i, who in ipairs(C.crowd) do who.teleport({-90 + i + C.time * 0.15, -80}) end
      if C.time < 300 then return 1, true end
      C.clock.stop()
      C.clock.divide(240)
      log{"", "TEST: 20 running pets, each tick: ", C.clock}
      for i = 1, 20 do
        expect(far("crowd" .. i, C.crowd[i].position) < 8, "crowd keeps up", i)
        call("remove", "crowd" .. i)
      end
      C.time = 0
      return 1
    end,
    function() -- the same without them
      if C.time == 60 then C.clock = helpers.create_profiler() end
      C.time = C.time + 1
      for i, who in ipairs(C.crowd) do who.teleport({-90 + i + C.time * 0.15, -80}) end
      if C.time < 300 then return 1, true end
      C.clock.stop()
      C.clock.divide(240)
      log{"", "TEST: without them: ", C.clock}
      return 1
    end,
  }
  return {pets = steps}
end
