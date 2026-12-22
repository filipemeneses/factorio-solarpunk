-- The daisugi grove: six trees that each keep their own height, cut in turn by the crane, and wait without loss.
-- The pictures are read through the game's rendering list, so nothing of the script's own is trusted.
-- daisugi-grove runs one whole round and two cuts; -Ticks 160000.

return function(say, expect, lab_surface)
  local layout = require("__solarpunk__/prototypes/base/daisugi-layout")
  local G = {}
  local NAME, CUT, TOP = "solarpunk-daisugi-grove", 300 * 60, layout.stages - 1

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

  -- What is drawn for a grove: the six trees' stages in cutting order, and the crane.
  local function drawn(machine)
    local trees, crane, count = {}, nil, 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      local target = object.type == "animation" and object.target
      if target and target.entity == machine then
        count = count + 1
        if object.animation == NAME .. "-crane" then crane = object
        else
          for i, at in pairs(layout.trees) do
            local offset = target.offset
            if math.abs((offset.x or offset[1]) - at[1]) < 0.01 and math.abs((offset.y or offset[2]) - at[2]) < 0.01 then trees[i] = object.animation_offset end
          end
        end
      end
    end
    return trees, crane, count
  end
  local function stages(label, machine, cuts, progress)
    local trees, crane, count = drawn(machine)
    expect(count == 7 and crane, label, "seven pictures", count)
    for i = 1, 6 do
      local want = ((cuts - i) % 6 + progress) / 6 * TOP
      expect(trees[i] and math.abs(trees[i] - want) <= 0.6, label, "tree", i, "stage", trees[i], "want", want)
    end
    say(label, "stages", table.concat(trees, " "), "crane", crane and crane.animation_offset, "speed", crane and crane.animation_speed)
  end
  local function wood(machine) return machine.get_output_inventory().get_item_count("wood") end

  local cut = 0
  local steps =
  {
    function()
      G.surface = lab_surface("daisugi")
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
    -- eight cuts: a whole round, and the first two trees again. Three looks at each: just before, mid swing, after.
    function()
      G.before = {drawn(G.good)}
      expect(G.good.products_finished == cut, "cuts", G.good.products_finished, "want", cut)
      expect(G.before[2].animation_speed == 0, "the crane is parked before a cut")
      expect(G.before[1][cut % 6 + 1] == TOP, "the next tree is full grown", G.before[1][cut % 6 + 1])
      G.wood = wood(G.good)
      return 60 + 70
    end,
    function()
      local trees, crane = drawn(G.good)
      expect(crane.animation_speed > 0, "the crane swings", cut + 1)
      expect(trees[cut % 6 + 1] == TOP, "the tree stands until the saw is there", trees[cut % 6 + 1])
      return 360
    end,
    function()
      cut = cut + 1
      expect(wood(G.good) == G.wood + 5 and G.good.products_finished == cut, "five wood", G.wood, wood(G.good))
      stages("cut " .. cut, G.good, cut, G.good.crafting_progress)
      local _, crane = drawn(G.good)
      expect(crane.animation_speed == 0, "the crane rests")
      G.good.get_output_inventory().clear()
      return G.start + (cut + 1) * CUT - 60 - game.tick, false
    end,
  }
  local before, during, after = steps[4], steps[5], steps[6]
  for _ = 2, 8 do steps[#steps + 1] = before steps[#steps + 1] = during steps[#steps + 1] = after end
  steps[#steps + 1] = function()
    stages("dry", G.dry, 0, 0)
    stages("dark", G.dark, 0, 0)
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
    return 600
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
