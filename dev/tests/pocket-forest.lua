-- Pocket forests: how close saplings have to stand, what comes up among them and how fast, on which ground, and what leaves woods alone.
-- (The script is loaded a second time, to time it.)
local again = require("__solarpunk__/scripts/pocket-forest")

return function(say, expect)
  local NAME, KIND = "solarpunk-sapling", "tree-04"
  local FLOOR, REST = "solarpunk-forest-floor", {"solarpunk-fern", "solarpunk-mossy-log", "solarpunk-wood-flowers", "solarpunk-wood-mushrooms"}
  local ALL = {FLOOR, table.unpack(REST)}
  local S, C

  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles, true)
  end
  local function sapling(x, y)
    local ghost = S.create_entity{name = "entity-ghost", inner_name = NAME, position = {x, y}, force = "player", tags = {solarpunk_tree = KIND}}
    ghost.revive{raise_revive = true}
  end
  -- Three rows of three, this many tiles apart.
  local function nine(x, y, apart, plant)
    for i = -1, 1 do for j = -1, 1 do (plant or sapling)(x + i * apart, y + j * apart) end end
  end
  local function wild(x, y) S.create_entity{name = KIND, position = {x, y}, force = "neutral", raise_built = true} end
  local function count(at, names)
    local found, far = 0, 0
    for _, one in pairs(S.find_decoratives_filtered{area = {{at[1] - 9, at[2] - 9}, {at[1] + 9, at[2] + 9}}, name = names or ALL}) do
      found = found + 1
      far = math.max(far, math.sqrt((one.position.x + 0.5 - at[1]) ^ 2 + (one.position.y + 0.5 - at[2]) ^ 2))
    end
    return found, far
  end

  -- Each 24 tiles from the next.
  local AT = {close = {-48.5, 0.5}, two = {-24.5, 0.5}, three = {0.5, 0.5}, eight = {24.5, 0.5}, wild = {48.5, 0.5}, late = {-48.5, 24.5},
    garden = {-24.5, 24.5}, half = {0.5, 24.5}, felled = {24.5, 24.5}, built = {48.5, 24.5}}
  local WOODS = {"close", "two", "late", "half", "felled", "built"}

  return {["pocket-forest"] = {
    function()
      S, C = game.surfaces.nauvis, {}
      S.request_to_generate_chunks({0, 0}, 4)
      S.force_generate_chunk_requests()
      fill("grass-1", -100, -100, 100, 100)
      for _, e in pairs(S.find_entities{{-100, -100}, {100, 100}}) do if e.type ~= "character" then e.destroy() end end
      S.destroy_decoratives{area = {{-100, -100}, {100, 100}}}
      fill("solarpunk-garden-grass", -32, 16, -16, 32)

      nine(AT.close[1], AT.close[2], 1) nine(AT.two[1], AT.two[2], 2) nine(AT.three[1], AT.three[2], 3)
      nine(AT.garden[1], AT.garden[2], 2) nine(AT.half[1] - 0.5, AT.half[2], 1.5) nine(AT.felled[1], AT.felled[2], 2) nine(AT.built[1], AT.built[2], 2)
      nine(AT.wild[1], AT.wild[2], 1, wild)
      for i = -1, 1 do for j = -1, 1 do if i < 1 or j < 1 then sapling(AT.eight[1] + i, AT.eight[2] + j) end end end
      S.create_entity{name = "dead-grey-trunk", position = {AT.eight[1] + 1, AT.eight[2] + 1}}
      sapling(AT.eight[1] + 9, AT.eight[2]) -- far enough
      S.create_entity{name = "dead-dry-hairy-tree", position = {AT.eight[1] - 1, AT.eight[2] + 9}}
      nine(AT.late[1], AT.late[2], 2, wild) -- stood there all the time
      fill("concrete", 1, 16, 9, 32) -- under the right of that wood
      expect(count(AT.late) == 0, "trees that stand make nothing by themselves")
      sapling(AT.late[1] + 1, AT.late[2] + 1)
      S.create_entity{name = "stone-furnace", position = {AT.built[1] + 1.5, AT.built[2] + 1.5}, force = "player"}
      for _, name in pairs(WOODS) do
        if name ~= "half" then expect(count(AT[name], FLOOR) == 1, name, "shows at once that it is a wood", count(AT[name], FLOOR)) end -- laying concrete sweeps away the leaves it touches
      end
      for _, name in pairs{"three", "eight", "wild", "garden"} do expect(count(AT[name]) == 0, name, "is no pocket forest", count(AT[name])) end
      return 5 * 3600
    end,
    function()
      for _, name in pairs{"two", "close"} do
        local floor, rest = count(AT[name], FLOOR), count(AT[name], REST)
        say(name, "after 5 minutes: floor", floor, "rest", rest)
        expect(floor > 3 and rest > 2, name, "is on its way", floor, rest)
      end
      expect(count(AT.two, "solarpunk-wood-flowers") < 6, "the flowers come last", count(AT.two, "solarpunk-wood-flowers"))
      for _, tree in pairs(S.find_entities_filtered{type = {"tree", "plant"}, area = {{16, 16}, {33, 33}}}) do tree.destroy() end
      C.felled = count(AT.felled, REST)
      return 5 * 3600 + 1900
    end,
    function()
      for _, name in pairs(WOODS) do
        local floor, rest = count(AT[name], FLOOR), count(AT[name], REST)
        local _, far = count(AT[name])
        say(name, "after 10 minutes: floor", floor, "rest", rest, "farthest", far)
        if name ~= "felled" and name ~= "half" then expect(floor >= 6 and rest >= 12, name, "is all up", floor, rest) end
        expect(far <= 6, name, "keeps to its reach", far) -- 4.6 tiles and the whole wood 0.8 to the south, rounded to tiles
      end
      expect(count(AT.felled, REST) == C.felled, "nothing more comes up where the trees were felled, and what was there stays", C.felled, count(AT.felled, REST))
      expect(count(AT.felled, FLOOR) == 0, "but for the floor, as the wood was still coming up", count(AT.felled, FLOOR))
      nine(AT.felled[1], AT.felled[2], 2)
      expect(count(AT.felled, FLOOR) == 1, "so new trees start a new wood", count(AT.felled, FLOOR))
      local on_floor = 0
      for _, one in pairs(S.find_decoratives_filtered{area = {{1, 16}, {9, 32}}, name = ALL}) do
        if S.get_tile(one.position.x, one.position.y).name == "concrete" then on_floor = on_floor + 1 end
      end
      expect(on_floor == 0, "none on concrete", on_floor)
      local furnace = S.find_entities_filtered{name = "stone-furnace"}[1].bounding_box
      expect(#S.find_decoratives_filtered{area = {{furnace.left_top.x + 0.4, furnace.left_top.y + 0.4}, {furnace.right_bottom.x - 0.4, furnace.right_bottom.y - 0.4}}, name = REST} == 0,
        "none under a furnace")
      for _, name in pairs{"three", "eight", "wild", "garden"} do expect(count(AT[name]) == 0, name, "is still no pocket forest") end
      C.all = count(AT.two)
      sapling(AT.two[1] + 1, AT.two[2] + 1) -- one more tree in a wood that is grown
      S.pollute({-24, 72}, 100000)
      nine(-24.5, 72.5, 2)
      return 2 * 1800 + 60
    end,
    function()
      expect(count({-24.5, 72.5}) <= 1, "nothing comes up in the worst air", count({-24.5, 72.5}))
      S.clear_pollution() -- it would drift over what follows
      -- Twenty by twenty saplings in one go, two tiles apart.
      local whole, ours, alone = helpers.create_profiler(), helpers.create_profiler(true), helpers.create_profiler(true)
      for x = 0, 19 do for y = 0, 19 do sapling(20.5 + x * 2, 50.5 + y * 2) end end
      whole.stop()
      ours.reset()
      for x = 0, 19 do for y = 0, 19 do again.planted(S, {x = 20.5 + x * 2, y = 50.5 + y * 2}) end end
      ours.stop()
      alone.reset()
      for _ = 1, 400 do again.planted(S, {x = -72.5, y = 72.5}) end
      alone.stop()
      log{"", "TEST: 400 saplings planted: ", whole, ", a second look at each: ", ours, ", 400 looks where nothing grows: ", alone}
      return 11 * 3600
    end,
    function()
      expect(count(AT.two) == C.all, "a wood that is up doesn't start again", C.all, count(AT.two))
      local empty = 0
      for x = 24, 56, 8 do for y = 54, 86, 8 do if #S.find_decoratives_filtered{area = {{x - 4, y - 4}, {x + 4, y + 4}}, name = ALL} < 5 then empty = empty + 1 end end end
      expect(empty == 0, "a large planting fills all over", empty)
    end,
  }}
end
