-- The soil sprayer: a character sprays desert green with it, one canister at a time, harms nothing in the way,
-- and leaves floors, water and gardens alone. soil-sprayer-boxes: the planter boxes it soaks.

local GUN, TONIC = "solarpunk-soil-sprayer", "solarpunk-soil-tonic"
local GREEN = {["grass-1"] = true, ["grass-2"] = true, ["grass-3"] = true, ["grass-4"] = true}

return function(say, expect, lab_surface)
  local C = {}

  local function lay(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 do for y = y0, y1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    C.surface.set_tiles(tiles, false)
  end
  local function count()
    local green, soil = 0, 0
    for _, tile in pairs(C.surface.find_tiles_filtered{area = {{-30, -30}, {30, 30}}}) do
      if GREEN[tile.name] then green = green + 1 elseif tile.name:find("^dirt") then soil = soil + 1 end
    end
    return green, soil
  end
  local function spray(x, y)
    C.gunner.shooting_state = {state = defines.shooting.shooting_selected, position = {x, y}}
  end
  local function stop() C.gunner.shooting_state = {state = defines.shooting.not_shooting, position = {0, 0}} end
  local function ammo() return C.gunner.get_inventory(defines.inventory.character_ammo) end

  local steps =
  {
    function()
      C.surface = lab_surface("soil-sprayer")
      local force = game.forces.player
      expect(not force.recipes[GUN].enabled and not force.recipes[TONIC].enabled, "locked at first")
      force.technologies[GUN].researched = true -- how it opens is tested in steps
      expect(force.recipes[GUN].enabled and force.recipes[TONIC].enabled, "both come together")
      for _, name in pairs({GUN, TONIC}) do
        for _, part in pairs(force.recipes[name].ingredients) do
          expect(not part.name:find("^solarpunk"), "made of vanilla items only", name, part.name)
        end
      end

      lay("sand-1", -30, -30, 29, 29)
      lay("concrete", 8, 3, 8, 8)
      lay("solarpunk-garden-grass", 9, 3, 9, 8)
      lay("water", -12, 4, -10, 6)
      C.gunner = C.surface.create_entity{name = "character", position = {0, 0}, force = "player"}
      C.gunner.get_inventory(defines.inventory.character_guns).insert{name = GUN}
      ammo().insert{name = TONIC, count = 1}
      -- Things in the way: an enemy, a building of ours and a tree.
      C.biter = C.surface.create_entity{name = "small-biter", position = {0, 9}, force = "enemy"}
      C.biter.disabled_by_script = true
      C.chest = C.surface.create_entity{name = "wooden-chest", position = {2, 9}, force = "player"}
      C.tree = C.surface.create_entity{name = "tree-01", position = {-2, 9}}
      spray(0, 9)
      C.ticks = 0
      return 120
    end,
    function()
      local green, soil = count()
      say("after 2 s in one place:", green, "green,", soil, "soil")
      expect(green == 0 and soil >= 15, "damp soil where the water lands, and no grass yet", green, soil)
      local far = 0
      for _, tile in pairs(C.surface.find_tiles_filtered{area = {{-30, -30}, {30, 30}}, name = {"dirt-4", "dirt-6"}}) do
        far = math.max(far, math.sqrt(tile.position.x ^ 2 + (tile.position.y - 9) ^ 2))
      end
      expect(far < 5, "only near where it lands", far)
      expect(C.biter.valid and C.biter.health == C.biter.max_health, "no harm to a biter")
      expect(C.chest.valid and C.chest.health == C.chest.max_health, "nor a chest")
      expect(C.tree.valid, "nor a tree")
      C.angle = 0
      return 1
    end,
    -- Sweeps back and forth until the canister is empty.
    function()
      C.angle = C.angle + 0.012
      local reach = 10 + 3 * math.sin(C.angle * 9)
      spray(math.cos(C.angle) * reach, math.sin(C.angle) * reach)
      C.ticks = C.ticks + 1
      if ammo().is_empty() then
        stop()
        return 120
      end
      return 1, C.ticks < 1000
    end,
    function()
      say("the canister lasted", C.ticks + 121, "ticks")
      expect(math.abs(C.ticks + 121 - 300) < 40, "a canister lasts 5 seconds", C.ticks + 121)
      local green, soil = count()
      say("one canister:", green, "green,", soil, "soil")
      expect(green == 0, "still no grass", green)
      expect(soil > 105 and soil <= 152, "up to 150 tiles from one", soil)
      -- Someone lays a floor over some of the damp soil.
      C.watered, C.floor = soil, {}
      for i, tile in pairs(C.surface.find_tiles_filtered{name = {"dirt-4", "dirt-6"}, limit = 5}) do
        C.floor[i] = {name = "stone-path", position = tile.position}
      end
      C.surface.set_tiles(C.floor)
      return 840
    end,
    function()
      local green, soil = count()
      say("20 s after the first water:", green, "green,", soil, "soil")
      expect(green > 20 and soil > 20, "the grass comes up bit by bit", green, soil)
      return 1200
    end,
    function()
      local green, soil = count()
      say("in the end:", green, "green,", soil, "soil")
      expect(soil == 0 and green == C.watered - #C.floor, "every watered tile is green", green, soil, C.watered)
      for _, floor in pairs(C.floor) do
        local tile = C.surface.get_tile(floor.position)
        expect(tile.name == "stone-path" and GREEN[tile.hidden_tile], "the floor stays, with grass under it", tile.name, tile.hidden_tile)
      end
      expect(C.surface.count_tiles_filtered{name = "concrete"} == 6, "floors stay")
      expect(C.surface.count_tiles_filtered{name = "solarpunk-garden-grass"} == 6, "gardens stay")
      expect(C.surface.count_tiles_filtered{name = "water"} == 9, "water stays")
      -- What was sprayed green is grass like any other: it wears in dirty air, and comes back.
      local before = green
      local function land(name, ...) remote.call("solarpunk-land", name, ...) end
      land("watch", C.surface.index, {{-1, -1}, {0, -1}, {-1, 0}, {0, 0}})
      land("set_wear", 1)
      land("hurry", 1000)
      green = count()
      expect(green < before / 2, "dirty air dries sprayed grass", green, "of", before)
      land("set_wear", 0)
      land("hurry", 1000)
      green = count()
      expect(green == before, "and clean air brings it back", green, "of", before)
      return 1
    end,
  }
  -- Fire: two identical fires, one left to burn. Each is a patch of burning ground beside nine burning trees.
  local F = {}
  local FIRES = {"fire-flame", "fire-flame-on-tree"}
  local function box(x) return {{x - 6, 3}, {x + 6, 15}} end
  local function flames(x) return C.surface.count_entities_filtered{name = FIRES, area = box(x)} end
  local function health(x)
    local alive, sum = 0, 0
    for _, tree in pairs(C.surface.find_entities_filtered{type = "tree", area = box(x)}) do alive = alive + 1; sum = sum + tree.health end
    return alive, sum
  end
  local fire =
  {
    function()
      C.surface = lab_surface("soil-sprayer-fire")
      F.trees = {}
      for _, x in pairs({0, 60}) do
        for i = 0, 8 do
          local at = {x + 1 + i % 3 * 1.5, 7 + math.floor(i / 3) * 1.5}
          C.surface.create_entity{name = "tree-01", position = at}
          C.surface.create_entity{name = "fire-flame-on-tree", position = at}
        end
        for i = 0, 8 do C.surface.create_entity{name = "fire-flame", position = {x - 4 + i % 3, 7 + math.floor(i / 3)}} end
      end
      C.gunner = C.surface.create_entity{name = "character", position = {0, -2}, force = "player"}
      C.gunner.get_inventory(defines.inventory.character_guns).insert{name = GUN}
      ammo().insert{name = TONIC, count = 10}
      F.acid = C.surface.create_entity{name = "acid-splash-fire-worm-small", position = {-1, 9}}
      -- Someone alight at each fire, who can't die of it before we look.
      local function alight(x)
        local body = C.surface.create_entity{name = "character", position = {x, 8}, force = "player"}
        body.destructible = false
        C.surface.create_entity{name = "fire-sticker", position = body.position, target = body}
        return body
      end
      F.burning, F.left_burning = alight(5.5), alight(65.5)
      return 60
    end,
    function()
      F.at, F.start = 0, flames(0)
      say("burning before the water:", F.start, "flames; the other fire:", flames(60))
      expect(F.start >= 15 and flames(60) >= 15, "both fires burn", F.start, flames(60))
      return 1
    end,
    function()
      F.at = F.at + 1
      spray(5 * math.sin(F.at / 14), 8.5 + 2 * math.sin(F.at / 37))
      F.out = F.out or flames(0) == 0 and F.at
      if F.at == 60 and F.acid.valid then F.acid_kept = true end
      if F.at < 240 then return 1, true end
      stop()
      F.alive, F.health = health(0)
      return 60
    end,
    function()
      F.alive, F.health = health(0)
      say("out after", F.out, "ticks of spraying")
      expect(F.out and F.out < 200, "the fire goes out", F.out)
      expect(#(F.left_burning.stickers or {}) == 1, "whoever is alight stays so without water")
      expect(#(F.burning.stickers or {}) == 0, "and no longer with it")
      expect(F.acid_kept, "acid is not a fire")
      return 1500
    end,
    function()
      local alive, sum = health(0)
      local left_alive, left_sum = health(60)
      say("25 s later: watered", alive, "trees with", math.floor(sum), "health; left to burn", left_alive, "with", math.floor(left_sum))
      expect(flames(0) == 0, "it stays out", flames(0))
      expect(alive == 9, "every tree lives", alive)
      expect(alive == F.alive and sum >= F.health, "and burns no more", sum, F.health)
      expect(left_alive < 9 or left_sum < sum / 2, "the other fire does its harm", left_alive, left_sum)
      return 1
    end,
  }
  -- Planter boxes on a floor, so that nothing but them takes the water.
  local B = {}
  local BOX, GRASS = "solarpunk-planter-box", "solarpunk-garden-grass"
  local function place(x, y) return C.surface.create_entity{name = BOX, position = {x, y}, force = "player", raise_built = true} end
  local function says(label, planter, want)
    local got = planter.custom_status and planter.custom_status.label[1]
    expect(got == "solarpunk.planter-" .. want, label, "says", got, "want", want)
  end
  local function left() return ammo().is_empty() and 0 or ammo()[1].ammo end
  local boxes =
  {
    function()
      C.surface = lab_surface("soil-sprayer-boxes")
      lay("concrete", -30, -30, 29, 29)
      lay("dirt-1", 2, 6, 3, 13)
      B.wet, B.beside, B.dry = place(0, 10), place(2, 10), place(-14, 10)
      C.gunner = C.surface.create_entity{name = "character", position = {0, 0}, force = "player"}
      C.gunner.get_inventory(defines.inventory.character_guns).insert{name = GUN}
      ammo().insert{name = TONIC, count = 1}
      return 180 * 60
    end,
    function()
      for _, planter in pairs{B.wet, B.beside, B.dry} do says("without water", planter, "needs-water") end
      spray(1, 10)
      return 120
    end,
    function()
      stop()
      say("tonic left after 2 s of one canister:", left(), "of 300")
      expect(left() > 0, "two boxes take less than a canister")
      return 120
    end,
    function()
      says("sprayed", B.wet, "recovering")
      says("sprayed with it", B.beside, "recovering")
      says("out of reach", B.dry, "needs-water")
      return 280 * 60 -- of 300 s
    end,
    function()
      says("still wet after 280 s", B.wet, "growing")
      local grass = C.surface.count_tiles_filtered{name = GRASS}
      say("garden tiles from one soaking:", grass)
      expect(grass > 0, "its garden begins", grass)
      return 30 * 60
    end,
    function()
      says("dry again after 5 minutes", B.wet, "needs-water")
      says("and the other", B.beside, "needs-water")
    end,
  }
  return {["soil-sprayer"] = steps, ["soil-sprayer-fire"] = fire, ["soil-sprayer-boxes"] = boxes}
end
