-- The timber canopy: only its post is solid, so rails, buildings, trains and characters fit under the
-- roof. It joins in rows, wears four growths of plants, comes with Railway and leaves remnants.

local NAME = "solarpunk-timber-canopy"

return function(say, expect, lab_surface)
  local C = {}
  local east, north = defines.direction.east, defines.direction.north

  local function fits(name, x, y, extra)
    local spec = {name = name, position = {x, y}, direction = east, force = "player"}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return C.surface.can_place_entity(spec)
  end

  local function build(name, x, y)
    return assert(C.surface.create_entity{name = name, position = {x, y}, direction = east, force = "player", raise_built = true}, name)
  end

  local steps =
  {
    function()
      C.surface = lab_surface("timber-canopy")
      local recipe = game.forces.player.recipes[NAME]
      expect(not recipe.enabled, "locked at the start")
      game.forces.player.technologies["railway"].researched = true
      expect(recipe.enabled, "unlocked by Railway")

      -- Two rows of posts 6 tiles apart, with a track between them.
      C.canopies = {}
      local looks = {}
      for x = -20.5, 21.5, 6 do
        for _, y in pairs({-2.5, 3.5}) do
          expect(fits(NAME, x, y), "canopy beside a canopy", x, y)
          local canopy = build(NAME, x, y)
          C.canopies[#C.canopies + 1] = canopy
          looks[canopy.graphics_variation] = true
        end
      end
      expect(table_size(looks) > 1, "a row mixes its plants", serpent.line(looks))

      expect(not fits("steel-chest", 3.5, 3.5), "a chest on the post")
      expect(fits("steel-chest", 4.5, 3.5), "a chest beside the post")
      expect(fits("assembling-machine-1", 6.5, 3.5), "an assembler under the roof")
      expect(fits("train-stop", 7, 3), "a train stop under the roof")
      for x = -29, 29, 2 do
        expect(fits("straight-rail", x, 1), "a rail between the posts", x)
        build("straight-rail", x, 1)
      end
      expect(not fits(NAME, 0.5, 1.5), "a post on a rail")

      C.loco = build("locomotive", -20, 1)
      C.walker = C.surface.create_entity{name = "character", position = {6.5, 8}, force = "player"}
      C.ticks = 0
    end,
    -- Drive the train the length of the roof, while a character walks across under it.
    function()
      C.ticks = C.ticks + 1
      C.loco.train.speed = 0.25
      if C.ticks < 60 then C.walker.walking_state = {walking = true, direction = north} end
      if C.ticks < 150 then return 1, true end
      expect(C.loco.valid and C.loco.position.x > 15, "the train drove through", C.loco.valid and C.loco.position.x)
      expect(C.walker.valid and C.walker.position.y < 4, "the character walked under the roof", C.walker.valid and C.walker.position.y)
      for _, canopy in pairs(C.canopies) do expect(canopy.valid and canopy.health == canopy.max_health, "unharmed") end
      C.loco.train.speed = 0
      C.canopies[1].die()
      return 5
    end,
    function()
      expect(C.surface.count_entities_filtered{name = NAME .. "-remnants"} == 1, "remnants")
      if script.active_mods["space-age"] then
        -- Living plants: the planter box's rule, from Fulgora's 800 hPa up, so not Aquilo (300) or space.
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true, [4000] = true}) do
          C.surface.set_property("pressure", pressure)
          expect(fits(NAME, 0.5, 20.5) == allowed, "at", pressure, "hPa")
        end
      end
      return 1
    end,
  }
  return {["timber-canopy"] = steps}
end
