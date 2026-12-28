-- The third abandoned place: a town. Two streets cross at a square, and on the square four rings of belts run through one
-- crossing of splitters that shares whatever comes in evenly among all four. Only one ring still has goods on it, and they
-- wait where a belt is missing. Put it back, and the other three fill up until all four carry the same.
--
-- The crossing: two splitters mix the upper and the lower pair, then each pair swaps one belt with the other, and two more
-- splitters mix them again. So every way out has a quarter of every way in.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local lay = require("scripts.ruin")("town", -38, -32, 76, 64)
local put, retired, clutter = lay.put, lay.retired, lay.clutter
local GOODS = "automation-science-pack"

-- The ground: cleared all over, two streets, pavements, and the square.
lay.clear(0, 0, 35, 29)
lay.floor(-37, -3, 36, 2, "R", 0.14, 0.5)
lay.floor(-3, -31, 2, 30, "R", 0.16, 0.5)
for _, y in ipairs{-5, 3} do lay.floor(-35, y, 34, y + 1, "O", 0.24, 0.7) end
for _, x in ipairs{-5, 3} do lay.floor(x, -29, x + 1, 28, "O", 0.24, 0.7) end
lay.floor(-12, -12, 11, 11, "x", 0.08)
lay.floor(-10, -10, 9, 9, "O", 0.06, 0.6)

-- The four rings. Rows -3 and -2 are the upper pair, 2 and 3 the lower one, and all run east through the crossing.
lay.belts({{5, -3}, {5, -5}, {-5, -5}, {-5, -3}, {-3, -3}}, {GOODS, 5}, {-4, -3}, "closed")
lay.belts({{5, -2}, {6, -2}, {6, -6}, {-6, -6}, {-6, -2}, {-3, -2}}, nil, nil, "closed")
lay.belts({{5, 2}, {6, 2}, {6, 6}, {-6, 6}, {-6, 2}, {-3, 2}}, nil, nil, "closed")
lay.belts({{5, 3}, {5, 5}, {-5, 5}, {-5, 3}, {-3, 3}}, nil, nil, "closed")
put("splitter", -2.5, -2, EAST)
put("splitter", -2.5, 3, EAST)
lay.belts({{-2, -3}, {4, -3}}, nil, nil, "closed")
lay.belts({{-2, 3}, {4, 3}}, nil, nil, "closed")
lay.belts({{-2, -2}, {-1, -2}, {-1, 0}, {0, 0}}, nil, nil, "closed") -- the second one dives under the third
put("underground-belt", 0.5, 0.5, EAST, {type = "input"})
put("underground-belt", 2.5, 0.5, EAST, {type = "output"})
lay.belts({{3, 0}, {3, 2}, {4, 2}}, nil, nil, "closed")
lay.belts({{-2, 2}, {1, 2}, {1, -2}, {4, -2}}, nil, nil, "closed")
put("splitter", 4.5, -2, EAST)
put("splitter", 4.5, 3, EAST)
put("transport-belt-remnants", -3.3, -3.8, EAST)

-- Round the square.
for _, x in ipairs{-9.5, 9.5} do
  for _, y in ipairs{-9.5, 9.5} do put("solarpunk-lamp-post-pole", x, y) end
end
put("solarpunk-timber-bench", 0, -8.5, SOUTH)
put("solarpunk-timber-bench", -7, 8.5, NORTH)
put("solarpunk-timber-bench", 8.5, 1, WEST)
clutter("tea", 1, 2.5, -8.5)
clutter("chess", 2, 7.5, 3.5)
clutter("radio", 1, -8.5, -5.5)
put("solarpunk-timber-signpost-white-btop-s", -8.5, -7.5)
lay.garden(-10.5, 0, 1.6, 5, "gmcm")
lay.garden(10.5, -5.5, 1.8, 4, "gcfg")

-- North-west: houses, and the hall where most of them worked.
lay.house(-34, -28, -25, -20, "B", 0.42, {{-25, -24}, {-25, -23}})
lay.house(-22, -29, -12, -21, "B", 0.36, {{-17, -21}, {-16, -21}})
lay.house(-35, -16, -26, -8, "B", 0.5, {{-26, -12}, {-30, -8}, {-29, -8}})
lay.house(-23, -17, -8, -7, "O", 0.3, {{-16, -7}, {-15, -7}, {-14, -7}, {-8, -12}, {-8, -11}})
retired("assembling-machine-1", -20.5, -14.5)
retired("assembling-machine-1", -16.5, -14.5)
retired("assembling-machine-2", -12.5, -14.5)
retired("assembling-machine-1", -20.5, -9.5)
put("assembling-machine-1-remnants", -11.5, -10.5)
put("transport-belt-remnants", -18.5, -12.5, EAST)
put("transport-belt-remnants", -15.5, -12.3, EAST)
put("inserter-remnants", -14.5, -12.6)
clutter("crates", 1, -9.5, -8.5)
put("solarpunk-timber-bench", -30, -26.5, SOUTH)
clutter("guitar", 2, -27.5, -26.5)
clutter("boots", 1, -26.5, -21.5)
put("solarpunk-beeswax-lantern", -32.5, -26.5)
put("solarpunk-timber-bench", -19, -27.5, SOUTH)
clutter("toy", 1, -14.5, -26.5)
clutter("duck", 2, -13.5, -23.5)
retired("stone-furnace", -20, -23)
clutter("vases", 1, -33.5, -14.5)
retired("stone-furnace", -28, -14)
clutter("firewood", 1, -28.5, -11.5)
lay.garden(-30, -18, 5, 1.6, "gmgc")
lay.garden(-10, -25, 2, 5, "gfcg")

-- North-east: the station. Nothing has left it for a long time.
lay.rails(5, 37, -25, 0.12)
lay.rails(7, 37, -17, 0.2)
lay.floor(7, -23, 34, -20, "O", 0.16, 0.6)
put("locomotive-remnants", 30, -25, EAST)
put("cargo-wagon-remnants", 23, -25, EAST)
put("cargo-wagon-remnants", 12, -17, EAST)
put("train-stop-remnants", 32.5, -22.5, EAST)
put("rail-signal-remnants", 8.5, -23.5, EAST)
for x = 10.5, 34.5, 8 do put("solarpunk-lamp-post-pole", x, -21.5) end
put("solarpunk-timber-bench", 14, -22.5, NORTH)
put("solarpunk-timber-bench", 23, -20.5, SOUTH)
clutter("crates", 2, 17.5, -20.5)
clutter("crates", 3, 19.5, -21.5)
clutter("rocket", 1, 25.5, -22.5)
retired("storage-tank", 31.5, -13.5, NORTH)
retired("storage-tank", 27.5, -13.5, EAST)
lay.house(9, -14, 20, -7, "O", 0.4, {{14, -7}, {15, -7}, {9, -10}})
retired("lab", 12.5, -11.5)
retired("lab", 17.5, -11.5)
lay.garden(25, -8.5, 9, 2.2, "ggmcm")

-- South-east: what gave them power, and the way in, where it ended.
lay.floor(10, 9, 32, 22, "O", 0.22, 0.6)
retired("steam-engine", 13.5, 13.5, NORTH)
retired("steam-engine", 17.5, 13.5, NORTH)
retired("steam-engine", 21.5, 13.5, NORTH)
put("steam-engine-remnants", 26, 13, NORTH)
retired("boiler", 13.5, 18, NORTH)
retired("boiler", 17.5, 18, NORTH)
put("boiler-remnants", 21.5, 18.5, NORTH)
for x = 12.5, 20.5 do put("pipe-remnants", x, 20.5, EAST) end
retired("big-electric-pole", 27, 19)
put("big-electric-pole-remnants", 8, 26)
retired("gun-turret", 33, -5)
retired("gun-turret", 34, 5)
put("gun-turret-remnants", 31, 6)
lay.wall(36, -12, 36, -4, 0.45)
lay.wall(36, 4, 36, 14, 0.55)
for _, at in ipairs{{29, -1.5, WEST}, {31.5, 1.5, NORTH}, {33.2, -2.2, SOUTH}, {26.4, 0.8, WEST}, {35, 0.2, WEST}, {28.4, 3.8, EAST}} do
  lay.fallen("small-biter", at[1], at[2], at[3])
end
lay.fallen("medium-biter", 23.5, -0.8, WEST)
lay.scorched("small", 30, 0)
lay.scorched("medium", 25, 2)
lay.garden(30, 24, 6, 3, "ggmgc")

-- South-west: more houses, and the park.
lay.house(-34, 8, -24, 16, "B", 0.4, {{-29, 8}, {-28, 8}})
lay.house(-34, 20, -25, 28, "B", 0.55, {{-25, 24}, {-25, 25}})
retired("electric-furnace", -31.5, 13.5)
put("solarpunk-timber-bench", -27, 14.5, NORTH)
clutter("tea", 3, -25.5, 13.5)
clutter("vases", 2, -33, 9.5)
put("solarpunk-beeswax-lantern", -25.5, 9.5)
clutter("toy", 3, -31.5, 22.5)
clutter("pots", 1, -26.5, 26.5)
lay.garden(-14, 18, 8, 9, "ggmgcfmg")
lay.floor(-15, 8, -14, 28, "l", 0.1)
lay.floor(-22, 17, -7, 18, "l", 0.1)
put("solarpunk-timber-bench", -17, 15.5, NORTH)
clutter("birdbath", 1, -11.5, 15.5)
clutter("flamingo", 2, -19.5, 22.5)
clutter("can", 1, -9.5, 20.5)
retired("car", -7.5, -0.5, EAST)
retired("car", 0.5, 21, SOUTH)
put("car-remnants", -24, 1, EAST)
for _, x in ipairs{-32.5, -23.5, -15.5, 16.5, 25.5} do
  put("solarpunk-lamp-post-pole", x, -4.5)
  put("solarpunk-lamp-post-pole", x + 4, 4.5)
end
for _, y in ipairs{-27.5, -18.5, 15.5, 25.5} do put("solarpunk-lamp-post-pole", y < 0 and 3.5 or -4.5, y) end
lay.fence(-22, 27, -7, 27, 0.35)
lay.fence(-34, 6, -24, 6, 0.4)

-- What has grown since.
for _, at in ipairs{{"tree-02", -23.5, -18.8}, {"tree-04", -36, -18}, {"tree-08", -8.5, -18.8}, {"tree-02", 6.8, -28.5}, {"tree-04", 23, -5.5}, {"tree-08", 34.5, -9.5},
  {"tree-02", -20.5, 11.5}, {"tree-04", -8.5, 12.5}, {"tree-08", -18.5, 25.5}, {"tree-02", -9.5, 24.5}, {"tree-04", -22.5, 21.5}, {"tree-08", 9.5, 23.8}, {"tree-02", 34.5, 26},
  {"tree-04", -36, 5}, {"dead-grey-trunk", 24, 24}, {"dead-dry-hairy-tree", 34, 17}, {"dead-grey-trunk", -22.2, 10}, {"tree-08", 27.5, 27.5}, {"tree-02", -30.5, 24}} do
  lay.tree(at[1], at[2], at[3])
end

-- Two who stayed. One was about to put the belt back.
lay.engineer("face-down", -7.6, -3.6, {{name = "transport-belt", count = 6}, {name = "solarpunk-bicycle", count = 1}, {name = "iron-gear-wheel", count = 12}})
lay.engineer("on-the-back", 21.4, -22.2, {{name = "raw-fish", count = 5}, {name = "rail", count = 20}})

return lay.done
{
  gap = {-4, -3, EAST}, -- the missing belt, for the test
  signpost = {-8.5, -7.5},
  rough = true,
  -- The far side of the three rings that stood empty.
  proof = {{{-5, -6}, {6, -5}}, {{-5, 6}, {6, 7}}, {{-4, 5}, {5, 6}}},
}
