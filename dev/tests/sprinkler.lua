-- The sprinkler: rains over the planter boxes in reach without a pipe to any of them, and stops when dry.

return function(say, expect, lab_surface)
  local P = {}
  local BOX, SPRINKLER = "solarpunk-planter-box", "solarpunk-sprinkler"
  local SECOND = 60
  local working = defines.entity_status.working

  local function place(name, x, y, more)
    local new = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do new[k] = v end
    return assert(P.surface.create_entity(new), name)
  end
  local function water(x, y)
    local pipe = place("infinity-pipe", x, y)
    pipe.set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"}
    return pipe
  end
  local function status(label, box, want)
    local got = box.custom_status and box.custom_status.label[1]
    expect(got == "solarpunk.planter-" .. want, label, "status", got, "want", want)
  end
  local function drunk() return game.forces.player.get_fluid_production_statistics(P.surface).get_output_count("water") end

  local steps =
  {
    function()
      P.surface = lab_surface("sprinkler")
      local s = P.surface
      s.request_to_generate_chunks({0, 0}, 4)
      s.force_generate_chunk_requests()
      local tiles = {}
      for x = -96, 95 do for y = -96, 95 do tiles[#tiles + 1] = {name = "dirt-1", position = {x, y}} end end
      s.set_tiles(tiles, false, false, false, true)

      local force = game.forces.player
      expect(not force.recipes[SPRINKLER].enabled, "the sprinkler waits for Gardening")
      force.technologies["solarpunk-gardening"].researched = true
      expect(force.recipes[SPRINKLER].enabled, "and comes with it")

      -- Boxes built before the sprinkler, and one after it.
      P.near, P.edge, P.out = place(BOX, 3, 0), place(BOX, 3, -5), place(BOX, 6, 6)
      P.a = place(SPRINKLER, 0.5, 0.5)
      P.pipe = water(0.5, 1.5)
      P.late = place(BOX, -4, 0)
      -- Two that overlap; one is dry.
      P.shared = place(BOX, 40, 0)
      P.dry, P.wet = place(SPRINKLER, 36.5, 0.5), place(SPRINKLER, 44.5, 0.5)
      water(44.5, 1.5)
      -- Water runs through a sprinkler to the next one, and a collector beside one is enough.
      P.first = place(SPRINKLER, 0.5, 40.5)
      place("solarpunk-rainwater-collector", -1, 41)
      place("pipe", 1.5, 40.5)
      P.second = place(SPRINKLER, 2.5, 40.5)
      if script.feature_flags["quality"] and prototypes.quality["legendary"] then
        P.fine = place(SPRINKLER, 60.5, 60.5, {quality = "legendary"})
        expect(P.fine.crafting_speed == 1, "a better one drinks no faster", P.fine.crafting_speed)
      end
      return 30 * SECOND
    end,
    function()
      expect(P.a.status == working, "it rains")
      status("in reach", P.near, "settling")
      status("at the edge", P.edge, "settling")
      status("built later", P.late, "settling")
      status("out of reach", P.out, "needs-water")
      status("under a dry and a wet one", P.shared, "settling")
      expect(P.dry.status ~= working and P.wet.status == working, "only the wet one runs")
      expect(P.first.status == working and P.second.status == working, "a collector feeds two in a row", P.first.status, P.second.status)
      P.before = drunk()
      return 84 * SECOND -- five whole crafts
    end,
    function()
      local rate = (drunk() - P.before) / 84
      say("four sprinklers and a wilting box drink", rate, "water a second")
      expect(rate > 18.5 and rate < 21.5, "5 water a second each, and none by the boxes", rate)
      return 100 * SECOND
    end,
    function()
      status("a garden grows in the rain", P.near, "growing")
      status("and at the edge", P.edge, "growing")
      P.pipe.destroy()
      P.wet.destroy()
      -- A cloned sprinkler reaches the cloned box.
      P.surface.clone_area{source_area = {{34, -4}, {48, 4}}, destination_area = {{34, -44}, {48, -36}}, clone_tiles = false}
      P.twin = P.surface.find_entities_filtered{name = BOX, area = {{34, -44}, {48, -36}}}[1]
      water(36.5, -38.5)
      return 100 * SECOND -- it has up to five crafts left
    end,
    function()
      expect(P.a.status ~= working, "it stops when dry")
      status("no rain", P.near, "needs-water")
      status("its sprinkler gone", P.shared, "needs-water")
      expect(P.twin ~= nil, "the box was cloned")
      expect(P.twin.custom_status.label[1] ~= "solarpunk.planter-needs-water", "the clone is rained on")
      P.a.destroy()
      water(0.5, 1.5)
      return 10 * SECOND
    end,
    function()
      status("sprinkler removed", P.near, "needs-water")
      P.a = place(SPRINKLER, 0.5, 0.5)
      return 20 * SECOND
    end,
    function()
      expect(P.near.custom_status.label[1] ~= "solarpunk.planter-needs-water", "a new sprinkler takes over", P.near.custom_status.label[1])
    end,
  }
  return {sprinkler = steps}
end
