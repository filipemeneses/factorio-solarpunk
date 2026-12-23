-- The slime preview for README.md, run by capture_slime.py: a restoration port between grassland and desert, where
-- nests stood. Another nest still stands in the corner, and keeps its slime.
local FRAMES, EVERY = 96, 230
local DRY = 3600 -- until the blood of the nests has gone from the ground

local function put(s, name, x, y, extra)
  local spec = {name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return s.create_entity(spec) or error(name)
end

local function shot(s, name, size, zoom)
  game.take_screenshot{surface = s, position = {0, 0}, resolution = size, zoom = zoom, anti_alias = true,
    daytime = 0, show_gui = false, show_entity_info = false, force_render = true, hide_clouds = true, path = name}
end

script.on_event(defines.events.on_player_created, function(event)
  remote.call("solarpunk-view", "always", true) -- the camera is no player
  local player = game.get_player(event.player_index)
  player.set_controller{type = defines.controllers.spectator}
  local s = game.surfaces[1]
  s.freeze_daytime, s.daytime, s.peaceful_mode = true, 0, true
  game.map_settings.enemy_expansion.enabled = false
  game.forces.enemy.set_cease_fire("player", true)
  s.request_to_generate_chunks({0, 0}, 4)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities{{-90, -90}, {90, 90}}) do e.destroy() end
  local tiles = {}
  for x = -90, 89 do for y = -90, 89 do
    local wave = math.sin(x * 0.3) + math.cos(y * 0.4 + x * 0.1)
    local sand = x > 3 + 2 * math.sin(y * 0.5) and x < 32 and math.abs(y) < 20
    tiles[#tiles + 1] = {name = sand and (wave > 0.5 and "sand-1" or "sand-2") or wave > 0.5 and "grass-2" or "grass-1", position = {x, y}}
  end end
  s.set_tiles(tiles)
  s.destroy_decoratives{}
  local gone = {}
  for i, p in pairs{{-16, -6}, {-13, 9}, {-22, 3}, {9, 9}, {15, 11}, {-5, -11}} do
    gone[i] = put(s, ({"biter-spawner", "spitter-spawner", "big-worm-turret"})[i % 3 + 1], p[1], p[2], {force = "enemy", spawn_decorations = true})
  end
  put(s, "biter-spawner", 26, -11, {force = "enemy", spawn_decorations = true})
  put(s, "big-worm-turret", 21, -9, {force = "enemy", spawn_decorations = true})
  for _, nest in pairs(gone) do nest.die("player") end
  for _, body in pairs(s.find_entities_filtered{type = "corpse"}) do body.destroy() end
  put(s, "electric-energy-interface", 0, 24)
  put(s, "substation", 3, 22)
  put(s, "substation", 3, 7)
  game.speed = 5
  storage.start = game.tick
end)

script.on_event(defines.events.on_tick, function(event)
  if not storage.start then return end
  local s, t = game.surfaces[1], event.tick - storage.start - DRY
  if t == 0 then
    put(s, "solarpunk-restoration-port", 0, 0)
    put(s, "infinity-pipe", -2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
  end
  if t == 30 then shot(s, "slime-before.png", {1920, 1088}, 1) end
  local b = t - 60
  if b >= 0 and b < FRAMES * EVERY and b % EVERY == 0 then shot(s, string.format("slime%03d.png", b / EVERY), {960, 544}, 0.5) end
  if b == FRAMES * EVERY then shot(s, "slime-after.png", {1920, 1088}, 1) end
  if b == FRAMES * EVERY + 60 then log("Capture complete") end
end)
