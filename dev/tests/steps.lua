-- What opens step by step (prototypes/steps.lua): a new game starts with three things of ours, and each step opens as soon as
-- enough of what it waits for has been made, and never before. Machines make all of it, and two things are made by hand.

return function(say, expect, lab_surface)
  local START = {["solarpunk-gravel-path"] = true, ["solarpunk-timber-fence"] = true, ["solarpunk-planter-box"] = true}
  local force, player, surface, steps, machines
  local late = {} -- steps that were wrong at the last look: the count and the technology may be a tick apart

  local function made(item)
    local count = 0
    for _, s in pairs(game.surfaces) do count = count + force.get_item_production_statistics(s).get_input_count(item) end
    return count
  end

  local function ready(technology)
    for _, before in pairs(technology.prerequisites) do if not before.researched then return false end end
    return true
  end

  local function look()
    for name, step in pairs(steps) do
      local technology = force.technologies[name]
      local due = ready(technology) and made(step.item) >= step.count
      if technology.researched ~= due then
        if late[name] then expect(false, name, due and "is still shut after" or "opened early, after", made(step.item), step.item) end
        late[name] = true
      else late[name] = nil end
      for _, effect in pairs(technology.prototype.effects) do
        expect(force.recipes[effect.recipe].enabled == technology.researched, effect.recipe, "opens with its step")
      end
    end
  end

  -- One machine for each thing steps wait for. It gets the parts of one craft at a time, until enough is made. What comes out of a recipe with
  -- another name, seeds one time in fifty, is made in a fast machine for as long as it takes.
  local FROM = {["jelly"] = "jellynut-processing", ["jellynut-seed"] = "jellynut-processing"}
  local IN_SPACE = {["space-science-pack"] = true}
  local orbit
  local function run()
    local busy = false
    for item, m in pairs(machines) do
      local recipe = force.recipes[FROM[item] or item]
      if FROM[item] then
        if made(item) < m.count then
          busy = true
          if not m.machine then
            m.machine = surface.create_entity{name = "assembling-machine-3", position = {-60 + m.place % 12 * 10, -30 + math.floor(m.place / 12) * 10}, force = force,
              quality = "legendary"}
            m.machine.set_recipe(recipe.name)
            m.machine.get_module_inventory().insert{name = "speed-module-3", count = 4, quality = "legendary"}
          end
          m.machine.get_output_inventory().clear()
          m.machine.insert{name = "jellynut", count = 20}
        end
      elseif m.done < m.crafts then
        busy = true
        if recipe.enabled then
          if not m.machine then
            local i = m.place
            for _, name in ipairs{"assembling-machine-3", "foundry"} do -- the big mining drill is cast
              if prototypes.entity[name] and not (m.machine and m.machine.valid) then
                local where = IN_SPACE[item] and orbit or surface
                m.machine = where.create_entity{name = name, position = {-60 + i % 12 * 10, -30 + math.floor(i / 12) * 10}, force = force, quality = IN_SPACE[item] and "legendary"}
                if IN_SPACE[item] and name == "assembling-machine-3" then m.machine.get_module_inventory().insert{name = "speed-module-3", count = 4, quality = "legendary"} end
                if not pcall(m.machine.set_recipe, item) or not m.machine.get_recipe() then m.machine.destroy() end
              end
            end
            if not m.machine.valid then
              expect(false, "none of the test's machines makes", item)
              m.crafts, m.machine = m.done, nil
              goto continue
            end
          end
          m.done = m.machine.products_finished
          if m.done < m.crafts and not m.machine.is_crafting() then
            m.machine.get_output_inventory().clear()
            for _, part in pairs(recipe.ingredients) do
              if part.type == "fluid" then m.machine.insert_fluid{name = part.name, amount = part.amount}
              else m.machine.insert{name = part.name, count = part.amount} end
            end
          end
        end
      end
      ::continue::
    end
    return busy
  end

  local tries = 0
  local function work(what)
    return function()
      look()
      tries = tries + 1
      if run() and tries < 400 then return 30, true end
      say(what, "after", tries, "looks")
      tries = 0
      return 60
    end
  end

  local function plan(keep)
    machines = {}
    local place = 0
    for _, step in pairs(steps) do
      local m = keep(step.item) and (machines[step.item] or {place = place, done = 0, crafts = 0})
      if m then
        if not machines[step.item] then place = place + 1 end
        machines[step.item] = m
        m.count = math.max(m.count or 0, step.count)
        local yield = 0
        for _, product in pairs(prototypes.recipe[FROM[step.item] or step.item].products) do yield = yield + (product.name == step.item and product.amount or 0) end
        m.crafts = math.max(m.crafts, math.ceil(step.count / yield))
      end
    end
  end

  return {steps = {
    function()
      surface, force, player = lab_surface("steps"), game.forces.player, game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      if not player.character then player.create_character() end
      local places = {surface}
      if script.active_mods["space-age"] then
        orbit = lab_surface("steps-orbit")
        orbit.set_property("gravity", 0)
        places[2] = orbit
      end
      for _, place in pairs(places) do
        place.create_entity{name = "electric-energy-interface", position = {-60, -36}, force = force}
        for i = 0, 71 do place.create_entity{name = "substation", position = {-55 + i % 12 * 10, -30 + math.floor(i / 12) * 10}, force = force} end
      end

      for name, recipe in pairs(force.recipes) do
        if name:find("^solarpunk%-") and not recipe.hidden and recipe.enabled then
          expect(START[name], name, "is there from the start")
          START[name] = "seen"
        end
      end
      for name, seen in pairs(START) do expect(seen == "seen", name, "should be there from the start") end

      steps = {}
      local count, shown, retired = 0, 0, 0
      for name in pairs(prototypes.mod_data["solarpunk-steps"].data) do
        local prototype = prototypes.technology[name]
        local trigger = prototype.research_trigger
        if trigger.type == "craft-item" then
          local item = type(trigger.item) == "table" and trigger.item.name or trigger.item
          steps[name] = {item = item, count = trigger.count}
          count, shown = count + 1, shown + (prototype.hidden and 0 or 1)
          if name:find("^solarpunk%-retired%-") then retired = retired + 1 expect(name == "solarpunk-retired-" .. item and trigger.count == 1, name, "waits for its own machine", item) end
        else expect(name == "solarpunk-beehive", name, "waits for a deed") end
      end
      say(count, "steps,", shown, "on the research screen,", retired, "retired machines")
      look()

      -- Two old machines, by hand.
      player.insert{name = "iron-plate", count = 50}
      player.insert{name = "stone", count = 50}
      expect(player.begin_crafting{recipe = "stone-furnace", count = 1} == 1, "a furnace by hand")
      return 120
    end,
    function()
      expect(force.recipes["solarpunk-retired-stone-furnace"].enabled, "a furnace made by hand opens the retired one")
      expect(not force.recipes["solarpunk-retired-burner-mining-drill"].enabled, "and no other machine")
      player.begin_crafting{recipe = "burner-mining-drill", count = 1}
      return 600
    end,
    function()
      expect(force.recipes["solarpunk-retired-burner-mining-drill"].enabled, "a drill opens the retired drill")
      -- What a new game can reach without any research: paths, fences and hedges.
      plan(function(item) return item:find("^solarpunk%-") and item ~= "solarpunk-garden-grass" and item ~= "solarpunk-sapling"
        and item ~= "solarpunk-sprinkler" and item ~= "solarpunk-solar-kiln" and item ~= "solarpunk-beehive" and item ~= "solarpunk-flagstone-lawn"
        and item ~= "solarpunk-grass-pavers" end)
      return 1
    end,
    work("paths, fences and hedges"),
    function()
      look()
      for _, name in pairs{"boardwalk", "pier", "timber-bench", "timber-signpost", "garden-clutter", "timber-fence-gate", "timber-wall",
        "timber-wall-gate", "hedge", "hedge-arch"} do expect(force.recipes["solarpunk-" .. name].enabled, name, "needs no research") end
      expect(not force.recipes["solarpunk-topiary"].enabled, "topiary waits for Gardening")
      expect(not force.recipes["solarpunk-rainwater-collector"].enabled, "the collector waits for Steam power")
      force.technologies["steam-power"].researched = true
      return 5
    end,
    function()
      expect(force.recipes["solarpunk-rainwater-collector"].enabled, "a box made earlier counts once Steam power is there")
      -- Everything else: the game's own technologies, and the garden's deeds, tested in planter-garden.
      for name, technology in pairs(force.technologies) do
        if not name:find("^solarpunk%-") and not technology.prototype.hidden then technology.researched = true end
      end
      for _, name in pairs{"solarpunk-gardening", "solarpunk-beehive"} do force.technologies[name].researched = true end
      return 5
    end,
    function()
      look()
      plan(function(item) return true end)
      return 1
    end,
    work("the rest"),
    function()
      look()
      for name in pairs(steps) do expect(force.technologies[name].researched, name, "is open in the end") end
    end,
  }}
end
