-- The sixth abandoned place: a space base. Round the rocket silo runs a loop of belts with three kinds of goods on it, and it
-- never fills up: one belt counts what the whole loop carries, and each arm at the chests only adds its own kind while there
-- are fewer than twelve. A belt is missing in the loop. The silo no longer works, but the arms round it do: a working one in
-- its place would be served.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local lay = require("scripts.ruin")("space-base", -36, -30, 72, 60)
local put, retired, clutter = lay.put, lay.retired, lay.clutter
local KEPT = 12
local GOODS = {"low-density-structure", "processing-unit", "rocket-fuel"}

lay.clear(0, 0, 33, 27)
lay.floor(-34, -2, 34, 2, "R", 0.16, 0.5)
lay.floor(-11, -11, 11, 11, "H", 0.1)
lay.floor(-9, -9, 9, 9, "R", 0.05, 0.4)

-- The silo, the loop round it and the arms between them.
retired("rocket-silo", 0.5, 0.5)
lay.belts({{-6, 6}, {-6, -6}, {6, -6}, {6, 6}, {-6, 6}}, nil, {-1, -6}, "closed")
put("transport-belt-remnants", -0.2, -6.6, EAST)
put("inserter", 5.5, -2.5, EAST)
put("inserter", 3.5, -4.5, NORTH)
put("inserter", -2.5, 5.5, SOUTH)
put("inserter", -4.5, 3.5, WEST)
for i, goods in ipairs(GOODS) do
  put("steel-chest", -7.5, (i - 2) * 3 + 0.5, nil, {goods = {name = goods, count = 40}})
  put("inserter", -6.5, (i - 2) * 3 + 0.5, WEST, {id = "arm-" .. i})
end
for _, part in ipairs(lay.plan.parts) do
  if part.name == "transport-belt" and part.position[1] == -5.5 and part.position[2] == 0.5 then part.id = "counter" end
end

-- Power for the arms.
for _, at in ipairs{{-8.5, -1.5}, {-8.5, 1.5}, {-4.5, 5.5}, {4.5, 5.5}, {8.5, 0.5}, {5.5, -4.5}, {-4.5, 9.5}, {-3.5, 15.5}} do put("medium-electric-pole", at[1], at[2]) end
for _, at in ipairs{{-5.5, 13.5}, {-5.5, 17.5}, {-1.5, 13.5}} do put("solarpunk-old-solar-panel", at[1], at[2]) end
put("accumulator", -1, 17)
put("accumulator", -1, 19)
for _, at in ipairs{{2.5, 13.5}, {2.5, 17.5}, {6.5, 13.5}} do retired("solar-panel", at[1], at[2]) end
put("solar-panel-remnants", 6.5, 17.5)

-- East: where the cargo came down.
lay.floor(16, -20, 31, -5, "H", 0.12)
lay.floor(18, -18, 29, -7, "R", 0.08, 0.5)
lay.floor(22, -4, 26, -3, "R", 0.16, 0.5)
retired("cargo-landing-pad", 24, -12)
clutter("crates", 1, 18.5, -9.5)
clutter("crates", 2, 18.5, -7.8)
clutter("crates", 3, 29.5, -16.5)
clutter("rocket", 1, 30.5, -7.5)
retired("roboport", 32, 5)

-- North-west: the fuel.
lay.floor(-31, -25, 5, -14, "O", 0.24, 0.6)
for _, at in ipairs{{-28.5, -22.5}, {-24.5, -22.5}, {-20.5, -22.5}, {-28.5, -17.5}, {-24.5, -17.5}} do retired("storage-tank", at[1], at[2], NORTH) end
put("storage-tank-remnants", -20.5, -17.5)
retired("oil-refinery", -13.5, -19.5, NORTH)
retired("chemical-plant", -7.5, -20.5, NORTH)
retired("chemical-plant", -3.5, -20.5, NORTH)
put("chemical-plant-remnants", 0.5, -20.5)
for x = -7.5, 1.5, 3 do put("pipe-remnants", x, -17.5, EAST) end
retired("pumpjack", 3.5, -16.5)
retired("substation", -17, -16)

-- North-east: the line that brought the parts.
lay.rails(9, 33, -25, 0.18)
put("cargo-wagon-remnants", 14, -25, EAST)
put("cargo-wagon-remnants", 22, -25, EAST)
put("locomotive-remnants", 30, -25, EAST)
put("train-stop-remnants", 10.5, -22.5, EAST)

-- South-west: the hall where they put them together.
lay.house(-31, 7, -14, 19, "O", 0.32, {{-14, 12}, {-14, 13}, {-14, 14}, {-23, 7}, {-22, 7}, {-21, 7}})
retired("assembling-machine-3", -27.5, 10.5)
retired("assembling-machine-3", -23.5, 10.5)
retired("assembling-machine-3", -19.5, 10.5)
retired("assembling-machine-3", -27.5, 15.5)
retired("electric-furnace", -23.5, 15.5)
put("assembling-machine-3-remnants", -18.5, 15.5)
clutter("crates", 4, -29.5, 13)
clutter("barrow", 1, -15.8, 16.8)
retired("big-electric-pole", -33, 9)

-- South-east: from where they watched it leave.
lay.house(13, 8, 29, 20, "x", 0.34, {{13, 13}, {13, 14}, {20, 8}, {21, 8}})
for x = 16.5, 26.5, 5 do retired("lab", x, 17.5) end
retired("radar", 26.5, 11.5)
for x = 16, 20, 4 do put("solarpunk-timber-bench", x, 13.5, NORTH) end
clutter("radio", 1, 18, 13.5)
clutter("tea", 2, 22.5, 13.5)
clutter("vases", 1, 15.5, 10.5)
clutter("chess", 1, 23.5, 10.2)
put("solarpunk-beeswax-lantern", 14.5, 18.5)

for _, at in ipairs{{-30.5, -3.5}, {-20.5, 3.5}, {-12.5, -3.5}, {13.5, 3.5}, {20.5, 3.5}, {31.5, -3.5}, {-12.5, 11.5}, {12.5, -12.5}} do put("solarpunk-lamp-post-pole", at[1], at[2]) end
put("solarpunk-timber-signpost-white-btop-s", -13.5, 4.5)
retired("car", -24, -0.5, EAST)
put("car-remnants", 29, 1, WEST)

lay.garden(-23, -9.5, 8, 2.8, "gmcgfm")
lay.garden(8, 23.5, 10, 2.8, "ggmcgm")
lay.garden(-23, 23.5, 7, 2.6, "gmg")
lay.garden(8, -19, 2.6, 4, "gfcg")
lay.garden(32.5, 14, 1.8, 5, "gmg")
lay.fence(-34, 24, -30, 24, 0.3)
lay.fence(-34, 21, -34, 24, 0.3)
for _, at in ipairs{{"tree-02", -33.5, -9}, {"tree-04", -13.5, -9.2}, {"tree-08", 9, -13.6}, {"tree-02", 13.6, 24}, {"tree-04", 33.5, -13}, {"tree-08", 0.5, 25.5}, {"tree-02", -29.5, 22.4},
  {"tree-04", -12.5, 22.4}, {"dead-grey-trunk", 34, 22}, {"dead-dry-hairy-tree", -34, -26}, {"tree-08", 27.5, 24}} do lay.tree(at[1], at[2], at[3]) end

-- They did not all get away.
for _, at in ipairs{{"medium-biter", 13.4, -1.4, WEST}, {"big-biter", 15.8, 6.2, NORTH}, {"medium-biter", 31.6, 1.8, WEST}, {"medium-spitter", 27, 4.6, WEST}, {"small-biter", 21, 5.4, SOUTH}} do
  lay.fallen(at[1], at[2], at[3], at[4])
end
lay.scorched("medium", 16, 1)
lay.scorched("small", 28.6, 5.6)
lay.engineer("on-the-back", -0.8, -8.4, {{name = "transport-belt", count = 5}, {name = "exoskeleton-equipment", count = 1}, {name = "processing-unit", count = 10}})
lay.engineer("face-down", 19.4, 10.6, {{name = "raw-fish", count = 4}, {name = "solarpunk-garden-clutter", count = 1}, {name = "low-density-structure", count = 10}})

local function wire(made)
  local RED = defines.wire_connector_id.circuit_red
  local counter = made.counter
  if not counter then return end
  local reads = counter.get_or_create_control_behavior()
  reads.read_contents = true
  reads.read_contents_mode = defines.control_behavior.transport_belt.content_read_mode.entire_belt_hold
  for i, goods in ipairs(GOODS) do
    local arm = made["arm-" .. i]
    if arm and prototypes.item[goods] then
      arm.get_wire_connector(RED, true).connect_to(counter.get_wire_connector(RED, true))
      local keeps = arm.get_or_create_control_behavior()
      keeps.circuit_enable_disable = true
      keeps.circuit_condition = {first_signal = {type = "item", name = goods}, comparator = "<", constant = KEPT}
    end
  end
end

return lay.done
{
  gap = {-1, -6, EAST},
  signpost = {-13.5, 4.5},
  rough = true,
  finish = wire,
  -- The far side of the loop, past the missing belt.
  proof = {{{6, -5}, {7, 6}}},
}
