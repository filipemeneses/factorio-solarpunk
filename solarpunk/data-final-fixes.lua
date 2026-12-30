-- The steam thruster's push is steam's fuel value times its effectivity, and is meant for 10 kJ. By now every
-- mod has had its say: a value another mod chose is kept and allowed for, and one it took away is put back.
local steam, engines = data.raw["fluid"]["steam"], data.raw["thruster"] or {}
local engine, early = engines["solarpunk-steam-thruster"], engines["solarpunk-steam-thruster-early"]
if steam and engine then
  if not steam.fuel_value or util.parse_energy(steam.fuel_value) <= 0 then steam.fuel_value = "10kJ" end
  local scale = 10000 / util.parse_energy(steam.fuel_value)
  for _, performance in pairs({engine.min_performance, engine.max_performance, early.min_performance, early.max_performance}) do
    performance.effectivity = performance.effectivity * scale
  end
end

-- A solar locomotive can be placed over a locomotive, and the upgrade planner can swap the two. The game does that for whatever
-- shares a group. Its own locomotive has none, unless another mod gave it one.
local coal, solar = data.raw["locomotive"]["locomotive"], data.raw["locomotive"]["solarpunk-solar-locomotive"]
if coal then
  if (coal.fast_replaceable_group or "") == "" then coal.fast_replaceable_group = "solarpunk-locomotive" end
  solar.fast_replaceable_group = coal.fast_replaceable_group
end

if mods["alien-biomes"] then require("prototypes.compat.alien-biomes") end

-- Trees grow in gardens too. A plant lists the ground it can be planted on, by hand or by an agricultural
-- tower: whatever grows on grass, from any mod, also grows on every garden tile. Gardens spread over
-- landfill, so trees can follow them there.
local GARDENS =
{
  "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden",
  "solarpunk-flower-carpet",
}
for _, plant in pairs(data.raw["plant"] or {}) do
  local ground = plant.autoplace and plant.autoplace.tile_restriction
  local listed = {}
  for _, tile in pairs(ground or {}) do
    if type(tile) == "string" then listed[tile] = true end
  end
  if listed["grass-1"] or listed["vegetation-green-grass-1"] then -- Alien Biomes swaps one for the other
    ground = table.deepcopy(ground) -- plants may share one list
    for _, tile in ipairs(GARDENS) do
      if not listed[tile] then ground[#ground + 1] = tile end
    end
    plant.autoplace.tile_restriction = ground
  end
end

-- A better sprinkler is sturdier. It must not drink faster, as better crafting machines work faster.
local speeds = {}
for quality in pairs(data.raw["quality"]) do speeds[quality] = 1 end
data.raw["assembling-machine"]["solarpunk-sprinkler"].crafting_speed_quality_multiplier = speeds

-- Before the tooltips and the sapling, which read what it changes.
if mods["Krastorio2"] then require("prototypes.compat.krastorio") end

-- The tooltips' figures, for every quality there is by now.
require("prototypes.final.average-output")
if mods["electric-grid"] then require("prototypes.compat.electric-grid") end -- it adds to them
if mods["space-age"] then
  require("prototypes.final.lightning") -- this and the figures: after every mod has made its planets
  require("prototypes.final.launcher-parcel")
  require("prototypes.final.figures")
  require("prototypes.final.solar-foundry")
  require("prototypes.final.ice-path-steps") -- after every mod has made its characters
end

-- Last: it reads the ground of Space Age's trees, gardens included.
require("prototypes.final.sapling")
