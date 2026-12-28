-- The second abandoned workshop: two rings of belts that cross in one single row, and never mix. An underground belt only
-- meets its own kind, so the yellow ones dive beneath the red ones and the red ones beneath the yellow. The red ring still
-- turns by itself, as belts need no power. The yellow one stands still: where it should dive the second time, a piece is missing.
--
-- Everything stands on one chunk, measured in tiles from its middle. Each letter of `ground` is a tile: a floor or garden
-- (`tiles`), "," natural ground that is cleared of trees, "." natural ground that is left alone.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local CLUTTER = require("prototypes.base.clutter-looks")
local YELLOW, RED = "underground-belt", "fast-underground-belt"

local parts = {}
local function put(name, x, y, direction, more)
  local part = {name = name, position = {x, y}, direction = direction}
  for key, value in pairs(more or {}) do part[key] = value end
  parts[#parts + 1] = part
end
-- Belts from one tile to another, all the same way, each with some goods on it.
local function belts(from_x, from_y, to_x, to_y, direction, goods)
  local step_x, step_y = to_x > from_x and 1 or -1, to_y > from_y and 1 or -1
  for x = from_x, to_x, step_x do
    for y = from_y, to_y, step_y do
      put("transport-belt", x + 0.5, y + 0.5, direction, goods and {goods = {name = goods, count = 4}})
    end
  end
end
local function dive(name, from_y, to_y)
  put(name, 0.5, from_y + 0.5, SOUTH, {type = "input"})
  put(name, 0.5, to_y + 0.5, SOUTH, {type = "output"})
end
local function retired(machine, x, y, direction) put("solarpunk-retired-" .. machine, x, y, direction) end
local function clutter(look, side, x, y)
  for place, name in ipairs(CLUTTER.names) do
    if name == look then put("solarpunk-garden-clutter", x, y, nil, {variation = (place - 1) * CLUTTER.sides + side}) end
  end
end

-- The red ring, with copper on it.
belts(8, -8, 1, -8, WEST)
belts(0, -8, 0, -8, SOUTH)
dive(RED, -7, -3)
dive(RED, -2, 3)
dive(RED, 4, 9)
belts(0, 10, 7, 10, EAST)
belts(8, 10, 8, -7, NORTH, "copper-plate")

-- The yellow ring, with iron on it.
belts(-7, -5, -1, -5, EAST, "iron-plate")
belts(0, -5, 0, -5, SOUTH)
dive(YELLOW, -4, 1)
put(YELLOW, 0.5, 6.5, SOUTH, {type = "output"}) -- the other half of the missing one
belts(0, 7, -6, 7, WEST)
belts(-7, 7, -7, -4, NORTH, "iron-plate")

-- What stood here before.
retired("oil-refinery", 4.5, -2.5, NORTH)
retired("steam-engine", -9.5, -0.5, NORTH)
retired("boiler", -9.5, 4, NORTH)
retired("storage-tank", 11.5, -3.5, NORTH)
retired("big-electric-pole", -10, -7)
retired("gun-turret", 11, 4, EAST)

-- Somebody sat here and watched it go round.
put("solarpunk-timber-bench", -3, 0.5, SOUTH)
clutter("guitar", 1, -4.5, 0.5)
clutter("tea", 2, -3.5, 2.5)
clutter("boots", 1, -1.5, 3.5)
put("solarpunk-beeswax-lantern", -1.5, 0.5)
clutter("duck", 1, 3.5, 7.5)
clutter("firewood", 1, -8.5, 6.5)
for _, at in ipairs({{-4.5, 12.5}, {-3.5, 12.5}, {-2.5, 12.5}, {0.5, 12.5}, {1.5, 12.5}, {-12.5, 2.5}, {-12.5, 3.5}, {-12.5, 4.5}, {3.5, -10.5}, {4.5, -10.5}, {5.5, -10.5}, {6.5, -10.5}}) do
  put("solarpunk-timber-fence", at[1], at[2])
end

-- What the place has grown.
put("tree-02", 5.5, 8.2)
put("tree-04", -12, -4.6)
put("tree-08", 12.6, 10.4)
put("tree-02", -10.5, 10.6)
put("dead-dry-hairy-tree", 11.5, -9)
put("dead-grey-trunk", -7.5, -10.2)

-- The missing piece lies beside its place.
put("underground-belt-remnants", 1.7, 2.6, SOUTH)
put("transport-belt-remnants", -8.6, 8.8, EAST)

return
{
  name = "braid",
  tiles =
  {
    o = "solarpunk-stone-brick-path", g = "solarpunk-garden-grass", m = "solarpunk-flower-meadow",
    c = "solarpunk-cottage-garden", f = "solarpunk-flower-garden", n = "grass-1", -- round every garden: that one would end in squares as it grows
  },
  left = -13, top = -11, -- where the first letter lies
  ground =
  {
    "............,nnn,n,,.......", -- -11
    ".....,,,,,,,nnnnnnnn,......", -- -10
    "...,,nnnnnnnonoooooon,o,,..", -- -9
    ".,,nnngfcggnoooooooooonnn,,", -- -8
    ".,,nnnnnnnnnoonoononoonnnn,", -- -7
    ".,nnnooonnnonnonnnnnnoongn,", -- -6
    ".,nnnooooooooooonoonooonnn,", -- -5
    ",,nnnooooonoooonooooooonnn,", -- -4
    ",noooooonnnnooooooooooonn,,", -- -3
    "nnooooonncmnooononoonoonnn,", -- -2
    "nnnooooongcnononnoooooonnn,", -- -1
    "nnooooonnmcnononnnnnnoonn,.", -- 0
    "nnoonooongmnooonnnnnoonn,,.", -- 1
    ",noonoonngcnnooncffnoonn,,.", -- 2
    ",nnnnoonnggnnonnmmmnnonnn,.", -- 3
    ",,ngnooonggnooongfmmnoonn,.", -- 4
    ".,nnnooonnnnnnongmgnnonnnn.", -- 5
    "...,,nonooonoonngggnooon,,.", -- 6
    "....,nooooooooongggnnoo,,..", -- 7
    "....,nooooooononnnnnno,....", -- 8
    "....,nnnnnnnnonoooooooo....", -- 9
    ".....,nnnngnoooooooooo,....", -- 10
    ".....,,,,nnnoonoonooo.o....", -- 11
    "........,,nnnnnnnnn,.......", -- 12
  },
  parts = parts,
  -- The yellow ring's way back. It works again once iron is on it.
  proof = {{{-6, 7}, {1, 8}}},
  -- What is missing. Underground belts only meet their own force's, so the rest is handed over as soon as this is in its place.
  missing = {name = YELLOW, position = {0.5, 2.5}, direction = SOUTH, type = "input"},
}
