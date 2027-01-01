-- Many copies of one building on an empty map, for dev/bench/bench.py unit. bench.py writes config.lua beside this file:
-- {scene, count = how many, most = the largest count it is compared with}. The ground, the poles and the power are laid out
-- for `most`, so that a map with none of them differs in nothing else.

local config = require("config")
local S = "solarpunk-"

local surface
local function make(name, x, y, options, where)
  local new = {name = name, position = {x, y}, force = "player", raise_built = true}
  for key, value in pairs(options or {}) do new[key] = value end
  return (where or surface).create_entity(new)
end

local function fill(name, left, top, right, bottom)
  local tiles = {}
  for x = left, right - 1 do for y = top, bottom - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
  surface.set_tiles(tiles, false, false, false, true)
end

local function water(amount) return function(machine) machine.insert_fluid{name = "water", amount = amount} end end
local function ore(machine) machine.insert{name = "iron-ore", count = 50} end

-- A collector's water runs off into a pipe that swallows it, so that it never stops.
local function drained(machine)
  local at = machine.position
  make("infinity-pipe", at.x - 0.5, at.y - 1.5, {raise_built = false}).set_infinity_pipe_filter{name = "water", percentage = 0, mode = "exactly"}
end

local EVENING, SWITCH = 0.25, 0.35 - 900 / 25000 -- the furnaces switch at 0.35, about 900 ticks in

local function plant(recipe) return function(machine) machine.set_recipe(recipe) end end

-- name, pitch = tiles from one to the next (or {across, down}), power = on a network of substations, wires = false: every pole for
-- itself, each = what else each one gets, daytime = when the day goes on from there. Otherwise it is noon for ever.
local SCENES =
{
  ["posts-wired"] = {name = S .. "wind-pole", pitch = 6},
  ["posts-lone"] = {name = S .. "wind-pole", pitch = 6, wires = false},
  ["big-poles-wired"] = {name = "big-electric-pole", pitch = 6},
  ["big-poles-lone"] = {name = "big-electric-pole", pitch = 6, wires = false},
  ["turbines"] = {name = S .. "wind-turbine", power = true},
  ["trackers-noon"] = {name = S .. "sunflower-tracker", pitch = 6, power = true},
  ["trackers-evening"] = {name = S .. "sunflower-tracker", pitch = 6, power = true, daytime = EVENING},
  ["trackers-packed-evening"] = {name = S .. "sunflower-tracker", pitch = 3, power = true, daytime = EVENING},
  ["furnaces-noon"] = {name = S .. "solar-furnace", each = ore},
  ["furnaces-empty"] = {name = S .. "solar-furnace"},
  ["furnaces-switch"] = {name = S .. "solar-furnace", each = ore, daytime = SWITCH},
  ["collectors-working"] = {name = S .. "rainwater-collector", pitch = 4, each = drained},
  ["collectors-full"] = {name = S .. "rainwater-collector", pitch = 4, each = water(1e4)},
  ["boxes-lone"] = {name = S .. "planter-box", pitch = 4},
  ["boxes-rows"] = {name = S .. "planter-box", pitch = {2, 4}},
  ["sprinklers-working"] = {name = S .. "sprinkler", pitch = 4, each = water(1e4)},
  ["sprinklers-dry"] = {name = S .. "sprinkler", pitch = 4},
  ["digesters-working"] = {name = S .. "biogas-digester", power = true, each = function(m) m.insert{name = "wood", count = 50} end},
  ["digesters-empty"] = {name = S .. "biogas-digester", power = true},
  -- The game's own machines, to compare with.
  ["plants-empty"] = {name = "chemical-plant", power = true, each = plant("sulfuric-acid")},
  ["plants-dry"] = {name = "chemical-plant", power = true, each = function(m)
    m.set_recipe("sulfuric-acid"); m.insert{name = "iron-plate", count = 2}; m.insert{name = "sulfur", count = 10}
  end},
  ["plants-full"] = {name = "chemical-plant", power = true, each = function(m)
    m.set_recipe("light-oil-cracking"); m.insert_fluid{name = "water", amount = 1e4}; m.insert_fluid{name = "light-oil", amount = 1e4}
    m.insert_fluid{name = "petroleum-gas", amount = 1e4}
  end},
  ["bench-collector-full"] = {name = "bench-collector", pitch = 4, each = water(1e4)},
  ["bench-collector-electric-full"] = {name = "bench-collector-electric", power = true, each = water(1e4)},
  ["bench-sprinkler-electric"] = {name = "bench-sprinkler-electric", pitch = 4, power = true},
  ["bench-digester"] = {name = "bench-digester", power = true},
  ["assemblers-empty"] = {name = "assembling-machine-2", power = true, each = plant("iron-gear-wheel")},
  ["assemblers-dry"] = {name = "assembling-machine-2", power = true, each = plant("concrete")},
  ["stone-furnaces-working"] = {name = "stone-furnace", each = function(m) m.insert{name = "iron-ore", count = 50}; m.insert{name = "coal", count = 20} end},
  ["groves-working"] = {name = S .. "daisugi-grove", power = true, each = water(1e5)},
  ["ports-at-work"] = {name = S .. "restoration-port", pitch = 110, ground = "sand-1", each = function(port)
    local at = port.position
    port.insert_fluid{name = "water", amount = 1e6}
    make("substation", at.x + 6, at.y + 6, {raise_built = false})
    make("electric-energy-interface", at.x + 10, at.y + 6, {raise_built = false})
    make("infinity-pipe", at.x + 2.5, at.y - 0.5, {raise_built = false}).set_infinity_pipe_filter{name = "water", percentage = 1}
  end},
}
-- What feeds, drains or burdens a machine, at a place beside it. What the pipes cost by themselves: the scene pipes-alone.
local function pipe(x, y, fluid, share, temperature)
  return function(machine)
    local at = machine.position
    make("infinity-pipe", at.x + x, at.y + y, {raise_built = false}).set_infinity_pipe_filter{name = fluid, percentage = share, mode = "exactly", temperature = temperature}
  end
end
local function both(one, other) return function(machine) one(machine); other(machine) end end

-- Generators run only as much as they are asked for: `load` asks for more than they have.
SCENES["warm-engines"] = {name = S .. "warm-engine", pitch = 9, load = true, each = both(pipe(0, 3, S .. "hot-spring-water", 1, 90), pipe(0, -3, "water", 0))}
SCENES["biogas-generators"] = {name = S .. "biogas-generator", pitch = 6, load = true, each = pipe(0, -2, S .. "biogas", 1)}
SCENES["steam-engines"] = {name = "steam-engine", pitch = 9, load = true, each = pipe(0, -3, "steam", 1, 165)}
SCENES["warm-pools"] = {name = S .. "warm-pool", pitch = 10, each = function(m) m.insert_fluid{name = "water", amount = 1e5, temperature = 60} end}
SCENES["spring-taps"] = {name = S .. "spring-tap", pitch = 7,
  before = function(x, y) surface.create_entity{name = S .. "hot-spring", position = {x, y}, amount = 300000} end,
  each = pipe(0, -2, S .. "hot-spring-water", 0)}
SCENES["pipes-alone"] = {name = "stone-wall", pitch = 9, each = both(pipe(0, 3, "steam", 1, 165), pipe(0, -3, "water", 0))}
SCENES["sun-lilies"] = {name = S .. "sun-lily", pitch = 6, ground = "water"}
SCENES["solar-panels"] = {name = "solar-panel", pitch = 6, power = true}
SCENES["solar-canopies"] = {name = S .. "solar-canopy", pitch = 6, power = true} -- against solar-panels
SCENES["rovers"] = {name = S .. "solar-rover", pitch = 5}
SCENES["cars"] = {name = "car", pitch = 5}
SCENES["fence-gates"] = {name = S .. "timber-fence-gate", pitch = 3}
SCENES["gates"] = {name = "gate", pitch = 3}
SCENES["lanterns"] = {name = S .. "beeswax-lantern", pitch = 3, daytime = 0.5}
SCENES["lamps"] = {name = "small-lamp", pitch = 3, daytime = 0.5, power = true}
SCENES["ember-lanterns"] = {name = S .. "ember-lantern", pitch = 3, daytime = 0.5} -- only with --space-age, against lanterns
-- Solar foundries, only with --space-age: at noon, at nightfall, at night on electricity and without, the game's own at the same work, and beside 3,000 solar furnaces that are there
-- with none of them too, so that the difference is what the foundries add.
local function melting(machine)
  machine.force.technologies["foundry"].researched = true -- enabled alone, the recipe is shut again before the first tick
  machine.set_recipe("iron-ore-melting")
  machine.insert{name = "iron-ore", count = 100}
  machine.insert{name = "calcite", count = 2}
end
SCENES["solar-foundries-noon"] = {name = S .. "solar-foundry", each = both(melting, pipe(-1, -3, "molten-iron", 0))}
SCENES["solar-foundries-switch"] = {name = S .. "solar-foundry", each = melting, daytime = SWITCH}
SCENES["foundries-noon"] = {name = "foundry", power = true, each = both(melting, pipe(-1, -3, "molten-iron", 0))}
for scene, name in pairs{["solar-foundries-night"] = S .. "solar-foundry", ["foundries-night"] = "foundry"} do
  SCENES[scene] = {name = name, power = true, daytime = 0.5, each = both(melting, pipe(-1, -3, "molten-iron", 0))}
end
SCENES["solar-foundries-dark"] = {name = S .. "solar-foundry", daytime = 0.5, each = melting}
for scene, daytime in pairs{noon = 0, switch = SWITCH} do
  SCENES["solar-foundries-and-furnaces-" .. scene] = {daytime = daytime > 0 and daytime or nil, build = function(count)
    local made = 0
    for i = 0, 2999 do ore(make(S .. "solar-furnace", i % 60 * 4 - 240, math.floor(i / 60) * 4)) end
    for i = 0, count - 1 do
      local one = make(S .. "solar-foundry", i % 25 * 7 + 10, math.floor(i / 25) * 7)
      if one then melting(one); made = made + 1 end
    end
    return made
  end}
end
-- An orchard whose first crop is in from the start, against beehives.
local function bearing(tree) tree.force.technologies["solarpunk-orchard"].researched, tree.crafting_progress = true, 0.9999 end
SCENES["orchards"] = {name = S .. "orchard-tree", pitch = 3, each = bearing}
-- Half-moons, each with a desert of its own to green: at work up to tick 108000, and finished after that (--first 109000).
SCENES["half-moons"] = {name = S .. "half-moon", pitch = 12, ground = "sand-1"}
-- Living walls in rows, as a wall stands: whole, against stone-walls; every one damaged and healing for ten minutes; and hit again and again.
local function hurt(wall) wall.damage(wall.max_health * 0.95, "enemy", "poison") end
SCENES["living-walls"] = {name = S .. "living-wall", pitch = {1, 3}}
SCENES["stone-walls"] = {name = "stone-wall", pitch = {1, 3}}
SCENES["living-walls-healing"] = {name = S .. "living-wall", pitch = {1, 3}, each = hurt}
-- Pocket forests of nine saplings: at work up to tick 36000, and finished after that (--first 38000).
SCENES["pocket-forests"] = {name = "tree-04", build = function(count)
  local across = math.ceil(math.sqrt(config.most))
  for i = 0, count - 1 do
    local x, y = i % across * 14 + 7.5, math.floor(i / across) * 14 + 7.5
    for dx = -2, 2, 2 do for dy = -2, 2, 2 do make(S .. "sapling", x + dx, y + dy) end end
  end
end}
-- Green bridges stand still. Root arches grow through the canopies' queue; the grown ones are clones, as an arch that is built starts anew.
SCENES["green-bridges"] = {name = S .. "green-bridge", pitch = {16, 8}}
SCENES["deer-walking"] = {name = S .. "green-bridge", pitch = {20, 8}, deer = true} -- a deer on each, off again every 600 ticks
SCENES["canopies-growing"] = {name = S .. "timber-canopy", pitch = 6}
SCENES["root-arches-growing"] = {name = S .. "root-arch", pitch = {5, 3}, pressure = 2000} -- with --space-age
SCENES["root-arches-grown"] = {name = S .. "root-arch-4", build = function(count)
  local across = math.ceil(math.sqrt(config.most))
  local first = make(S .. "root-arch-4", -20, -20.5, {raise_built = false})
  for i = 0, count - 1 do first.clone{position = {i % across * 5 + 2, math.floor(i / across) * 3 + 0.5}, create_build_effect_smoke = false} end
  first.destroy()
end}
SCENES["ice-figures"] = {name = S .. "ice-figures", pitch = 2} -- with --space-age, as the next
SCENES["figures-growing"] = {name = S .. "grown-figures", pitch = 2} -- with --space-age, as the next
SCENES["figures-grown"] = {name = S .. "grown-figures", build = function(count)
  local across = math.ceil(math.sqrt(config.most))
  for i = 0, count - 1 do make(S .. "grown-figures", i % across * 2 + 0.5, math.floor(i / across) * 2 + 0.5, {raise_built = false}).graphics_variation = 49 + i % 24 end
end}
-- Plots of 16 by 16 tiles of garden in air that lets them grow at full speed: ours, and with --space-age Gleba's.
SCENES["garden-plots"] = {build = function(count)
  local across = math.ceil(math.sqrt(config.most)) * 16
  for i = 0, count - 1 do
    local x, y = i * 16 % across, math.floor(i * 16 / across) * 16
    fill(S .. "garden-grass", x, y, x + 16, y + 16)
  end
end}
SCENES["spore-garden-plots"] = {build = function(count)
  surface = game.planets["gleba"].create_surface()
  surface.request_to_generate_chunks({128, 128}, 6)
  surface.force_generate_chunk_requests()
  for _, one in pairs(surface.find_entities()) do if one.type ~= "character" then one.destroy() end end
  local across = math.ceil(math.sqrt(config.most)) * 16
  fill("midland-turquoise-bark", 0, 0, across, across)
  for x = 0, across, 32 do for y = 0, across, 32 do surface.pollute({x, y}, 5000) end end
  for i = 0, count - 1 do
    local x, y = i * 16 % across, math.floor(i * 16 / across) * 16
    fill(S .. "spore-garden", x, y, x + 16, y + 16)
  end
end}
-- Feeding mycelium, with --space-age: each mound with ten biochambers at work round it, all of them kept going by the game's own chests and inserters. The web needs
-- a while, even in a hurry, so measure from 12000 on.
SCENES["feeding-mycelium"] = {build = function(count)
  surface = game.create_surface("bench-mycelium", {width = 1, height = 1})
  local across = math.ceil(math.sqrt(config.most))
  surface.request_to_generate_chunks({across * 16, across * 16}, across + 1)
  surface.force_generate_chunk_requests()
  fill("landfill", 0, 0, across * 32, across * 32)
  local up, down, quiet = defines.direction.north, defines.direction.south, {raise_built = false}
  local function chest(x, y, item)
    local one = make("infinity-chest", x, y, quiet)
    if item then one.set_infinity_container_filter(1, {name = item, count = 100, mode = "exactly"}) else one.remove_unfiltered_items = true end
  end
  for i = 0, config.most - 1 do
    local x, y = i % across * 32 + 16, math.floor(i / across) * 32 + 16
    make("electric-energy-interface", x - 13, y, quiet)
    for _, dx in pairs{-10, 8} do make("substation", x + dx, y, quiet) end
    for n = 0, 9 do
      local top, cx = n < 5, x - 5.5 + n % 5 * 3
      local cy, way = top and y - 2.5 or y + 2.5, top and -1 or 1
      make("biochamber", cx, cy).set_recipe("yumako-processing")
      make("fast-inserter", cx - 1, cy + 2 * way, {direction = top and up or down, raise_built = false}) chest(cx - 1, cy + 3 * way, "yumako")
      make("fast-inserter", cx + 1, cy + 2 * way, {direction = top and down or up, raise_built = false}) chest(cx + 1, cy + 3 * way)
    end
    if i < count then
      make(S .. "feeding-mycelium", x, y)
      make("fast-inserter", x - 1.5, y + 0.5, {direction = defines.direction.west, raise_built = false}) chest(x - 2.5, y + 0.5, "nutrients")
    end
  end
  remote.call("solarpunk-mycelium", "hurry", 1000)
  return count
end}
-- Culture tanks, with --space-age: each tends a patch of 48x48 tiles with a hundred drills on it, half of them where the ore has run out. All patches and drills are there
-- without a tank too, so the difference is what the tanks cost.
SCENES["culture-tank"] = {build = function(count)
  surface = game.create_surface("bench-culture", {width = 1, height = 1})
  local across = math.ceil(math.sqrt(config.most))
  surface.request_to_generate_chunks({across * 32, across * 32}, across * 2 + 2)
  surface.force_generate_chunk_requests()
  fill("landfill", 0, 0, across * 64, across * 64)
  for i = 0, config.most - 1 do
    local x0, y0 = i % across * 64 + 8, math.floor(i / across) * 64 + 8
    for x = 0, 47 do for y = 0, 47 do
      if y < 24 then surface.create_entity{name = "iron-ore", position = {x0 + x + 0.5, y0 + y + 0.5}, amount = 3000} end
    end end
    for n = 0, 99 do
      local drill = surface.create_entity{name = "burner-mining-drill", position = {x0 + 2 + n % 20 * 2.3, y0 + 2 + math.floor(n / 20) * 10}, force = "player"}
      if drill then drill.insert{name = "coal", count = 50} end
    end
    if i < count then
      local tank = make(S .. "culture-tank", x0 + 50, y0 + 20)
      tank.get_module_inventory().insert(S .. "mine-culture")
      tank.insert{name = "nutrients", count = 50}
    end
  end
  return count
end}
-- With --space-age. People who run east side by side, each on a row of their own, over the lit ice path or over concrete: what the light of their steps costs. Nobody watches
-- them here, so drawing it isn't measured.
for scene, name in pairs{["walkers-ice"] = S .. "ice-path", ["walkers-concrete"] = "concrete"} do
  SCENES[scene] = {build = function(count)
    surface.request_to_generate_chunks({200, config.most}, math.ceil(config.most / 32) + 8)
    surface.force_generate_chunk_requests()
    for _, one in pairs(surface.find_entities{{-10, -10}, {470, config.most * 2 + 10}}) do if one.type ~= "character" then one.destroy() end end
    fill(name, 0, 0, 460, config.most * 2)
    for i = 0, count - 1 do make("character", 2, i * 2 + 1, {raise_built = false}).walking_state = {walking = true, direction = defines.direction.east} end
  end}
end

-- 500 turbines on land, and beside them this many at sea, ten to a substation, or as many more on land.
local function turbines(count)
  for i = 0, count - 1 do
    local x, y = i % 50 * 5, -80 + math.floor(i / 50) * 5
    make(S .. "wind-turbine-2", x, y)
    if i % 2 == 0 then make("medium-electric-pole", x + 2.5, y + 2.5, {raise_built = false}) end
  end
end
SCENES["wind-on-land"] = {build = function(count) turbines(500 + count) return count end}
SCENES["wind-at-sea"] = {build = function(count)
  local across, most = 5, math.ceil(config.most / 10)
  turbines(500)
  fill("deepwater", -10, 0, across * 44 + 10, math.ceil(most / across) * 28 + 10)
  for i = 0, count / 10 - 1 do
    local x, y = i % across * 44, 4 + math.floor(i / across) * 28
    make(S .. "offshore-substation", x + 20, y + 21)
    for n = 0, 9 do make(S .. "offshore-wind-turbine", x + 4 + n % 5 * 8, y + 4 + math.floor(n / 5) * 8) end
  end
  return count
end}
-- With --space-age. Single tiles of the lit ice path beside as many of concrete, and the ice lantern beside the one of beeswax, by night.
for scene, name in pairs{["ice-path"] = S .. "ice-path", ["concrete-path"] = "concrete"} do
  SCENES[scene] = {daytime = 0.45, build = function(count)
    local across = math.ceil(math.sqrt(config.most))
    fill(name, 0, 0, across, math.floor(count / across))
    return math.floor(count / across) * across
  end}
end
SCENES["ice-lanterns-night"] = {name = S .. "ice-lantern", pitch = 2, daytime = 0.45}
SCENES["beeswax-lanterns-night"] = {name = S .. "beeswax-lantern", pitch = 2, daytime = 0.45}
-- With --space-age. Lightning flowers in a full storm on Fulgora: 2 tiles apart, side by side in one thick field, the storm without a flower near it, and
-- packed round a legendary collector, which draws most of the bolts. Beside them the launcher and the game's silo, at work and with a parcel or a rocket that waits (from tick 1300 on).
local function storm(step, off, collector)
  return {build = function(count)
    surface = game.planets["fulgora"].create_surface()
    surface.request_to_generate_chunks({0, 0}, 3)
    surface.force_generate_chunk_requests()
    for _, one in pairs(surface.find_entities()) do if one.type ~= "character" then one.destroy() end end
    fill("fulgoran-rock", -96, -96, 96, 96)
    surface.freeze_daytime, surface.daytime = true, off or 0.5
    if collector then make("lightning-collector", 0, 0, {quality = "legendary"}) end
    local across = math.ceil(math.sqrt(config.most + (collector and 4 or 0)))
    for i = 0, count - 1 do make(S .. "lightning-flowers", (i % across - across / 2) * step + 0.5, (math.floor(i / across) - across / 2) * step + 0.5) end
  end}
end
SCENES["flowers-storm"], SCENES["flowers-field-storm"], SCENES["flowers-calm"] = storm(2), storm(1), storm(2, 0)
SCENES["flowers-collector"] = storm(1, nil, true)
for scene, name in pairs{launchers = S .. "electric-launcher", silos = "rocket-silo"} do
  local function stocked(progress)
    return function(silo)
      for _, part in pairs{"processing-unit", "low-density-structure", "rocket-fuel"} do silo.insert{name = part, count = 100} end
      if progress then silo.rocket_parts = progress end
    end
  end
  SCENES[scene .. "-working"] = {name = name, pitch = 10, power = true, each = stocked()}
  SCENES[scene .. "-waiting"] = {name = name, pitch = 10, power = true, each = stocked(scene == "silos" and 50 or 1)}
end
-- The retrofit workbench beside the assembling machine 1, both at the same kiln, each from its own recipe: at work, with nothing to do, and
-- with a recipe but no parts. The parts last for 2,400 ticks.
local function kilns(recipe, stones)
  return function(machine)
    machine.set_recipe(recipe)
    for _, parts in ipairs{stones, {["iron-plate"] = 5, ["copper-plate"] = 5, ["iron-gear-wheel"] = 2}} do
      for name, count in pairs(parts) do machine.insert{name = name, count = count * 20} end
    end
  end
end
for scene, row in pairs{
  workbenches = {S .. "retrofit-workbench", S .. "retrofit-solar-kiln", {["stone-furnace"] = 1, ["stone-brick"] = 5}},
  ["assembling-machines-1"] = {"assembling-machine-1", S .. "solar-kiln", {["stone-brick"] = 10}},
} do
  SCENES[scene .. "-working"] = {name = row[1], pitch = 4, power = true, each = kilns(row[2], row[3])}
  SCENES[scene .. "-empty"] = {name = row[1], pitch = 4, power = true}
  SCENES[scene .. "-without-parts"] = {name = row[1], pitch = 4, power = true, each = plant(row[2])}
end
-- What only stands there, by turns: it should cost nothing.
local STILL = {"hedge", "hedge-arch", "garden-clutter", "retired-gun-turret", "topiary", "beeswax-lantern", "timber-bench", "timber-signpost", "timber-fence", "timber-wall"}
SCENES["still-things"] = {name = S .. "hedge", pitch = 5, build = function(count)
  local across, made = math.ceil(math.sqrt(config.most)), 0
  for i = 0, count - 1 do
    if make(S .. STILL[i % #STILL + 1], i % across * 5 + 2.5, math.floor(i / across) * 5 + 2.5) then made = made + 1 end
  end
  return made
end}

-- On a space platform in the sun, only with --space-age.
local function aboard(name, each)
  return {build = function(count)
    local platform = game.forces.player.create_space_platform{name = "bench", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    platform.apply_starter_pack()
    surface = platform.surface
    local side = math.ceil(math.sqrt(config.most))
    local tiles = {}
    for x = 20, 20 + side * 6 do for y = 20, 20 + side * 8 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    surface.set_tiles(tiles)
    local made = 0
    for i = 0, count - 1 do
      local one = make(name, 24 + i % side * 6, 25 + math.floor(i / side) * 8)
      if one then made = made + 1; each(one) end
    end
    return made
  end, name = name}
end
SCENES["sun-boilers"] = aboard(S .. "sun-boiler", function(m) m.insert_fluid{name = "water", amount = 1e5} end)

-- Ports with all their ground green, that replace dead trees: three on every spot. They look over their land twice first, which
-- takes 2,420 ticks, so measure from 3600 on. With --space-age they use seeds, which on_nth_tick(300) brings, and it takes
-- the wood away.
SCENES["ports-replanting"] = {name = S .. "restoration-port", pitch = 110, feed = true, each = function(port)
  SCENES["ports-at-work"].each(port)
  local at = port.position
  for x = -52.5, 52.5, 5 do for y = -52.5, 52.5, 5 do
    if math.max(math.abs(x), math.abs(y)) > 12 then
      for i = -1, 1 do surface.create_entity{name = "dead-grey-trunk", position = {at.x + x + i * 1.5, at.y + y + i * 0.5}, force = "neutral"} end
    end
  end end
end}

require("journey")(SCENES, config, make)

SCENES["ports-at-rest"] = {name = S .. "restoration-port", pitch = 110, each = SCENES["ports-at-work"].each}

-- Trains -------------------------------------------------------------------------------------------

local EAST, WEST = defines.direction.east, defines.direction.west

-- `count` locomotives: two a train, back and forth between two stops 200 tiles apart.
local function driving(name, fuel, post) -- with `post`, one of these for each locomotive at both stops
  return function(count)
    if post then
      for _, side in pairs{-1, 1} do
        for y = 10, config.most * 3 + 28, 18 do make("substation", side * 94, y, {raise_built = false}) end
        make("electric-energy-interface", side * 98, 4, {raise_built = false})
        make("substation", side * 94, 4, {raise_built = false})
      end
    end
    for i = 1, config.most / 2 do
      local y = i * 6
      for x = -101, 101, 2 do make("straight-rail", x, y, {direction = EAST, raise_built = false}) end
      for _, stop in pairs{{x = 97, side = 2, direction = EAST}, {x = -97, side = -2, direction = WEST}} do
        make("train-stop", stop.x, y + stop.side, {direction = stop.direction}).backer_name = "bench-" .. i .. "-" .. stop.side
      end
      if post and i <= count / 2 then
        for _, x in pairs{-90.5, 90.5} do for _, dy in pairs{-2.5, 2.5} do make(post, x, y + dy) end end
      end
      if i <= count / 2 then
        local wait, at = {{type = "time", ticks = 240 + i * 53 % 190}}, i * 37 % 60 * 2 - 60
        local first = make(name, at, y, {direction = EAST})
        local second = make(name, at - 7, y, {direction = WEST})
        if fuel then for _, loco in pairs{first, second} do loco.insert{name = "nuclear-fuel", count = 3} end end
        first.train.schedule = {current = i % 2 + 1, records =
          {{station = "bench-" .. i .. "-2", wait_conditions = wait}, {station = "bench-" .. i .. "--2", wait_conditions = wait}}}
        first.train.manual_mode = false
      end
    end
  end
end

-- Locomotives alone on a piece of rail, beside a charging post or not. `charge` is a share of a full battery. They wait
-- for a schedule, as automatic trains do at a stop, unless they are parked by hand.
local function parked(post, charge, by_hand)
  return function(count)
    local side = math.ceil(math.sqrt(config.most))
    for i = 0, config.most - 1 do
      local x, y = i % side * 14 - side * 7, math.floor(i / side) * 10
      x = x - x % 2 + 1
      for dx = -4, 4, 2 do make("straight-rail", x + dx, y + 1, {direction = EAST, raise_built = false}) end
      if post and i < count then make(S .. "charging-post", x - 2.5 + (config.scene == "locomotives-out-of-reach" and 5 or 0), y + 3.5) end
      if i < count then
        local loco = make(S .. "solar-locomotive", x, y + 1, {direction = EAST})
        if loco then
          loco.burner.remaining_burning_fuel = loco.burner.currently_burning.name.fuel_value * charge
          loco.train.manual_mode = by_hand or false
        end
      end
    end
    for x = -side * 7 - 9, side * 7 + 9, 18 do
      for y = -8, side * 10 + 18, 10 do make("substation", x - x % 2, y, {raise_built = false}) end
    end
    make("electric-energy-interface", -side * 7 - 20, -8, {raise_built = false})
    make("substation", -side * 7 - 16, -8, {raise_built = false})
  end
end

SCENES["trains-solar"] = {build = driving(S .. "solar-locomotive")}
SCENES["trains-posts"] = {build = driving(S .. "solar-locomotive", false, S .. "charging-post")} -- busy stops, with a cable that swings twice at each
SCENES["trains-quick-posts"] = {build = driving(S .. "solar-locomotive", false, S .. "quick-charging-post")} -- with --space-age
SCENES["trains-researched"] = {build = function(count) -- with every level of electric traction that has an end
  for name, technology in pairs(game.forces.player.technologies) do
    if name:find("^solarpunk%-electric%-traction") then technology.researched = true end
  end
  return driving(S .. "solar-locomotive")(count)
end}
SCENES["trains-vanilla"] = {build = driving("locomotive", true)}
SCENES["locomotives-parked"] = {build = parked(false, 1)}
SCENES["locomotives-by-hand"] = {build = parked(false, 1, true)}
SCENES["locomotives-charging"] = {build = parked(true, 0.1)}
SCENES["locomotives-charged"] = {build = parked(true, 1)}
SCENES["locomotives-out-of-reach"] = {build = parked(true, 1)} -- a free post beside it, but the plug does not reach the socket

-- Dirty air over ground and trees that nobody built anything on: what the mod does by itself on any map.
-- "wild" is 625 chunks, "wild-large" 10,000, as round a big factory.
local function wild(half) return {build = function(count)
  if half > 480 then
    surface.request_to_generate_chunks({0, 0}, math.ceil(half / 32))
    surface.force_generate_chunk_requests()
  end
  for i = 1, count do
    surface.create_entity{name = "tree-01", position = {-half + i * 37 % (2 * half) + math.random(), -half + i * 91.7 % (2 * half) + math.random()}}
  end
  for x = -half, half, 32 do for y = -half, half, 32 do surface.pollute({x, y}, 5000) end end
end} end
SCENES["wild"], SCENES["wild-large"] = wild(400), wild(1600)

-- The usual scene: rows on a square ------------------------------------------------------------------

local function rows(scene, count)
  local prototype = prototypes.entity[scene.name]
  local pitch = scene.pitch or math.max(prototype.tile_width, prototype.tile_height) + 1
  local across, down = pitch, pitch
  if type(pitch) == "table" then across, down = pitch[1], pitch[2] end
  local columns = math.ceil(math.sqrt(config.most * (scene.power and 1.3 or 1) * down / across))
  local width = columns * across
  local height = math.ceil(config.most * (scene.power and 1.3 or 1) / columns) * down
  if math.max(width, height) > 500 then -- more than the map has so far
    surface.request_to_generate_chunks({width / 2, height / 2}, math.ceil(math.max(width, height) / 64) + 2)
    surface.force_generate_chunk_requests()
  end
  if scene.ground then fill(scene.ground, 0, 0, width, height) end
  if scene.load then
    for x = 0, width + 18, 18 do for y = 0, height + 18, 18 do make("substation", x, y, {raise_built = false}) end end
    local burden = make("electric-energy-interface", -4, 0, {raise_built = false})
    burden.power_production, burden.power_usage, burden.electric_buffer_size = 0, 1e9, 1e10
  end
  if scene.power then
    for x = 0, width + 18, 18 do for y = 0, height + 18, 18 do make("substation", x, y, {raise_built = false}) end end
    make("electric-energy-interface", -4, 0, {raise_built = false})
  end
  local options = {auto_connect = scene.wires}
  local made, row = 0, 0
  while made < count do
    if row * down > 4 * height + 100 then break end
    for column = 0, columns - 1 do
      local at = {(column + 0.5) * across, (row + 0.5) * down}
      if scene.before and made < count then scene.before(at[1], at[2]) end
      if made < count and surface.can_place_entity{name = scene.name, position = at, force = "player"} then
        local one = make(scene.name, at[1], at[2], options)
        if one then
          made = made + 1
          if scene.each then scene.each(one) end
        end
      end
    end
    row = row + 1
  end
  return made
end

script.on_init(function()
  game.map_settings.enemy_expansion.enabled = false
  surface = game.create_surface("bench", {
    default_enable_all_autoplace_controls = false, starting_area = 1, water = 0,
    autoplace_settings = {
      entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false},
      tile = {treat_missing_as_default = false, settings = {["grass-1"] = {}}},
    },
  })
  surface.request_to_generate_chunks({0, 0}, config.chunks or 16)
  surface.force_generate_chunk_requests()
  game.forces.player.enable_all_recipes()
  local scene = SCENES[config.scene] or {name = config.scene}
  surface.daytime = scene.daytime or 0
  surface.freeze_daytime = not scene.daytime
  if scene.pressure then surface.set_property("pressure", scene.pressure) end
  local made = scene.build and (scene.build(config.count) or config.count) or rows(scene, config.count)
  log("BENCHUNIT " .. made)
  -- How many the game updates, by name: hidden parts and what goes with a building too.
  local seen = {}
  for _, entity in pairs(surface.find_entities_filtered{type = "tree", invert = true}) do
    local of = seen[entity.name] or {0, 0, 0}
    seen[entity.name] = of
    of[1] = of[1] + 1
    if entity.is_updatable then
      of[2] = of[2] + 1
      if entity.active then of[3] = of[3] + 1 end
    end
  end
  for name, of in pairs(seen) do log("BENCHCENSUS|" .. name .. "|" .. of[1] .. "|" .. of[2] .. "|" .. of[3]) end
end)

if (SCENES[config.scene] or {}).feed then
  script.on_nth_tick(300, function()
    for _, port in pairs(game.get_surface("bench").find_entities_filtered{name = S .. "restoration-port"}) do
      local recipe = port.get_recipe()
      if recipe and recipe.name == S .. "replanting-flight" then
        port.get_inventory(defines.inventory.crafter_input).insert{name = "tree-seed", count = 20}
        port.get_output_inventory().clear()
      end
    end
  end)
end

if (SCENES[config.scene] or {}).deer then
  script.on_nth_tick(600, function()
    for _, bridge in pairs(game.get_surface("bench").find_entities_filtered{name = S .. "green-bridge"}) do
      remote.call("solarpunk-ambient-life", "deer", bridge, 2)
    end
  end)
end

script.on_nth_tick(599, function(event) -- after a while: working, asleep or full
  if event.tick == 0 then return end
  local bench, seen = game.get_surface("bench"), {}
  for _, platform in pairs(game.forces.player.platforms) do bench = platform.surface end
  local scene = SCENES[config.scene] or {name = config.scene}
  -- How many trains hang on a post, by the bars its gauge shows.
  for _, drawn in pairs(script.active_mods["solarpunk"] and rendering.get_all_objects("solarpunk") or {}) do
    local bars = drawn.type == "sprite" and drawn.sprite:match("gauge%-%d")
    if bars then seen[bars] = (seen[bars] or 0) + 1 end
  end
  for _, entity in pairs(scene.name and bench.find_entities_filtered{name = scene.name} or {}) do
    local status = "none"
    for key, value in pairs(defines.entity_status) do if value == entity.status then status = key end end
    seen[status] = (seen[status] or 0) + 1
  end
  for status, count in pairs(seen) do log("BENCHSTATUS|" .. status .. "|" .. count) end
  script.on_nth_tick(599, nil)
end)
