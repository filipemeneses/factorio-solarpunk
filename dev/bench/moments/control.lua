-- What single moments cost, for dev/bench/bench.py moments: one blueprint, many tiles laid by another mod, a building set
-- down. It runs with and without Solarpunk, so that the difference is ours.
--
-- A script can't read a profiler: the results go to the log as "MOMENT|name|how many|Duration: x ms". "WATCH|name|how many|
-- first tick|last tick" asks bench.py for the engine's own script time in those ticks instead, for what happens later.

local S, OURS = "solarpunk-", script.active_mods["solarpunk"] ~= nil
local ROUNDS = 3
local s

local function timed(name, count, run)
  local profiler = helpers.create_profiler()
  run()
  profiler.stop()
  log{"", "MOMENT|", name, "|", count, "|", profiler}
end

local function put(name, x, y, raise, options)
  local new = {name = name, position = {x, y}, force = "player", raise_built = raise or nil, create_build_effect_smoke = false}
  for key, value in pairs(options or {}) do new[key] = value end
  return s.create_entity(new)
end

local function square(name, left, top, side)
  local tiles = {}
  for x = left, left + side - 1 do for y = top, top + side - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
  return tiles
end

-- A blueprint of an area with this many belts, with or without trees, and what our script does when it is made.
local function blueprint(name, left, count, trees)
  local side = math.ceil(math.sqrt(count))
  local area = {{left, 0}, {left + side, side}}
  return function(round)
    if round == 1 then
      local made = 0
      for x = 0, side - 1 do for y = 0, side - 1 do
        if made < count then put("transport-belt", left + x + 0.5, y + 0.5); made = made + 1 end
      end end
      for i = 1, trees do put("tree-04", left + i * 7 % side + 0.5, i * 13 % side + 0.5, false, {force = "neutral"}) end
    end
    local inventory = game.create_inventory(1)
    inventory.insert("blueprint")
    local stack, mapping = inventory[1], nil
    timed("game: " .. name, 1, function() mapping = stack.create_blueprint{surface = s, force = "player", area = area} end)
    -- Our script looks at one source that is still there. Handing all of them over would take longer than its work.
    mapping = {mapping[1]}
    if OURS then
      timed("ours: " .. name, 1, function() remote.call("solarpunk-tree-blueprints", "capture", stack, s, area, mapping, true) end)
    end
    inventory.destroy()
  end
end

-- A blueprint pasted as ghosts, told to all scripts, as the game does for a player: an event for every ghost.
local function paste(name, left, count, what)
  local inventory
  return function(round)
    local side = math.ceil(math.sqrt(count))
    if not inventory then
      inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      local entities = {}
      for i = 0, count - 1 do entities[#entities + 1] = {entity_number = i + 1, name = what, position = {i % side + 0.5, math.floor(i / side) + 0.5}} end
      inventory[1].set_blueprint_entities(entities)
    end
    for _, raise in ipairs{false, true} do
      local ghosts
      timed("paste, " .. (raise and "told: " or "silent: ") .. name, count, function()
        ghosts = inventory[1].build_blueprint{surface = s, force = "player", position = {left + side / 2, side / 2}, raise_built = raise, skip_fog_of_war = false}
      end)
      if round == 1 and raise then log("PROOF|ghosts of " .. name .. "|" .. #ghosts) end
      for _, one in pairs(ghosts) do if one.valid then one.destroy() end end
    end
  end
end

-- One building many times, first without telling any script, then telling them.
local function build(name, pitch, count, tile)
  return function(round)
    if not prototypes.entity[name] then return end
    local across, top = math.floor(300 / pitch), 200
    if tile and round == 1 then s.set_tiles(square(tile, 0, top, 90), false) end
    for _, raise in ipairs{false, true} do
      local made = {}
      timed((raise and "told: " or "silent: ") .. name, count, function()
        for i = 0, count - 1 do
          made[#made + 1] = put(name, i % across * pitch + pitch / 2 % 1, top + math.floor(i / across) * pitch + pitch / 2 % 1, raise)
        end
      end)
      timed((raise and "removed after told: " or "removed: ") .. name, count, function()
        for _, one in pairs(made) do if one.valid then one.destroy{raise_destroy = raise} end end
      end)
    end
  end
end

local CASES =
{
  blueprint("blueprint, 1,000 belts", 0, 1000, 0),
  blueprint("blueprint, 10,000 belts", 200, 10000, 0),
  blueprint("blueprint, 10,000 belts and 500 trees", 400, 10000, 500),
  function(round)
    local names = {"stone-path", "concrete"}
    local tiles = square(names[round % 2 + 1], -400, 0, 100)
    timed("tiles, silent", #tiles, function() s.set_tiles(tiles, false, false, false, false) end)
    tiles = square(names[(round + 1) % 2 + 1], -400, 0, 100)
    timed("tiles, told", #tiles, function() s.set_tiles(tiles, false, false, false, true) end)
  end,
  paste("10,000 belts", 100, 10000, "transport-belt"),
  paste("2,000 poles", 100, 2000, "small-electric-pole"),
  build("steel-chest", 2, 400),
  build("stone-wall", 1, 400),
  build("transport-belt", 1, 400),
  build(S .. "wind-pole", 6, 100),
  build(S .. "sunflower-tracker", 3, 100),
  build(S .. "planter-box", 2, 100),
  build(S .. "timber-fence", 1, 100),
  build(S .. "hedge", 1, 100),
  build(S .. "hedge-arch", 5, 100),
  build(S .. "solar-furnace", 4, 100),
  build(S .. "daisugi-grove", 8, 60),
  build(S .. "charging-post", 4, 100),
  build(S .. "timber-canopy", 7, 60),
  build(S .. "solar-canopy", 7, 60),
  build(S .. "garden-pond", 8, 60),
  build(S .. "beehive", 3, 100),
  build(S .. "topiary", 3, 100),
  build(S .. "half-moon", 5, 400, "sand-1"),
  build(S .. "restoration-port", 12, 20),
  build(S .. "living-wall", 1, 400),
  -- An attack: every wall hit once in one tick, then all of them again. Without us, stone walls.
  function()
    local walls = {}
    for i = 0, 499 do walls[i + 1] = put(OURS and S .. "living-wall" or "stone-wall", -150.5 + i % 100, 650.5 + math.floor(i / 100) * 2, true) end
    for _, what in ipairs{"first", "second"} do
      timed("500 walls hit, the " .. what .. " time", 500, function() for _, wall in ipairs(walls) do wall.damage(20, "enemy", "poison") end end)
    end
    timed("500 walls in a fire", 500, function() for _, wall in ipairs(walls) do wall.damage(20, "enemy", "fire") end end)
    for _, wall in ipairs(walls) do wall.destroy() end
  end,
  -- Gates in one long row, one after another, as a player drags them.
  function()
    if not OURS then return end
    local row = {}
    timed("gates in a row", 60, function()
      for i = 0, 59 do put(S .. "timber-fence-gate", -100.5 + i, 300.5, true, {direction = defines.direction.east}) end
    end)
    for _, gate in pairs(s.find_entities_filtered{type = "gate", area = {{-110, 298}, {-30, 303}}}) do gate.destroy() end
  end,
  function()
    local trees = {}
    for i = 1, 1000 do trees[i] = put("tree-04", 100 + i % 40, 400 + math.floor(i / 40), false, {force = "neutral"}) end
    timed("1,000 trees marked for removal", 1000, function() for _, one in pairs(trees) do one.order_deconstruction("player") end end)
    for _, one in pairs(trees) do if one.valid then one.destroy() end end
  end,
  -- A force that dies: every script hears of each.
  function()
    local biters = {}
    for i = 1, 200 do biters[i] = put("small-biter", -200 + i % 20, 400 + math.floor(i / 20), false, {force = "enemy"}) end
    timed("200 biters die", 200, function() for _, one in pairs(biters) do if one.valid then one.die() end end end)
  end,
}

script.on_init(function()
  s = game.create_surface("moments", {
    default_enable_all_autoplace_controls = false, starting_area = 1, water = 0,
    autoplace_settings = {
      entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false},
      tile = {treat_missing_as_default = false, settings = {["grass-1"] = {}}},
    },
  })
  storage.surface, storage.shooters, storage.ports = s, {}, {}
  s.request_to_generate_chunks({100, 150}, 20)
  s.force_generate_chunk_requests()
  game.forces.player.enable_all_recipes()
  put("electric-energy-interface", 30, 610)
  put("substation", 24, 606)
  put("roboport", 28, 602).insert{name = "construction-robot", count = 300}
  local box = put("passive-provider-chest", 24.5, 602.5)
  box.insert{name = "transport-belt", count = 1200}
  box.insert{name = "stone-brick", count = 2400}
  put("storage-chest", 23.5, 602.5)
  game.forces.player.worker_robots_speed_modifier = 5
  if OURS then
    for name, x in pairs{["at-work"] = 500, ["at-rest"] = 640} do
      if name == "at-work" then s.set_tiles(square("sand-1", x - 55, 545, 110), false) end
      local port = put(S .. "restoration-port", x, 600, true)
      port.insert_fluid{name = "water", amount = 1e6}
      put("substation", x + 6, 606)
      put("electric-energy-interface", x + 10, 606)
      put("infinity-pipe", x + 2.5, 599.5).set_infinity_pipe_filter{name = "water", percentage = 1}
      storage.ports[name] = port
    end
  end
end)

-- What happens some ticks after it was set off: {name, how many, ticks to watch, set off, what to log as proof}.
local LATER, STEP = 1000, 700

-- Robots at work round (0, 600): ghosts of belts, then of floor, then the belts taken away again.
local function ghosts(name, count)
  for i = 0, count - 1 do
    local at = {-20 + i % 40 + 0.5, 575 + math.floor(i / 40) + 0.5}
    if name == "tile-ghost" then s.create_entity{name = name, inner_name = "stone-path", position = at, force = "player"}
    else s.create_entity{name = name, inner_name = "transport-belt", position = at, force = "player"} end
  end
end
local YARD = {{-20, 575}, {20, 600}}
local function belts() return s.count_entities_filtered{area = YARD, name = "transport-belt"} .. " belts, "
  .. s.count_tiles_filtered{area = YARD, name = "stone-path"} .. " tiles of path" end

local function ports_left() return OURS and s.count_entities_filtered{name = S .. "restoration-port"} .. " ports left" or "" end

local EVENTS =
{
  {"nothing", 1, 600, function() end, function() return "" end},
  {"robots build belts", 1000, 600, function() ghosts("entity-ghost", 1000) end, belts},
  {"robots take belts away", 1000, 600, function()
    for _, belt in pairs(s.find_entities_filtered{area = YARD, name = "transport-belt"}) do belt.order_deconstruction("player") end
  end, belts},
  {"robots lay stone path", 300, 600, function() ghosts("tile-ghost", 300) end, belts},
  -- Each on a patch of thirty dead trees.
  {"seed bombs on dead trees", 20, 120, function()
    if not OURS then return end
    for i = 0, 19 do
      local x, y = -500 + i % 5 * 20, 420 + math.floor(i / 5) * 20
      for k = 0, 29 do put("dead-grey-trunk", x - 2.5 + k % 6, y - 2 + math.floor(k / 6), false, {force = "neutral"}) end
      s.create_entity{name = S .. "seed-bomb", position = {x, y - 3}, target = {x, y}, speed = 0.1, force = "player"}
    end
  end, function()
    local area = {{-520, 400}, {-400, 500}}
    return s.count_entities_filtered{area = area, name = "dead-grey-trunk"} .. " dead of " .. s.count_entities_filtered{area = area, type = "tree"} .. " trees"
  end},
  -- One port that has greened a part of its land, and one on green land next to it. The game tells our script at the end of
  -- the tick. The worst tick counts here.
  {"a restoration port is mined", 1, 120, function() storage.mined = {name = "at-work", tick = game.tick + 60} end,
    function() return ports_left() end},
  {"a port on green land is mined", 1, 120, function() storage.mined = {name = "at-rest", tick = game.tick + 60} end,
    function() return ports_left() end},
  -- Twenty jets that hold still for two seconds, on bare sand.
  {"soil sprayers for two seconds", 20, 120, function()
    if not OURS then return end
    s.set_tiles(square("sand-1", -400, 420, 100), false)
    for i = 0, 19 do
      local x, y = -390 + i % 5 * 18, 430 + math.floor(i / 5) * 18
      local shooter = put("character", x, y - 5)
      shooter.get_inventory(defines.inventory.character_guns)[1].set_stack(S .. "soil-sprayer")
      shooter.get_inventory(defines.inventory.character_ammo)[1].set_stack{name = S .. "soil-tonic", count = 5}
      shooter.shooting_state = {state = defines.shooting.shooting_selected, position = {x, y}}
      storage.shooters[#storage.shooters + 1] = {shooter, {x, y}}
    end
  end, function()
    storage.shooters = {}
    return s.count_tiles_filtered{area = {{-400, 420}, {-300, 520}}, name = "sand-1"} .. " of 10000 tiles still sand"
  end},
}

script.on_event(defines.events.on_tick, function(event)
  s = storage.surface
  local tick = event.tick
  local at = (tick - 100) / 10
  if at >= 0 and at % 1 == 0 and at < #CASES * ROUNDS then
    CASES[at % #CASES + 1](math.floor(at / #CASES) + 1)
  end
  for _, one in pairs(storage.shooters) do
    if one[1].valid then one[1].shooting_state = {state = defines.shooting.shooting_selected, position = one[2]} end
  end
  if storage.mined and storage.mined.tick == tick then
    local port = storage.ports[storage.mined.name]
    if port then port.destroy() end
    storage.mined = nil
  end
  local since = tick - LATER
  local one = EVENTS[math.floor(since / STEP) + 1]
  if since < 0 or not one then return end
  if since % STEP == 0 then
    one[4]()
    log("WATCH|" .. one[1] .. "|" .. one[2] .. "|" .. tick + 1 .. "|" .. tick + one[3])
  elseif since % STEP == one[3] + 60 then
    log("PROOF|" .. one[1] .. "|" .. one[5]())
  end
end)
