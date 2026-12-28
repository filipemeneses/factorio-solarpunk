-- The journey tree: how it takes root and flowers, what it gives and to whom, how it rests in dirty air without taking anything
-- from its neighbours, and what is left of it when it is copied, moved, upgraded or destroyed.

local look = require("__solarpunk__/scripts/journey-look")
local TREE, GIFT, BLOSSOM = "solarpunk-journey-tree", "solarpunk-journey-tree-gift", "solarpunk-journey-blossom"
local SPACE_AGE, QUALITY = script.active_mods["space-age"], script.active_mods["quality"] ~= nil

return function(say, expect, lab_surface)
  local T = {}
  local s

  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(extra or {}) do spec[key] = value end
    return s.create_entity(spec) or error("can't build " .. name)
  end
  local function speed(value) remote.call("solarpunk-gardens", "set_growth_speed", value) end
  local function near(a, b) return math.abs(a - b) < 1e-6 end
  local function gain(machine)
    local effects = machine.effects
    return effects and effects.productivity or 0
  end
  local function gifts(at) return s.count_entities_filtered{name = GIFT, position = at, radius = 1} end
  local function status(tree) return tree.custom_status and tree.custom_status.label[1] end
  local function gears(x, y)
    local machine = put("assembling-machine-3", x, y, {recipe = "iron-gear-wheel"})
    return machine
  end
  local function blooms(tree, what)
    expect(status(tree) == "solarpunk.journey-tree-blooming" and gifts(tree.position) == 1, what, "blooms", status(tree), gifts(tree.position))
    expect(tree.graphics_variation % 2 == 0, what, "has open flowers", tree.graphics_variation)
  end
  local function rests(tree, what)
    expect(status(tree) == "solarpunk.journey-tree-resting" and gifts(tree.position) == 0, what, "rests", status(tree), gifts(tree.position))
    expect(tree.graphics_variation % 2 == 1 and tree.graphics_variation > 1, what, "has closed flowers", tree.graphics_variation)
  end
  local function player()
    local p = game.players[1]
    if p.controller_type == defines.controllers.cutscene then p.exit_cutscene() end -- the landing
    p.teleport({-60, 20}, s)
    if not p.character then p.create_character() end
    return p
  end
  local function grown_of(stack) return stack and stack.valid_for_read and stack.name == TREE and stack.get_tag("solarpunk_grown") or nil end

  -- Robots take their time, but not for ever.
  local tries = 0
  local function waits(what, for_it)
    tries = tries + 1
    if for_it and tries < 60 then return true end
    expect(not for_it, "robots never", what)
    tries = 0
  end

  local A, B, DIRTY = {16.5, 16.5}, {40.5, 16.5}, {48, 16} -- the trees stand in chunks side by side

  local steps =
  {
    function()
      s = lab_surface("journey-tree")
      local pollution = game.map_settings.pollution
      pollution.enabled, pollution.diffusion_ratio, pollution.ageing = true, 0, 0 -- so it stays in one chunk
      speed(100) -- first flowers in 18 s, full-grown in 108 s
      T.a, T.b = put(TREE, A[1], A[2]), put(TREE, B[1], B[2])
      s.set_pollution(DIRTY, 1200000) -- no growth at all
      put("electric-energy-interface", 20, -4)
      for _, x in pairs({4, 16.5, 28.5, 46}) do put("substation", x, 3) end
      for _, y in pairs({20, 37}) do put("substation", 3, y) end
      T.between = gears(28.5, 16.5) -- 7.5 tiles from both
      T.edge = gears(16.5, 31.5 - 0.5) -- its near side is 8.5 tiles from the tree: just out of reach
      T.inside = gears(12.5, 29.5) -- its near side is 7 tiles from it
      T.lab = put("lab", 5.5, 16.5)
      T.inserters = put("assembling-machine-3", 16.5, 9.5, {recipe = "inserter"}) -- takes no productivity
      T.old = put("assembling-machine-1", 20.5, 9.5, {recipe = "iron-gear-wheel"}) -- no modules
      T.electric, T.solar = put("electric-furnace", 8.5, 9.5), put("solarpunk-solar-furnace", 25.5, 9.5) -- one takes beacons, the other only modules
      for _, furnace in pairs({T.electric, T.solar}) do furnace.insert{name = "iron-ore", count = 50} end
      T.beacon = put("beacon", 8.5, 29.5)
      T.beacon.get_module_inventory().insert{name = "speed-module", count = 2}
      T.alone = gears(5.5, 32.5) -- in reach of the beacon alone

      expect(T.a.graphics_variation == 1 and status(T.a) == "solarpunk.journey-tree-rooting", "a new tree takes root", status(T.a))
      expect(T.a.custom_status.label[2] == "1", "and says for how long", serpent.line(T.a.custom_status.label))
      return 660
    end,
    function()
      expect(T.a.graphics_variation == 1 and gifts(A) == 0 and gain(T.inside) == 0, "nothing before the first flowers", T.a.graphics_variation, gifts(A))
      expect(status(T.b) == "solarpunk.planter-dirty-air", "stopped in the dirtiest air", status(T.b))
      s.set_pollution(DIRTY, 120) -- half as fast
      return 1800
    end,
    function()
      blooms(T.a, "the first")
      local label = T.a.custom_status.label
      expect(label[2] == "10" and label[3] == "8", "says what it gives, and how far", serpent.line(label))
      for name, machine in pairs({inside = T.inside, between = T.between, lab = T.lab, electric = T.electric}) do expect(near(gain(machine), 0.1), name, "gets 10%", gain(machine)) end
      for name, machine in pairs({edge = T.edge, inserters = T.inserters, old = T.old, solar = T.solar}) do expect(gain(machine) == 0, name, "gets nothing", gain(machine)) end
      expect(T.alone.effects.speed > 0 and near(T.inside.effects.speed, T.alone.effects.speed), "a beacon beside it is as strong as before", serpent.line(T.inside.effects), serpent.line(T.alone.effects))
      return 2400
    end,
    function()
      rests(T.b, "the second")
      local label = T.b.custom_status.label
      expect(tonumber(label[2]) > 60 and label[3] == "60", "says why it rests", serpent.line(label))
      expect(near(gain(T.between), 0.1), "a resting neighbour takes nothing away", gain(T.between))
      s.set_pollution(DIRTY, 0)
      T.looks, T.wave, T.light = 0, nil, nil
      T.health = T.between.health
      return 1
    end,
    function() -- light gathers in its crowns first. At its peak the flowers open, and a wave of light runs over all that it helps
      local function shown(kind) return #s.find_entities_filtered{name = {TREE .. kind .. "2", TREE .. kind .. "3", TREE .. kind .. "4"}, position = B, radius = 1} end
      if not T.light and shown("-bloom-") > 0 then
        T.light = T.looks
        local size = look.stage_of(T.b.graphics_variation)
        expect(shown("-bloom-") == 1 and shown("-rise-") == 1 and s.count_entities_filtered{name = TREE .. "-rise-" .. size} == 1, "one light in its crowns, and one in its wood", shown("-bloom-"), shown("-rise-"), size)
        expect(T.b.graphics_variation % 2 == 1, "its flowers are still closed", T.b.graphics_variation)
      end
      T.wave = s.find_entities_filtered{name = TREE .. "-opening", position = B, radius = 1}[1]
      T.looks = T.looks + 1
      if not T.wave and T.looks < 760 then return 1, true end
      expect(T.light and T.looks - T.light > 60 and T.looks - T.light < 85, "a little over a second later", T.light, T.looks)
      expect(shown("-bloom-") == 1, "in the light")
      expect(T.wave and T.b.graphics_variation % 2 == 0, "a wave as its flowers open, not before", T.looks, T.b.graphics_variation)
      return 300
    end,
    function()
      expect(s.count_entities_filtered{name = TREE .. "-opening"} == 0, "the wave passes, and comes once")
      expect(T.between.health == T.health and T.b.get_health_ratio() == 1, "and hurts nothing", T.between.health)
      blooms(T.b, "the second")
      expect(near(gain(T.between), 0.1), "two trees don't add up", gain(T.between))
      -- and it cleans 40 a minute
      s.set_pollution(DIRTY, 300)
      T.dirt = s.get_pollution(DIRTY)
      return 3600
    end,
    function()
      local cleaned = T.dirt - s.get_pollution(DIRTY)
      expect(cleaned > 35 and cleaned < 42, "cleans 40 pollution a minute, also at rest", cleaned)
      rests(T.b, "the second again")
      s.set_pollution(DIRTY, 0)
      return 7200
    end,
    function()
      expect(T.a.graphics_variation == look.variation(#look.stages, true), "full-grown", T.a.graphics_variation)

      -- Hidden parts: nobody gets the blossom out, or anything else in.
      local gift = s.find_entity(GIFT, A)
      T.gift = gift
      expect(gift.get_module_inventory().get_contents()[1].name == BLOSSOM, "holds a blossom")
      expect(not gift.can_insert{name = "productivity-module-3"}, "no module fits in")
      expect(not gift.destructible and not gift.prototype.selectable_in_game, "it can't be shot or pointed at")
      put("bulk-inserter", 11.5, 16.5, {direction = defines.direction.east}) -- out of the tree
      T.chest = put("steel-chest", 10.5, 16.5)
      put("bulk-inserter", 21.5, 16.5, {direction = defines.direction.east}) -- into it
      local supply = put("steel-chest", 22.5, 16.5)
      supply.insert{name = "productivity-module-3", count = 10}
      T.supply = supply

      -- Copies.
      s.clone_area{source_area = {{11, 11}, {22, 22}}, destination_area = {{11, 111}, {22, 122}}, clear_destination_entities = true}
      T.copy = s.find_entity(TREE, {16.5, 116.5})
      expect(T.copy, "cloned")
      expect(T.copy.graphics_variation == T.a.graphics_variation, "a clone is as old", T.copy.graphics_variation)
      expect(gifts(T.copy.position) == 1 and gifts(A) == 1, "with one gift", gifts(T.copy.position))

      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      local count = inventory[1].create_blueprint{surface = s, force = "player", area = {{12, 12}, {21, 21}}}
      expect(#count == 1, "a blueprint holds the tree alone", #count)
      local ghost = inventory[1].build_blueprint{surface = s, force = "player", position = {-40, -40}}[1]
      local _, young = ghost.revive{raise_revive = true}
      expect(young.graphics_variation == 1 and gifts(young.position) == 0, "a tree from a blueprint is young", young.graphics_variation)
      young.destroy()
      inventory.destroy()

      s.deconstruct_area{area = {{12, 12}, {21, 21}}, force = "player"}
      expect(T.a.to_be_deconstructed(), "can be marked for removal")
      expect(not T.gift.to_be_deconstructed(), "its gift can't")
      T.a.cancel_deconstruction("player")
      return 900
    end,
    function()
      expect(T.chest.get_inventory(1).is_empty(), "no inserter takes the blossom", serpent.line(T.chest.get_inventory(1).get_contents()))
      expect(T.supply.get_item_count("productivity-module-3") == 10, "nor brings a module", T.supply.get_item_count("productivity-module-3"))
      expect(near(gain(T.inside), 0.1), "still 10%", gain(T.inside))

      -- Moved by hand.
      local p = player()
      p.teleport({16.5, 24}, s)
      local old = T.a
      expect(p.mine_entity(old, true), "mined by hand")
      local stack = p.get_main_inventory().find_item_stack(TREE)
      T.grown = grown_of(stack)
      expect(T.grown and near(T.grown, look.stages[#look.stages]), "the item knows its age", T.grown)
      expect(stack.custom_description ~= "", "and says so")
      return 2
    end,
    function()
      expect(gifts(A) == 0 and gain(T.inside) == 0, "nothing left where it stood", gifts(A), gain(T.inside))
      expect(near(gain(T.between), 0.1), "the neighbour still gives", gain(T.between))
      local p = game.players[1]
      local inventory = p.get_main_inventory()
      local stack = inventory.find_item_stack(TREE)
      p.cursor_stack.swap_stack(stack)
      p.teleport({-60, 25}, s)
      expect(p.can_build_from_cursor{position = {-60, 10}}, "can be planted again")
      p.build_from_cursor{position = {-60, 10}}
      T.moved = s.find_entities_filtered{name = TREE, position = {-60, 10}, radius = 2}[1]
      expect(T.moved, "planted")
      expect(T.moved.graphics_variation == look.variation(#look.stages, false) and gifts(T.moved.position) == 1, "as old as it was, and about to open its flowers", T.moved.graphics_variation)
      p.clear_cursor()
      p.teleport({-90, 20}, s) -- out of the way

      -- Moved by robots.
      put("electric-energy-interface", -60, 40)
      put("substation", -56, 40)
      put("roboport", -60, 45).insert{name = "construction-robot", count = 5}
      T.store = put("storage-chest", -56.5, 43.5)
      T.moved.order_deconstruction("player")
      return 1
    end,
    function()
      if waits("take the tree away", T.moved.valid) then return 60, true end
      return 1200
    end,
    function()
      local stack = T.store.get_inventory(1).find_item_stack(TREE)
      expect(grown_of(stack), "a robot's item knows its age too", grown_of(stack))
      T.ghost = s.create_entity{name = "entity-ghost", inner_name = TREE, position = {-60, 25}, force = "player"}
      return 1
    end,
    function()
      if waits("plant it", T.ghost.valid) then return 60, true end
      local tree = s.find_entities_filtered{name = TREE, position = {-60, 25}, radius = 2}[1]
      if waits("open its flowers", tree and tree.graphics_variation == look.variation(#look.stages, false)) then return 60, true end
      expect(tree and tree.graphics_variation == look.variation(#look.stages, true), "a robot plants it as old as it was", tree and tree.graphics_variation)
      T.moved = tree

      -- An upgrade: a better tree is as old and gives as much.
      if not QUALITY then return 1 end
      T.store.insert{name = TREE, count = 1, quality = "legendary"}
      expect(tree.order_upgrade{target = {name = TREE, quality = "legendary"}, force = "player"}, "can be marked for a better one")
      return 1
    end,
    function()
      T.better = s.find_entities_filtered{name = TREE, position = {-60, 25}, radius = 2, quality = QUALITY and "legendary" or nil}[1]
      if waits("upgrade it", not T.better) then return 60, true end
      expect(T.better.graphics_variation == look.variation(#look.stages, true) and gifts(T.better.position) == 1, "a better one is as old", T.better.graphics_variation)
      T.beside = gears(-50, 25)
      put("substation", -50, 30)
      return 5
    end,
    function()
      expect(near(gain(T.beside), 0.1), "and gives no more", gain(T.beside))
      expect(T.better.max_health > prototypes.entity[TREE].get_max_health() == QUALITY, "only sturdier")

      -- Another mod moves it.
      T.better.teleport({-60, 70}, nil, true)
      return 5
    end,
    function()
      expect(gifts({-60, 25}) == 0 and gifts({-60, 70}) == 1 and gain(T.beside) == 0, "its gift moves with it", gifts({-60, 25}), gifts({-60, 70}))
      T.better.die()
      return 5
    end,
    function()
      expect(gifts({-60, 70}) == 0, "nothing gives after it died")
      expect(s.count_entities_filtered{name = TREE .. "-remnants"} == 1, "a stump is left")

      -- Gardens that must not grow don't keep a tree from giving.
      speed(0)
      T.slow = put(TREE, -60, 100)
      T.told = T.slow.custom_status.label[2]
      expect(T.told == "30", "with gardens stopped it takes half an hour as always", T.told)
      return 4400
    end,
    function()
      expect(T.slow.custom_status.label[2] == "29", "a minute later", T.slow.custom_status.label[2])

      if SPACE_AGE then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = TREE, position = {100, 100}, force = "player"} == allowed, "at", pressure, "hPa")
        end
        s.set_property("pressure", 4000)
        local lost = put(TREE, 100, 100)
        expect(status(lost) == "solarpunk.journey-tree-wrong-place" and gifts(lost.position) == 0, "gives nothing on another planet", status(lost))
      end
      speed(1)
      return 1
    end,
  }
  return {["journey-tree"] = steps}
end
