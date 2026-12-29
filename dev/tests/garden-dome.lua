-- The garden dome. With Space Age: that it works on a ship alone, what hangs and grows in it, and that one normal tree comes
-- out of it in ten minutes however good the dome and its parts are. Without: that a rocket brings the tree back.

local lights = require("__solarpunk__/prototypes/base/journey-lights")
local domes = require("__solarpunk__/scripts/dome-look")
local DOME, TREE = "solarpunk-garden-dome", "solarpunk-journey-tree"

return function(say, expect, lab_surface)
  local T = {}

  -- What is drawn in a dome: {[sprite] = true}, and how many.
  local function drawn(dome)
    local found, count = {}, 0
    for _, drawing in pairs(rendering.get_all_objects("solarpunk")) do
      if drawing.type == "sprite" and drawing.target.entity == dome then found[drawing.sprite], count = true, count + 1 end
    end
    return found, count
  end
  local function platform(name)
    local p = game.forces.player.create_space_platform{name = name, planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    p.apply_starter_pack()
    local tiles = {}
    for x = -30, 30 do for y = -20, 20 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    p.surface.set_tiles(tiles)
    return p.surface
  end
  local function put(s, name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(extra or {}) do spec[key] = value end
    return s.create_entity(spec) or error("can't build " .. name)
  end
  local function recipe_parts(made)
    local parts = {}
    for _, i in pairs(prototypes.recipe[made or TREE].ingredients) do parts[i.name] = i.amount end
    return parts
  end
  local function fill(dome, but)
    for name, amount in pairs(recipe_parts()) do
      if name == "water" then dome.set_fluid(1, {name = "water", amount = amount})
      elseif name ~= but then expect(dome.insert{name = name, count = amount} == amount, name, "fits in") end
    end
  end

  local in_space =
  {
    function()
      local force = game.forces.player
      local parts = recipe_parts()
      -- All five lights, or one that got another name would fall out without a word. Whatever opens a light has to come before the tree.
      local opened, kinds = {}, 0
      for first in pairs(prototypes.technology[TREE].prerequisites) do
        for _, effect in pairs(prototypes.technology[first].effects) do if effect.type == "unlock-recipe" then opened[effect.recipe] = first end end
      end
      for _, light in ipairs(lights) do
        kinds = kinds + 1
        expect(parts[light.item] == lights.amount, light.planet, "has its part in the recipe", parts[light.item])
        expect(opened[light.item], "the tree's research waits for what opens the light of", light.planet)
      end
      expect(kinds == 5, "five planets, five lights", kinds)
      expect(parts["promethium-asteroid-chunk"] == 250 and parts["solarpunk-sapling"] == 1 and parts["overgrowth-yumako-soil"] == 20 and parts.water == 1000, "the rest of it")
      expect(not force.recipes[DOME].enabled and not force.recipes[TREE].enabled, "both wait for research")

      local s = platform("garden")
      T.s = s
      T.dome = put(s, DOME, 12.5, 4.5)
      T.power = put(s, "electric-energy-interface", 0, -12)
      for _, at in pairs({{6, -3}, {18, -3}, {-12, -3}}) do put(s, "substation", at[1], at[2]) end

      -- On the ground it can't be built, and one that a script puts there does nothing.
      local ground = lab_surface("garden-dome")
      expect(not ground.can_place_entity{name = DOME, position = {0, 0}, force = "player"}, "not on a planet")
      expect(s.can_place_entity{name = DOME, position = {-20.5, 4.5}, force = "player"}, "on a ship")
      T.wrong = {ground.create_entity{name = DOME, position = {0.5, 0.5}, force = "player"}, put(ground, DOME, 20.5, 0.5)}
      put(ground, "electric-energy-interface", 10, 10)
      put(ground, "substation", 10, 7)

      expect(prototypes.entity[DOME].get_max_circuit_wire_distance() == 9, "takes circuit wires")
      local crafted, asked = prototypes.recipe[TREE], prototypes.technology[TREE]
      expect(crafted.energy == 600 and #crafted.products == 1 and crafted.products[1].amount == 1, "one tree in ten minutes")
      expect(asked.prerequisites["overgrowth-soil"], "its research asks for the soil")

      -- An inserter that brings it all.
      T.fed = put(s, DOME, -12.5, 4.5)
      T.chest = put(s, "steel-chest", -18.5, 4.5)
      put(s, "bulk-inserter", -17.5, 4.5, {direction = defines.direction.west})
      T.chest.insert{name = "solarpunk-sapling", count = 20}
      T.chest.insert{name = "promethium-asteroid-chunk", count = 4}

      -- Before the research it takes what the ship brings it, and waits.
      local found, count = drawn(T.dome)
      expect(count == 0, "bare earth at first", count)
      T.dome.insert{name = "solarpunk-sapling", count = 1}
      T.dome.insert{name = lights[1].item, count = lights.amount}
      T.dome.insert{name = lights[3].item, count = lights.amount - 1}
      return 70
    end,
    function()
      local found, count = drawn(T.dome)
      expect(count == 2 and found[domes.sapling] and found[domes.light(lights[1].planet)], "a sapling and the first light", serpent.line(found))
      T.dome.insert{name = lights[3].item, count = 1}
      return 70
    end,
    function()
      local found, count = drawn(T.dome)
      expect(count == 3 and found[domes.light(lights[3].planet)], "the light of the third planet once it is complete", serpent.line(found))
      T.dome.get_inventory(defines.inventory.crafter_input).clear()
      return 70
    end,
    function()
      local _, count = drawn(T.dome)
      expect(count == 0, "bare earth again when all is taken out", count)
      fill(T.dome)
      return 140
    end,
    function()
      T.progress = T.dome.crafting_progress
      expect(T.dome.is_crafting() and T.progress < 0.01, "with all it needs it starts, and is held back at once", T.progress)
      return 600
    end,
    function()
      expect(T.dome.crafting_progress == T.progress, "nothing grows before the research", T.dome.crafting_progress, T.progress)
      expect(T.dome.custom_status and T.dome.custom_status.label[1] == "solarpunk.garden-dome-locked", "it says what it waits for")
      local saplings = T.fed.get_item_count("solarpunk-sapling")
      expect(saplings >= 1 and saplings < 20, "an inserter brings what one tree takes, and stops", saplings)
      game.forces.player.recipes[TREE].enabled = true
      game.forces.player.technologies[DOME].researched = true
      expect(game.forces.player.recipes[DOME].enabled, "the dome opens")
      T.start = game.tick
      return 140
    end,
    function()
      expect(T.dome.crafting_progress > T.progress and not T.dome.custom_status, "the tree grows", T.dome.status)
      local found, count = drawn(T.dome)
      expect(count == 1 + #lights and found[domes.growing(1)], "with every light", serpent.line(found))

      for _, wrong in ipairs(T.wrong) do
        expect(wrong.custom_status and wrong.custom_status.label[1] == "solarpunk.garden-dome-wrong-place", "says it is out of place")
        fill(wrong)
      end

      -- Better parts, a better dome, modules.
      T.better = put(T.s, DOME, 24.5, 4.5, {quality = "legendary"})
      expect(T.better.crafting_speed == 2.5, "a better dome is faster, as any machine", T.better.crafting_speed)
      expect(T.better.get_module_inventory() == nil or #T.better.get_module_inventory() == 0, "no modules")
      expect(T.better.insert{name = "solarpunk-sapling", count = 1, quality = "legendary"} == 0, "takes normal parts only")
      fill(T.better)
      return 16000
    end,
    function()
      expect(T.better.get_output_inventory().get_item_count{name = TREE, quality = "normal"} == 1, "a legendary dome makes a normal tree", T.better.status)
      local found = drawn(T.better)
      expect(found[domes.growing(domes.stages)], "it stands in the dome until it is taken", serpent.line(found))
      T.better.get_output_inventory().clear()
      return 70
    end,
    function()
      local _, count = drawn(T.better)
      expect(count == 0, "and then there is bare earth", count)
      expect(T.dome.crafting_progress > 0.4 and T.dome.crafting_progress < 0.6, "the normal one is half way", T.dome.crafting_progress)
      local found = drawn(T.dome)
      expect(found[domes.growing(2)] and not found[domes.growing(1)], "its tree has grown", serpent.line(found))
      for _, wrong in ipairs(T.wrong) do expect(not wrong.is_crafting() and wrong.products_finished == 0, "nothing grows on the ground", wrong.status) end
      return T.start + 36100 - game.tick
    end,
    function()
      expect(T.dome.products_finished == 1, "done after ten minutes", T.dome.products_finished, T.dome.crafting_progress)
      T.copy = T.dome.clone{position = {12.5, -12.5}}
      return 70
    end,
    function()
      local copy = T.copy
      local _, count = drawn(copy)
      expect(count == 1 + #lights, "a clone shows the same", count)
      T.dome.destroy()
      copy.get_output_inventory().clear()
      fill(copy)
      return 130 -- its first stage comes into view, and then stands there
    end,
    function()
      T.copy.crafting_progress = .9955 -- less than three seconds are left
      return 86
    end,
    function()
      local coming = T.s.find_entities_filtered{name = domes.appears(domes.stages)}
      expect(T.copy.is_crafting() and #coming == 1, "it comes into flower while its lamps still burn", T.copy.status, #coming)
      return 150
    end,
    function()
      expect(not T.copy.is_crafting() and drawn(T.copy)[domes.growing(domes.stages)], "and stands there", T.copy.status)
      expect(T.s.count_entities_filtered{name = domes.appears(domes.stages)} == 0, "nothing is left of the effect")
      T.copy.die()
      return 70
    end,
    function()
      local left = 0
      for _, drawing in pairs(rendering.get_all_objects("solarpunk")) do
        if drawing.type == "sprite" and drawing.sprite:find("^solarpunk%-garden%-dome") then left = left + 1 end
      end
      expect(left == select(2, drawn(T.fed)), "nothing is left hanging in the air", left)
      return 1
    end,
  }

  local by_rocket =
  {
    function()
      local s = lab_surface("garden-dome")
      T.s = s
      local force = game.forces.player
      force.technologies[TREE].researched = true
      expect(force.recipes[DOME].enabled, "the research opens the dome")
      expect(not prototypes.entity[DOME] and not prototypes.recipe[TREE], "there is no building, and no other way to the tree")
      T.pad = put(s, "cargo-landing-pad", 0, -30)
      T.silo = put(s, "rocket-silo", 0, 0)
      put(s, "electric-energy-interface", 14, 0)
      put(s, "substation", 10, 0)
      T.silo.rocket_parts = 100

      -- The dome itself: inserters bring its 4,000 packs, which is far more than any other recipe takes of one thing.
      T.packs = recipe_parts(DOME)["space-science-pack"]
      expect(T.packs == 4000, "four satellites' worth of packs", T.packs)
      T.maker = put(s, "assembling-machine-3", -20.5, 0.5)
      T.maker.set_recipe(DOME)
      put(s, "electric-energy-interface", -24, 8)
      put(s, "substation", -20, 6)
      T.chest = put(s, "steel-chest", -20.5, -2.5)
      force.bulk_inserter_capacity_bonus = 11 -- fully researched
      put(s, "bulk-inserter", -20.5, -1.5, {direction = defines.direction.north})
      expect(T.chest.insert{name = "space-science-pack", count = 20000} == 20000, "the chest holds the packs")
      for name, amount in pairs(recipe_parts(DOME)) do
        if name ~= "space-science-pack" and name ~= "solarpunk-sapling" then expect(T.maker.insert{name = name, count = amount} == amount, name, "fits in") end
      end
      return 1
    end,
    function()
      -- Without a sapling it can't start, so this shows how many packs inserters bring at most.
      local now = T.maker.get_item_count("space-science-pack")
      if now ~= T.held then T.held = now return 600, true end
      say("inserters bring", now, "packs, after", game.tick, "ticks")
      expect(now >= T.packs and now < T.packs * 1.1, "inserters bring the packs of one dome, and stop", now)
      T.maker.insert{name = "solarpunk-sapling", count = 1}
      return 30 * 60
    end,
    function()
      expect(T.maker.get_output_inventory().get_item_count(DOME) == 1, "a dome is made", T.maker.status)
      return 1
    end,
    function()
      T.waited = (T.waited or 0) + 60
      if T.silo.rocket_silo_status ~= defines.rocket_silo_status.rocket_ready and T.waited < 6000 then return 60, true end
      T.silo.send_to_orbit_automatically = true
      expect(T.silo.get_inventory(defines.inventory.rocket_silo_rocket).insert{name = DOME, count = 1} == 1, "a dome fits in the rocket")
      return 60
    end,
    function()
      T.waited = T.waited + 60
      local count = T.pad.get_inventory(defines.inventory.cargo_landing_pad_main).get_item_count(TREE)
      if count == 0 and T.waited < 12000 then return 60, true end
      expect(count == 1, "one tree comes down", count)
      return 1
    end,
  }
  return {["garden-dome"] = script.active_mods["space-age"] and in_space or by_rocket}
end
