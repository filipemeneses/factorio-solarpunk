-- The garden pond: its shapes and its growth, which blueprints, clones, dirty air and a change of shape must each
-- leave as they should, and the frogs beside it. Its window needs a player: try it in the game.

local shape = require("__solarpunk__/scripts/pond-shape")
local frogs = require("__solarpunk__/scripts/frogs")
local NAME = "solarpunk-garden-pond"

return function(say, expect, lab_surface)
  local surface, clean, dirty, other, changed, copy, maker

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

      clean, other, changed, dirty = place(0, 0), place(0, 10), place(0, 20), place(96, 0)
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
      expect(shape.get_look(dirty) == 1 and status(dirty) == "solarpunk.planter-dirty-air", "waits in dirty air", shape.get_look(dirty), status(dirty))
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
  return {["garden-pond"] = steps}
end
