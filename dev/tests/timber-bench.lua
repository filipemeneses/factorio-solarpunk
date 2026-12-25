-- The timber bench: craftable from the start, 2x1 in four directions, rotatable once built, at home under the
-- canopy, on the boardwalk and beside a planter box, and it leaves remnants that lie the way it stood. And its six looks:
-- each a bench in the same place, which keeps what the first one had, also as a ghost and with someone or a pet on it.

local NAME = "solarpunk-timber-bench"
local D = defines.direction
local LOOKS = {NAME, NAME .. "-painted", NAME .. "-iron", NAME .. "-pipes", NAME .. "-willow", NAME .. "-glass"}

return function(say, expect, lab_surface)
  local C = {}

  local function fits(name, x, y, direction)
    return C.surface.can_place_entity{name = name, position = {x, y}, direction = direction, force = "player"}
  end

  local function build(name, x, y, direction)
    return assert(C.surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}, name)
  end

  local steps =
  {
    function()
      C.surface = lab_surface("timber-bench")
      expect(not game.forces.player.recipes[NAME].enabled, "waits for its step") -- tested in steps

      -- Its footprint turns with it: 2x1 east-west, 1x2 north-south.
      C.benches = {}
      for i, way in ipairs({D.north, D.east, D.south, D.west}) do
        local x, y = i * 6, 0
        local upright = way == D.east or way == D.west
        local bench = build(NAME, upright and x + 0.5 or x, upright and y or y + 0.5, way)
        C.benches[i] = bench
        expect(bench.direction == way, "faces", way, bench.direction)
        local box = bench.selection_box
        local w, h = box.right_bottom.x - box.left_top.x, box.right_bottom.y - box.left_top.y
        expect(math.abs(w - (upright and 1 or 2)) < 0.01 and math.abs(h - (upright and 2 or 1)) < 0.01, "footprint", way, w, h)
        local cx, cy = bench.position.x, bench.position.y
        expect(not fits("steel-chest", cx + (upright and 0 or 0.5), cy + (upright and 0.5 or 0)), "a chest on the bench", way)
        expect(fits("steel-chest", cx + (upright and 1 or 1.5), cy + (upright and 0.5 or 0)), "a chest beside the bench", way)
      end

      -- R turns a built bench end for end: the game never gives a quarter turn to a footprint that isn't square.
      local bench = build(NAME, 0, 10.5, D.north)
      bench.rotate()
      expect(bench.direction == D.south, "R turns a built bench round", bench.direction)

      -- With its siblings.
      build("solarpunk-timber-canopy", 0.5, -10.5)
      expect(fits(NAME, 2, -10.5, D.south), "under a canopy")
      build(NAME, 2, -10.5, D.south)
      build("solarpunk-planter-box", 10, -10)
      expect(fits(NAME, 12, -9.5, D.south), "beside a planter box")
      local tiles = {}
      for x = 20, 25 do
        for y = -12, -9 do tiles[#tiles + 1] = {name = "solarpunk-boardwalk", position = {x, y}} end
      end
      C.surface.set_tiles(tiles)
      expect(fits(NAME, 22, -10.5, D.north), "on the boardwalk")
      build(NAME, 22, -10.5, D.north)

      -- Copied in a blueprint, it keeps its direction.
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = C.surface, force = "player", area = {{23, -3}, {27, 3}}}
      local copies = inventory[1].get_blueprint_entities() or {}
      expect(#copies == 1 and copies[1].name == NAME and copies[1].direction == D.west, "in a blueprint", serpent.line(copies))
      inventory.destroy()

      -- The hidden seat, with someone in it who tries to drive. (scripts/timber-bench.lua makes it for a player.)
      local spot = C.benches[3].position
      C.seat = C.surface.create_entity{name = NAME .. "-seat", position = spot, force = "player"}
      C.seat.set_driver(C.surface.create_entity{name = "character", position = {spot.x, spot.y + 3}, force = "player"})
      C.seat.set_passenger(C.surface.create_entity{name = "character", position = {spot.x, spot.y + 3}, force = "player"})
      C.seat.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.right}
      C.spot = spot

      C.benches[1].die()
      C.benches[2].die()
      return 120
    end,
    function()
      local wrecks = C.surface.find_entities_filtered{name = NAME .. "-remnants"}
      expect(#wrecks == 2, "remnants", #wrecks)
      local faces = {}
      for _, wreck in pairs(wrecks) do faces[wreck.direction] = true end
      expect(C.seat.get_driver() and C.seat.get_passenger(), "the seat holds two")
      expect(C.seat.position.x == C.spot.x and C.seat.position.y == C.spot.y and C.seat.orientation == 0, "the seat can't be driven", serpent.line(C.seat.position))
      expect(faces[D.north] and faces[D.east], "remnants lie the way the bench stood", serpent.line(faces))
      if script.active_mods["space-age"] then
        -- The planter box's rule, from Fulgora's 800 hPa up, so not Aquilo (300) or space.
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true, [4000] = true}) do
          C.surface.set_property("pressure", pressure)
          expect(fits(NAME, 0, 20.5, D.north) == allowed, "at", pressure, "hPa")
        end
      end
      return 1
    end,
  }

  local L = {}
  local function set(entity, index) return remote.call("solarpunk-bench-look", "set", entity, index) end
  local looks =
  {
    function()
      L.surface = lab_surface("bench-looks")
      C.surface = L.surface
      local bench = build(NAME, 0.5, 0, D.east)
      bench.health, bench.last_user = 40, game.players[1]
      local user = bench.last_user
      bench.order_deconstruction("player")
      for _, index in ipairs({2, 3, 4, 5, 6, 1, 6}) do
        bench = set(bench, index)
        expect(bench and bench.name == LOOKS[index], "takes look", index, bench and bench.name)
        expect(remote.call("solarpunk-bench-look", "get", bench) == index, "knows its look", index)
        expect(bench.direction == D.east and bench.position.x == 0.5 and bench.position.y == 0 and bench.health == 40
          and bench.last_user == user and bench.to_be_deconstructed(), "keeps place, direction, health, builder and mark", index)
        expect(L.surface.count_entities_filtered{name = LOOKS} == 1, "one bench, not two", index)
      end
      expect(set(bench, 6) == bench and set(bench, 99) == bench, "the same look, or none there is, changes nothing")

      -- Mined, it is the one item there is.
      bench.cancel_deconstruction("player")
      local bag = game.create_inventory(4)
      expect(bench.mine{inventory = bag} and bag.get_item_count(NAME) == 1, "mined, it gives a bench")

      -- In a blueprint, and as a ghost whose look is picked before it is built.
      local glass = set(build(NAME, 10, 0.5, D.south), 6)
      bag.insert("blueprint")
      local print = bag.find_item_stack("blueprint")
      print.create_blueprint{surface = L.surface, force = "player", area = {{8, -2}, {12, 3}}}
      local copies, cost = print.get_blueprint_entities() or {}, print.cost_to_build
      expect(#copies == 1 and copies[1].name == LOOKS[6], "its look in a blueprint", serpent.line(copies))
      expect(#cost == 1 and cost[1].name == NAME, "a blueprint asks for the one item", serpent.line(cost))
      local ghost = print.build_blueprint{surface = L.surface, force = "player", position = {20, 0}}[1]
      expect(ghost and ghost.ghost_name == LOOKS[6] and ghost.direction == D.south, "a ghost with its look")
      ghost = set(ghost, 5)
      expect(ghost and ghost.type == "entity-ghost" and ghost.ghost_name == LOOKS[5] and ghost.direction == D.south, "a ghost takes another look")
      local _, real = ghost.revive{raise_revive = true}
      expect(real and real.name == LOOKS[5] and real.direction == D.south, "and is built with it")
      bag.destroy()

      -- Every look falls to pieces of its own, and turns.
      for index = 2, 6 do
        local one = set(build(NAME, index * 6, 20.5, D.north), index)
        one.rotate()
        expect(one.direction == D.south, "R turns look", index)
        one.die()
        expect(L.surface.count_entities_filtered{name = LOOKS[index] .. "-remnants"} == 1, "remnants of look", index)
      end
      L.glass = glass

      -- A pet napping on it stays where it is.
      L.sofa = build(NAME, 0, 40.5, D.south)
      remote.call("solarpunk-pets", "add", "looks", {animal = "cat", coat = "black", surface = L.surface.index, position = {x = 0, y = 44}})
      remote.call("solarpunk-pets", "rest", "looks", game.tick + 1e6)
      expect(remote.call("solarpunk-pets", "use_bench", "looks", L.sofa), "a pet sets out for it")
      return 600
    end,
    function()
      local p = remote.call("solarpunk-pets", "get", "looks")
      expect(p.doing == "nap" and p.seat, "the pet naps on it", p.doing)
      L.sofa = set(L.sofa, 5)
      return 120
    end,
    function()
      local p = remote.call("solarpunk-pets", "get", "looks")
      expect(p.doing == "nap" and p.seat, "and naps on when it changes", p.doing)
      remote.call("solarpunk-pets", "add", "second", {animal = "dog", coat = "black", surface = L.surface.index, position = {x = 0, y = 44}})
      expect(not remote.call("solarpunk-pets", "use_bench", "second", L.sofa), "the changed bench is still taken")
      remote.call("solarpunk-pets", "remove", "second")
      remote.call("solarpunk-pets", "remove", "looks")
      if script.active_mods["space-age"] then
        L.surface.set_property("pressure", 300)
        for _, name in ipairs(LOOKS) do
          expect(not L.surface.can_place_entity{name = name, position = {0, 60.5}, force = "player"}, name, "not on Aquilo")
        end
      end
      return 1
    end,
  }
  return {["timber-bench"] = steps, ["bench-looks"] = looks}
end
