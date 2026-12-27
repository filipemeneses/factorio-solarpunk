-- The living wall: a stone wall in all but that it heals. How long that takes in clean and dirty air, that it waits in a fight, that fire
-- and whole walls cost nothing, and what a wall keeps that is built damaged, cloned, moved, swapped or upgraded.
return function(say, expect, lab_surface)
  local WALL, STONE, GATE = "solarpunk-living-wall", "stone-wall", "gate"
  local s, C

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end
  -- Takes a wall down to this share of its health, with the one harm that no wall resists.
  local function hurt(entity, share) entity.damage(entity.health - entity.max_health * share, "enemy", "poison") end
  -- It heals from the first look after the hit to the last one: up to 20 seconds less than the time since, and 30 where the list was changed.
  local function near(entity, share, what)
    local got = entity.valid and entity.get_health_ratio()
    expect(got and math.abs(got - share) < 0.045, what, "is at", got, "of its health, not", share)
  end
  local function waiting() return remote.call("solarpunk-living-wall", "waiting") end

  local tests = {["living-wall"] = {
    function()
      s, C = lab_surface("living-wall"), {}
      local a, b = prototypes.entity[WALL], prototypes.entity[STONE]
      expect(a.get_max_health() == b.get_max_health(), "as strong as a stone wall", a.get_max_health())
      for kind, resistance in pairs(b.resistances) do
        expect(serpent.line(a.resistances[kind]) == serpent.line(resistance), "as resistant to", kind)
      end
      expect(a.fast_replaceable_group == b.fast_replaceable_group, "swaps with it")

      -- It joins stone walls and gates.
      C.joined = put(WALL, 0.5, -20.5)
      local stone, gate = put(STONE, 1.5, -20.5), put(GATE, -0.5, -20.5, {direction = defines.direction.east})
      expect(stone.order_upgrade{target = WALL, force = "player"} and C.joined.order_upgrade{target = STONE, force = "player"}, "the planner swaps them both ways")
      stone.cancel_upgrade("player") C.joined.cancel_upgrade("player")
      expect(C.joined.wall_neighbours.east == stone and C.joined.wall_neighbours.west == gate, "joins a stone wall and a gate")

      -- Those that get hurt, each far from the others, in air of its own.
      C.clean, C.half = put(WALL, -100.5, 0.5), put(WALL, -36.5, 0.5)
      C.dirty, C.worst = put(WALL, 36.5, 0.5), put(WALL, 100.5, 0.5)
      C.fight, C.whole, C.fire = put(WALL, -100.5, 5.5), put(WALL, -100.5, 10.5), put(WALL, -100.5, 15.5)
      s.create_entity{name = "fire-flame", position = C.fire.position, force = "enemy"}
      C.stone = put(STONE, -100.5, 20.5)
      C.cloned, C.moved, C.mined, C.swapped = put(WALL, -100.5, 25.5), put(WALL, -100.5, 30.5), put(WALL, -100.5, 35.5), put(WALL, -100.5, 40.5)
      return 2
    end,
    function()
      expect(waiting() == 0, "nothing waits while every wall is whole, not even in a fire", waiting())
      for _, one in pairs{C.clean, C.half, C.dirty, C.worst, C.fight, C.cloned, C.moved, C.mined, C.swapped, C.stone} do hurt(one, 0.1) end
      expect(waiting() == 9, "the hurt ones wait, and no stone wall", waiting())
      C.clone = C.cloned.clone{position = {-90.5, 25.5}}
      C.moved.teleport({-90.5, 30.5})
      script.raise_script_teleported{entity = C.moved, old_surface_index = s.index, old_position = {-100.5, 30.5}}
      -- Picked up as damaged as it is and set down elsewhere, as a player does.
      local bag = game.create_inventory(1)
      C.mined.mine{inventory = bag}
      expect(bag[1].valid_for_read and bag[1].name == WALL and bag[1].health < 0.2, "picked up damaged", bag[1].valid_for_read and bag[1].health)
      C.again = put(WALL, -90.5, 35.5)
      C.again.health = bag[1].health * C.again.max_health
      script.raise_script_built{entity = C.again}
      -- A stone wall placed over a living one, and the other way round.
      C.swap = put(STONE, -100.5, 40.5, {fast_replace = true})
      expect(not C.swapped.valid, "swapped for a stone wall")
      C.over = put(WALL, -100.5, 20.5, {fast_replace = true})
      expect(not C.stone.valid, "and a stone wall for a living one")
      C.start, C.last = game.tick, C.last or C.clean.health
      return 620
    end,
    function()
      expect(C.clean.health == C.last, "in the ten seconds after a hit nothing heals", C.last, C.clean.health)
      return 1
    end,
    -- Five minutes, in air that is kept as dirty as it should be, while one is hit every three seconds.
    function()
      for one, air in pairs({half = 120, dirty = 300, worst = 1200}) do
        local at = C[one].position
        s.pollute(at, air - s.get_pollution(at))
      end
      if game.tick % 180 < 60 then C.fight.damage(20, "enemy", "poison") C.fight.health = 35 end
      if game.tick - C.start < 18000 then return 60, true end
      near(C.clean, 0.6, "in clean air, after 5 minutes: it")
      near(C.half, 0.35, "in air twice as dirty, it")
      near(C.dirty, 0.2, "in air five times as dirty, it")
      near(C.worst, 0.1, "in the worst air, it")
      near(C.fight, 0.1, "one that is hit all the time")
      near(C.clone, 0.6, "a clone") near(C.cloned, 0.6, "and what it was cloned from")
      near(C.moved, 0.6, "one that was moved")
      near(C.again, 0.6, "one that was set down damaged")
      expect(C.whole.get_health_ratio() == 1 and C.fire.get_health_ratio() == 1, "the others are whole")
      return 5 * 3600
    end,
    function()
      expect(C.clean.get_health_ratio() == 1, "whole after 10 minutes", C.clean.get_health_ratio())
      near(C.fight, 0.6, "after the fight it heals as well: it")
      expect(waiting() == 4, "the whole ones are forgotten", waiting()) -- half, dirty, worst and fight
      for _, one in pairs(s.find_entities_filtered{name = WALL}) do one.destroy() end
      return 1300
    end,
    function()
      expect(waiting() == 0, "and so are those that are gone", waiting())
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = WALL, position = {0.5, 40.5}, force = "player", build_check_type = defines.build_check_type.manual} == allowed,
            "at", pressure, "hPa")
        end
        -- A better one has more health, and heals the same share of it in the same time.
        s.set_property("pressure", 1000)
        s.clear_pollution()
        C.best = put(WALL, 0.5, 40.5, {quality = "legendary"})
        expect(C.best.max_health == 875, "a legendary wall has 2.5 times the health", C.best.max_health)
        hurt(C.best, 0.1)
      end
      return 5 * 3600
    end,
    function()
      if C.best then near(C.best, 0.6, "a legendary wall after 5 minutes") end
    end,
  }}
  return tests
end
