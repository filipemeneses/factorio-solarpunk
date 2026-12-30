-- Gardening opens planter boxes for red science. They drink, wait when dry and turn the ground in reach into garden.

return function(say, expect, lab_surface)
  local P = {}
  local BOX, TANK, GRASS = "solarpunk-planter-box", "solarpunk-planter-box-water", "solarpunk-garden-grass"
  local TECH = "solarpunk-gardening"
  local SECOND = 60

  local function lay(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    P.surface.set_tiles(tiles, false, false, false, true)
  end
  local function place(name, x, y, more)
    local new = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do new[k] = v end
    return assert(P.surface.create_entity(new), name)
  end
  local function water(x, y) return place("solarpunk-rainwater-collector", x, y) end
  local function pipes(x, y) -- full ones, on every side of a box
    for _, at in pairs{{-0.5, -1.5}, {1.5, -0.5}, {-0.5, 1.5}, {-1.5, -0.5}, {0.5, -1.5}, {1.5, 0.5}, {0.5, 1.5}, {-1.5, 0.5}} do
      place("infinity-pipe", x + at[1], y + at[2]).set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"}
    end
  end
  local function status(label, box, want)
    local got = box.custom_status and box.custom_status.label[1]
    expect(got == "solarpunk.planter-" .. want, label, "status", got, "want", want)
  end
  local GARDEN = {GRASS, "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet"} -- it blooms
  local function grass(x, y, r)
    return P.surface.count_tiles_filtered{area = {{x - r, y - r}, {x + r, y + r}}, name = GARDEN}
  end
  local function look(box) return (box.graphics_variation - 1) % 3 + 1 end
  local function tile(x, y) return P.surface.get_tile(x, y).name end

  local steps =
  {
    function()
      P.surface = lab_surface("planter-garden")
      local s = P.surface
      s.request_to_generate_chunks({0, 0}, 4)
      s.force_generate_chunk_requests()
      lay("dirt-1", -96, -96, 96, 96)
      local p = game.map_settings.pollution
      p.enabled, p.diffusion_ratio, p.ageing = true, 0, 0

      local force = game.forces.player
      local SAPLING = "solarpunk-sapling" .. (script.active_mods["space-age"] and "-from-wood" or "")
      local opens, COLLECTOR = {BOX, "solarpunk-sprinkler", GRASS, SAPLING}, "solarpunk-rainwater-collector"
      for _, name in pairs(opens) do expect(not force.recipes[name].enabled, name, "waits for Gardening") end
      for name, before in pairs{[TECH] = "automation-science-pack", [COLLECTOR] = TECH} do -- one after the other, at the same price
        local technology = prototypes.technology[name]
        local packs = technology.research_unit_ingredients
        expect(table_size(technology.prerequisites) == 1 and technology.prerequisites[before], name, "comes right after", before)
        expect(not technology.research_trigger and technology.research_unit_count == 10 and #packs == 1 and packs[1].name == "automation-science-pack"
          and packs[1].amount == 1, name, "costs ten red packs")
      end
      force.technologies[TECH].researched = true
      for _, name in pairs(opens) do expect(force.recipes[name].enabled, name, "comes with Gardening") end
      for _, name in pairs{COLLECTOR, "solarpunk-seed-bomb"} do expect(not force.recipes[name].enabled, name, "has a technology of its own") end
      -- Its first water: whoever has red science can build a pump and pipes for the sprinkler.
      local known = {}
      local function learn(technology) for name, first in pairs(technology.prerequisites) do known[name] = true learn(first) end end
      learn(prototypes.technology[TECH])
      for _, name in pairs{"offshore-pump", "pipe"} do
        local open = prototypes.recipe[name].enabled
        for first in pairs(known) do for _, effect in pairs(prototypes.technology[first].effects) do open = open or effect.recipe == name end end
        expect(open, name, "is there before Gardening")
      end

      -- What a garden meets on its way.
      lay("concrete", 3, -2, 5, 2)
      lay("water", -5, -1, -3, 1)
      lay("landfill", -2, 3, 0, 5)
      place("iron-ore", 1.5, -3.5, {amount = 100})
      P.belt = place("transport-belt", 1.5, 3.5)
      P.a = place(BOX, 0, 0)
      place("solarpunk-rainwater-collector", 0, -2)
      -- Water passes from box to box.
      P.b1, P.b2, P.b3 = place(BOX, 40, 0), place(BOX, 42, 0), place(BOX, 44, 0)
      place("solarpunk-rainwater-collector", 38, 0)
      P.dry = place(BOX, 0, 40)
      P.dirty = place(BOX, 48, 48)
      water(46, 48)
      P.piped = place(BOX, -40, 40)
      pipes(-40, 40)
      s.pollute({48, 48}, 5000)
      expect(s.count_entities_filtered{name = TANK} == 7, "a tank each")
      -- Bees want flowers on the ground, not in boxes.
      if s.get_property("pressure") == 1000 then P.hive = place("solarpunk-beehive", 42, 4) end
      return 100 * SECOND
    end,
    function()
      status("watered", P.a, "settling")
      status("dry", P.dry, "needs-water")
      status("among full pipes", P.piped, "needs-water")
      status("dirty", P.dirty, "dirty-air")
      expect(grass(0, 0, 10) == 0, "no garden yet")
      for i, box in pairs{P.b1, P.b2, P.b3} do status("in a row " .. i, box, "settling") end
      expect(look(P.dry) > 1, "a thirsty box wilts")
      return 70 * SECOND
    end,
    function()
      status("watered", P.a, "growing")
      local grown = grass(0, 0, 10)
      expect(grown > 3 and grown < 15, "a young garden", grown)
      if P.hive then
        expect(P.hive.custom_status.label[1] == "solarpunk.beehive-empty", "boxes are no flowers to bees", P.hive.custom_status.label[1])
      end
      return 230 * SECOND
    end,
    function()
      local force = game.forces.player
      for _, name in pairs{"solarpunk-beehive", "solarpunk-daisugi-grove"} do
        expect(not force.technologies[name].researched and force.technologies[name].saved_progress == 0, name, "takes science, not tiles")
      end
      return 500 * SECOND
    end,
    function()
      status("grown", P.a, "complete")
      local reach = 0
      for x = -6, 5 do for y = -6, 5 do
        if (x + 0.5) ^ 2 + (y + 0.5) ^ 2 <= 36 then reach = reach + 1 end
      end end
      local grown = grass(0, 0, 10)
      say("a full garden has", reach, "tiles;", grown, "beside floors, water and ore")
      expect(grown == reach - 8 - 4 - 1, "all but concrete, water and ore", grown, reach)
      expect(tile(3, 0) == "concrete" and tile(-4, 0) == "water" and tile(1, -4) == "dirt-1", "those stay")
      expect(tile(-1, 3) ~= "landfill", "landfill grows over")
      expect(P.belt.valid and tile(1, 3) ~= "dirt-1", "grass under a belt")
      expect(tile(0, 8) == "dirt-1", "nothing out of reach")
      expect(P.surface.get_tile(0, 4).hidden_tile == "dirt-1", "the ground is under it")
      expect(P.dry.valid and look(P.dry) == 3 and grass(0, 40, 10) == 0, "a dry box waits")
      expect(P.dirty.valid and look(P.dirty) == 3 and grass(48, 48, 7) == 0, "and so does one in dirty air")
      -- A second chance for the dry one, and bare ground for the first.
      water(-2, 40)
      P.surface.set_tiles({{name = "dirt-1", position = {0, 4}}}, false)
      P.a.surface.pollute({48, 48}, -5000)
      -- One in air twice as dirty as clean air, and one in clean air beside it to compare.
      P.slow, P.quick = place(BOX, -48, -48), place(BOX, -80, -48)
      water(-50, -48)
      water(-82, -48)
      P.a.surface.set_pollution({-48, -48}, 120)
      return 60 * SECOND
    end,
    function()
      status("reviving", P.dry, "recovering")
      return 260 * SECOND
    end,
    function()
      status("revived", P.dry, "growing")
      expect(look(P.dry) == 1 and grass(0, 40, 10) > 0, "it grows a garden after all")
      expect(grass(48, 48, 7) > 0, "and so does the other in clean air")
      expect(tile(0, 4) ~= "dirt-1", "a gap closes")
      status("in dirty air", P.slow, "slowed")
      local slow, quick = grass(-48, -48, 7), grass(-80, -48, 7)
      say("tiles grown in dirty air", slow, "in clean air", quick)
      expect(look(P.slow) == 1 and math.abs(slow / quick - 0.5) < 0.1, "half as fast in air twice as dirty", slow, quick)
      -- Its garden outlives a box; its tank doesn't.
      local before = P.surface.count_entities_filtered{name = TANK}
      P.garden = grass(0, 0, 10)
      P.a.destroy()
      P.before = before
      -- A cloned box has a tank of its own, whichever of the two the game copies first.
      P.surface.clone_area{source_area = {{39, -1}, {45, 1}}, destination_area = {{39, -41}, {45, -39}}, clone_tiles = false}
      return 2 * SECOND
    end,
    function()
      expect(P.surface.count_entities_filtered{name = TANK} == P.before - 1 + 3, "tanks",
        P.surface.count_entities_filtered{name = TANK}, P.before)
      expect(P.surface.count_entities_filtered{name = TANK, position = {42, -40}} == 1, "one tank a clone")
      expect(grass(0, 0, 10) == P.garden, "the garden stays")
      P.dry.surface.create_entity{name = "pipe", position = {1.5, 39.5}, force = "player"}
      return 60
    end,
  }
  return {["planter-garden"] = steps}
end
