-- The fourth abandoned place: a stretch of wall that did not hold. It needed no power. Coal and magazines share one belt, half
-- each: the burner inserters feed the turrets from one half and themselves from the other. In front stand short walls, set so
-- that whoever runs at the turrets has to weave through them. Biters came through in the middle, and the belt is broken there.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local lay = require("scripts.ruin")("wall", -28, -24, 56, 48)
local put, retired, clutter = lay.put, lay.retired, lay.clutter

lay.clear(0, 0, 26, 22)
lay.floor(-2, -21, 7, 21, "O", 0.16, 0.55)
lay.floor(-24, -2, -3, 1, "p", 0.2)

-- The belt, from its two chests in the south to the last turret in the north.
lay.belts({{2, 19}, {2, -18}}, nil, {2, 0})
put("wooden-chest", 0.5, 19.5, nil, {goods = {name = "firearm-magazine", count = 90}})
put("burner-inserter", 1.5, 19.5, WEST, {fuel = 5})
put("wooden-chest", 4.5, 19.5, nil, {goods = {name = "coal", count = 120}})
put("burner-inserter", 3.5, 19.5, EAST, {fuel = 2})
put("transport-belt-remnants", 2.9, -0.4, EAST)
put("transport-belt-remnants", 0.8, 1.4, SOUTH)
for _, y in ipairs{-16, -11, -6, 6, 11, 16} do
  put("burner-inserter", 3.5, y - 0.5, WEST, {fuel = 1}) -- one that starts empty can use up its last swing before coal comes by
  put("gun-turret", 5, y, EAST)
end
put("gun-turret-remnants", 5, -1.5)
put("gun-turret-remnants", 5.4, 2.6)

-- The wall, two deep, with the breach, and what stands before it.
lay.wall(8, -21, 9, -5, 0.12)
lay.wall(8, 5, 9, 21, 0.12)
lay.wall(8, -4, 9, 4, 1.4)
for row = 0, 2 do
  for y = -20, 20, 4 do lay.wall(13 + row * 3, y + row % 2 * 2, 13 + row * 3, y + row % 2 * 2 + 1, 0.22) end
end

-- What came, and what became of it.
for i, at in ipairs{{11.5, -2, WEST}, {15, 1.4, WEST}, {17.8, -4.6, NORTH}, {21.2, 3, WEST}, {12, 4.8, SOUTH}, {19.6, 9.2, WEST}, {15.4, -12.2, WEST}, {22.6, -9.4, SOUTH}, {11.2, 13.4, WEST},
  {23.8, 14.6, NORTH}, {6.8, 0.4, WEST}, {17.2, 16.8, WEST}, {25, -2.4, WEST}, {-3.2, 5.4, SOUTH}} do
  lay.fallen(i % 3 == 0 and "medium-biter" or "small-biter", at[1], at[2], at[3])
end
for _, at in ipairs{{24.6, 6.4, WEST}, {21.8, -15, WEST}, {25.6, -13, SOUTH}} do lay.fallen("small-spitter", at[1], at[2], at[3]) end
lay.fallen("medium-biter", -0.6, -4.8, WEST)
for _, at in ipairs{{"medium", 16.4, -1}, {"small", 20.6, 5.8}, {"medium", 21, -11}, {"small", 13, 10.6}, {"medium", 9, 0.6}, {"small", 24.4, 11.4}} do lay.scorched(at[1], at[2], at[3]) end

-- Behind it: where they slept and watched.
lay.house(-20, -16, -9, -7, "B", 0.3, {{-13, -7}, {-12, -7}, {-9, -12}})
lay.house(-20, 6, -10, 14, "B", 0.45, {{-15, 6}, {-14, 6}, {-10, 10}})
retired("radar", -16.5, -20.5)
retired("tank", -5, 1, EAST)
retired("car", -22, 3.5, NORTH)
put("solarpunk-timber-bench", -16, -14.5, SOUTH)
put("solarpunk-beeswax-lantern", -18.5, -14.5)
clutter("chess", 1, -14, -12.5)
clutter("boots", 1, -10.5, -8.5)
clutter("radio", 2, -18.5, -9.5)
clutter("tea", 2, -11.5, -14.5)
put("solarpunk-timber-bench", -17, 12.5, NORTH)
clutter("crates", 1, -11.5, 12.5)
clutter("crates", 4, -12.6, 12.8)
clutter("firewood", 2, -18.5, 7.5)
clutter("guitar", 1, -18.7, 12.6)
retired("stone-furnace", -12, 9)
for _, at in ipairs{{-1.5, -19.5}, {-1.5, -9.5}, {-1.5, 9.5}, {-1.5, 17.5}, {-7.5, -2.5}, {-16.5, 2.5}} do put("solarpunk-lamp-post-pole", at[1], at[2]) end
put("solarpunk-timber-signpost-white-btop-s", -9.5, 2.5)

lay.garden(-15, -4.5, 6, 1.7, "gmg")
lay.garden(-6, 13, 2.2, 5, "gmcg")
lay.garden(-6, -15, 2, 5, "ggfm")
lay.garden(-22, -9, 1.8, 5, "gmg")
lay.fence(-24, 17, -14, 17, 0.35)
lay.fence(-25, -14, -25, -6, 0.35)
for _, at in ipairs{{"tree-02", -6.5, -20}, {"tree-04", -23, -18.5}, {"tree-08", -24.5, 9.5}, {"tree-02", -7, 20}, {"dead-grey-trunk", 13.8, -21.4}, {"dead-dry-hairy-tree", 24.6, -19},
  {"dead-grey-trunk", 22.6, 19.6}, {"dead-tree-desert", 12.2, 21.4}, {"tree-08", -21, 19.8}} do lay.tree(at[1], at[2], at[3]) end

-- One held the breach, one never left the turret.
lay.engineer("on-the-back", 0.4, 0.9, {{name = "transport-belt", count = 4}, {name = "piercing-rounds-magazine", count = 30}, {name = "submachine-gun", count = 1}, {name = "repair-pack", count = 5}})
lay.engineer("face-down", 11.4, -4.4, {{name = "heavy-armor", count = 1}, {name = "grenade", count = 8}})

return lay.done
{
  gap = {2, 0, NORTH},
  signpost = {-9.5, 2.5},
  rough = true,
  proof = {{{2, -18}, {3, -8}}},
}
