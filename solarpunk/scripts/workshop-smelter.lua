-- The fifth abandoned place: a smelter. Ore and coal share each belt, half each, so one belt along a row of furnaces brings all
-- that they need, and both rows give their plates to one belt between them. Arms load the first belt from both sides:
-- an arm always lays things on the far half. The belt is missing where that one would part for the two rows.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local lay = require("scripts.ruin")("smelter", -22, -16, 44, 32)
local put, retired, clutter = lay.put, lay.retired, lay.clutter

lay.clear(0, 0, 20, 14)
lay.floor(-19, -8, 12, 6, "O", 0.16, 0.55)
lay.floor(-3, 7, 0, 14, "p", 0.2)

-- In: chests on both sides of one belt, and the splitter that parts it for the two rows.
for x = -16.5, -13.5 do
  put("wooden-chest", x, -2.5, nil, {goods = {name = "iron-ore", count = 70}})
  put("inserter", x, -1.5, NORTH)
end
put("wooden-chest", -16.5, 1.5, nil, {goods = {name = "coal", count = 150}})
put("burner-inserter", -16.5, 0.5, SOUTH, {fuel = 2}) -- fuels itself with what it carries
lay.belts({{-17, -1}, {-11, -1}}, nil, {-13, -1}, "closed")
put("splitter", -10.5, 0, EAST)
lay.belts({{-10, -1}, {-10, -6}, {4, -6}}, nil, nil)
lay.belts({{-10, 0}, {-10, 4}, {4, 4}}, nil, nil)
put("transport-belt-remnants", -12.2, 0.6, SOUTH)

-- Six furnaces to a row, each with an arm that fills it and one that empties it.
for x = -7, 3, 2 do
  put("burner-inserter", x + 0.5, -4.5, NORTH, {fuel = 1})
  put("stone-furnace", x + 1, -3, nil, {recipe = "iron-plate"})
  put("inserter", x + 0.5, -1.5, NORTH)
  put("inserter", x + 0.5, 0.5, SOUTH)
  put("stone-furnace", x + 1, 2, nil, {recipe = "iron-plate"})
  put("burner-inserter", x + 0.5, 3.5, SOUTH, {fuel = 1})
end
-- Out.
lay.belts({{-7, -1}, {8, -1}})
put("inserter", 9.5, -0.5, WEST)
put("wooden-chest", 10.5, -0.5)

-- Power for the arms that empty them.
for _, at in ipairs{{-15.5, -3.5}, {-8.5, -2.5}, {-3.5, -1.5}, {2.5, -1.5}, {-3.5, 0.5}, {2.5, 0.5}, {8.5, -3.5}, {12.5, -8.5}} do put("solarpunk-lamp-post-pole", at[1], at[2]) end
for _, at in ipairs{{10.5, -10.5}, {14.5, -10.5}, {10.5, -6.5}} do put("solarpunk-old-solar-panel", at[1], at[2]) end
put("accumulator", 14, -7)
put("accumulator", 14, -5)
retired("solar-panel", 7.5, -11.5)
retired("solar-panel", 17.5, -11.5)
retired("accumulator", 17, -7)

-- What fed it, and what came after.
retired("electric-mining-drill", -18.5, -9.5)
retired("electric-mining-drill", -14.5, -10.5)
retired("electric-mining-drill", -17.5, 7.5)
retired("burner-mining-drill", -13, 8)
retired("steel-furnace", -7, -11)
retired("steel-furnace", -4, -11)
retired("steel-furnace", -1, -11)
put("steel-furnace-remnants", 2, -11)
retired("assembling-machine-2", 14.5, 3.5)
retired("car", 15, 9.5, SOUTH)
put("wooden-chest-remnants", 12.5, 1.5)
clutter("barrow", 1, -12.5, -5.5)
clutter("spade", 2, -19.5, 0.5)
clutter("boots", 3, -5.5, 6.5)
clutter("pots", 2, 11.5, 6.5)
clutter("crates", 3, 12.5, -2.5)
clutter("inserter", 2, 7.5, 5.5)
put("solarpunk-timber-bench", 4, 8.5, SOUTH)
clutter("tea", 2, 5.5, 8.5)
put("solarpunk-timber-signpost-white-btop-s", -4.5, 9.5)
lay.fence(-12, 12, -5, 12, 0.35)
lay.fence(3, 12, 12, 12, 0.35)
lay.fence(20, -5, 20, 4, 0.4)

lay.garden(-9, 9, 3.5, 2, "gmcg")
lay.garden(6, 10, 4.5, 1.7, "gmfcg")
lay.garden(17, 0, 2, 5, "gmg")
lay.garden(-19, -4, 1.6, 3, "gg")
lay.garden(-10.5, -12, 2, 2, "gcg")
for _, at in ipairs{{"tree-02", -20, 12.5}, {"tree-04", 9.5, 14}, {"tree-08", -20.5, -13}, {"tree-02", 5, -14}, {"tree-04", 20.5, 7.5}, {"dead-grey-trunk", -11, -14.5}, {"tree-08", 19, -14.5}} do
  lay.tree(at[1], at[2], at[3])
end
lay.engineer("on-the-back", -12.4, 2.9, {{name = "transport-belt", count = 3}, {name = "steel-plate", count = 40}, {name = "stone-furnace", count = 4}})

return lay.done
{
  gap = {-13, -1, EAST},
  signpost = {-4.5, 9.5},
  -- The belt between the rows. It carries plates once the furnaces are fed.
  proof = {{{-2, -1}, {9, 0}}},
}
