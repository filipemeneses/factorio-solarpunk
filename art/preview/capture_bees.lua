-- The bee previews for README.md, run by capture_bees.py: three hives at work in a garden, and further
-- south a path from day through night, lit by beeswax lanterns alone.
local FLIGHT = 480 -- ticks in which a bee flies its loop once
local DAY = 360 -- ticks, for the lanterns
local PATH = 36 -- how far south

local function put(s, name, x, y)
  return s.create_entity{name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false} or error(name)
end

local function shot(s, name, frame, x, y, zoom, light)
  game.take_screenshot{surface = s, position = {x, y}, resolution = {832, 416}, zoom = zoom, anti_alias = true,
    daytime = light, show_gui = false, show_entity_info = false, hide_clouds = true, path = string.format("%s%03d.png", name, frame)}
end

script.on_event(defines.events.on_player_created, function(event)
  local player = game.get_player(event.player_index)
  player.set_controller{type = defines.controllers.spectator}
  local s = game.create_surface("bees", {seed = 712, width = 128, height = 128, default_enable_all_autoplace_controls = false})
  s.request_to_generate_chunks({0, 0}, 2)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities()) do e.destroy() end
  local tiles = {}
  for x = -64, 63 do for y = -64, 63 do
    local tile = "garden-grass"
    if y == 2 or y == 3 or y == PATH + 2 or y == PATH + 3 then tile = "gravel-path"
    elseif y > PATH - 10 then tile = (y == PATH or y == PATH + 5) and "flower-carpet" or "garden-grass"
    elseif y < -3 or y > 4 then tile = "flower-carpet"
    elseif y < 0 and math.sin(x * 0.9) + math.cos(x * 0.37 + y) > 0.2 then tile = "flower-meadow" end
    tiles[#tiles + 1] = {name = "solarpunk-" .. tile, position = {x, y}}
  end end
  s.destroy_decoratives{}
  s.set_tiles(tiles)
  s.freeze_daytime, s.daytime = true, 0
  storage.hives = {}
  for i, x in ipairs{-4, 0, 4} do
    storage.hives[i] = put(s, "solarpunk-beehive", x, -1)
    storage.hives[i].insert{name = "solarpunk-beeswax", count = 1} -- so that the swarms come soon
  end
  for x = -5.5, 6.5, 12 do put(s, "solarpunk-beeswax-lantern", x, PATH + 1.5) end
  put(s, "solarpunk-planter-box", 0, PATH - 2)
  player.teleport({0, 0}, s)
  game.speed = 10
  storage.s = s
end)

script.on_event(defines.events.on_tick, function(event)
  local s = storage.s
  if not s then return end
  if event.tick == 3600 then
    for _, hive in pairs(storage.hives) do
      assert(hive.custom_status.label[1] == "solarpunk.beehive-foraging", "No bees at work: " .. serpent.line(hive.custom_status.label))
    end
    game.speed = 1
    storage.start = 3660
  end
  local t = storage.start and event.tick - storage.start
  if not t or t < 0 then return end
  if t < FLIGHT then
    if t % 4 == 0 then shot(s, "hive", t / 4, 0.5, -0.8, 1.7, 0) end
  elseif t == FLIGHT then
    s.ticks_per_day, s.freeze_daytime = DAY, false
  elseif t <= FLIGHT + DAY then
    if t % 10 == 0 then shot(s, "lantern", (t - FLIGHT) / 10 - 1, 0.5, PATH + 0.8, 1.4, s.daytime) end
  elseif t == FLIGHT + DAY + 20 then
    log("Capture complete")
    game.tick_paused = true
  end
end)
