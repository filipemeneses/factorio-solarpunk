-- The retrofit workbench's recipes (prototypes/base/retrofits.lua): exact parts go in and one machine comes out, in the workbench alone,
-- with no modules or beacons to make more of them; quality in gives quality out; and what a recycler gives back of the product is the
-- normal recipe's parts, never an old machine, and never more than went in.
local K2 = require("numbers").k2

return function(say, expect, lab_surface)
  local BENCH = "solarpunk-retrofit-workbench"
  local KILN, FURNACE, POLE = "solarpunk-solar-kiln", "solarpunk-solar-furnace", "solarpunk-lamp-post-pole"
  local LENS = K2 and "kr-glass" or "copper-plate"
  local WANT = -- written out here and not read from the prototypes, or a wrong number would pass
  {
    ["solarpunk-retrofit-solar-kiln"] =
      {makes = KILN, seconds = 2, takes = {["stone-furnace"] = 1, ["stone-brick"] = 5, ["iron-plate"] = 5, [LENS] = 5, ["iron-gear-wheel"] = 2}},
    ["solarpunk-retrofit-solar-furnace-from-steel-furnace"] =
      {makes = FURNACE, seconds = 5, takes = {["steel-furnace"] = 1, ["steel-plate"] = 4, [LENS] = 10, ["iron-gear-wheel"] = 5}},
    ["solarpunk-retrofit-solar-furnace-from-electric-furnace"] =
      {makes = FURNACE, seconds = 5, takes = {["electric-furnace"] = 1, [LENS] = 10, ["iron-gear-wheel"] = 5}},
    ["solarpunk-retrofit-lamp-post-pole"] =
      {makes = POLE, seconds = 0.5, takes = {["medium-electric-pole"] = 1, ["wood"] = 4, ["small-lamp"] = 1}},
  }
  local PARTS = -- of the normal recipes, which a recycler gives a quarter of back
  {
    [KILN] = {["stone-brick"] = 10, ["iron-plate"] = 5, [LENS] = 5, ["iron-gear-wheel"] = 2},
    [FURNACE] = {["steel-plate"] = 10, ["stone-brick"] = 10, [LENS] = 10, ["iron-gear-wheel"] = 5},
    [POLE] = {["wood"] = 4, ["steel-plate"] = 2, ["small-lamp"] = 1, ["copper-cable"] = 2},
  }
  -- The solar foundry (compat/solar-foundry.lua): a foundry, and the metal of the lenses and the coils.
  if script.active_mods["space-age"] then
    local FOUNDRY = "solarpunk-solar-foundry"
    WANT["solarpunk-retrofit-solar-foundry"] = {makes = FOUNDRY, seconds = 10, takes = {["foundry"] = 1, ["tungsten-plate"] = 50, ["steel-plate"] = 50}}
    PARTS[FOUNDRY] = {["tungsten-carbide"] = 50, ["tungsten-plate"] = 50, ["steel-plate"] = 100, ["electronic-circuit"] = 30, ["refined-concrete"] = 20, ["lubricant"] = 20}
  end
  -- The quick charging post (compat/quick-charging-post.lua) is made here alone: its own recipe, and what a recycler gives a quarter of back.
  local QUICK = "solarpunk-quick-charging-post"
  local ONLY = {[QUICK] = true}
  if script.active_mods["space-age"] then
    WANT[QUICK] = {makes = QUICK, seconds = 2, takes = {["solarpunk-charging-post"] = 1, ["supercapacitor"] = 5}}
    PARTS[QUICK] = WANT[QUICK].takes
  end
  local LEAVES_OUT = {["iron-gear-wheel"] = true, ["wood"] = true, ["tungsten-plate"] = true, ["supercapacitor"] = true} -- one of these, for the bench that gets too little
  local R = {}

  local function same(a, b)
    for k, v in pairs(a) do if b[k] ~= v and not (b[k] and v ~= true and math.abs(b[k] - v) < 1e-9) then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
  end
  -- {name: how many on average} of a recipe's list.
  local function amounts(list)
    local all = {}
    for _, part in pairs(list) do
      all[part.name] = (all[part.name] or 0) + (part.amount + (part.extra_count_fraction or 0)) * (part.independent_probability or 1)
    end
    return all
  end
  -- What a list is made of, down to plates and stone.
  local BASIC = {["iron-plate"] = true, ["copper-plate"] = true, ["steel-plate"] = true, ["stone"] = true, ["wood"] = true, ["plastic-bar"] = true,
    ["tungsten-carbide"] = true, ["tungsten-plate"] = true, ["refined-concrete"] = true, ["lubricant"] = true, ["supercapacitor"] = true}
  local function raw(list, into)
    into = into or {}
    for name, count in pairs(list) do
      if BASIC[name] then into[name] = (into[name] or 0) + count
      else
        local parts, made = amounts(prototypes.recipe[name].ingredients), amounts(prototypes.recipe[name].products)[name]
        for part, amount in pairs(parts) do parts[part] = amount * count / made end
        raw(parts, into)
      end
    end
    return into
  end

  local function put(name, x, y, force)
    local made = R.surface.create_entity{name = name, position = {x, y}, force = force or R.force, raise_built = true}
    expect(made, name, "can't be placed")
    return made
  end
  local function contents(inventory, all)
    all = all or {}
    for _, stack in pairs(inventory and inventory.get_contents() or {}) do
      local key = (stack.quality == "normal" and "" or stack.quality .. " ") .. stack.name
      all[key] = (all[key] or 0) + stack.count
    end
    return all
  end
  local function holds(machine)
    local all = {}
    for i = 1, machine.get_max_inventory_index() do contents(machine.get_inventory(i), all) end
    return all
  end
  local function fill(machine, parts, quality)
    for name, count in pairs(parts) do
      local taken = machine.insert{name = name, count = count, quality = quality}
      expect(taken == count, machine.get_recipe().name, "takes", count, name, "but took", taken)
    end
  end

  return {retrofit = {
    function()
      R = {surface = lab_surface("retrofit"), force = game.create_force("retrofit"), benches = {}}
      for _, technology in pairs(R.force.technologies) do technology.researched = true end

      -- What there is, and what it takes and makes.
      local seen = 0
      for name, recipe in pairs(prototypes.recipe) do
        local ours = false
        for _, category in pairs(recipe.categories) do ours = ours or category == "solarpunk-retrofitting" end
        local want = WANT[name]
        expect(ours == (want ~= nil), name, ours and "is made in the workbench, but not known to this test" or "isn't made in the workbench")
        if ours and want then
          seen = seen + 1
          expect(#recipe.categories == 1, name, "is made elsewhere too")
          expect(same(want.takes, amounts(recipe.ingredients)), name, "takes", serpent.line(amounts(recipe.ingredients)))
          expect(same({[want.makes] = 1}, amounts(recipe.products)), name, "makes", serpent.line(amounts(recipe.products)))
          expect(same(PARTS[want.makes], amounts(prototypes.recipe[want.makes].ingredients)), "the normal recipe of", want.makes)
          expect(recipe.energy == want.seconds and recipe.energy == prototypes.recipe[want.makes].energy, name, "takes as long as the normal one", recipe.energy)
          expect(not ONLY[want.makes] or name == want.makes, name, "is a second way to it")
          expect(not recipe.enabled and R.force.recipes[name].enabled, name, "is shut at first and opened by a technology")
          expect(helpers.is_valid_sprite_path("recipe/" .. name), name, "has a picture for the line that announces it")
          expect(not recipe.allowed_effects or not recipe.allowed_effects.productivity, name, "allows productivity")

          -- Making an old machine only to rebuild it saves no metal, and no wood.
          if not K2 then
            local with, without = raw(want.takes), raw(PARTS[want.makes])
            for material, count in pairs(without) do
              expect(material == "stone" or with[material] >= count - 1e-9, name, "saves", material, with[material], "for", count)
            end
          end
        end
      end
      expect(seen == table_size(WANT), "retrofits:", seen)

      -- In the workbench and nowhere else, and nothing else in it.
      for name, machine in pairs(prototypes.entity) do
        if machine.crafting_categories then
          expect((machine.crafting_categories["solarpunk-retrofitting"] or false) == (name == BENCH), name, "makes retrofits")
        end
      end
      local bench = prototypes.entity[BENCH]
      expect(same(bench.crafting_categories, {["solarpunk-retrofitting"] = true, ["parameters"] = true}), -- the game adds those of blueprints
        "the workbench makes something else too:", serpent.line(bench.crafting_categories))
      expect(bench.module_inventory_size == 0, "module slots:", bench.module_inventory_size)

      -- Not by hand, with everything at hand.
      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      if not player.character then player.create_character() end
      player.force = R.force
      for name, want in pairs(WANT) do
        for part, count in pairs(want.takes) do player.insert{name = part, count = count} end
        expect(player.begin_crafting{recipe = name, count = 1, silent = true} == 0, name, "is made by hand")
      end
      expect(player.crafting_queue_size == 0, "nothing is made by hand")
      player.force = "player"

      -- The parts of one, and of one with a part missing. A beacon full of speed modules stands by.
      put("electric-energy-interface", -12, 0)
      for _, x in pairs{-6, 10, 26} do for _, y in pairs{0, 18} do put("substation", x, y) end end
      local x = -10
      for name, want in pairs(WANT) do
        local whole, short = put(BENCH, x, 5), put(BENCH, x, 9)
        for _, machine in pairs{whole, short} do machine.set_recipe(name) end
        fill(whole, want.takes)
        local less = {}
        for part, count in pairs(want.takes) do less[part] = LEAVES_OUT[part] and count - 1 or count end
        fill(short, less)
        R.benches[name] = {whole = whole, short = short, less = less}
        x = x + 5
      end
      local beacon = put("beacon", 0.5, -4.5)
      local module = beacon.get_module_inventory()
      if module then module.insert{name = "speed-module", count = 2} end
      R.near = put(BENCH, 0, -8) -- in its reach
      R.near.set_recipe("solarpunk-retrofit-solar-kiln")
      expect(R.near.insert{name = "speed-module", count = 1} == 0, "a module goes in")
      R.witness = put("assembling-machine-2", 4.5, -7.5) -- which does feel the beacon
      R.started = game.tick

      if script.feature_flags.quality then -- a rare machine of rare parts, and none of common ones
        local x = -10
        for name, want in pairs(WANT) do
          local rare = put(BENCH, x, 13)
          rare.set_recipe(name, "rare")
          for part in pairs(want.takes) do expect(not rare.can_insert{name = part, count = 1}, "a rare", name, "takes a common", part) end
          fill(rare, want.takes, "rare")
          R.benches[name].rare = rare
          x = x + 5
        end
      end
      return 90
    end,
    function()
      expect(R.benches["solarpunk-retrofit-solar-kiln"].whole.products_finished == 0, "a kiln takes 2 seconds, not less")
      return 60 * 10 + 30 - 90
    end,
    function()
      expect(R.witness.speed_bonus > 0, "the beacon doesn't work, so this shows nothing")
      expect(R.near.speed_bonus == 0 and R.near.productivity_bonus == 0, "a beacon hurries the workbench", R.near.speed_bonus)
      for name, want in pairs(WANT) do
        local bench = R.benches[name]
        expect(bench.whole.products_finished == 1 and same({[want.makes] = 1}, holds(bench.whole)), name, "made", serpent.line(holds(bench.whole)))
        expect(bench.short.products_finished == 0 and same(bench.less, holds(bench.short)), name, "with a part missing", serpent.line(holds(bench.short)))
        if bench.rare then
          expect(bench.rare.products_finished == 1 and same({["rare " .. want.makes] = 1}, holds(bench.rare)), name, "of rare parts made", serpent.line(holds(bench.rare)))
        end
      end

      if not prototypes.recipe[KILN .. "-recycling"] then return 1 end
      -- The recycler: the normal recipe's parts, for whichever way it was made.
      local least = 1
      for product, parts in pairs(PARTS) do
        local quarter = {}
        for part, count in pairs(parts) do if prototypes.item[part] then quarter[part] = count / 4 end end -- a fluid is gone
        local back = amounts(prototypes.recipe[product .. "-recycling"].products)
        expect(same(quarter, back), product, "gives back", serpent.line(back))
        for name, want in pairs(WANT) do
          expect(not prototypes.recipe[name .. "-recycling"] or ONLY[name], name, "has a recycling recipe of its own")
          if want.makes == product and not K2 then
            local with, again = raw(want.takes), raw(back)
            for material, count in pairs(again) do
              expect(count <= (with[material] or 0) + 1e-9, name, "and the recycler make", material, "out of nothing:", count, "of", with[material])
              if material ~= "stone" then expect(count <= with[material] / 4 + 1e-9, name, "loses three quarters of the", material, count, "of", with[material]) end
            end
          end
        end
      end
      -- And in truth, kilns of the workbench in a recycler.
      R.recycler = put("recycler", 40, 5)
      put("substation", 36, 1)
      expect(R.recycler.insert{name = KILN, count = 40} == 40, "kilns go into the recycler")
      R.back, R.looks = {}, 0
      return 60
    end,
    function()
      if not R.recycler then return 1 end
      -- What it makes lies in it and on the ground before it. It is taken away, or the recycler would stop.
      local made = R.recycler.get_output_inventory()
      for name, count in pairs(contents(made)) do R.back[name] = (R.back[name] or 0) + count end
      made.clear()
      for _, item in pairs(R.surface.find_entities_filtered{type = "item-entity"}) do
        R.back[item.stack.name] = (R.back[item.stack.name] or 0) + item.stack.count
        item.destroy()
      end
      R.looks = R.looks + 1
      if R.recycler.products_finished < 40 and R.looks < 60 then return 60, true end
      local back = R.back
      say("back of 40 kilns", serpent.line(back))
      expect(R.recycler.products_finished == 40 and (back["stone-brick"] or 0) >= 80, "forty kilns were recycled", R.recycler.products_finished)
      for name, count in pairs(back) do expect(PARTS[KILN][name], "a recycled kiln gave", count, name) end
      return 1
    end,
  }}
end
