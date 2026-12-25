-- The topiary: its unlock, its shapes, and how polluted air withers it and clean air brings it back, which blueprints,
-- clones, the setting for garden growth and a change of shape must each leave as they should. Its window is in windows.lua.

local shape = require("__solarpunk__/scripts/topiary-shape")
local NAME = "solarpunk-topiary"

return function(say, expect, lab_surface)
  local surface, clean, twice, filthy, copy

  local function place(x, y)
    return surface.create_entity{name = NAME, position = {x, y}, force = "player", raise_built = true}
  end
  local function speed(value) remote.call("solarpunk-gardens", "set_growth_speed", value) end
  local function status(topiary) return topiary.custom_status and topiary.custom_status.label[1] end
  local function is(topiary, look, key, what)
    expect(shape.get_look(topiary) == look and status(topiary) == "solarpunk." .. key, what, topiary.graphics_variation, status(topiary))
  end

  local steps =
  {
    function()
      surface = lab_surface("topiary")
      local force = game.forces.player
      expect(not force.recipes[NAME].enabled, "locked at the start")
      force.technologies[NAME].researched = true -- how it opens is tested in steps
      expect(force.recipes[NAME].enabled, "opened by its step")
      expect(#prototypes.entity[NAME].items_to_place_this == 1, "placed by its item")

      clean, twice, filthy = {}, place(96, 0), place(96, 64)
      for i = 1, #shape.names do
        clean[i] = place((i - 1) % 7 * 4 + 2, math.floor((i - 1) / 7) * 4 + 2)
        expect(clean[i].graphics_variation == 1 and shape.names[shape.get(clean[i])] == "bush", "a new one is a bush", clean[i].graphics_variation)
        shape.set(clean[i], i)
        expect(shape.get(clean[i]) == i, "clipped at once", clean[i].graphics_variation)
        is(clean[i], 1, "topiary-healthy", "and healthy")
      end
      shape.set(twice, 3)
      shape.set(twice, #shape.names + 1)
      expect(shape.get(twice) == 3, "there is no shape after the last")
      expect(surface.can_place_entity{name = NAME, position = {4, 2}, force = "player"}, "one fits right between two others")
      expect(not surface.can_place_entity{name = "wooden-chest", position = {2.5, 2.5}, force = "player"}, "nothing fits in it")

      local pollution = game.map_settings.pollution
      pollution.enabled, pollution.diffusion_ratio, pollution.ageing = true, 0, 0 -- so it stays in one chunk
      surface.set_pollution(clean[1].position, 50) -- still clean
      surface.set_pollution(twice.position, 120) -- bare in an hour
      surface.set_pollution(filthy.position, 100000) -- four times as fast
      speed(20) -- so in 180 s, and 45 s
      return 1500
    end,
    function()
      is(filthy, 2, "topiary-withering", "thinning in filthy air")
      is(twice, 1, "topiary-withering", "not yet in air twice too dirty")
      return 3300
    end,
    function()
      is(filthy, 4, "planter-dirty-air", "bare")
      is(twice, 2, "topiary-withering", "thinning")
      return 3600
    end,
    function()
      is(twice, 3, "topiary-withering", "brown")
      expect(filthy.valid and filthy.health == filthy.max_health, "bare but alive")
      shape.set(twice, 2)
      expect(shape.get(twice) == 2 and shape.get_look(twice) == 3, "a new shape keeps its health", twice.graphics_variation)
      copy = twice.clone{position = {0, 40}}
      expect(shape.get(copy) == 2 and shape.get_look(copy) == 3, "a clone keeps both", copy.graphics_variation)
      speed(0)
      return 1200
    end,
    function()
      is(twice, 3, "topiary-withering", "a speed of 0 stops it")
      is(copy, 3, "planter-recovering", "the clone is in clean air")

      -- a blueprint keeps the shape, not the health
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = surface, force = "player", area = {{-1, 39}, {1, 41}}}
      expect(inventory[1].get_blueprint_entity_count() == 1, "one topiary in the blueprint")
      local ghost = inventory[1].build_blueprint{surface = surface, force = "player", position = {40, 0}}[1]
      expect(shape.get(ghost) == 2, "the ghost is a spidertron", ghost.graphics_variation)
      shape.set(ghost, 4)
      expect(shape.get(ghost) == 4, "a ghost can be changed too", ghost.graphics_variation)
      local _, built = ghost.revive{raise_revive = true}
      expect(shape.get(built) == 4, "built as a rocket", built.graphics_variation)
      is(built, 1, "topiary-healthy", "in full leaf")
      inventory.destroy()
      built.destroy() -- while it waits for its turn

      surface.set_pollution(twice.position, 0)
      surface.set_pollution(filthy.position, 0)
      speed(20)
      return 5400
    end,
    function()
      is(filthy, 2, "planter-recovering", "leaves come back in clean air")
      return 6600
    end,
    function()
      for _, topiary in pairs({twice, filthy, copy}) do is(topiary, 1, "topiary-healthy", "all well again") end
      for i, topiary in pairs(clean) do
        is(topiary, 1, "topiary-healthy", "never harmed at 50 pollution")
        expect(shape.get(topiary) == i, "still its shape", topiary.graphics_variation)
      end
      clean[1].die()
      expect(surface.count_entities_filtered{name = NAME .. "-remnants"} == 1, "remnants")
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
