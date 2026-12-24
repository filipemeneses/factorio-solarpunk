-- The beetle suit beside the MK2 and the mech armor: what they stop, carry and hold, and that it flies.

local NAME, MECH, MK2 = "solarpunk-beetle-suit", "mech-armor", "power-armor-mk2"
local SUITS = {MK2, MECH, NAME}

return function(say, expect, lab_surface)
  local C = {}

  local function wearer(name, x, y)
    local man = assert(C.surface.create_entity{name = "character", position = {x, y}, force = "player"})
    man.get_inventory(defines.inventory.character_armor).insert(name)
    return man
  end

  -- Puts as many of each thing in the grid as asked, "all" for as many as fit; says how many went in.
  local function fill(grid, list)
    local got = {}
    for _, want in ipairs(list) do
      local n = 0
      while (want[2] == "all" or n < want[2]) and grid.put{name = want[1]} do n = n + 1 end
      got[want[1]] = n
    end
    return got
  end

  local steps =
  {
    function()
      if not script.active_mods["space-age"] then
        expect(not prototypes.item[NAME], "only with Space Age")
        return 1
      end
      C.surface = lab_surface("beetle-suit")
      expect(not game.forces.player.recipes[NAME].enabled, "locked at the start")
      game.forces.player.technologies[NAME].researched = true
      expect(game.forces.player.recipes[NAME].enabled, "unlocked by its technology")

      C.result = {}
      for i, name in ipairs(SUITS) do
        local r, man = {}, wearer(name, i * 5, 0)
        r.slots = #man.get_main_inventory()
        local grid = man.grid
        r.width, r.height = grid.width, grid.height
        for _, kind in ipairs({"physical", "fire", "acid", "explosion"}) do
          man.health = man.max_health
          man.damage(100, "enemy", kind)
          r[kind] = man.max_health - man.health
        end
        -- A flier's usual load; the shields take what is left.
        r.load = fill(grid, {{"fusion-reactor-equipment", 2}, {"exoskeleton-equipment", 4}, {"personal-roboport-mk2-equipment", 4}, {"battery-mk3-equipment", 4}, {"energy-shield-mk2-equipment", "all"}})
        -- And with toolbelts first, up to the mech's slots.
        grid.clear()
        local belts = math.max(0, (50 - prototypes.item[name].get_inventory_size_bonus("normal")) / 10)
        r.even = fill(grid, {{"fusion-reactor-equipment", 2}, {"exoskeleton-equipment", 4}, {"personal-roboport-mk2-equipment", 4}, {"battery-mk3-equipment", 4}, {"toolbelt-equipment", belts}, {"energy-shield-mk2-equipment", "all"}})
        C.result[name] = r
        C.packed = C.packed or {}
        C.packed[name] = man
      end
      local mine, mech, mk2 = C.result[NAME], C.result[MECH], C.result[MK2]
      expect(mine.width == 12 and mine.height == 12, "12x12 grid", mine.width, mine.height)
      expect(mine.slots == mech.slots, "the mech's slots", mine.slots, mech.slots)
      for _, kind in ipairs({"physical", "fire", "acid", "explosion"}) do
        expect(mine[kind] > mech[kind] * 1.3, "stops less than the mech", kind, mine[kind], mech[kind])
      end
      expect(mech.physical < mk2.physical, "the mech stops more than the MK2")
      -- Quality widens the grids and adds slots, but stops no more.
      for name, size in pairs({[NAME] = {17, 17}, [MECH] = {15, 17}}) do
        local man = wearer({name = name, quality = "legendary"}, 40, 0)
        expect(man.grid.width == size[1] and man.grid.height == size[2], "legendary grid", name, man.grid.width, man.grid.height)
        man.damage(100, "enemy", "physical")
        expect(math.abs(man.max_health - man.health - C.result[name].physical) < 0.01, "legendary stops as much", name, man.health)
        man.destroy()
      end
      local made_from = {}
      for _, item in pairs(prototypes.recipe[NAME].ingredients) do made_from[item.name] = item.amount end
      expect(made_from[MECH] == 1 and not made_from[MK2], "made from a mech armor", serpent.line(made_from))
      expect(prototypes.technology[NAME].prerequisites[MECH], "researched after the mech armor")
      return 5
    end,
    function()
      if not C.packed then return 1 end
      -- Everyone with 50 slots or more now. How many hits of 100 does each take, shields full, before he falls?
      for name, man in pairs(C.packed) do
        local r = C.result[name]
        r.even_slots = #man.get_main_inventory()
        local function count(kind, damage)
          man.health = man.max_health
          for _, piece in pairs(man.grid.equipment) do if piece.max_shield > 0 then piece.shield = piece.max_shield end end
          local hits = 0
          while man.health > 60 do man.damage(damage, "enemy", kind) hits = hits + 1 end
          return hits
        end
        r.physical_hits, r.acid_hits, r.bites = count("physical", 100), count("acid", 100), count("physical", 90)
        -- And with no more shields than the mech has, the extra room being for other things.
        local shields = 0
        for _, piece in pairs(man.grid.equipment) do
          if piece.max_shield > 0 then
            shields = shields + 1
            if shields > C.result[MECH].even["energy-shield-mk2-equipment"] then man.grid.take{equipment = piece} end
          end
        end
        r.bites_same_shields = count("physical", 90)
        say(name, serpent.line(r, {comment = false}))
        man.destroy()
      end
      -- A choice: level with the mech when all the extra room goes to shields, behind it when it goes to anything else.
      local mine, mech = C.result[NAME], C.result[MECH]
      for _, kind in ipairs({"physical_hits", "acid_hits", "bites"}) do
        expect(math.abs(mine[kind] / mech[kind] - 1) < 0.15, "lasts about as long as the mech", kind, mine[kind], mech[kind])
      end
      expect(mine.bites_same_shields < mech.bites_same_shields * 0.75, "falls sooner with the same shields", mine.bites_same_shields, mech.bites_same_shields)

      -- Water ten tiles wide for each: the fliers cross it, the MK2 can't.
      local tiles = {}
      for x = 0, 9 do for y = 20, 40 do tiles[#tiles + 1] = {name = "water", position = {x, y}} end end
      C.surface.set_tiles(tiles)
      C.men, C.wet = {}, {}
      for i, name in ipairs(SUITS) do C.men[name] = wearer(name, -4, 20 + i * 5) end
      C.left = 240
      return 1
    end,
    function()
      if not C.men then return 1 end
      for name, man in pairs(C.men) do
        man.walking_state = {walking = true, direction = defines.direction.east}
        local x = man.position.x
        if x > 1 and x < 9 then C.wet[name] = true end
        if x > 14 then C.over = C.over or {} C.over[name] = C.over[name] or 240 - C.left end
      end
      C.left = C.left - 1
      if C.left > 0 then return 1, true end
      C.over = C.over or {}
      expect(C.wet[NAME] and C.over[NAME], "flies over water", C.men[NAME].position.x)
      expect(C.over[NAME] == C.over[MECH], "as fast as the mech", C.over[NAME], C.over[MECH])
      expect(not C.wet[MK2], "the MK2 stays ashore", C.men[MK2].position.x)
      C.men[NAME].die()
      return 5
    end,
  }
  return {["beetle-suit"] = steps}
end
