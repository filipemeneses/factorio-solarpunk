-- A large, busy base with every part of the mod that has a script, for dev/bench/bench.py base.
-- bench.py writes config.lua beside this file: {scale = how many times the counts below, players = how many characters,
-- newer = true for what came after 0.17 as well, south of the ponds (bench.py base --newer)}.
--
-- The surface "bench", from west to east: polluted grey woods, the town with its gardens, players and machines (the
-- railway to the north, ponds of sun lilies to the south), and a desert that restoration ports are greening.

local scale = require("config").scale
local newer = require("config").newer
local floor, random = math.floor, math.random
local function count(n) return math.max(1, floor(n * scale + 0.5)) end

local MACHINES = -- in rows south of the gardens
{
  {"solarpunk-wind-pole", 1000}, {"solarpunk-wind-turbine", 200}, {"solarpunk-timber-wind-turbine", 100},
  {"solarpunk-sunflower-tracker", 500}, {"solarpunk-solar-furnace", 200}, {"solarpunk-solar-kiln", 100},
  {"solarpunk-rainwater-collector", 100}, {"solarpunk-biogas-digester", 60}, {"solarpunk-daisugi-grove", 20},
  {"solarpunk-planter-box", 300}, {"solarpunk-solar-rover", 10},
}
local IN_GARDENS = -- scattered over them
{
  {"solarpunk-beehive", 60}, {"solarpunk-timber-fence", 300}, {"solarpunk-timber-bench", 60}, {"solarpunk-timber-signpost", 40},
  {"solarpunk-garden-pond", 20}, {"solarpunk-wind-pole", 60}, {"solarpunk-planter-box", 60},
}
local PORTS, TRAINS, LILIES = 16, 30, 100
local PLAYERS = require("config").players or 4
local GARDEN = 96 -- tiles from the middle to the edge of the gardens

local surface
local function make(name, x, y, options)
  local new = {name = name, position = {x, y}, force = "player", raise_built = true}
  for key, value in pairs(options or {}) do new[key] = value end
  return surface.create_entity(new)
end

local function fill(name, left, top, right, bottom)
  local tiles = {}
  for x = left, right - 1 do for y = top, bottom - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
  surface.set_tiles(tiles, false, false, false, true)
end

local WATERED =
{
  ["solarpunk-daisugi-grove"] = 1e5, ["solarpunk-restoration-port"] = 1e6,
}

local function machines()
  local y = GARDEN + 20
  for _, kind in ipairs(MACHINES) do
    local prototype = prototypes.entity[kind[1]]
    local wide, high, x = prototype.tile_width + 1, prototype.tile_height + 1, -200
    local made = 0
    for _ = 1, count(kind[2]) do
      local machine = make(kind[1], x + wide / 2, y + high / 2)
      if machine then
        made = made + 1
        if WATERED[kind[1]] then machine.insert_fluid{name = "water", amount = WATERED[kind[1]]} end
        if prototype.type == "furnace" and kind[1]:find("solar") then machine.insert{name = "iron-ore", count = 50} end
      end
      x = x + wide
      if x > 200 then x, y = -200, y + high end
    end
    y = y + high + 2
    log("BENCHBASE " .. kind[1] .. " " .. made)
  end
  for x = -198, 198, 16 do
    for row = GARDEN + 18, y, 16 do
      local at = surface.find_non_colliding_position("substation", {x, row}, 8, 1)
      if at then make("substation", at.x, at.y, {raise_built = false}) end
    end
  end
  return y
end

local function gardens()
  -- Lawns that still grow, with older flowers in the middle.
  fill("solarpunk-garden-grass", -GARDEN, -GARDEN, GARDEN, GARDEN)
  fill("solarpunk-flower-meadow", -64, -64, 64, 64)
  fill("solarpunk-flower-carpet", -32, -32, 32, 32)
  for _, kind in ipairs(IN_GARDENS) do
    for _ = 1, count(kind[2]) do
      local at = {random(-GARDEN, GARDEN), random(-GARDEN, GARDEN)}
      if surface.can_place_entity{name = kind[1], position = at, force = "player"} then make(kind[1], at[1], at[2]) end
    end
  end
end

local function railway()
  for i = 1, count(TRAINS) do
    local y = -GARDEN - 15 - i * 12
    if y < -560 then break end
    for x = -101, 101, 2 do make("straight-rail", x, y, {direction = defines.direction.east, raise_built = false}) end
    for _, stop in pairs{{x = 97, side = 2, direction = defines.direction.east}, {x = -97, side = -2, direction = defines.direction.west}} do
      make("train-stop", stop.x, y + stop.side, {direction = stop.direction}).backer_name = "bench-" .. i .. "-" .. stop.side
    end
    -- Trains of a real railway don't all leave in the same tick.
    local wait, at = {{type = "time", ticks = 240 + i * 53 % 190}}, i * 37 % 60 * 2 - 60
    local first = make("solarpunk-solar-locomotive", at, y, {direction = defines.direction.east})
    make("solarpunk-solar-locomotive", at - 7, y, {direction = defines.direction.west})
    for _, x in pairs{91, 84, -91, -84} do make("solarpunk-charging-post", x - 0.5, y + 3.5) end
    first.train.schedule = {current = i % 2 + 1, records =
      {{station = "bench-" .. i .. "-2", wait_conditions = wait}, {station = "bench-" .. i .. "--2", wait_conditions = wait}}}
    first.train.manual_mode = false
  end
end

local function desert()
  local side = math.ceil(math.sqrt(count(PORTS)))
  fill("sand-1", 260, -220, 260 + side * 110, -220 + side * 110)
  for i = 0, count(PORTS) - 1 do
    local x, y = 260 + 55 + i % side * 110, -220 + 55 + floor(i / side) * 110
    local port = make("solarpunk-restoration-port", x, y)
    make("substation", x + 6, y + 6, {raise_built = false})
    make("electric-energy-interface", x + 10, y + 6, {raise_built = false})
    port.insert_fluid{name = "water", amount = 1e6}
    make("infinity-pipe", x + 2.5, y - 0.5, {raise_built = false}).set_infinity_pipe_filter{name = "water", percentage = 1}
  end
end

local function woods()
  for x = -600, -240, 5 do
    for y = -200, 200, 5 do
      local tree = surface.create_entity{name = "tree-01", position = {x, y}}
      -- Half stand in the cloud. The others, in clean air, are on the mend.
      if tree then tree.tree_gray_stage_index, tree.tree_stage_index = tree.tree_gray_stage_index_max, 3 end
    end
  end
  for x = -600, -430, 32 do for y = -200, 200, 32 do surface.pollute({x, y}, 5000) end end
end

local function lilies(y)
  fill("water", -200, y + 10, 200, y + 60)
  for i = 0, count(LILIES) - 1 do make("solarpunk-sun-lily", -190 + i % 40 * 9.5, y + 18 + floor(i / 40) * 9) end
end

-- What came after 0.17, each in rows of its own: {name, how many, tiles from one to the next, what each one gets}.
local function hurt(wall) wall.damage(wall.max_health * 0.95, "enemy", "poison") end
local function melting(foundry)
  foundry.force.technologies["foundry"].researched = true
  foundry.set_recipe("iron-ore-melting")
  foundry.insert{name = "iron-ore", count = 100}
  foundry.insert{name = "calcite", count = 2}
end
local function fed(mound) mound.insert{name = "nutrients", count = 50} end
local function tended(tank) -- two ores that touch, and a few drills that have to be brought what lies out of their reach
  local at, food = tank.position, {name = "nutrients", count = 50}
  for x = -12, 11 do for y = -14, -3 do surface.create_entity{name = x < 0 and "iron-ore" or "copper-ore", position = {at.x + x + 0.5, at.y + y + 0.5}, amount = 300} end end
  make("electric-energy-interface", at.x - 8, at.y)
  make("substation", at.x - 5, at.y)
  for x = -10.5, 10.5, 7 do make("burner-mining-drill", at.x + x, at.y - 3).insert{name = "coal", count = 50} end
  tank.get_module_inventory().insert("solarpunk-mine-culture")
  tank.insert(food)
end
local NEWER =
{
  {"living-wall", 2000, 1}, {"living-wall", 300, 1, hurt}, {"solar-canopy", 200, 6}, {"timber-canopy", 100, 6}, {"topiary", 200, 3},
  {"half-moon", 40, 12}, {"green-bridge", 10, 16}, {"journey-tree", 10, 32}, {"hedge-arch", 40, 5},
  {"solar-foundry", 60, 6, melting}, {"electric-launcher", 10, 9}, {"feeding-mycelium", 40, 16, fed}, {"root-arch", 40, 6},
  {"culture-tank", 20, 30, tended}, {"grown-figures", 200, 2}, {"lightning-flowers", 200, 2}, {"ember-lantern", 200, 3},
}
local function later_things(y)
  for _, kind in ipairs(NEWER) do
    local name, made, x, pitch = "solarpunk-" .. kind[1], 0, -200, kind[3]
    local prototype = prototypes.entity[name]
    if prototype then
      local down = math.max(prototype.tile_height + 1, pitch > 1 and pitch or 3)
      for _ = 1, count(kind[2]) do
        local one = make(name, x + prototype.tile_width / 2, y + prototype.tile_height / 2)
        if one and one.valid then
          made = made + 1
          if kind[4] then kind[4](one) end
          if kind[1] == "feeding-mycelium" then
            for i = 0, 3 do -- biochambers at work, for one load of fruit
              local eater = make("biochamber", x - 4.5 + i % 2 * 11, y - 1.5 + floor(i / 2) * 4)
              if eater then eater.set_recipe("yumako-processing") eater.insert{name = "yumako", count = 100} end
            end
          end
        end
        x = x + pitch
        if x > 200 then x, y = -200, y + down end
      end
      y = y + down + 3
      log("BENCHBASE " .. name .. " " .. made)
    end
  end
  for i = 0, count(60) - 1 do -- pocket forests of nine saplings
    local cx, cy = -190 + i % 28 * 14, y + 6 + floor(i / 28) * 14
    for dx = -2, 2, 2 do for dy = -2, 2, 2 do make("solarpunk-sapling", cx + dx, cy + dy) end end
  end
  y = y + 14 * math.ceil(count(60) / 28) + 10
  local farms = count(10) -- ten turbines at sea to a substation
  fill("deepwater", -210, y, 210, y + 30 * math.ceil(farms / 9) + 10)
  for i = 0, farms - 1 do
    local x, top = -200 + i % 9 * 44, y + 6 + floor(i / 9) * 30
    make("solarpunk-offshore-substation", x + 20, top + 21)
    for n = 0, 9 do make("solarpunk-offshore-wind-turbine", x + 4 + n % 5 * 8, top + 4 + floor(n / 5) * 8) end
  end
  log("BENCHBASE solarpunk-offshore-wind-turbine " .. surface.count_entities_filtered{name = "solarpunk-offshore-wind-turbine"})
end

-- One of them drives in circles with a pet on the back of the car.
local function driver()
  local car = make("car", -700, -700, {raise_built = false})
  car.insert{name = "coal", count = 50}
  local person = make("character", -700, -697, {raise_built = false})
  remote.call("solarpunk-pets", "add", "bench-rider", {animal = "dog", coat = "tan", surface = "bench", leader = person, position = {x = -702, y = -697}})
  car.set_driver(person)
  car.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.right}
end

-- A pet that waits by a body, with its owner in sight but not near.
local function mourner()
  if not remote.interfaces["solarpunk-pets"].wait_by then return end -- 0.15.2 and before
  local person = make("character", -700, -740, {raise_built = false})
  local corpse = surface.create_entity{name = "character-corpse", position = {-730, -740}, inventory_size = 1}
  corpse.get_inventory(defines.inventory.character_corpse).insert("coal")
  remote.call("solarpunk-pets", "add", "bench-waits", {animal = "cat", coat = "black", surface = "bench", leader = person, position = {x = -722, y = -738}})
  remote.call("solarpunk-pets", "wait_by", "bench-waits", corpse)
end

local function people()
  storage.people = {}
  for i = 1, PLAYERS do
    local person = make("character", ((i - 1) % 2 - 0.5) * 60, (floor((i - 1) / 2) - 0.5) * 60, {raise_built = false})
    storage.people[i] = person
    remote.call("solarpunk-pets", "add", "bench-" .. i, {
      animal = i % 2 == 0 and "cat" or "dog", coat = "ginger", surface = "bench", leader = person,
      position = {x = person.position.x + 2, y = person.position.y},
    })
  end
end

script.on_init(function()
  game.map_settings.enemy_expansion.enabled = false
  surface = game.create_surface("bench", {
    default_enable_all_autoplace_controls = false, starting_area = 1, water = 0, width = 1800, height = 1800,
    autoplace_settings = {
      entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false},
      tile = {treat_missing_as_default = false, settings = {["grass-1"] = {}}},
    },
  })
  surface.request_to_generate_chunks({0, 0}, 24)
  surface.force_generate_chunk_requests()
  surface.daytime = 0.2 -- dusk begins at 0.25, tick 1250: the trackers and furnaces change in the measured time
  gardens()
  local south = machines()
  lilies(south)
  if newer then later_things(south + 70) end
  railway()
  desert()
  woods()
  people()
  driver()
  mourner()
end)

-- The players walk about, with short stops.
local WAYS = {0, 2, 4, 6, 8, 10, 12, 14}
script.on_nth_tick(60, function(event)
  for i, person in ipairs(storage.people) do
    local turn = floor(event.tick / 60)
    if person.valid then person.walking_state = {walking = (turn + i) % 6 ~= 0, direction = WAYS[(turn + i * 3) % 8 + 1]} end
  end
end)
