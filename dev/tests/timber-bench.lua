-- The timber bench: craftable from the start, 2x1 in four directions, rotatable once built, at home under the
-- canopy, on the boardwalk and beside a planter box, and it leaves remnants that lie the way it stood.

local NAME = "solarpunk-timber-bench"
local D = defines.direction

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
      expect(game.forces.player.recipes[NAME].enabled, "craftable from the start")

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
  return {["timber-bench"] = steps}
end
