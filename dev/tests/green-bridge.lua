-- The green bridge: trains and people pass under it both ways and its ends are solid, what may stand under it and what sends it back, and its
-- hidden ends however it is built, turned, moved, copied, upgraded or destroyed.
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

  return {["green-bridge"] = {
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
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = BRIDGE, position = {0, -70}, force = "player", build_check_type = defines.build_check_type.manual} == allowed, "at", pressure, "hPa")
        end
      end
    end,
  }}
end
