-- The timber canopy: only its post is solid, so rails, buildings, trains and characters fit under the
-- roof. It joins in rows, wears one of four vines, comes with Railway and leaves remnants.
-- `canopy-vines`: how the vines climb, and what blueprints, clones, dirty air and saves from before do to them.

local vines = require("__solarpunk__/scripts/canopy-vines")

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
      game.forces.player.technologies[NAME].researched = true -- how it opens is tested in steps
      expect(recipe.enabled, "unlocked by its technology")

      -- Two rows of posts 6 tiles apart, with a track between them.
      C.canopies = {}
      local looks = {}
      for x = -20.5, 21.5, 6 do
        for _, y in pairs({-2.5, 3.5}) do
          expect(fits(NAME, x, y), "canopy beside a canopy", x, y)
          local canopy = build(NAME, x, y)
          C.canopies[#C.canopies + 1] = canopy
          looks[vines.get(canopy)] = true
          expect(vines.get_look(canopy) == 1, "new and bare", canopy.graphics_variation)
        end
      end
      expect(table_size(looks) > 1, "a row mixes its vines", serpent.line(looks))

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

  local V = {}
  local function place(x, y)
    return V.surface.create_entity{name = NAME, position = {x, y}, force = "player", raise_built = true}
  end
  local function speed(value) remote.call("solarpunk-gardens", "set_growth_speed", value) end
  local function status(canopy) return canopy.custom_status and canopy.custom_status.label[1] end
  local function all_at(stage, what)
    for i, canopy in pairs(V.clean) do
      expect(vines.get_look(canopy) == stage, what, i, canopy.graphics_variation)
      expect(vines.get(canopy) == V.vine[i], "the same vine all along", i, vines.get(canopy), V.vine[i])
    end
    expect(vines.get_look(V.dirty) == 1 and status(V.dirty) == "solarpunk.planter-dirty-air", "waits in dirty air", V.dirty.graphics_variation, status(V.dirty))
  end

  local vine_steps =
  {
    function()
      V.surface = lab_surface("canopy-vines")
      V.clean, V.vine = {}, {}
      for i = 1, 8 do
        V.clean[i] = place(i * 6 + 0.5, 0.5)
        V.vine[i] = vines.get(V.clean[i])
      end
      V.dirty, V.slow = place(0.5, 96.5), place(0.5, -95.5)
      local pollution = game.map_settings.pollution
      pollution.enabled, pollution.diffusion_ratio, pollution.ageing = true, 0, 0 -- so it stays in one chunk
      V.surface.set_pollution(V.dirty.position, 100000)
      V.surface.set_pollution(V.slow.position, 120) -- half as fast
      speed(20) -- on the roof in 30 s, along the beams in 90 s, full in 360 s
      return 1400
    end,
    function()
      all_at(1, "still bare")
      return 1000
    end,
    function()
      all_at(2, "up on the roof")
      expect(vines.get_look(V.slow) == 1 and status(V.slow) == "solarpunk.planter-slowed", "slower in dirty air", V.slow.graphics_variation, status(V.slow))
      expect(status(V.clean[1]) == "solarpunk.vines-growing", "says it grows", status(V.clean[1]))
      V.copy = V.clean[1].clone{position = {0.5, 30.5}}
      expect(vines.get_look(V.copy) == 2 and vines.get(V.copy) == V.vine[1], "a clone keeps its vine", V.copy.graphics_variation)
      return 3700
    end,
    function()
      all_at(3, "along the beams")
      expect(vines.get_look(V.slow) == 2, "it climbs in dirty air too", V.slow.graphics_variation)
      expect(vines.get_look(V.copy) == 3, "the clone too", V.copy.graphics_variation)
      speed(0)
      return 1000
    end,
    function()
      all_at(3, "a speed of 0 stops it")
      speed(100)
      return 4000
    end,
    function()
      all_at(4, "full")
      expect(status(V.clean[1]) == "solarpunk.pond-grown", "says so", status(V.clean[1]))

      -- a blueprint keeps the vine, not the growth
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = V.surface, force = "player", area = {{6, 0}, {7, 1}}}
      expect(inventory[1].get_blueprint_entity_count() == 1, "one canopy in the blueprint")
      local ghost = inventory[1].build_blueprint{surface = V.surface, force = "player", position = {30.5, 30.5}}[1]
      local _, built = ghost.revive{raise_revive = true}
      expect(vines.get(built) == V.vine[1] and vines.get_look(built) == 1, "built bare, with the same vine", built.graphics_variation, V.vine[1])
      inventory.destroy()

      built.destroy() -- while it waits for its turn
      V.clean[8].die()
      V.surface.set_pollution(V.dirty.position, 0)
      return 5000
    end,
    function()
      expect(vines.get_look(V.dirty) == 4, "clean air lets it catch up", V.dirty.graphics_variation)
      speed(1)
      return 1
    end,
  }
  return {["timber-canopy"] = steps, ["canopy-vines"] = vine_steps}
end
