-- The daisugi grove: thirty poles on six trees that each keep their own height, cut in turn by the harvester arm, and
-- wait without loss. The pictures are read through the game's rendering list, so nothing of the script's own is trusted.
-- daisugi-grove runs one whole round and two cuts; -Ticks 130000.

return function(say, expect, lab_surface)
  local layout = require("__solarpunk__/prototypes/base/daisugi-layout")
  local G = {}
  local NAME, CUT, POLES = "solarpunk-daisugi-grove", 60 * 60, #layout.trees * layout.poles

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

  -- What is drawn for a grove: the six trees' pictures in cutting order, and the arm.
  local function drawn(machine)
    local trees, arm, count = {}, nil, 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      local target = object.type == "animation" and object.target
      if target and target.entity == machine then
        count = count + 1
        if not object.animation:find(NAME .. "-tree-", 1, true) then arm = object
        else
          for i, at in pairs(layout.trees) do
            local offset = target.offset
            if math.abs((offset.x or offset[1]) - at[1]) < 0.01 and math.abs((offset.y or offset[2]) - at[2]) < 0.01 and object.animation == NAME .. "-tree-" .. i then trees[i] = object.animation_offset end
          end
        end
      end
    end
    return trees, arm, count
  end
  -- A tree's picture after `cuts` cuts: it starts over when its first pole is cut.
  local function want(i, cuts) return (cuts - (i - 1) * layout.poles) % POLES end
  local function stages(label, machine, cuts)
    local trees, arm, count = drawn(machine)
    expect(count == 7 and arm, label, "seven pictures", count)
    for i = 1, 6 do
      expect(trees[i] == want(i, cuts), label, "tree", i, "picture", trees[i], "want", want(i, cuts))
    end
    say(label, "trees", table.concat(trees, " "), "arm", arm and arm.animation)
  end
  local function resting(arm) return arm.animation == NAME .. "-turn" and arm.animation_speed == 0 and arm.animation_offset == 0 end
  local function wood(machine) return machine.get_output_inventory().get_item_count("wood") end

  local cut = 0
  local steps =
  {
    function()
      G.surface = lab_surface("daisugi")
      G.good, G.dry, G.dark, G.full = place(NAME, 0.5, 0.5), place(NAME, 20.5, 0.5), place(NAME, 0.5, 20.5), place(NAME, 20.5, 20.5)
      water(0.5, 4.5) water(0.5, 24.5) water(20.5, 24.5)
      power(5, 1) power(25, 1) power(25, 21)
      stages("built", G.good, 0)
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
      stages("half way", G.good, 0)
      return G.start + CUT - 60 - game.tick
    end,
    -- A whole round of poles, and two more. For each: just before, as the arm turns, with the pole in the claw, after.
    function()
      local trees, arm = drawn(G.good)
      expect(G.good.products_finished == cut, "cuts", G.good.products_finished, "want", cut)
      expect(resting(arm), "the arm rests before a cut")
      G.tree, G.pole = math.floor(cut % POLES / layout.poles) + 1, cut % POLES + 1
      G.standing = trees[G.tree]
      G.wood = wood(G.good)
      return 60 + 61
    end,
    function()
      local trees, arm = drawn(G.good)
      expect(arm.animation == NAME .. "-turn" or arm.animation == NAME .. "-unfold-" .. G.tree, "the arm goes to pole", G.pole, arm.animation)
      expect(arm.animation_speed > 0, "the arm moves", cut + 1)
      expect(trees[G.tree] == G.standing, "the pole stands until it is sawn", trees[G.tree], G.standing)
      return 10, false
    end,
    function()
      local trees, arm = drawn(G.good)
      if not arm.animation:find("loaded") then
        if arm.animation == NAME .. "-reach-" .. G.tree then
          -- The picture on screen: it must be one of this very pole's.
          local first, at = (G.pole - 1) % layout.poles * layout.reach, (arm.animation_offset + game.tick * arm.animation_speed) % (layout.poles * layout.reach)
          expect(at >= first - 0.01 and at < first + layout.reach, "pictures of pole", G.pole, at, first)
          expect((trees[G.tree] ~= G.standing) == (at >= first + layout.sawn - 0.01), "the pole goes as it is sawn", G.pole, at)
          G.saw = true
        end
        G.looks = (G.looks or 0) + 1
        if G.looks < 40 then return 10, true end
      end
      expect(G.saw, "it fetched pole", G.pole)
      expect(arm.animation == NAME .. "-turn-loaded", "it carries it back", arm.animation)
      expect(trees[G.tree] ~= G.standing, "the pole is gone from the tree", trees[G.tree])
      G.saw, G.looks = nil, nil
      return 160 + 360 + 30
    end,
    function()
      cut = cut + 1
      expect(wood(G.good) == G.wood + 1 and G.good.products_finished == cut, "one wood", G.wood, wood(G.good))
      stages("cut " .. cut, G.good, cut)
      local _, arm = drawn(G.good)
      expect(resting(arm), "the arm rests again", arm.animation)
      G.good.get_output_inventory().clear()
      return G.start + (cut + 1) * CUT - 60 - game.tick, false
    end,
  }
  local each = {steps[4], steps[5], steps[6], steps[7]}
  for _ = 2, POLES + 2 do for _, step in ipairs(each) do steps[#steps + 1] = step end end
  steps[#steps + 1] = function()
    stages("dry", G.dry, 0)
    stages("dark", G.dark, 0)
    -- The full one was never emptied. It stops when its wood is in the way, and goes on when it is taken.
    say("never emptied: wood", wood(G.full), "cuts", G.full.products_finished, "status", G.full.status)
    G.full.get_output_inventory().insert{name = "wood", count = 100}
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
    for i = 1, 6 do expect(trees[i] == G.held[1][i], "trees wait", i, trees[i], G.held[1][i]) end
    expect(G.full.products_finished <= G.stuck + 1, "no more cuts", G.full.products_finished, G.stuck)
    G.at = G.full.products_finished
    G.full.get_output_inventory().clear()
    return 900 -- the arm fetches the pole that waited
  end
  steps[#steps + 1] = function()
    stages("room again", G.full, G.full.products_finished)
    -- Another mod clears every drawing; a grove is mined; one is cloned.
    rendering.clear("solarpunk")
    G.dry.destroy()
    G.copy = G.good.clone{position = {40.5, 0.5}}
    return 120
  end
  steps[#steps + 1] = function()
    stages("drawn again", G.good, G.good.products_finished)
    stages("copy", G.copy, G.copy.products_finished)
    return 1
  end
  return {["daisugi-grove"] = steps}
end
