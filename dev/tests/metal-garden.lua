-- The metal garden: when it opens, its pace in every quality, its water and power, no modules, and that one of them feeds one solar kiln
-- by day and night.
return function(say, expect, lab_surface)
  local NAME, KILN, DAY = "solarpunk-metal-garden", "solarpunk-solar-kiln", 25000
  local s, C, force

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = force, raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end

  local function garden(x, y, more)
    local at = put(NAME, x, y, more)
    put("infinity-pipe", x - 2, y - 3).set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"}
    return at
  end

  -- A kiln that an inserter fills from what stands above it, and one that empties it into a chest.
  local function kiln(x, y)
    put("inserter", x + 0.5, y - 1.5)
    local at = put(KILN, x, y)
    if at.type == "assembling-machine" then at.set_recipe("iron-plate") end -- with Krastorio 2
    put("inserter", x + 0.5, y + 1.5)
    return at, put("steel-chest", x + 0.5, y + 2.5)
  end

  local function kind() return prototypes.entity[NAME] end
  local function plates(one) return one.chest.get_item_count("iron-plate") end

  return {["metal-garden"] = {
    function()
      s, C, force = lab_surface("metal-garden"), {}, game.create_force("metal-garden")
      local machine = kind()
      local receives = machine.effect_receiver
      expect((machine.module_inventory_size or 0) == 0 and not receives.uses_module_effects and not receives.uses_beacon_effects, "no modules and no beacons",
        serpent.line(receives))
      local dirt = machine.electric_energy_source_prototype.emissions_per_joule
      expect((dirt.pollution or 0) == 0 and (dirt.spores or 0) == 0, "no pollution", serpent.line(dirt))

      -- How it opens: a planter box made before Railway counts, and neither is enough alone.
      local function research(technology)
        for _, first in pairs(technology.prerequisites) do if not first.researched then research(first) end end
        technology.researched = true
      end
      expect(not force.recipes[NAME].enabled, "shut at first")
      local first = force.technologies[NAME].prerequisites
      expect(table_size(first) == 1 and first["railway"], "it waits for Railway alone", serpent.line(first))
      research(force.technologies["railway"])
      expect(force.recipes["steel-plate"].enabled, "steel, which it is made of, is known by then")
      expect(not force.recipes[NAME].enabled, "shut until a planter box is made")
      force.technologies[NAME].researched = true -- how it opens is tested in steps

      C.garden = garden(0.5, 0.5)
      put("substation", 5, 0)
      put("electric-energy-interface", 9, 0)
      -- One of each quality, side by side.
      C.ranks = {}
      if script.active_mods["quality"] then
        for i, quality in pairs{"normal", "uncommon", "rare", "epic", "legendary"} do C.ranks[quality] = garden(6 * i - 17.5, -20.5, {quality = quality}) end
        put("substation", -9, -16)
        put("substation", 9, -16)
      end
      -- And one beside a kiln, against a kiln that never lacks ore.
      C.fed, C.free = {}, {}
      C.fed.garden = garden(20.5, 0.5)
      C.fed.kiln, C.fed.chest = kiln(22, 5)
      put("infinity-chest", 32.5, 2.5).set_infinity_container_filter(1, {name = "iron-ore", count = 100, mode = "exactly"})
      C.free.kiln, C.free.chest = kiln(32, 5)
      put("substation", 27, 2)
      put("electric-energy-interface", 27, -3)
      s.freeze_daytime = false
      return 300
    end,
    function()
      C.from = C.garden.products_finished
      expect(C.from == 1 and C.garden.get_output_inventory().get_item_count("iron-ore") == 1, "one ore in the first 4 s", C.from)
      C.ranked = {}
      for quality, one in pairs(C.ranks) do C.ranked[quality] = one.products_finished end
      return 60 * 40
    end,
    function()
      local made = C.garden.products_finished - C.from
      say("ore a minute:", made / 40 * 60)
      expect(made == 10, "15 ore a minute", made)
      for quality, ore in pairs{normal = 10, uncommon = 13, rare = 16, epic = 19, legendary = 25} do -- 15, 19.5, 24, 28.5 and 37.5 a minute
        if C.ranks[quality] then
          local grown = C.ranks[quality].products_finished - C.ranked[quality]
          expect(math.abs(grown - ore) <= (quality == "normal" and 0 or 1), quality, "ore in 40 s", grown)
          local watts = kind().get_max_energy_usage(quality) * 60
          expect(math.abs(watts - 60000) < 1, quality, "still 60 kW", watts)
        end
      end
      local recipe = C.garden.get_recipe()
      expect(recipe.ingredients[1].amount / recipe.energy == 5 and C.garden.crafting_speed == 1, "5 water a second", serpent.line(recipe.ingredients))
      return 60 * 400
    end,
    function()
      local held = C.garden.get_output_inventory().get_item_count("iron-ore")
      say("holds, when nobody comes for it:", held)
      expect(held >= 32 and held < 1000 and C.garden.status == defines.entity_status.full_output, "it stops when it is full, with a night's ore for a kiln", held, C.garden.status)
      return 60 * 100
    end,
    function()
      C.before = {plates(C.fed), plates(C.free)}
      return 3 * DAY
    end,
    function()
      local fed, free = plates(C.fed) - C.before[1], plates(C.free) - C.before[2]
      say("plates in three days: a kiln fed by one garden", fed, "a kiln that never lacks ore", free, "ore left in the garden", C.fed.garden.get_output_inventory().get_item_count("iron-ore"))
      expect(free > 200 and fed >= free - 1, "one garden is enough for one solar kiln", fed, free)
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = NAME, position = {50.5, 20.5}, force = force} == allowed, "at", pressure, "hPa")
        end
      end
    end,
  }}
end
