-- The last abandoned place: a city that fell to a nest. Along its avenue stand rows of lamps, and three combinators make a light
-- run past all of them: one counts up to 64 and starts again, one divides that by eight, and each lamp waits for its number.
-- All of it is whole, but the line from the solar field lost a pole. Any pole or poles that close the gap will do.
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local lay = require("scripts.ruin")("city", -48, -40, 96, 80)
local put, retired, clutter = lay.put, lay.retired, lay.clutter
local BEAT, STEPS = 8, 8 -- ticks to a step of the light, and lamps between two lights

lay.clear(0, 0, 45, 37)
lay.floor(-47, -3, 46, 2, "R", 0.13, 0.45)
for _, x in ipairs{-26, 23} do lay.floor(x, -38, x + 3, 37, "R", 0.18, 0.55) end
for _, y in ipairs{-5, 3} do lay.floor(-46, y, 45, y + 1, "O", 0.2, 0.65) end

-- The lamps of the avenue, on both sides, a post among every four. None stands in the streets that cross it.
local lamps = 0
for _, y in ipairs{-4.5, 4.5} do
  local at = 0
  for post = -35.5, 36.5, 8 do
    put("solarpunk-lamp-post-pole", post, y)
    for _, aside in ipairs{-3, -1, 1, 3} do
      local x = post + aside
      at = at + 1
      if not (x > -26 and x < -22 or x > 23 and x < 27) then
        lamps = lamps + 1
        put("small-lamp", x, y, nil, {id = "lamp-" .. lamps, step = at % STEPS})
      end
    end
  end
end
put("decider-combinator", -37.5, -7, NORTH, {id = "clock"})
put("constant-combinator", -36.5, -6.5, NORTH, {id = "one"})
put("arithmetic-combinator", -35.5, -7, NORTH, {id = "divider"})

-- The solar field, and the line that lost its middle.
for _, x in ipairs{-44.5, -41.5, -35.5} do put("solarpunk-old-solar-panel", x, 26.5) end
for _, x in ipairs{-44.5, -38.5, -35.5} do put("solarpunk-old-solar-panel", x, 31.5) end
retired("solar-panel", -38.5, 26.5)
retired("solar-panel", -41.5, 31.5)
lay.garden(-40, 36, 6, 1.6, "gmg")
for _, x in ipairs{-45, -42, -40, -38, -35} do put("accumulator", x, 29) end
put("medium-electric-pole", -43.5, 28.5)
put("medium-electric-pole", -36.5, 28.5)
put("big-electric-pole", -32, 29)
put("big-electric-pole", 18, 8)
put("big-electric-pole-remnants", -7, 18)

-- North, in the middle: the square, and the nest that took it.
lay.floor(-17, -27, 16, -7, "x", 0.16)
for _, at in ipairs{{"biter-spawner", -4, -19, NORTH}, {"biter-spawner", 6.5, -15, NORTH}, {"spitter-spawner", -8, -11.5, NORTH}, {"biter-spawner", 2, -23.5, NORTH}} do lay.fallen(at[1], at[2], at[3], at[4]) end
for _, at in ipairs{{-13, -17.5, EAST}, {12.5, -21, WEST}, {0.5, -10.5, SOUTH}} do lay.fallen("medium-worm", at[1], at[2], at[3]) end
for i, at in ipairs{{-1.5, -7.5, SOUTH}, {3.8, -6.4, SOUTH}, {-6.5, -1.4, WEST}, {9.4, 0.6, EAST}, {15, -8.8, EAST}, {-15.4, -9.4, WEST}, {-11.6, 0.8, SOUTH}, {1.2, 1.4, SOUTH}, {20.6, -1.2, EAST},
  {-20.4, -1.8, WEST}, {-30.4, 0.4, WEST}, {31.8, 0.8, EAST}, {5.4, 8.4, SOUTH}, {-3.4, 7.2, SOUTH}, {-24.4, -13, NORTH}, {24.8, -17.4, NORTH}, {25, 13.4, SOUTH}, {-24.6, 10.8, SOUTH}} do
  lay.fallen(i % 4 == 0 and "big-biter" or i % 5 == 0 and "medium-spitter" or "medium-biter", at[1], at[2], at[3])
end
for _, at in ipairs{{"medium", -2.4, -14.4}, {"medium", 9.6, -10.6}, {"small", -10.4, -7.8}, {"medium", 5, -1}, {"small", -16, 0.8}, {"medium", 13.4, 1.2}, {"small", 28, -1.4}, {"small", -33, -1}} do
  lay.scorched(at[1], at[2], at[3])
end
retired("tank", -11, -22, EAST)
retired("tank", 12, -12, WEST)
retired("artillery-turret", -15.5, -25.5)
retired("laser-turret", 14, -25)
retired("gun-turret", 16, -8)
put("gun-turret-remnants", -16.4, -13.4)
put("solarpunk-timber-bench", -13, -8.5, SOUTH)
clutter("birdbath", 1, -10.5, -8.6)

-- North, behind the square: two halls.
lay.house(-21, -39, -4, -29, "O", 0.34, {{-12, -29}, {-11, -29}, {-10, -29}, {-4, -34}, {-4, -33}})
for x = -18.5, -6.5, 4 do retired("lab", x, -36.5) end
retired("lab", -18.5, -31.5)
put("lab-remnants", -14.5, -32)
clutter("vases", 2, -7.5, -31.5)
clutter("chess", 2, -16.4, -31.4)
lay.house(1, -39, 20, -29, "O", 0.4, {{9, -29}, {10, -29}, {11, -29}, {1, -34}, {1, -33}})
retired("assembling-machine-2", 4.5, -36.5)
retired("assembling-machine-3", 8.5, -36.5)
retired("assembling-machine-3", 12.5, -36.5)
put("assembling-machine-3-remnants", 16.5, -36.5)
retired("electric-furnace", 16.5, -31.5)
clutter("inserter", 1, 6.5, -31.5)
clutter("crates", 1, 3.5, -31.5)
retired("substation", -1, -31)

-- North-west: where they lived.
lay.house(-45, -37, -37, -30, "B", 0.42, {{-37, -34}, {-37, -33}})
lay.house(-35, -36, -29, -27, "B", 0.36, {{-29, -32}, {-29, -31}})
lay.house(-45, -26, -36, -18, "B", 0.5, {{-40, -18}, {-39, -18}, {-36, -22}})
lay.house(-44, -14, -31, -9, "B", 0.36, {{-39, -9}, {-38, -9}, {-31, -12}})
put("solarpunk-timber-bench", -42, -35.5, SOUTH)
clutter("guitar", 1, -39.5, -35.5)
clutter("boots", 2, -38.5, -31.5)
clutter("toy", 2, -43.5, -31.5)
retired("stone-furnace", -33, -34)
clutter("firewood", 1, -31, -34.5)
clutter("duck", 1, -30.5, -28.5)
put("solarpunk-timber-bench", -33, -29.5, NORTH)
put("solarpunk-beeswax-lantern", -43.5, -24.5)
clutter("tea", 1, -41.5, -23.5)
clutter("pots", 2, -37.5, -19.5)
put("solarpunk-timber-bench", -41, -12.5, SOUTH)
clutter("radio", 2, -39, -12.5)
clutter("vases", 3, -33.5, -12.5)
lay.garden(-33, -21, 2.8, 4.5, "gmcgfm")
lay.garden(-41, -28, 4, 1.4, "gmg")

-- North-east: what drove it all.
lay.floor(28, -36, 45, -8, "H", 0.12)
lay.floor(29, -35, 44, -9, "R", 0.14, 0.5)
for _, at in ipairs{{33.5, -31.5}, {38.5, -31.5}, {33.5, -26.5}, {38.5, -26.5}} do retired("nuclear-reactor", at[1], at[2]) end
for x = 31.5, 40.5, 3 do retired("heat-exchanger", x, -22, NORTH) end
for x = 31.5, 37.5, 3 do retired("steam-turbine", x, -17.5, NORTH) end
put("steam-turbine-remnants", 40.5, -17.5, NORTH)
retired("centrifuge", 31.5, -11.5)
retired("centrifuge", 35.5, -11.5)
retired("substation", 43, -12)
clutter("crates", 2, 42.5, -24.5)

-- South-west: more homes, on the way to the solar field.
lay.house(-45, 8, -36, 16, "B", 0.4, {{-41, 8}, {-40, 8}})
lay.house(-34, 7, -29, 15, "B", 0.48, {{-31, 7}, {-29, 11}})
put("solarpunk-timber-bench", -39, 14.5, NORTH)
clutter("tea", 3, -37.5, 13.5)
clutter("toy", 1, -43.5, 10.5)
retired("stone-furnace", -43, 14)
clutter("bees", 1, -31.5, 12.8)
clutter("pots", 1, -32.5, 9.5)
lay.garden(-38, 20, 7, 2, "gmcgm")

-- South, in the middle: the park.
lay.garden(-10, 27, 9, 9, "ggmgcfmggm")
lay.garden(10, 24, 8, 8, "gmcgfgmg")
lay.floor(-20, 26, 20, 27, "l", 0.08)
lay.floor(0, 6, 1, 38, "l", 0.08)
retired("roboport", 8, 14)
put("solarpunk-timber-bench", -4, 24.5, SOUTH)
put("solarpunk-timber-bench", 6, 28.5, NORTH)
put("solarpunk-timber-bench", -13, 28.5, NORTH)
clutter("flamingo", 1, -15.5, 21.5)
clutter("birdbath", 1, 4, 22.5)
clutter("can", 1, -8.5, 30.5)
clutter("spade", 1, 13.5, 21.5)
clutter("bees", 2, 12.5, 31.5)
for _, at in ipairs{{-2.5, 12.5}, {3.5, 20.5}, {-2.5, 29.5}, {15.5, 28.5}, {-17.5, 24.5}} do put("solarpunk-lamp-post-pole", at[1], at[2]) end
lay.fence(-20, 37, -4, 37, 0.35)
lay.fence(5, 37, 19, 37, 0.35)
lay.house(-21, 7, -12, 14, "O", 0.4, {{-16, 7}, {-15, 7}, {-12, 11}})
retired("storage-tank", -18.5, 10.5, NORTH)
clutter("barrow", 2, -14.5, 12)

-- South-east: works, and the line to them.
lay.floor(28, 7, 45, 28, "O", 0.24, 0.6)
retired("oil-refinery", 32.5, 11.5, NORTH)
retired("chemical-plant", 38.5, 9.5, NORTH)
retired("chemical-plant", 42.5, 9.5, NORTH)
retired("chemical-plant", 38.5, 13.5, NORTH)
put("chemical-plant-remnants", 42.5, 13.5)
retired("storage-tank", 31.5, 18.5, NORTH)
retired("storage-tank", 35.5, 18.5, EAST)
retired("foundry", 41.5, 19.5)
retired("electromagnetic-plant", 32, 25, NORTH)
retired("steel-furnace", 38, 25)
retired("steel-furnace", 41, 25)
retired("big-electric-pole", 44, 25)
lay.rails(29, 45, 33, 0.15)
put("cargo-wagon-remnants", 34, 33, EAST)
put("locomotive-remnants", 42, 33, EAST)
clutter("crates", 3, 30.5, 30.5)

for _, at in ipairs{{-15, 0.5, EAST}, {17, -1, WEST}, {38, 1, EAST}} do retired("car", at[1], at[2], at[3]) end
retired("car", 24.5, 22, SOUTH)
put("car-remnants", -24.5, 19, SOUTH)
put("car-remnants", 24.6, -27, NORTH)
for _, at in ipairs{{-27.5, -20.5}, {-21.5, -27.5}, {22.5, -22.5}, {27.5, 16.5}, {22.5, 25.5}, {-21.5, 17.5}} do put("solarpunk-lamp-post-pole", at[1], at[2]) end

for _, at in ipairs{{"tree-02", -34, -38}, {"tree-04", -46, -16}, {"tree-08", -29.5, -24.5}, {"tree-02", 19.5, -26}, {"tree-04", -20, -19.5}, {"tree-08", 19.5, -13.5}, {"tree-02", 43, -30}, {"tree-04", 44.5, 5.8},
  {"tree-08", -16.5, 32.5}, {"tree-02", -6.5, 33.5}, {"tree-04", -12.5, 22.5}, {"tree-08", 14.5, 25.5}, {"tree-02", 9.5, 30.5}, {"tree-04", 5.5, 20}, {"tree-08", -46, 21.5}, {"tree-02", -30.5, 20.5},
  {"tree-04", 20.5, 33.5}, {"dead-grey-trunk", 29, 36}, {"dead-dry-hairy-tree", -29, 35}, {"tree-08", -21, 34}, {"dead-grey-trunk", 45, -38}} do lay.tree(at[1], at[2], at[3]) end

-- Those who stayed to the end.
lay.engineer("face-down", -6.4, 15.6, {{name = "big-electric-pole", count = 2}, {name = "power-armor", count = 1}, {name = "copper-cable", count = 20}})
lay.engineer("on-the-back", 9.8, -17.8, {{name = "rocket-launcher", count = 1}, {name = "rocket", count = 12}, {name = "piercing-rounds-magazine", count = 40}})
lay.engineer("on-the-back", -42.4, -20.6, {{name = "raw-fish", count = 3}, {name = "solarpunk-bicycle", count = 1}})
lay.engineer("face-down", 36.6, -14.2, {{name = "uranium-235", count = 2}, {name = "repair-pack", count = 10}})

local function wire(made)
  local at, clock, one, divider = defines.wire_connector_id, made.clock, made.one, made.divider
  if not (clock and one and divider) then return end
  local COUNT, STEP = {type = "virtual", name = "signal-T"}, {type = "virtual", name = "signal-S"}
  clock.get_or_create_control_behavior().parameters =
  {
    conditions = {{first_signal = COUNT, comparator = "<", constant = BEAT * STEPS}},
    outputs = {{signal = COUNT, copy_count_from_input = true}},
  }
  one.get_or_create_control_behavior().get_section(1).set_slot(1, {value = {type = "virtual", name = "signal-T", quality = "normal"}, min = 1})
  divider.get_or_create_control_behavior().parameters = {first_signal = COUNT, second_constant = BEAT, operation = "/", output_signal = STEP}
  local counts = clock.get_wire_connector(at.combinator_input_red, true)
  counts.connect_to(clock.get_wire_connector(at.combinator_output_red, true))
  counts.connect_to(one.get_wire_connector(at.circuit_red, true))
  counts.connect_to(divider.get_wire_connector(at.combinator_input_red, true))
  local first, last = divider.get_wire_connector(at.combinator_output_green, true), nil
  for _, part in ipairs(lay.plan.parts) do
    local lamp = part.step and made[part.id]
    if lamp then
      local here = lamp.get_wire_connector(at.circuit_green, true)
      if not last then first.connect_to(here) first = here
      elseif not last.connect_to(here) then first.connect_to(here) end -- the other side of the avenue starts across from the first lamp
      last = here
      local waits = lamp.get_or_create_control_behavior()
      waits.circuit_enable_disable = true
      waits.circuit_condition = {first_signal = STEP, comparator = "=", constant = part.step}
      lamp.always_on = true
    end
  end
end

return lay.done
{
  gap = {-7, 18, NORTH, "big-electric-pole"},
  rough = true,
  finish = wire,
  lit = {{33, -5}, {40, 5}}, -- the last lamps of the avenue, on both sides
}
