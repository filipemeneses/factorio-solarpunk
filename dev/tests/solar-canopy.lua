-- The solar canopy: three solar panels' power on one post, a pole anywhere under the roof, no two roofs over each other, everything else
-- fits under it, and it swaps with the timber canopy. Its hidden parts come and go with it.
return function(say, expect, lab_surface)
  local N = require("numbers")
  local NAME, TIMBER = "solarpunk-solar-canopy", "solarpunk-timber-canopy"
  local PARTS = {[NAME .. "-power"] = 1, [NAME .. "-edge-lying"] = 2, [NAME .. "-edge-standing"] = 2} -- of each canopy
  local east = defines.direction.east
  local s, C

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, direction = east, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end
  local function fits(name, x, y)
    return s.can_place_entity{name = name, position = {x, y}, direction = east, force = "player", build_check_type = defines.build_check_type.manual}
  end
  local function parts(count, what)
    for name, each in pairs(PARTS) do
      local found = s.count_entities_filtered{name = name}
      expect(found == count * each, what, name, found, "want", count * each)
    end
  end
  local function in_hand(player, name, at)
    if not player.character then player.create_character() end
    player.teleport({at[1] + 1.5, at[2] + 4}, s)
    player.cursor_stack.set_stack{name = name, count = 1}
    local can = player.can_build_from_cursor{position = at}
    if can then player.build_from_cursor{position = at} end
    player.clear_cursor()
    return can
  end

  return {["solar-canopy"] = {
    function()
      s, C = lab_surface("solar-canopy"), {}
      put(NAME, 0.5, 0.5)
      parts(1, "one canopy")

      -- Roofs meet edge to edge and never lie over each other.
      for dx = -7, 7 do
        for dy = -7, 7 do
          if dx ~= 0 or dy ~= 0 then
            local free = math.abs(dx) >= 6 or math.abs(dy) >= 6
            expect(fits(NAME, 0.5 + dx, 0.5 + dy) == free, "a second roof", dx, dy, "tiles away")
            expect(fits(TIMBER, 0.5 + dx, 0.5 + dy) == free, "a timber canopy", dx, dy, "tiles away")
          end
        end
      end

      -- All else fits under it but on the post.
      expect(not fits("steel-chest", 0.5, 0.5), "a chest on the post")
      expect(fits("steel-chest", 1.5, 0.5) and fits("steel-chest", 0.5, 1.5), "a chest beside the post")
      expect(fits("assembling-machine-1", 2.5, 2.5) and fits("substation", 2, 2) and fits("transport-belt", 1.5, 1.5), "machines, poles and belts")
      expect(fits("solarpunk-planter-box", 2, 2), "a planter box")
      for x = -5, 5, 2 do expect(fits("straight-rail", x, 3), "a rail", x) end
      expect(fits("solar-panel", 2.5, -1.5), "a solar panel")

      -- One small pole under the far corner of the roof.
      put("small-electric-pole", 5.5, 5.5)
      C.sink = put("solarpunk-tests-sink", 7.5, 5.5)
      return 60
    end,
    function() C.sink.energy, C.tick = 0, game.tick; return 120 end,
    function()
      local kw = C.sink.energy / (game.tick - C.tick) * 60 / 1000
      say("a canopy at noon:", kw, "kW")
      expect(math.abs(kw - 3 * N.panel / 1000) < 1, "as much as three panels", kw)
      s.daytime = 0.5
      return 10
    end,
    function() C.sink.energy = 0; return 30 end,
    function()
      expect(C.sink.energy == 0, "none at midnight", C.sink.energy)
      s.daytime = 0

      -- Built twice, cloned, moved, mined, destroyed.
      local canopy = s.find_entity(NAME, {0.5, 0.5})
      script.raise_script_built{entity = canopy}
      parts(1, "told of twice")
      s.clone_area{source_area = {{-6, -6}, {6, 6}}, destination_area = {{-6, 14}, {6, 26}}, clone_tiles = false, clone_decoratives = false}
      parts(2, "cloned")
      local clone = s.find_entity(NAME, {0.5, 20.5})
      clone.teleport({-20.5, 20.5})
      script.raise_event(defines.events.script_raised_teleported, {entity = clone, old_position = {0.5, 20.5}, old_surface_index = s.index})
      expect(s.find_entity(NAME .. "-power", {-20.5, 20.5}), "the panel moved along")
      expect(fits(NAME, 0.5, 20.5) and not fits(NAME, -20.5, 25.5), "and the frames too")
      clone.die()
      canopy.destroy()
      return 5
    end,
    function()
      parts(0, "gone")
      expect(s.count_entities_filtered{name = NAME .. "-remnants"} == 1, "a wreck is left")

      -- A player puts one over a timber canopy, and the other way round.
      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      for i = 0, 2 do put(TIMBER, -30.5 + i * 6, -20.5) end
      expect(in_hand(player, NAME, {-24.5, -20.5}), "it can be put over a timber canopy")
      expect(s.find_entity(NAME, {-24.5, -20.5}) and not s.find_entity(TIMBER, {-24.5, -20.5}), "and takes its place")
      expect(player.get_item_count(TIMBER) == 1, "which comes back", player.get_item_count(TIMBER))
      parts(1, "in a timber canopy's place")
      expect(not in_hand(player, NAME, {-21.5, -20.5}), "but not half over one")
      return 5
    end,
    function()
      local player = game.players[1]
      expect(in_hand(player, NAME, {-30.5, -20.5}), "a second one beside it")
      parts(2, "two side by side")
      expect(in_hand(player, TIMBER, {-24.5, -20.5}), "and back again")
      return 5
    end,
    function()
      parts(1, "back to timber")
      expect(s.count_entities_filtered{name = TIMBER} == 2, "two timber canopies", s.count_entities_filtered{name = TIMBER})

      -- Robots: the upgrade planner knows the two for one kind, and a blueprint holds the canopy and nothing hidden.
      put("electric-energy-interface", 10, -12)
      put("substation", 6, -12)
      put("roboport", 2, -12).insert{name = "construction-robot", count = 10}
      C.chest = put("storage-chest", 6.5, -15.5)
      C.chest.insert{name = NAME, count = 10}
      put(TIMBER, 0.5, -20.5)
      put(TIMBER, 6.5, -20.5)
      expect(s.find_entity(TIMBER, {0.5, -20.5}).order_upgrade{target = {name = NAME}, force = "player"}, "it can be marked for an upgrade")
      expect(s.find_entity(TIMBER, {6.5, -20.5}).order_upgrade{target = {name = NAME}, force = "player"}, "and the one beside it")
      local plan = game.create_inventory(1)
      plan.insert("blueprint")
      plan[1].create_blueprint{surface = s, force = "player", area = {{-33, -23}, {-28, -18}}}
      local held = plan[1].get_blueprint_entities()
      expect(held and #held == 1 and held[1].name == NAME, "a blueprint of one canopy holds", held and #held)
      -- A blueprint pasted askew: two ghosts whose roofs would lie over each other.
      plan[1].build_blueprint{surface = s, force = "player", position = {6.5, -2.5}}
      plan[1].build_blueprint{surface = s, force = "player", position = {9.5, -2.5}}
      plan.destroy()
      C.ghosts = s.count_entities_filtered{ghost_name = NAME}
      say("ghosts askew:", C.ghosts)
      return 900
    end,
    function()
      expect(s.find_entity(NAME, {0.5, -20.5}) and s.find_entity(NAME, {6.5, -20.5}), "robots swap both")
      parts(s.count_entities_filtered{name = NAME}, "after the robots")
      local built = s.count_entities_filtered{name = NAME, area = {{4, -5}, {12, 0}}}
      expect(built == 1, "only one of the two askew is built", built)
      say("ghosts left:", s.count_entities_filtered{ghost_name = NAME}, "canopies in the chest:", C.chest.get_item_count(NAME))

      if script.active_mods["quality"] then
        local old = s.find_entity(NAME, {0.5, -20.5})
        C.chest.insert{name = NAME, count = 1, quality = "legendary"}
        expect(old.order_upgrade{target = {name = NAME, quality = "legendary"}, force = "player"}, "a better one can take its place")
      end
      return 600
    end,
    function()
      if script.active_mods["quality"] then
        local panel = s.find_entity({name = NAME .. "-power", quality = "legendary"}, {0.5, -20.5})
        expect(panel, "a legendary panel came with it")
        expect(panel and math.abs(panel.prototype.get_max_energy_production(panel.quality) * 60 / (7.5 * N.panel) - 1) < 0.01, "it makes 2.5 times as much")
        parts(s.count_entities_filtered{name = NAME}, "after the upgrade")
      end
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true, [4000] = true}) do
          s.set_property("pressure", pressure)
          expect(fits(NAME, -20.5, 20.5) == allowed, "at", pressure, "hPa")
        end
      end
    end,
  }}
end
