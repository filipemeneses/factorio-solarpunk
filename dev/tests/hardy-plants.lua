-- Hardy plants: which trees count, that felled ones are taken off, when a level is reached and what it changes in dirty air, and what it must not
-- change: what the planter boxes clean. And that no lab or queue gets at it.
local garden_air = require("__solarpunk__/scripts/garden-air") -- with this test's own storage

return function(say, expect, lab_surface)
  local NAME, SAPLING, BOMB = "solarpunk-hardy-plants-1", "solarpunk-sapling", "solarpunk-seed-bomb"
  local WALL, BOX, TANK = "solarpunk-living-wall", "solarpunk-planter-box", "solarpunk-planter-box-water"
  local TREES = {"tree", "plant"}
  local S, force, other, technology, player, seedlings, C

  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles, true)
  end
  local function trees(area) return S.find_entities_filtered{type = TREES, area = area} end
  local function plant(x, y, who)
    local before = #trees()
    S.create_entity{name = SAPLING, position = {x, y}, force = who or force, raise_built = true}
    return #trees() - before
  end
  -- So many saplings in rows of 50, two tiles apart, from a row on.
  local next_row = -90
  local function grove(count, who)
    local all = 0
    for i = 0, count - 1 do all = all + plant(-50 + i % 50 * 2 + 0.5, next_row + math.floor(i / 50) * 2 + 0.5, who) end
    next_row = next_row + math.ceil(count / 50) * 2
    return all
  end
  local function bar(of) return math.floor((of or technology).saved_progress * (of or technology).research_unit_count + 0.5) end
  local function dirty(x, y, air) S.pollute({x, y}, air - S.get_pollution({x, y})) end

  local function water() for _, box in pairs(C.boxes) do S.find_entity(TANK, box.position).set_fluid(1, {name = "water", amount = 100}) end end

  return {["hardy-plants"] = {
    function()
      S, C = lab_surface("hardy-plants"), {}
      fill("grass-1", -100, -100, 100, 100)
      S.request_to_generate_chunks({0, 0}, 5)
      S.force_generate_chunk_requests()
      force, other = game.forces.player, game.create_force("others")
      technology, seedlings = force.technologies[NAME], prototypes.entity["tree-plant"] ~= nil
      player = game.connected_players[1]
      game.map_settings.pollution.diffusion_ratio, game.map_settings.pollution.ageing = 0, 0
      expect(technology.level == 1 and technology.prototype.max_level > 1000000 and technology.research_unit_count == 100, "the first level asks for 100 trees",
        technology.level, technology.research_unit_count)
      expect(grove(10) == 10 and bar() == 0, "trees planted before Gardening don't count", bar())
      for _, one in pairs(technology.prerequisites) do one.researched = true end
      for _, one in pairs(other.technologies[NAME].prerequisites) do one.researched = true end
      expect(grove(60) == 60 and bar() == 60, "60 saplings count as 60", bar())
      S.create_entity{name = "tree-01", position = {80, 80}, raise_built = true}
      S.create_entity{name = "tree-01", position = {80, 84}, force = force, raise_built = true}
      expect(bar() == 60, "trees that other scripts put down don't", bar())
      local stand = trees{{-60, -90}, {60, -86}}
      expect(#stand >= 30, "a row of them", #stand)
      C.felled = 0
      -- Felled in every way: by a script, by a fire or a shot, and with an axe.
      local bag = game.create_inventory(20)
      for i, tree in ipairs(trees{{-60, -88}, {60, -80}}) do
        if i <= 30 then
          if i % 3 == 0 then tree.destroy() elseif i % 3 == 1 then tree.die() else tree.mine{inventory = bag} end
          C.felled = C.felled + 1
        end
      end
      return 3
    end,
    function()
      expect(C.felled == 30 and bar() == 30, "30 are felled and taken off", C.felled, bar())
      grove(5, other)
      expect(bar() == 30 and bar(other.technologies[NAME]) == 5, "each team has its own count", bar(), bar(other.technologies[NAME]))
      -- The research that runs is left alone by all of this.
      for _, name in pairs{"automation-science-pack"} do force.technologies[name].researched = true end
      force.add_research("automation")
      force.research_progress = 0.4
      force.add_research(NAME)
      expect(#force.research_queue == 1 and force.current_research.name == "automation" and math.abs(force.research_progress - 0.4) < 0.001,
        "the queue turns it away", #force.research_queue)
      expect(grove(72) == 72 and technology.level == 2 and bar() == 2, "the level is reached at 100, and two trees are left for the next", technology.level, bar())
      expect(technology.research_unit_count == 200, "which asks for 200", technology.research_unit_count)
      expect(force.current_research.name == "automation" and math.abs(force.research_progress - 0.4) < 0.001, "and the labs work on")
      force.research_queue = {}
      force.add_research(NAME)
      expect(#force.research_queue == 0, "an empty queue turns it away too", #force.research_queue)
      C.old = trees{{-60, -90}, {60, -84}}
      return 1
    end,
    function()
      for _, tree in pairs(C.old) do if tree.valid then tree.destroy() end end
      return 3
    end,
    function()
      expect(technology.level == 2 and bar() == 2, "trees of a level that is reached may be felled", technology.level, bar())
      -- Three seed bombs: on open ground, among dead trees, and on water, where nothing grows.
      fill("water", 40, 20, 60, 40)
      for i = 0, 3 do S.create_entity{name = "dead-grey-trunk", position = {18.5 + i, 30.5}} end
      local thrower = S.create_entity{name = "character", position = {0, 45}, force = force}
      for _, x in pairs{0, 20, 50} do
        S.create_entity{name = BOMB, position = {x, 20}, target = {x, 30}, speed = 0.5, force = force, source = thrower, cause = thrower}
      end
      return 60
    end,
    function()
      local grown = #trees{{-10, 20}, {60, 40}}
      expect(grown >= 10 and grown <= 20, "two bombs plant", grown)
      expect(bar() == 2 + grown and #trees{{40, 20}, {60, 40}} == 0, "and all of it counts, dead trees brought back too", bar(), grown)
      -- A bomb that heals trees which count, as they have lost their leaves, takes none of them off.
      C.before, C.ill = bar(), 0
      for _, tree in pairs(trees{{-10, 20}, {60, 40}}) do
        if tree.type == "tree" and tree.tree_stage_index_max > 1 then tree.tree_stage_index, C.ill = tree.tree_stage_index_max, C.ill + 1 end
      end
      for _, x in pairs{0, 20} do S.create_entity{name = BOMB, position = {x, 20}, target = {x, 30}, speed = 0.5, force = force} end -- thrown by nobody
      return 60
    end,
    function()
      local ill = 0
      for _, tree in pairs(trees{{-10, 20}, {60, 40}}) do if tree.type == "tree" and tree.tree_stage_index > 1 then ill = ill + 1 end end
      say("trees that lost their leaves:", C.ill, "healed:", C.ill - ill)
      expect(bar() == C.before and (seedlings or C.ill > 5 and ill < C.ill), "trees healed by a bomb go on counting", bar(), C.before, C.ill, ill)
      if not (seedlings and player) then return 1 end
      -- Space Age's seeds from the hand.
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      player.teleport({-20, 60}, S)
      return 2
    end,
    function()
      if seedlings and player then
        local before, count = #trees{{-30, 50}, {-10, 70}}, bar()
        player.cursor_stack.set_stack{name = "tree-seed", count = 5}
        for x = 0, 2 do player.build_from_cursor{position = {-25 + x * 4, 56}} end
        local more = #trees{{-30, 50}, {-10, 70}} - before
        expect(more == 3 and bar() == count + 3, "tree seeds planted by hand count", more, bar() - count)
        player.clear_cursor()
      end
      -- What the levels change: first the rule by itself.
      for _, case in pairs{{0, 173, 60 / 173}, {1, 173, 90 / 173}, {4, 173, 1}, {4, 880, 180 / 880}, {4, 3600, 0}, {4, 3599, 180 / 3599}, {4, 61, 1}, {0, 60, 1}} do
        local level, air, want = table.unpack(case)
        storage.hardy = {level = level}
        dirty(0, 0, air)
        local got, pollution, clean = garden_air(S, {0, 0})
        expect(math.abs(got - want) < 0.001 and math.abs(pollution - air) < 0.01 and clean == (air <= 60), "level", level, "in", air, "gives", got, "not", want, clean)
        expect(math.abs(garden_air(S, {0, 0}, true) - math.min(1, 60 / air)) < 0.001 or air >= 1200, "wild life goes by the old rule in", air)
      end
      storage.hardy = nil
      dirty(0, 0, 0)
      -- Then in the game: another team's fourth level holds for everyone. A hurt wall mends, and wet planter boxes stay green but clean nothing.
      other.technologies[NAME].level = 5
      C.wall = S.create_entity{name = WALL, position = {80.5, 0.5}, force = force, raise_built = true}
      C.wall.damage(C.wall.max_health * 0.95, "enemy", "poison")
      C.boxes = {}
      for i = 0, 3 do C.boxes[i + 1] = S.create_entity{name = BOX, position = {70 + i * 6, -50}, force = force, raise_built = true} end
      C.start = game.tick
      return 1
    end,
    function()
      dirty(80.5, 0.5, 173)
      dirty(70, -50, 173)
      water()
      if game.tick - C.start < 7200 then return 60, true end
      local health, took = C.wall.get_health_ratio(), game.get_pollution_statistics(S).get_output_count(BOX)
      expect(health > 0.16 and health < 0.3, "at level 4 a wall in 173 pollution mends as in clean air", health) -- 0.05 and a fifth in two minutes, less the wait
      expect(took == 0, "and the boxes take nothing out of it", took)
      dirty(70, -50, 50)
      return 1800
    end,
    function()
      local took = game.get_pollution_statistics(S).get_output_count(BOX)
      expect(took > 0.8 and took < 1.2, "in clean air they take half a unit a minute each", took)
    end,
  }}
end
