-- A feeding mycelium beside a journey tree: its threads go round the tree, whether it flowers or not, and what it feeds gets the tree's gift.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local shape = require("__solarpunk__/prototypes/compat/feeding-mycelium-shape")
  local TREE, GIFT, MOUND, FOOD = "solarpunk-journey-tree", "solarpunk-journey-tree-gift", shape.NAME, shape.FOOD
  local s, T

  local function put(name, x, y) return assert(s.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}, name) end
  local function chamber(x, y)
    local one = put("biochamber", x, y)
    one.set_recipe("yumako-processing")
    T.chambers[#T.chambers + 1] = one
    return one
  end
  local function of(mound) return remote.call("solarpunk-mycelium", "of", mound) end
  local function gain(machine) return machine.effects and machine.effects.productivity or 0 end
  local function work()
    for _, one in pairs(T.chambers) do
      one.get_inventory(defines.inventory.crafter_input).insert{name = "yumako", count = 40}
      one.get_output_inventory().clear()
    end
  end
  local function under(tree) -- pieces of thread that lie under it
    local n = 0
    for _, one in pairs(rendering.get_all_objects("solarpunk")) do
      local at = one.type == "sprite" and one.surface == s and one.sprite:find("solarpunk-mycelium-", 1, true) and one.target.position
      if at and math.abs(at.x - tree.position.x) < 4.5 and math.abs(at.y - tree.position.y) < 4.5 then n = n + 1 end
    end
    return n
  end
  local function corner(x) -- a tree, a mound east of it and a biochamber north of it: the short way cuts the tree's corner
    local tree, mound = put(TREE, x + 4.5, 4.5), put(MOUND, x + 10, 2)
    local fed = chamber(x + 2.5, -2.5)
    mound.insert{name = FOOD, count = 100}
    return tree, mound, fed
  end

  return {["journey-mycelium"] = {
    function()
      s, T = lab_surface("journey-mycelium"), {chambers = {}}
      game.forces.player.recipes["yumako-processing"].enabled = true
      game.map_settings.pollution.enabled = false
      remote.call("solarpunk-gardens", "set_growth_speed", 100) -- first flowers in 18 s
      T.tree, T.mound, T.fed = corner(0) -- laid while the tree has no flowers yet
      T.free = chamber(24.5, 24.5) -- out of reach of both
      remote.call("solarpunk-mycelium", "hurry", 20)
      work()
      return 600
    end,
    function()
      work()
      expect(s.count_entities_filtered{name = GIFT} == 0, "no flowers yet")
      expect(of(T.mound).fed == 1 and T.fed.get_fuel_inventory().get_item_count(FOOD) > 0, "the mound feeds the biochamber past a young tree", serpent.line(of(T.mound)))
      expect(under(T.tree) == 0, "round the young tree and not under it", under(T.tree))
      T.before = gain(T.fed)
      return 1200
    end,
    function()
      work()
      expect(s.count_entities_filtered{name = GIFT} == 1, "it flowers")
      expect(math.abs(gain(T.fed) - T.before - 0.1) < 1e-6, "the biochamber gets the tree's 10% on top of its own", T.before, gain(T.fed))
      expect(math.abs(gain(T.free) - T.before) < 1e-6, "one out of reach gets nothing", gain(T.free))
      T.late, T.eaten = put(MOUND, 10, 7), of(T.mound).fed -- laid when it flowers
      T.south = chamber(2.5, 11.5)
      remote.call("solarpunk-mycelium", "hurry", 20)
      T.late.insert{name = FOOD, count = 100}
      return 600
    end,
    function()
      work()
      expect(of(T.mound).fed == 1 and T.eaten == 1, "the first mound goes on", serpent.line(of(T.mound)))
      expect(of(T.late).fed >= 1 and T.south.get_fuel_inventory().get_item_count(FOOD) > 0, "a mound set beside a tree in flower feeds its biochamber too", serpent.line(of(T.late)))
      expect(under(T.tree) == 0, "round the flowering tree too", under(T.tree))
      T.tree.destroy{raise_destroy = true}
      return 300
    end,
    function()
      work()
      expect(of(T.mound).fed == 1 and of(T.late).fed >= 1, "without the tree they are fed as before", serpent.line(of(T.mound)), serpent.line(of(T.late)))
      expect(math.abs(gain(T.fed) - T.before) < 1e-6, "and the gift is gone", gain(T.fed))
      remote.call("solarpunk-gardens", "set_growth_speed", 1)
    end,
  }}
end
