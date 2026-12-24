-- The topiary: its unlock, its shapes and its growth, which blueprints, clones, dirty air, the setting for garden growth
-- and a change of shape must each leave as they should. Its window is in windows.lua.

local shape = require("__solarpunk__/scripts/topiary-shape")
local NAME = "solarpunk-topiary"

return function(say, expect, lab_surface)
  local surface, clean, dirty, slow, changed, copy

  local function place(x, y)
    return surface.create_entity{name = NAME, position = {x, y}, force = "player", raise_built = true}
  end
  local function speed(value) remote.call("solarpunk-gardens", "set_growth_speed", value) end
  local function status(topiary) return topiary.custom_status and topiary.custom_status.label[1] end

  local steps =
  {
    function()
      surface = lab_surface("topiary")
      local force = game.forces.player
      expect(not force.recipes[NAME].enabled, "locked at the start")
      force.technologies["solarpunk-gardening"].researched = true
      expect(force.recipes[NAME].enabled, "unlocked by Gardening")
      expect(#prototypes.entity[NAME].items_to_place_this == 1, "placed by its item")

      clean, changed, dirty, slow = {}, place(0, 20), place(96, 0), place(96, 64)
      for i = 1, #shape.names do
        clean[i] = place(i * 4, 0)
        expect(clean[i].graphics_variation == 1, "a new one is a bush", clean[i].graphics_variation)
        shape.set(clean[i], i)
        expect(shape.get(clean[i]) == i and shape.get_look(clean[i]) == 1, "still a bush, whatever it will be", clean[i].graphics_variation)
      end
      shape.set(changed, #shape.names + 1)
      expect(shape.get(changed) == 1, "there is no shape after the last")
      expect(surface.can_place_entity{name = NAME, position = {2, 20}, force = "player"}, "one fits right beside another")
      expect(not surface.can_place_entity{name = "wooden-chest", position = {0.5, 20.5}, force = "player"}, "nothing fits in it")

      local pollution = game.map_settings.pollution
      pollution.enabled, pollution.diffusion_ratio, pollution.ageing = true, 0, 0 -- so it stays in one chunk
      surface.set_pollution(dirty.position, 100000)
      surface.set_pollution(slow.position, 120) -- half as fast
      speed(20) -- a hint in 30 s, rough in 90 s, clipped in 360 s
      return 1400
    end,
    function()
      for i, topiary in pairs(clean) do expect(shape.get_look(topiary) == 1, "still a bush", i, topiary.graphics_variation) end
      return 1000
    end,
    function()
      for i, topiary in pairs(clean) do
        expect(shape.get_look(topiary) == 2 and shape.get(topiary) == i, "a hint of its shape", i, topiary.graphics_variation)
        expect(status(topiary) == "solarpunk.topiary-growing", "says it grows", status(topiary))
      end
      expect(shape.get_look(dirty) == 1 and status(dirty) == "solarpunk.planter-dirty-air", "waits in very dirty air", dirty.graphics_variation, status(dirty))
      expect(shape.get_look(slow) == 1 and status(slow) == "solarpunk.planter-slowed", "slower in dirty air", slow.graphics_variation, status(slow))
      shape.set(changed, 3)
      expect(shape.get(changed) == 3 and shape.get_look(changed) == 2, "a new shape keeps the growth", changed.graphics_variation)
      copy = clean[4].clone{position = {0, 30}}
      expect(shape.get(copy) == 4 and shape.get_look(copy) == 2, "a clone keeps both", copy.graphics_variation)
      return 4300 -- the clone needs 3,600, and its turn may come 500 later
    end,
    function()
      expect(shape.get_look(clean[1]) == 3 and shape.get_look(changed) == 3 and shape.get_look(copy) == 3, "rough", clean[1].graphics_variation, changed.graphics_variation, copy.graphics_variation)
      expect(shape.get_look(slow) == 2, "it grows in dirty air too", slow.graphics_variation)
      speed(0)
      return 1000
    end,
    function()
      expect(shape.get_look(clean[1]) == 3, "a speed of 0 stops it", clean[1].graphics_variation)
      speed(100)
      return 4000
    end,
    function()
      for _, topiary in pairs({clean[1], clean[2], clean[3], clean[4], changed, copy}) do
        expect(shape.get_look(topiary) == 4 and status(topiary) == "solarpunk.pond-grown", "clipped", topiary.graphics_variation, status(topiary))
      end
      expect(shape.get_look(dirty) == 1, "still waiting", dirty.graphics_variation)

      -- a blueprint keeps the shape, not the growth
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = surface, force = "player", area = {{7, -1}, {9, 1}}}
      expect(inventory[1].get_blueprint_entity_count() == 1, "one topiary in the blueprint")
      local ghost = inventory[1].build_blueprint{surface = surface, force = "player", position = {30, 0}}[1]
      expect(shape.get(ghost) == 2, "the ghost is a locomotive", ghost.graphics_variation)
      local _, built = ghost.revive{raise_revive = true}
      expect(shape.get(built) == 2 and shape.get_look(built) == 1, "built as a bush", built.graphics_variation)
      inventory.destroy()

      built.destroy() -- while it waits for its turn
      clean[1].die()
      expect(surface.count_entities_filtered{name = NAME .. "-remnants"} == 1, "remnants")
      surface.set_pollution(dirty.position, 0)
      return 5400
    end,
    function()
      expect(shape.get_look(dirty) > 1 and status(dirty) ~= "solarpunk.planter-dirty-air", "grows once the air is clean", dirty.graphics_variation, status(dirty))
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true}) do
          surface.set_property("pressure", pressure)
          expect(surface.can_place_entity{name = NAME, position = {-30, 0}, force = "player"} == allowed, "at", pressure, "hPa")
        end
      end
      speed(1)
      return 1
    end,
  }
  return {topiary = steps}
end
