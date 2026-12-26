-- The daisugi grove: thirty poles on six trees that each keep their own height, cut in turn by the harvester arm, and
-- wait without loss. The pictures are read through the game's rendering list, so nothing of the script's own is trusted.
-- daisugi-grove runs one whole round and two cuts; -Ticks 130000.

return function(say, expect, lab_surface)
  local layout = require("__solarpunk__/prototypes/base/daisugi-layout")
  local G = {}
  local NAME, CUT, POLES, WOOD = "solarpunk-daisugi-grove", 60 * 60, #layout.poles, require("numbers").cut
  local STACK = require("numbers").stack

  local function place(name, x, y, more)
    local new = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do new[k] = v end
    return assert(G.surface.create_entity(new), name)
  end
  local function water(x, y)
    place("infinity-pipe", x, y).set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"}
  end
  local function power(x, y)
    place("electric-energy-interface", x, y)
    place("medium-electric-pole", x + 1.5, y - 1.5)
  end

  -- What is drawn for a grove: the poles' pictures in cutting order, the arm, and how many pictures there are in all.
  local function drawn(machine)
    local poles, arm, count = {}, nil, 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      local target = object.type == "animation" and object.target
      if target and target.entity == machine then
        count = count + 1
        if object.animation:find(NAME .. "-pole-", 1, true) then
          for i, at in pairs(layout.poles) do
            local offset = target.offset
            if math.abs((offset.x or offset[1]) - at[1]) < 0.002 and math.abs((offset.y or offset[2]) - at[2]) < 0.002 then
              expect(not poles[i] and object.animation == NAME .. "-pole-" .. at[3], "the right pole", i, object.animation)
              poles[i] = object.animation_offset
            end
          end
        elseif not object.animation:find(NAME .. "-stool-", 1, true) then arm = object end
      end
    end
    return poles, arm, count
  end
  -- Pole i was cut last when the count of cuts was i, i + POLES and so on. From then on it grows evenly until its next cut.
  local function stages(label, machine, cuts, progress)
    local poles, arm, count = drawn(machine)
    expect(count == #layout.trees + POLES + 1 and arm, label, "pictures", count)
    for i = 1, POLES do
      local off = poles[i] and (cuts + progress - i) % POLES / POLES * layout.stages - poles[i]
      expect(off and off > -1 and off < 1.1 and poles[i] >= 0 and poles[i] <= layout.stages, label, "pole", i, "picture", poles[i], "off by", off)
    end
    say(label, "poles", table.concat(poles, " "), "arm", arm and arm.animation)
  end
  -- Between two looks the grove may only change by single small steps, but for the pole that was cut.
  local function calm(label, before, after, cut_pole, steps)
    local moved = 0
    for i = 1, POLES do
      if i ~= cut_pole and before[i] ~= after[i] then
        moved = moved + 1
        expect(after[i] - before[i] == 1, label, "pole", i, "jumps from", before[i], "to", after[i])
      end
    end
    expect(moved <= steps, label, "poles that grew", moved, "at most", steps)
  end
  local function resting(arm) return arm.animation == NAME .. "-turn" and arm.animation_speed == 0 and arm.animation_offset == 0 end
  local function wood(machine) return machine.get_output_inventory().get_item_count("wood") end

  local cut = 0
  local steps =
  {
    function()
      G.surface = lab_surface("daisugi")
      expect(not game.forces.player.recipes[NAME].enabled, "its recipe waits for the gardens")
      for _, key in pairs{"cut", "strip", "turn-1", "turn-6"} do expect(helpers.is_valid_sound_path(NAME .. "-" .. key), "sound", key) end
      local rules = prototypes.entity[NAME].surface_conditions
      expect((rules ~= nil and rules[1].min == 400) == (script.active_mods["space-age"] ~= nil), "neither on Aquilo nor in space")
      G.good, G.dry, G.dark, G.full = place(NAME, 0.5, 0.5), place(NAME, 20.5, 0.5), place(NAME, 0.5, 20.5), place(NAME, 20.5, 20.5)
      water(0.5, 4.5) water(0.5, 24.5) water(20.5, 24.5)
      power(5, 1) power(25, 1) power(25, 21)
      stages("built", G.good, 0, 0)
      return 5 * 60
    end,
    function()
      expect(G.good.status == defines.entity_status.working, "the good one works", G.good.status)
      expect(G.dry.status ~= defines.entity_status.working, "the dry one waits", G.dry.status)
      expect(G.dark.status == defines.entity_status.no_power, "the dark one has no power", G.dark.status)
      G.start = game.tick - math.floor(G.good.crafting_progress * CUT + 0.5)
      return G.start + CUT / 2 - game.tick
    end,
    function()
      stages("half way", G.good, 0, G.good.crafting_progress)
      return G.start + CUT - 60 - game.tick
    end,
    -- A whole round of poles, and two more. For each: just before, as the arm turns, with the pole in the claw, after.
    function()
      local trees, arm = drawn(G.good)
      expect(G.good.products_finished == cut, "cuts", G.good.products_finished, "want", cut)
      expect(resting(arm), "the arm rests before a cut")
      G.tree, G.pole = math.floor(cut % POLES / layout.on_tree) + 1, cut % POLES + 1
      G.standing, G.last = trees[G.pole], trees
      expect(G.standing >= layout.stages - 1, "pole", G.pole, "is full grown", G.standing)
      G.wood = wood(G.good)
      return 60 + 61
    end,
    function()
      local trees, arm = drawn(G.good)
      expect(arm.animation == NAME .. "-turn" or arm.animation == NAME .. "-reach-" .. G.tree, "the arm goes to pole", G.pole, arm.animation)
      expect(arm.animation_speed > 0, "the arm moves", cut + 1)
      -- It may have taken its last step of growth in the second before the cut.
      expect(trees[G.pole] >= G.standing and trees[G.pole] <= layout.stages, "the pole stands until it is sawn", trees[G.pole], G.standing)
      calm("two seconds of cut " .. cut + 1, G.last, trees, G.pole, 4)
      G.last = trees
      return 10, false
    end,
    function()
      local trees, arm = drawn(G.good)
      if not arm.animation:find("loaded") then
        if arm.animation == NAME .. "-reach-" .. G.tree then
          -- The picture on screen: it must be one of this very pole's.
          local first, at = (G.pole - 1) % layout.on_tree * layout.reach, (arm.animation_offset + game.tick * arm.animation_speed) % (layout.on_tree * layout.reach)
          expect(at >= first - 0.01 and at < first + layout.reach, "pictures of pole", G.pole, at, first)
          expect((trees[G.pole] <= 1) == (at >= first + layout.sawn - 0.01), "the pole goes as it is sawn", G.pole, at)
          G.saw = true
        end
        calm("cut " .. cut + 1, G.last, trees, G.pole, 2)
        G.last = trees
        G.looks = (G.looks or 0) + 1
        if G.looks < 40 then return 10, true end
      end
      expect(G.saw, "it fetched pole", G.pole)
      expect(arm.animation == NAME .. "-turn-loaded", "it carries it back", arm.animation)
      expect(trees[G.pole] <= 1, "the pole is gone from the tree", trees[G.pole])
      G.saw, G.looks = nil, nil
      return 160 + 360 + 30
    end,
    function()
      cut = cut + 1
      expect(wood(G.good) == G.wood + WOOD and G.good.products_finished == cut, "the wood of a cut", G.wood, wood(G.good))
      stages("cut " .. cut, G.good, cut, G.good.crafting_progress)
      local _, arm = drawn(G.good)
      expect(resting(arm), "the arm rests again", arm.animation)
      G.good.get_output_inventory().clear()
      return G.start + (cut + 1) * CUT - 60 - game.tick, false
    end,
  }
  local each = {steps[4], steps[5], steps[6], steps[7]}
  for _ = 2, POLES + 2 do for _, step in ipairs(each) do steps[#steps + 1] = step end end
  steps[#steps + 1] = function()
    stages("dry", G.dry, 0, 0)
    stages("dark", G.dark, 0, 0)
    -- The full one was never emptied. It stops when its wood is in the way, and goes on when it is taken.
    say("never emptied: wood", wood(G.full), "cuts", G.full.products_finished, "status", G.full.status)
    expect(wood(G.full) == WOOD * G.full.products_finished, "it kept all its wood")
    -- One short of a stack: there is no room for a whole pole.
    G.full.get_output_inventory().clear()
    G.full.get_output_inventory().insert{name = "wood", count = STACK - 1}
    G.stuck = G.full.products_finished
    return CUT + 600
  end
  steps[#steps + 1] = function()
    expect(G.full.status == defines.entity_status.full_output, "no room for wood", G.full.status)
    G.held = {drawn(G.full)}
    return 600
  end
  steps[#steps + 1] = function()
    local trees = drawn(G.full)
    for i = 1, POLES do expect(trees[i] == G.held[1][i], "trees wait", i, trees[i], G.held[1][i]) end
    expect(G.full.products_finished <= G.stuck + 1, "no more cuts", G.full.products_finished, G.stuck)
    say("one short of a stack: wood", wood(G.full), "cuts since", G.full.products_finished - G.stuck)
    expect(wood(G.full) == STACK - 1 + WOOD * (G.full.products_finished - G.stuck), "no wood is lost", wood(G.full))
    G.at = G.full.products_finished
    G.full.get_output_inventory().clear()
    return 900 -- the arm fetches the pole that waited
  end
  steps[#steps + 1] = function()
    stages("room again", G.full, G.full.products_finished, G.full.crafting_progress)
    -- Another mod clears every drawing; a grove is mined; one is cloned.
    rendering.clear("solarpunk")
    G.dry.destroy()
    G.copy = G.good.clone{position = {40.5, 0.5}}
    return 120
  end
  steps[#steps + 1] = function()
    stages("drawn again", G.good, G.good.products_finished, G.good.crafting_progress)
    stages("copy", G.copy, G.copy.products_finished, G.copy.crafting_progress)
    return 1
  end
  return {["daisugi-grove"] = steps}
end
