-- The uranium garden: its pace, its water and power, no modules, and that its first ore opens Uranium processing, without a mine.
return function(say, expect, lab_surface)
  local NAME, GROWN = "solarpunk-uranium-garden", "solarpunk-grown-uranium"
  local s, C, force

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = force, raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end

  return {["uranium-garden"] = {
    function()
      s, C, force = lab_surface("uranium-garden"), {}, game.create_force("uranium-garden")
      local garden = prototypes.entity[NAME]
      local receives = garden.effect_receiver
      expect((garden.module_inventory_size or 0) == 0 and not receives.uses_module_effects and not receives.uses_beacon_effects, "no modules and no beacons",
        serpent.line(receives))
      local dirt = garden.electric_energy_source_prototype.emissions_per_joule
      expect((dirt.pollution or 0) == 0 and (dirt.spores or 0) == 0, "no pollution", serpent.line(dirt))

      -- How it opens: a planter box made before Uranium mining counts.
      expect(not force.recipes[NAME].enabled, "shut at first")
      force.get_item_production_statistics(s).on_flow("solarpunk-planter-box", 1)
      for _, name in pairs({"uranium-mining"}) do
        local function research(technology)
          for _, first in pairs(technology.prerequisites) do if not first.researched then research(first) end end
          technology.researched = true
        end
        research(force.technologies[name])
      end
      expect(not force.technologies["uranium-processing"].researched, "Uranium processing still waits")
      force.technologies[NAME].researched = true -- how it opens is tested in steps

      C.garden = put(NAME, 0.5, 0.5)
      put("substation", 5, 0)
      C.source = put("electric-energy-interface", 9, 0)
      C.pipe = put("infinity-pipe", -1.5, -2.5)
      C.pipe.set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"}
      return 60 * 41
    end,
    function()
      expect(C.garden.products_finished == 1, "one harvest in 40 s", C.garden.products_finished)
      expect(C.garden.get_output_inventory().get_item_count("uranium-ore") == 5, "of five ore")
      expect(force.technologies[GROWN].researched and force.technologies["uranium-processing"].researched, "the first ore opens Uranium processing")
      expect(force.recipes["centrifuge"].enabled, "and the centrifuge")
      expect(not game.forces.player.technologies["uranium-processing"].researched, "for its own force only")
      C.from = force.get_item_production_statistics(s).get_input_count("uranium-ore")
      C.water = force.get_fluid_production_statistics(s).get_output_count("water")
      return 60 * 200
    end,
    function()
      local made = force.get_item_production_statistics(s).get_input_count("uranium-ore") - C.from
      local drunk = force.get_fluid_production_statistics(s).get_output_count("water") - C.water
      say("ore a minute:", made / 200 * 60, "water a second:", drunk / 200, "held:", C.garden.get_output_inventory().get_item_count("uranium-ore"))
      expect(made == 25 and drunk == 1000, "7.5 ore a minute and 5 water a second", made, drunk)
      return 60 * 1500
    end,
    function()
      local held = C.garden.get_output_inventory().get_item_count("uranium-ore")
      say("holds, when nobody comes for it:", held)
      expect(held < 1000 and C.garden.status == defines.entity_status.full_output, "it stops when it is full", held, C.garden.status)
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = NAME, position = {20.5, 20.5}, force = force} == allowed, "at", pressure, "hPa")
        end
      end
    end,
  }}
end
