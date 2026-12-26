-- The biogas previews for README.md, run by capture_biogas.py.
-- With the base game, three GIFs: a digester whose drum rises as its tank fills and sinks as it empties;
-- two digesters feeding a tank and two generators; and two garden plots side by side, one of them fed.
-- With Space Age, two pictures of frozen buildings on Aquilo: these beside vanilla's steam engine, and the solar kiln
-- and furnace beside its electric furnace.
local N, E, S, W = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local SP, GAS = "solarpunk-", "solarpunk-biogas"

local function put(s, name, x, y, direction)
  local entity = s.create_entity{name = name, position = {x, y}, direction = direction, force = "player",
    raise_built = true, create_build_effect_smoke = false}
  return entity or error(name)
end

-- A cleared field of `half` tiles round x, covered by what tile(x, y) names.
local function field(s, cx, half, tile)
  s.request_to_generate_chunks({cx, 0}, math.ceil(half / 32) + 1)
  s.force_generate_chunk_requests()
  local area = {{cx - half, -half}, {cx + half, half}}
  for _, e in pairs(s.find_entities_filtered{area = area}) do
    if e.type ~= "character" then e.destroy() end
  end
  local under, tiles = {}, {}
  for x = -half, half - 1 do for y = -half, half - 1 do
    under[#under + 1] = {name = "grass-1", position = {cx + x, y}}
    tiles[#tiles + 1] = {name = tile(x, y), position = {cx + x, y}}
  end end
  if not game.planets["aquilo"] then s.set_tiles(under) end
  s.set_tiles(tiles, true, false, false, true)
  s.destroy_decoratives{area = area}
end

local function shot(s, name, x, y, size, zoom)
  game.take_screenshot{surface = s, position = {x, y}, resolution = size, zoom = zoom, anti_alias = true,
    daytime = 0, show_gui = false, show_entity_info = false, force_render = true, hide_clouds = true, path = name}
end

local function lawn(x, y) return SP .. (y >= 3 and "flower-meadow" or "garden-grass") end

-- Drum: x 0 ----------------------------------------------------------------------------------------
local DRUM = {x = 0, from = 400, frames = 128, every = 4} -- the drum climbs or sinks one step each 15 ticks
local function prepare_drum(s)
  field(s, DRUM.x, 24, lawn)
  local d = {digester = put(s, SP .. "biogas-digester", 0, 0, S), tank = put(s, "storage-tank", 4.5, 1.5)}
  put(s, "pipe", 2.5, 0.5)
  -- Wood and fish come in on one belt.
  for x = -14, 14 do
    local belt = put(s, "transport-belt", x + 0.5, 3.5, E)
    for lane = 1, 2 do for i = 0, 3 do belt.get_transport_line(lane).insert_at(i / 4, lane == 1 and "wood" or "raw-fish") end end
  end
  put(s, "inserter", -0.5, 2.5, S)
  put(s, "substation", 14, 10); put(s, "electric-energy-interface", 17, 10)
  storage.drum = d
end
local function film_drum(s, t)
  if t < 0 or t >= DRUM.frames * DRUM.every then return end
  local half = DRUM.frames * DRUM.every / 2
  local tank = storage.drum.tank
  local share = 1 - math.abs(t / half - 1) -- fills in the first half, empties in the second
  local gas = share * tank.get_fluid_segment_capacity(1)
  tank.set_fluid_segment_fluid(1, gas > 0 and {name = GAS, amount = gas} or nil)
  if t > half then storage.drum.digester.clear_fluid(1) end
  if t % DRUM.every == 0 then shot(s, string.format("drum%03d.png", t / DRUM.every), DRUM.x + 1.6, 0.6, {704, 440}, 1.75) end
end

-- Power: x 200 -------------------------------------------------------------------------------------
local POWER = {x = 200, from = 1000, frames = 90, every = 2}
local function prepare_power(s)
  field(s, POWER.x, 24, lawn)
  local x, p = POWER.x, {}
  p.digesters = {put(s, SP .. "biogas-digester", x - 5, -3, S), put(s, SP .. "biogas-digester", x - 5, 3, S)}
  for y = -2.5, 3.5 do put(s, "pipe", x - 2.5, y) end
  p.tank = put(s, "storage-tank", x - 0.5, 0.5)
  p.generators = {put(s, SP .. "biogas-generator", x + 4.5, -2.5, N), put(s, SP .. "biogas-generator", x + 4.5, 0.5, N)}
  put(s, "pipe", x + 1.5, 1.5)
  for dx = 1.5, 4.5 do put(s, "pipe", x + dx, 2.5) end
  p.tank.set_fluid(1, {name = GAS, amount = 15000})
  for _, d in pairs(p.digesters) do d.insert{name = "wood", count = 100} end
  for _, g in pairs(p.generators) do g.insert_fluid{name = GAS, amount = 100} end
  -- They drive a row of assembling machines, and a load below the frame that takes the rest.
  game.forces.player.recipes["iron-gear-wheel"].enabled = true
  for y = -2.5, 1.5, 4 do
    local machine = put(s, "assembling-machine-1", x + 8.5, y)
    machine.set_recipe("iron-gear-wheel"); machine.insert{name = "iron-plate", count = 100}
  end
  for _, pole in pairs{{-2.5, -3.5}, {-2.5, 4.5}, {2.5, -3.5}, {6.5, -0.5}} do put(s, "medium-electric-pole", x + pole[1], pole[2]) end
  put(s, "substation", x + 2, 10)
  local load = put(s, "electric-energy-interface", x + 6, 10)
  load.power_production, load.power_usage, load.electric_buffer_size = 0, 1e6 / 60, 1e6
  storage.power = p
end
local function film_power(s, t)
  if t < 0 or t >= POWER.frames * POWER.every then return end
  if t == 0 then
    for _, d in pairs(storage.power.digesters) do assert(d.products_finished > 0, "A digester stands still") end
    for _, g in pairs(storage.power.generators) do assert(g.energy_generated_last_tick > 5000, "A generator stands still") end
  end
  if t % POWER.every == 0 then shot(s, string.format("power%03d.png", t / POWER.every), POWER.x + 1.2, -0.3, {960, 544}, 1.5) end
end

-- Garden: x 416, on the border of two plots ----------------------------------------------------------
local GARDEN = {x = 416, from = 1300, frames = 96, every = 160}
local function prepare_garden(s)
  field(s, GARDEN.x, 24, function(x, y)
    if y < 0 or y >= 16 or x < -16 or x >= 16 then return "grass-1" end
    return SP .. "garden-grass"
  end)
end
local function film_garden(s, t)
  local x = GARDEN.x
  if t == 0 then
    local before = s.count_tiles_filtered{name = SP .. "garden-grass", area = {{x - 16, 0}, {x + 16, 16}}}
    assert(before > 500, "The garden grew too soon")
    s.create_entity{name = SP .. "fertilizer", position = {x - 4, 17}, target = {x - 4, 8}, speed = 0.3, force = "player"}
  end
  -- The throw at its own pace, then the growth speeded up.
  if t >= 0 and t < 64 and t % 4 == 0 then
    shot(s, string.format("garden%03d.png", t / 4), x, 8, {704, 352}, 1.25)
  elseif t >= 64 and t % GARDEN.every == 0 then
    local frame = 15 + t / GARDEN.every
    if frame >= GARDEN.frames then return end
    game.speed = 20
    shot(s, string.format("garden%03d.png", frame), x, 8, {704, 352}, 1.25)
    if frame == GARDEN.frames - 1 then
      local function grown(left) return 256 - s.count_tiles_filtered{name = SP .. "garden-grass", area = {{left, 0}, {left + 16, 16}}} end
      log("Grown: fed " .. grown(x - 16) .. ", plain " .. grown(x) .. " of 256")
      assert(grown(x - 16) > 2 * grown(x), "The fertilizer shows no effect")
      game.speed = 1
      storage.last = game.tick
    end
  end
end

-- Aquilo -------------------------------------------------------------------------------------------
local function prepare_aquilo()
  local s = game.planets["aquilo"].create_surface()
  s.freeze_daytime, s.daytime = true, 0
  field(s, 0, 32, function(_, y) return y < 9 and "ice-platform" or "snow-lumpy" end)
  put(s, "steam-engine", -7.5, 0.5)
  -- Half full before the script first sees them, since a frozen drum stands still.
  for i, way in pairs{W, N} do
    local d = s.create_entity{name = SP .. "biogas-digester", position = {-3 + (i - 1) * 5, 0}, direction = way, force = "player"}
    d.set_fluid(1, {name = GAS, amount = i * 100})
    script.raise_script_built{entity = d}
  end
  put(s, SP .. "biogas-generator", 6.5, 0.5, N)
  put(s, "electric-furnace", -7.5, 16.5)
  put(s, SP .. "solar-kiln", -1, 17)
  put(s, SP .. "solar-furnace", 5.5, 16.5)
  storage.aquilo = s
end

script.on_event(defines.events.on_tick, function(event)
  local t = event.tick
  if t == 5 then
    local player = game.connected_players[1]
    if player then player.set_controller{type = defines.controllers.spectator} end
    if script.active_mods["space-age"] then return prepare_aquilo() end
    game.forces.player.technologies[SP .. "biogas"].researched = true
    local s = game.surfaces[1]
    s.daytime, s.freeze_daytime = 0, true
    prepare_drum(s); prepare_power(s); prepare_garden(s)
  elseif t > 5 and storage.drum then
    local s = game.surfaces[1]
    film_drum(s, t - DRUM.from)
    film_power(s, t - POWER.from)
    film_garden(s, t - GARDEN.from)
    if storage.last and t == storage.last + 5 then log("Capture complete") end
  elseif storage.aquilo and t == 1200 then
    for _, e in pairs(storage.aquilo.find_entities_filtered{name = {SP .. "biogas-digester", SP .. "biogas-generator", SP .. "solar-kiln", SP .. "solar-furnace"}}) do
      assert(e.frozen, "Not frozen")
    end
    shot(storage.aquilo, "biogas-aquilo.png", -0.8, 0, {1094, 500}, 1.7)
    shot(storage.aquilo, "solar-furnaces-aquilo.png", -0.25, 15.92, {1200, 310}, 2)
  elseif storage.aquilo and t == 1210 then
    log("Capture complete")
  end
end)
