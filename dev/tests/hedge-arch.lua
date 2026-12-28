-- The hedge arch: people, vehicles and biters pass under it and its legs stop them. Its two hidden legs come and go with it, however
-- it is built, turned, moved, copied or destroyed. R and N on a hedge go on through it, and it takes the foot of the hedge it touches.

local D = defines.direction
local hedge = require("__solarpunk__/scripts/hedge")
local styles = require("__solarpunk__/scripts/hedge-styles")
local HEDGE, ARCH = "solarpunk-hedge", "solarpunk-hedge-arch"
local ARCHES, LEGS = {}, {}
for _, foot in ipairs(styles.feet) do
  ARCHES[#ARCHES + 1] = ARCH .. foot.coat
  for _, side in ipairs{"west", "east", "north", "south"} do LEGS[#LEGS + 1] = ARCH .. foot.coat .. "-leg-" .. side end
end

return function(say, expect, lab_surface)
  local s, moving, C = nil, {}, {}
  local function build(name, x, y, way, extra)
    local spec = {name = name, position = {x, y}, direction = way, force = "player", raise_built = true}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end
  -- Two legs, on the tiles where they should be, and no others near.
  local function legs(x, y, along_y, foot, what)
    local all = s.find_entities_filtered{name = LEGS, position = {x, y}, radius = 3}
    expect(#all == 2, what, "two legs", #all)
    for i, side in ipairs(along_y and {"north", "south"} or {"west", "east"}) do
      local way = i == 1 and -1.5 or 1.5
      local at = {x + (along_y and 0 or way), y + (along_y and way or 0)}
      expect(s.count_entities_filtered{name = ARCH .. (foot or "") .. "-leg-" .. side, position = at} == 1, what, side, "leg in its place")
    end
  end
  local function no_legs(x, y, what)
    local left = s.count_entities_filtered{name = LEGS, position = {x, y}, radius = 3}
    expect(left == 0, what, "no legs left", left)
  end
  local function foot_at(x, y)
    return s.find_entities_filtered{name = ARCHES, position = {x, y}, limit = 1}[1] or s.find_entities_filtered{ghost_name = ARCHES, position = {x, y}, limit = 1}[1]
  end
  local function is(x, y, foot, what)
    local arch = foot_at(x, y)
    local got = arch and (arch.type == "entity-ghost" and arch.ghost_name or arch.name)
    expect(got == ARCH .. foot, what, "expected", ARCH .. foot, "got", got)
    return arch
  end

  return {["hedge-arch"] =
  {
    function()
      s = lab_surface("hedge-arch")
      expect(not game.forces.player.recipes[ARCH].enabled, "waits for its step") -- tested in steps
      local N, E = D.north, D.east
      -- What moves, where its arch stands, and whether it gets through.
      for i, v in ipairs{{"character", 0, true}, {"character", -1.5, false}, {"car", 0, true}, {"tank", 0, true}, {"solarpunk-solar-rover", 0, true}, {"small-biter", 0, true},
                         {"car", 1.5, false}} do
        local x = -60 + 10 * i
        build(ARCH, x, 0.5)
        local one = s.create_entity{name = v[1], position = {x + v[2], 5}, direction = N, force = v[1] == "small-biter" and "enemy" or "player"}
        moving[#moving + 1] = {what = one, kind = v[1], leg = x + v[2], passes = v[3]}
        if v[1] == "small-biter" then
          one.commandable.set_command{type = defines.command.go_to_location, destination = {x, -6}, distraction = defines.distraction.none}
        end
      end
      build(ARCH, 30.5, 0, E)
      C.east = s.create_entity{name = "character", position = {27, 0}, force = "player"}
      C.near = 9
      return 1
    end,
    function()
      C.t = (C.t or 0) + 1
      for _, m in ipairs(moving) do
        if m.what.valid and not m.through then
          if m.kind == "character" then
            m.what.walking_state = {walking = true, direction = D.north}
            -- Characters slide round what they bump into, so a solid leg is one nobody is ever inside.
            if not m.passes then C.near = math.min(C.near, math.max(math.abs(m.what.position.x - m.leg), math.abs(m.what.position.y - 0.5))) end
          elseif m.kind ~= "small-biter" and (m.passes or C.t == 1) then m.what.speed = 0.12 end
          m.through = m.what.position.y < -2
        end
      end
      C.east.walking_state = {walking = true, direction = D.east}
      return 1, C.t < 260
    end,
    function()
      for _, m in ipairs(moving) do
        if m.kind == "character" and not m.passes then expect(C.near > 0.5, "a leg stops a person", C.near)
        else expect((m.through or false) == m.passes, m.kind, "gets through:", m.passes, "at", m.what.valid and serpent.line(m.what.position)) end
      end
      expect(C.east.position.x > 33, "through a turned arch", C.east.position.x)
      expect(not s.can_place_entity{name = "wooden-chest", position = {-49.5, 0.5}, force = "player", build_check_type = defines.build_check_type.manual},
        "nothing is built in the way through")

      -- However it comes, it has its legs.
      for i, foot in ipairs(styles.feet) do
        local arch = build(ARCH .. foot.coat, 10 * i, 20.5) legs(10 * i, 20.5, false, foot.coat, foot.name)
        local items = arch.prototype.items_to_place_this
        expect(#items == 1 and items[1].name == ARCH, foot.name, "is placed by the arch")
        expect(arch.prototype.mineable_properties.products[1].name == ARCH, foot.name, "gives the arch")
      end
      build(ARCH, 40.5, 20, D.east) legs(40.5, 20, true, "", "turned")
      build(ARCH, 50, 20.5, D.south) legs(50, 20.5, false, "", "south")
      local ghost = s.create_entity{name = "entity-ghost", inner_name = ARCH, position = {60, 20.5}, force = "player"}
      no_legs(60, 20.5, "a ghost")
      ghost.revive{raise_revive = true} legs(60, 20.5, false, "", "a ghost once built")

      -- A blueprint holds the arch and the hedge, no legs, and turns.
      build(HEDGE, 7.5, 20.5) build(HEDGE, 12.5, 20.5)
      local stack = game.create_inventory(2)
      stack[1].set_stack("blueprint")
      stack[1].create_blueprint{surface = s, force = "player", area = {{7, 19}, {13, 22}}}
      local cost = {}
      for _, item in pairs(stack[1].cost_to_build) do cost[item.name] = item.count end
      expect(cost[ARCH] == 1 and cost[HEDGE] == 2 and table_size(cost) == 2, "a blueprint costs an arch and two hedges", serpent.line(cost))
      for _, new in pairs(stack[1].build_blueprint{surface = s, force = "player", position = {80.5, 20}, direction = D.east, build_mode = defines.build_mode.forced}) do
        new.revive{raise_revive = true}
      end
      local copy = s.find_entities_filtered{name = ARCH, area = {{75, 14}, {86, 26}}}[1]
      expect(copy, "a turned copy") if copy then legs(copy.position.x, copy.position.y, true, "", "a turned copy") end

      -- Copied with its land, moved, turned.
      s.clone_area{source_area = {{7, 18}, {13, 23}}, destination_area = {{7, 38}, {13, 43}}}
      legs(10, 40.5, false, "", "a clone")
      local moved = build(ARCH, 30, 40.5)
      moved.teleport({30, 45.5}, nil, true)
      legs(30, 45.5, false, "", "moved") no_legs(30, 40.5, "moved")

      -- Another foot built over it, as a forced blueprint does.
      build(ARCH, 70, 40.5) build(ARCH .. "-stone", 70, 40.5, nil, {fast_replace = true, spill = false})
      expect(s.count_entities_filtered{name = ARCHES, position = {70, 40.5}} == 1, "one takes the other's place")

      -- It goes with its legs, and falls when one is destroyed.
      C.mined, C.killed, C.broken = build(ARCH, 0, 60.5), build(ARCH, 10, 60.5), build(ARCH .. "-stone", 20, 60.5)
      C.mined.mine{inventory = stack}
      expect(stack.get_item_count(ARCH) == 1, "mined, it gives an arch")
      C.killed.die()
      s.find_entities_filtered{name = LEGS, position = {18.5, 60.5}}[1].die()
      stack.destroy()
      return 5
    end,
    function()
      no_legs(0, 60.5, "mined") no_legs(10, 60.5, "destroyed") no_legs(20, 60.5, "a leg destroyed")
      legs(70, 40.5, false, "-stone", "built over another")
      expect(not C.broken.valid, "it falls with its leg")
      for _, x in ipairs{10, 20} do expect(s.count_entities_filtered{name = ARCH .. "-remnants", position = {x, 60.5}, radius = 2} == 1, "its wreck") end
      expect(s.count_entities_filtered{name = LEGS} == 2 * s.count_entities_filtered{name = ARCHES}, "two legs for every arch",
        s.count_entities_filtered{name = LEGS}, s.count_entities_filtered{name = ARCHES})
      return 1
    end,

    function()
      local player = game.players[1]
      expect(player, "a player") if not player then return end
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({62.5, 83.5}, s)
      if not player.character then player.create_character() end
      player.clear_cursor()
      local function press(which, entity)
        player.selected = entity
        expect(player.selected == entity, "selected", entity and entity.name)
        hedge.events[HEDGE .. "-" .. which]{player_index = player.index}
      end
      local function hedge_at(x, y) return s.find_entities_filtered{type = "wall", position = {x, y}}[1] end
      local function hedges(name) for _, x in ipairs{57.5, 58.5, 63.5, 64.5} do expect(hedge_at(x, 80.5).name == name, x, "expected", name, "got", hedge_at(x, 80.5).name) end end

      -- Hedge, arch, hedge: one run. The script here is a second copy with a memory of its own, so the mod takes the old legs away
      -- a tick later.
      storage.hedge_arches = {sets = {}, owners = {}}
      C.player, C.press, C.hedges, C.hedge_at = player, press, hedges, hedge_at
      for _, x in ipairs{57.5, 58.5, 63.5, 64.5} do build(HEDGE, x, 80.5) end
      build(ARCH, 61, 80.5)
      expect(hedge_at(58.5, 80.5).wall_neighbours.east == hedge_at(59.5, 80.5), "the hedge joins a leg")
      press("restyle-run", hedge_at(57.5, 80.5))
      hedges(HEDGE .. "-cloud") is(61, 80.5, "", "a shape leaves the arch")
      foot_at(61, 80.5).damage(20, "enemy", "physical")
      press("foot-run", hedge_at(57.5, 80.5))
      hedges(HEDGE .. "-cloud-stone")
      local arch = is(61, 80.5, "-stone", "a foot changes the arch with the hedge")
      expect(math.abs(arch.health - 30) < 0.5, "and keeps the damage", arch.health)
      return 2
    end,
    function()
      if not C.player then return end
      legs(61, 80.5, false, "-stone", "another foot")
      C.press("foot-one", foot_at(61, 80.5))
      is(61, 80.5, "-grown", "one piece") C.hedges(HEDGE .. "-cloud-stone")
      return 2
    end,
    function()
      if not C.player then return end
      legs(61, 80.5, false, "-grown", "one piece")
      C.press("foot-run", foot_at(61, 80.5)) -- from the arch: the last foot, so the first again
      is(61, 80.5, "", "pointed at the arch") C.hedges(HEDGE .. "-cloud")
      C.press("restyle-run", foot_at(61, 80.5)) -- R turns an arch, and is none of the hedge's business
      C.hedges(HEDGE .. "-cloud")
      s.create_entity{name = "entity-ghost", inner_name = ARCH, position = {67, 80.5}, force = "player"}
      C.press("foot-run", C.hedge_at(64.5, 80.5))
      expect(is(67, 80.5, "-stone", "a ghost of an arch").type == "entity-ghost", "stays a ghost")

      -- Placed by hand: each takes the foot of the other.
      local player = C.player
      player.cursor_stack.set_stack{name = ARCH, count = 20}
      build(HEDGE .. "-stilts-grown", 56.5, 86.5)
      player.build_from_cursor{position = {59, 86.5}}
      player.build_from_cursor{position = {68, 86.5}}
      is(68, 86.5, "", "with nothing beside it")
      player.cursor_stack.set_stack{name = HEDGE, count = 20}
      player.build_from_cursor{position = {61.5, 86.5}}
      expect(C.hedge_at(61.5, 86.5).name == HEDGE .. "-grown", "a hedge beside an arch", C.hedge_at(61.5, 86.5).name)
      player.clear_cursor()
      local arch = is(59, 86.5, "-grown", "an arch beside a hedge")
      expect(arch.rotate{by_player = player}, "it turns")
      return 2
    end,
    function()
      if not C.player then return end
      legs(59, 86.5, false, "-grown", "placed by hand and turned half round")
      foot_at(59, 86.5).die()
      return 2
    end,
    function()
      if not C.player then return end
      no_legs(59, 86.5, "placed by hand, then destroyed")
      -- A better one built over the old by hand. It keeps the foot, also with a hedge beside it that has another.
      if not prototypes.quality["legendary"] then return end
      C.better = {{60, 100.5, "", D.north}, {70.5, 100, "", D.east}, {80, 100.5, "-stone", D.north}, {90, 100.5, "-stone", D.north}}
      build(HEDGE, 87.5, 100.5)
      for _, b in ipairs(C.better) do build(ARCH .. b[3], b[1], b[2], b[4]).damage(25, "enemy", "physical") end
      return 2
    end,
    function()
      if not C.better then return end
      for _, b in ipairs(C.better) do
        C.player.teleport({b[1], b[2] + 4}, s)
        C.player.cursor_stack.set_stack{name = ARCH, count = 1, quality = "legendary"}
        expect(C.player.can_build_from_cursor{position = {b[1], b[2]}, direction = b[4]}, "a better arch can be built over", b[3], "at", b[1])
        C.player.build_from_cursor{position = {b[1], b[2]}, direction = b[4]}
        C.player.clear_cursor()
      end
      return 2
    end,
    function()
      for _, b in ipairs(C.better or {}) do
        local arch = is(b[1], b[2], b[3], "a better arch")
        expect(arch.quality.name == "legendary" and arch.direction == b[4], "is in its place", arch.quality.name, arch.direction)
        legs(b[1], b[2], b[4] == D.east, b[3], "a better arch")
        for _, leg in pairs(s.find_entities_filtered{name = LEGS, position = {b[1], b[2]}, radius = 3}) do
          expect(leg.quality.name == "legendary", "with better legs", leg.quality.name)
        end
        expect(not s.can_place_entity{name = "character", position = b[4] == D.east and {b[1], b[2] + 1.5} or {b[1] + 1.5, b[2]}}, "that stop people")
        for _, name in ipairs{"transport-belt", "wooden-chest", "stone-wall", "straight-rail", HEDGE} do
          expect(not s.can_place_entity{name = name, position = b[4] == D.east and {b[1], b[2] + 1.5} or {b[1] + 1.5, b[2]}, force = "player",
            build_check_type = defines.build_check_type.manual}, "and nothing is built on a leg", name)
        end
      end
      return 1
    end,
  }}
end
