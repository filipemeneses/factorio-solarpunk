-- The green bridge: trains and people pass under it both ways and its ends are solid, what may stand under it and what sends it back, that no elevated
-- track runs through it, and its hidden ends however it is built, turned, moved, copied, upgraded or destroyed.
return function(say, expect, lab_surface)
  local BRIDGE, END = "solarpunk-green-bridge", "solarpunk-green-bridge-end-"
  local ENDS = {END .. "west", END .. "east", END .. "north", END .. "south"}
  local N, E, S = defines.direction.north, defines.direction.east, defines.direction.south
  local s, C

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end
  local function ends(x, y, r)
    r = r or 7
    local all = {}
    for _, one in pairs(s.find_entities_filtered{area = {{x - r, y - r}, {x + r, y + r}}, name = ENDS}) do all[#all + 1] = one.name:sub(#END + 1) end
    table.sort(all)
    return table.concat(all, " ")
  end
  local function hand(x, y, direction)
    local player = game.players[1]
    player.teleport({x, y + 9}, s)
    player.clear_cursor()
    player.cursor_stack.set_stack{name = BRIDGE, count = 1}
    player.build_from_cursor{position = {x, y}, direction = direction or N}
    local stands = s.find_entities_filtered{name = BRIDGE, position = {x, y}, radius = 1}[1]
    local left = player.cursor_stack.valid_for_read and player.cursor_stack.count or 0
    left = left + player.get_main_inventory().get_item_count(BRIDGE)
    player.clear_cursor()
    player.get_main_inventory().remove{name = BRIDGE, count = 10}
    return stands, left
  end

  local function meadow(x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
    s.set_tiles(tiles)
  end
  -- The deer that are on their way now: where each is, and what it does.
  local function deer()
    local all = {}
    for _, one in pairs(rendering.get_all_objects("solarpunk")) do
      if one.type == "animation" and one.animation:find("^solarpunk%-roe%-deer") then
        all[#all + 1] = {x = one.target.position.x, y = one.target.position.y, clip = one.animation:sub(20), alpha = one.color.a, layer = one.render_layer}
      end
    end
    return all
  end

  return {["roe-deer"] = {
    function()
      s, C = lab_surface("deer"), {seen = {}, high = 0}
      C.east, C.north = put(BRIDGE, 0, 0), put(BRIDGE, 60, 0, {direction = E})
      remote.call("solarpunk-ambient-life", "deer", C.east, 2)
      remote.call("solarpunk-ambient-life", "deer", C.north, 1)
      expect(#deer() == 2 and deer()[1].alpha < 0.1, "deer come out of the grass", #deer())
      C.start = game.tick
      return 1
    end,
    function()
      for _, one in pairs(deer()) do
        C.seen[one.clip] = true
        if (one.layer == "wires") == (one.clip:find("^ground") ~= nil) then C.hidden = one.clip .. " on " .. one.layer end
        if one.x < 30 then C.high = math.max(C.high, -one.y) end
      end
      if #deer() > 0 and game.tick < C.start + 2000 then return 5, true end
      local t = game.tick - C.start
      expect(t > 700 and t < 1300, "over in ten to twenty seconds", t)
      expect(C.high > 1.5 and C.high < 3.7, "it walks over the top", C.high) -- 2.6 up, and the trail wanders up to one to each side
      expect(not C.hidden, "on the bridge it is drawn over the meadow, and beside it among the trees", C.hidden)
      for _, clip in pairs{"ground-2", "ground-1", "flat-2", "up-2", "down-2", "stand-2", "flat-1", "up-1", "down-1"} do expect(C.seen[clip], "it was seen in", clip) end
      expect((C.seen["turn-1"] and C.seen["stand-2"] or C.seen["turn-4"] and C.seen["stand-4"]) and not C.seen["stand-1"], "going north it turns and stands side-on")
      -- One that is startled hurries, and one whose bridge goes is gone too.
      remote.call("solarpunk-ambient-life", "deer", C.east, 4)
      C.someone = put("character", 0, 4)
      C.start = game.tick
      return 340
    end,
    function()
      expect(#deer() == 0, "it hurries away from people", #deer())
      C.someone.destroy()
      remote.call("solarpunk-ambient-life", "deer", C.east, 4)
      C.east.destroy()
      return 4
    end,
    function()
      expect(#deer() == 0, "it goes with its bridge", #deer())
      -- By itself, where someone looks: by day, in clean air, with nobody near and both feet free and on grass.
      meadow(50, -12, 70, 56) meadow(90, 28, 110, 52)
      s.freeze_daytime, s.daytime = true, 0
      remote.call("solarpunk-ambient-life", "watch", s.name, {60, 10})
      C.start = game.tick
      return 5
    end,
    function()
      if #deer() == 0 and game.tick < C.start + 7200 then return 5, true end
      expect(#deer() == 1, "one comes by itself", (game.tick - C.start) / 60, "seconds")
      return 1300
    end,
    function()
      expect(#deer() == 0, "and none follows at once")
      -- A second bridge with a chest at one foot, a third in dirty air, a fourth on bare ground.
      C.north.destroy()
      put(BRIDGE, 60, 40, {direction = E})
      put("iron-chest", 60.5, 48.5)
      put(BRIDGE, 100, 40)
      put(BRIDGE, 80, 40)
      s.pollute({100, 40}, 1e5)
      remote.call("solarpunk-ambient-life", "watch", s.name, {80, 40})
      C.start = game.tick
      return 5
    end,
    function()
      if #deer() == 0 and game.tick < C.start + 3600 then return 5, true end
      expect(#deer() == 0, "none where its way is blocked, the air is dirty or no grass grows", #deer())
      remote.call("solarpunk-ambient-life", "watch")
    end,
  }, ["green-bridge"] = {
    function()
      s, C = lab_surface("green-bridge"), {}
      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      if not player.character then player.create_character() end
      -- Two tracks under one bridge, and one under one that runs the other way. A train drives through each, beside a signal.
      for y = -39, 39, 2 do for _, x in pairs{-3, 1} do put("straight-rail", x, y, {direction = N}) end end
      for x = 61, 139, 2 do put("straight-rail", x, 1, {direction = E}) end
      C.across, C.along = put(BRIDGE, 0, 0), put(BRIDGE, 100, 0, {direction = E})
      expect(ends(0, 0) == "east west" and ends(100, 0) == "north south", "each has its two ends", ends(0, 0), ends(100, 0))
      put("rail-signal", 3.5, 0.5, {direction = N})
      expect(s.can_place_entity{name = "transport-belt", position = {-0.5, 1.5}, force = "player"}, "a belt goes under it")
      expect(s.can_place_entity{name = "straight-rail", position = {99, -1}, direction = E, force = "player"}, "rails go under it afterwards too")
      expect(not s.can_place_entity{name = "transport-belt", position = {5.5, 0.5}, force = "player"}, "nothing in its ends")
      expect(not s.can_place_entity{name = "solarpunk-timber-canopy", position = {0.5, 1.5}, force = "player"}, "nor a canopy under it")
      -- Elevated tracks and their ramps go round it: each fits on the free ground, and only those beside it once it stands there. An elevated rail
      -- fits only where it goes on from supported ones, so a track leads up to each place. For the bridge that lies the other way, x and y change places.
      if script.active_mods["elevated-rails"] then
        local RAIL, RAMP, W = "elevated-straight-rail", "rail-ramp", defines.direction.west
        local TURNED = {[N] = E, [E] = N, [S] = W}
        local through = {{RAIL, 1, 3, N}, {RAIL, -7, 1, E}, {RAMP, -1, -6, N}, {RAMP, -1, -6, S}}
        local beside = {{RAIL, 9, 3, N}, {RAIL, -7, 5, E}, {RAIL, -7, -5, E}, {RAMP, -1, -12, N}, {RAMP, -1, -12, S}}
        for middle, way in pairs{[60] = N, [120] = E} do
          local function spot(x, y, direction)
            if way == E then x, y, direction = y, x, TURNED[direction] end
            return {middle + x, y - 70}, direction
          end
          local function stand(name, x, y, direction)
            local position, turned = spot(x, y, direction)
            return put(name, position[1], position[2], {direction = turned})
          end
          local function fits(one)
            local position, turned = spot(one[2], one[3], one[4])
            return s.can_place_entity{name = one[1], position = position, direction = turned, force = "player"}
          end
          local function bridge_fits() return s.can_place_entity{name = BRIDGE, position = {middle, -70}, direction = way, force = "player"} end
          for _, list in pairs{through, beside} do
            for _, one in pairs(list) do
              if one[1] == RAIL then -- the track that leads to it, from the south or the west
                local dx, dy = one[4] == E and -1 or 0, one[4] == N and 1 or 0
                for far = 2, 6, 2 do stand(RAIL, one[2] + dx * far, one[3] + dy * far, one[4]) end
                stand("rail-support", one[2] + dx * 7, one[3] + dy * 7, one[4])
              end
              expect(fits(one), "free ground takes", one[1], one[2], one[3], way)
            end
          end
          expect(bridge_fits(), "a bridge fits between elevated tracks", way)
          local bridge = put(BRIDGE, middle, -70, {direction = way})
          for _, one in pairs(through) do expect(not fits(one), "nothing elevated goes through it", one[1], one[2], one[3], way) end
          for _, one in pairs(beside) do expect(fits(one), "but beside it", one[1], one[2], one[3], way) end
          bridge.destroy()
          stand(RAIL, 1, 3, N)
          expect(not bridge_fits(), "nor does it go under a standing one", way)
        end
      end
      C.trains = {}
      for i, at in pairs{{1, 30, N}, {130, 1, E}} do
        local loco = put("locomotive", at[1], at[2], {direction = at[3]})
        loco.insert{name = "coal", count = 50}
        put("cargo-wagon", at[1] + (at[3] == E and 7 or 0), at[2] + (at[3] == N and 7 or 0), {direction = at[3]})
        loco.train.speed = i == 1 and 0.5 or -0.5
        C.trains[i] = loco
      end
      -- People: under it, and against an end.
      C.walkers = {}
      for i, at in pairs{{-0.5, 8, N}, {5.5, 8, N}, {92, -1, E}, {92, 5.5, E}} do
        C.walkers[i] = put("character", at[1], at[2])
        C.walkers[i].walking_state = {walking = true, direction = at[3]}
      end
      return 100
    end,
    function()
      expect(C.trains[1].position.y < 5 and C.trains[2].position.x < 105, "trains drive through", C.trains[1].position.y, C.trains[2].position.x)
      expect(C.across.health == 600 and C.along.health == 600, "and do it no harm")
      local w = C.walkers
      expect(w[1].position.y < 0 and w[3].position.x > 99, "people walk through", w[1].position.y, w[3].position.x)
      expect(not s.can_place_entity{name = "character", position = {5.5, 0}} and not s.can_place_entity{name = "character", position = {100, 5.5}}, "and not through its ends")
      for _, one in pairs(w) do if one.valid then one.destroy() end end

      -- By hand: on free ground, over rails, and with an end on something.
      local stands, left = hand(0, 60)
      expect(stands and left == 0 and ends(0, 60) == "east west", "placed by hand", stands, left, ends(0, 60))
      C.hand = stands
      put("iron-chest", 25.5, 61.5)
      stands, left = hand(20, 60)
      expect(not stands and left == 1 and ends(20, 60, 5) == "", "with an end on a chest it comes back", stands, left, ends(20, 60, 5))
      stands, left = hand(20, 60, E)
      expect(stands and left == 0, "the other way it fits", stands, left)
      s.set_tiles({{name = "water", position = {46, 60}}, {name = "water", position = {47, 60}}, {name = "water", position = {46, 61}}, {name = "water", position = {47, 61}}})
      expect(not s.can_place_entity{name = BRIDGE, position = {40, 60}, force = "player", build_check_type = defines.build_check_type.manual}, "no end on water")

      -- Somebody stands where an end comes down.
      local player = game.players[1]
      player.teleport({5.5, 100.5}, s)
      player.cursor_stack.set_stack{name = BRIDGE, count = 1}
      player.build_from_cursor{position = {0, 100}, direction = N}
      player.clear_cursor()
      expect(ends(0, 100) == "east west" and math.max(math.abs(player.position.x - 5.5) / 1.5, math.abs(player.position.y - 100) / 3) > 1, "whoever stands where an end comes down is moved aside",
        ends(0, 100), player.position.x, player.position.y)
      C.sleeper = put("character", -5.5, 120)
      put(BRIDGE, 0, 120)
      expect(math.max(math.abs(C.sleeper.position.x + 5.5) / 1.5, math.abs(C.sleeper.position.y - 120) / 3) > 1, "by robots too", C.sleeper.position.x, C.sleeper.position.y)

      -- Turned: the game turns a long building only halfway round, so its ends stay where they are.
      C.hand.rotate{by_player = game.players[1]}
      expect(C.hand.valid and C.hand.direction == S and ends(0, 60) == "east west", "turned, it keeps its ends", C.hand.direction, ends(0, 60))

      -- Copied, moved and shot at.
      C.clone = C.along.clone{position = {100, 60}}
      C.moved = put(BRIDGE, 60, 60)
      C.moved.teleport({60, 80})
      script.raise_script_teleported{entity = C.moved, old_surface_index = s.index, old_position = {60, 60}}
      C.shot = put(BRIDGE, 140, 60)
      s.find_entities_filtered{name = END .. "west", position = {134.5, 60}}[1].die()
      C.mined = put(BRIDGE, 170, 60)
      C.mined.mine{inventory = game.create_inventory(1)}
      return 2
    end,
    function()
      expect(ends(100, 60) == "north south" and ends(100, 0) == "north south", "a clone has ends of its own", ends(100, 60), ends(100, 0))
      expect(ends(60, 60) == "" and ends(60, 80) == "east west", "moved, its ends come along", ends(60, 60), ends(60, 80))
      expect(not C.shot.valid and ends(140, 60) == "", "without an end it falls", ends(140, 60))
      expect(s.count_entities_filtered{name = BRIDGE .. "-remnants", position = {140, 60}, radius = 3} == 1, "and leaves its remains")
      expect(ends(170, 60) == "", "mined, it leaves none", ends(170, 60))
      if script.active_mods["quality"] then -- a better one built over it by hand
        local player = game.players[1]
        player.teleport({60, 88}, s)
        player.cursor_stack.set_stack{name = BRIDGE, count = 1, quality = "legendary"}
        player.build_from_cursor{position = {60, 80}}
        local better = s.find_entities_filtered{name = BRIDGE, position = {60, 80}}[1]
        expect(better and better.quality.name == "legendary" and better.max_health == 1500 and ends(60, 80) == "east west", "a better one takes its place, with its ends",
          better and better.quality.name, ends(60, 80))
        local foot = s.find_entities_filtered{name = END .. "west", position = {54.5, 80}}[1]
        expect(foot and foot.quality.name == "legendary", "as good as itself", foot and foot.quality.name)
        player.clear_cursor()
      end
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = BRIDGE, position = {0, -70}, force = "player", build_check_type = defines.build_check_type.manual} == allowed, "at", pressure, "hPa")
        end
      end
    end,
  }}
end
