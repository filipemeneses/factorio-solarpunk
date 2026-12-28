-- The half-moon: it greens the bare ground round it from the inside out and nothing else, keeps its place in that work when it is turned,
-- cloned or moved, leaves the green for good, and is no obstacle. Upgrades: see upgrades.
return function(say, expect, lab_surface)
  local NAME, REACH = "solarpunk-half-moon", 5.5
  local THIRD = 10 * 3600 -- of the 30 minutes that one takes
  local N, E, S = defines.direction.north, defines.direction.east, defines.direction.south
  local GRASS, SOIL = {"grass-1", "grass-2", "grass-3", "grass-4"}, {"dirt-4", "dirt-6"}
  local s, C

  local function fill(name, x, y, r)
    local tiles = {}
    for dx = -r, r - 1 do for dy = -r, r - 1 do tiles[#tiles + 1] = {name = name, position = {x + dx, y + dy}} end end
    s.set_tiles(tiles)
  end
  local function put(x, y, direction)
    return assert(s.create_entity{name = NAME, position = {x, y}, direction = direction, force = "player", raise_built = true}, NAME)
  end
  local function area(at) return {{at[1] - 9, at[2] - 9}, {at[1] + 9, at[2] + 9}} end
  local function count(names, at) return s.count_tiles_filtered{name = names, area = area(at)} end
  local function far(names, at) -- the mean distance, and the largest
    local sum, most, all = 0, 0, s.find_tiles_filtered{name = names, area = area(at)}
    for _, tile in pairs(all) do
      local d = math.sqrt((tile.position.x + 0.5 - at[1]) ^ 2 + (tile.position.y + 0.5 - at[2]) ^ 2)
      sum, most = sum + d, math.max(most, d)
    end
    return sum / math.max(1, #all), most
  end
  local function growth(entity) -- the picture of what grows on it
    local found = {}
    for _, o in pairs(rendering.get_all_objects("solarpunk")) do
      if o.type == "sprite" and o.target.entity == entity then found[#found + 1] = o.sprite end
    end
    expect(#found <= 1, "one picture at most", #found)
    return found[1]
  end

  -- Each on sand of its own, 20 tiles apart. What happens to it: see the steps.
  local AT = {plain = {0, 0}, east = {20, 0}, mixed = {40, 0}, mined = {0, 20}, cloned = {20, 20}, moved = {40, 20}, turned = {0, 40}}

  local tests = {["half-moon"] = {
    function()
      s, C = lab_surface("half-moon"), {}
      for _, at in pairs(AT) do fill("sand-1", at[1], at[2], 9) end
      -- On the mixed ground: a path over sand, gardens, water, red desert and dry soil.
      fill("stone-path", 43, 3, 1)
      fill("solarpunk-garden-grass", 37, 3, 1)
      fill("water", 37, -3, 1)
      fill("red-desert-1", 43, -3, 1)
      fill("dry-dirt", 40, 4, 1)
      -- Pebbles and shrubs lie where the half-moons come, and beside them.
      local wild = {}
      for _, x in pairs({-1.5, -0.5, 0.5, 1.5, 4.5}) do wild[#wild + 1] = {name = "red-desert-bush", position = {x, 0.5}, amount = 1} end
      s.create_decoratives{check_collision = false, decoratives = wild}
      expect(#s.find_decoratives_filtered{area = area(AT.plain), name = "red-desert-bush"} == 5, "five shrubs")
      for name, at in pairs(AT) do C[name] = put(at[1], at[2], name == "east" and E or name == "mixed" and S or N) end
      for name, at in pairs(AT) do
        expect(count(GRASS, at) + count(SOIL, at) == 0, name, "nothing is green at once")
        expect(not growth(C[name]), name, "is bare at first")
      end
      local left = s.find_decoratives_filtered{area = area(AT.plain), name = "red-desert-bush"}
      expect(#left == 1 and left[1].position.x == 4, "it is dug free of shrubs, and only there", #left, left[1] and left[1].position.x)
      return THIRD
    end,
    function()
      for name, at in pairs(AT) do
        local green, soil = count(GRASS, at), count(SOIL, at)
        say(name, "after 10 minutes: grass", green, "soil", soil, "mean distance", far(GRASS, at))
        if name ~= "mixed" then
          expect(green >= 20 and green <= 32 and soil == 8, name, "is a third done", green, soil)
          expect(far(GRASS, at) < 3 and far(SOIL, at) > far(GRASS, at), name, "greens from the inside out", far(GRASS, at), far(SOIL, at))
        end
      end
      expect(growth(C.plain) == NAME .. "-growth-1-north", "something grows on the bank", growth(C.plain))
      C.green = count(GRASS, AT.mined)
      C.mined.destroy()
      s.clone_area{source_area = area(AT.cloned), destination_area = {{51, 51}, {69, 69}}}
      C.moved.teleport({40, 24})
      script.raise_script_teleported{entity = C.moved, old_surface_index = s.index, old_position = {40, 20}}
      C.turned.rotate{by_player = game.players[1]} -- one that stands turns about, as everything does that is longer than wide
      expect(C.turned.direction == S, "it can be turned", C.turned.direction)
      return THIRD
    end,
    function()
      expect(growth(C.turned) == NAME .. "-growth-1-south", "what grows on it turns with it", growth(C.turned))
      expect(count(GRASS, AT.mined) == C.green and count(SOIL, AT.mined) == 8, "one that is gone greens nothing more, and leaves the green",
        count(GRASS, AT.mined), C.green)
      return THIRD + 600
    end,
    function()
      for name, at in pairs(AT) do
        if name ~= "mined" and name ~= "moved" then
          local green, soil = count(GRASS, at), count(SOIL, at)
          local _, most = far(GRASS, at)
          say(name, "after 30 minutes: grass", green, "soil", soil, "farthest", most)
          expect(soil == 0, name, "is done", soil)
          expect(most <= REACH, name, "keeps to its reach", most)
          if name ~= "mixed" then expect(green == 88, name, "greens 88 tiles", green) end
        end
      end
      expect(growth(C.plain) == NAME .. "-growth-3-north", "the bank is overgrown", growth(C.plain))
      expect(growth(C.turned) == NAME .. "-growth-3-south", "on the turned one too", growth(C.turned))
      expect(#s.find_decoratives_filtered{area = area(AT.plain), name = {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-bush-mini", "brown-hairy-grass"}} > 3,
        "tufts come up")
      -- Everything that is no bare ground stays, and a floor has grass under it.
      local at = AT.mixed
      expect(count("stone-path", at) == 4 and count("solarpunk-garden-grass", at) == 4 and count("water", at) == 4, "floors, gardens and water stay",
        count("stone-path", at), count("solarpunk-garden-grass", at), count("water", at))
      expect(count({"red-desert-1", "dry-dirt"}, at) == 0, "red desert and dry soil green as well", count({"red-desert-1", "dry-dirt"}, at))
      local under = s.get_hidden_tile({42, 2})
      expect(under and under:find("^grass"), "there is grass under the path", under)
      -- The clone goes on where the first one was: it is done at the same time.
      expect(s.count_tiles_filtered{name = GRASS, area = {{51, 51}, {69, 69}}} == 88, "the clone is done as well",
        s.count_tiles_filtered{name = GRASS, area = {{51, 51}, {69, 69}}})
      C.green = count(GRASS, AT.plain)
      return THIRD + 600
    end,
    function()
      expect(s.count_tiles_filtered{name = GRASS, position = {40, 24}, radius = REACH - 0.5} >= 75, "the moved one greens all of its new place",
        s.count_tiles_filtered{name = GRASS, position = {40, 24}, radius = REACH - 0.5})
      expect(count(GRASS, AT.plain) == C.green, "a finished one greens nothing more")
      -- In nobody's way: a character crosses it and a car stands on it, but no building does.
      C.walker = s.create_entity{name = "character", position = {-6, 0}, force = "player"}
      C.control = s.create_entity{name = "character", position = {-6, 10}, force = "player"}
      for _, c in pairs{C.walker, C.control} do c.walking_state = {walking = true, direction = E} end
      expect(s.can_place_entity{name = "car", position = {20, 0}, force = "player"}, "a car goes over it")
      expect(not s.can_place_entity{name = "wooden-chest", position = {20.5, 0.5}, force = "player"}, "no chest on it")
      expect(not s.can_place_entity{name = NAME, position = {40, 23}, force = "player"}, "nor another half-moon")
      expect(not s.can_place_entity{name = NAME, position = {37, -3}, force = "player", build_check_type = defines.build_check_type.manual}, "nor one on water")
      return 100
    end,
    function()
      expect(math.abs(C.walker.position.x - C.control.position.x) < 1 and C.walker.position.x > 4, "it stops nobody", C.walker.position.x, C.control.position.x)
      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = false, [1000] = true, [2000] = false, [4000] = false}) do
          s.set_property("pressure", pressure)
          expect(s.can_place_entity{name = NAME, position = {-30, -30}, force = "player", build_check_type = defines.build_check_type.manual} == allowed, "at", pressure, "hPa")
        end
      end
      C.plain.destroy()
      expect(count(GRASS, AT.plain) == C.green, "the green stays for good")
    end,
  }}
  return tests
end
