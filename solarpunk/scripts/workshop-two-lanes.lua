-- The first abandoned workshop: a ring of belts that carries iron ore and copper ore side by side and sorts them without a
-- single filter. An underground belt whose entrance is fed from the side takes only the half of the belt that reaches its
-- open end, so behind a splitter one entrance takes the iron and the other the copper, and each runs back to its own chest.
-- One belt in front of the splitter is missing.
--
-- Everything stands on one chunk, measured in tiles from its middle. Each letter of `ground` is a tile: a floor or garden
-- (`tiles`), "," natural ground that is cleared of trees, "." natural ground that is left alone.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local CLUTTER = require("prototypes.base.clutter-looks")

local parts = {}
local function put(name, x, y, direction, more)
  local part = {name = name, position = {x, y}, direction = direction}
  for key, value in pairs(more or {}) do part[key] = value end
  parts[#parts + 1] = part
end
local function belts(from, to, y, direction)
  for x = from, to do put("transport-belt", x, y, direction) end
end
local function retired(machine, x, y, direction) put("solarpunk-retired-" .. machine, x, y, direction) end
local function clutter(look, side, x, y)
  for place, name in ipairs(CLUTTER.names) do
    if name == look then put("solarpunk-garden-clutter", x, y, nil, {variation = (place - 1) * CLUTTER.sides + side}) end
  end
end

-- The iron takes the upper half of the ring, the copper the lower one.
put("wooden-chest", -6.5, -1.5, nil, {goods = {name = "iron-ore", count = 100}})
put("wooden-chest", -6.5, 2.5, nil, {goods = {name = "copper-ore", count = 100}})
put("inserter", -6.5, -0.5, NORTH) -- the side it takes from
put("inserter", -6.5, 1.5, SOUTH)
belts(-6.5, 0.5, 0.5, EAST) -- the next one, at 1.5, is missing
put("splitter", 2.5, 1, EAST)
put("transport-belt", 3.5, 0.5, EAST)
put("transport-belt", 3.5, 1.5, EAST)
put("underground-belt", 4.5, 0.5, NORTH, {type = "input"})
put("underground-belt", 4.5, -2.5, NORTH, {type = "output"})
put("underground-belt", 4.5, 1.5, SOUTH, {type = "input"})
put("underground-belt", 4.5, 3.5, SOUTH, {type = "output"})
belts(-6.5, 4.5, -3.5, WEST)
belts(-6.5, 4.5, 4.5, WEST)
put("inserter", -6.5, -2.5, NORTH)
put("inserter", -6.5, 3.5, SOUTH)

-- What still gives it power, day and night: one of the three panels works.
put("solarpunk-old-solar-panel", -10.5, 0.5)
put("accumulator", -9, 3)
put("solarpunk-lamp-post-pole", -7.5, 0.5)

-- What no longer works.
retired("assembling-machine-1", -2.5, -1.5)
retired("lab", -2.5, 2.5)
retired("electric-mining-drill", -4.5, -6.5)
retired("burner-mining-drill", -9, 7)
retired("stone-furnace", 1, -6)
retired("stone-furnace", 3, -6)
retired("car", 10, 6, EAST)
retired("solar-panel", -10.5, -3.5)
retired("solar-panel", -11.5, 4.5)

-- Somebody's things.
put("solarpunk-timber-bench", 9, -1.5, SOUTH)
clutter("tea", 1, 10.5, -1.5)
clutter("boots", 2, 7.5, -1.5)
clutter("chess", 1, 9.5, 0.5)
clutter("can", 1, -8.5, -2.5)
clutter("inserter", 3, 6.5, 5.5)
for _, at in ipairs({{-1.5, 8.5}, {-0.5, 8.5}, {0.5, 8.5}, {3.5, 8.5}, {4.5, 8.5}, {5.5, 8.5}, {6.5, 8.5}, {12.5, -4.5}, {12.5, -3.5}, {12.5, -2.5}, {12.5, 1.5}, {12.5, 2.5}}) do
  put("solarpunk-timber-fence", at[1], at[2])
end

-- A blank board. It points to the next workshop once this one runs.
put("solarpunk-timber-signpost-white-btop-s", 7.5, 1.5)

-- What the place has grown.
put("tree-02", 9.5, -5.2)
put("tree-04", -11.8, -6.6)
put("tree-08", -11.8, 8.6)
put("tree-02", 13, 4.8)
put("dead-grey-trunk", -8.5, -7.5)
put("dead-dry-hairy-tree", 11.5, -8)

-- The missing belt lies beside its place.
put("transport-belt-remnants", 1.1, 1.8, SOUTH)
put("small-electric-pole-remnants", 7.5, 3.5)
put("inserter-remnants", 6.5, -4.5, EAST)

return
{
  name = "two-lanes",
  tiles =
  {
    o = "solarpunk-overgrown-concrete", g = "solarpunk-garden-grass", m = "solarpunk-flower-meadow",
    c = "solarpunk-cottage-garden", f = "solarpunk-flower-garden", n = "grass-1", -- round every garden: that one would end in squares as it grows
  },
  left = -13, top = -10, -- where the first letter lies
  ground =
  {
    "...........nn..............", -- -10
    ".....nnnnnnnnn..nnnnn......", -- -9
    "....nnoonnnnnnnnnnmgnnn,...", -- -8
    "...nnoooononnoooonnmggnn...", -- -7
    "..nnnnoooonoooonooncgggnn..", -- -6
    "..ngnnoooooooooooonncggnn,.", -- -5
    "..ngnoooooooooooooongcmn,,.", -- -4
    "..nmnoooonooooooooongmmnn,.", -- -3
    ".nncnnooooooooonooonnnnnnn.", -- -2
    "nnggmnnnoooooooooonnnooonnn", -- -1
    "nggmcfnooooooonoooonooonnnn", -- 0
    "ncgmfcnoooooooooooonnnnngn,", -- 1
    "nncgcnnoooooooonoooooncgmn,", -- 2
    ".nncnnoooonooooooooonngggn.", -- 3
    "..ngnoooooooooooooonngmggn.", -- 4
    "..nmnnooooonoooooonncggmgn.", -- 5
    "..nnnnoonnooonnnoongmgggnn.", -- 6
    ".nnnoooonnnnnngnnnnggnnnn..", -- 7
    "..nnnnnnnnnnnnmgnnnnnn.....", -- 8
    ".....nnnnn...nnnn..........", -- 9
  },
  parts = parts,
  signpost = {7.5, 1.5},
  -- The two ways home. It works again once ore is on both.
  proof = {{{-7, -4}, {5, -3}}, {{-7, 4}, {5, 5}}},
}
