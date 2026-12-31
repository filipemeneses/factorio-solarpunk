-- The gathering vat (prototypes/compat/gathering-vat.lua): what it takes and gives, where it stands, water that runs through a row of vats, bioflux that
-- spoils in it, a better one, and what it adds to a belt of scrap.
return function(say, expect, lab_surface)
  local VAT, RECIPE = "solarpunk-gathering-vat", "solarpunk-holmium-gathering"
  if not script.active_mods["space-age"] then
    return {["gathering-vat-missing"] = {function() -- without Space Age there is none, and nothing of it
      for _, kind in pairs({"entity", "item", "recipe", "technology", "recipe_category"}) do
        for name in pairs(prototypes[kind]) do expect(not name:find("gathering-vat", 1, true) and not name:find("holmium", 1, true), kind, name, "is there") end
      end
      return 1
    end}}
  end
  local CRAFT, CONCRETE, WATER, ORE = 1200, 60, 100, 2
  local S, C = nil, {}

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    local made = assert(S.create_entity(spec), name)
    made.destructible = false -- there is lightning
    return made
  end
  -- Fulgora: a vat can't stand on the tests' own surface, unless that one gets Fulgora's magnetic field.
  local function fulgora(name)
    S = lab_surface(name)
    S.set_property("magnetic-field", 99)
    S.request_to_generate_chunks({0, 0}, 6)
    S.force_generate_chunk_requests()
    C = {}
  end
  local function power(x, y)
    put("electric-energy-interface", x, y)
    return put("substation", x + 2, y)
  end
  local function fed(vat, concrete, bioflux, water)
    if concrete > 0 then expect(vat.insert{name = "concrete", count = concrete} == concrete, "takes no", concrete, "concrete") end
    if bioflux > 0 then expect(vat.insert{name = "bioflux", count = bioflux} == bioflux, "takes no", bioflux, "bioflux") end
    if water > 0 then vat.set_fluid(1, {name = "water", amount = water}) end
    return vat
  end
  local function ore(vat) return vat.get_output_inventory().get_item_count("holmium-ore") end
  local function done(vat) return vat.products_finished + vat.crafting_progress end
  local function inside(vat, what) return vat.get_inventory(defines.inventory.crafter_input).get_item_count(what) end
  local function name_of(status) for name, value in pairs(defines.entity_status) do if value == status then return name end end end

  return
  {
    ["gathering-vat"] =
    {
      function()
        local vat, recipe, technology = prototypes.entity[VAT], prototypes.recipe[RECIPE], prototypes.technology[VAT]
        expect(vat.module_inventory_size == 2, "module slots", vat.module_inventory_size)
        expect(math.abs(vat.get_max_energy_usage() * 60 - 500000) < 1, "power", vat.get_max_energy_usage() * 60)
        expect(recipe.allowed_effects.productivity, "no productivity modules")
        local reach = {} -- everything it is made of and lives on can be made once it opens
        local function learn(one)
          if reach[one.name] then return end
          reach[one.name] = true
          for _, before in pairs(one.prerequisites) do learn(before) end
        end
        learn(technology)
        for _, name in pairs({"electromagnetic-science-pack", "agricultural-science-pack", "carbon-fiber", "bioflux", "holmium-processing", "processing-unit", "recycling"}) do
          expect(reach[name], "opens before", name)
        end

        fulgora("gathering-vat")
        -- Nowhere but on Fulgora.
        for _, planet in pairs({"nauvis", "gleba", "vulcanus", "fulgora", "aquilo"}) do
          local on = game.planets[planet].surface or game.planets[planet].create_surface()
          local can = on.get_property("magnetic-field") >= vat.surface_conditions[1].min
          expect(can == (planet == "fulgora"), "on", planet, can)
        end
        S.set_property("magnetic-field", 90)
        expect(not S.can_place_entity{name = VAT, position = {0, 0}, force = "player", build_check_type = defines.build_check_type.manual}, "stands in Nauvis's field")
        S.set_property("magnetic-field", 99)
        expect(S.can_place_entity{name = VAT, position = {0, 0}, force = "player", build_check_type = defines.build_check_type.manual}, "doesn't stand in Fulgora's")
        -- A recycler gives holmium ore back as itself, and "Total raw" counts ore, not concrete.
        local back = prototypes.recipe["holmium-ore-recycling"].products
        expect(#back == 1 and back[1].name == "holmium-ore", "a recycler makes", back[1].name, "of the ore")
        expect(not recipe.allow_decomposition, "Total raw counts concrete")

        power(0, -8) put("substation", 14, -8)
        C.one = fed(put(VAT, 0, 0), CONCRETE * 2, 2, 300)
        C.dry = fed(put(VAT, 7, 0), CONCRETE, 1, 0)
        C.bare = fed(put(VAT, -7, 0), 0, 1, 300)
        C.hungry = fed(put(VAT, 14, 0), CONCRETE, 0, 300)
        expect(C.hungry.insert{name = "bioflux", count = 1, quality = "rare"} == 0 and C.bare.insert{name = "concrete", count = 1, quality = "rare"} == 0, "takes better parts")
        C.helped = fed(put(VAT, 21, 0), CONCRETE * 2, 2, 300) -- two productivity modules: +20% ore, 30% slower
        put("substation", 21, 6) put("substation", 7, 6)
        expect(C.helped.get_module_inventory().insert{name = "productivity-module-3", count = 2} == 2, "takes no two modules")
        expect(C.one.get_recipe() and C.one.get_recipe().name == RECIPE, "has to be told what to make")
        return CRAFT * 2 + 30
      end,
      function()
        expect(ore(C.one) == 2 * ORE, "two rounds gave", ore(C.one), "ore")
        expect(inside(C.one, "concrete") == 0 and inside(C.one, "bioflux") == 0, "left:", inside(C.one, "concrete"), inside(C.one, "bioflux"))
        expect(math.abs(C.one.get_fluid_count("water") - (300 - 2 * WATER)) < 1, "water left", C.one.get_fluid_count("water"))
        for _, idle in pairs({"dry", "bare", "hungry"}) do expect(done(C[idle]) == 0, idle, "works") end
        local much = 2 + 30 / CRAFT -- what a bare one would have done, had it had more to work with
        expect(math.abs(done(C.helped) - 0.7 * much) < 0.02 and math.abs(C.helped.bonus_progress - 0.2 * 0.7 * much) < 0.02, "with modules:", done(C.helped), C.helped.bonus_progress)
        say("waiting: ", name_of(C.dry.status), ", ", name_of(C.bare.status), ", ", name_of(C.hungry.status))
        return 1
      end,
    },

    -- Water goes from vat to vat, whichever sides touch, and a pipe may join any of the four.
    ["gathering-vat-row"] =
    {
      function()
        fulgora("gathering-vat-row")
        power(0, -4) put("substation", 7, 4)
        C.row = {}
        for i, at in ipairs({{0, 0}, {5, 0}, {10, 0}, {10, 5}}) do C.row[i] = fed(put(VAT, at[1], at[2], {direction = (i % 4) * 4}), CONCRETE, 1, 0) end
        for i, vat in ipairs(C.row) do expect(#vat.get_fluid_box_pipe_connections(1) == 4, "vat", i, "has", #vat.get_fluid_box_pipe_connections(1), "pipes") end
        local tank = put("infinity-pipe", -3, 0)
        tank.set_infinity_pipe_filter{name = "water", percentage = 1}
        return CRAFT + 300
      end,
      function()
        for i, vat in ipairs(C.row) do expect(ore(vat) == ORE, "vat", i, "in the row gave", ore(vat), name_of(vat.status)) end
        return 1
      end,
    },

    -- The ship is late, and the bioflux in the vat spoils. The inserter that fetches the ore takes the spoilage out, and the vat goes on by itself when fresh
    -- bioflux comes. One that nobody empties works once more and keeps what it made until somebody does, as a biochamber.
    ["gathering-vat-spoiled"] =
    {
      function()
        fulgora("gathering-vat-spoiled")
        power(2, 5)
        C.vat = fed(put(VAT, 0, 0), 0, 3, 300) -- nothing to work with but bioflux
        C.kept = fed(put(VAT, 8, 0), 0, 3, 300) -- and one that nobody empties
        put("fast-inserter", 0, 3, {direction = defines.direction.north})
        C.chest = put("steel-chest", 0, 4)
        for _, vat in pairs({C.vat, C.kept}) do
          local stack = vat.get_inventory(defines.inventory.crafter_input).find_item_stack("bioflux")
          stack.spoil_percent = 0.999
        end
        return 1200
      end,
      function()
        expect(inside(C.vat, "bioflux") == 0, "still fresh")
        expect(C.chest.get_item_count("spoilage") == 3, "taken out:", C.chest.get_item_count("spoilage"), "left:", C.vat.get_item_count("spoilage"))
        expect(C.kept.get_output_inventory().get_item_count("spoilage") == 3, "spoilage not among the products", C.kept.get_item_count("spoilage"))
        for _, vat in pairs({C.vat, C.kept}) do fed(vat, CONCRETE, 1, 0) end
        return CRAFT + 200
      end,
      function()
        expect(C.chest.get_item_count("holmium-ore") == ORE, "after the spoilage:", C.chest.get_item_count("holmium-ore"))
        expect(ore(C.kept) == 0 and C.kept.status == defines.entity_status.full_output, "nobody emptied it:", ore(C.kept), name_of(C.kept.status))
        C.kept.get_output_inventory().clear()
        return 5
      end,
      function()
        expect(ore(C.kept) == ORE, "emptied, it gives", ore(C.kept), name_of(C.kept.status))
        return 1
      end,
    },

    -- A better vat is faster and draws the same. One laid over an ordinary one goes on with what is in it.
    ["gathering-vat-quality"] =
    {
      function()
        fulgora("gathering-vat-quality")
        power(0, -8) put("substation", 16, -8) put("substation", 30, -8)
        C.vats = {}
        for i, quality in ipairs({"normal", "uncommon", "rare", "epic", "legendary"}) do
          C.vats[quality] = fed(put(VAT, (i - 1) * 7, 0, {quality = quality}), CONCRETE * 2, 3, 300)
        end
        return CRAFT / 2
      end,
      function()
        for quality, vat in pairs(C.vats) do
          local much, watts = done(vat), vat.prototype.get_max_energy_usage(quality)
          expect(math.abs(much - prototypes.quality[quality].default_multiplier / 2) < 0.02, quality, "did", much)
          expect(watts == vat.prototype.get_max_energy_usage(), quality, "draws", watts)
        end
        local old = C.vats.normal
        C.before = {concrete = inside(old, "concrete"), bioflux = inside(old, "bioflux"), work = old.crafting_progress} -- its water is the pipe's: that comes back from there
        old.order_upgrade{force = "player", target = {name = VAT, quality = "legendary"}}
        C.new = old.apply_upgrade()
        expect(C.new and C.new.valid and C.new.quality.name == "legendary", "no upgrade")
        for what, much in pairs(C.before) do
          local now = what == "work" and C.new.crafting_progress or inside(C.new, what)
          expect(math.abs(now - much) < 0.01, what, "was", much, "is", now)
        end
        C.new.set_fluid(1, {name = "water", amount = 300})
        return CRAFT
      end,
      function()
        expect(ore(C.new) == 2 * ORE, "the better one ends with", ore(C.new))
        return 1
      end,
    },

    -- What it is for: nearly the scrap of an express belt for ten minutes. Recyclers take it apart, the vat gets the concrete. How much more holmium is that?
    ["gathering-vat-scrap"] =
    {
      function()
        fulgora("gathering-vat-scrap")
        game.forces.player.recipes["scrap-recycling"].enabled = true
        C.recyclers, C.chests = {}, {}
        for i = 0, 17 do -- 2.2 scrap a second each, with the time they take to throw things out
          if i % 6 == 0 then power(i * 3, -8) end
          local recycler = put("recycler", i * 3, 0)
          C.recyclers[i + 1] = recycler
          C.chests[i + 1] = put("steel-chest", recycler.drop_position.x, recycler.drop_position.y)
        end
        C.vat = put(VAT, 0, 12)
        put("substation", 4, 9)
        local tank = put("infinity-pipe", -3, 12)
        tank.set_infinity_pipe_filter{name = "water", percentage = 1}
        C.waits, C.rounds, C.made, C.used = 0, 0, {}, 0
        return 30
      end,
      function()
        for i, recycler in pairs(C.recyclers) do
          recycler.insert{name = "scrap", count = 10}
          for _, stack in pairs(C.chests[i].get_inventory(defines.inventory.chest).get_contents()) do
            C.made[stack.name] = (C.made[stack.name] or 0) + stack.count
            if stack.name == "concrete" then C.waits = C.waits + stack.count end
          end
          C.chests[i].clear_items_inside()
        end
        local want = math.min(C.waits, 2 * CONCRETE - inside(C.vat, "concrete"))
        if want > 0 then C.waits = C.waits - C.vat.insert{name = "concrete", count = want} end
        if inside(C.vat, "bioflux") < 2 then C.used = C.used + C.vat.insert{name = "bioflux", count = 1} end
        C.rounds = C.rounds + 1
        if C.rounds < 1200 then return 30, true end
        local scrap = 0
        for _, recycler in pairs(C.recyclers) do scrap = scrap + recycler.products_finished end
        local from_scrap, from_vat = C.made["holmium-ore"] or 0, ore(C.vat)
        say(string.format("%d scrap: %d holmium ore and %d concrete. The vat: %d ore on top (%.0f%%) with %d bioflux, %d concrete left over", scrap, from_scrap,
          C.made.concrete, from_vat, 100 * from_vat / (scrap / 100), C.used, C.waits))
        expect(scrap > 22500 and scrap < 27600, "scrap", scrap)
        expect(from_vat >= C.made.concrete / 30 - 4 and from_vat <= C.made.concrete / 30, "the vat gave", from_vat)
        expect(C.waits < 240, "concrete piles up:", C.waits)
        return 1
      end,
    },
  }
end
