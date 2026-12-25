-- Pets: following a character round walls, past water and back again, napping, sharing a bench with sitters and birds, wandering round home,
-- a stray's visit, and every picture and voice there.

local BENCH = "solarpunk-timber-bench"
local call = function(...) return remote.call("solarpunk-pets", ...) end

local pet_window = require("__solarpunk__/scripts/pet-window")
local fitting_name = require("__solarpunk__/scripts/pet-name")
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
      for bytes, letter in pairs{"a", "\195\169", "\228\184\173", "\240\159\144\177"} do
        local most = 60 / bytes
        for typed = most - 1, most + 2 do
          local name = fitting_name(letter:rep(typed))
          expect(name == letter:rep(math.min(typed, most)), typed, "letters of", bytes, "bytes make a name of", #name / bytes)
        end
      end
      expect(fitting_name("a" .. ("\228\184\173"):rep(20)) == "a" .. ("\228\184\173"):rep(19), "half a letter goes")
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
      return 90 -- after 3 seconds it may come from outside the view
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
      C.time, C.last = 0, nil
      return 10
    end,
    function()
      C.time = C.time + 10
      if C.last and far("runner", C.last) > 8 then
        local p = pet("runner")
        C.edge = math.max(math.abs(p.x - 60) / 36, math.abs(p.y) / 24)
      end
      C.last = pet("runner")
      if (pet("runner").x < 31 or far("runner", {x = 60, y = 0}) > 4) and C.time < 2400 then return 10, true end
      say("rejoined after", C.time)
      expect(far("runner", {x = 60, y = 0}) <= 4, "rejoins", serpent.line(pet("runner")))
      expect(C.edge and C.edge > 0.85, "from outside the view", C.edge)
      C.last = nil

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

  -- Riding along on the bicycle and the rover.
  local RIDDEN, ROVER = "solarpunk-bicycle-ridden", "solarpunk-solar-rover"
  local R = {}
  local function vehicle(name, x, y)
    local car = C.surface.create_entity{name = name, position = {x, y}, direction = defines.direction.east, force = "player", raise_built = true}
    car.orientation = 0.25
    return car
  end
  local function drive(car) car.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight} end
  local rides =
  {
    function()
      C.surface = lab_surface("pet-rides")
      C.surface.request_to_generate_chunks({0, 0}, 6)
      C.surface.force_generate_chunk_requests()
      R.bike, R.rider = vehicle(RIDDEN, -60, 0), person(-60, 3)
      R.bike.set_driver(R.rider) -- an empty one is parked at once
      add("bike", -66, 1, R.rider)
      R.rover, R.driver, R.mate = vehicle(ROVER, -60, 20), person(-60, 24), person(-58, 24)
      add("rover1", -65, 21, R.driver)
      add("rover2", -65, 19, R.mate, {animal = "dog", coat = "tan"})
      add("rover3", -65, 23, R.mate)
      R.fast, R.racer = vehicle(ROVER, -60, 40), person(-60, 44)
      add("late", -66, 40, R.racer)
      R.wall, R.shut = vehicle(ROVER, -60, 60), person(-60, 64)
      R.wall.set_driver(R.shut) -- or it would walk round before
      for x = -69, -63 do for y = 55, 65 do -- all round the pet, or it would walk round it
        if x == -69 or x == -63 or y == 55 or y == 65 then C.surface.create_entity{name = "stone-wall", position = {x - 0.5, y + 0.5}, force = "player"} end
      end end
      add("behind", -66, 60, R.shut)
      drive(R.bike) -- off at once: the pet has to catch up
      return 60
    end,
    function()
      R.rover.set_driver(R.driver)
      R.rover.set_passenger(R.mate)
      R.fast.set_driver(R.racer)
      R.fast.speed = 0.5
      return 100
    end,
    function()
      local p = pet("bike")
      say("bicycle at", R.bike.position.x, "km/h", R.bike.speed * 216, serpent.line(p))
      expect(p.doing == "ride" and p.ride == R.bike.unit_number, "catches up with a bicycle and hops on", serpent.line(p))
      local seats = {}
      for i = 1, 3 do
        local q = pet("rover" .. i)
        if q.doing == "ride" then seats[q.on] = (seats[q.on] or 0) + 1 end
      end
      expect(seats[1] == 1 and seats[2] == 1, "two pets on a rover, each on a seat of its own", serpent.line(seats))
      p = pet("late")
      expect(p.doing ~= "ride" and not p.ride and p.lost, "waits if it can't catch up", serpent.line(p))
      expect(pet("behind").doing ~= "ride" and pet("behind").x < -63, "doesn't run through a wall", serpent.line(pet("behind")))
      -- It turns with its vehicle, and is drawn before or behind it as the seat is.
      R.wrong, R.turned = 0, {}
      drive(R.bike)
      R.time = 0
      return 1
    end,
    function()
      R.time = R.time + 1
      R.bike.orientation = R.time / 160 % 1
      R.last = pet("bike")
      R.turned[R.last.way] = true
      if R.last.doing ~= "ride" or not R.last.drawn then R.wrong = R.wrong + 1 end
      if math.sqrt((R.last.x - R.bike.position.x) ^ 2 + (R.last.y - R.bike.position.y) ^ 2) > 1.8 then R.wrong = R.wrong + 1 end
      if R.time == 80 then R.south = R.last.y - R.bike.position.y end
      if R.time == 160 then R.north = R.last.y - R.bike.position.y end
      if R.time < 165 then return 1, true end
      expect(R.wrong == 0, "stays on through a full turn", R.wrong)
      local ways = 0
      for _ in pairs(R.turned) do ways = ways + 1 end
      expect(ways == 8, "looks ahead all the way round", ways)
      expect(R.south < -0.1 and R.north > 0.1, "behind the rider going south, before them going north", R.south, R.north)

      R.bike.speed = 0
      R.bike.set_driver(nil) -- the mod parks it: another vehicle
      R.rover.set_driver(nil)
      R.rover.destroy()
      call("set_follows", "late", false)
      return 90
    end,
    function()
      local p = pet("bike")
      expect(not p.ride and p.drawn and p.doing ~= "ride" and not in_something(p), "hops off with its owner", serpent.line(p))
      for i = 1, 2 do
        local q = pet("rover" .. i)
        expect(not q.ride and q.drawn and q.doing ~= "ride", "is fine when its vehicle is gone", i, serpent.line(q))
      end
      -- A pet told to wander hops off a moving rover.
      R.cab, R.boss = vehicle(ROVER, 0, -40), person(0, -37)
      R.cab.set_driver(R.boss)
      add("loner", -4, -40, R.boss)
      return 90
    end,
    function()
      expect(pet("loner").doing == "ride", "rides", serpent.line(pet("loner")))
      call("set_follows", "loner", false)
      return 60
    end,
    function()
      expect(not pet("loner").ride and pet("loner").doing ~= "ride", "gets off when told to wander", serpent.line(pet("loner")))
      -- From a bench.
      local bench = C.surface.create_entity{name = BENCH, position = {20, -39.5}, direction = defines.direction.south, force = "player", raise_built = true}
      R.guest = person(22, -36)
      add("sleeper", 20, -36, nil)
      call("use_bench", "sleeper", bench)
      return 240
    end,
    function()
      expect(pet("sleeper").seat, "naps on the bench", serpent.line(pet("sleeper")))
      call("set_leader", "sleeper", R.guest)
      R.taxi = vehicle(ROVER, 26, -36)
      R.taxi.set_driver(R.guest)
      return 200
    end,
    function()
      expect(pet("sleeper").doing == "ride" and not pet("sleeper").seat, "leaves a bench to ride along", serpent.line(pet("sleeper")))

      -- The game's own car, and vehicles that take no pets.
      R.all = {}
      for i, name in ipairs{"car", "tank", "spidertron", "locomotive", "solarpunk-solar-locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon"} do
        local x, y = -71 + i * 16, 81
        for k = -4, 4, 2 do C.surface.create_entity{name = "straight-rail", position = {x + k, y}, direction = defines.direction.east, force = "player"} end
        local car = C.surface.create_entity{name = name, position = {x, y}, direction = defines.direction.east, force = "player", raise_built = true}
        local who = person(x, y + 5)
        car.set_driver(who)
        R.all[name] = car
        add("on-" .. name, x - 3, y + 4, who)
      end
      R.sitter = person(60, -36)
      local bench = C.surface.create_entity{name = "solarpunk-timber-bench-seat", position = {60, -38}, force = "player"}
      bench.set_driver(R.sitter)
      add("polite", 57, -36, R.sitter)
      return 150
    end,
  }
  rides[#rides + 1] = function()
    for name, car in pairs(R.all) do
      local p = pet("on-" .. name)
      if name ~= "car" then expect(not p.ride and p.doing ~= "ride" and p.drawn, "waits by", name, serpent.line(p)) else
      expect(p.doing == "ride" and p.ride == car.unit_number and p.drawn, "rides on", name, serpent.line(p)) end
      car.set_driver(nil)
    end
    expect(not pet("polite").ride, "a bench is no vehicle", serpent.line(pet("polite")))
    return 60
  end
  rides[#rides + 1] = function()
    for name in pairs(R.all) do
      local p = pet("on-" .. name)
      expect(not p.ride and p.drawn and p.doing ~= "ride" and not in_something(p), "gets off", name, serpent.line(p))
    end
    return 1
  end

  -- What a pet belongs to can go at any time: the player it was on its way to, and the surface it is on, with its window open or not.
  local W = {}
  local function window() return W.player.gui.screen["solarpunk-pet"] ~= nil end
  local function owned()
    C.surface = lab_surface("pet-losses-" .. game.tick)
    W.player.teleport({0, 3}, C.surface)
    call("add", W.player.index, {animal = "cat", coat = "ginger", surface = C.surface.name, position = {x = 0, y = 0}})
  end
  local function delete()
    W.player.teleport({0, 0}, "nauvis")
    game.delete_surface(C.surface)
  end
  local losses =
  {
    function()
      C.surface = lab_surface("pet-losses")
      local tiles = {}
      for x = -20, 20 do for y = -20, 20 do tiles[#tiles + 1] = {name = "solarpunk-garden-grass", position = {x, y}} end end
      C.surface.set_tiles(tiles)
      for _ = 1, 20 do -- some find no way in
        call("stray", 99, C.surface.name, {x = 0, y = 0}) -- there is no player 99
        call("stray", "somebody", C.surface.name, {x = 0, y = 0})
      end
      return 120
    end,
    function()
      expect(pet("somebody"), "a stray sets out")
      expect(not pet(99), "none for a player who is gone")
      call("remove", "somebody")
      W.player = game.players[1]
      if not W.player then return 1 end
      if W.player.controller_type == defines.controllers.cutscene then W.player.exit_cutscene() end
      owned()
      return 30
    end,
    function()
      remote.call("solarpunk-pet-window", "click", W.player.index, {x = 0, y = -0.3})
      return 10
    end,
    function()
      expect(window(), "its window opens")
      delete()
      return 60
    end,
    function()
      expect(window() and pet(W.player.index).surface == 1, "the window stays, and the pet has a surface", window())
      call("remove", W.player.index)
      W.player.gui.screen["solarpunk-pet"].destroy()

      -- Opened by the shortcut while pets are off, when the pet no longer thinks. Scripts can't press a shortcut, so this is the
      -- window's own code, with the storage of the tests.
      W.surface = lab_surface("pet-losses-off")
      storage.pets = {[W.player.index] = {
        animal = "cat", coat = "ginger", name = "", claimed = true, follows = true, absent = true, surface = W.surface, x = 0, y = 0, way = 5,
        home = {x = 0, y = 0}, travel = 0, pace = 0, doing = "sit", since = game.tick, till = game.tick,
      }}
      game.delete_surface(W.surface)
      return 2
    end,
    function()
      expect(not W.surface.valid, "its surface is gone")
      pet_window.events[defines.events.on_lua_shortcut]{prototype_name = "solarpunk-pet", player_index = W.player.index, tick = game.tick}
      expect(window() and storage.pets[W.player.index].surface.index == 1, "the window opens all the same")
      W.player.gui.screen["solarpunk-pet"].destroy()
      storage.pets, storage.pet_windows = nil, nil
      return 1
    end,
  }
  -- No garden, no bench and nothing warm: only retired machines round its home.
  local MACHINES = {"stone-furnace", "boiler", "lab", "car", "steam-engine", "gun-turret"}
  local machines =
  {
    function()
      C.surface = lab_surface("pet-machines")
      C.surface.request_to_generate_chunks({0, 0}, 3)
      C.surface.force_generate_chunk_requests()
      for i, machine in ipairs(MACHINES) do
        local angle = i / #MACHINES * 2 * math.pi
        C.surface.create_entity{name = "solarpunk-retired-" .. machine, position = {math.cos(angle) * 9, math.sin(angle) * 9}, direction = i % 2 * 4, force = "player"}
      end
      add("retired", 0, 0, nil, {animal = "cat", coat = "ginger"})
      C.time, C.naps = 0, 0
      return 20
    end,
    function()
      local p = pet("retired")
      C.time = C.time + 20
      if p.doing == "nap" then
        for _, machine in pairs(C.surface.find_entities_filtered{type = "simple-entity-with-owner", position = {p.x, p.y}, radius = 6}) do
          local box = machine.bounding_box
          if p.x > box.left_top.x - 0.6 and p.x < box.right_bottom.x + 0.6 and p.y > box.right_bottom.y and p.y < box.right_bottom.y + 1.2 then C.naps = C.naps + 1 end
        end
        expect(not in_something(p), "never in one", in_something(p))
      end
      if C.naps > 0 then
        say("naps beside a retired machine after", C.time, "ticks")
        call("remove", "retired")
        return 1
      end
      if p.doing == "sit" or p.doing == "nap" then call("rest", "retired", game.tick) end
      if C.time < 40000 then return 20, true end
      expect(false, "naps beside a retired machine")
      return 1
    end,
  }
  return {pets = steps, ["pet-machines"] = machines, ["pet-rides"] = rides, ["pet-losses"] = losses}
end
