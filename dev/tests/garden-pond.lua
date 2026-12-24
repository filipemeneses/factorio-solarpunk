-- The garden pond: its shapes and its growth, which blueprints, clones, dirty air and a change of shape must each
-- leave as they should, and the frogs beside it. Its window is in windows.lua.
-- pond-water: the planter boxes it waters. pond-growth: the garden it hurries once it has lilies.

local shape = require("__solarpunk__/scripts/pond-shape")
local frogs = require("__solarpunk__/scripts/frogs")
local NAME = "solarpunk-garden-pond"

return function(say, expect, lab_surface)
  local surface, clean, dirty, slow, other, changed, copy, maker

  local function place(x, y)
    return surface.create_entity{name = NAME, position = {x, y}, force = "player", raise_built = true}
  end
  local function speed(value) remote.call("solarpunk-gardens", "set_growth_speed", value) end
  local function status(pond) return pond.custom_status and pond.custom_status.label[1] end

  local steps =
  {
    function()
      surface = lab_surface("garden-pond")
      expect(not game.forces.player.recipes[NAME].enabled, "locked at the start")
      local force = game.forces.player
      local concrete, gardening, recipe = force.technologies["concrete"], force.technologies["solarpunk-gardening"], force.recipes[NAME]
      concrete.researched = true
      expect(not recipe.enabled, "Concrete alone does not unlock it")
      force.reset_technology_effects()
      expect(not recipe.enabled, "nor after a reset of the effects")
      gardening.researched = true
      expect(recipe.enabled, "Gardening last unlocks it")
      concrete.researched = false
      expect(not recipe.enabled, "Gardening alone does not")
      concrete.researched = true
      expect(recipe.enabled, "Concrete last unlocks it")

      -- made with water, so by a machine and never by hand
      surface.create_entity{name = "electric-energy-interface", position = {-40, 40}, force = "player"}
      surface.create_entity{name = "substation", position = {-36, 40}, force = "player"}
      maker = surface.create_entity{name = "assembling-machine-2", position = {-32.5, 40.5}, force = "player"}
      maker.set_recipe(NAME)
      maker.insert{name = "concrete", count = 10}
      maker.insert{name = "solarpunk-garden-grass", count = 5}
      expect(maker.insert_fluid{name = "water", amount = 1000} == 1000, "takes 1000 water")
      local by_hand = prototypes.entity["character"].crafting_categories
      for category in pairs(prototypes.recipe[NAME].categories) do expect(not by_hand[category], "not by hand", category) end

      clean, other, changed, dirty, slow = place(0, 0), place(0, 10), place(0, 20), place(96, 0), place(96, 64)
      expect(clean.graphics_variation == 1, "a new pond is a bare rectangle", clean.graphics_variation)
      expect(not surface.can_place_entity{name = "wooden-chest", position = {2.5, 1.5}, force = "player"}, "nothing fits in its corner")
      expect(surface.can_place_entity{name = "wooden-chest", position = {3.5, 0.5}, force = "player"}, "a chest right beside it")
      shape.set(other, 3)
      expect(other.graphics_variation == 9, "a bare circle", other.graphics_variation)
      shape.set(other, 4)
      expect(shape.get(other) == 3, "there is no fourth shape")
      local pollution = game.map_settings.pollution
      pollution.enabled, pollution.diffusion_ratio, pollution.ageing = true, 0, 0 -- so it stays in one chunk
      surface.set_pollution(dirty.position, 100000)
      surface.set_pollution(slow.position, 120) -- half as fast
      expect(#prototypes.entity[NAME].items_to_place_this == 1, "placed by its item")
      speed(20) -- lily pads in 30 s, the next in 150 s, all in 360 s
      return 1500
    end,
    function()
      expect(maker.get_output_inventory().get_item_count(NAME) == 1, "a machine makes one")
      expect(shape.get_look(clean) == 1, "still bare after 500 s of growth", shape.get_look(clean))
      return 900
    end,
    function()
      expect(shape.get_look(clean) == 2 and shape.get_look(other) == 2, "lily pads", shape.get_look(clean), shape.get_look(other))
      expect(status(clean) == "solarpunk.pond-growing", "says it grows", status(clean))
      expect(shape.get_look(dirty) == 1 and status(dirty) == "solarpunk.planter-dirty-air", "waits in very dirty air", shape.get_look(dirty), status(dirty))
      expect(shape.get_look(slow) == 1 and status(slow) == "solarpunk.planter-slowed", "slower in dirty air", shape.get_look(slow), status(slow))
      shape.set(changed, 2)
      expect(shape.get(changed) == 2 and shape.get_look(changed) == 2, "a new shape keeps the growth", changed.graphics_variation)

      -- a clone goes on from there
      copy = clean.clone{position = {0, 30}}
      expect(shape.get_look(copy) == 2, "a clone keeps its lilies", shape.get_look(copy))
      return 8000
    end,
    function()
      expect(shape.get_look(clean) == 3 and shape.get_look(changed) == 3 and shape.get(changed) == 2, "rushes and flowers", shape.get_look(clean), changed.graphics_variation)
      expect(shape.get_look(copy) == 3, "the clone too", shape.get_look(copy))
      expect(shape.get_look(slow) == 2, "lilies come in dirty air too", shape.get_look(slow))
      speed(0)
      return 1200
    end,
    function()
      speed(100)
      return 3600
    end,
    function()
      for _, pond in pairs{clean, other, changed, copy} do
        expect(shape.get_look(pond) == 4 and status(pond) == "solarpunk.pond-grown", "fully grown", pond.graphics_variation, status(pond))
      end
      expect(shape.get_look(dirty) == 1, "still waiting", shape.get_look(dirty))
      expect(shape.get(other) == 3, "still a circle", shape.get(other))

      -- a blueprint keeps the shape, not the growth
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = surface, force = "player", area = {{-3, 8}, {3, 12}}}
      expect(inventory[1].get_blueprint_entity_count() == 1, "one pond in the blueprint")
      local ghost = inventory[1].build_blueprint{surface = surface, force = "player", position = {30, 0}}[1]
      expect(shape.get(ghost) == 3, "the ghost is a circle", ghost.graphics_variation)
      shape.set(ghost, 2)
      local _, built = ghost.revive{raise_revive = true}
      expect(built.graphics_variation == 5, "built as a bare bean", built.graphics_variation)
      inventory.destroy()

      -- frogs
      local tiles = {}
      for x = 3, 12 do for y = -4, 3 do tiles[#tiles + 1] = {name = "solarpunk-garden-grass", position = {x, y}} end end
      for x = 33, 40 do for y = -4, 3 do tiles[#tiles + 1] = {name = "solarpunk-garden-grass", position = {x, y}} end end
      surface.set_tiles(tiles)
      expect(frogs.water_by(surface, 4.5, 0.5), "a frog in the lilies")
      expect(not frogs.water_by(surface, 9.5, 0.5), "none further off")
      expect(not frogs.water_by(surface, 34.5, 0.5), "none in bare water")

      clean.destroy()
      built.die()
      surface.set_pollution(dirty.position, 0)
      return 5400
    end,
    function()
      expect(shape.get_look(dirty) > 1 and status(dirty) ~= "solarpunk.planter-dirty-air", "grows once the air is clean", shape.get_look(dirty), status(dirty))
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true}) do
          surface.set_property("pressure", pressure)
          expect(surface.can_place_entity{name = NAME, position = {-30, 0}, force = "player"} == allowed, "at", pressure, "hPa")
        end
      end
      speed(1)

      -- many at once
      for x = 0, 9 do for y = 0, 19 do place(-60 + x * 6, -60 + y * 4) end end
      return 60
    end,
    function() return 5 end,
  }

  local BOX, P = "solarpunk-planter-box", {}
  local reach = require("__solarpunk__/prototypes/base/planter-garden").pond_reach
  local function ground(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    surface.set_tiles(tiles, false, false, true, true)
  end
  local function box(x, y)
    return surface.create_entity{name = BOX, position = {x, y}, force = "player", raise_built = true}
  end
  local function says(label, planter, want)
    expect(status(planter) == "solarpunk.planter-" .. want, label, "says", status(planter), "want", want)
  end
  local water =
  {
    function()
      surface = lab_surface("pond-water")
      surface.request_to_generate_chunks({0, 0}, 4)
      surface.force_generate_chunk_requests()
      ground("dirt-1", -96, -96, 96, 96)
      P.near, P.edge, P.out = box(4, 0), box(0, reach), box(6, 6) -- built before the pond
      P.pond = place(0, 0)
      P.late = box(-4, 0)
      P.left, P.right = place(40, 0), place(52, 0)
      P.shared = box(46, 0)
      P.dry = box(0, 60)
      return 1800
    end,
    function()
      says("beside it", P.near, "settling")
      says("at the edge", P.edge, "settling")
      says("just out of reach", P.out, "needs-water")
      says("built later", P.late, "settling")
      says("between two", P.shared, "settling")
      says("far from any", P.dry, "needs-water")
      P.left.destroy()
      surface.clone_area{source_area = {{-6, -10}, {6, 10}}, destination_area = {{-66, -70}, {-54, -50}}, clone_tiles = false}
      P.twin = surface.find_entities_filtered{name = BOX, position = {-56, -60}, radius = 1}[1]
      return 1800
    end,
    function()
      says("the other pond takes over", P.shared, "settling")
      expect(P.twin and status(P.twin) == "solarpunk.planter-settling", "a clone drinks from the cloned pond", P.twin and status(P.twin))
      return 5400
    end,
    function()
      says("a garden grows", P.near, "growing")
      expect(surface.count_tiles_filtered{name = "solarpunk-garden-grass", area = {{-2, -8}, {12, 8}}} > 0, "and there is some")
      expect(game.forces.player.get_fluid_production_statistics(surface).get_output_count("water") < 100 * 8, "no water out of the boxes' own tanks",
        game.forces.player.get_fluid_production_statistics(surface).get_output_count("water"))
      P.pond.die()
      P.right.destroy()
      return 600
    end,
    function()
      says("its pond gone", P.near, "needs-water")
      says("both gone", P.shared, "needs-water")
      place(0, 0)
      return 600
    end,
    function()
      expect(status(P.near) ~= "solarpunk.planter-needs-water", "a new pond takes over", status(P.near))
      expect(#P.near.surface.find_entities_filtered{name = "solarpunk-planter-box-water", position = P.near.position} == 1, "still one tank")
    end,
  }

  -- Lawns of 22x22 with a pond in the middle, or none. Every third row is flowers, so most tiles bloom by themselves and
  -- chance evens out. The three kinds take turns: plots grow one after another, so a kind laid in one go would have had
  -- up to a round more time than the next.
  local LAWNS, HALF, KINDS = 60, 11, {"grown", "bare", "none"}
  local RICHER = {"solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet"}
  local function lawn(i) -- its kind and its middle, off the plots' grid, so that a pond reaches into several
    local column, row = i % 20, math.floor(i / 20)
    return KINDS[(column + row) % 3 + 1], column * 24 - 235, row * 24 - 21
  end
  local function richer() -- by kind: in the circle, and outside it
    local found = {grown = {0, 0}, bare = {0, 0}, none = {0, 0}}
    for i = 0, LAWNS - 1 do
      local kind, cx, cy = lawn(i)
      for _, tile in pairs(surface.find_tiles_filtered{name = RICHER, area = {{cx - HALF, cy - HALF}, {cx + HALF, cy + HALF}}}) do
        local dx, dy = tile.position.x + 0.5 - cx, tile.position.y + 0.5 - cy
        local at = dx * dx + dy * dy <= reach * reach and 1 or 2
        found[kind][at] = found[kind][at] + 1
      end
    end
    return found
  end
  -- `away`: how far south the ponds grow their lilies, before another mod moves them to their lawns.
  local function growth(name, away) return
  {
    function()
      surface = lab_surface(name)
      surface.request_to_generate_chunks({0, 0}, 10)
      surface.force_generate_chunk_requests()
      ground("refined-concrete", -280, -60, 260, 60)
      for i = 0, LAWNS - 1 do
        local kind, x, y = lawn(i)
        if kind == "grown" then place(x, y + away) end
      end
      speed(100)
      return 7200
    end,
    function()
      for _, pond in pairs(surface.find_entities_filtered{name = NAME}) do
        expect(shape.get_look(pond) > 1, "it has lilies", shape.get_look(pond))
        if away > 0 then expect(pond.teleport(0, -away, true), "it moves") end
      end
      speed(0)
      for i = 0, LAWNS - 1 do
        local kind, cx, cy = lawn(i)
        ground("solarpunk-garden-grass", cx - HALF, cy - HALF, cx + HALF, cy + HALF)
        for y = cy - HALF + 1, cy + HALF - 1, 3 do ground("solarpunk-flower-meadow", cx - HALF, y, cx + HALF, y + 1) end
        if kind == "bare" then place(cx, cy) end
      end
      P.from = richer()
      return 60
    end,
    function()
      speed(1)
      return 10800 -- 3 minutes: the bare ponds have no lilies until 10
    end,
    function()
      local got = richer()
      for kind, now in pairs(got) do
        for at = 1, 2 do now[at] = now[at] - P.from[kind][at] end
        say(kind, "bloomed in 3 minutes: in reach", now[1], "beyond", now[2])
      end
      local function ratio(kind, at) return got[kind][at] / got.none[at] end
      expect(ratio("grown", 1) > 1.2 and ratio("grown", 1) < 1.6, "lilies hurry the garden in reach", ratio("grown", 1))
      expect(math.abs(ratio("grown", 2) - 1) < 0.15, "and not beyond it", ratio("grown", 2))
      expect(math.abs(ratio("bare", 1) - 1) < 0.15, "a bare pond does not", ratio("bare", 1))
      for _, pond in pairs(surface.find_entities_filtered{name = NAME}) do pond.destroy() end
      return 1800 -- plots forget their ponds
    end,
    function() return 5 end,
  } end
  return {["garden-pond"] = steps, ["pond-water"] = water, ["pond-growth"] = growth("pond-growth", 0), ["moved-pond"] = growth("moved-pond", 120)}
end
