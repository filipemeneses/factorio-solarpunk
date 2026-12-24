-- The weather vane preview: a vane wired to a switch and a lamp, between a timber wind turbine and a fence, while the
-- wind turns.
local FRAMES, EVERY = 80, 4

local function put(s, name, x, y, extra)
  local spec = {name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return s.create_entity(spec) or error(name)
end

local function shot(s, name, at, size, zoom, daytime)
  game.take_screenshot{surface = s, position = at, resolution = size, zoom = zoom, anti_alias = true,
    daytime = daytime or 0, show_gui = false, show_entity_info = false, force_render = true, hide_clouds = true, path = name}
end

script.on_event(defines.events.on_player_created, function(event)
  remote.call("solarpunk-view", "always", true) -- the camera is no player
  local player = game.get_player(event.player_index)
  player.set_controller{type = defines.controllers.spectator}
  local s = game.surfaces[1]
  s.freeze_daytime, s.daytime, s.peaceful_mode = true, 0, true
  s.request_to_generate_chunks({0, 0}, 3)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities{{-60, -60}, {60, 60}}) do e.destroy() end
  local tiles = {}
  for x = -60, 59 do for y = -60, 59 do
    local wave = math.sin(x * 0.3) + math.cos(y * 0.4 + x * 0.1)
    tiles[#tiles + 1] = {name = wave > 0.5 and "grass-2" or "grass-1", position = {x, y}}
  end end
  s.set_tiles(tiles)
  s.destroy_decoratives{}
  s.regenerate_decorative()
  local G = defines.wire_connector_id.circuit_green
  local vane = put(s, "solarpunk-weather-vane", 0.5, 1.5)
  local pole = put(s, "medium-electric-pole", 4.5, 2.5)
  local lamp = put(s, "small-lamp", 6.5, 2.5)
  vane.get_wire_connector(G, true).connect_to(pole.get_wire_connector(G, true))
  pole.get_wire_connector(G, true).connect_to(lamp.get_wire_connector(G, true))
  put(s, "constant-combinator", 2.5, 3.5) -- for size
  put(s, "solarpunk-timber-wind-turbine", -6.5, 2.5)
  local furnace = put(s, "stone-furnace", 8, -1)
  furnace.insert{name = "coal", count = 50}
  furnace.insert{name = "iron-ore", count = 50}
  for i = 1, 8 do put(s, "solarpunk-weather-vane", -14 + i * 3 + 0.5, 12.5) end -- to be wrecked
  s.wind_orientation, s.wind_orientation_change = 0.12, 0
  storage.start = game.tick
end)

script.on_event(defines.events.on_tick, function(event)
  if not storage.start then return end
  local s, t = game.surfaces[1], event.tick - storage.start
  if t == 600 then shot(s, "vane-day.png", {0, 0.5}, {1280, 768}, 2) end
  if t == 604 then shot(s, "vane-night.png", {0, 0.5}, {1280, 768}, 2, 0.5) end
  if t == 608 then shot(s, "vane-row.png", {0, 12}, {1600, 384}, 2) end
  local b = t - 620
  if b >= 0 then s.wind_orientation = (0.12 + b * 0.0012) % 1 end
  if b >= 0 and b < FRAMES * EVERY and b % EVERY == 0 then shot(s, string.format("vane%03d.png", b / EVERY), {1, 0.5}, {768, 448}, 2) end
  if b == FRAMES * EVERY then
    for _, v in pairs(s.find_entities_filtered{name = "solarpunk-weather-vane", area = {{-20, 10}, {20, 14}}}) do v.die() end
  end
  if b == FRAMES * EVERY + 60 then shot(s, "vane-wrecks.png", {0, 12}, {1600, 384}, 2) end
  -- Smoke, to check that the arrow points to where it comes from.
  if b > FRAMES * EVERY + 60 and b % 6 == 0 then s.create_trivial_smoke{name = "fire-smoke-without-glow", position = {2.5, -1.5}} end
  if b == FRAMES * EVERY + 300 then shot(s, "vane-smoke.png", {1, 0}, {960, 640}, 2) end
  if b == FRAMES * EVERY + 330 then log("Capture complete") end
end)
