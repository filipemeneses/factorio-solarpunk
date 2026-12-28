-- How our things open (prototypes/steps.lua): a new game starts with three of them. What costs science opens by research and by nothing else, all of it
-- together. Each free step opens as soon as enough of what it waits for has been made, and never before: machines make all of it, two things by hand.

return function(say, expect, lab_surface)
  local START = {["solarpunk-gravel-path"] = true, ["solarpunk-timber-fence"] = true, ["solarpunk-planter-box"] = true}
  local TIMBERWORK = {["solarpunk-boardwalk"] = true, ["solarpunk-pier"] = true, ["solarpunk-timber-fence-gate"] = true, ["solarpunk-timber-wall"] = true,
    ["solarpunk-timber-wall-gate"] = true} -- all that Timberwork opens
  local force, player, surface, steps, machines, lab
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
  local FROM = {["jelly"] = "jellynut-processing", ["jellynut-seed"] = "jellynut-processing", ["ice"] = "ammoniacal-solution-separation"}
  local function run()
    local busy = false
    for item, m in pairs(machines) do
      local recipe = force.recipes[FROM[item] or item]
      if FROM[item] then
        if made(item) < m.count then
          busy = true
          if not m.machine then
            m.machine = surface.create_entity{name = item == "ice" and "chemical-plant" or "assembling-machine-3",
              position = {-60 + m.place % 12 * 10, -30 + math.floor(m.place / 12) * 10}, force = force, quality = "legendary"}
            m.machine.set_recipe(recipe.name)
            m.machine.get_module_inventory().insert{name = "speed-module-3", count = 4, quality = "legendary"}
          end
          m.machine.get_output_inventory().clear()
          m.machine.clear_fluid_inside()
          for _, part in pairs(recipe.ingredients) do
            if part.type == "fluid" then m.machine.insert_fluid{name = part.name, amount = 4 * part.amount} else m.machine.insert{name = part.name, count = 20} end
          end
        end
      elseif m.done < m.crafts then
        busy = true
        if recipe.enabled then
          if not m.machine then
            local i = m.place
            for _, name in ipairs{"assembling-machine-3", "foundry", "electromagnetic-plant"} do -- the big mining drill is cast, supercapacitors come from Fulgora
              if prototypes.entity[name] and not (m.machine and m.machine.valid) then
                m.machine = surface.create_entity{name = name, position = {-60 + i % 12 * 10, -30 + math.floor(i / 12) * 10}, force = force}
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
      surface.create_entity{name = "electric-energy-interface", position = {-60, -36}, force = force}
      for i = 0, 71 do surface.create_entity{name = "substation", position = {-55 + i % 12 * 10, -30 + math.floor(i / 12) * 10}, force = force} end

      for name, recipe in pairs(force.recipes) do
        if name:find("^solarpunk%-") and not recipe.hidden and recipe.enabled then
          expect(START[name], name, "is there from the start")
          START[name] = "seen"
        end
      end
      for name, seen in pairs(START) do expect(seen == "seen", name, "should be there from the start") end

      -- Every recipe of ours is opened by one technology. All that opens something is on the research screen with a picture of its own, but for the
      -- retired machines. What costs science comes after the packs that it costs.
      local opener, science, free, retired = {}, 0, 0, 0
      steps = {}
      for name, technology in pairs(prototypes.technology) do
        local packs, trigger = technology.research_unit_ingredients, technology.research_trigger
        for _, effect in pairs(technology.effects) do
          local recipe = effect.type == "unlock-recipe" and effect.recipe
          if recipe and recipe:find("^solarpunk%-") and not prototypes.recipe[recipe].hidden then
            expect(not opener[recipe] or script.active_mods["space-age"] and recipe:find("^solarpunk%-sapling"), recipe, "is opened by", opener[recipe], "and by", name)
            opener[recipe] = name
          end
        end
        if name:find("^solarpunk%-retired%-") then
          retired = retired + 1
          expect(technology.hidden and trigger and trigger.count == 1 and name == "solarpunk-retired-" .. trigger.item.name, name, "waits for its own machine")
        elseif name:find("^solarpunk%-") then
          expect(not technology.hidden, name, "is on the research screen")
          expect(helpers.is_valid_sprite_path("technology/" .. name), name, "has a picture")
          if trigger then free = free + 1 else science = science + 1 end
        end
        if name:find("^solarpunk%-") and trigger and trigger.type == "craft-item" then steps[name] = {item = trigger.item.name, count = trigger.count} end
        if name:find("^solarpunk%-") and #packs > 0 then
          local before, more = {}, {technology}
          while more[1] do
            local one = table.remove(more)
            for first, prototype in pairs(one.prerequisites) do if not before[first] then before[first] = true more[#more + 1] = prototype end end
          end
          for _, pack in pairs(packs) do expect(not prototypes.technology[pack.name] or before[pack.name], name, "costs", pack.name, "but doesn't come after it") end
        end
      end
      for name, recipe in pairs(prototypes.recipe) do
        if name:find("^solarpunk%-") and not recipe.hidden and not recipe.enabled and not name:find("%-recycling$") then expect(opener[name], name, "is opened by nothing") end
      end
      for name, before in pairs(prototypes.mod_data["solarpunk-steps"].data) do -- for saves from before
        expect(prototypes.technology[name], name, "is a technology")
        expect(not before.kept or not before.kept.after or prototypes.item[before.kept.after], name, "was kept by whoever made", before.kept and before.kept.after)
      end
      say(science, "for science,", free, "free and on the research screen,", retired, "retired machines")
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
      -- Research: Timberwork, for its ten red packs. All it opens is shut until then, however many fences there are.
      local function known(technology)
        for _, first in pairs(technology.prerequisites) do known(first) end
        technology.researched = true
      end
      known(force.technologies["automation-science-pack"])
      plan(function(item) return false end)
      machines["solarpunk-timber-fence"] = {place = 0, done = 0, crafts = 10}
      return 1
    end,
    work("twenty fences"),
    function()
      for name in pairs(TIMBERWORK) do expect(not force.recipes[name].enabled, name, "waits for science") end
      lab = surface.create_entity{name = "lab", position = {-55, 26}, force = force} -- in reach of the last row of substations
      lab.insert{name = "automation-science-pack", count = 10}
      expect(force.add_research("solarpunk-timberwork"), "Timberwork can be researched")
      return 6500
    end,
    function()
      expect(force.technologies["solarpunk-timberwork"].researched and lab.get_item_count("automation-science-pack") == 0, "ten packs do for Timberwork")
      for name in pairs(TIMBERWORK) do expect(force.recipes[name].enabled, name, "comes with Timberwork") end
      expect(not force.recipes["solarpunk-timber-bench"].enabled, "and the bench waits for its own")
      -- Everything else: the game's own technologies, and ours that cost science, or a deed tested elsewhere.
      for name, technology in pairs(force.technologies) do
        if not name:find("^solarpunk%-") and not technology.prototype.hidden then technology.researched = true end
      end
      for name, technology in pairs(force.technologies) do
        if name:find("^solarpunk%-") and not steps[name] then technology.researched = true end
      end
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
