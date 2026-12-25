-- A pet that waits by its owner's body: the way there, how it sits, when it greets them, and when it gives up.

local BENCH, ROVER = "solarpunk-timber-bench", "solarpunk-solar-rover"
local WAIT_MOST = 15 * 60 * 60 -- as there
local call = function(...) return remote.call("solarpunk-pets", ...) end
local pets = require("__solarpunk__/scripts/pets")
local e = defines.events

return function(say, expect, lab_surface)
  local C = {}

  local function pet(name) return call("get", name) end
  local function away(p, at) return math.sqrt((p.x - at.x) ^ 2 + (p.y - at.y) ^ 2) end
  local function person(x, y) return C.surface.create_entity{name = "character", position = {x, y}, force = "player"} end
  local function add(name, x, y, leader, animal)
    call("add", name, {animal = animal or "cat", coat = "ginger", surface = C.surface.name, position = {x = x, y = y}, leader = leader})
  end
  local function body(x, y, surface) -- with something in it, as an empty one goes at once
    local corpse = (surface or C.surface).create_entity{name = "character-corpse", position = {x, y}, inventory_size = 10, player_index = 1}
    corpse.get_inventory(defines.inventory.character_corpse).insert{name = "iron-plate", count = 1}
    return corpse
  end
  -- A pet x, y tiles from a body, whose owner just died.
  local function mourner(name, x, y, dx, dy, animal, ago)
    local owner, corpse = person(x + dx, y + dy), body(x, y)
    add(name, x + dx, y + dy, owner, animal)
    owner.destroy()
    call("wait_by", name, corpse, ago)
    return corpse
  end
  local function wall(from_x, from_y, to_x, to_y)
    for x = from_x, to_x do for y = from_y, to_y do C.surface.create_entity{name = "stone-wall", position = {x + 0.5, y + 0.5}, force = "player"} end end
  end
  local function in_something(p)
    if p.x ~= p.x or C.surface.get_tile(p.x, p.y).collides_with("player") then return true end
    for _, thing in pairs(C.surface.find_entities_filtered{position = {p.x, p.y}, radius = 0.05, collision_mask = "player"}) do
      if thing.type ~= "character" then return thing.name end
    end
  end
  -- Sits or lies beside the body, neither on nor under it. A sitting one looks at it.
  local function beside(name, corpse, where)
    local p, at = pet(name), corpse.position
    local far = away(p, at)
    expect(p.waits == corpse and (p.doing == "sit" or p.doing == "nap" or p.doing == "turn" or p.doing == "lie"), where, "waits", serpent.line(p))
    expect(far > 0.85 and far < 2 and not in_something(p), where, "close by, on clear ground", far, in_something(p))
    if p.doing == "sit" then
      local way = math.atan2(at.x - p.x, p.y - at.y) / (2 * math.pi) * 8 % 8
      local off = (way - (p.way - 1) + 4) % 8 - 4
      expect(math.abs(off) < 0.8, where, "looks at the body", off)
    end
    return p
  end

  local steps =
  {
    function()
      C.surface = lab_surface("pet-waits")
      C.surface.request_to_generate_chunks({0, 0}, 8)
      C.surface.force_generate_chunk_requests()
      -- From eight sides, near and far.
      C.round = {}
      for i = 1, 8 do
        local angle, far = i / 4 * math.pi, i % 2 == 0 and 3 or 14
        C.round[i] = mourner("round" .. i, -100 + i * 22, -100, math.cos(angle) * far, math.sin(angle) * far, i % 3 == 0 and "dog")
      end
      -- Behind a wall, and between machines that leave only one side free.
      wall(-60, -45, -60, -35)
      C.behind = mourner("behind", -56, -40, -8, 0)
      C.between = mourner("between", -20, -40, -6, 0)
      for _, at in pairs{{-22, -40}, {-20, -42}, {-20, -38}, {-22, -42}, {-22, -38}} do C.surface.create_entity{name = "stone-furnace", position = at, force = "player"} end
      -- No way there: across water, too far, on another surface, and walled in.
      local tiles = {}
      for x = 14, 34 do for y = -50, -30 do
        if math.max(math.abs(x - 24), math.abs(y + 40)) > 3 then tiles[#tiles + 1] = {name = "water", position = {x, y}} end
      end end
      C.surface.set_tiles(tiles)
      C.island = mourner("shore", 24, -40, 14, 0)
      C.distant = mourner("distant", -100, -60, 60, 0)
      wall(54, -46, 66, -46) wall(54, -34, 66, -34) wall(54, -45, 54, -35) wall(66, -45, 66, -35)
      C.shut = mourner("shut", 60, -40, 12, 0)
      add("elsewhere", 100, -40, person(100, -40))
      call("wait_by", "elsewhere", body(100, -40, game.surfaces.nauvis))
      -- From a bench.
      C.sofa = C.surface.create_entity{name = BENCH, position = {-60, -9.5}, direction = defines.direction.south, force = "player", raise_built = true}
      add("sofa", -60, -6)
      call("use_bench", "sofa", C.sofa)
      -- Two pets, each with a body of its own.
      C.one, C.two = mourner("one", -20, -10, 5, 0), mourner("two", -10, -10, -5, 0)
      return 300
    end,
    function()
      for i = 1, 8 do beside("round" .. i, C.round[i], "round " .. i) end
      beside("behind", C.behind, "behind a wall")
      beside("between", C.between, "between machines")
      beside("one", C.one, "one")
      beside("two", C.two, "two")
      call("rest", "two", game.tick + 6000) -- it would doze off by itself after 8 to 25 seconds, and its nap is tested below
      for _, name in pairs{"shore", "distant", "shut", "elsewhere"} do
        local p = pet(name)
        expect(not p.waits and p.drawn and not in_something(p), name, "can't get there", serpent.line(p))
      end
      expect(pet("shore").x > 34 and pet("distant").x < -39 and pet("shut").x > 67, "they stay where they were")
      expect(pet("sofa").seat, "naps on the bench", serpent.line(pet("sofa")))
      C.seat = body(-60, -9.5) -- somebody died on the bench
      local guest = person(-58, -7)
      call("set_leader", "sofa", guest)
      guest.destroy()
      call("wait_by", "sofa", C.seat)

      -- Told to wander, a pet stays about the place.
      call("set_follows", "round1", false)
      expect(not pet("round1").waits, "a pet told to wander waits no more")
      -- The newest body counts, near or far.
      C.round[2] = body(-46, -88)
      call("wait_by", "round2", C.round[2])
      call("wait_by", "round3", body(60, -20))
      expect(not pet("round3").waits, "a new body out of reach: it goes home")
      -- Its owner comes: near, near by car, and not near enough.
      C.owners = {}
      for i, dx in pairs{[4] = 11, [5] = 11, [6] = 13} do
        C.owners[i] = person(pet("round" .. i).x + dx, pet("round" .. i).y)
        call("set_leader", "round" .. i, C.owners[i])
      end
      C.car = C.surface.create_entity{name = ROVER, position = {C.owners[5].position.x, C.owners[5].position.y - 3}, force = "player", raise_built = true}
      C.car.set_driver(C.owners[5])
      -- The body is emptied, with the owner in sight and without.
      C.owners[7] = person(C.round[7].position.x, -80)
      call("set_leader", "round7", C.owners[7])
      C.round[7].destroy()
      C.round[8].destroy()
      return 200
    end,
    function()
      beside("round2", C.round[2], "the newest body")
      beside("sofa", C.seat, "from the bench")
      expect(not pet("sofa").seat, "it left the bench")
      local p = pet("round4")
      expect(not p.waits and not p.lost and away(p, C.owners[4].position) < 4, "runs to its owner", serpent.line(p))
      p = pet("round5")
      expect(not p.waits and p.ride == C.car.unit_number, "hops on the rover its owner came with", serpent.line(p))
      beside("round6", C.round[6], "its owner isn't near enough")
      p = pet("round7")
      expect(not p.waits and away(p, C.owners[7].position) < 4, "body gone: to its owner", serpent.line(p))
      expect(not pet("round8").waits, "body gone: waits no more", serpent.line(pet("round8")))
      -- Something is built where it sits.
      p = pet("one")
      C.surface.create_entity{name = "stone-furnace", position = {p.x, p.y}, force = "player"}
      return 300
    end,
    function()
      expect(not in_something(pet("one")) and pet("one").waits, "makes room", serpent.line(pet("one")))
      -- Rested enough, it lies down, and after a nap it looks up again.
      expect(pet("two").doing == "sit", "sits until its rest is over", serpent.line(pet("two")))
      call("rest", "two", game.tick)
      -- One whose owner died almost as long ago as a pet waits.
      C.late = mourner("late", 0, 40, 3, 0, "dog", WAIT_MOST - 400)
      return 200
    end,
    function()
      expect(pet("two").doing == "nap", "naps", serpent.line(pet("two")))
      beside("two", C.two, "asleep")
      beside("late", C.late, "shortly before the time is up")
      call("rest", "two", game.tick)
      return 220
    end,
    function()
      expect(pet("two").doing == "sit", "looks up again", serpent.line(pet("two")))
      beside("two", C.two, "awake again")
      expect(not pet("late").waits and pet("late").drawn and C.late.valid, "waits no longer than", WAIT_MOST / 3600, "minutes")
      -- The body and its place can go at once.
      local corpse = mourner("lost", 0, 60, 3, 0)
      expect(pet("lost").waits == corpse, "waits before the surface goes")
      game.delete_surface(C.surface)
      return 60
    end,
    function()
      expect(pet("lost").surface == 1 and not pet("lost").waits, "survives the loss of its surface", serpent.line(pet("lost")))
      return 1
    end,
  }

  -- The real thing: a player who dies, comes back and walks to their body.
  local P = {}
  local function mine() return pet(P.player.index) end
  local function own(x, y)
    call("add", P.player.index, {animal = "dog", coat = "tan", surface = C.surface.name, position = {x = x, y = y}})
    call("set_follows", P.player.index, true)
  end
  -- Back at once, where the test wants them.
  local function respawn(x, y)
    P.player.ticks_to_respawn = nil
    P.player.teleport({x, y}, C.surface)
  end
  local function die(empty)
    if empty then P.player.character.clear_items_inside() else P.player.insert{name = "iron-plate", count = 5} end
    P.player.character.die()
  end
  local owner =
  {
    function()
      C.surface, P.player = lab_surface("pet-waits-owner"), game.players[1]
      C.surface.request_to_generate_chunks({0, 0}, 6)
      C.surface.force_generate_chunk_requests()
      if P.player.controller_type == defines.controllers.cutscene then P.player.exit_cutscene() end
      if not P.player.character then P.player.create_character() end
      expect(P.player.connected, "the player is there")
      P.player.teleport({0, 0}, C.surface)
      own(2, 1)
      return 60
    end,
    function()
      die()
      expect(not P.player.character, "dead")
      return 120
    end,
    function()
      P.first = mine().waits
      expect(P.first and P.first.character_corpse_player_index == P.player.index, "waits by its owner's body", serpent.line(mine()))
      if not P.first then return 1 end
      beside(P.player.index, P.first, "its owner's body")
      respawn(100, 0)
      return 600
    end,
    function()
      expect(P.player.character and P.player.character.valid, "alive again")
      beside(P.player.index, P.first, "alone")
      P.player.teleport({14, 3})
      return 30
    end,
    function()
      expect(mine().waits, "not near enough yet")
      P.player.teleport({11, 3})
      return 11
    end,
    function()
      expect(not mine().waits and mine().doing ~= "sit" and mine().doing ~= "nap", "gets up when they come", serpent.line(mine()))
      return 120
    end,
    function()
      expect(P.first.valid and not mine().lost and away(mine(), P.player.position) < 4, "follows again, with things still in the body", serpent.line(mine()))
      -- They die driving, with the pet on board.
      P.car = C.surface.create_entity{name = ROVER, position = {14, 3}, force = "player", raise_built = true}
      P.car.set_driver(P.player)
      return 200
    end,
    function()
      expect(mine().doing == "ride", "rides along", serpent.line(mine()))
      P.player.insert{name = "iron-plate", count = 5}
      P.car.die()
      if P.player.character then P.player.character.die() end
      return 200
    end,
    function()
      P.second = mine().waits
      expect(P.second and P.second ~= P.first and not mine().ride, "hops off to the body", serpent.line(mine()))
      if not P.second then return 1 end
      beside(P.player.index, P.second, "after the ride")
      -- Dead once more on the way back, near enough for the pet.
      respawn(44, 3)
      return 30
    end,
    function()
      die()
      return 300
    end,
    function()
      P.third = mine().waits
      expect(P.third and P.third ~= P.second and away(P.third.position, {x = 44, y = 3}) < 2, "goes on to the newest body", serpent.line(mine()))
      -- With nothing left to leave behind.
      respawn(60, 3)
      return 30
    end,
    function()
      die(true)
      return 60
    end,
    function()
      local left = C.surface.count_entities_filtered{type = "character-corpse", position = {60, 3}, radius = 4}
      say("bodies of a player with nothing:", left)
      expect(mine().waits == (left == 0 and P.third or mine().waits) and mine().waits, "waits by the last body there is", serpent.line(mine()))
      P.at = mine()
      respawn(-90, 0)
      -- Somebody takes everything: the pet comes after its owner, from outside their view.
      mine().waits.destroy()
      P.time = 0
      return 10
    end,
    function()
      local p = mine()
      P.time = P.time + 10
      if P.before and away(p, P.before) > 8 then
        P.jump = math.max(math.abs(p.x + 90) / 36, math.abs(p.y) / 24)
      end
      P.before = p
      if away(p, {x = -90, y = 0}) > 4 and P.time < 1800 then return 10, true end
      say("back with its owner after", P.time)
      expect(away(p, {x = -90, y = 0}) <= 4 and not p.waits, "comes home when the body is gone", serpent.line(p))
      expect(P.jump and P.jump > 0.85, "from outside the view", P.jump)

      -- A pet at home stays there, and so does one of someone who died too far away.
      call("set_follows", P.player.index, false)
      die()
      return 60
    end,
    function()
      expect(not mine().waits, "a pet that wanders stays home", serpent.line(mine()))
      respawn(90, 0)
      call("set_follows", P.player.index, true)
      die()
      return 60
    end,
    function()
      expect(not mine().waits, "too far away", serpent.line(mine()))
      -- They look at the map from afar as they die, beside somebody else's body, and come back close by.
      respawn(0, 60)
      own(3, 60)
      P.other = body(0, 61)
      P.other.character_corpse_player_index = 2
      P.player.insert{name = "iron-plate", count = 5}
      P.player.set_controller{type = defines.controllers.remote, position = {-80, -80}, surface = C.surface}
      return 60
    end,
    function()
      expect(P.player.controller_type == defines.controllers.remote and P.player.character, "looks at the map")
      P.player.character.die()
      return 120
    end,
    function()
      local corpse = mine().waits
      expect(corpse and corpse ~= P.other and corpse.character_corpse_player_index == P.player.index, "their own body, seen from afar", serpent.line(mine()))
      if corpse then beside(P.player.index, corpse, "seen from afar") end
      respawn(6, 60)
      return 12
    end,
    function()
      expect(not mine().waits and mine().doing ~= "sit" and mine().doing ~= "nap", "gets up if they come back close by", serpent.line(mine()))
      call("remove", P.player.index)

      -- Pets turned off and on again as it waits. Only the mod itself may change its settings, so this is its own code, with the
      -- storage of the tests.
      P.on, P.settings, P.time = true, settings, 0
      settings = setmetatable({get_player_settings = function() return {["solarpunk-pets"] = {value = P.on}} end}, {__index = P.settings})
      P.pet = {
        animal = "cat", coat = "ginger", name = "", claimed = true, follows = true, surface = C.surface, x = 8, y = 60, way = 5,
        home = {x = 0, y = 0}, travel = 0, pace = 0, doing = "sit", since = game.tick, till = game.tick + 600,
      }
      storage.pets = {[P.player.index] = P.pet}
      return 1
    end,
    function()
      if P.time == 0 then
        die()
        pets.events[e.on_player_died]{player_index = P.player.index, tick = game.tick}
      end
      P.time = P.time + 1
      if P.time == 150 then
        expect(P.pet.vigil and P.pet.doing == "sit" and P.pet.body.valid, "waits", serpent.line(P.pet.doing))
        P.on = false
      elseif P.time == 170 then
        expect(P.pet.absent and not P.pet.body and P.pet.vigil, "is gone while pets are off")
        P.on = true
      elseif P.time == 190 then
        expect(P.pet.vigil and P.pet.vigil.corpse.valid and P.pet.body and P.pet.body.valid, "waits on when they are turned on again")
        P.pet.body.destroy()
        P.pet.coating.destroy()
        settings, storage.pets, storage.pet_viewers = P.settings, nil, nil
        respawn(0, 0)
        return 1
      end
      pets.events[e.on_tick]{tick = game.tick}
      return 1, true
    end,
  }
  return {["pet-waits"] = steps, ["pet-waits-owner"] = owner}
end
