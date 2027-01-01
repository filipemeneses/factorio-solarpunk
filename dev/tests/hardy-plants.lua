-- Hardy plants: what each level costs, that the levels are counted however they come and go, what they change in dirty air, and what they
-- must not change: what the planter boxes clean.
local garden_air = require("__solarpunk__/scripts/garden-air") -- with this test's own storage

return function(say, expect, lab_surface)
  local NAME = "solarpunk-hardy-plants-"
  local WALL, BOX, TANK = "solarpunk-living-wall", "solarpunk-planter-box", "solarpunk-planter-box-water"
  local SPACE = script.active_mods["space-age"] ~= nil
  local PACKS = {"automation", "logistic", "chemical", "production", "utility", "space", SPACE and "agricultural" or nil}
  local KINDS = -- of each level, in the order of the game's own lists
  {
    {1, 2},
    {1, 2, 3},
    SPACE and {1, 2, 3, 6, 7} or {1, 2, 3, 4, 5},
    SPACE and {1, 2, 3, 4, 5, 6, 7} or {1, 2, 3, 4, 5, 6},
  }
  local S, C

  local function dirty(x, y, air) S.pollute({x, y}, air - S.get_pollution({x, y})) end
  local function water() for _, box in pairs(C.boxes) do S.find_entity(TANK, box.position).set_fluid(1, {name = "water", amount = 100}) end end
  -- A living wall in so much pollution, with a twentieth of its health left.
  local function hurt_wall(x)
    local wall = S.create_entity{name = WALL, position = {x, 0.5}, force = "player", raise_built = true}
    wall.damage(wall.max_health * 0.95, "enemy", "poison")
    return wall
  end

  return {["hardy-plants"] = {
    function()
      S, C = lab_surface("hardy-plants"), {}
      local tiles = {}
      for x = -100, 99 do for y = -100, 99 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
      S.set_tiles(tiles, true)
      S.request_to_generate_chunks({0, 0}, 5)
      S.force_generate_chunk_requests()
      game.map_settings.pollution.diffusion_ratio, game.map_settings.pollution.ageing = 0, 0

      -- What it costs.
      for level, kinds in ipairs(KINDS) do
        local one, count = prototypes.technology[NAME .. level], game.forces.player.technologies[NAME .. level].research_unit_count
        expect(one.level == level and count == 100 * level, "level", level, "takes", 100 * level, "packs", count)
        expect(#one.research_unit_ingredients == #kinds, "level", level, "takes", #kinds, "kinds", #one.research_unit_ingredients)
        local before = {[1] = true} -- Gardening comes after the first pack
        for _, kind in ipairs(KINDS[level - 1] or {}) do before[kind] = true end
        for i, kind in ipairs(kinds) do
          local pack, ingredient = PACKS[kind] .. "-science-pack", one.research_unit_ingredients[i]
          expect(ingredient and ingredient.name == pack, "level", level, "takes", pack, "not", ingredient and ingredient.name)
          expect(before[kind] or one.prerequisites[pack], "level", level, "comes after", pack)
        end
        expect((one.max_level > 1000000) == (level == 4), "only the last one goes on for ever", level, one.max_level)
      end

      -- The rule by itself, at any level.
      for _, case in pairs{{0, 173, 60 / 173}, {1, 173, 90 / 173}, {4, 173, 1}, {4, 880, 180 / 880}, {4, 3600, 0}, {4, 3599, 180 / 3599}, {4, 61, 1}, {0, 60, 1}} do
        local level, air, want = table.unpack(case)
        storage.hardy = level
        dirty(0, 0, air)
        local got, pollution, clean = garden_air(S, {0, 0})
        expect(math.abs(got - want) < 0.001 and math.abs(pollution - air) < 0.01 and clean == (air <= 60), "level", level, "in", air, "gives", got, "not", want, clean)
        expect(math.abs(garden_air(S, {0, 0}, true) - math.min(1, 60 / air)) < 0.001 or air >= 1200, "wild life goes by the old rule in", air)
      end
      storage.hardy = nil
      dirty(0, 0, 0)

      -- In the game: a wall without the research, hurt now, and another once it has four levels.
      C.before, C.start = hurt_wall(80.5), game.tick
      return 1
    end,
    function()
      dirty(80.5, 0.5, 173)
      if game.tick - C.start < 7200 then return 60, true end
      C.slow = C.before.get_health_ratio() - 0.05
      -- The levels come as the labs bring them, for two teams: one each of the first three, and the endless one twice. The best team counts.
      local force, other = game.forces.player, game.create_force("others")
      force.technologies[NAME .. 1].researched = true
      for step = 1, 3 do other.technologies[NAME .. step].researched = true end
      for _ = 1, 2 do
        other.research_queue = {}
        for _, pack in pairs(PACKS) do other.technologies[pack .. "-science-pack"].researched = true end
        for _, one in pairs(other.technologies[NAME .. 1].prerequisites) do one.researched = true end
        expect(other.add_research(NAME .. 4), "the endless one can be researched")
        other.research_progress = 1
      end
      expect(other.technologies[NAME .. 4].level == 6 and other.technologies[NAME .. 4].research_unit_count == 600, "level 6 takes 600 packs",
        other.technologies[NAME .. 4].level, other.technologies[NAME .. 4].research_unit_count)
      C.after, C.start = hurt_wall(80.5 + 32), game.tick
      C.boxes = {}
      for i = 0, 3 do C.boxes[i + 1] = S.create_entity{name = BOX, position = {70 + i * 6, -50}, force = force, raise_built = true} end
      return 1
    end,
    function()
      dirty(80.5 + 32, 0.5, 200) -- five levels: full speed up to 210
      dirty(70, -50, 200)
      water()
      if game.tick - C.start < 7200 then return 60, true end
      local quick, took = C.after.get_health_ratio() - 0.05, game.get_pollution_statistics(S).get_output_count(BOX)
      say("a wall mends", C.slow, "without the research and", quick, "with five levels, in two minutes")
      expect(quick > 0.11 and quick < 0.25 and quick > C.slow * 2, "with five levels a wall in 200 pollution mends as in clean air", quick, C.slow)
      expect(took == 0, "and planter boxes take nothing out of it", took)
      dirty(70, -50, 50)
      return 1800
    end,
    function()
      local took = game.get_pollution_statistics(S).get_output_count(BOX)
      expect(took > 0.8 and took < 1.2, "in clean air they take half a unit a minute each", took)
      -- Levels that go: the other team loses all of its research, and the first has one level left.
      game.forces["others"].reset()
      C.start, C.after = game.tick, hurt_wall(80.5 + 34)
      return 1
    end,
    function()
      dirty(80.5 + 34, 0.5, 200)
      if game.tick - C.start < 7200 then return 60, true end
      local slow = C.after.get_health_ratio() - 0.05
      expect(slow < C.slow * 1.6, "without the best team it is slower again", slow, C.slow) -- 90 / 200 against 60 / 173
    end,
  }}
end
